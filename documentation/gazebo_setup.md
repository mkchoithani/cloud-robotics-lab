# Gazebo Harmonic setup

Official docs: https://gazebosim.org/docs/harmonic/. ROS 2 Jazzy's officially paired Gazebo is **Harmonic**, installed
through `ros-jazzy-ros-gz` (Gazebo comes as ROS "vendor" packages, e.g. `gz_sim_vendor`). Gazebo Classic is not used.

Installed: **Gazebo Sim 8.11.0** (`gz sim --version`). On the CPU pod, rendering uses Mesa llvmpipe (software OpenGL),
including the camera and `gpu_lidar` sensors, offscreen (`--headless-rendering`) and in the GUI (~99% real-time in the lab world).

## The demo robot: `lab_diffbot`
- `urdf/diffbot.urdf.xacro`: chassis, **two driven wheels** (continuous joints), **caster** (frictionless sphere),
  **camera** (640×480, 10 Hz), **2D LiDAR** (`gpu_lidar`, 360 samples, 0.12–12 m), **IMU** (50 Hz).
  Gazebo systems in the URDF: `DiffDrive` (cmd_vel → wheels, publishes odom + odom→base_footprint TF), `JointStatePublisher`.
- `worlds/lab_world.sdf`: an 8 × 8 m room with a divider wall and three obstacles. Includes the Physics, Sensors (ogre2),
  Imu, SceneBroadcaster and UserCommands systems.
- `config/bridge.yaml`: ros_gz_bridge mappings (see ros2_gazebo_integration.md).
- `launch/sim.launch.py`: Gazebo + robot_state_publisher + spawn + bridge (+ RViz). `gui:=true` shows the Gazebo window.

Run it: `start_mobile_robot.sh sim`, then in another terminal:
`ros2 run teleop_twist_keyboard teleop_twist_keyboard` (drive with i/j/l/k, stop with k).

## Verified (scripts/tests/test_gazebo_diffbot.sh, 11/11 PASS)
Gazebo starts; the world loads; the robot spawns from URDF; `cmd_vel` moved it 1.58 m and it stopped;
`/scan` LaserScan (frame lidar_link); `/camera/image` 640×480; `/imu` (frame imu_link); TF odom→lidar_link matches odom;
`/joint_states` has the wheel joints. GUI + RViz screenshot: `screenshots/phase4_gazebo_rviz.png`.

Lessons that became fixes (also in troubleshooting.md): sensor links need `<inertial>`, DiffDrive holds the last
command, and one Gazebo at a time (Gazebo transport ignores ROS_DOMAIN_ID).
