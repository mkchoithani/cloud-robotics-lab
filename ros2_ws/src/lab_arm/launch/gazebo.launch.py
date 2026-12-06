"""Gazebo Harmonic + gz_ros2_control: lab_arm with position/velocity/effort controllers.
ros2 launch lab_arm gazebo.launch.py [gui:=true] [rviz:=true]"""
import os
from ament_index_python.packages import get_package_share_directory
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument, IncludeLaunchDescription, RegisterEventHandler
from launch.conditions import IfCondition
from launch.event_handlers import OnProcessExit
from launch.launch_description_sources import PythonLaunchDescriptionSource
from launch.substitutions import Command, LaunchConfiguration, PythonExpression
from launch_ros.actions import Node
from launch_ros.parameter_descriptions import ParameterValue


def generate_launch_description():
    pkg = get_package_share_directory('lab_arm')
    desc = ParameterValue(Command(['xacro ', os.path.join(pkg, 'urdf', 'arm.urdf.xacro'), ' use_gazebo:=true']), value_type=str)
    gui = LaunchConfiguration('gui')
    gz_args = PythonExpression(["'-r -v 2 empty.sdf' if '", gui, "' == 'true' else '-r -s -v 2 --headless-rendering empty.sdf'"])
    gazebo = IncludeLaunchDescription(
        PythonLaunchDescriptionSource(os.path.join(get_package_share_directory('ros_gz_sim'), 'launch', 'gz_sim.launch.py')),
        launch_arguments={'gz_args': gz_args, 'on_exit_shutdown': 'true'}.items())
    rsp = Node(package='robot_state_publisher', executable='robot_state_publisher',
               parameters=[{'robot_description': desc, 'use_sim_time': True}])
    spawn = Node(package='ros_gz_sim', executable='create', arguments=['-topic', 'robot_description', '-name', 'lab_arm'])
    clock = Node(package='ros_gz_bridge', executable='parameter_bridge', arguments=['/clock@rosgraph_msgs/msg/Clock[gz.msgs.Clock'])
    jsb = Node(package='controller_manager', executable='spawner', arguments=['joint_state_broadcaster'])
    arm = Node(package='controller_manager', executable='spawner', arguments=['arm_controller', 'gripper_controller'])
    others = Node(package='controller_manager', executable='spawner', arguments=['velocity_controller', 'effort_controller', '--inactive'])
    rviz = Node(package='rviz2', executable='rviz2', arguments=['-d', os.path.join(pkg, 'rviz', 'arm.rviz')],
                parameters=[{'use_sim_time': True}], condition=IfCondition(LaunchConfiguration('rviz')))
    return LaunchDescription([
        DeclareLaunchArgument('gui', default_value='false'),
        DeclareLaunchArgument('rviz', default_value='false'),
        gazebo, rsp, spawn, clock,
        RegisterEventHandler(OnProcessExit(target_action=spawn, on_exit=[jsb])),
        RegisterEventHandler(OnProcessExit(target_action=jsb, on_exit=[arm])),
        RegisterEventHandler(OnProcessExit(target_action=arm, on_exit=[others])),
        rviz,
    ])
