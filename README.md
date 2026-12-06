# robotics_lab

Your cloud robotics laboratory: ROS 2 Jazzy, Gazebo Harmonic, RViz 2, ros2_control, Nav2/SLAM, Isaac Sim 6.2,
Isaac Lab 3.0 and a starter humanoid. The source of truth is **this folder on your Mac** (a git repo).
Cloud machines are created per session and destroyed afterwards ($0 when idle).

## Everyday use (ask Claude)
| Say | What happens |
|---|---|
| **"start my robotics lab"** | CPU workstation (~$0.32/hr, ~10–15 min to build): ROS 2 + Gazebo + RViz + Nav2 + ros2_control |
| **"start my robotics lab with GPU"** | RTX GPU pod (~$0.72/hr, ~20–25 min): the same + Isaac Sim + Isaac Lab |
| **"save my lab"** | pulls this folder back from the pod and git-commits it on the Mac |
| **"save and destroy my lab"** | save, then terminate the pod(s); billing back to $0 |
| **"check my lab"** | runs `scripts/check_environment.sh` (PASS / FAIL / NOT INSTALLED / NOT APPLICABLE) |

Then connect:
- **VS Code**: Remote-SSH → `lab-cpu` (or `lab-gpu`) → Open Folder `/root/robotics_lab`.
- **3D windows**: in the Mac Terminal run `ssh lab-cpu`, then Finder → Cmd+K → `vnc://localhost:5901`
  (lab-gpu: 5902). The password is in `~/.robotics-lab/vnc.env`.

## What's inside
| Path | Contents |
|---|---|
| `ros2_ws/src/lab_basics_py`, `lab_basics_cpp` | first ROS 2 nodes (publisher/subscriber) |
| `ros2_ws/src/lab_diffbot` | differential-drive robot: camera, LiDAR, IMU; Gazebo world; bridge; SLAM, Nav2, AMCL, EKF configs |
| `ros2_ws/src/lab_arm` | 2-link arm with every joint type; RViz mode; Gazebo + ros2_control (position/velocity/effort) |
| `ros2_ws/src/lab_humanoid` | 21-DoF starter humanoid; mock hardware, Gazebo (stand), pose demos |
| `isaac_sim/isaac_ros2_check.py` | Isaac Sim scene + URDF import + camera + ROS 2 bridge demo |
| `mobile_robot/maps/` | saved SLAM map |
| `scripts/` | `start_*.sh`, `build_ros2.sh`, `check_environment.sh`, `backup_projects.sh`, `tests/` |
| `documentation/` | setup guides, architecture, troubleshooting, costs, **60-day roadmap**, screenshots, test results |

Start with `documentation/learning_roadmap_60_days.md`.
