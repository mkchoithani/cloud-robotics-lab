#!/usr/bin/env bash
# Verify the robotics lab. Every line comes from an actual test, not from "the install command finished".
#   check_environment.sh          component checks (~1-2 min)
#   check_environment.sh --full   + all demo test suites (ROS basics, Gazebo, arm/ros2_control, Nav2/SLAM, humanoid, Isaac)
# Status: PASS | FAIL | NOT INSTALLED | NOT APPLICABLE.  Writes a report to documentation/test_results/.
set -u
LAB=${ROBOTICS_LAB:-$HOME/robotics_lab}; T=$LAB/scripts/tests
OUTDIR=$LAB/documentation/test_results; mkdir -p "$OUTDIR"
REPORT=$OUTDIR/verify_$(hostname)_$(date +%Y%m%d_%H%M%S).txt
exec > >(tee "$REPORT") 2>&1
set +u; [ -f /opt/ros/jazzy/setup.bash ] && source /opt/ros/jazzy/setup.bash; [ -f "$LAB/ros2_ws/install/setup.bash" ] && source "$LAB/ros2_ws/install/setup.bash"; set -u
export ROS_DOMAIN_ID=77 DISPLAY=${DISPLAY:-:1}
P=0; F=0; NI=0; NA=0
row(){ printf '%-16s %-24s %s\n' "$1" "$2" "$3"; case $1 in PASS) P=$((P+1));; FAIL) F=$((F+1));; "NOT INSTALLED") NI=$((NI+1));; *) NA=$((NA+1));; esac; }
have(){ command -v "$1" >/dev/null 2>&1; }
echo "Robotics lab verification — $(date -u +%FT%TZ) — host $(hostname)"
echo "================================================================================"
. /etc/os-release
[ "$VERSION_ID" = 24.04 ] && [ "$(uname -m)" = x86_64 ] && row PASS "Ubuntu" "$PRETTY_NAME $(uname -m)" || row FAIL "Ubuntu" "$PRETTY_NAME $(uname -m) (expected 24.04 x86_64)"
python3 -c 'import sys; assert sys.version_info[:2]==(3,12); print("ok")' >/dev/null 2>&1 && row PASS "Python" "$(python3 --version)" || row FAIL "Python" "$(python3 --version 2>&1)"
TD=$(mktemp -d); printf '#include <iostream>\nint main(){std::cout<<"ok";}\n' > $TD/a.cpp; printf '#include <stdio.h>\nint main(){printf("ok");}\n' > $TD/a.c
g++ -std=c++17 $TD/a.cpp -o $TD/a && gcc $TD/a.c -o $TD/b && [ "$($TD/a)$($TD/b)" = okok ] && row PASS "GCC/G++" "compiled+ran C and C++17 ($(g++ -dumpfullversion))" || row FAIL "GCC/G++" "compile test failed"
printf 'cmake_minimum_required(VERSION 3.10)\nproject(t CXX)\nadd_executable(t a.cpp)\n' > $TD/CMakeLists.txt
(cd $TD && cmake -S . -B b >/dev/null 2>&1 && cmake --build b >/dev/null 2>&1 && ./b/t | grep -q ok) && row PASS "CMake" "configured+built ($(cmake --version | head -1 | awk '{print $3}'))" || row FAIL "CMake" "build test failed"; rm -rf $TD
have git && row PASS "Git" "$(git --version)" || row "NOT INSTALLED" "Git" "-"
if [ -d /opt/ros/jazzy ]; then
  [ "${ROS_DISTRO:-}" = jazzy ] && ros2 pkg list >/dev/null 2>&1 && row PASS "ROS 2 Jazzy" "rclcpp $(ros2 pkg xml rclcpp -t version), $(ros2 pkg list | wc -l) packages" || row FAIL "ROS 2 Jazzy" "ros2 CLI not working"
else row "NOT INSTALLED" "ROS 2 Jazzy" "/opt/ros/jazzy missing"; fi
have colcon && colcon version-check >/dev/null 2>&1; have colcon && row PASS "Colcon" "$(colcon version-check 2>/dev/null | grep -m1 colcon-core | awk '{print $1, $2}' || echo installed)" || row "NOT INSTALLED" "Colcon" "-"
have rosdep && rosdep resolve rclcpp --rosdistro jazzy >/dev/null 2>&1 && row PASS "Rosdep" "resolves keys (rclcpp)" || { have rosdep && row FAIL "Rosdep" "rosdep resolve failed (run rosdep update)" || row "NOT INSTALLED" "Rosdep" "-"; }
if have gz; then V=$(gz sim --version 2>/dev/null | head -1)
  timeout 60 gz sim -s -r --iterations 500 empty.sdf >/dev/null 2>&1 && echo "$V" | grep -q 'version 8' && row PASS "Gazebo Harmonic" "$V, 500 headless iterations" || row FAIL "Gazebo Harmonic" "$V; headless run failed"
else row "NOT INSTALLED" "Gazebo Harmonic" "-"; fi
ros2 pkg list 2>/dev/null | grep -qx ros_gz_bridge && ros2 pkg list | grep -qx ros_gz_sim && ros2 pkg list | grep -qx ros_gz_image && row PASS "ros_gz" "ros_gz_sim/bridge/image/interfaces present" || row "NOT INSTALLED" "ros_gz" "-"
if have rviz2; then
  if xdpyinfo -display "$DISPLAY" >/dev/null 2>&1; then (timeout 12 rviz2 >/tmp/rviz_check.log 2>&1 &); sleep 8; pgrep -x rviz2 >/dev/null && row PASS "RViz 2" "started on remote desktop $DISPLAY ($(glxinfo -display $DISPLAY 2>/dev/null | grep -m1 'OpenGL renderer' | cut -d: -f2 | xargs))" || row FAIL "RViz 2" "exited: $(tail -1 /tmp/rviz_check.log)"; pkill -x rviz2 2>/dev/null
  else row FAIL "RViz 2" "installed, but no desktop on $DISPLAY (run start_desktop.sh)"; fi
else row "NOT INSTALLED" "RViz 2" "-"; fi
X=$(ros2 pkg prefix lab_arm 2>/dev/null)/share/lab_arm/urdf/arm.urdf.xacro
[ -f "$X" ] && xacro "$X" > /tmp/v_arm.urdf 2>/dev/null && check_urdf /tmp/v_arm.urdf >/dev/null 2>&1 && row PASS "URDF/Xacro" "xacro+check_urdf on lab_arm" || row FAIL "URDF/Xacro" "xacro/check_urdf failed (is the workspace built?)"
ros2 pkg list 2>/dev/null | grep -qx tf2_ros && python3 -c "import tf2_ros" 2>/dev/null && row PASS "TF2" "tf2_ros (C++ + Python) importable" || row "NOT INSTALLED" "TF2" "-"
C=0; for p in controller_manager joint_state_broadcaster joint_trajectory_controller velocity_controllers effort_controllers position_controllers gz_ros2_control mock_components; do ros2 pkg list 2>/dev/null | grep -qx $p && C=$((C+1)); done
[ $C = 8 ] && row PASS "ROS 2 Control" "8/8 packages (incl. gz_ros2_control, mock_components)" || row "NOT INSTALLED" "ROS 2 Control" "$C/8 packages"
ros2 pkg list 2>/dev/null | grep -qx nav2_bringup && ros2 pkg list | grep -qx nav2_amcl && ros2 pkg list | grep -qx nav2_map_server && row PASS "Navigation2" "nav2_bringup, amcl, map_server present" || row "NOT INSTALLED" "Navigation2" "-"
ros2 pkg list 2>/dev/null | grep -qx slam_toolbox && row PASS "SLAM Toolbox" "present" || row "NOT INSTALLED" "SLAM Toolbox" "-"
ros2 pkg list 2>/dev/null | grep -qx robot_localization && row PASS "robot_localization" "present" || row "NOT INSTALLED" "robot_localization" "-"
if have nvidia-smi && nvidia-smi -L >/dev/null 2>&1; then
  row PASS "GPU visibility" "$(nvidia-smi --query-gpu=name,memory.total --format=csv,noheader)"
  DRV=$(nvidia-smi --query-gpu=driver_version --format=csv,noheader); [ "$(printf '%s\n' 595.58.03 $DRV | sort -V | head -1)" = 595.58.03 ] && row PASS "NVIDIA driver" "$DRV (Isaac Sim 6.2 recommends >= 595.58.03)" || row FAIL "NVIDIA driver" "$DRV < 595.58.03"
  [ -x /root/env_isaaclab/bin/python ] && /root/env_isaaclab/bin/python -c "import importlib.metadata as m;print(m.version('isaacsim'))" >/tmp/v_is 2>/dev/null && row PASS "Isaac Sim" "isaacsim $(cat /tmp/v_is) (rendering: run --full)" || row "NOT INSTALLED" "Isaac Sim" "-"
  [ -f /root/IsaacLab/VERSION ] && /root/env_isaaclab/bin/python -c "import isaaclab" 2>/dev/null && row PASS "Isaac Lab" "$(cat /root/IsaacLab/VERSION) (training: run --full)" || row "NOT INSTALLED" "Isaac Lab" "-"
else
  row "NOT APPLICABLE" "GPU visibility" "CPU workstation (no GPU by design)"; row "NOT APPLICABLE" "NVIDIA driver" "CPU workstation"
  row "NOT APPLICABLE" "Isaac Sim" "runs on the GPU pod"; row "NOT APPLICABLE" "Isaac Lab" "runs on the GPU pod"
fi
pgrep -x sshd >/dev/null && grep -q '^PasswordAuthentication no' /etc/ssh/sshd_config && row PASS "Remote: SSH" "sshd up, key-only (passwords disabled)" || row FAIL "Remote: SSH" "sshd down or password auth enabled"
ss -ltn | grep -q '127.0.0.1:5901' && ! ss -ltn | grep -qE '0.0.0.0:5901|\*:5901' && row PASS "Remote: desktop" "VNC :1 on localhost only (reach via SSH tunnel)" || row FAIL "Remote: desktop" "VNC not listening on 127.0.0.1:5901"
row "NOT APPLICABLE" "Persistent storage" "by design: pods are disposable; ~/robotics_lab lives on the Mac (skill: save/restore)"
if [ "${1:-}" = --full ]; then
  echo "--------------------------------------------------------------------------------"
  for t in test_ros2_basics test_gazebo_diffbot test_arm_control test_nav_slam test_humanoid; do
    echo ">>> $t"; bash "$T/$t.sh" 2>&1 | grep -E '^(PASS|FAIL|RESULT|      )'; [ ${PIPESTATUS[0]} = 0 ] && row PASS "suite:$t" "all tests passed" || row FAIL "suite:$t" "see above"
  done
  if have nvidia-smi && [ -x "$T/test_isaac.sh" ]; then echo ">>> test_isaac"; bash "$T/test_isaac.sh" 2>&1 | grep -E '^(PASS|FAIL|RESULT)'; [ ${PIPESTATUS[0]} = 0 ] && row PASS "suite:test_isaac" "all tests passed" || row FAIL "suite:test_isaac" "see above"; fi
fi
echo "================================================================================"
echo "SUMMARY: $P PASS, $F FAIL, $NI NOT INSTALLED, $NA NOT APPLICABLE   (report: $REPORT)"
exit $F
