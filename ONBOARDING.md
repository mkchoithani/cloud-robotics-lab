# Team onboarding: your own disposable cloud robotics lab

Everyone gets an identical lab (Ubuntu 24.04, ROS 2 Jazzy, Gazebo Harmonic, RViz 2, ros2_control, Nav2/SLAM,
and on GPU days Isaac Sim 6.2 + Isaac Lab 3.0), built on demand on Runpod and destroyed after each session.
No GPU needed on your laptop. ~15 minutes of one-time setup.

## 1. What you need
| Need | Notes |
|---|---|
| A Mac (or Linux) with `git`, `rsync`, `ssh`, `python3` | macOS has these built in |
| **Claude Code** (desktop app or CLI) | https://claude.com/claude-code |
| A **Runpod account** with credit | your own, or ask to be added to the team's Runpod organization (shared billing) |
| **VS Code** with the *Remote - SSH* extension | for code, terminal, debugging |

## 2. Get the lab and install the skill
```bash
git clone https://github.com/mkchoithani/cloud-robotics-lab.git ~/robotics_lab
~/robotics_lab/tools/install_skill.sh
```
The installer copies the Claude skill to `~/.claude/skills/robotics-lab` and creates an SSH key if you don't
have one. It prints your **public** key.

## 3. One-time account setup
1. **Runpod → Settings → SSH Public Keys**: paste the public key the installer printed.
2. **Connect the Runpod MCP in Claude Code** (official, OAuth sign-in, no key on disk):
   ```bash
   claude mcp add --transport http runpod -s user https://mcp.runpod.io/
   ```
   Then run `/mcp` in Claude Code and sign in with Runpod. (Desktop app: add the Runpod connector.)
3. Optional, for running without Claude: create a Runpod API key and save it in `~/.robotics-lab/api_key`
   (`chmod 600`). Then `~/.claude/skills/robotics-lab/bin/lab.sh up cpu` / `down cpu` work on their own.

## 4. Daily use
| Say to Claude | Result |
|---|---|
| "start my robotics lab" | CPU workstation, ~$0.32/hr, ready in ~10–15 min, verified with `check_environment.sh` |
| "start my robotics lab with GPU" | RTX GPU workstation, ~$0.72/hr, ~20–30 min (Isaac Sim download) |
| "save my lab" | copies `~/robotics_lab` from the pod back to your laptop and commits it |
| "save and destroy my lab" | save + terminate: **$0** afterwards |
| "check my lab" | PASS / FAIL / NOT INSTALLED / NOT APPLICABLE table |

Connect:
- **VS Code**: Remote-SSH → `lab-cpu` → Open Folder `/root/robotics_lab`.
- **3D windows (Gazebo, RViz, Isaac)**: in Terminal run `ssh lab-cpu` and keep it open, then Finder → Cmd+K →
  `vnc://localhost:5901` (GPU pod: `ssh lab-gpu`, `vnc://localhost:5902`). Your VNC password is generated
  locally in `~/.robotics-lab/vnc.env` (it's never in git).

## 5. First things to try (on the pod, in the VS Code terminal)
```bash
check_environment.sh                    # should show 0 FAIL
start_mobile_robot.sh sim               # Gazebo + RViz; drive: ros2 run teleop_twist_keyboard teleop_twist_keyboard
start_mobile_robot.sh slam              # map + navigate; click "2D Goal Pose" in RViz
start_humanoid.sh mock                  # then: ros2 run lab_humanoid pose_demo.py all
start_isaac_lab.sh train Isaac-Cartpole-Direct-v0 --max_iterations 50   # GPU pod only
```
Then follow `documentation/learning_roadmap_60_days.md`.

## 6. Working as a team
- Your saves commit to **your clone**. Share work with branches + pull requests on GitHub as usual
  (`git push` from your laptop, not from the pod).
- Pods are personal and disposable. Never leave one running overnight; "save and destroy" ends billing.
- Secrets (Runpod API key, VNC password, SSH private key) stay in `~/.robotics-lab` / `~/.ssh` on your laptop. Never commit them.
- Problems: `documentation/troubleshooting.md` (every issue we hit during the build, with fixes).
