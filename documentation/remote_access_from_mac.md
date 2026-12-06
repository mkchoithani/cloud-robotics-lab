# Remote access from your Mac

Everything goes through **one SSH key** (`~/.ssh/id_ed25519`, already registered on your Runpod account).
Pods expose **only port 22 (SSH)**. The graphical desktop is never public: it listens on the pod's
localhost and reaches your Mac through the SSH tunnel.

| You want | Use | How |
|---|---|---|
| Terminal | Mac Terminal | `ssh lab-cpu` (or `ssh lab-gpu`) |
| Code, build, debug, logs, Git | **VS Code Remote-SSH** | Cmd+Shift+P → *Remote-SSH: Connect to Host* → `lab-cpu` → Open Folder `/root/robotics_lab` |
| Gazebo / RViz / Isaac Sim windows | **macOS Screen Sharing** over SSH | keep `ssh lab-cpu` open, then Finder → Cmd+K → `vnc://localhost:5901` (lab-gpu: `vnc://localhost:5902`) |
| Copy files | `scp` / `rsync` / VS Code drag-and-drop | e.g. `scp lab-cpu:/root/robotics_lab/mobile_robot/maps/lab_world.pgm ~/Desktop/` |
| Save your work to the Mac | skill / `lab.sh save cpu` | pulls `~/robotics_lab` back and makes a git commit on the Mac |

The `lab-cpu` / `lab-gpu` entries in `~/.ssh/config` are written by the skill (`bin/lab-ssh-config.py`)
because IP and port change every time a pod is created. The VNC password is in `~/.robotics-lab/vnc.env` on the Mac.

## Which terminal am I in?
- `root@<hash>:~#` → the **pod** (Linux, GPU/CPU in the cloud). ROS 2, Gazebo and Isaac commands go here.
- `you@Your-Mac ~ %` → your **Mac**. Only `ssh`, `scp` and the skill run here.

## VS Code tips
- Install the **C/C++**, **Python** and **ROS** extensions *in the remote* (VS Code offers "Install in SSH: lab-cpu").
- Open `/root/robotics_lab` as the folder. The integrated terminal already has ROS 2 Jazzy and the workspace sourced,
  and `DISPLAY=:1`, so GUI apps you launch appear in Screen Sharing.
- Build: `build_ros2.sh` (or Terminal → Run Build Task with colcon). Logs: `~/.ros/log/` and `ros2_ws/log/`.
- Debugging C++: build with `colcon build --cmake-args -DCMAKE_BUILD_TYPE=Debug`, then use the C/C++ debugger (gdb is installed).
- Debugging Python nodes: the Python extension's debugger attaches to `ros2 run` scripts (`--ros-args` work as normal args).

## Graphics options evaluated
| Option | Verdict | Why |
|---|---|---|
| **TigerVNC + XFCE, tunnelled over SSH → macOS Screen Sharing** | **Used** | Built into macOS, encrypted by SSH, no public port. Verified with Gazebo GUI + RViz (screenshots in `screenshots/`). |
| KasmVNC web desktop (used in the earlier Isaac-only setup) | Not used | Needs a public HTTP port; Safari can't authenticate its WebSocket. |
| NoMachine | Optional upgrade | Smoother video than VNC; free edition works over an SSH tunnel (port 4000). Not installed by default to keep rebuilds fast. |
| NICE DCV | Not used | Needs a paid licence outside AWS EC2. |
| Isaac Sim WebRTC streaming client | **Not possible on Runpod** | It needs UDP. Runpod pods only expose TCP/HTTP (Runpod docs, "Expose ports"). Use Screen Sharing instead. |
| "Just SSH -X" | No | X11 forwarding of OpenGL/Vulkan apps over the internet is unusably slow and unsupported by Isaac Sim. |

Performance notes: the CPU pod renders with Mesa `llvmpipe` (software OpenGL). Gazebo ran at ~99% real time with
the lab world. On the GPU pod, Isaac Sim renders on the RTX GPU (Vulkan) and the desktop shows the result.

## Security checklist (what the skill enforces)
- SSH: key-only (`PasswordAuthentication no`), root login only with a key.
- Only `22/tcp` is exposed. VNC binds to `127.0.0.1:5901` (verified by `check_environment.sh`).
- No API keys or passwords in `~/robotics_lab` (git). Secrets live in `~/.robotics-lab/` on the Mac (chmod 700).
- Pods are destroyed after each session, so nothing is left listening.
