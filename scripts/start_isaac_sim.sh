#!/usr/bin/env bash
# Start Isaac Sim 6.2 (GPU pod only) on the shared desktop. Usage: start_isaac_sim.sh [extra isaacsim args]
# ROS 2: Isaac Sim uses its bundled Jazzy libraries; run it from a shell WITHOUT /opt/ros sourced.
set -euo pipefail; source "$(dirname "$0")/_common.sh"
is_gpu || die "No NVIDIA GPU here. Isaac Sim needs the GPU pod (ask Claude: 'start my robotics lab with GPU')."
[ -x /root/env_isaaclab/bin/isaacsim ] || die "Isaac Sim not installed. Run pod setup 40_isaac.sh."
need_display
# bundled Jazzy libs for the ROS 2 bridge (Isaac Sim docs: set ROS_DISTRO + LD_LIBRARY_PATH once per terminal)
env -u AMENT_PREFIX_PATH -u PYTHONPATH -u CMAKE_PREFIX_PATH \
  ROS_DISTRO=jazzy LD_LIBRARY_PATH=/root/env_isaaclab/lib/python3.12/site-packages/isaacsim/exts/isaacsim.ros2.core/jazzy/lib \
  OMNI_KIT_ACCEPT_EULA=YES OMNI_KIT_ALLOW_ROOT=1 RMW_IMPLEMENTATION=rmw_fastrtps_cpp \
  /root/env_isaaclab/bin/isaacsim isaacsim.exp.full --allow-root "$@"
