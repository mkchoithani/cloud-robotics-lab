# Isaac Sim setup

**Version:** Isaac Sim **6.2.0** (pip package `isaacsim[all,extscache]==6.2.0.0` from NVIDIA's PyPI), Python 3.12,
in the venv `/root/env_isaaclab`, on Ubuntu 24.04. Installed by `pod/40_isaac.sh` (see isaac_lab_setup.md).
Official docs: https://docs.isaacsim.omniverse.nvidia.com/latest/

## Hardware/driver checks (done by `40_isaac.sh` and `check_environment.sh`)
| Item | Requirement (NVIDIA) | Our GPU pod |
|---|---|---|
| GPU | RTX with RT cores (min RTX 4080 class, 16 GB). **A100/H100 not supported.** | RTX PRO 4500 Blackwell, 32 GB |
| Driver (Linux) | 595.58.03 recommended | 595.112.07 |
| OS | Ubuntu 22.04 (deprecated) / 24.04 | 24.04.4 |
| RAM / CPU | 32 GB / 4+ cores minimum | 54–62 GB / 12–28 vCPU |
| Storage | 50 GB+ | 100 GB container disk (~26 GB used by Isaac) |
| Container | Runpod's NVIDIA runtime with `NVIDIA_DRIVER_CAPABILITIES=all` (graphics + Vulkan) | set by the skill |
| Remote view | NVIDIA's WebRTC client needs UDP, which Runpod doesn't offer | use the VNC desktop over SSH (screen :1) |

Why 6.2 and not 5.1: Runpod's RTX hosts run driver 595 now, where Isaac Sim 5.1's RTX renderer crashes.

## Starting it
```
start_isaac_sim.sh          # full Isaac Sim app, window on the remote desktop (Screen Sharing vnc://localhost:5902)
```
The first start on a new pod takes several minutes (shader cache). The script starts Isaac **without** the system ROS
environment and with Isaac's bundled ROS 2 Jazzy libraries (`ROS_DISTRO=jazzy` + `LD_LIBRARY_PATH=…/isaacsim.ros2.core/jazzy/lib`).

## Python scripting: `isaac_sim/isaac_ros2_check.py`
A complete, working example of the Isaac Sim 6.2 Python API. It's also the automated test:
1. `SimulationApp` (headless or `--gui`)
2. `World`, ground plane, light, a `DynamicCuboid`
3. **URDF import (6.x API):** `URDFImporter(URDFImporterConfig(...)).import_urdf()` writes a USD; add it with
   `add_reference_to_stage(...)`, then **select the physics variant**:
   `prim.GetVariantSets().GetVariantSet("Physics").SetVariantSelection("physx")`.
   Without that the robot has no joints. The old `URDFParseAndImportFile` command is gone in 6.x.
4. RTX `Camera` (aimed with `set_camera_view`) → RGB frame saved as PNG (`screenshots/isaac_sim62_lab_arm_import.png`)
5. physics + collisions (the cube falls and rests on the ground)
6. articulation joint control (`SingleArticulation.apply_action`)
7. ROS 2 bridge via OmniGraph (see ros2_isaac_integration.md). In standalone scripts step with `world.step(render=True)`:
   that runs the app update which evaluates OmniGraph. With `render=False` the bridge silently publishes nothing.

Note: `isaacsim.core.api / core.utils / core.prims` load from `extsDeprecated` in 6.2. They still work, but NVIDIA is
moving to `isaacsim.core.experimental.*`. Expect to port scripts in a future release.

## Verified on 2026-12-06 (RTX PRO 4500, driver 595.112.07)
| Check | Result |
|---|---|
| launch | SimulationApp started |
| scene | ground plane + light + dynamic cube |
| import robot (URDF) | `lab_arm` → articulation root `/World/lab_arm/Geometry/world/base_link`, 4 DoF |
| physics | cube fell 1.00 → 0.07 m |
| collisions | cube rests at z = 0.075 m (exactly its half-size) |
| camera (RTX) | 640×480 RGB frame rendered and saved |
| joint movement | shoulder 0.600, elbow −0.900 (targets 0.6 / −0.9), the same targets that passed in Gazebo |
| ROS 2 bridge | `/clock`, `/isaac/joint_states` received by system ROS 2; a ROS 2 command moved the arm to shoulder −0.499 / elbow 1.000 (target −0.5 / 1.0) |

Earlier the same day, Isaac Lab's camera tutorial also rendered RGB, depth, normals and segmentation (`screenshots/isaac_sim62_camera_rgb.png`).
