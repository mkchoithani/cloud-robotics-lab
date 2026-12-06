#!/usr/bin/env bash
# Phase 12 tests: humanoid model validity, ros2_control on mock hardware, and Gazebo (fixed stand).
set -u
set +u; source /opt/ros/jazzy/setup.bash; source "$HOME/robotics_lab/ros2_ws/install/setup.bash"; set -u
export ROS_DOMAIN_ID=${TEST_DOMAIN:-48}
# isolate Gazebo transport per test run (Gazebo ignores ROS_DOMAIN_ID; a stray simulator must not leak in)
export GZ_PARTITION=labtest_$$
D=$(dirname "$0"); FAIL=0; N=0
pass(){ printf 'PASS  %-32s %s\n' "$1" "$2"; N=$((N+1)); }
fail(){ printf 'FAIL  %-32s %s\n' "$1" "$2"; FAIL=$((FAIL+1)); N=$((N+1)); }
stop_all(){ for p in $(pgrep -f '[r]os2 launch lab_humanoid') $(pgrep -f '[e]mpty.sdf') $(pgrep -f '[r]os2_control_node') $(pgrep -f '[r]obot_state_pub') $(pgrep -f '[p]arameter_bridge'); do kill $p 2>/dev/null; done; sleep 3; }
trap stop_all EXIT
X=$(ros2 pkg prefix lab_humanoid)/share/lab_humanoid/urdf/humanoid.urdf.xacro
xacro "$X" > /tmp/humanoid.urdf 2>/tmp/xacro_h.err && check_urdf /tmp/humanoid.urdf > /tmp/check_h.log 2>&1 \
  && pass "12.1 Humanoid URDF valid" "root $(grep -m1 'root Link' /tmp/check_h.log | awk '{print $3}'), $(grep -c '<link' /tmp/humanoid.urdf) links" || fail "12.1 Humanoid URDF valid" "$(cat /tmp/xacro_h.err /tmp/check_h.log | tail -2)"
DOF=$(grep -c 'type="revolute"' /tmp/humanoid.urdf)
M=$(python3 -c "import re;print(round(sum(float(x) for x in re.findall(r'<mass value=\"([0-9.]+)\"',open('/tmp/humanoid.urdf').read())),1))")
[ "$DOF" = 21 ] && pass "12.2 Degrees of freedom" "$DOF revolute joints, total mass ${M} kg" || fail "12.2 Degrees of freedom" "$DOF"

ros2 launch lab_humanoid mock.launch.py > /tmp/h_mock.log 2>&1 &
for i in $(seq 1 30); do timeout 8 ros2 control list_controllers 2>/dev/null | grep -q 'whole_body_controller.*active' && break; sleep 2; done
OUT=$(timeout 120 ros2 run lab_humanoid pose_demo.py all 2>&1 | grep '^pose')
K=$(python3 "$D/joint_value.py" position left_knee_pitch)
[ "$(echo "$OUT" | grep -c SUCCEEDED)" = 4 ] && pass "12.3 Mock hardware poses" "t_pose, wave, squat, home all SUCCEEDED (knee back to $K)" || fail "12.3 Mock hardware poses" "$(echo $OUT)"
stop_all

ros2 launch lab_humanoid gazebo.launch.py > /tmp/h_gz.log 2>&1 &
for i in $(seq 1 45); do timeout 8 ros2 control list_controllers 2>/dev/null | grep -q 'whole_body_controller.*active' && break; sleep 2; done
timeout 60 ros2 run lab_humanoid pose_demo.py squat > /tmp/h_squat.log 2>&1
K=$(python3 "$D/joint_value.py" position left_knee_pitch); H=$(python3 "$D/joint_value.py" position left_hip_pitch)
grep -q SUCCEEDED /tmp/h_squat.log && python3 -c "import sys; sys.exit(0 if abs($K-1.9)<0.15 and abs($H+1.0)<0.15 else 1)" \
  && pass "12.4 Gazebo physics squat" "target knee 1.9/hip -1.0 -> knee=$K hip=$H (on stand)" || fail "12.4 Gazebo physics squat" "$(cat /tmp/h_squat.log | tail -1) knee=$K hip=$H"
echo "RESULT: $((N-FAIL))/$N passed"
exit $FAIL
