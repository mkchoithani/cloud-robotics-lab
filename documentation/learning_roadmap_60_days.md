# 60-day hands-on robotics roadmap (toward your own humanoid)

Pace: ~1.5–2 h per day, 5 days a week. "CPU" days use `start my robotics lab` (~$0.32/hr),
"GPU" days use `start my robotics lab with GPU` (~$0.72/hr). Always end with "save and destroy my lab".
Typical cost: ~60 CPU-hours + ~15 GPU-hours ≈ **$30 over 60 days**, plus setup time (~$0.15 per CPU rebuild, ~$0.30 per GPU rebuild).

Each block lists what to **build**; the files named already exist in `~/robotics_lab` as working examples.

## Weeks 1–2: ROS 2 foundations (CPU)
| Day | Do | Done when |
|---|---|---|
| 1 | Connect VS Code + Screen Sharing; run `check_environment.sh`; read `lab_basics_py/talker.py` | you can explain node/topic/message |
| 2 | Write your own publisher (a counter) + subscriber that doubles it | `ros2 topic echo` shows doubled values |
| 3 | Same in C++ (`lab_basics_cpp`), CMakeLists, colcon | builds without warnings |
| 4 | Parameters + launch files (`ros2 param`, a launch.py starting both nodes) | change a parameter at runtime |
| 5 | Services: AddTwoInts server/client of your own | `ros2 service call` works |
| 6 | Actions: Fibonacci action server/client (feedback + cancel) | cancel mid-goal works |
| 7 | Custom msg/srv package (`rosidl`), use it from Python and C++ | both languages talk |
| 8 | TF2: static + dynamic broadcaster, `tf2_echo`, `view_frames` | a moving frame in RViz |
| 9 | rqt_graph, rqt_console, ros2 bag record/play | replay a recording |
| 10 | Review + mini-project: a "turtle follows turtle" with turtlesim | it works end to end |

## Weeks 3–4: Robot modelling + simulation (CPU)
| Day | Do |
|---|---|
| 11–12 | URDF by hand: modify `lab_arm` (add a third link); `check_urdf`; sliders in RViz |
| 13 | Xacro: turn your arm into macros with properties; compute inertia correctly |
| 14–15 | Gazebo: drive `lab_diffbot` with teleop; add a second LiDAR or a depth camera; bridge it |
| 16 | Build a new world (SDF) with ramps and obstacles; spawn your robot there |
| 17–18 | ros2_control: run `lab_arm` in Gazebo; position → velocity → effort switching; tune damping |
| 19 | Write a Python node that sends trajectories (pick-and-place motion) |
| 20 | Mini-project: your own 2-wheel robot from scratch (URDF + Gazebo + teleop) |

## Weeks 5–6: Perception, mapping, navigation (CPU)
| Day | Do |
|---|---|
| 21–22 | SLAM Toolbox: map the lab world manually (teleop), save, reload |
| 23 | AMCL: localization on your map; kidnapped-robot test |
| 24–25 | Nav2: goals from RViz, then from Python (`nav2_simple_commander`, see `scripts/tests/nav_goals.py`) |
| 26 | Tune costmaps (inflation, robot radius) and the controller (MPPI vs RPP); measure path quality |
| 27 | robot_localization: compare `/odom` vs `/odometry/filtered`; add noise |
| 28 | Camera: subscribe to `/camera/image` with OpenCV (cv_bridge), detect a coloured box |
| 29–30 | Mini-project: patrol robot visiting waypoints and logging what the camera sees |

## Weeks 7–8: Humanoid fundamentals (CPU, then GPU)
| Day | Do |
|---|---|
| 31–32 | Study `lab_humanoid`: joint axes and limits with `start_humanoid.sh sliders`; draw the kinematic tree |
| 33 | Forward kinematics: compute the foot position from joint angles in Python; compare with TF |
| 34–35 | Inverse kinematics for one leg (2-link planar), drive the leg to foot targets on mock hardware |
| 36 | Centre of mass from the URDF masses; plot it while squatting (Gazebo on the stand) |
| 37–38 | Servo sizing: fill `servo_motor_design/` with the torque per joint (servo_motor_architecture.md method) |
| 39 | Update URDF limits from real servo datasheets you might buy; rerun tests |
| 40 | Mini-project: a scripted "sit down / stand up" on the stand, smooth trajectories |

## Weeks 9–10: Isaac Sim + Isaac Lab + RL (GPU days)
| Day | Do |
|---|---|
| 41 | Isaac Sim tour: `start_isaac_sim.sh`; build a scene; import `lab_arm` URDF (see `isaac_sim/isaac_ros2_check.py`) |
| 42 | ROS 2 bridge: drive the Isaac arm from a ROS 2 node (`/isaac/joint_command`) |
| 43 | Isaac Lab: train Cartpole (`start_isaac_lab.sh train Isaac-Cartpole-Direct-v0`), then play it |
| 44 | Read the Cartpole env: observations, actions, rewards, terminations; change a reward and retrain |
| 45 | Domain randomization: randomize mass/friction; see the effect on robustness |
| 46–47 | Built-in locomotion: train a quadruped (e.g. ANYmal flat terrain) for a short run (ask before long runs) |
| 48 | Humanoid tasks in Isaac Lab (e.g. the Humanoid/H1 environments): read the env and the rewards |
| 49–50 | Import `lab_humanoid` into Isaac Lab as a new robot config (articulation, actuators) |

## Weeks 11–12: Toward your own humanoid
| Day | Do |
|---|---|
| 51–52 | A standing-balance task for `lab_humanoid` in Isaac Lab (short training first; ask before big runs) |
| 53 | Free-floating Gazebo test (`fixed_base:=false`) + a simple PD standing controller |
| 54 | Sim-to-real plan: actuator models, latency, sensor noise; list what to randomize |
| 55–56 | Hardware interface skeleton: a C++ `SystemInterface` that talks to one real or simulated servo |
| 57 | Bill of materials: servos, controller board, IMU, power, frame (from your sizing sheet) |
| 58–59 | CAD → URDF: export your first real leg design to meshes; replace boxes in the URDF |
| 60 | Review: re-run `check_environment.sh --full`, update the docs, plan the next 60 days |

**Rule of thumb:** every new idea goes mock hardware → Gazebo → Isaac → (much later) real hardware on a stand.
