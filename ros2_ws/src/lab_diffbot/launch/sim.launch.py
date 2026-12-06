"""Gazebo Harmonic + lab_diffbot + ROS 2 bridge (+ optional RViz).

ros2 launch lab_diffbot sim.launch.py [gui:=true] [rviz:=true] [x:=-3.0 y:=-3.0]
gui:=false runs the Gazebo server headless (sensors still render offscreen).
"""
import os
from ament_index_python.packages import get_package_share_directory
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument, IncludeLaunchDescription
from launch.conditions import IfCondition
from launch.launch_description_sources import PythonLaunchDescriptionSource
from launch.substitutions import Command, LaunchConfiguration, PythonExpression
from launch_ros.actions import Node
from launch_ros.parameter_descriptions import ParameterValue


def generate_launch_description():
    pkg = get_package_share_directory('lab_diffbot')
    world = os.path.join(pkg, 'worlds', 'lab_world.sdf')
    xacro_file = os.path.join(pkg, 'urdf', 'diffbot.urdf.xacro')
    gui, rviz = LaunchConfiguration('gui'), LaunchConfiguration('rviz')
    robot_description = ParameterValue(Command(['xacro ', xacro_file]), value_type=str)

    gz_args = PythonExpression(["'-r -v 2 ", world, "' if '", gui, "' == 'true' else '-r -s -v 2 --headless-rendering ", world, "'"])
    gazebo = IncludeLaunchDescription(
        PythonLaunchDescriptionSource(os.path.join(get_package_share_directory('ros_gz_sim'), 'launch', 'gz_sim.launch.py')),
        launch_arguments={'gz_args': gz_args, 'on_exit_shutdown': 'true'}.items())

    rsp = Node(package='robot_state_publisher', executable='robot_state_publisher', output='screen',
               parameters=[{'robot_description': robot_description, 'use_sim_time': True}])
    spawn = Node(package='ros_gz_sim', executable='create', output='screen',
                 arguments=['-topic', 'robot_description', '-name', 'diffbot',
                            '-x', LaunchConfiguration('x'), '-y', LaunchConfiguration('y'), '-z', '0.05'])
    bridge = Node(package='ros_gz_bridge', executable='parameter_bridge', output='screen',
                  parameters=[{'config_file': os.path.join(pkg, 'config', 'bridge.yaml'), 'use_sim_time': True}])
    rviz_node = Node(package='rviz2', executable='rviz2', condition=IfCondition(rviz),
                     arguments=['-d', os.path.join(pkg, 'rviz', 'diffbot.rviz')], parameters=[{'use_sim_time': True}])

    return LaunchDescription([
        DeclareLaunchArgument('gui', default_value='false'),
        DeclareLaunchArgument('rviz', default_value='false'),
        DeclareLaunchArgument('x', default_value='-3.0'),
        DeclareLaunchArgument('y', default_value='-3.0'),
        gazebo, rsp, spawn, bridge, rviz_node,
    ])
