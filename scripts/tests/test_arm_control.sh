#!/usr/bin/env bash
# Phase 5 + 6 tests: URDF/xacro arm in RViz mode (joint states -> TF) and Gazebo Harmonic +
# gz_ros2_control with position (trajectory), velocity and effort command interfaces.
set -u
set +u; source /opt/ros/jazzy/setup.bash; source "$HOME/robotics_lab/ros2_ws/install/setup.bash"; set -u
export ROS_DOMAIN_ID=${TEST_DOMAIN:-46}
# isolate Gazebo transport per test run (Gazebo ignores ROS_DOMAIN_ID; a stray simulator must not leak in)
export GZ_PARTITION=labtest_$$
FAIL=0; N=0
pass(){ printf 'PASS  %-32s %s\n' "$1" "$2"; N=$((N+1)); }
fail(){ printf 'FAIL  %-32s %s\n' "$1" "$2"; FAIL=$((FAIL+1)); N=$((N+1)); }
killall_sim(){ pkill -f 'ros2 launch lab_arm' 2>/dev/null; pkill -f 'gz sim' 2>/dev/null; pkill -f robot_state_publisher 2>/dev/null; pkill -f joint_wave 2>/dev/null; pkill -f parameter_bridge 2>/dev/null; pkill -f spawner 2>/dev/null; sleep 2; }
trap killall_sim EXIT
jpos(){ python3 "$(dirname "$0")/joint_value.py" "$1" "$2"; }

# ---------- Phase 5: URDF/xacro validity + RViz mode ----------
XML=$(xacro $(ros2 pkg prefix lab_arm)/share/lab_arm/urdf/arm.urdf.xacro 2>&1)
echo "$XML" > /tmp/lab_arm.urdf
check_urdf /tmp/lab_arm.urdf >/tmp/check_urdf.log 2>&1 && pass "5.1 URDF valid (check_urdf)" "$(grep -c 'child(' /tmp/check_urdf.log) child links, root link '$(grep -m1 'root Link' /tmp/check_urdf.log | awk '{print $3}')'" || fail "5.1 URDF valid (check_urdf)" "$(tail -2 /tmp/check_urdf.log)"
T=$(for t in revolute continuous prismatic fixed; do echo -n "$t=$(grep -c "type=\"$t\"" /tmp/lab_arm.urdf) "; done)
echo "$T" | grep -qv '=0 ' && pass "5.2 Joint types present" "$T" || fail "5.2 Joint types present" "$T"
grep -q '<limit' /tmp/lab_arm.urdf && [ "$(grep -c '<inertial>' /tmp/lab_arm.urdf)" -ge 5 ] && [ "$(grep -c '<collision>' /tmp/lab_arm.urdf)" -ge 5 ] \
  && pass "5.3 Limits/inertia/collision" "$(grep -c '<inertial>' /tmp/lab_arm.urdf) inertial, $(grep -c '<collision>' /tmp/lab_arm.urdf) collision blocks" || fail "5.3 Limits/inertia/collision" "missing blocks"
ros2 launch lab_arm display.launch.py rviz:=false >/tmp/arm_display.log 2>&1 &
sleep 6
A=$(timeout 6 ros2 run tf2_ros tf2_echo world tool0 2>&1 | grep -m1 Translation); sleep 2
B=$(timeout 6 ros2 run tf2_ros tf2_echo world tool0 2>&1 | grep -m1 Translation)
[ -n "$A" ] && [ "$A" != "$B" ] && pass "5.4 Joint states move TF" "tool0 ${A#*Translation: } -> ${B#*Translation: }" || fail "5.4 Joint states move TF" "A=$A B=$B"
killall_sim

# ---------- Phase 6: Gazebo + ros2_control ----------
ros2 launch lab_arm gazebo.launch.py >/tmp/arm_gz.log 2>&1 &
for i in $(seq 1 45); do timeout 10 ros2 control list_controllers 2>/dev/null | grep -q 'gripper_controller.*active' && timeout 10 ros2 control list_controllers 2>/dev/null | grep -q 'effort_controller' && break; sleep 2; done
C=$(timeout 10 ros2 control list_controllers 2>/dev/null)
echo "$C" | grep -q 'joint_state_broadcaster.*active' && echo "$C" | grep -q 'arm_controller.*active' \
  && pass "6.1 Controllers loaded" "$(echo "$C" | awk '{print $1"("$NF")"}' | tr '\n' ' ')" || fail "6.1 Controllers loaded" "$C"
HW=$(timeout 10 ros2 control list_hardware_interfaces 2>/dev/null | awk '/command interfaces/{c=1;next} /state interfaces/{c=0} c && /\/(position|velocity|effort)/' | wc -l)
[ "$HW" -ge 12 ] && pass "6.2 Command interfaces" "$HW (position+velocity+effort x 4 joints)" || fail "6.2 Command interfaces" "$HW found"

R=$(timeout 25 ros2 action send_goal /arm_controller/follow_joint_trajectory control_msgs/action/FollowJointTrajectory \
 "{trajectory: {joint_names: [shoulder_joint, elbow_joint, wrist_joint], points: [{positions: [0.6, -0.9, 1.5], time_from_start: {sec: 3}}]}}" 2>&1)
sleep 1; S=$(jpos position shoulder_joint); E=$(jpos position elbow_joint)
echo "$R" | grep -q SUCCEEDED && python3 -c "import sys; sys.exit(0 if abs($S-0.6)<0.06 and abs($E+0.9)<0.06 else 1)" \
  && pass "6.3 Position (trajectory)" "goal [0.6,-0.9] -> shoulder=$S elbow=$E" || fail "6.3 Position (trajectory)" "result=$(echo "$R"|grep -o 'Goal finished with status: [A-Z]*') shoulder=$S elbow=$E"

timeout 15 ros2 control switch_controllers --deactivate arm_controller --activate velocity_controller >/dev/null 2>&1
P0=$(jpos position wrist_joint)
timeout 3 ros2 topic pub -r 20 /velocity_controller/commands std_msgs/msg/Float64MultiArray "{data: [0.0, 0.0, 1.0]}" >/dev/null 2>&1
ros2 topic pub --times 3 /velocity_controller/commands std_msgs/msg/Float64MultiArray "{data: [0.0, 0.0, 0.0]}" >/dev/null 2>&1
P1=$(jpos position wrist_joint)
python3 -c "import sys; sys.exit(0 if ($P1-$P0)>1.0 else 1)" 2>/dev/null \
  && pass "6.4 Velocity interface" "wrist 1.0 rad/s for ~3 s: $P0 -> $P1" || fail "6.4 Velocity interface" "wrist $P0 -> $P1"

timeout 15 ros2 control switch_controllers --deactivate velocity_controller --activate effort_controller >/dev/null 2>&1
E0=$(jpos position shoulder_joint)
timeout 3 ros2 topic pub -r 50 /effort_controller/commands std_msgs/msg/Float64MultiArray "{data: [-15.0, 0.0, 0.0]}" >/dev/null 2>&1
E1=$(jpos position shoulder_joint)
ros2 topic pub --times 3 /effort_controller/commands std_msgs/msg/Float64MultiArray "{data: [0.0, 0.0, 0.0]}" >/dev/null 2>&1
python3 -c "import sys; sys.exit(0 if abs($E1-$E0)>0.2 else 1)" 2>/dev/null \
  && pass "6.5 Effort interface" "-15 Nm on shoulder (lifts against gravity): $E0 -> $E1 rad" || fail "6.5 Effort interface" "shoulder $E0 -> $E1"
echo "RESULT: $((N-FAIL))/$N passed"
exit $FAIL
