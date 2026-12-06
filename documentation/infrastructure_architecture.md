# Infrastructure architecture

## Design principle: disposable compute, durable work
Pods are created when you work and **terminated** when you stop. Nothing stays running and nothing bills
while you're away ($0 idle). Your work lives in `~/robotics_lab` **on your Mac** (a git repository).
The `robotics-lab` Claude skill rebuilds the whole environment from scripts in ~10–25 minutes.

```
 Mac (source of truth)                                     Runpod (created on demand, destroyed after)
 ┌──────────────────────────────┐   SSH key only (22/tcp)  ┌────────────────────────────────────────────┐
 │ ~/robotics_lab  (git)        │ ── lab.sh push ────────▶ │ lab-cpu: CPU pod, 8 vCPU / 32 GB RAM        │
 │ ~/.claude/skills/robotics-lab│ ◀─ lab.sh save ───────── │   osrf/ros:jazzy-desktop-full (Ubuntu 24.04)│
 │   SKILL.md, bin/lab.sh,      │                          │   + ROS 2 Jazzy desktop-full, Gazebo Harmonic│
 │   pod/10..40_*.sh            │   VS Code Remote-SSH     │   + ros2_control, Nav2, SLAM Toolbox, RViz2  │
 │ ~/.robotics-lab (secrets)    │   Screen Sharing over    │   + XFCE/TigerVNC on localhost:5901          │
 │ ~/.ssh/config lab-cpu/lab-gpu│   the SSH tunnel         ├────────────────────────────────────────────┤
 └──────────────────────────────┘                          │ lab-gpu: RTX GPU pod (only when needed)     │
                                                           │   same image + same ROS/Gazebo stack        │
                                                           │   + Isaac Sim 6.2.0 + Isaac Lab 3.0.0 (venv) │
                                                           └────────────────────────────────────────────┘
```

## Why two pod types, one software stack
- **CPU pod** ($0.32/hr): everything ROS 2 + Gazebo. No GPU needed; Gazebo renders sensors with Mesa llvmpipe.
- **GPU pod** ($0.72/hr, RTX PRO 4500 32 GB; alternatives RTX 4090/5090, L40S, RTX 6000 Ada, RTX PRO 6000):
  the same ROS 2/Gazebo stack **plus** Isaac Sim and Isaac Lab, so ROS 2 ↔ Gazebo ↔ Isaac Sim can talk locally
  over DDS on one machine (Phase 11). Use it only for Isaac work.
- Both start from the same official image (`osrf/ros:jazzy-desktop-full`) and the same setup scripts, so the
  environment is identical and reproducible.

## Versions (verified by tests in `documentation/test_results/`)
| Component | Version |
|---|---|
| OS | Ubuntu 24.04.4 LTS, x86_64 |
| ROS 2 | Jazzy (rclcpp 28.1.21), ~455 packages |
| Gazebo | Harmonic (Gazebo Sim 8.11.0) via `ros_gz` |
| Python | 3.12 |
| Isaac Sim | 6.2.0.0 (pip, NVIDIA PyPI) |
| Isaac Lab | 3.0.0 (git `release/3.0.0`), torch 2.11.0+cu130 |
| GPU driver on Runpod RTX hosts | 595.112.07 (Isaac Sim 6.2 recommends ≥ 595.58.03) |

## Why not keep a persistent cloud disk?
You chose fully disposable (option A). A network volume would add $3.50–10.50/month and pin you to one
data centre (limiting GPU choice). The trade-off is rebuild time (CPU ~10–15 min, GPU ~20–25 min).
A future speed-up is a prebuilt Docker image with everything installed (needs a free Docker Hub/GHCR account).

## Why Isaac Sim 6.2 and not 5.1?
Runpod's RTX fleet moved to NVIDIA driver 595 (CUDA 13.2). Isaac Sim 5.1 crashes in its RTX renderer on
that driver (seen on an A40). Isaac Sim 6.2 officially recommends driver 595.58.03 and rendered correctly in
our tests on an RTX PRO 4500 Blackwell (driver 595.112.07).

## Rules the skill follows
- Never create paid resources without your approval; quote the hourly price first.
- Only touch pods it created; terminate them at the end of a session and confirm with a read-back.
- No public ports except SSH; no credentials in git.
