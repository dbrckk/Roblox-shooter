"""Original meshes for the two covered yard crossings in TERMINAL ZÉRO."""
import argparse
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0,str(Path(__file__).resolve().parent))
import terminal_prop_geometry as geo
from generate_terminal_hangar import save_glb

PARTS=("west-frame","west-inset","east-frame","east-inset")


def geometry(part):
    pieces=[]
    west=part.startswith("west")
    accent="amber" if west else "ice"
    mid="copper" if west else "sea"
    def box(name,p,size,color,edge=.035):
        geo.box(pieces,name,p,size,color,edge)
    if part.endswith("frame"):
        for s in (-1,1):
            box("Freight rib",(s*6.10,0,4.85),(2.20,15,9.70),"petrol",0)
            for i in range(-4,5):
                box("Rolled side panel",(s*7.24,i*1.52,4.75),(.16,1.44,6.85),
                    mid if i%2==0 else "slate",.032)
            box("Side shock rail",(s*7.26,0,1.15),(.20,14.56,.40),"hinge",.05)
            box("Identification band",(s*7.27,0,7.88),(.16,14.5,.18),accent,.018)
            for y in (-7.52,7.52):
                box("Folded jamb",(s*6.51,y,4.82),(1.22,.21,9.36),"hinge",.064)
                box("Jamb factory stripe",(s*6.54,y+(1 if y>0 else -1)*.12,6.68),(.42,.06,2.38),accent,.034)
                for z in (1.36,2.03,7.96):
                    box("Recessed fastener",(s*6.57,y+(1 if y>0 else -1)*.14,z),(.23,.075,.22),"rubber",.029)
        box("Full roof slab",(0,0,8.95),(10,15,1.50),"slate",0)
        box("Pressed raised roof",(0,0,9.77),(14.55,14.94,.18),"rubber",.043)
        for i in range(-4,5):
            box("Raised anti-oil seam",(i*1.53,0,9.92),(.12,14.56,.12),"hinge",.019)
        for s in (-1,1):
            box("Accent roof edge",(0,s*7.58,9.76),(14.25,.12,.19),accent,.03)
    else:
        for s in (-1,1):
            box("Interior service spine",(s*5.13,0,3.54),(.20,14.12,1.20),mid,.05)
            box("Wall safety ribbon",(s*5.087,0,3.63),(.15,13.8,.12),accent,.018)
            box("Protective wall base",(s*5.27,0,.42),(.48,14.56,.63),"rubber",.04)
            for i in range(-3,4):
                box("Inset cartridge",(s*5.27,i*1.94,5.73),(.49,1.50,2.6),
                    "hinge" if i%2 else "slate",.06)
                box("Insulated cable cap",(s*5.18,i*1.94,7.28),(.32,.54,.36),"salt",.05)
            for i in (-1,1):
                box("End service casing",(s*5.25,i*6.6,2.17),(.45,.53,1.72),"hinge",.07)
        for i in range(-3,4):
            box("Recessed ceiling strip",(0,i*1.98,8.40),(4.9,.56,.27),
                "sand" if west else "mint",.05)
    return geo.finish(pieces,"TZ_CROSSING_"+part.upper().replace("-","_"))


def render(out):
    scene=bpy.context.scene
    scene.render.engine="CYCLES"
    scene.cycles.samples=24
    scene.cycles.use_denoising=False
    scene.world.color=(.20,.20,.20)
    def aim(obj,at):
        obj.rotation_euler=(Vector(at)-obj.location).to_track_quat("-Z","Y").to_euler()
    floor=bpy.data.materials.new("Review only / asphalt")
    floor.diffuse_color=(.075,.095,.105,1)
    bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.018))
    bpy.context.object.data.materials.append(floor)
    for name,p,color,power,size in (
        ("Cloud key",(-17,-18,28),(.67,.81,1),12700,18),
        ("Amber threshold",(-12,-16,10),(1,.71,.42),2600,10),
        ("Cool threshold",(13,-8,11),(.60,.91,1),4200,13),
        ("Rim",(3,17,23),(.48,.75,.98),7800,16),
    ):
        light=bpy.data.lights.new(name,"AREA")
        light.color,light.energy,light.size=color,power,size
        ob=bpy.data.objects.new(name,light); scene.collection.objects.link(ob)
        ob.location=p
        aim(ob,(0,0,2.5))
    data=bpy.data.cameras.new("Crossings collection")
    cam=bpy.data.objects.new(data.name,data);scene.collection.objects.link(cam)
    cam.location=(24,-52,25);data.type,data.ortho_scale="ORTHO",49
    aim(cam,(0,0,4.0));scene.camera=cam
    scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage=1350,795,100
    scene.render.filepath=str(out/"TZ-Traverses-v1.png")
    bpy.ops.render.render(write_still=True)


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--out",type=Path,required=True)
    parser.add_argument("--no-render",action="store_true")
    args=parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    args.out.mkdir(parents=True,exist_ok=True)
    bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete()
    bpy.context.preferences.filepaths.save_version=0
    geo.init_palette(label="Pigments de traverses")
    objects={}
    for part in PARTS:
        ob=geometry(part)
        save_glb(ob,args.out/f"TZ-crossing-{part}-v1.glb")
        objects[part]=ob
    for part,obj in objects.items():
        obj.location.x=-11 if part.startswith("west") else 11
    bpy.ops.wm.save_as_mainfile(filepath=str(args.out/"TZ-Traverses-v1.blend"))
    if not args.no_render:
        render(args.out)


if __name__=="__main__":
    main()
