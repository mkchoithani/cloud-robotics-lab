#!/usr/bin/env python3
"""Count lethal (>=99) cells in one nav_msgs/OccupancyGrid message. usage: costmap_cells.py <topic> [timeout_s]"""
import sys
import rclpy
from nav_msgs.msg import OccupancyGrid
from rclpy.node import Node
from rclpy.qos import DurabilityPolicy, QoSProfile, ReliabilityPolicy


def main():
    topic, timeout = sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 15.0
    rclpy.init()
    n = Node('costmap_probe')
    got = []
    for dur in (DurabilityPolicy.TRANSIENT_LOCAL, DurabilityPolicy.VOLATILE):
        n.create_subscription(OccupancyGrid, topic, lambda m: got.append(m),
                              QoSProfile(depth=1, reliability=ReliabilityPolicy.RELIABLE, durability=dur))
    end = n.get_clock().now().nanoseconds + timeout * 1e9
    while not got and n.get_clock().now().nanoseconds < end:
        rclpy.spin_once(n, timeout_sec=0.2)
    if got:
        m = got[0]
        print(sum(1 for v in m.data if v >= 99), m.info.width, m.info.height)
    else:
        print(0, 0, 0)
    rclpy.shutdown()


if __name__ == '__main__':
    main()
