#!/usr/bin/env python3
"""Sends named whole-body poses to /whole_body_controller (joint_trajectory_controller).
usage: pose_demo.py [wave|squat|t_pose|home|all]   - works the same on mock hardware, Gazebo or real servos."""
import sys
import rclpy
from rclpy.action import ActionClient
from rclpy.node import Node
from control_msgs.action import FollowJointTrajectory
from trajectory_msgs.msg import JointTrajectoryPoint
from builtin_interfaces.msg import Duration

POSES = {
    'home': {},
    't_pose': {'left_shoulder_roll': 1.5, 'right_shoulder_roll': -1.5},
    'wave': {'right_shoulder_pitch': -2.6, 'right_elbow_pitch': -1.2, 'neck_yaw': -0.5, 'neck_pitch': 0.2},
    'squat': {'left_hip_pitch': -1.0, 'right_hip_pitch': -1.0, 'left_knee_pitch': 1.9, 'right_knee_pitch': 1.9,
              'left_ankle_pitch': -0.9, 'right_ankle_pitch': -0.9, 'left_shoulder_pitch': -1.2, 'right_shoulder_pitch': -1.2},
}
JOINTS = ['neck_yaw', 'neck_pitch', 'waist_yaw', 'left_shoulder_pitch', 'left_shoulder_roll', 'left_elbow_pitch', 'right_shoulder_pitch', 'right_shoulder_roll', 'right_elbow_pitch', 'left_hip_yaw', 'left_hip_roll', 'left_hip_pitch', 'left_knee_pitch', 'left_ankle_pitch', 'left_ankle_roll', 'right_hip_yaw', 'right_hip_roll', 'right_hip_pitch', 'right_knee_pitch', 'right_ankle_pitch', 'right_ankle_roll']


class PoseDemo(Node):
    def __init__(self):
        super().__init__('pose_demo')
        self.cli = ActionClient(self, FollowJointTrajectory, '/whole_body_controller/follow_joint_trajectory')

    def go(self, name, secs=3):
        target = POSES[name]
        goal = FollowJointTrajectory.Goal()
        goal.trajectory.joint_names = JOINTS
        goal.trajectory.points = [JointTrajectoryPoint(positions=[float(target.get(j, 0.0)) for j in JOINTS],
                                                       time_from_start=Duration(sec=secs))]
        self.cli.wait_for_server()
        h = self.cli.send_goal_async(goal); rclpy.spin_until_future_complete(self, h)
        r = h.result().get_result_async(); rclpy.spin_until_future_complete(self, r)
        code = r.result().result.error_code
        print(f"pose {name}: {'SUCCEEDED' if code == 0 else 'FAILED code ' + str(code)}", flush=True)
        return code == 0


def main():
    rclpy.init()
    n = PoseDemo()
    seq = ['t_pose', 'wave', 'squat', 'home'] if (len(sys.argv) < 2 or sys.argv[1] == 'all') else [sys.argv[1]]
    ok = all([n.go(p) for p in seq])
    rclpy.shutdown()
    sys.exit(0 if ok else 1)


if __name__ == '__main__':
    main()
