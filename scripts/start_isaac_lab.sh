#!/usr/bin/env bash
# Run an Isaac Lab 3.0 command (GPU pod only). Examples:
#   start_isaac_lab.sh train Isaac-Cartpole-Direct [--max_iterations 50]      (headless)
#   start_isaac_lab.sh play  Isaac-Cartpole-Direct                            (window on :1)
#   start_isaac_lab.sh list                                                       (list tasks)
#   start_isaac_lab.sh -p scripts/tutorials/00_sim/create_empty.py --viz kit      (any isaaclab.sh args)
set -euo pipefail; source "$(dirname "$0")/_common.sh"
is_gpu || die "No NVIDIA GPU here. Isaac Lab needs the GPU pod."
[ -d /root/IsaacLab ] || die "Isaac Lab not installed. Run pod setup 40_isaac.sh."
export OMNI_KIT_ACCEPT_EULA=YES OMNI_KIT_ALLOW_ROOT=1 DISPLAY=${DISPLAY:-:1}
unset ROS_DISTRO AMENT_PREFIX_PATH PYTHONPATH CMAKE_PREFIX_PATH
source /root/env_isaaclab/bin/activate; cd /root/IsaacLab
case "${1:-}" in
  train) shift; T=$1; shift; exec ./isaaclab.sh -p scripts/reinforcement_learning/train.py --rl_library rsl_rl --task "$T" --viz none "$@" ;;
  play)  shift; T=$1; shift; exec ./isaaclab.sh -p scripts/reinforcement_learning/play.py --rl_library rsl_rl --task "$T" --viz kit "$@" ;;
  list)  exec ./isaaclab.sh -p scripts/environments/list_envs.py ;;
  "")    die "usage: start_isaac_lab.sh train|play <task> | list | <isaaclab.sh args>" ;;
  *)     exec ./isaaclab.sh "$@" ;;
esac
