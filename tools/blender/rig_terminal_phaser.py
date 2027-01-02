"""Editable rigid R6 animation source for the Terminal Zero Phaser."""
import argparse
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Euler, Vector

sys.path.insert(0,str(Path(__file__).resolve().parent))
import generate_terminal_phaser as phaser
import terminal_prop_geometry as geo


# Orientation for an artist in Blender. Angles are canonical XYZ at the
# segment pivot; the bpy pose stores their conjugation in each bone's frame.
POSES={
    "Veille":(48,[(1,(0,0,.075,-.075,0,0)),(25,(.03,-.05,.14,-.12,0,0)),(49,(0,0,.075,-.075,0,0))]),
    "Marche":(24,[(1,(.20,-.20,.15,-.15,0,0)),(7,(.07,-.07,.15,-.15,.38,-.38)),
                  (13,(.20,-.20,.15,-.15,0,0)),(19,(.33,-.33,.15,-.15,-.38,.38)),
                  (25,(.20,-.20,.15,-.15,0,0))]),
    "Frappe":(30,[(1,(0,0,.15,-.15,0,0)),(16,(-.97,-.56,.27,-.25,.06,-.07)),
                   (19,(.65,.55,.15,-.15,0,0)),(31,(0,0,.15,-.15,0,0))]),
    "Fissure":(60,[(1,(0,0,.15,-.15,0,0)),(16,(-.35,-.59,.31,-.23,-.04,.05)),
                    (35,(-.78,-1.31,.57,-.32,-.10,.11)),(47,(-.78,-1.31,.57,-.32,-.10,.11)),
                    (48,(.49,.76,.36,-.34,-.12,.16)),(61,(0,0,.15,-.15,0,0))]),
}


# Mesh origins stay canonical for the static importer. Animation pivots
# follow SurvivalRig's shoulder/hip joints, not the centres of the pieces.
JOINTS={
    **phaser.PIVOTS,
    "LEFT_ARM":(-1.0,0,3.5),"RIGHT_ARM":(1.0,0,3.5),
    "LEFT_LEG":(-.5,0,2.0),"RIGHT_LEG":(.5,0,2.0),
}


def armature(objects):
    data=bpy.data.armatures.new("Phaser R6 master")
    rig=bpy.data.objects.new("TZ_PHASER_R6",data)
    bpy.context.collection.objects.link(rig)
    rig.show_in_front=True
    data.display_type="STICK"
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active=rig
    bpy.ops.object.mode_set(mode="EDIT")
    parent=data.edit_bones.new("MASTER")
    parent.head,parent.tail=(0,0,0),(0,0,.72)
    parent.use_deform=False
    for part,at in JOINTS.items():
        bone=data.edit_bones.new(part)
        bone.head=at
        length=.85 if part in ("TORSO","HEAD") else -.82
        bone.tail=(at[0],at[1],at[2]+length)
        bone.parent=parent if part=="TORSO" else data.edit_bones["TORSO"]
        bone.use_connect=False
    bpy.ops.object.mode_set(mode="OBJECT")
    for ob in objects:
        part=ob.name.removeprefix("TZ_PHASER_")
        group=ob.vertex_groups.new(name=part)
        group.add(list(range(len(ob.data.vertices))),1.0,"REPLACE")
        mod=ob.modifiers.new("Rigid R6 bind","ARMATURE")
        mod.object=rig
        ob.parent=rig
    assert len(data.bones)==7
    return rig


def key(rig,frame,angles):
    lp,rp,lr,rr,lh,rh=angles
    # Export pivots are in Blender authoring coordinates, before Roblox's
    # half-turn. This conjugation keeps rotation around the limb centre.
    for name,pitch,roll in (("LEFT_ARM",rp,rr),("RIGHT_ARM",lp,lr),
                             ("LEFT_LEG",rh,0),("RIGHT_LEG",lh,0)):
        bone=rig.pose.bones[name]
        basis=bone.bone.matrix_local.to_3x3()
        world=Euler((pitch,roll,0.0),"XYZ").to_matrix()
        bone.rotation_mode="QUATERNION"
        bone.rotation_quaternion=(basis.inverted() @ world @ basis).to_quaternion()
        bone.keyframe_insert(data_path="rotation_quaternion",frame=frame,group=name)


def actions(rig):
    tracks={}
    ad=rig.animation_data_create()
    for name,(duration,keys) in POSES.items():
        action=bpy.data.actions.new(name)
        action.use_fake_user=True
        ad.action=action
        for frame,angles in keys:
            key(rig,frame,angles)
        assert tuple(action.frame_range)==(1.0,float(duration+1))
        assert set(g.name for g in action.groups)=={"LEFT_ARM","RIGHT_ARM","LEFT_LEG","RIGHT_LEG"}
        ad.action=None
        track=ad.nla_tracks.new()
        track.name=name
        strip=track.strips.new(name,1,action)
        strip.extrapolation="NOTHING"
        track.mute=True
        tracks[name]=track
    tracks["Fissure"].mute=False
    return tracks


def validate(rig,objects,tracks):
    scene=bpy.context.scene
    depsgraph=bpy.context.evaluated_depsgraph_get()
    samples={}
    for name,frames in {"Veille":(1,25,49),"Marche":(1,7,25),"Frappe":(1,16,31),"Fissure":(1,35,61)}.items():
        for key,track in tracks.items():
            track.mute=key!=name
        verts=[]
        for frame in frames:
            scene.frame_set(frame)
            points=[]
            for ob in objects:
                e=ob.evaluated_get(depsgraph)
                pts=tuple(tuple(round(c,5) for c in e.matrix_world@v.co) for v in e.data.vertices)
                points.append(pts)
            verts.append(points)
        assert verts[0]==verts[2] and verts[0]!=verts[1],name
        fixed=[i for i,o in enumerate(objects) if o.name in ("TZ_PHASER_HEAD","TZ_PHASER_TORSO")]
        assert all(verts[0][i]==verts[1][i] for i in fixed),name
        samples[name]={"frames":list(frames),"loops_to_rest":True,"torso_and_head_fixed":True}
    for key,track in tracks.items(): track.mute=key!="Fissure"
    scene.frame_set(35)
    return samples


def review(out):
    scene=bpy.context.scene
    scene.render.engine="CYCLES"
    scene.cycles.samples=28
    scene.cycles.use_denoising=False
    scene.world.color=(.20,.20,.20)
    bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.015))
    ground=bpy.data.materials.new("Phaser test stage")
    ground.diffuse_color=(.026,.041,.067,1)
    bpy.context.object.data.materials.append(ground)

    def aim(obj,at):
        obj.rotation_euler=(Vector(at)-obj.location).to_track_quat("-Z","Y").to_euler()

    for name,pos,color,power,size in (
        ("Cool pier",(-5,-7,9),(.79,.88,1),1550,8),
        ("Warm practical",(5,-4,6),(1,.87,.74),1020,6),
        ("Lilac outline",(2,4,8),(.74,.67,1),1400,6),
    ):
        src=bpy.data.lights.new(name,"AREA")
        src.color,src.energy,src.size=color,power,size
        ob=bpy.data.objects.new(name,src)
        scene.collection.objects.link(ob)
        ob.location=pos
        aim(ob,(0,0,2.65))
    lens=bpy.data.cameras.new("Phaser gesture")
    cam=bpy.data.objects.new(lens.name,lens)
    scene.collection.objects.link(cam)
    cam.location=(5.6,-15,6.2)
    lens.type,lens.ortho_scale="ORTHO",7.25
    aim(cam,(0,0,2.75))
    scene.camera=cam
    scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage=870,870,100
    scene.render.filepath=str(out/"TZ-Dephaseur-Pose-Fissure.png")
    bpy.ops.render.render(write_still=True)


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--out",type=Path,required=True)
    parser.add_argument("--no-render",action="store_true")
    args=parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    args.out.mkdir(parents=True,exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    bpy.context.preferences.filepaths.save_version=0
    geo.init_palette(phaser.COLORS,"TZ Phaser quartz and ceramic")
    objects=phaser.art()
    rig=armature(objects)
    bpy.context.scene.render.fps=24
    bpy.context.scene.frame_start,bpy.context.scene.frame_end=1,61
    tracks=actions(rig)
    samples=validate(rig,objects,tracks)
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active=rig
    bpy.ops.wm.save_as_mainfile(filepath=str(args.out/"TZ-Dephaseur-Rig-v1.blend"))
    (args.out/"TZ-Dephaseur-Rig-v1.validation.json").write_text(json.dumps({
        "deforming_bones":6,"master_controls":1,"rigid_piece_count":len(objects),
        "joint_pivots_blender":JOINTS,"clips":samples,"studio_validated":False},indent=2,ensure_ascii=False)+"\n")
    if not args.no_render:
        review(args.out)


if __name__=="__main__":
    main()
