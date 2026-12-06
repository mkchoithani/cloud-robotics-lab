# ROS 2 ↔ Isaac Sim integration (and Gazebo vs Isaac)

## Architecture on the GPU pod
```
            one Ubuntu 24.04 GPU pod, one DDS network (same ROS_DOMAIN_ID)
┌───────────────────────────────┐        ┌──────────────────────────────────────────┐
│ System ROS 2 Jazzy (/opt/ros) │  DDS   │ Isaac Sim 6.2 (venv, Python 3.12)         │
│  your nodes, Nav2, RViz,      │◀──────▶│  isaacsim.ros2.bridge = bundled Jazzy libs│
│  ros2_control, Gazebo + ros_gz│        │  OmniGraph: ROS2PublishClock,             │
│                               │        │   ROS2PublishJointState,                  │
│                               │        │   ROS2SubscribeJointState →               │
│                               │        │   IsaacArticulationController             │
└───────────────────────────────┘        └──────────────────────────────────────────┘
          same URDF (lab_arm) used by Gazebo and imported into Isaac with the URDF importer
```
**Rule:** start Isaac Sim from a shell **without** `/opt/ros/jazzy` sourced (`start_isaac_sim.sh` does this),
so it loads its own bundled Jazzy libraries for Python 3.12. Don't mix Isaac's Python packages into the system ROS
environment, or the reverse. They talk over DDS, not shared Python. Use the same `ROS_DOMAIN_ID`
and `RMW_IMPLEMENTATION=rmw_fastrtps_cpp` on both sides.

Demo: `isaac_sim/isaac_ros2_check.py` (run by `scripts/tests/test_isaac.sh`):
- `/clock` (Isaac → ROS 2)
- `/isaac/joint_states` (Isaac → ROS 2, sensor_msgs/JointState)
- `/isaac/joint_command` (ROS 2 → Isaac, sensor_msgs/JointState positions)

From any ROS 2 terminal:
```
ros2 topic echo /isaac/joint_states
ros2 topic pub -r 10 /isaac/joint_command sensor_msgs/msg/JointState "{name: [shoulder_joint, elbow_joint], position: [-0.5, 1.0]}"
```
Camera/LiDAR/IMU publishers exist as OmniGraph nodes too (`ROS2CameraHelper`, `ROS2RtxLidarHelper`,
`ROS2PublishImu`), the same idea as the joint-state nodes above.

## Gazebo Harmonic vs Isaac Sim: differences to expect
| | Gazebo Harmonic | Isaac Sim 6.2 |
|---|---|---|
| Hardware | CPU is enough (our CPU pod) | RTX GPU required (no A100/H100) |
| ROS 2 link | external bridge process (`ros_gz_bridge`), message mapping in YAML | in-process bridge extension, wired with OmniGraph nodes |
| Robot description | URDF/SDF directly | URDF imported into USD (articulation); drive gains set at import |
| ros2_control | native: `gz_ros2_control` plugin | not native; joint topics, or `topic_based_ros2_control` as the hardware plugin |
| Physics | DART (default), good for wheeled/arm basics | PhysX 5 on GPU; contact-rich and massively parallel |
| Rendering/sensors | OGRE2 (raster), OK for LiDAR/camera basics | RTX path tracing; photoreal cameras, RTX LiDAR, segmentation |
| RL / many robots | not designed for it | Isaac Lab: thousands of parallel envs on one GPU |
| Startup | seconds | minutes the first time (shader cache), ~30–60 s after |
| Cost here | $0.32/hr | $0.72/hr+ |

**Practical split:** develop ROS nodes, URDFs, controllers and navigation in Gazebo (cheap, fast). Use Isaac
for photoreal perception, contact-rich manipulation and reinforcement learning, sending the same ROS 2 topics.
Numbers measured in one simulator do **not** transfer automatically to the other (friction, contact, actuator models differ).

## Verified results
See the "Isaac" section of the final test report in `test_results/` (written by `test_isaac.sh`).
