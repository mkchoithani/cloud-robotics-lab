"""Subscribes to /lab_chatter and logs every message."""
import rclpy
from rclpy.node import Node
from std_msgs.msg import String


class Listener(Node):
    def __init__(self):
        super().__init__('lab_py_listener')
        self.create_subscription(String, 'lab_chatter', self.cb, 10)

    def cb(self, msg):
        self.get_logger().info(f'heard: {msg.data}')


def main():
    rclpy.init()
    rclpy.spin(Listener())


if __name__ == '__main__':
    main()
