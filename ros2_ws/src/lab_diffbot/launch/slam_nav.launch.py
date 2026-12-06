"""Mapping + autonomous navigation: Gazebo sim + SLAM Toolbox (online async) + Nav2 + EKF.
ros2 launch lab_diffbot slam_nav.launch.py [gui:=true] [rviz:=true]
Send goals with RViz '2D Goal Pose' or: ros2 run lab_diffbot (see scripts/tests/test_nav_slam.sh)."""
import os
from ament_index_python.packages import get_package_share_directory
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument, GroupAction, IncludeLaunchDescription, TimerAction
from launch.conditions import IfCondition
from launch.launch_description_sources import PythonLaunchDescriptionSource
from launch.substitutions import LaunchConfiguration
from launch_ros.actions import Node


def generate_launch_description():
    pkg = get_package_share_directory('lab_diffbot')
    nav2 = get_package_share_directory('nav2_bringup')
    slam = get_package_share_directory('slam_toolbox')
    # scoped group: the sim's own 'rviz:=false' must not overwrite this file's 'rviz' argument
    sim = GroupAction(scoped=True, actions=[IncludeLaunchDescription(PythonLaunchDescriptionSource(os.path.join(pkg, 'launch', 'sim.launch.py')),
                                   launch_arguments={'gui': LaunchConfiguration('gui'), 'rviz': 'false'}.items())])
    slam_ld = IncludeLaunchDescription(
        PythonLaunchDescriptionSource(os.path.join(slam, 'launch', 'online_async_launch.py')),
        launch_arguments={'use_sim_time': 'true', 'slam_params_file': os.path.join(pkg, 'config', 'slam_params.yaml')}.items())
    nav = IncludeLaunchDescription(
        PythonLaunchDescriptionSource(os.path.join(nav2, 'launch', 'navigation_launch.py')),
        launch_arguments={'use_sim_time': 'true', 'params_file': os.path.join(pkg, 'config', 'nav2_params.yaml')}.items())
    ekf = Node(package='robot_localization', executable='ekf_node', name='ekf_filter_node',
               parameters=[os.path.join(pkg, 'config', 'ekf.yaml'), {'use_sim_time': True}])
    rviz = Node(package='rviz2', executable='rviz2', arguments=['-d', os.path.join(pkg, 'rviz', 'nav.rviz')],
                parameters=[{'use_sim_time': True}], condition=IfCondition(LaunchConfiguration('rviz')))
    return LaunchDescription([
        DeclareLaunchArgument('gui', default_value='false'),
        DeclareLaunchArgument('rviz', default_value='false'),
        sim,
        TimerAction(period=8.0, actions=[slam_ld, ekf]),
        TimerAction(period=12.0, actions=[nav, rviz]),
    ])
