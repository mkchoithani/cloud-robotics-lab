---
name: robotics-lab
description: Start, save, verify or destroy the user's disposable cloud robotics lab on Runpod (Ubuntu 24.04 + ROS 2 Jazzy + Gazebo Harmonic + RViz + ros2_control + Nav2/SLAM on a CPU pod; plus Isaac Sim 6.2 + Isaac Lab 3.0 on an RTX GPU pod). Use when the user says "start my robotics lab", "start my lab with GPU", "save my lab", "destroy/stop my lab", "check my lab", or wants to work on ROS 2, Gazebo, Isaac or the humanoid project in the cloud. Supersedes the older isaac-runpod skill.
---

# Disposable cloud robotics lab

**Model:** pods are created per session and **terminated** at the end ($0 idle). The user's work lives on the
Mac in `~/robotics_lab` (git repo, source of truth). Everything is rebuilt from scripts in this skill.
Verified end to end on 2026-12-06 (test results in `~/robotics_lab/documentation/test_results/`).

Files:
- `bin/lab.sh`: Mac-side controller: `connect | provision | push | save | verify | status` (and `up | down` if a Runpod API key exists)
- `bin/lab-ssh-config.py`: writes `Host lab-cpu` / `Host lab-gpu` in `~/.ssh/config` (VNC forward 5901 / 5902)
- `pod/boot_cmd.sh`: container command (installs sshd + rsync, key-only SSH)
- `pod/10_base.sh` → `20_desktop.sh` → `30_ros_stack.sh` → `40_isaac.sh` (GPU only): idempotent setup layers
- Secrets on the Mac: `~/.robotics-lab/vnc.env` (VNC password), optional `~/.robotics-lab/api_key`. Never in git.

The user wants to **learn by doing**: after setup, give step-by-step commands with explanations; don't run their learning exercises for them.

## Start ("start my robotics lab" = CPU; "... with GPU" = GPU)
Load `runpod:runpod-mcp` first (Runpod rules: quote the price, read back every write).
1. **Quote** the price from a live read, then create (the request is the go):
   - CPU: `list-cpu-types` → `cpu3g`, 8 vCPU (32 GB RAM), Secure, about **$0.32/hr**.
   - GPU: `get-capacity` for RTX classes. **Never A100/H100/H200/B200** (no RT cores) and no MIG slices.
     Preferred order: RTX PRO 4500 Blackwell (32 GB, ~$0.72/hr secure; verified), RTX 4090, RTX 5090, L40S,
     RTX 6000 Ada, RTX PRO 6000 (96 GB, ~$2.69/hr). On a 400 "no instances", try the other cloud, then the next GPU.
2. `create-pod` body (exactly):
   - `name`: `lab-cpu` or `lab-gpu`
   - `image`: `osrf/ros:jazzy-desktop-full`
   - `ports`: `["22/tcp"]`
   - `entrypoint`: `["/bin/bash","-c"]`, `cmd`: `[<contents of pod/boot_cmd.sh>]`
   - `env.PUBLIC_KEY`: contents of `~/.ssh/id_ed25519.pub`
   - CPU: `cloud: SECURE`, `cpu: {id: cpu3g, vcpuCount: 8}`, `disk: 80`
   - GPU: `gpu: {id, count: 1, minCudaVersion: "13.2"}`, `disk: 100`, plus env
     `NVIDIA_DRIVER_CAPABILITIES=all ACCEPT_EULA=Y PRIVACY_CONSENT=Y OMNI_KIT_ALLOW_ROOT=1`
3. Poll `get-pod` until `ssh.direct` has a host and port (image pull: 1–8 min; never create a second pod meanwhile).
4. `~/.claude/skills/robotics-lab/bin/lab.sh connect <cpu|gpu> <ip> <port>`
5. `lab.sh provision <cpu|gpu>` (run it in the background; it prints [1/5]…[5/5]):
   - CPU ≈ 10–15 min. GPU ≈ 20–25 min: Isaac Sim 6.2 is a ~15 GB download.
   - Ends with `check_environment.sh`, which must show **0 FAIL**.
6. Tell the user:
   - **VS Code:** Remote-SSH → `lab-cpu`/`lab-gpu` → Open Folder `/root/robotics_lab`.
   - **3D view:** on the **Mac** run `ssh lab-cpu`, then Finder Cmd+K `vnc://localhost:5901` (GPU: 5902). The password is in `~/.robotics-lab/vnc.env`; point to the file, don't paste the password.
   - The pod id, its hourly price, and "say *save and destroy my lab* when done".

## Save ("save my lab")
`lab.sh save <cpu|gpu>`: rsyncs `/root/robotics_lab` back to the Mac (excluding build/install/log/datasets) and commits it with git.
Report the commit hash.

## Destroy ("save and destroy my lab", "stop my lab")
1. `lab.sh save <kind>` first. If the save fails, tell the user and ask before terminating.
2. `delete-pod` for the pods **this conversation created or the user named**. Then `list-pods` to confirm they're gone.
3. `python3 bin/lab-ssh-config.py --remove lab-<kind>`.
4. Report: pods gone, $0 running, last commit hash.

## Verify ("check my lab")
`lab.sh verify <kind>` gives the component table. `lab.sh verify <kind> --full` also runs every demo suite:
- ROS basics 10/10
- Gazebo diffbot 11/11
- arm + ros2_control 9/9
- Nav2/SLAM/AMCL
- humanoid 4/4
- GPU only: Isaac

## Daily scripts on the pod (in PATH): `~/robotics_lab/scripts/`
- `start_desktop.sh`, `start_ros2.sh`, `build_ros2.sh`
- `start_gazebo.sh [world]`, `start_rviz.sh [cfg]`
- `start_mobile_robot.sh sim|slam|nav`, `start_humanoid.sh mock|gazebo|sliders`
- `start_isaac_sim.sh`, `start_isaac_lab.sh train|play|list`
- `check_environment.sh [--full]`, `backup_projects.sh`

## Gotchas (all hit for real; details in documentation/troubleshooting.md)
- **Isaac Sim 5.1 crashes on driver 595** (the whole Runpod RTX fleet now). Use **Isaac Sim 6.2 + Isaac Lab 3.0** (`40_isaac.sh`).
- **Isaac Lab 3.0 flags:** `--viz none` (headless) / `--viz kit` (window); there is no `--headless`. Task names have **no** `-v0` suffix in 3.0, e.g. `Isaac-Cartpole-Direct` (list them with `start_isaac_lab.sh list`).
- **Isaac Sim 6.2 Python API:** URDF import is `URDFImporter(URDFImporterConfig(...)).import_urdf()` → USD → `add_reference_to_stage`, then select the `Physics` variant `physx`. The bridge needs `ROS_DISTRO=jazzy` + `LD_LIBRARY_PATH=/root/env_isaaclab/lib/python3.12/site-packages/isaacsim/exts/isaacsim.ros2.core/jazzy/lib`. Headless sims outrun real time, so loop on wall-clock time when ROS must talk to them, and step with `world.step(render=True)`: only a full app update evaluates OmniGraph, so with `render=False` the bridge publishes nothing. Working example: `~/robotics_lab/isaac_sim/isaac_ros2_check.py`.
- **Isaac Lab 3.0 training:** `scripts/reinforcement_learning/train.py --rl_library rsl_rl --task Isaac-Cartpole-Direct --viz none`.
- **Isaac environment:** run Isaac from a shell **without** `/opt/ros/jazzy` sourced, so the bundled Jazzy bridge is used. Use the same `ROS_DOMAIN_ID` as the ROS side.
- **SSH over the tunnel:** scripted SSH calls use `-o ClearAllForwardings=yes`, because the VNC LocalForward clashes.
- **Gazebo:**
  - A sensor link needs `<inertial>`, or Gazebo drops it.
  - DiffDrive keeps the last `cmd_vel`, so always publish a zero Twist to stop.
  - Run one Gazebo at a time: Gazebo transport ignores `ROS_DOMAIN_ID`. Tests set a unique `GZ_PARTITION` (a stray simulator once made a test pass falsely).
- **Packages:**
  - Any xacro warning on stderr breaks `Command(['xacro', …])` in launch files.
  - `package.xml` emails need a TLD.
  - Python scripts installed with `--symlink-install` must be `chmod +x` in `src/`.
- **Remote desktop:** no UDP on Runpod, so NVIDIA's WebRTC client is impossible. The desktop is TigerVNC on localhost, reached through the SSH tunnel.
- **`pkill -f <pattern>`** run over `ssh '…'` can kill its own SSH command. Use `pgrep -f '[p]attern'` and `kill`.
- **Launch files:** an `IncludeLaunchDescription` with `launch_arguments` overwrites same-named arguments in the parent file. Wrap includes in `GroupAction(scoped=True, …)`; this is what made RViz silently not start.
- **`lab.sh push`/`save`** use `rsync --update`, so a file edited on the Mac after the last push is never overwritten by an older pod copy.
- **Image download speed varies by data center:** in EU-RO-1 the Isaac pip install took about 9 minutes, in EUR-IS-1 it was noticeably slower.
