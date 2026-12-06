#!/usr/bin/env bash
# Open a shell with ROS 2 Jazzy + the lab workspace sourced, and show a quick status.
set -euo pipefail; source "$(dirname "$0")/_common.sh"; ros_env
echo "ROS_DISTRO=$ROS_DISTRO  ROS_DOMAIN_ID=${ROS_DOMAIN_ID:-0}  packages=$(ros2 pkg list | wc -l)"
echo "Lab packages: $(ros2 pkg list | grep '^lab_' | tr '\n' ' ')"
exec bash --rcfile <(echo 'source ~/.bashrc; PS1="(ros2-jazzy) $PS1"')
