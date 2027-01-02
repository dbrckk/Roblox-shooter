"""Five original, nonfunctional sci-fi props for the Terminal Zero supply offers."""
import argparse
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0,str(Path(__file__).resolve().parent))
from terminal_prop_geometry import box, cut, export, finish, init_palette, shard

NAMES=("ronde","mistral","onde","prisme","horizon")


def build(name,near):
    g=[]
    settings={
        # Four base silhouette features: case, grip, lateral shield, and main indicator.
        "ronde":(
            [(-.59,.23),(-.49,.62),(-.17,.77),(.17,.70),(.46,.51),(.50,.22),
             (.24,.04),(-.19,.06),(-.49,.15)],.42,"slate","salt",
            [(-.42,.25),(-.27,.54),(.08,.58),(.32,.44),(.23,.18),(-.10,.14)],
            .01,.36,.15,"amber"),
        "mistral":(
            [(-.73,.27),(-.58,.65),(-.23,.73),(.49,.69),(.78,.45),(.66,.32),
             (.15,.19),(-.25,.04),(-.69,.13)],.41,"petrol","sea",
            [(-.58,.44),(-.27,.65),(.49,.60),(.66,.44),(.35,.34),(-.47,.31)],
            .32,.48,.12,"mint"),
        "onde":(
            [(-.98,.14),(-.80,.46),(-.36,.62),(.83,.64),(1.54,.56),(1.63,.24),
             (1.14,.11),(.34,.09),(-.21,.16),(-.68,.04)],.49,"slate","amber",
            [(.36,.44),(.78,.56),(1.40,.53),(1.54,.39),(1.38,.19),(.53,.20)],
            1.16,.38,.15,"salt"),
        "prisme":(
            [(-1.14,.10),(-1.08,.40),(-.66,.47),(-.27,.65),(.57,.60),(1.43,.44),
             (1.64,.29),(1.56,.14),(.40,.16),(-.25,.03),(-.70,-.03)],.38,"petrol","salt",
            [(-.99,.23),(-.71,.39),(-.16,.56),(.48,.52),(.91,.42),(.57,.29),(-.30,.16)],
            .47,.39,.12,"blue"),
        "horizon":(
            [(-1.23,.10),(-1.11,.40),(-.70,.57),(-.27,.63),(.64,.62),(1.43,.52),
             (2.03,.44),(2.20,.31),(1.98,.10),(1.08,.16),(.38,.09),(-.34,.04),(-.84,-.04)],
            .38,"slate","sand",
            [(.53,.51),(1.34,.47),(2.01,.37),(1.93,.19),(1.23,.19),(.50,.29)],
            1.70,.33,.13,"amber")
    }
    outline,width,base,shade,panel,lx,lz,r,light=settings[name]
    cut(g,"Sealed polymer case",outline,0,width,base,.04)
    cut(g,"Rubber player hold",[(-.30,.21),(.18,.18),(.135,-.19),(-.03,-.31),
         (-.30,-.24),(-.40,-.11)],0,.32,"rubber",.036)
    for s in (-1,1):
        cut(g,"Colored relief panel",panel,s*(width/2+.011),.086,shade,.023)
        shard(g,"Graphic signal badge",lx,s*(width/2+.067),lz,r,.052,light)
        if near:
            shard(g,"Signal center",lx,s*(width/2+.103),lz,r*.49,.025,"ice",.009)
            for i in range(3):
                box(g,"Stamped plate grip line",(-.24+i*.095,s*.175,-.159),(.038,.037,.087),"hinge",.008)

    if name=="ronde":
        for s in (-1,1):
            shard(g,"Large rounded shoulder",-.26,s*.25,.54,.24,.14,"slate",.035)
            if near:
                for i in range(3):
                    shard(g,"Amber window indicator",-.38+i*.12,s*.33,.56,.042,.024,"amber",.009)
    elif name=="mistral":
        box(g,"Teal carry bridge",(-.23,0,.752),(.63,.34,.14),"sea",.048)
        if near:
            for i in range(4):
                box(g,"Bridge grip strakes",(-.43+i*.135,0,.81),(.065,.30,.043),"hinge",.011)
    elif name=="onde":
        box(g,"Wide rounded foreplate",(1.32,0,.345),(.46,.67,.40),"slate",.09)
        if near:
            for i in range(3):
                box(g,"Visibility stripe",(.44+.15*i,0,.65),(.089,.49,.038),"amber",.01)
    elif name=="prisme":
        cut(g,"Hexagonal instrument",[(.14,.57),(.30,.87),(.58,.93),(.84,.72),
            (.72,.51),(.26,.50)],0,.33,"sea",.034)
        for s in (-1,1):
            shard(g,"Prism window",.48,s*.18,.724,.129,.048,"ice",.02)
            if near:
                box(g,"Rear calibration stamp",(-.55,s*.238,.306),(.25,.041,.09),"blue",.013)
    elif name=="horizon":
        cut(g,"Elevated sensor spine",[(-.93,.49),(-.65,.76),(.73,.83),(1.35,.67),
            (1.20,.52),(.47,.59),(-.60,.55)],0,.27,"hinge",.032)
        if near:
            for s in (-1,1):
                for i in range(3):
                    box(g,"Spine identifier",(.44+i*.185,s*.157,.714),(.10,.033,.055),"amber",.008)
    return g


def render(out):
    bpy.data.collections["Loin"].hide_render=True
    scene=bpy.context.scene
    scene.render.engine="CYCLES"
    scene.cycles.samples=36
    scene.cycles.use_denoising=False
    scene.world.color=(.20,.20,.20)
    scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage=1350,840,100
    bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.52))
    mat=bpy.data.materials.new("TZ depot sweep")
    mat.diffuse_color=(.029,.053,.069,1)
    bpy.context.object.data.materials.append(mat)

    def aim(ob,at):
        ob.rotation_euler=(Vector(at)-ob.location).to_track_quat("-Z","Y").to_euler()

    for name,pos,color,power,size in (
        ("Open bay",(-5,-7,8),(.81,.93,1),1700,8),
        ("Warm edge",(6,-5,4),(1,.78,.49),1400,6),
        ("Workshop rim",(-1,5,7),(.60,.84,1),1450,7),
    ):
        light=bpy.data.lights.new(name,"AREA")
        light.color,light.energy,light.size=color,power,size
        ob=bpy.data.objects.new(name,light)
        scene.collection.objects.link(ob)
        ob.location=pos
        aim(ob,(0,0,1.8))
    lens=bpy.data.cameras.new("Supply silhouettes")
    cam=bpy.data.objects.new(lens.name,lens)
    scene.collection.objects.link(cam)
    cam.location=(2.2,-17,6.0)
    lens.type,lens.ortho_scale="ORTHO",8.65
    aim(cam,(0,0,1.78))
    scene.camera=cam
    scene.render.filepath=str(out/"TZ-Casiers-v1.png")
    bpy.ops.render.render(write_still=True)


def main():
    p=argparse.ArgumentParser()
    p.add_argument("--out",type=Path,required=True)
    p.add_argument("--no-render",action="store_true")
    a=p.parse_args(sys.argv[sys.argv.index("--")+1:])
    a.out.mkdir(parents=True,exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    bpy.context.preferences.filepaths.save_version=0
    init_palette()
    stage=((-2.25,0,3.37),(1.72,0,3.37),(-2.20,0,1.87),(1.72,0,1.87),(-.54,0,.43))
    for near in (True,False):
        col=bpy.data.collections.new("Proche" if near else "Loin")
        bpy.context.scene.collection.children.link(col)
        lod="near" if near else "far"
        for name,(x,y,z) in zip(NAMES,stage):
            ob=finish(build(name,near),f"TZ_RACK_{name.upper()}_{lod.upper()}")
            export(ob,a.out/f"TZ-rack-{name}-{lod}-v1.glb")
            for old in list(ob.users_collection):
                old.objects.unlink(ob)
            col.objects.link(ob)
            ob.location=(x+(0 if near else 8.5),y,z)
    bpy.ops.wm.save_as_mainfile(filepath=str(a.out/"TZ-Casiers-v1.blend"))
    if not a.no_render:
        render(a.out)


if __name__=="__main__":
    main()
