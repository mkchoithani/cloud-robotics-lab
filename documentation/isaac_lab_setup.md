# Isaac Lab setup

**Version:** Isaac Lab **3.0.0** (git `release/3.0.0`), on Isaac Sim 6.2.0. Isaac Lab 3.0 does not support Isaac Sim 5.1 or older.
Official docs: https://docs.nvidia.com/isaaclab/isaac-lab/installation

## How it is installed (`pod/40_isaac.sh`, GPU pods only)
This follows NVIDIA's "Python environment with Isaac Sim" route:
```
uv venv --python 3.12 --seed /root/env_isaaclab
uv pip install "isaacsim[all,extscache]==6.2.0.0" --extra-index-url https://pypi.nvidia.com --index-strategy unsafe-best-match --prerelease=allow
uv pip install -U torch==2.11.0 torchvision==0.26.0 --index-url https://download.pytorch.org/whl/cu130
git clone --depth 1 https://github.com/isaac-sim/IsaacLab.git --branch release/3.0.0 /root/IsaacLab
cd /root/IsaacLab && ./isaaclab.sh -i
```
Measured: about 9 minutes in EU-RO-1 (a ~15 GB download); slower in some other data centres.
The Isaac Lab repo's own `isaaclab` package reports an internal version of 28.x; the release itself is 3.0.0 (`/root/IsaacLab/VERSION`).

## Important differences from Isaac Lab 2.x
| 2.x | 3.0 |
|---|---|
| `--headless` | `--viz none` (no window); `--viz kit` opens the Isaac Sim window |
| `--enable_cameras` | not needed (cameras work with `--viz none`) |
| `./isaaclab.sh` | still works, but is deprecated in favour of `uv run isaaclab …` |
| task `Isaac-Cartpole-v0` | e.g. `Isaac-Cartpole-Direct` (check with `start_isaac_lab.sh list`) |

## Daily commands (on the GPU pod)
```
start_isaac_lab.sh list                                          # all task names
start_isaac_lab.sh train Isaac-Cartpole-Direct --max_iterations 50   # headless RL training
start_isaac_lab.sh play  Isaac-Cartpole-Direct                # watch the trained policy (window on :1)
```
Runs are saved under `/root/IsaacLab/logs/`. Copy anything you want to keep into `~/robotics_lab/isaac_lab/` before "save my lab".

## Concepts to explore (roadmap weeks 9–12)
- **Observations, actions, rewards, terminations:** read the Cartpole task in `source/isaaclab_tasks/.../cartpole/`.
- **Parallel environments:** `--num_envs` (thousands on one GPU).
- **Domain randomization:** event terms that randomize mass, friction and pushes.
- **Locomotion:** the quadruped (ANYmal, Unitree) and humanoid (H1, G1) tasks. Ask before long training runs (cost).

## Verified results (2026-12-06)
- Cartpole (`Isaac-Cartpole-Direct`, RSL-RL PPO, headless): 30 iterations, mean reward **0.13 → 2.45** (it learns).
- Earlier: the camera tutorial (`scripts/tutorials/04_sensors/run_usd_camera.py --viz none --save`) rendered RGB, depth,
  normals, semantic and instance segmentation.
