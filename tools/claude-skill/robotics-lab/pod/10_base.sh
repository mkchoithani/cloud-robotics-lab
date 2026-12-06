#!/usr/bin/env bash
# 10_base.sh — base workstation layer (CPU and GPU pods). Idempotent.
# Base image: osrf/ros:jazzy-desktop-full (Ubuntu 24.04 noble, x86_64, ROS 2 Jazzy desktop-full).
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
log(){ echo "[10_base] $*"; }

. /etc/os-release
[[ "$VERSION_ID" == "24.04" ]] || { echo "ERROR: expected Ubuntu 24.04, found $PRETTY_NAME"; exit 1; }
[[ "$(uname -m)" == "x86_64" ]] || { echo "ERROR: expected x86_64, found $(uname -m)"; exit 1; }
log "OS: $PRETTY_NAME $(uname -m)"

apt-get update -qq
log "installing build tools, dev utilities and remote desktop (XFCE + TigerVNC)"
apt-get install -y -qq --no-install-recommends \
  build-essential gcc g++ cmake git git-lfs gdb pkg-config ccache \
  python3-pip python3-venv python3-dev python-is-python3 \
  curl wget rsync unzip zip jq htop tmux nano vim less tree lsof net-tools iproute2 \
  bash-completion ca-certificates gnupg locales sudo \
  xfce4 xfce4-terminal dbus-x11 x11-xserver-utils xterm \
  tigervnc-standalone-server tigervnc-common tigervnc-tools \
  imagemagick x11-apps x11-utils mesa-utils libgl1-mesa-dri libglx-mesa0 libegl1 libvulkan1 vulkan-tools \
  > /var/log/lab-10_base.apt.log 2>&1 || { tail -30 /var/log/lab-10_base.apt.log; exit 1; }

locale-gen en_US.UTF-8 >/dev/null 2>&1 || true

# NVIDIA Vulkan ICD (GPU pods only). The NVIDIA container runtime mounts the driver
# libraries, but this base image has no ICD manifest, so Vulkan apps (Isaac Sim) can't find the GPU.
if command -v nvidia-smi >/dev/null 2>&1 && ls /usr/lib/x86_64-linux-gnu/libGLX_nvidia.so.0 >/dev/null 2>&1; then
  mkdir -p /etc/vulkan/icd.d /usr/share/glvnd/egl_vendor.d
  [ -f /etc/vulkan/icd.d/nvidia_icd.json ] || cat > /etc/vulkan/icd.d/nvidia_icd.json <<'EOF'
{ "file_format_version" : "1.0.1", "ICD": { "library_path": "libGLX_nvidia.so.0", "api_version" : "1.4" } }
EOF
  [ -f /usr/share/glvnd/egl_vendor.d/10_nvidia.json ] || cat > /usr/share/glvnd/egl_vendor.d/10_nvidia.json <<'EOF'
{ "file_format_version" : "1.0.0", "ICD" : { "library_path" : "libEGL_nvidia.so.0" } }
EOF
  log "GPU: $(nvidia-smi --query-gpu=name,driver_version --format=csv,noheader)"
fi

# Lab directory layout (projects are synced from/to the Mac by the skill)
mkdir -p /root/robotics_lab/{ros2_ws/src,gazebo_ws,urdf_models,robot_projects,mobile_robot,humanoid_robot,isaac_sim,isaac_lab,servo_motor_design,scripts,datasets,documentation,backups}

# Shell environment: ROS + workspace overlay + display for GUI apps launched over SSH/VS Code
cat > /etc/profile.d/50-robotics-lab.sh <<'EOF'
export LANG=en_US.UTF-8
export ROBOTICS_LAB=/root/robotics_lab
export DISPLAY=${DISPLAY:-:1}
export ROS_DOMAIN_ID=${ROS_DOMAIN_ID:-0}
export OMNI_KIT_ALLOW_ROOT=1
[ -f /opt/ros/jazzy/setup.bash ] && . /opt/ros/jazzy/setup.bash
[ -f "$ROBOTICS_LAB/ros2_ws/install/setup.bash" ] && . "$ROBOTICS_LAB/ros2_ws/install/setup.bash"
[ -f /usr/share/colcon_argcomplete/hook/colcon-argcomplete.bash ] && . /usr/share/colcon_argcomplete/hook/colcon-argcomplete.bash
export PATH="$ROBOTICS_LAB/scripts:$PATH"
EOF
grep -q 50-robotics-lab /root/.bashrc 2>/dev/null || echo '. /etc/profile.d/50-robotics-lab.sh' >> /root/.bashrc
grep -q 00-runpod-env /root/.bashrc 2>/dev/null || echo '[ -f /etc/profile.d/00-runpod-env.sh ] && . /etc/profile.d/00-runpod-env.sh' >> /root/.bashrc

# Git identity placeholder (user sets real values; no credentials stored)
git config --global init.defaultBranch main
git config --global --get user.name >/dev/null || git config --global user.name "robotics-lab"
git config --global --get user.email >/dev/null || git config --global user.email "robotics-lab@example.com"

log "done"
