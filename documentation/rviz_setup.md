# RViz 2 and robot modelling (URDF / Xacro)

RViz 2 (`ros-jazzy-rviz2`) runs on the pod's remote desktop. You see it through Screen Sharing
(see remote_access_from_mac.md). On the CPU pod it renders with llvmpipe at ~30 fps.

Saved layouts:
- `lab_diffbot/rviz/diffbot.rviz` (odom frame: robot, TF, LiDAR, camera)
- `lab_diffbot/rviz/nav.rviz` (map frame: + map, global costmap, plan, 2D Pose Estimate / 2D Goal Pose tools)
- `lab_arm/rviz/arm.rviz`, `lab_humanoid/rviz/humanoid.rviz`

## URDF concepts, each shown in `lab_arm/urdf/arm.urdf.xacro`
| Concept | Where |
|---|---|
| links with **visual** (looks), **collision** (physics shape), **inertial** (mass + inertia tensor) | every link; `cyl_link` macro computes cylinder inertia |
| **fixed** joint | `base_fixed` (world→base), `tool_fixed` |
| **revolute** joint with **limits** (lower/upper rad, effort Nm, velocity rad/s) | `shoulder_joint` ±90°, `elbow_joint` ±135° |
| **continuous** joint (no position limits) | `wrist_joint` |
| **prismatic** joint (linear, metres) | `gripper_joint` 0–4 cm |
| dynamics (damping, friction) | `<dynamics>` on each joint |
| coordinate frames | every link is a TF frame; `tool0` is the tool tip |
| xacro macros, properties, maths, args | `${pi/2}`, `xacro:macro`, `$(arg use_gazebo)` |

Explore by hand: `ros2 launch lab_arm display.launch.py gui:=true` opens joint sliders + RViz.
The default (`gui:=false`) runs `joint_wave.py`, which publishes a sine wave on `/joint_states`.

Pipeline: `/joint_states` → `robot_state_publisher` (+ URDF) → `/tf` → RViz.

## Verified (scripts/tests/test_arm_control.sh, Phase 5 part)
- `check_urdf`: valid, root link 'world', 7 child links
- joint types present: revolute 2, continuous 1, prismatic 1, fixed 2
- 5 inertial and 5 collision blocks
- joint states move TF: tool0 went from (−0.04, −0.01, 0.82) to (−0.54, 0.00, 0.59) m as the wave ran

Screenshots: `screenshots/phase4_gazebo_rviz.png` and `screenshots/phase7_nav2_amcl_rviz.png` (map, costmap, LiDAR, plan, camera).
