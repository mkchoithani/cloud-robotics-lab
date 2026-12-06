#!/usr/bin/env bash
# 30_ros_stack.sh — ROS 2 Jazzy extras on top of osrf/ros:jazzy-desktop-full.
# Gazebo Harmonic comes through the official ROS 2 Jazzy pairing (ros_gz + gz vendor packages),
# not Gazebo Classic. Verifies each package exists in the apt index before installing.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
log(){ echo "[30_ros] $(date +%T) $*"; }
[ -f /opt/ros/jazzy/setup.bash ] || { echo "ERROR: /opt/ros/jazzy missing (expected osrf/ros:jazzy-desktop-full)"; exit 1; }

PKGS=(
  ros-dev-tools python3-colcon-common-extensions python3-rosdep python3-vcstool
  ros-jazzy-desktop-full
  ros-jazzy-ros-gz ros-jazzy-ros-gz-sim ros-jazzy-ros-gz-bridge ros-jazzy-ros-gz-image ros-jazzy-ros-gz-interfaces
  ros-jazzy-gz-ros2-control
  ros-jazzy-ros2-control ros-jazzy-ros2-controllers ros-jazzy-controller-manager
  ros-jazzy-joint-state-broadcaster ros-jazzy-joint-trajectory-controller
  ros-jazzy-position-controllers ros-jazzy-velocity-controllers ros-jazzy-effort-controllers ros-jazzy-diff-drive-controller
  ros-jazzy-robot-state-publisher ros-jazzy-joint-state-publisher ros-jazzy-joint-state-publisher-gui
  liburdfdom-tools ros-jazzy-xacro ros-jazzy-urdf ros-jazzy-urdfdom-py ros-jazzy-tf2-tools ros-jazzy-tf2-ros
  ros-jazzy-rviz2 ros-jazzy-rqt ros-jazzy-rqt-common-plugins ros-jazzy-rqt-graph ros-jazzy-rqt-joint-trajectory-controller
  ros-jazzy-navigation2 ros-jazzy-nav2-bringup ros-jazzy-nav2-minimal-tb3-sim
  ros-jazzy-slam-toolbox ros-jazzy-robot-localization
  ros-jazzy-teleop-twist-keyboard ros-jazzy-twist-mux
  ros-jazzy-demo-nodes-cpp ros-jazzy-demo-nodes-py ros-jazzy-action-tutorials-cpp ros-jazzy-action-tutorials-py ros-jazzy-example-interfaces
)
apt-get update -qq
AVAIL=(); MISSING=()
for p in "${PKGS[@]}"; do
  if apt-cache show "$p" >/dev/null 2>&1; then AVAIL+=("$p"); else MISSING+=("$p"); fi
done
[ ${#MISSING[@]} -eq 0 ] || log "NOT in apt index (skipped, check names): ${MISSING[*]}"
log "installing ${#AVAIL[@]} packages"
apt-get install -y -qq --no-install-recommends "${AVAIL[@]}" > /var/log/lab-30_ros.apt.log 2>&1 \
  || { tail -40 /var/log/lab-30_ros.apt.log; exit 1; }

# rosdep (the base image usually ships the sources list already)
[ -f /etc/ros/rosdep/sources.list.d/20-default.list ] || rosdep init >/dev/null 2>&1 || true
rosdep update --rosdistro jazzy >/var/log/lab-rosdep.log 2>&1 || log "WARNING: rosdep update failed (see /var/log/lab-rosdep.log)"

set +u; . /opt/ros/jazzy/setup.bash; set -u
log "gz: $(gz sim --version 2>/dev/null | head -1 || echo 'gz not found')"
log "ros2 packages installed: $(ros2 pkg list | wc -l)"
log "done"
