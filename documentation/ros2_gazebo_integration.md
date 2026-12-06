# ROS 2 ↔ Gazebo integration

```
Gazebo Harmonic (gz-transport topics)          ros_gz_bridge (parameter_bridge)           ROS 2 Jazzy (DDS)
/cmd_vel      gz.msgs.Twist        ◀───────── ROS_TO_GZ ─────────  geometry_msgs/Twist        ◀ teleop, Nav2
/odom         gz.msgs.Odometry     ────────── GZ_TO_ROS ────────▶  nav_msgs/Odometry          ▶ EKF, Nav2
/tf           gz.msgs.Pose_V       ──────────────────────────────▶ tf2_msgs/TFMessage         (odom→base_footprint)
/joint_states gz.msgs.Model        ──────────────────────────────▶ sensor_msgs/JointState     ▶ robot_state_publisher
/scan         gz.msgs.LaserScan    ──────────────────────────────▶ sensor_msgs/LaserScan      ▶ SLAM, costmaps
/imu          gz.msgs.IMU          ──────────────────────────────▶ sensor_msgs/Imu            ▶ EKF
/camera/image gz.msgs.Image        ──────────────────────────────▶ sensor_msgs/Image          ▶ RViz, vision
/camera/camera_info gz.msgs.CameraInfo ──────────────────────────▶ sensor_msgs/CameraInfo
/clock        gz.msgs.Clock        ──────────────────────────────▶ rosgraph_msgs/Clock        (use_sim_time)
```
The config is `lab_diffbot/config/bridge.yaml`. Robot models come in through `ros_gz_sim create -topic robot_description`.
`robot_state_publisher` turns joint states into TF for links that move (wheels) and publishes the fixed ones (sensors).

ros2_control uses a different path: `gz_ros2_control` runs **inside** Gazebo as a system plugin and
exposes the joints to `controller_manager` directly (see ros2_control_setup.md). Only `/clock` is bridged.

## Checking it yourself
```
ros2 topic list                               # all bridged topics
ros2 topic hz /scan                           # ~10 Hz
ros2 run tf2_tools view_frames                # writes frames.pdf of the TF tree
gz topic -l                                   # Gazebo-side topics
gz topic -e -t /odom -n 1                     # read a Gazebo topic directly
```
