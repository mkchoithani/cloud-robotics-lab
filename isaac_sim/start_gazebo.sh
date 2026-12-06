#!/usr/bin/env bash
# Start Gazebo Harmonic with a world (default: the lab world). Usage: start_gazebo.sh [world.sdf]
set -euo pipefail; source "$(dirname "$0")/_common.sh"; ros_env; need_display
need gz "Install ros-jazzy-ros-gz (Gazebo Harmonic)."
W=${1:-$(ros2 pkg prefix lab_diffbot 2>/dev/null)/share/lab_diffbot/worlds/lab_world.sdf}
[ -f "$W" ] || die "World file not found: $W"
exec gz sim -r "$W"
