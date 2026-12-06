"""Publishes 'hello N' on /lab_chatter at 2 Hz."""
import rclpy
from rclpy.node import Node
from std_msgs.msg import String


class Talker(Node):
    def __init__(self):
        super().__init__('lab_py_talker')
        self.pub = self.create_publisher(String, 'lab_chatter', 10)
        self.n = 0
        self.create_timer(0.5, self.tick)

    def tick(self):
        msg = String(data=f'hello from python {self.n}')
        self.pub.publish(msg)
        self.get_logger().info(f'published: {msg.data}')
        self.n += 1


def main():
    rclpy.init()
    rclpy.spin(Talker())


if __name__ == '__main__':
    main()
