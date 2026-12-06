"""Isaac Sim 6.2 check + ROS 2 bridge demo (run with the Isaac venv python, NOT with /opt/ros sourced).

What it does, each step printed as CHECK <name>: <result>
  1. starts Isaac Sim (headless by default, --gui to show the window on DISPLAY :1)
  2. builds a scene: ground plane, light, a falling cube (physics + collision)
  3. imports lab_arm from its URDF (the same robot description Gazebo uses)
  4. adds a camera and renders an RGB frame (RTX rendering)
  5. moves the arm joints from Python (articulation control)
  6. enables the ROS 2 bridge and builds an OmniGraph that
       publishes /clock and /isaac/joint_states, subscribes /isaac/joint_command
  7. keeps running for --run_seconds so external ROS 2 nodes can talk to it

usage: python isaac_ros2_check.py --urdf /tmp/lab_arm.urdf [--gui] [--run_seconds 60] [--out /tmp/isaac_check]
"""
import argparse
import os
import sys

p = argparse.ArgumentParser()
p.add_argument("--urdf", required=True)
p.add_argument("--gui", action="store_true")
p.add_argument("--run_seconds", type=float, default=60.0)
p.add_argument("--out", default="/tmp/isaac_check")
args = p.parse_args()
os.makedirs(args.out, exist_ok=True)

from isaacsim import SimulationApp  # noqa: E402

app = SimulationApp({"headless": not args.gui, "width": 1280, "height": 720})


def check(name, ok, detail=""):
    print(f"CHECK {name}: {'PASS' if ok else 'FAIL'} {detail}", flush=True)


check("1 launch", True, "SimulationApp started")

import numpy as np  # noqa: E402
import omni.kit.app  # noqa: E402
import omni.usd  # noqa: E402
from isaacsim.core.utils.extensions import enable_extension  # noqa: E402
from pxr import Gf, UsdGeom, UsdLux, UsdPhysics  # noqa: E402

from isaacsim.core.api import World  # noqa: E402
from isaacsim.core.api.objects import DynamicCuboid  # noqa: E402

world = World(stage_units_in_meters=1.0)
world.scene.add_default_ground_plane()
stage = omni.usd.get_context().get_stage()
UsdLux.DistantLight.Define(stage, "/World/Sun").CreateIntensityAttr(3000)
cube = world.scene.add(DynamicCuboid(prim_path="/World/Cube", name="cube", position=np.array([0.6, 0.6, 1.0]),
                                     size=0.15, color=np.array([0.9, 0.2, 0.2])))
check("2 scene", stage.GetPrimAtPath("/World/defaultGroundPlane").IsValid(), "ground plane + light + dynamic cube")

# ---- 3. URDF import (same file Gazebo uses) ----
import omni.kit.commands  # noqa: E402

enable_extension("isaacsim.asset.importer.urdf")
app.update()
ok, cfg = omni.kit.commands.execute("URDFCreateImportConfig")
cfg.merge_fixed_joints = False
cfg.fix_base = True
cfg.make_default_prim = False
cfg.default_drive_type = 1  # position drive
cfg.default_drive_strength = 1e4
cfg.default_position_drive_damping = 1e3
ok, robot_path = omni.kit.commands.execute("URDFParseAndImportFile", urdf_path=args.urdf, import_config=cfg,
                                           get_articulation_root=True)
check("3 import robot (URDF)", bool(ok and robot_path), str(robot_path))

from isaacsim.core.prims import SingleArticulation  # noqa: E402

arm = world.scene.add(SingleArticulation(prim_path=robot_path, name="lab_arm"))

# ---- 4. camera ----
from isaacsim.sensors.camera import Camera  # noqa: E402

cam = Camera(prim_path="/World/Camera", position=np.array([2.0, 2.0, 1.5]), resolution=(640, 480),
             frequency=20)
world.reset()
cam.initialize()
cam.set_world_pose(position=np.array([2.0, 2.0, 1.5]),
                   orientation=np.array([0.88, -0.17, 0.12, 0.42]), camera_axes="world")
z0 = cube.get_world_pose()[0][2]
for _ in range(240):
    world.step(render=True)
z1 = cube.get_world_pose()[0][2]
check("6 physics", z1 < z0 - 0.5, f"cube fell {z0:.2f} -> {z1:.2f} m")
check("7 collisions", 0.05 < z1 < 0.15, f"cube rests on the ground at z={z1:.3f} (half-size 0.075)")
rgb = cam.get_rgba()
ok_img = rgb is not None and getattr(rgb, "size", 0) > 0 and float(np.asarray(rgb)[..., :3].std()) > 1.0
if ok_img:
    from PIL import Image
    Image.fromarray(np.asarray(rgb)[..., :3].astype(np.uint8)).save(os.path.join(args.out, "camera_rgb.png"))
check("4 camera (RTX render)", ok_img, f"frame {getattr(rgb, 'shape', None)} saved to {args.out}/camera_rgb.png")

# ---- 5/8. joint movement from Python ----
names = arm.dof_names
check("3b articulation", len(names) >= 3, f"DoF: {names}")
from isaacsim.core.utils.types import ArticulationAction  # noqa: E402

target = np.zeros(len(names))
target[names.index("shoulder_joint")] = 0.6
target[names.index("elbow_joint")] = -0.9
arm.apply_action(ArticulationAction(joint_positions=target))
for _ in range(240):
    world.step(render=False)
q = arm.get_joint_positions()
check("8 joint movement", abs(q[names.index("shoulder_joint")] - 0.6) < 0.05 and abs(q[names.index("elbow_joint")] + 0.9) < 0.05,
      f"shoulder={q[names.index('shoulder_joint')]:.3f} elbow={q[names.index('elbow_joint')]:.3f} (targets 0.6/-0.9)")

# ---- 9. ROS 2 bridge + OmniGraph ----
enable_extension("isaacsim.ros2.bridge")
for _ in range(10):
    app.update()
import omni.graph.core as og  # noqa: E402

og.Controller.edit(
    {"graph_path": "/World/ROS2Graph", "evaluator_name": "execution"},
    {
        og.Controller.Keys.CREATE_NODES: [
            ("Tick", "omni.graph.action.OnPlaybackTick"),
            ("SimTime", "isaacsim.core.nodes.IsaacReadSimulationTime"),
            ("PubClock", "isaacsim.ros2.bridge.ROS2PublishClock"),
            ("PubJoints", "isaacsim.ros2.bridge.ROS2PublishJointState"),
            ("SubJoints", "isaacsim.ros2.bridge.ROS2SubscribeJointState"),
            ("Ctrl", "isaacsim.core.nodes.IsaacArticulationController"),
        ],
        og.Controller.Keys.CONNECT: [
            ("Tick.outputs:tick", "PubClock.inputs:execIn"),
            ("Tick.outputs:tick", "PubJoints.inputs:execIn"),
            ("Tick.outputs:tick", "SubJoints.inputs:execIn"),
            ("Tick.outputs:tick", "Ctrl.inputs:execIn"),
            ("SimTime.outputs:simulationTime", "PubClock.inputs:timeStamp"),
            ("SimTime.outputs:simulationTime", "PubJoints.inputs:timeStamp"),
            ("SubJoints.outputs:jointNames", "Ctrl.inputs:jointNames"),
            ("SubJoints.outputs:positionCommand", "Ctrl.inputs:positionCommand"),
        ],
        og.Controller.Keys.SET_VALUES: [
            ("PubJoints.inputs:topicName", "/isaac/joint_states"),
            ("PubJoints.inputs:targetPrim", robot_path),
            ("SubJoints.inputs:topicName", "/isaac/joint_command"),
            ("Ctrl.inputs:targetPrim", robot_path),
        ],
    },
)
check("9 ROS 2 bridge", True, "OmniGraph: /clock, /isaac/joint_states (pub), /isaac/joint_command (sub)")
print("READY_FOR_ROS2", flush=True)

world.play()
steps = int(args.run_seconds * 60)
for i in range(steps):
    world.step(render=args.gui)
    if i % 120 == 0:
        q = arm.get_joint_positions()
        print(f"STATE t={i/60:.1f}s shoulder={q[names.index('shoulder_joint')]:.3f} elbow={q[names.index('elbow_joint')]:.3f}", flush=True)
app.close()
sys.exit(0)
