#!/usr/bin/env bash
# Start RViz 2 (optionally with a config file). Usage: start_rviz.sh [file.rviz]
set -euo pipefail; source "$(dirname "$0")/_common.sh"; ros_env; need_display
need rviz2 "Install ros-jazzy-rviz2."
if [ $# -gt 0 ]; then exec rviz2 -d "$1"; else exec rviz2; fi
