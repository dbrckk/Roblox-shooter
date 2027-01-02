"""Generate three editable R6 rigs from the checked-in Roblox source meshes."""
import argparse
import json
from pathlib import Path
import subprocess
import sys

import bpy
from mathutils import Vector

HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE))
from rig_terminal_breaker import FPS, PIVOTS, actions, bind

NAMES={"WALKER":"Marcheur","SPRINTER":"Sprinteur","BRUISER":"Cogneur"}


def clips(luau):
    raw=subprocess.check_output([luau,str(HERE/"sample_terminal_infected.luau")],text=True)
    table={kind:{} for kind in NAMES}
    for line in raw.splitlines():
        kind,action,frame,*angles=line.split()
        assert len(angles)==6
        table[kind].setdefault(action,{})[int(frame)]=tuple(map(float,angles))
    assert all(set(r)=={"Veille","Déplacement","Frappe"} for r in table.values())
    return table


def verify(objects,tracks,actions_by_name):
    scene=bpy.context.scene
    result={}
    for name,rows in actions_by_name.items():
        for k,t in tracks.items():
            t.mute=k!=name
        poses=[]
        for frame in (1,max(2,len(rows)//4),len(rows)):
            scene.frame_set(frame)
            points={}
            dep=bpy.context.evaluated_depsgraph_get()
            for key,ob in objects.items():
                ev=ob.evaluated_get(dep)
                points[key]=tuple(tuple(round(c,5) for c in ev.matrix_world @ v.co) for v in ev.data.vertices)
            poses.append(points)
        assert poses[0]==poses[-1], name
        assert all(p[k]==poses[0][k] for p in poses for k in ("TORSO","HEAD")), name
        assert (poses[0]==poses[1])==(name=="Veille"), name
        result[name]={"frames":len(rows),"start_end_match":True,"torso_and_head_fixed":True}
    return result


def review(directory,label):
    scene=bpy.context.scene
    scene.render.engine="CYCLES"
    scene.cycles.samples=16
    scene.cycles.use_denoising=False
    scene.world=bpy.data.worlds.new("Quai / ciel")
    scene.world.color=(.17,.18,.20)
    scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage=505,560,100
    bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.025))
    floor=bpy.data.materials.new("Quai / sol")
    floor.diffuse_color=(.034,.046,.054,1)
    bpy.context.object.data.materials.append(floor)

    def aim(obj, point):
        obj.rotation_euler=(Vector(point)-obj.location).to_track_quat("-Z","Y").to_euler()
    for name,pos,color,power in (
        ("Jour diffus",(-5,-7,8),(.74,.87,1),1580),
        ("Lampe quai",(5,-4,6),(1,.81,.62),1120),
        ("Contour",(1,4,7),(1,.76,.53),1510),
    ):
        src=bpy.data.lights.new(name,"AREA")
        src.color,src.energy,src.size=color,power,6
        light=bpy.data.objects.new(name,src)
        scene.collection.objects.link(light)
        light.location=pos
        aim(light,(0,0,2.4))
    lens=bpy.data.cameras.new("Lecture de la silhouette")
    camera=bpy.data.objects.new(lens.name,lens)
    scene.collection.objects.link(camera)
    camera.location=(7.1,-13.5,5)
    lens.type,lens.ortho_scale="ORTHO",6.4
    aim(camera,(0,0,2.45))
    scene.camera=camera
    scene.render.filepath=str(directory/f"{label}.png")
    bpy.ops.render.render(write_still=True)


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--out",type=Path,required=True)
    parser.add_argument("--luau",default="luau")
    parser.add_argument("--no-render",action="store_true")
    args=parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    args.out.mkdir(parents=True,exist_ok=True)
    by_kind=clips(args.luau)
    assets=HERE.parents[1]/"assets/blender/terminal-zero"
    report={}
    for kind,label in NAMES.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.filepaths.save_version=0
        source=assets/f"TZ-{kind.lower()}-v1.glb"
        bpy.ops.import_scene.gltf(filepath=str(source))
        rig,objects=bind(kind)
        tracks=actions(rig,by_kind[kind])
        summary=verify(objects,tracks,by_kind[kind])
        for name,track in tracks.items():
            track.mute=name!="Déplacement"
        scene=bpy.context.scene
        scene.render.fps=FPS
        scene.frame_start,scene.frame_end=1,len(by_kind[kind]["Déplacement"])
        scene.frame_set(1+(scene.frame_end-1)//4)
        bpy.ops.file.pack_all()
        bpy.ops.wm.save_as_mainfile(filepath=str(args.out/f"TZ-{label}-Rig-v1.blend"))
        report[kind]={"source":source.name,"pivot_count":len(PIVOTS),"actions":summary}
        if not args.no_render:
            review(args.out,label)
    (args.out/"TZ-Infectes-Rig.validation.json").write_text(json.dumps({
        "fps":FPS,"studio_validated":False,"variants":report,
    },indent=2,ensure_ascii=False)+"\n",encoding="utf-8")


if __name__=="__main__":
    main()
