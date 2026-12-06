#!/usr/bin/env bash
# Phase 3 tests: ROS 2 Jazzy CLI, discovery, pub/sub, service, action, custom Python + C++ nodes.
# Prints PASS/FAIL per test; exit code = number of failures.
set -u
set +u; source /opt/ros/jazzy/setup.bash; [ -f "$HOME/robotics_lab/ros2_ws/install/setup.bash" ] && source "$HOME/robotics_lab/ros2_ws/install/setup.bash"; set -u
export ROS_DOMAIN_ID=${TEST_DOMAIN:-42}   # isolated domain so tests don't see other nodes
FAIL=0; T=$(mktemp -d)
pass(){ printf 'PASS  %-34s %s\n' "$1" "$2"; }
fail(){ printf 'FAIL  %-34s %s\n' "$1" "$2"; FAIL=$((FAIL+1)); }
cleanup(){ pkill -f "$T" 2>/dev/null; kill $(jobs -p) 2>/dev/null; wait 2>/dev/null; rm -rf "$T"; }
trap cleanup EXIT
bg(){ ( exec "$@" ) >"$T/$1_$RANDOM.log" 2>&1 & }

[ "${ROS_DISTRO:-}" = jazzy ] && pass "1 ROS 2 version" "ROS_DISTRO=jazzy, rclcpp $(ros2 pkg xml rclcpp -t version 2>/dev/null)" || fail "1 ROS 2 version" "ROS_DISTRO=${ROS_DISTRO:-unset}"
[ -n "${AMENT_PREFIX_PATH:-}" ] && echo "$AMENT_PREFIX_PATH" | grep -q /opt/ros/jazzy && pass "2 ROS 2 environment" "AMENT_PREFIX_PATH ok, RMW=${RMW_IMPLEMENTATION:-default}" || fail "2 ROS 2 environment" "AMENT_PREFIX_PATH missing /opt/ros/jazzy"
N=$(ros2 pkg list 2>/dev/null | wc -l); [ "$N" -gt 100 ] && pass "3 ROS 2 CLI" "ros2 pkg list -> $N packages" || fail "3 ROS 2 CLI" "only $N packages"

ros2 daemon stop >/dev/null 2>&1; ros2 daemon start >/dev/null 2>&1
bg ros2 run demo_nodes_cpp talker
sleep 4
ros2 node list 2>/dev/null | grep -q '^/talker$' && pass "4 Node discovery" "/talker found" || fail "4 Node discovery" "$(ros2 node list 2>&1 | tr '\n' ' ')"
ros2 topic list 2>/dev/null | grep -q '^/chatter$' && pass "5 Topic discovery" "/chatter found" || fail "5 Topic discovery" "no /chatter"
M=$(timeout 10 ros2 topic echo --once /chatter std_msgs/msg/String 2>/dev/null | head -1)
echo "$M" | grep -q 'Hello World' && pass "6 Publisher/subscriber" "received: ${M#data: }" || fail "6 Publisher/subscriber" "nothing received"

bg ros2 run demo_nodes_cpp add_two_ints_server
sleep 3
R=$(timeout 15 ros2 service call /add_two_ints example_interfaces/srv/AddTwoInts "{a: 2, b: 3}" 2>&1)
echo "$R" | grep -q 'sum=5' && pass "7 Service communication" "2 + 3 -> sum=5" || fail "7 Service communication" "$(echo "$R" | tail -1)"

bg ros2 run action_tutorials_cpp fibonacci_action_server
sleep 3
A=$(timeout 30 ros2 action send_goal /fibonacci action_tutorials_interfaces/action/Fibonacci "{order: 5}" 2>&1)
echo "$A" | grep -q 'SUCCEEDED' && pass "8 Action communication" "Fibonacci(5) -> $(echo "$A" | grep -A1 sequence | tail -1 | xargs)" || fail "8 Action communication" "$(echo "$A" | tail -2 | tr '\n' ' ')"

bg ros2 run lab_basics_py talker
bg ros2 run lab_basics_py listener
sleep 5
grep -hq 'heard: hello from python' "$T"/ros2_*.log && pass "9 Python node (custom pkg)" "lab_basics_py talker -> listener" || fail "9 Python node (custom pkg)" "listener heard nothing"

bg ros2 run lab_basics_cpp talker
bg ros2 run lab_basics_cpp listener
sleep 5
grep -hq 'heard: hello from c++' "$T"/ros2_*.log && pass "10 C++ node (custom pkg)" "lab_basics_cpp talker -> listener" || fail "10 C++ node (custom pkg)" "listener heard nothing"

echo "RESULT: $((10-FAIL))/10 passed"
exit $FAIL
