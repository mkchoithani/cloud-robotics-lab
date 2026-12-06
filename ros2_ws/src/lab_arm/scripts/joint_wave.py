#!/usr/bin/env python3
"""Publishes a smooth sine 'wave' on /joint_states for every movable joint (RViz-only mode,
no physics). Shows how joint states drive robot_state_publisher -> TF -> RViz."""
import math
import rclpy
from rclpy.node import Node
from sensor_msgs.msg import JointState

JOINTS = {'shoulder_joint': (0.0, 0.8), 'elbow_joint': (0.4, 1.0), 'wrist_joint': (0.0, 3.14), 'gripper_joint': (0.02, 0.02)}


class Wave(Node):
    def __init__(self):
        super().__init__('joint_wave')
        self.pub = self.create_publisher(JointState, 'joint_states', 10)
        self.t0 = self.get_clock().now()
        self.create_timer(0.02, self.tick)

    def tick(self):
        t = (self.get_clock().now() - self.t0).nanoseconds * 1e-9
        msg = JointState()
        msg.header.stamp = self.get_clock().now().to_msg()
        for name, (mid, amp) in JOINTS.items():
            msg.name.append(name)
            msg.position.append(mid + amp * math.sin(0.5 * t))
        self.pub.publish(msg)


def main():
    rclpy.init()
    rclpy.spin(Wave())


if __name__ == '__main__':
    main()
