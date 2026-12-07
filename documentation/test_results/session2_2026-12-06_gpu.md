# Test results: GPU session, 2026-12-06 (pod q3tanfa4eny21z, RTX PRO 4500 Blackwell, driver 595.112.07, EU-RO-1)

The pod was rebuilt from scratch by the robotics-lab skill (`lab.sh provision gpu`) in about 10 minutes
(created 20:53 UTC, verified 21:02 UTC).

## check_environment.sh: 23 PASS, 0 FAIL, 0 NOT INSTALLED, 1 NOT APPLICABLE
Ubuntu 24.04.4 x86_64 · Python 3.12.3 · GCC 13.3.0 · CMake 3.28.3 · Git 2.43.0 · ROS 2 Jazzy (rclcpp 28.1.21, 457 pkgs) ·
Colcon · Rosdep · Gazebo Sim 8.11.0 (500 headless iterations) · ros_gz · RViz 2 on :1 · URDF/Xacro · TF2 ·
ROS 2 Control 8/8 · Navigation2 · SLAM Toolbox · robot_localization · GPU RTX PRO 4500 32 GB · driver 595.112.07 ·
Isaac Sim 6.2.0.0 · Isaac Lab 3.0.0 · SSH key-only · VNC localhost-only. Persistent storage: NOT APPLICABLE (by design).

## test_isaac.sh: 13/13 PASS (final run)
```
PASS  isaac 1 launch                 SimulationApp started
PASS  isaac 2 scene                  ground plane + light + dynamic cube
PASS  isaac 3 import robot (URDF)    lab_arm.usda -> articulation root /World/lab_arm/Geometry/world/base_link
PASS  isaac 6 physics                cube fell 1.00 -> 0.07 m
PASS  isaac 7 collisions             cube rests on the ground at z=0.075 (half-size 0.075)
PASS  isaac 4 camera (RTX render)    frame (480, 640, 4) saved
PASS  isaac 3b articulation          DoF: ['shoulder_joint', 'elbow_joint', 'wrist_joint', 'gripper_joint']
PASS  isaac 8 joint movement         shoulder=0.600 elbow=-0.900 (targets 0.6/-0.9)
PASS  isaac 9 ROS 2 bridge           OmniGraph: /clock, /isaac/joint_states (pub), /isaac/joint_command (sub)
PASS  11.1 Isaac -> ROS 2 /clock     sec:28
PASS  11.2 Isaac -> ROS 2 joints     /isaac/joint_states has shoulder/elbow/wrist/gripper
PASS  11.3 ROS 2 -> Isaac command    shoulder=-0.499 elbow=1.000 (target -0.5 / 1.0)
PASS  10.1 Isaac Lab Cartpole RL     30 iterations, mean reward first/last: 0.13 2.45
```
Fixes needed to get here (all committed): Isaac Sim 6.x URDF importer API, `Physics` variant selection,
bundled ROS 2 Jazzy library path, `world.step(render=True)` for OmniGraph, wall-clock run time,
and Isaac Lab 3.0 task names without `-v0`.

## test_gazebo_diffbot.sh: 11/11 PASS (with per-run GZ_PARTITION isolation)
cmd_vel moved the robot 1.588 m, and TF odom→lidar_link agreed exactly (1.588 m), confirming no stray simulator leaked in.

## test_nav_slam.sh
Run 1 (this pod): 6/7.
- EKF PASS
- goal 1 SUCCEEDED (0.23 m error), goal 2 SUCCEEDED (0.12 m error, planned path 10.77 m around the divider)
- map 160×160 PASS
- obstacle detection PASS (1297 lethal cells in the global costmap)
- map saved PASS
- AMCL navigation PASS (0.16 m error)
- FAIL: "AMCL pose published" was checked *after* the robot stopped (AMCL only publishes while it moves).
  The test now counts `/amcl_pose` updates during the drive.

Run 2: Nav2 hung at start-up (lifecycle manager never configured the servers; intermittent).
The test now cleans Fast DDS shared memory, waits for `bt_navigator` to be `active`, and relaunches once.
**Not yet re-verified:** the pod was terminated before run 3 (see below).

## Note
At ~21:40 UTC this pod was terminated outside this session: another Claude session cleaning up its own lab
removed all pods and the `~/.ssh/config` entries. Lesson for teams: a "destroy" step must only delete the pods
it created (by pod id), never "all pods".

## Follow-up 2026-12-07 (CPU pod nr5jr7p2oj2tfi, rebuilt by the skill: 19 PASS / 0 FAIL)
test_nav_slam.sh with the hardened start-up logic: **7/7 PASS**
- EKF; goal 1 SUCCEEDED (0.25 m error); goal 2 SUCCEEDED (0.06 m error, path 10.73 m around the divider)
- map 160×160; 1329 lethal cells in the global costmap; map saved
- AMCL navigation on the saved map SUCCEEDED (0.23 m); 25 `/amcl_pose` updates during the drive
One intermediate run failed because the start-up check waited for `bt_navigator` in AMCL mode, which can't activate
until AMCL has an initial pose. The test now waits for `amcl` in that mode.
