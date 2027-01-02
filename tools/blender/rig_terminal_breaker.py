"""Generate an editable R6 Dockbreaker with actions sampled from the game."""
import argparse
import json
import math
from pathlib import Path
import subprocess
import sys
import tempfile

import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
FPS = 60
PIVOTS = {
    "TORSO": (0, 0, 3), "HEAD": (0, 0, 4.5),
    "LEFT_ARM": (-1, 0, 3.5), "RIGHT_ARM": (1, 0, 3.5),
    "LEFT_LEG": (-.5, 0, 2), "RIGHT_LEG": (.5, 0, 2),
}
# Roblox rig rotated from glTF's forward +Z to Roblox's -Z. Convert its
# local vectors back into Blender authoring coordinates without reflecting.
BASIS = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))


def samples(luau):
    raw = subprocess.check_output([luau, str(HERE / "sample_terminal_breaker.luau")], text=True)
    clips, impact = {}, None
    for line in raw.splitlines():
        clip, frame, *angles = line.split()
        if clip == "IMPACT":
            impact = int(frame)
        else:
            assert len(angles) == 6 and all(math.isfinite(float(a)) for a in angles)
            clips.setdefault(clip, {})[int(frame)] = tuple(map(float, angles))
    assert set(clips) == {"Veille", "Marche", "Frappe", "Onde"} and impact
    return clips, impact


def bind(kind="BREAKER"):
    scene = bpy.context.scene
    skeleton = bpy.data.armatures.new(f"{kind} / R6")
    rig = bpy.data.objects.new(f"TZ_{kind}_R6", skeleton)
    scene.collection.objects.link(rig)
    rig.show_in_front = True
    skeleton.display_type = "STICK"
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    root = skeleton.edit_bones.new("MASTER")
    root.head, root.tail, root.use_deform = (0, 0, 0), (0, 0, .8), False
    for limb, p in PIVOTS.items():
        bone = skeleton.edit_bones.new(limb)
        bone.head, bone.tail = p, (p[0], p[1], p[2] + (.85 if limb in ("HEAD", "TORSO") else -.82))
        bone.parent = root if limb == "TORSO" else skeleton.edit_bones["TORSO"]
    bpy.ops.object.mode_set(mode="OBJECT")
    objects = {limb: bpy.data.objects[f"TZ_{kind}_" + limb] for limb in PIVOTS}
    for limb, obj in objects.items():
        group = obj.vertex_groups.new(name=limb)
        group.add(list(range(len(obj.data.vertices))), 1, "REPLACE")
        mod = obj.modifiers.new("Rigid body panel", "ARMATURE")
        mod.object = rig
        obj.parent = rig
    return rig, objects


def actions(rig, clips):
    anim, tracks = rig.animation_data_create(), {}
    shoulder = Matrix.Rotation(-1, 3, "X")  # SurvivalRig motor C0
    for name, frames in clips.items():
        action = bpy.data.actions.new(name)
        action.use_fake_user = True
        anim.action = action
        previous = {}
        for frame, (lp, rp, lr, rr, lh, rh) in frames.items():
            for limb, pitch, roll, is_arm in (
                ("LEFT_ARM", rp, rr, True), ("RIGHT_ARM", lp, lr, True),
                ("LEFT_LEG", rh, 0, False), ("RIGHT_LEG", lh, 0, False),
            ):
                delta = Matrix.Rotation(pitch, 3, "X") @ Matrix.Rotation(roll, 3, "Z")
                if is_arm:
                    delta = shoulder @ delta @ shoulder.transposed()
                delta = BASIS @ delta @ BASIS.transposed()
                pb = rig.pose.bones[limb]
                rest = pb.bone.matrix_local.to_3x3()
                q = (rest.transposed() @ delta @ rest).to_quaternion()
                if limb in previous and previous[limb].dot(q) < 0:
                    q.negate()
                previous[limb] = q.copy()
                pb.rotation_mode = "QUATERNION"
                pb.rotation_quaternion = q
                pb.keyframe_insert(data_path="rotation_quaternion", frame=frame, group=limb)
        assert tuple(action.frame_range) == (1, len(frames))
        for fc in action.fcurves:
            for k in fc.keyframe_points:
                k.interpolation = "LINEAR"
        anim.action = None
        track = anim.nla_tracks.new()
        track.name, track.mute = name, True
        track.strips.new(name, 1, action).extrapolation = "NOTHING"
        tracks[name] = track
    return tracks


def validate(objects, tracks, clips, impact):
    scene = bpy.context.scene
    summary = {}
    for clip, frames in clips.items():
        for name, track in tracks.items():
            track.mute = name != clip
        requested = (1, 17, 47, len(frames)) if clip != "Onde" else (1, 30, impact-9, impact, impact+7, len(frames))
        snapshots = []
        for f in requested:
            scene.frame_set(f)
            deps = bpy.context.evaluated_depsgraph_get()
            points = {}
            for limb, obj in objects.items():
                ev = obj.evaluated_get(deps)
                points[limb] = tuple(tuple(round(v, 5) for v in ev.matrix_world @ w.co) for w in ev.data.vertices)
            snapshots.append(points)
        assert snapshots[0] == snapshots[-1], clip
        for snap in snapshots:
            assert all(snap[k] == snapshots[0][k] for k in ("HEAD", "TORSO")), clip
        if clip != "Veille":
            assert snapshots[0] != snapshots[1], clip
        if clip == "Onde":
            assert snapshots[1] != snapshots[2] and snapshots[2] == snapshots[3] and snapshots[2] != snapshots[4]
        summary[clip] = {"frames": len(frames), "checked": list(requested), "base_pose_preserved": True}
    return summary


def render(directory, impact):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 18
    scene.cycles.use_denoising = False
    scene.world.color = (.15, .16, .19)
    scene.render.resolution_x, scene.render.resolution_y, scene.render.resolution_percentage = 505, 560, 100
    bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -.025))
    floor = bpy.data.materials.new("Quai / sol")
    floor.diffuse_color = (.035, .053, .067, 1)
    bpy.context.object.data.materials.append(floor)

    def aim(obj, point):
        obj.rotation_euler = (Vector(point) - obj.location).to_track_quat("-Z", "Y").to_euler()

    for name, pos, color, energy, size in (
        ("Quai froid", (-5, -7, 9), (.72, .87, 1), 1430, 7),
        ("Lampe orange", (5, -5, 6), (1, .74, .44), 1150, 6),
        ("Contre-jour", (2, 4, 8), (1, .61, .26), 1760, 5),
    ):
        src = bpy.data.lights.new(name, "AREA")
        src.color, src.energy, src.size = color, energy, size
        lamp = bpy.data.objects.new(name, src)
        scene.collection.objects.link(lamp)
        lamp.location = pos
        aim(lamp, (0, 0, 2.6))
    lens = bpy.data.cameras.new("Caméra de revue")
    cam = bpy.data.objects.new(lens.name, lens)
    scene.collection.objects.link(cam)
    cam.location = (3.4, -15, 5.5)
    lens.type, lens.ortho_scale = "ORTHO", 6.7
    aim(cam, (0, 0, 2.58))
    scene.camera = cam
    for label, frame in (("01-garde", 30), ("02-ouverture", impact-8), ("03-retombee", impact+7)):
        scene.frame_set(frame)
        scene.render.filepath = str(directory / (label + ".png"))
        bpy.ops.render.render(write_still=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--luau", default="luau")
    parser.add_argument("--no-render", action="store_true")
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    args.out.mkdir(parents=True, exist_ok=True)
    clips, impact = samples(args.luau)
    # Use the exact source meshes and keep the original static exports untouched.
    subprocess_args = sys.argv[:]
    bpy.context.preferences.filepaths.save_version = 0
    with tempfile.TemporaryDirectory() as source:
        sys.argv = ["blender", "--", "--out", source, "--no-render"]
        try:
            path = HERE / "generate_terminal_breaker.py"
            exec(compile(path.read_text(encoding="utf-8"), str(path), "exec"), {"__name__": "__main__"})
        finally:
            sys.argv = subprocess_args
    rig, objects = bind()
    tracks = actions(rig, clips)
    bpy.context.scene.render.fps = FPS
    summary = validate(objects, tracks, clips, impact)
    scene = bpy.context.scene
    scene.frame_start, scene.frame_end = 1, len(clips["Onde"])
    timeline = (("Garde",30), ("Avertissement",impact-8), ("Impact serveur",impact), ("Retombée",impact+7))
    for label, frame in timeline:
        scene.timeline_markers.new(label, frame=frame)
    scene.frame_set(impact-8)
    bpy.ops.wm.save_as_mainfile(filepath=str(args.out / "TZ-Brise-quai-Rig-v1.blend"))
    (args.out / "TZ-Brise-quai-Rig-v1.validation.json").write_text(json.dumps({
        "fps": FPS, "impact_frame": impact, "impact_seconds": (impact-1)/FPS,
        "deform_bones": len(objects), "blender_pivots": PIVOTS, "clips": summary,
        "studio_validated": False,
    }, ensure_ascii=False, indent=2)+"\n", encoding="utf-8")
    if not args.no_render:
        render(args.out, impact)


if __name__ == "__main__":
    main()
