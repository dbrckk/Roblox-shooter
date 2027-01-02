"""Model Terminal Zero's original Phaser boss on the existing six R6 pivots."""
import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0,str(Path(__file__).resolve().parent))
import terminal_prop_geometry as geo

COLORS={
    "cloth":(.115,.126,.184),"ink":(.06,.069,.10),"bone":(.72,.695,.74),
    "shadow":(.36,.34,.45),"skin":(.46,.40,.50),"amethyst":(.48,.28,.67),
    "lilac":(.76,.55,.88),"crest":(.63,.39,.78),"light":(.89,.80,.95),
    "oxide":(.38,.29,.31),"steel":(.26,.26,.38),"seam":(.23,.195,.305),
}
PIVOTS={
    "TORSO":(0,0,3),"HEAD":(0,0,4.5),
    "LEFT_ARM":(-1.5,0,3),"RIGHT_ARM":(1.5,0,3),
    "LEFT_LEG":(-.5,0,1),"RIGHT_LEG":(.5,0,1),
}


def loft(g,name,rings,tone,n=8):
    verts,faces=[],[]
    for z,x,y,rx,ry in rings:
        for i in range(n):
            angle=(i+.5)*math.tau/n
            c,s=math.cos(angle),math.sin(angle)
            verts.append((x+rx*math.copysign(abs(c)**.79,c),y+ry*math.copysign(abs(s)**.79,s),z))
    faces.append(tuple(reversed(range(n))))
    for row in range(len(rings)-1):
        for i in range(n):
            j=(i+1)%n
            faces.append((row*n+i,row*n+j,(row+1)*n+j,(row+1)*n+i))
    faces.append(tuple(range(len(verts)-n,len(verts))))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    ob=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(ob)
    geo.bind(g,ob,tone)


def crystal(g,name,foot,tip,radius,tone,n=5):
    # Low-poly facets rise to an inclined point, with one highlighted face.
    base,top=Vector(foot),Vector(tip)
    axis=(top-base).normalized()
    u=axis.cross(Vector((0,1,0))).normalized()
    w=axis.cross(u)
    rings=[]
    for t,r in ((0,radius*.65),(.26,radius),(.64,radius*.73)):
        rings.append([base.lerp(top,t)+r*(math.cos(i*math.tau/n)*u+math.sin(i*math.tau/n)*w) for i in range(n)])
    verts=[p for ring in rings for p in ring]+[top]
    faces=[tuple(reversed(range(n)))]
    for row in range(2):
        for i in range(n):
            j=(i+1)%n
            faces.append((row*n+i,row*n+j,(row+1)*n+j,(row+1)*n+i))
    for i in range(n):
        faces.append((2*n+i,2*n+(i+1)%n,3*n))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    ob=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(ob)
    geo.bind(g,ob,tone)
    uv=mesh.uv_layers[0]
    tx,ty=geo.TILE["lilac" if tone!="bone" else "light"]
    for i in (2,7,12):
        face=mesh.polygons[i]
        for j,k in enumerate(face.loop_indices):
            a=math.tau*j/face.loop_total
            uv.data[k].uv=((tx+.5+.22*math.cos(a))/4,(ty+.5+.22*math.sin(a))/4)


def art():
    parts={name:[] for name in PIVOTS}
    body,head=parts["TORSO"],parts["HEAD"]
    loft(body,"Twisted depot uniform",[(1.94,.04,.05,.63,.36),(2.35,.025,.07,.69,.41),
        (2.91,0,.03,.77,.44),(3.50,-.04,.01,.82,.47),(3.88,-.03,.04,.65,.36),(4.03,0,.04,.43,.32)],"cloth")
    loft(body,"Split standing collar",[(3.63,0,.035,.53,.42),(3.98,0,.05,.53,.39),
        (4.17,.045,.045,.38,.32)],"seam")
    geo.cut(body,"Ceramic left chest plate",[(-.78,3.54),(-.49,3.75),(-.06,3.31),(-.23,2.77),(-.65,2.85)],
            -.362,.22,"bone",.066)
    geo.cut(body,"Cracked breast shell",[(.12,3.47),(.44,3.67),(.70,3.50),(.63,2.90),(.26,2.72),(.06,3.08)],
            -.327,.22,"steel",.064)
    geo.shard(body,"Recessed phase signature",.005,-.51,3.21,.235,.095,"amethyst",.027)
    geo.shard(body,"Pale pulse core",.005,-.563,3.21,.104,.035,"light",.013)
    geo.box(body,"Webbing waist",(0,.02,2.22),(1.43,.89,.16),"ink",.035)
    geo.box(body,"Worn depot tag",(.36,-.46,2.58),(.28,.067,.25),"bone",.038)
    geo.box(body,"Back transport strut",(0,.527,3.17),(.67,.27,1.14),"steel",.09)
    crystal(body,"Back ceramic stanchion",(.32,.43,3.16),(.61,.70,4.26),.165,"amethyst")
    crystal(body,"Back crystal",(-.35,.38,3.30),(-.48,.67,4.18),.18,"crest")

    loft(head,"Weathered face and jaw",[(4.04,.045,-.07,.34,.24),(4.21,.02,-.115,.49,.33),
        (4.43,0,-.04,.58,.40),(4.70,-.06,.02,.57,.40),(4.93,-.06,.06,.36,.33)],"skin")
    loft(head,"Broken hood shell",[(4.41,-.04,.16,.55,.27),(4.68,-.08,.17,.60,.34),
        (4.95,-.10,.14,.53,.38),(5.10,-.13,.14,.44,.28)],"cloth")
    geo.cut(head,"Faceted ceramic brow",[(-.61,4.68),(-.43,4.90),(.01,4.91),(.47,4.76),
        (.35,4.51),(.065,4.61),(-.40,4.55)],-.342,.19,"bone",.042)
    geo.box(head,"Deep eye recess",(-.038,-.451,4.534),(.89,.088,.155),"ink",.043)
    geo.box(head,"Narrow left eye",(-.253,-.505,4.549),(.22,.038,.053),"light",.015)
    geo.box(head,"Narrow right eye",(.167,-.505,4.535),(.17,.040,.050),"light",.014)
    geo.box(head,"Mouth edge",(-.095,-.414,4.267),(.43,.076,.085),"shadow",.022)
    crystal(head,"Main crown splinter",(-.23,.035,4.91),(-.59,.055,5.75),.19,"crest")
    crystal(head,"Rear crown splinter",(-.38,.26,4.85),(-.77,.27,5.53),.14,"amethyst")
    crystal(head,"Diagonal crown splinter",(.09,.13,4.99),(.27,.29,5.52),.14,"lilac")
    crystal(head,"Low contrasting shard",(.29,.11,4.87),(.58,.04,5.22),.11,"bone")

    for s,side in ((-1,"LEFT"),(1,"RIGHT")):
        x=s*1.40
        arm,leg=parts[side+"_ARM"],parts[side+"_LEG"]
        loft(arm,"Uneven sleeve",[(2.24,x,-.14,.24,.25),(2.61,x,-.093,.27,.29),
            (3.06,x,-.022,.33,.31),(3.51,s*1.12,.02,.43,.35),(3.77,s*1.05,.025,.37,.31)],"cloth")
        loft(arm,"Long fingers, grouped silhouette",[(1.94,x+s*.043,-.19,.17,.18),
            (2.08,x+s*.056,-.18,.24,.23),(2.39,x,-.13,.23,.24)],"skin")
        geo.box(arm,"Visible thumb",(x-s*.18,-.25,2.17),(.15,.16,.21),"shadow",.044)
        geo.box(arm,"Layered sleeve cuff",(x,-.12,2.47),(.49,.54,.27),"seam",.04)
        if s<0:
            geo.box(arm,"Broken pale shoulder",(x+.10,-.04,3.55),(.78,.74,.38),"bone",.095)
            crystal(arm,"Large shoulder prism",(x+.10,-.04,3.57),(x-.31,.10,4.32),.19,"crest")
            crystal(arm,"Shoulder fragment",(x+.04,.20,3.59),(x-.12,.53,4.02),.12,"amethyst")
        else:
            geo.box(arm,"Long fault guard",(x,-.297,2.96),(.48,.17,.59),"steel",.072)
            crystal(arm,"Forearm crystal",(x,-.255,2.65),(x+.10,-.42,3.19),.17,"amethyst")
        x=s*.48
        loft(leg,"Heavy work trousers",[(.32,x,.05,.31,.30),(.73,x,.06,.33,.32),
            (1.17,x,.035,.40,.37),(1.72,x,.03,.42,.38),(2.13,x,.037,.39,.38)],"cloth")
        geo.box(leg,"Worn boot",(x,-.11,.25),(.71,.95,.50),"ink",.071)
        geo.box(leg,"Cap and sole",(x,-.31,.19),(.64,.62,.22),"steel",.055)
        geo.box(leg,"Knotted knee wrap",(x,-.313,1.10),(.50,.19,.41),"seam",.064)
        if s>0:
            geo.box(leg,"Broken knee brace",(x,-.405,1.07),(.38,.084,.25),"bone",.045)
        else:
            crystal(leg,"Shin splinter",(x,-.27,.71),(x+s*.15,-.34,1.28),.13,"crest")

    objects=[]
    for name,pivot in PIVOTS.items():
        ob=geo.finish(parts[name],"TZ_PHASER_"+name)
        bpy.context.scene.cursor.location=pivot
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
        objects.append(ob)
    return objects


def render(out,objects):
    scene=bpy.context.scene
    scene.render.engine="CYCLES"
    scene.cycles.samples=36
    scene.cycles.use_denoising=False
    scene.world.color=(.20,.20,.20)
    # Back view is a review copy, not a second exported character.
    pivot=Vector((2.0,0,0))
    for ob in objects:
        back=ob.copy()
        bpy.context.collection.objects.link(back)
        back.rotation_euler.z=math.pi
        back.location=pivot+Vector((-ob.location.x,-ob.location.y,ob.location.z))
        ob.location.x-=2.0
    bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.015))
    ground=bpy.data.materials.new("Slate depot stage")
    ground.diffuse_color=(.026,.041,.067,1)
    bpy.context.object.data.materials.append(ground)

    def aim(obj,at):
        obj.rotation_euler=(Vector(at)-obj.location).to_track_quat("-Z","Y").to_euler()

    for name,pos,color,power,size in (
        ("Cool pier",(-5,-7,9),(.79,.88,1),1550,8),
        ("Neutral slit",(5,-4,6),(1,.87,.74),1020,6),
        ("Lilac outline",(2,4,8),(.74,.67,1),1400,6),
    ):
        src=bpy.data.lights.new(name,"AREA")
        src.color,src.energy,src.size=color,power,size
        ob=bpy.data.objects.new(name,src)
        scene.collection.objects.link(ob)
        ob.location=pos
        aim(ob,(0,0,2.65))
    lens=bpy.data.cameras.new("Front and back")
    cam=bpy.data.objects.new(lens.name,lens)
    scene.collection.objects.link(cam)
    cam.location=(1.9,-16,6.6)
    lens.type,lens.ortho_scale="ORTHO",9.15
    aim(cam,(0,0,2.80))
    scene.camera=cam
    scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage=1100,865,100
    scene.render.filepath=str(out/"TZ-Dephaseur-v1.png")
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
    geo.init_palette(COLORS,"TZ Phaser quartz and ceramic")
    objects=art()
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objects:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(args.out/"TZ-phaser-v1.glb"),export_format="GLB",
                              use_selection=True,export_animations=False)
    bpy.ops.wm.save_as_mainfile(filepath=str(args.out/"TZ-Dephaseur-v1.blend"))
    if not args.no_render:
        render(args.out,objects)


if __name__=="__main__":
    main()
