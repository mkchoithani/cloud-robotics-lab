"""ros2_control with MOCK hardware (virtual servos, no physics) + RViz.
This is the exact control stack a real robot would use; only the hardware plugin differs.
ros2 launch lab_humanoid mock.launch.py [rviz:=true]   then: ros2 run lab_humanoid pose_demo.py all"""
import os
from ament_index_python.packages import get_package_share_directory
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument
from launch.conditions import IfCondition
from launch.substitutions import Command, LaunchConfiguration
from launch_ros.actions import Node
from launch_ros.parameter_descriptions import ParameterValue


def generate_launch_description():
    pkg = get_package_share_directory('lab_humanoid')
    desc = ParameterValue(Command(['xacro ', os.path.join(pkg, 'urdf', 'humanoid.urdf.xacro'), ' hardware:=mock']), value_type=str)
    ctrl = os.path.join(pkg, 'config', 'controllers.yaml')
    return LaunchDescription([
        DeclareLaunchArgument('rviz', default_value='false'),
        Node(package='robot_state_publisher', executable='robot_state_publisher', parameters=[{'robot_description': desc}]),
        Node(package='controller_manager', executable='ros2_control_node', parameters=[ctrl], output='screen'),
        Node(package='controller_manager', executable='spawner', arguments=['joint_state_broadcaster', 'whole_body_controller']),
        Node(package='rviz2', executable='rviz2', arguments=['-d', os.path.join(pkg, 'rviz', 'humanoid.rviz')],
             condition=IfCondition(LaunchConfiguration('rviz'))),
    ])
