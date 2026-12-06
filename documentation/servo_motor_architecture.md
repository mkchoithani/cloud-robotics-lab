# Servo motor and joint control architecture

How a joint command travels from your code to a motor. The same chain is used in simulation and on
real hardware; only the bottom layer (the hardware plugin) changes.

```
your code / Nav2 / RL policy
        │  trajectory, velocity or torque targets (ROS 2 topics / actions)
        ▼
ros2_control controllers          joint_trajectory_controller, JointGroupVelocity/Effort/PositionController
        │  command interfaces: position | velocity | effort       state interfaces: position, velocity, effort
        ▼
controller_manager (update loop, e.g. 100–1000 Hz)
        ▼
hardware interface plugin         ── this is the only part you swap ──
   ├─ mock_components/GenericSystem      "virtual servos": copies commands to states (no physics)   ← lab_humanoid mock
   ├─ gz_ros2_control/GazeboSimSystem    Gazebo Harmonic physics joints                             ← lab_arm, lab_humanoid gazebo
   ├─ isaacsim.ros2.bridge (+ topic_based_ros2_control)  Isaac Sim physics                          ← later
   └─ real driver, e.g. dynamixel_hardware_interface, a Feetech/STS driver, or your own C++ SystemInterface
        ▼
motor driver / servo electronics  (UART/RS-485, CAN, EtherCAT…)
        ▼
motor + gearbox + encoder  →  joint
```

## Command interfaces, what they mean physically

| Interface | You command | Inside the actuator | Good for | Watch out |
|---|---|---|---|---|
| **position** | angle (rad) or slide (m) | servo's own PID closes the loop on its encoder | arms, pose control, hobby servos | stiff; collisions push back hard; you don't control torque |
| **velocity** | rad/s or m/s | inner velocity loop | wheels (diff drive), continuous joints | drifts in position unless an outer loop corrects it |
| **effort** | torque (Nm) or force (N) | current control (torque ≈ Kt × current × gear ratio) | legged robots, compliant/whole-body control, RL policies | you must handle gravity yourself (see the lab_arm effort test: gravity pulled the shoulder onto its limit) |

The lab_arm tests demonstrate all three in Gazebo. The humanoid currently uses position control for every joint.

## PID in one paragraph
A position servo computes `u = Kp·e + Ki·∫e + Kd·ė` where `e = target − measured angle`. Kp sets stiffness,
Kd damps oscillation, Ki removes steady-state error (e.g. gravity sag). Simulated gains do **not** transfer
directly to real servos: real motors have backlash, friction, current limits, latency and temperature effects.

## Sizing a joint (first-pass method)
1. **Static torque**: worst case is the limb held horizontal: `τ = m·g·d` summed over everything outboard
   of the joint (d = horizontal distance of each mass's centre from the joint axis).
2. **Dynamic margin**: multiply by 1.5–2 for acceleration, plus 1.5–2 safety factor → roughly 2–4× static.
3. **Speed**: pick the joint velocity you need (rad/s) → required motor speed = joint speed × gear ratio.
4. **Gear ratio**: `τ_joint = τ_motor × ratio × efficiency`. High ratios (100:1+) give torque but poor
   back-drivability (bad for legged impacts); quasi-direct-drive (6–10:1 + big BLDC) is the modern legged choice.
5. **Encoder**: resolution at the joint = motor encoder counts × gear ratio. Absolute encoders avoid homing.

Worked example from `lab_humanoid` (values are first guesses in the URDF, **not** measured motor data):
- Knee, robot ~14 kg: if one leg supports ~10 kg of body at a 0.3 m lever in a deep squat →
  `τ ≈ 10 × 9.81 × 0.3 ≈ 29 Nm` static → 60–100 Nm peak. The URDF currently says `effort="40"`, which is
  fine for the test stand but too low for real squatting. This is exactly the kind of gap you resolve before buying motors.

## Typical actuator classes

| Class | Torque | Interface | Notes |
|---|---|---|---|
| Hobby PWM servo | 0.2–3 Nm | PWM, position only, no feedback | toy arms only |
| Smart serial servo (Dynamixel, Feetech STS/SCS) | 1–10 Nm | UART/RS-485, position/velocity/current modes, encoder feedback | best starting point for a small humanoid; has a ros2_control driver ecosystem |
| BLDC + planetary (quasi-direct-drive) | 10–100+ Nm | CAN/EtherCAT, torque control | legged robots, RL locomotion |
| Harmonic-drive actuators | high | various | industrial arms; stiff, low backlash, low back-drivability |

## Simulation vs real hardware: keep them separate
- Simulated joints in `lab_arm`/`lab_humanoid` obey the URDF `<limit effort velocity>` and `<dynamics damping friction>`.
  These are **assumptions**. Real servos add saturation, latency, compliance, thermal limits and noise.
- Before trusting a controller on hardware: run it on **mock hardware** (no motion risk), then Gazebo/Isaac with
  realistic limits, then the real robot **on a stand** with low gains and a hardware e-stop.
- Never run an RL policy trained in simulation on real motors without domain randomization of mass, friction,
  motor strength and latency, and without torque limits enforced in the hardware interface.

## Connecting real servos later (plan)
1. Pick servos per joint from the sizing table; record their real specs (stall torque, speed, gear ratio, encoder counts).
2. Update the URDF `<limit>` values from the datasheets (that changes simulation too, so it stays honest).
3. Add a `hardware:=real` branch in `lab_humanoid/urdf/humanoid.urdf.xacro` that loads the vendor's ros2_control
   plugin with per-joint IDs, offsets and direction signs.
4. Keep `config/controllers.yaml` unchanged; that is the point of ros2_control.
5. Test one joint at a time on the bench, then a limb, then the whole robot on a stand.
