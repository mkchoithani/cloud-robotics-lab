# Shared helpers for robotics_lab scripts (sourced, not executed).
LAB=${ROBOTICS_LAB:-$HOME/robotics_lab}
die(){ echo "ERROR: $*" >&2; exit 1; }
need(){ command -v "$1" >/dev/null 2>&1 || die "'$1' not found. $2"; }
ros_env(){ [ -f /opt/ros/jazzy/setup.bash ] || die "ROS 2 Jazzy is not installed (/opt/ros/jazzy missing). Rebuild the pod with the robotics-lab skill."
  set +u; source /opt/ros/jazzy/setup.bash; [ -f "$LAB/ros2_ws/install/setup.bash" ] && source "$LAB/ros2_ws/install/setup.bash"; set -u; }
need_ws(){ [ -f "$LAB/ros2_ws/install/setup.bash" ] || die "Workspace not built. Run: build_ros2.sh"; }
need_display(){ export DISPLAY=${DISPLAY:-:1}
  xdpyinfo -display "$DISPLAY" >/dev/null 2>&1 || die "No desktop on $DISPLAY. Start it with: start_desktop.sh (then connect from the Mac with Screen Sharing)"; }
is_gpu(){ command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi -L >/dev/null 2>&1; }
