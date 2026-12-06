"""Localization on a saved map: Gazebo sim + Nav2 bringup (map_server + AMCL + navigation).
ros2 launch lab_diffbot localization_nav.launch.py map:=$HOME/robotics_lab/mobile_robot/maps/lab_world.yaml"""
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
    # scoped group: the sim's own 'rviz:=false' must not overwrite this file's 'rviz' argument
    sim = GroupAction(scoped=True, actions=[IncludeLaunchDescription(PythonLaunchDescriptionSource(os.path.join(pkg, 'launch', 'sim.launch.py')),
                                   launch_arguments={'gui': LaunchConfiguration('gui'), 'rviz': 'false'}.items())])
    bringup = IncludeLaunchDescription(
        PythonLaunchDescriptionSource(os.path.join(nav2, 'launch', 'bringup_launch.py')),
        launch_arguments={'use_sim_time': 'true', 'slam': 'False', 'map': LaunchConfiguration('map'),
                          'params_file': os.path.join(pkg, 'config', 'nav2_params.yaml')}.items())
    rviz = Node(package='rviz2', executable='rviz2', arguments=['-d', os.path.join(pkg, 'rviz', 'nav.rviz')],
                parameters=[{'use_sim_time': True}], condition=IfCondition(LaunchConfiguration('rviz')))
    return LaunchDescription([
        DeclareLaunchArgument('gui', default_value='false'),
        DeclareLaunchArgument('rviz', default_value='false'),
        DeclareLaunchArgument('map', default_value=os.path.expanduser('~/robotics_lab/mobile_robot/maps/lab_world.yaml')),
        sim, TimerAction(period=8.0, actions=[bringup, rviz]),
    ])
