# Ubuntu workstation (how every pod is built)

There is no hand-installed machine. Each session the skill creates a pod from the official image
**`osrf/ros:jazzy-desktop-full`** (Ubuntu 24.04 "noble", x86_64, ROS 2 Jazzy desktop-full preinstalled) and runs
idempotent layers from `~/.claude/skills/robotics-lab/pod/`:

| Step | Script | What it does | Verified by |
|---|---|---|---|
| boot | `boot_cmd.sh` (container command) | installs `openssh-server` + `rsync`, writes your public key, disables password login, starts sshd | SSH works; `check_environment.sh` "Remote: SSH" |
| 1 | `10_base.sh` | checks Ubuntu 24.04 + x86_64 (refuses otherwise); installs build-essential, gcc/g++ 13, cmake 3.28, git, python3.12 venv/pip, gdb, ccache, XFCE, TigerVNC, Mesa, Vulkan loader, imagemagick; creates `~/robotics_lab/*`; sets `/etc/profile.d/50-robotics-lab.sh` (ROS sourced, `DISPLAY=:1`, scripts in PATH); on GPU pods writes the NVIDIA Vulkan/EGL ICD files | `check_environment.sh` Ubuntu/Python/GCC/CMake/Git |
| 2 | `20_desktop.sh` | XFCE on TigerVNC display `:1`, **localhost only**, password from the Mac's `~/.robotics-lab/vnc.env` | "Remote: desktop" row |
| 3 | `30_ros_stack.sh` | ROS 2 extras (see ros2_setup.md), rosdep init/update | ROS rows |
| 4 | `40_isaac.sh` (GPU only) | Isaac Sim 6.2 + Isaac Lab 3.0 in `/root/env_isaaclab` | Isaac rows |

Measured on 2026-12-06: Ubuntu 24.04.4 LTS, kernel from the host, Python 3.12.3, GCC 13.3.0, CMake 3.28.3,
git 2.43.0. CPU pod: 8 vCPU / 32 GB RAM / 80 GB container disk. GPU pod: RTX PRO 4500 Blackwell 32 GB,
16–28 vCPU, 61–62 GB RAM, 100 GB disk.

## Directory layout (`~/robotics_lab`, synced with your Mac)
```
ros2_ws/src/        lab_basics_py, lab_basics_cpp, lab_diffbot, lab_arm, lab_humanoid
gazebo_ws/          your own worlds/models (empty to start)
urdf_models/        loose URDF/xacro experiments
robot_projects/     anything else
mobile_robot/maps/  saved SLAM maps (lab_world.pgm/.yaml)
humanoid_robot/     humanoid design notes, CAD exports
isaac_sim/          isaac_ros2_check.py (Isaac + ROS 2 bridge demo)
isaac_lab/          your Isaac Lab tasks/experiments
servo_motor_design/ actuator sizing sheets
scripts/            daily scripts + tests/ (the verification suites)
datasets/           large data (NOT synced back to the Mac, not in git)
documentation/      these docs, screenshots/, test_results/
backups/            local tar.gz backups (not in git)
```
