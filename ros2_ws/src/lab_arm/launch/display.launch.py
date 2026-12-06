"""RViz-only: URDF -> robot_state_publisher -> TF -> RViz.
ros2 launch lab_arm display.launch.py [gui:=true]   (gui: sliders; default: automatic sine wave)"""
import os
from ament_index_python.packages import get_package_share_directory
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument
from launch.conditions import IfCondition, UnlessCondition
from launch.substitutions import Command, LaunchConfiguration
from launch_ros.actions import Node
from launch_ros.parameter_descriptions import ParameterValue


def generate_launch_description():
    pkg = get_package_share_directory('lab_arm')
    desc = ParameterValue(Command(['xacro ', os.path.join(pkg, 'urdf', 'arm.urdf.xacro')]), value_type=str)
    gui = LaunchConfiguration('gui')
    return LaunchDescription([
        DeclareLaunchArgument('gui', default_value='false'),
        DeclareLaunchArgument('rviz', default_value='true'),
        Node(package='robot_state_publisher', executable='robot_state_publisher', parameters=[{'robot_description': desc}]),
        Node(package='joint_state_publisher_gui', executable='joint_state_publisher_gui', condition=IfCondition(gui)),
        Node(package='lab_arm', executable='joint_wave.py', condition=UnlessCondition(gui)),
        Node(package='rviz2', executable='rviz2', arguments=['-d', os.path.join(pkg, 'rviz', 'arm.rviz')],
             condition=IfCondition(LaunchConfiguration('rviz'))),
    ])
