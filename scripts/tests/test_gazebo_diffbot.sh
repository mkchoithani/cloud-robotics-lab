#!/usr/bin/env bash
# Phase 4 tests: Gazebo Harmonic + ros_gz with lab_diffbot (headless server; sensors render offscreen).
set -u
set +u; source /opt/ros/jazzy/setup.bash; source "$HOME/robotics_lab/ros2_ws/install/setup.bash"; set -u
export ROS_DOMAIN_ID=${TEST_DOMAIN:-43}
# isolate Gazebo transport per test run (Gazebo ignores ROS_DOMAIN_ID; a stray simulator must not leak in)
export GZ_PARTITION=labtest_$$
FAIL=0; L=/tmp/test_gazebo_diffbot.log
pass(){ printf 'PASS  %-30s %s\n' "$1" "$2"; }
fail(){ printf 'FAIL  %-30s %s\n' "$1" "$2"; FAIL=$((FAIL+1)); }
cleanup(){ kill $SIM 2>/dev/null; sleep 2; pkill -f 'gz sim' 2>/dev/null; pkill -f parameter_bridge 2>/dev/null; pkill -f robot_state_publisher 2>/dev/null; }
trap cleanup EXIT
once(){ timeout "${3:-20}" ros2 topic echo --once --no-arr "$1" "$2" 2>/dev/null; }

ros2 launch lab_diffbot sim.launch.py gui:=false > $L 2>&1 & SIM=$!
for i in $(seq 1 60); do ros2 topic list 2>/dev/null | grep -q '^/odom$' && break; sleep 2; done
pgrep -f 'gz sim' >/dev/null && pass "1 Gazebo Harmonic starts" "$(gz sim --version | head -1)" || fail "1 Gazebo Harmonic starts" "no gz sim process"
gz service -l 2>/dev/null | grep -q '^/world/lab_world/control$' \
  && pass "2 World loaded" "world 'lab_world' services up" || fail "2 World loaded" "no /world/lab_world services"
MODELS=$(gz model --list 2>/dev/null | tr '\n' ' ')
echo "$MODELS" | grep -q diffbot && pass "3+4 Robot spawned (URDF)" "models: $(echo $MODELS | sed 's/.*Available models: *//' | cut -c1-80)" || fail "3+4 Robot spawned (URDF)" "$MODELS"

X0=$(once /odom nav_msgs/msg/Odometry | awk '/position:/{getline; print $2; exit}')
timeout 4 ros2 topic pub -r 10 /cmd_vel geometry_msgs/msg/Twist "{linear: {x: 0.4}, angular: {z: 0.0}}" >/dev/null 2>&1
# Gazebo's DiffDrive keeps the last command: always send an explicit stop
ros2 topic pub --times 3 /cmd_vel geometry_msgs/msg/Twist "{}" >/dev/null 2>&1
sleep 1
X1=$(once /odom nav_msgs/msg/Odometry | awk '/position:/{getline; print $2; exit}')
D=$(python3 -c "print(round(float('${X1:-0}')-float('${X0:-0}'),3))" 2>/dev/null || echo 0)
python3 -c "import sys; sys.exit(0 if float('$D')>0.5 else 1)" 2>/dev/null \
  && pass "5+6 cmd_vel moves robot" "odom x ${X0} -> ${X1} (moved ${D} m)" || fail "5+6 cmd_vel moves robot" "x ${X0:-?} -> ${X1:-?}"

ros2 topic list | grep -q '^/scan$' && once /scan sensor_msgs/msg/LaserScan 30 | grep -q 'frame_id: lidar_link' && pass "7+8 LiDAR /scan bridged" "LaserScan frame lidar_link, $(ros2 topic info /scan | grep -c Publisher) publisher" || fail "7+8 LiDAR /scan bridged" "no LaserScan"
CAM=$(once /camera/image sensor_msgs/msg/Image 40 | grep -E 'width|height' | tr '\n' ' ')
echo "$CAM" | grep -q 'width: 640' && pass "9 Camera /camera/image" "$CAM" || fail "9 Camera /camera/image" "no image (${CAM:-none})"
once /imu sensor_msgs/msg/Imu | grep -q 'frame_id: imu_link' && pass "10 IMU /imu" "Imu frame imu_link" || fail "10 IMU /imu" "no Imu"
TF=$(timeout 8 ros2 run tf2_ros tf2_echo odom lidar_link 2>&1 | grep -m1 -A1 Translation | tr '\n' ' ')
echo "$TF" | grep -q Translation && pass "11 TF2 odom->lidar_link" "$TF" || fail "11 TF2 odom->lidar_link" "no transform"
timeout 15 ros2 topic echo --once /joint_states sensor_msgs/msg/JointState 2>/dev/null | grep -q left_wheel_joint && pass "12a joint_states" "wheel joints published" || fail "12a joint_states" "none"
echo "RESULT: $((11-FAIL))/11 passed  (RViz display is checked separately with a screenshot)"
exit $FAIL
