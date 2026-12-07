#!/usr/bin/env bash
# Phase 7 tests: SLAM mapping + Nav2 autonomous navigation (with obstacle avoidance), map saving,
# AMCL localization on the saved map, robot_localization EKF.
set -u
set +u; source /opt/ros/jazzy/setup.bash; source "$HOME/robotics_lab/ros2_ws/install/setup.bash"; set -u
export ROS_DOMAIN_ID=${TEST_DOMAIN:-47}
# isolate Gazebo transport per test run (Gazebo ignores ROS_DOMAIN_ID; a stray simulator must not leak in)
export GZ_PARTITION=labtest_$$
D=$(dirname "$0"); MAPS=$HOME/robotics_lab/mobile_robot/maps; mkdir -p "$MAPS"
FAIL=0; N=0
pass(){ printf 'PASS  %-30s %s\n' "$1" "$2"; N=$((N+1)); }
fail(){ printf 'FAIL  %-30s %s\n' "$1" "$2"; FAIL=$((FAIL+1)); N=$((N+1)); }
NAV2_PROCS='[n]av2_|[s]lam_toolbox|[e]kf_node|[p]arameter_bridge|[r]obot_state_pub|[c]omponent_container|[l]ifecycle_manager|[a]mcl|[m]ap_server|[c]ontroller_server|[p]lanner_server|[b]t_navigator|[b]ehavior_server|[s]moother_server|[w]aypoint_follower|[v]elocity_smoother|[c]ollision_monitor|[d]ocking_server|[r]oute_server'
stop_all(){ for p in $(pgrep -f '[r]os2 launch lab_diffbot') $(pgrep -f '[l]ab_world.sdf'); do kill $p 2>/dev/null; done; sleep 3
  for p in $(pgrep -f "$NAV2_PROCS"); do kill $p 2>/dev/null; done; sleep 2
  for p in $(pgrep -f "$NAV2_PROCS") $(pgrep -f '[l]ab_world.sdf'); do kill -9 $p 2>/dev/null; done; }
trap stop_all EXIT
# stale Fast DDS shared-memory files from killed processes can disturb discovery
fastdds shm clean >/dev/null 2>&1 || true
# Nav2 occasionally hangs at start-up (lifecycle manager never configures the servers). Wait for
# bt_navigator to become active; if it doesn't within the limit, relaunch once.
# $2 = lifecycle node to wait for. In SLAM mode that's bt_navigator; in AMCL mode it's amcl, because the
# navigation servers can only finish activating after AMCL has an initial pose (nav_goals.py sets it).
nav2_active(){ for i in $(seq 1 $1); do timeout 8 ros2 lifecycle get "/$2" 2>/dev/null | grep -q '^active' && return 0; sleep 3; done; return 1; }
launch_nav(){ # $1 = launch file, $2 = log, $3 = node to wait for, rest = launch args
  local f=$1 log=$2 node=$3; shift 3
  for attempt in 1 2; do
    ros2 launch lab_diffbot "$f" "$@" > "$log" 2>&1 &
    nav2_active 40 "$node" && { [ $attempt = 2 ] && echo "      (Nav2 needed a relaunch: start-up hang on attempt 1)"; return 0; }
    echo "      $node not active after ~2 min (attempt $attempt) - restarting the stack"; stop_all; fastdds shm clean >/dev/null 2>&1 || true
  done; return 1; }

# ---- mapping + navigation ----
launch_nav slam_nav.launch.py /tmp/nav_slam.log bt_navigator || fail "7.x Nav2 start-up" "Nav2 never became active (see /tmp/nav_slam.log)"
timeout 15 ros2 topic echo --once /odometry/filtered nav_msgs/msg/Odometry 2>/dev/null | grep -q 'frame_id: odom' \
  && pass "7.0 robot_localization EKF" "/odometry/filtered (odom + imu fused)" || fail "7.0 robot_localization EKF" "no /odometry/filtered"
OUT=$(timeout -k 10 600 python3 "$D/nav_goals.py" slam_toolbox 5.8,-0.2 0.5,6.0 2>&1 | grep -E '^(PASS|FAIL)')
echo "$OUT" | sed 's/^/      /'
G=$(echo "$OUT" | grep -c '^PASS')
[ "$G" = 2 ] && pass "7.1 Path planning + navigation" "2/2 goals reached (B requires planning around the divider wall)" || fail "7.1 Path planning + navigation" "$G/2 goals"
MAPI=$(timeout 15 ros2 topic echo --once /map nav_msgs/msg/OccupancyGrid --no-arr 2>/dev/null | grep -E 'width|height' | tr '\n' ' ')
echo "$MAPI" | grep -q width && pass "7.2 SLAM mapping (/map)" "$MAPI" || fail "7.2 SLAM mapping (/map)" "no map"
read LC W H < <(python3 "$D/costmap_cells.py" /global_costmap/costmap 15)
[ "${LC:-0}" -gt 0 ] && pass "7.3 Obstacle detection" "$LC lethal cells in the global costmap (${W}x${H}): walls + obstacles seen by LiDAR" || fail "7.3 Obstacle detection" "no lethal cells"
ros2 run nav2_map_server map_saver_cli -f "$MAPS/lab_world" --ros-args -p use_sim_time:=true >/tmp/map_saver.log 2>&1
[ -s "$MAPS/lab_world.pgm" ] && pass "7.4 Map saved" "$MAPS/lab_world.{pgm,yaml}" || fail "7.4 Map saved" "$(tail -1 /tmp/map_saver.log)"
stop_all

# ---- localization on the saved map (AMCL + map_server) ----
launch_nav localization_nav.launch.py /tmp/nav_loc.log amcl map:="$MAPS/lab_world.yaml" || fail "7.x Nav2 start-up (AMCL)" "Nav2 never became active (see /tmp/nav_loc.log)"
OUT2=$(timeout -k 10 400 python3 "$D/nav_goals.py" amcl 4.0,1.0 2>&1 | grep -E '^(PASS|FAIL|AMCL_POSE_COUNT)')
AC=$(echo "$OUT2" | awk '/AMCL_POSE_COUNT/{print $2}'); OUT2=$(echo "$OUT2" | grep -v AMCL_POSE_COUNT)
echo "$OUT2" | sed 's/^/      /'
echo "$OUT2" | grep -q '^PASS' && pass "7.5 AMCL localization + nav" "goal reached on saved map" || fail "7.5 AMCL localization + nav" "see /tmp/nav_loc.log"
[ "${AC:-0}" -gt 0 ] && pass "7.6 AMCL pose published" "$AC /amcl_pose updates (map frame) during the drive" || fail "7.6 AMCL pose published" "no /amcl_pose while driving"
echo "RESULT: $((N-FAIL))/$N passed"
exit $FAIL
