"""Humanoid on a test stand (fixed pelvis) in Gazebo Harmonic, controlled through gz_ros2_control.
ros2 launch lab_humanoid gazebo.launch.py [gui:=true]   then: ros2 run lab_humanoid pose_demo.py all"""
import os
from ament_index_python.packages import get_package_share_directory
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument, IncludeLaunchDescription, RegisterEventHandler
from launch.event_handlers import OnProcessExit
from launch.launch_description_sources import PythonLaunchDescriptionSource
from launch.substitutions import Command, LaunchConfiguration, PythonExpression
from launch_ros.actions import Node
from launch_ros.parameter_descriptions import ParameterValue


def generate_launch_description():
    pkg = get_package_share_directory('lab_humanoid')
    desc = ParameterValue(Command(['xacro ', os.path.join(pkg, 'urdf', 'humanoid.urdf.xacro'), ' hardware:=gazebo fixed_base:=true']), value_type=str)
    gui = LaunchConfiguration('gui')
    gz_args = PythonExpression(["'-r -v 2 empty.sdf' if '", gui, "' == 'true' else '-r -s -v 2 --headless-rendering empty.sdf'"])
    gazebo = IncludeLaunchDescription(
        PythonLaunchDescriptionSource(os.path.join(get_package_share_directory('ros_gz_sim'), 'launch', 'gz_sim.launch.py')),
        launch_arguments={'gz_args': gz_args, 'on_exit_shutdown': 'true'}.items())
    spawn = Node(package='ros_gz_sim', executable='create', arguments=['-topic', 'robot_description', '-name', 'lab_humanoid'])
    spawners = Node(package='controller_manager', executable='spawner', arguments=['joint_state_broadcaster', 'whole_body_controller'])
    return LaunchDescription([
        DeclareLaunchArgument('gui', default_value='false'),
        gazebo,
        Node(package='robot_state_publisher', executable='robot_state_publisher', parameters=[{'robot_description': desc, 'use_sim_time': True}]),
        Node(package='ros_gz_bridge', executable='parameter_bridge', arguments=['/clock@rosgraph_msgs/msg/Clock[gz.msgs.Clock']),
        spawn,
        RegisterEventHandler(OnProcessExit(target_action=spawn, on_exit=[spawners])),
    ])
