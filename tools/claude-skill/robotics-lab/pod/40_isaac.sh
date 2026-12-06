#!/usr/bin/env bash
# 40_isaac.sh — Isaac Sim 6.2.0 + Isaac Lab 3.0.0 (GPU pods only), per NVIDIA's official
# "Python environment with Isaac Sim" path (docs.nvidia.com/isaaclab/isaac-lab/installation):
#   uv venv --python 3.12 --seed env_isaaclab
#   uv pip install "isaacsim[all,extscache]==6.2.0.0" --extra-index-url https://pypi.nvidia.com --index-strategy unsafe-best-match --prerelease=allow
#   uv pip install -U torch==2.11.0 torchvision==0.26.0 --index-url https://download.pytorch.org/whl/cu130
#   git clone https://github.com/isaac-sim/IsaacLab.git --branch release/3.0.0 ; ./isaaclab.sh -i
# Requires: NVIDIA driver >= 595.58.03 (Isaac Sim 6.2 requirement), RTX GPU (no A100/H100), Ubuntu 24.04.
set -euo pipefail
log(){ echo "[40_isaac] $(date +%T) $*"; }
command -v nvidia-smi >/dev/null || { echo "ERROR: no NVIDIA GPU (nvidia-smi missing). Isaac Sim needs an RTX GPU pod."; exit 1; }
DRV=$(nvidia-smi --query-gpu=driver_version --format=csv,noheader | head -1)
GPU=$(nvidia-smi --query-gpu=name --format=csv,noheader | head -1)
log "GPU $GPU, driver $DRV"
case "$GPU" in *A100*|*H100*|*H200*|*B200*|*B300*) echo "ERROR: $GPU has no RT cores; Isaac Sim cannot render on it."; exit 1;; esac
[ "$(printf '%s\n' 595.58.03 "$DRV" | sort -V | head -1)" = 595.58.03 ] || log "WARNING: driver $DRV is older than the recommended 595.58.03"

# Isaac must not inherit the system ROS environment (the launcher would then skip its bundled Jazzy libs)
unset ROS_DISTRO ROS_VERSION ROS_PYTHON_VERSION AMENT_PREFIX_PATH CMAKE_PREFIX_PATH COLCON_PREFIX_PATH PYTHONPATH LD_LIBRARY_PATH
export OMNI_KIT_ACCEPT_EULA=YES ACCEPT_EULA=Y PRIVACY_CONSENT=Y OMNI_KIT_ALLOW_ROOT=1

ISAAC_ENV=/root/env_isaaclab
ISAACLAB_DIR=/root/IsaacLab
export UV_CACHE_DIR=/root/.cache/uv

if ! command -v uv >/dev/null; then
  log "installing uv (into /opt/uv-venv, from PyPI)"
  python3 -m venv /opt/uv-venv && /opt/uv-venv/bin/pip install -q uv && ln -sf /opt/uv-venv/bin/uv /usr/local/bin/uv
fi

if [ ! -x "$ISAAC_ENV/bin/python" ]; then
  log "creating venv $ISAAC_ENV (Python 3.12)"
  uv venv --python 3.12 --seed "$ISAAC_ENV"
fi
# shellcheck disable=SC1091
. "$ISAAC_ENV/bin/activate"

if ! python -c "import isaacsim" 2>/dev/null; then
  log "installing Isaac Sim 6.2.0.0 (large download, ~10-20 min)"
  uv pip install "isaacsim[all,extscache]==6.2.0.0" --extra-index-url https://pypi.nvidia.com --index-strategy unsafe-best-match --prerelease=allow
fi
if ! python -c "import torch,sys; sys.exit(0 if torch.__version__.startswith('2.11') else 1)" 2>/dev/null; then
  log "installing torch 2.11.0 / torchvision 0.26.0 (CUDA 13.0)"
  uv pip install -U torch==2.11.0 torchvision==0.26.0 --index-url https://download.pytorch.org/whl/cu130
fi

if [ ! -d "$ISAACLAB_DIR/.git" ]; then
  log "cloning Isaac Lab release/3.0.0"
  git clone --depth 1 https://github.com/isaac-sim/IsaacLab.git --branch release/3.0.0 "$ISAACLAB_DIR"
fi
cd "$ISAACLAB_DIR"
if ! python -c "import isaaclab" 2>/dev/null; then
  log "installing Isaac Lab (./isaaclab.sh -i)"
  ./isaaclab.sh -i
fi

python - <<'PY'
import importlib.metadata as m
for p in ("isaacsim","isaaclab","torch"):
    try: print(f"[40_isaac] {p} {m.version(p)}")
    except Exception as e: print(f"[40_isaac] {p} MISSING ({e})")
import torch; print("[40_isaac] torch.cuda.is_available():", torch.cuda.is_available())
PY
log "done"
