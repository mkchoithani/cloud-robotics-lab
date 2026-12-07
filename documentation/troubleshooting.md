# Troubleshooting (every entry below actually happened while building this lab)

## Runpod / pods
| Symptom | Cause | Fix |
|---|---|---|
| `create-pod` → 400 "no longer any instances available" | GPU taken between the stock read and the create | try the next GPU or the other cloud; the skill does this automatically |
| `ssh.direct` is `null` for minutes | pod still pulling the image (first time in a data centre ≈ 3–8 min) | wait; `get-pod` until `runtime.ports` shows `22/tcp`; never create a second pod |
| `ssh: Could not resolve hostname lab-cpu` | ran on the **pod**, not the Mac | check the prompt: `root@…` is the pod |
| `bind [127.0.0.1]:5901: Address already in use` | two SSH sessions both forward the VNC port | harmless; scripts use `ssh -o ClearAllForwardings=yes` |
| IP/port changed | every new pod gets a new address | the skill rewrites `~/.ssh/config` (`lab-ssh-config.py`) |

## Isaac Sim
| Symptom | Cause | Fix |
|---|---|---|
| Isaac Sim 5.1 segfaults in `librtx.scenedb` as soon as anything renders | host driver 595 (CUDA 13.2) with Isaac Sim 5.1 | use **Isaac Sim 6.2** (recommends driver ≥ 595.58.03); verified working |
| Headless test "passes" but GUI crashes | an empty headless scene never renders | test with cameras (`run_usd_camera.py --viz none --save` or `isaac_ros2_check.py`) |
| "cannot be run as the root user" | Kit refuses root by default | `OMNI_KIT_ALLOW_ROOT=1` / `--allow-root` (set by the scripts) |
| first launch takes 5–15 min | shader / extension cache build ("Waiting for RtPso async compilation") | normal once per new pod |
| Isaac Lab 3.0: `--headless`, `--enable_cameras` unknown | 3.0 changed the CLI | use `--viz none` (headless) / `--viz kit` (window) |
| ROS 2 bridge sees nothing | Isaac started from a shell with `/opt/ros/jazzy` sourced, or different `ROS_DOMAIN_ID` | start Isaac from a clean env (`start_isaac_sim.sh`), same domain on both sides |
| A100/H100/H200 | no RT cores | Isaac Sim cannot render on them; use RTX GPUs |
| `URDFCreateImportConfig ... wasn't registered` | Isaac Sim 6.x replaced the URDF import commands | `URDFImporter(URDFImporterConfig(...)).import_urdf()` → USD → `add_reference_to_stage` |
| imported robot has no joints / "articulation root None" | the 6.x importer stores physics in a `Physics` variant set with no default | `prim.GetVariantSets().GetVariantSet("Physics").SetVariantSelection("physx")` |
| `ROS2 Bridge startup failed … libament_index_cpp.so` | Isaac started from Python without its bundled ROS libraries on the path | `ROS_DISTRO=jazzy` + `LD_LIBRARY_PATH=…/isaacsim/exts/isaacsim.ros2.core/jazzy/lib` (`start_isaac_sim.sh` sets them) |
| ROS 2 side sees nothing although the graph built | headless script finished before ROS listened (sim runs far faster than real time) | loop on wall-clock time, not a step count |
| `Environment version v0 for Isaac-Cartpole-Direct doesn't exist` | Isaac Lab 3.0 dropped the `-v0` suffix | `Isaac-Cartpole-Direct`; training script is `scripts/reinforcement_learning/train.py --rl_library rsl_rl` |

## ROS 2 / colcon
| Symptom | Cause | Fix |
|---|---|---|
| `Invalid email "x@localhost"` during build | catkin_pkg requires a TLD in `<maintainer email>` | use e.g. `name@example.com` |
| `executable 'x.py' not found on the libexec directory` | script not executable (and `--symlink-install` links to the source file) | `chmod +x` the script in `src/` |
| launch fails: "executed command showed stderr output … xacro" | xacro printed a warning (e.g. a macro parameter named `len`, which shadows a Python builtin) | rename the parameter; `xacro file.xacro >/dev/null` must print nothing |
| `ros2 topic echo` output breaks YAML parsing in scripts | extra status lines | read messages with a tiny rclpy node (`scripts/tests/joint_value.py`, `costmap_cells.py`) |
| nodes don't see each other | different `ROS_DOMAIN_ID` | `echo $ROS_DOMAIN_ID` in both terminals (tests use 42–49 on purpose) |

## Gazebo Harmonic
| Symptom | Cause | Fix |
|---|---|---|
| IMU (or any sensor) missing | its link had no `<inertial>`, so URDF→SDF dropped the link and the sensor | give every sensor link a small mass + inertia |
| robot keeps driving after the command stops | Gazebo's DiffDrive holds the last `cmd_vel` | always publish a zero Twist to stop |
| two simulations interfere (clock, topics): a test "passed" with TF from a *leftover* simulator | Gazebo transport is not separated by `ROS_DOMAIN_ID` | run one Gazebo at a time; tests now set a unique `GZ_PARTITION` per run |
| `gz_frame_id … not defined in SDF` warning | harmless in Harmonic; the frame id is still applied | ignore |
| slow GUI on the CPU pod | software rendering (llvmpipe) | fine for learning; heavy camera scenes → GPU pod |

## Nav2
| Symptom | Cause | Fix |
|---|---|---|
| navigation never starts; `ros2 lifecycle get /bt_navigator` says `unconfigured`; endless "Timed out waiting for transform … map" | intermittent Nav2 start-up hang: the lifecycle manager process runs but never configures the servers (seen once in ~6 runs) | stop everything, `fastdds shm clean`, relaunch. `test_nav_slam.sh` now waits for `active` and relaunches once automatically |
| Nav2 "never active" in AMCL mode | the navigation servers can't finish activating until AMCL has an initial pose | wait for the `amcl` node instead, then set the initial pose (RViz "2D Pose Estimate" or `nav_goals.py`) |
| `/amcl_pose` "missing" | AMCL publishes only when it updates, i.e. while the robot moves | listen while driving (the test counts updates during the drive) |

## ros2_control
| Symptom | Cause | Fix |
|---|---|---|
| `ros2 control list_controllers` hangs | controller_manager never started (robot not spawned, see xacro row) | check the launch log first; wrap CLI calls in `timeout` |
| effort command "does nothing" | joint resting on its limit, pushed further into it (gravity sagged the arm after switching controllers) | command torque away from the limit; gravity compensation is your job in effort mode |
| "Can't activate controller, command interface already claimed" | two controllers want the same joint interface | `ros2 control switch_controllers --deactivate A --activate B` |

## Remote desktop
| Symptom | Cause | Fix |
|---|---|---|
| Screen Sharing: connection refused | `ssh lab-cpu` window not open (it carries the tunnel), or desktop not started | open the ssh session; on the pod run `start_desktop.sh` |
| black desktop | nothing started yet / restart closed windows | right-click the desktop → terminal; or launch apps from VS Code (`DISPLAY=:1` is preset) |
| `vncpasswd: command not found` | Ubuntu 24.04 moved it to `tigervnc-tools` | installed by `10_base.sh` |
