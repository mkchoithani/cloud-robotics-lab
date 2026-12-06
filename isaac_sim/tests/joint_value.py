#!/usr/bin/env python3
"""Print one field of one joint from the next /joint_states message.
usage: joint_value.py <position|velocity|effort> <joint_name> [timeout_s]"""
import sys
import rclpy
from rclpy.node import Node
from sensor_msgs.msg import JointState


def main():
    field, joint = sys.argv[1], sys.argv[2]
    timeout = float(sys.argv[3]) if len(sys.argv) > 3 else 10.0
    rclpy.init()
    node = Node('joint_value_probe')
    out = {}
    node.create_subscription(JointState, '/joint_states',
                             lambda m: out.update(dict(zip(m.name, getattr(m, field)))) if joint in m.name else None, 10)
    end = node.get_clock().now().nanoseconds + timeout * 1e9
    while rclpy.ok() and joint not in out and node.get_clock().now().nanoseconds < end:
        rclpy.spin_once(node, timeout_sec=0.2)
    print(round(out[joint], 3) if joint in out else 'nan')
    rclpy.shutdown()


if __name__ == '__main__':
    main()
