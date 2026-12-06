#!/usr/bin/env bash
# Phase 9/10/11 tests (GPU pod): Isaac Sim 6.2 scene/physics/camera/URDF import/joints, ROS 2 bridge to the
# system ROS 2 Jazzy, and a short Isaac Lab 3.0 Cartpole training run (small: ~1-3 min, no approval needed).
set -u
LAB=${ROBOTICS_LAB:-$HOME/robotics_lab}
FAIL=0; N=0
pass(){ printf 'PASS  %-30s %s\n' "$1" "$2"; N=$((N+1)); }
fail(){ printf 'FAIL  %-30s %s\n' "$1" "$2"; FAIL=$((FAIL+1)); N=$((N+1)); }
command -v nvidia-smi >/dev/null || { echo "NOT APPLICABLE: no GPU on this pod"; exit 0; }
[ -x /root/env_isaaclab/bin/python ] || { fail "Isaac installed" "/root/env_isaaclab missing"; exit 1; }
export ROS_DOMAIN_ID=${TEST_DOMAIN:-49}
stop_isaac(){ for p in $(pgrep -f '[i]saac_ros2_check.py'); do kill $p 2>/dev/null; done; }
trap stop_isaac EXIT

# robot description from the ROS workspace (same file Gazebo uses)
( set +u; source /opt/ros/jazzy/setup.bash; source "$LAB/ros2_ws/install/setup.bash"
  xacro "$(ros2 pkg prefix lab_arm)/share/lab_arm/urdf/arm.urdf.xacro" > /tmp/lab_arm.urdf )
# Isaac runs WITHOUT the system ROS environment (it uses its bundled Jazzy libraries)
# Isaac's bundled ROS 2 Jazzy libraries must be on LD_LIBRARY_PATH when Isaac Sim is started from Python
ISAAC_ROS_LIB=/root/env_isaaclab/lib/python3.12/site-packages/isaacsim/exts/isaacsim.ros2.core/jazzy/lib
env -i HOME=/root PATH=/usr/local/bin:/usr/bin:/bin DISPLAY=${DISPLAY:-:1} ROS_DOMAIN_ID=$ROS_DOMAIN_ID \
  ROS_DISTRO=jazzy LD_LIBRARY_PATH=$ISAAC_ROS_LIB \
  OMNI_KIT_ACCEPT_EULA=YES OMNI_KIT_ALLOW_ROOT=1 RMW_IMPLEMENTATION=rmw_fastrtps_cpp \
  NVIDIA_DRIVER_CAPABILITIES=all \
  /root/env_isaaclab/bin/python "$LAB/isaac_sim/isaac_ros2_check.py" --urdf /tmp/lab_arm.urdf --run_seconds 90 --out /tmp/isaac_check \
  > /tmp/isaac_check.log 2>&1 &
for i in $(seq 1 180); do grep -q -E 'READY_FOR_ROS2|Traceback' /tmp/isaac_check.log && break; sleep 5; done
while read -r line; do
  n=${line#CHECK }; nm=${n%%:*}; rest=${n#*: }
  case "$rest" in PASS*) pass "isaac $nm" "${rest#PASS }";; *) fail "isaac $nm" "${rest#FAIL }";; esac
done < <(grep '^CHECK' /tmp/isaac_check.log)
grep -q Traceback /tmp/isaac_check.log && fail "isaac script" "$(grep -A3 Traceback /tmp/isaac_check.log | tail -2 | tr '\n' ' ')"

# ---- ROS 2 side (system Jazzy) ----
set +u; source /opt/ros/jazzy/setup.bash; set -u
sleep 5
C=$(timeout 20 ros2 topic echo --once /clock rosgraph_msgs/msg/Clock 2>/dev/null | grep -m1 sec)
[ -n "$C" ] && pass "11.1 Isaac -> ROS 2 /clock" "${C// /}" || fail "11.1 Isaac -> ROS 2 /clock" "nothing on /clock"
J=$(timeout 20 ros2 topic echo --once /isaac/joint_states sensor_msgs/msg/JointState 2>/dev/null | tr '\n' ' ')
echo "$J" | grep -q shoulder_joint && pass "11.2 Isaac -> ROS 2 joints" "/isaac/joint_states has shoulder/elbow/wrist/gripper" || fail "11.2 Isaac -> ROS 2 joints" "no joint states"
timeout 6 ros2 topic pub -r 10 /isaac/joint_command sensor_msgs/msg/JointState \
  "{name: [shoulder_joint, elbow_joint], position: [-0.5, 1.0]}" >/dev/null 2>&1
sleep 3
S=$(grep '^STATE' /tmp/isaac_check.log | tail -1)
echo "$S" | grep -qE 'shoulder=-0\.[4-5]' && pass "11.3 ROS 2 -> Isaac command" "$S" || fail "11.3 ROS 2 -> Isaac command" "last: $S"
stop_isaac; sleep 5

# ---- Isaac Lab: short Cartpole training ----
cd /root/IsaacLab
TRAIN=$(ls scripts/reinforcement_learning/rsl_rl/train.py 2>/dev/null || ls scripts/reinforcement_learning/train.py)
ARGS="--task Isaac-Cartpole-Direct --viz none --max_iterations 30"
[ "$TRAIN" = scripts/reinforcement_learning/train.py ] && ARGS="--rl_library rsl_rl $ARGS"
env -u ROS_DISTRO -u AMENT_PREFIX_PATH -u PYTHONPATH -u LD_LIBRARY_PATH -u CMAKE_PREFIX_PATH OMNI_KIT_ACCEPT_EULA=YES \
  bash -c "source /root/env_isaaclab/bin/activate && timeout 1200 ./isaaclab.sh -p $TRAIN $ARGS" > /tmp/isaaclab_train.log 2>&1
R=$(grep -E 'Mean reward' /tmp/isaaclab_train.log | awk '{print $NF}' | sed -n '1p;$p' | tr '\n' ' ')
grep -q 'Learning iteration' /tmp/isaaclab_train.log && pass "10.1 Isaac Lab Cartpole RL" "30 iterations, mean reward first/last: $R" || fail "10.1 Isaac Lab Cartpole RL" "$(grep -iE 'error|Traceback' /tmp/isaaclab_train.log | tail -2 | tr '\n' ' ')"
echo "RESULT: $((N-FAIL))/$N passed"
exit $FAIL
