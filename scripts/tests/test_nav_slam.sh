#!/usr/bin/env bash
# Phase 7 tests: SLAM mapping + Nav2 autonomous navigation (with obstacle avoidance), map saving,
# AMCL localization on the saved map, robot_localization EKF.
set -u
set +u; source /opt/ros/jazzy/setup.bash; source "$HOME/robotics_lab/ros2_ws/install/setup.bash"; set -u
export ROS_DOMAIN_ID=${TEST_DOMAIN:-47}
D=$(dirname "$0"); MAPS=$HOME/robotics_lab/mobile_robot/maps; mkdir -p "$MAPS"
FAIL=0; N=0
pass(){ printf 'PASS  %-30s %s\n' "$1" "$2"; N=$((N+1)); }
fail(){ printf 'FAIL  %-30s %s\n' "$1" "$2"; FAIL=$((FAIL+1)); N=$((N+1)); }
stop_all(){ for p in $(pgrep -f '[r]os2 launch lab_diffbot') $(pgrep -f '[l]ab_world.sdf'); do kill $p 2>/dev/null; done; sleep 3
  for p in $(pgrep -f '[n]av2_|[s]lam_toolbox|[e]kf_node|[p]arameter_bridge|[r]obot_state_pub|[c]omponent_container|[l]ifecycle_manager|[a]mcl|[m]ap_server'); do kill $p 2>/dev/null; done; sleep 2; }
trap stop_all EXIT

# ---- mapping + navigation ----
ros2 launch lab_diffbot slam_nav.launch.py > /tmp/nav_slam.log 2>&1 &
sleep 25
timeout 15 ros2 topic echo --once /odometry/filtered nav_msgs/msg/Odometry 2>/dev/null | grep -q 'frame_id: odom' \
  && pass "7.0 robot_localization EKF" "/odometry/filtered (odom + imu fused)" || fail "7.0 robot_localization EKF" "no /odometry/filtered"
OUT=$(timeout 600 python3 "$D/nav_goals.py" slam_toolbox 5.8,-0.2 0.5,6.0 2>&1 | grep -E '^(PASS|FAIL)')
echo "$OUT" | sed 's/^/      /'
G=$(echo "$OUT" | grep -c '^PASS')
[ "$G" = 2 ] && pass "7.1 Path planning + navigation" "2/2 goals reached (B requires planning around the divider wall)" || fail "7.1 Path planning + navigation" "$G/2 goals"
MAPI=$(timeout 15 ros2 topic echo --once /map nav_msgs/msg/OccupancyGrid --no-arr 2>/dev/null | grep -E 'width|height' | tr '\n' ' ')
echo "$MAPI" | grep -q width && pass "7.2 SLAM mapping (/map)" "$MAPI" || fail "7.2 SLAM mapping (/map)" "no map"
LC=$(timeout 10 ros2 topic echo --once /local_costmap/costmap nav_msgs/msg/OccupancyGrid 2>/dev/null | python3 -c "import sys,re; d=sys.stdin.read(); v=[int(x) for x in re.findall(r'-?\d+', d.split('data:')[-1])]; print(sum(1 for x in v if x>=99))" 2>/dev/null)
[ "${LC:-0}" -gt 0 ] && pass "7.3 Obstacle detection" "$LC lethal cells in local costmap" || fail "7.3 Obstacle detection" "no lethal cells"
ros2 run nav2_map_server map_saver_cli -f "$MAPS/lab_world" --ros-args -p use_sim_time:=true >/tmp/map_saver.log 2>&1
[ -s "$MAPS/lab_world.pgm" ] && pass "7.4 Map saved" "$MAPS/lab_world.{pgm,yaml}" || fail "7.4 Map saved" "$(tail -1 /tmp/map_saver.log)"
stop_all

# ---- localization on the saved map (AMCL + map_server) ----
ros2 launch lab_diffbot localization_nav.launch.py map:="$MAPS/lab_world.yaml" > /tmp/nav_loc.log 2>&1 &
sleep 25
OUT2=$(timeout 400 python3 "$D/nav_goals.py" amcl 4.0,1.0 2>&1 | grep -E '^(PASS|FAIL)')
echo "$OUT2" | sed 's/^/      /'
echo "$OUT2" | grep -q '^PASS' && pass "7.5 AMCL localization + nav" "goal reached on saved map" || fail "7.5 AMCL localization + nav" "see /tmp/nav_loc.log"
timeout 10 ros2 topic echo --once /amcl_pose geometry_msgs/msg/PoseWithCovarianceStamped 2>/dev/null | grep -q 'frame_id: map' \
  && pass "7.6 AMCL pose published" "/amcl_pose in map frame" || fail "7.6 AMCL pose published" "no /amcl_pose"
echo "RESULT: $((N-FAIL))/$N passed"
exit $FAIL
