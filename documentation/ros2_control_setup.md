# ros2_control setup (Gazebo Harmonic)

Installed: `ros2_control`, `ros2_controllers` (joint_state_broadcaster, joint_trajectory_controller,
position/velocity/effort group controllers, diff_drive_controller), `controller_manager`, and **`gz_ros2_control`**,
the Harmonic plugin. Gazebo Classic's `gazebo_ros2_control` is not used and would not work.

## How `lab_arm` is wired
1. URDF `<ros2_control>` block (only when `use_gazebo:=true`): hardware plugin `gz_ros2_control/GazeboSimSystem`.
   Every joint exposes **command interfaces** position, velocity, effort and **state interfaces** position, velocity, effort.
2. URDF `<gazebo><plugin filename="gz_ros2_control-system">` loads the controller manager inside Gazebo with
   `config/controllers.yaml`.
3. `launch/gazebo.launch.py` spawns, then starts controllers in order: joint_state_broadcaster → arm_controller
   (JointTrajectoryController, position) + gripper_controller → velocity_controller + effort_controller (inactive).
4. Only one controller can own a joint's command interface. Switch with:
   `ros2 control switch_controllers --deactivate arm_controller --activate velocity_controller`

## Verified (scripts/tests/test_arm_control.sh, Phase 6 part, 9/9 with Phase 5)
| Test | Result |
|---|---|
| controllers loaded | joint_state_broadcaster, arm_controller, gripper_controller active; velocity/effort inactive |
| command interfaces | 12 (3 interfaces × 4 joints) |
| **position** (FollowJointTrajectory) | goal shoulder 0.6 / elbow −0.9 → reached 0.600 / −0.900 rad |
| **velocity** (wrist 1 rad/s for ~3 s) | 1.50 → 4.66 rad |
| **effort** (−15 Nm on the shoulder) | 1.418 → −0.604 rad (lifted against gravity) |

Physics lesson from the effort test: after switching away from the position controller, gravity pulled the shoulder
down onto its +90° limit. Pushing +12 Nm into the limit did nothing; −15 Nm lifted the arm. In effort mode,
**you** are responsible for gravity.

Try it:
```
ros2 launch lab_arm gazebo.launch.py gui:=true rviz:=true
ros2 action send_goal /arm_controller/follow_joint_trajectory control_msgs/action/FollowJointTrajectory \
 "{trajectory: {joint_names: [shoulder_joint, elbow_joint, wrist_joint], points: [{positions: [0.6, -0.9, 1.5], time_from_start: {sec: 3}}]}}"
ros2 control list_controllers
ros2 control list_hardware_interfaces
```
How this maps to physical servos: `servo_motor_architecture.md`.
