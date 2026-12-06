#!/usr/bin/env bash
# Build the lab ROS 2 workspace (install missing dependencies with rosdep first).
set -euo pipefail; source "$(dirname "$0")/_common.sh"; ros_env
need colcon "Install python3-colcon-common-extensions."
cd "$LAB/ros2_ws"
rosdep install --from-paths src --ignore-src -y -r >/tmp/rosdep_install.log 2>&1 || echo "WARNING: rosdep reported problems (see /tmp/rosdep_install.log)"
colcon build --symlink-install "$@"
echo "Built. New terminals pick this up automatically (or run: source $LAB/ros2_ws/install/setup.bash)"
