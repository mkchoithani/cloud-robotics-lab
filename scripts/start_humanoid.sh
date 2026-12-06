#!/usr/bin/env bash
# Humanoid demos. Usage: start_humanoid.sh [mock|gazebo|sliders]
#   mock    : ros2_control with virtual servos + RViz   -> then: ros2 run lab_humanoid pose_demo.py all
#   gazebo  : physics on a test stand (fixed pelvis)    -> then: ros2 run lab_humanoid pose_demo.py all
#   sliders : RViz + joint sliders (explore each joint by hand)
set -euo pipefail; source "$(dirname "$0")/_common.sh"; ros_env; need_ws; need_display
P=$(ros2 pkg prefix lab_humanoid)/share/lab_humanoid
case "${1:-mock}" in
  mock)   exec ros2 launch lab_humanoid mock.launch.py rviz:=true ;;
  gazebo) exec ros2 launch lab_humanoid gazebo.launch.py gui:=true ;;
  sliders) ros2 run robot_state_publisher robot_state_publisher --ros-args -p robot_description:="$(xacro $P/urdf/humanoid.urdf.xacro)" &
           ros2 run joint_state_publisher_gui joint_state_publisher_gui & exec rviz2 -d $P/rviz/humanoid.rviz ;;
  *) die "unknown mode '$1' (use mock, gazebo or sliders)";;
esac
