# ROS 2 Jazzy setup

Official docs: https://docs.ros.org/en/jazzy/Installation.html. We use the official OSRF container image,
which is the apt-installed `ros-jazzy-desktop-full` on Ubuntu 24.04, then add packages with
`pod/30_ros_stack.sh`. That script checks every package exists in the apt index before installing;
all 45 were found.

Installed on top of desktop-full: ros-dev-tools, colcon, rosdep, vcstool, ros_gz (sim/bridge/image/interfaces),
gz_ros2_control, ros2_control + ros2_controllers (joint_state_broadcaster, joint_trajectory_controller,
position/velocity/effort controllers, diff_drive_controller), robot_state_publisher, joint_state_publisher(+gui),
xacro, urdf, liburdfdom-tools (check_urdf), tf2_tools, rviz2, rqt (+ graph, trajectory controller),
navigation2 + nav2_bringup, slam_toolbox, robot_localization, teleop_twist_keyboard, twist_mux,
demo nodes, action tutorials.

Environment: `/etc/profile.d/50-robotics-lab.sh` sources `/opt/ros/jazzy/setup.bash` and the workspace overlay in every
new terminal (VS Code terminals too). `ROS_DOMAIN_ID` defaults to 0 (tests use 42–49 so they don't collide with you).

## Verified (scripts/tests/test_ros2_basics.sh, 10/10 PASS on 2026-12-06)
| # | Test | Result |
|---|---|---|
| 1 | version | ROS_DISTRO=jazzy, rclcpp 28.1.21 |
| 2 | environment | AMENT_PREFIX_PATH contains /opt/ros/jazzy |
| 3 | CLI | `ros2 pkg list` → 455 packages |
| 4 | node discovery | `/talker` found |
| 5 | topic discovery | `/chatter` found |
| 6 | pub/sub | received "Hello World: 5" |
| 7 | service | AddTwoInts 2 + 3 → sum=5 |
| 8 | action | Fibonacci(order 5) SUCCEEDED |
| 9 | custom Python node | `lab_basics_py` talker → listener |
| 10 | custom C++ node | `lab_basics_cpp` talker → listener |

## Your own packages
- Python: `ros2_ws/src/lab_basics_py` (`talker.py`, `listener.py`, entry points in `setup.py`).
- C++: `ros2_ws/src/lab_basics_cpp` (`src/talker.cpp`, `src/listener.cpp`, `CMakeLists.txt`).
- Build: `build_ros2.sh` (runs rosdep, then `colcon build --symlink-install`).
- Run: `ros2 run lab_basics_py talker` and `ros2 run lab_basics_py listener` in two terminals.

Create a new package: `cd ~/robotics_lab/ros2_ws/src && ros2 pkg create --build-type ament_python my_pkg`
(or `ament_cmake`). Use an email with a domain in `<maintainer email>` (catkin_pkg rejects `@localhost`).
