#!/usr/bin/env python3
"""Send Nav2 goals in the map frame and report PASS/FAIL per goal.
usage: nav_goals.py <localizer: slam_toolbox|amcl> x1,y1 [x2,y2 ...]"""
import math
import sys
import rclpy
from geometry_msgs.msg import PoseStamped, PoseWithCovarianceStamped
from nav2_simple_commander.robot_navigator import BasicNavigator, TaskResult
from rclpy.duration import Duration
from tf2_ros import Buffer, TransformListener


def pose(nav, x, y):
    p = PoseStamped()
    p.header.frame_id = 'map'
    p.header.stamp = nav.get_clock().now().to_msg()
    p.pose.position.x, p.pose.position.y = x, y
    p.pose.orientation.w = 1.0
    return p


def main():
    rclpy.init()
    localizer = sys.argv[1]
    goals = [tuple(map(float, g.split(','))) for g in sys.argv[2:]]
    nav = BasicNavigator()
    tf = Buffer()
    TransformListener(tf, nav)
    amcl_count = [0]   # AMCL publishes /amcl_pose only while it updates (robot moving), so count during the run
    nav.create_subscription(PoseWithCovarianceStamped, 'amcl_pose', lambda m: amcl_count.__setitem__(0, amcl_count[0] + 1), 10)
    if localizer == 'amcl':
        nav.setInitialPose(pose(nav, 0.0, 0.0))
    nav.waitUntilNav2Active(localizer=localizer)
    fails = 0
    for i, (x, y) in enumerate(goals, 1):
        path = nav.getPath(pose(nav, 0.0, 0.0), pose(nav, x, y), use_start=False)
        plen = sum(math.dist((a.pose.position.x, a.pose.position.y), (b.pose.position.x, b.pose.position.y))
                   for a, b in zip(path.poses, path.poses[1:])) if path else float('nan')
        nav.goToPose(pose(nav, x, y))
        while not nav.isTaskComplete():
            rclpy.spin_once(nav, timeout_sec=0.5)
            if nav.getFeedback() and Duration.from_msg(nav.getFeedback().navigation_time) > Duration(seconds=240):
                nav.cancelTask()
        res = nav.getResult()
        for _ in range(20):
            rclpy.spin_once(nav, timeout_sec=0.1)
        t = tf.lookup_transform('map', 'base_footprint', rclpy.time.Time())
        fx, fy = t.transform.translation.x, t.transform.translation.y
        err = math.dist((fx, fy), (x, y))
        ok = res == TaskResult.SUCCEEDED and err < 0.5
        fails += 0 if ok else 1
        print(f"{'PASS' if ok else 'FAIL'}  goal {i} ({x:.1f},{y:.1f})  result={res.name if hasattr(res,'name') else res}  "
              f"final=({fx:.2f},{fy:.2f}) error={err:.2f} m  planned path={plen:.2f} m", flush=True)
    if localizer == 'amcl':
        print(f"AMCL_POSE_COUNT {amcl_count[0]}", flush=True)
    nav.destroy_node()
    rclpy.shutdown()
    sys.exit(fails)


if __name__ == '__main__':
    main()
