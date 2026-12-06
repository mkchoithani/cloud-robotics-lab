#!/usr/bin/env bash
# Mobile robot demos. Usage: start_mobile_robot.sh [sim|slam|nav]
#   sim  : Gazebo + diffbot + bridge + RViz (drive with: ros2 run teleop_twist_keyboard teleop_twist_keyboard)
#   slam : + SLAM Toolbox + Nav2 + EKF (map while navigating; set goals with RViz "2D Goal Pose")
#   nav  : Nav2 + AMCL on the saved map ($LAB/mobile_robot/maps/lab_world.yaml)
set -euo pipefail; source "$(dirname "$0")/_common.sh"; ros_env; need_ws; need_display
case "${1:-sim}" in
  sim)  exec ros2 launch lab_diffbot sim.launch.py gui:=true rviz:=true ;;
  slam) exec ros2 launch lab_diffbot slam_nav.launch.py gui:=true rviz:=true ;;
  nav)  M="$LAB/mobile_robot/maps/lab_world.yaml"; [ -f "$M" ] || die "No saved map at $M. Run 'slam' first, then: ros2 run nav2_map_server map_saver_cli -f $LAB/mobile_robot/maps/lab_world"
        exec ros2 launch lab_diffbot localization_nav.launch.py gui:=true rviz:=true map:="$M" ;;
  *) die "unknown mode '$1' (use sim, slam or nav)";;
esac
