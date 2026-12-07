# Navigation2, SLAM Toolbox, AMCL, Map Server, robot_localization

Installed: `navigation2`, `nav2_bringup` (map_server, AMCL, planners, controllers, behavior trees), `slam_toolbox`,
`robot_localization`, `nav2_simple_commander` (Python API).

## Configuration (`lab_diffbot/config/`)
- `nav2_params.yaml`: copied from the Jazzy `nav2_bringup` defaults; the only change is `robot_radius` 0.22 → 0.26.
  Frames already match the robot (`base_link`, `base_footprint`, `odom`, `map`, `/scan`). Controller: MPPI (Jazzy default).
- `slam_params.yaml`: SLAM Toolbox `mapper_params_online_async.yaml` defaults (frames match).
- `ekf.yaml`: robot_localization EKF fusing `/odom` + `/imu` → `/odometry/filtered`. `publish_tf: false`, because
  Gazebo's DiffDrive already publishes odom→base_footprint. On a real robot the EKF would own that transform.

## Launch files
| Command | What runs |
|---|---|
| `start_mobile_robot.sh slam` (`slam_nav.launch.py`) | Gazebo + SLAM Toolbox (mapping) + Nav2 + EKF + RViz: map **while** navigating |
| `ros2 run nav2_map_server map_saver_cli -f ~/robotics_lab/mobile_robot/maps/lab_world` | save the map |
| `start_mobile_robot.sh nav` (`localization_nav.launch.py`) | Gazebo + Nav2 bringup: map_server + **AMCL** on the saved map |

In RViz: **2D Pose Estimate** sets AMCL's start pose; **2D Goal Pose** sends a navigation goal.

## Verified (scripts/tests/test_nav_slam.sh, 7/7 PASS; re-verified 2026-12-07 with automatic start-up retry)
| Test | Result |
|---|---|
| robot_localization EKF | `/odometry/filtered` published |
| path planning + autonomous navigation (SLAM running) | goal 1 (5.8, −0.2): SUCCEEDED, 0.23 m error, path 5.97 m. Goal 2 (0.5, 6.0): SUCCEEDED, 0.10 m error, path **11.65 m** (planned around the divider wall; straight line ≈ 8.3 m) |
| mapping | `/map` 160 × 160 cells |
| obstacle detection | ~1300 lethal cells in the global costmap (walls + obstacles) |
| map saved | `mobile_robot/maps/lab_world.pgm` + `.yaml` (on your Mac too) |
| AMCL localization + navigation on the saved map | goal (4.0, 1.0) SUCCEEDED, 0.11 m error |
| AMCL pose | `/amcl_pose` in the map frame |

Goals are in the **map** frame, whose origin is where the robot started (world −3, −3).
Screenshot: `screenshots/phase7_nav2_amcl_rviz.png`.
