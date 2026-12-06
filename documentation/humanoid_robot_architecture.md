# Humanoid robot architecture (`lab_humanoid`)

A deliberately simple starting humanoid you can grow into your own design.

## Kinematic tree (21 actuated degrees of freedom)

```
world ─(fixed "stand", only when fixed_base:=true)─ pelvis
pelvis
├── waist_yaw ─ torso
│   ├── neck_yaw ─ neck ─ neck_pitch ─ head ─(fixed)─ head_camera
│   ├── left_shoulder_pitch ─ left_shoulder_roll ─ left_upper_arm ─ left_elbow_pitch ─ left_forearm ─(fixed)─ left_hand
│   └── right_… (mirror)
├── left_hip_yaw ─ left_hip_roll ─ left_hip_pitch ─ left_thigh ─ left_knee_pitch ─ left_shin
│                                    └─ left_ankle_pitch ─ left_ankle_roll ─ left_foot
└── right_… (mirror)
```

| Group | Joints | DoF | Why |
|---|---|---|---|
| Head | neck_yaw, neck_pitch | 2 | look around (camera) |
| Torso | waist_yaw | 1 | turn upper body |
| Each arm | shoulder_pitch, shoulder_roll, elbow_pitch | 3 × 2 | reach, wave, balance with arms |
| Each leg | hip_yaw, hip_roll, hip_pitch, knee_pitch, ankle_pitch, ankle_roll | 6 × 2 | the minimum for walking: 3 at the hip, 1 knee, 2 at the ankle |

Height ≈ 1.1 m, mass 15.4 kg (from the URDF, verified by `test_humanoid.sh`).

## Three ways to run the same robot
| Mode | Command | Physics | Use it to |
|---|---|---|---|
| Sliders | `start_humanoid.sh sliders` | none | learn each joint's axis and limits by hand |
| Mock hardware | `start_humanoid.sh mock` + `ros2 run lab_humanoid pose_demo.py all` | none: commands are copied to states | test controllers and code safely; same stack as a real robot |
| Gazebo, on a stand | `start_humanoid.sh gazebo` + `pose_demo.py all` | yes; pelvis bolted to the world | see gravity, inertia, torque limits; no balance needed |
| Isaac Lab | GPU pod, `start_isaac_lab.sh` | GPU physics, thousands of copies | reinforcement-learning locomotion (later phase) |

**Why a stand first:** a free-standing humanoid needs a balance controller or a trained policy, otherwise it
falls the moment physics starts. Standing up and walking is the learning path (see the roadmap), not the starting point.

## Control architecture (simulation → hardware)
```
Behaviours:      pose_demo.py   |  walking controller / RL policy (later)  |  teleop
                         │ FollowJointTrajectory (positions)    │ (later: effort targets at 50–500 Hz)
ros2_control:    joint_trajectory_controller "whole_body_controller" + joint_state_broadcaster
hardware plugin: mock_components  |  gz_ros2_control  |  real servo driver (future)
```
See `servo_motor_architecture.md` for interfaces, PID and actuator sizing.

## Whole-body control, balance and walking: where they will live
- **State estimation**: IMU in the pelvis + joint encoders (+ foot contact sensors) → robot_localization or a custom EKF.
- **Balance**: keep the centre of mass over the support polygon (feet). Classic approach: ZMP / capture point + inverse kinematics.
- **Walking**: either model-based (gait generator + IK + balance feedback) or learned (RL policy in Isaac Lab,
  domain-randomized, then deployed through ros2_control with effort or position targets).
- These are not implemented yet. The current model is the scaffold they plug into.

## Next design steps (roadmap weeks 6–8)
1. Replace boxes with meshes from your CAD (STL/DAE) and real masses/inertias.
2. Add foot contact sensors and a pelvis IMU in the URDF.
3. Size actuators from real torque needs (servo document) and update `<limit>`.
4. Free-floating Gazebo test (`fixed_base:=false`) with a simple standing controller.
5. Import the URDF into Isaac Lab and train a standing/walking policy (approval needed for long GPU runs).
