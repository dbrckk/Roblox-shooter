"""Generate original, nonfunctional Terminal Zero game props and their distant meshes."""
import argparse
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0,str(Path(__file__).resolve().parent))
from terminal_prop_geometry import box, cut, export, finish, init_palette, shard

p=argparse.ArgumentParser()
p.add_argument("--out",type=Path,required=True)
p.add_argument("--no-render",action="store_true")
a=p.parse_args(sys.argv[sys.argv.index("--")+1:])
a.out.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()
bpy.context.preferences.filepaths.save_version=0

init_palette()


def build(kind, near):
    g=[]
    if kind=="arc":
        # Long fork and stepped rear balanced around the hand attachment.
        cut(g,"Dock Arc casing",[(-1.32,.19),(-1.10,.47),(-.49,.62),(.80,.58),
            (1.45,.49),(1.85,.30),(1.67,.13),(.36,.09),(-.26,.06),(-.94,-.02)],0,.42,"petrol",.05)
        cut(g,"Cushioned hold",[(-.30,.20),(.22,.15),(.12,-.17),(-.08,-.29),(-.39,-.17)],0,.36,"rubber",.038)
        for side in (-1,1):
            cut(g,"Lateral fork",[(.54,.48),(1.42,.47),(1.86,.34),(1.98,.12),
                (1.67,.07),(1.40,.23),(.52,.25)],side*.224,.16,"sea",.035)
            box(g,"Brass end marker",(1.68,side*.238,.272),(.24,.18,.17),"amber",.035)
            if near:
                for i in range(3):
                    shard(g,"Ceramic inlay",1.17+.18*i,side*.309,.376,.064,.03,"mint")
                cut(g,"Pale rear cheek",[(-1.15,.28),(-.90,.46),(-.46,.51),(-.55,.29),(-.80,.17),(-1.02,.16)],
                    side*.217,.07,"salt",.021)
                box(g,"Recessed badge",(.01,side*.232,.417),(.42,.07,.155),"slate")
                box(g,"Indicator",(.02,side*.274,.432),(.28,.019,.052),"mint",.009)
        box(g,"Top crown",(.43,0,.565),(.74,.37,.11),"slate",.03)
        if near:
            for i in range(4):
                box(g,"Top grip ridges",(.18+i*.142,0,.631),(.07,.28,.043),"hinge",.01)

    if kind=="veille":
        # Tall compact triangle with a side-facing signal window.
        cut(g,"Dock Veille enclosure",[(-.56,.39),(-.40,.68),(.18,.70),(.65,.46),(.63,.27),
            (.20,.19),(.03,.05),(-.34,.08),(-.60,.23)],0,.47,"slate",.055)
        cut(g,"Cushioned hold",[(-.26,.24),(.22,.19),(.18,-.21),(-.04,-.35),(-.39,-.26),
            (-.41,.03)],0,.39,"rubber",.04)
        cut(g,"Upper colored shield",[(-.52,.40),(-.40,.66),(-.08,.74),(.27,.69),(.46,.51),
            (.27,.44),(-.28,.45)],0,.50,"amber",.039)
        for side in (-1,1):
            shard(g,"Enamel status bezel",.11,side*.248,.391,.215,.11,"sea",.029)
            shard(g,"Blue marker glass",.11,side*.312,.391,.135,.04,"blue")
            if near:
                box(g,"Cream edge tab",(-.265,side*.275,.380),(.18,.05,.12),"salt")
                box(g,"Lower trim",(-.11,side*.204,-.209),(.27,.062,.088),"hinge")
                shard(g,"Window status center",.11,side*.339,.391,.065,.023,"ice",.009)
        box(g,"Bright sign at tip",(.599,0,.411),(.14,.37,.12),"salt",.03)

    if kind=="balise-main":
        # A rounded, fully blunt rescue marker, distinct from both other props.
        cut(g,"Hand beacon stem",[(-.49,-.13),(-.48,.08),(.20,.17),(.61,.21),
            (.71,.09),(.60,-.11),(.07,-.19)],0,.35,"rubber",.038)
        cut(g,"Rounded enclosure",[(.31,.10),(.45,.36),(.75,.49),(1.01,.44),(1.23,.23),
            (1.26,.015),(1.02,-.20),(.73,-.24),(.43,-.14)],0,.46,"slate",.06)
        for side in (-1,1):
            shard(g,"Round signal surround",.80,side*.254,.112,.292,.11,"salt",.028)
            shard(g,"Round amber panel",.80,side*.315,.112,.208,.08,"amber",.019)
            if near:
                box(g,"Readable plus stripe",(.80,side*.36,.112),(.225,.021,.054),"salt",.008)
                box(g,"Readable plus stem",(.80,side*.366,.112),(.055,.014,.225),"salt",.008)
                for i in range(2):
                    box(g,"Reflective grip wrap",(-.29+i*.15,side*.183,-.016),(.06,.046,.169),"sea",.012)
        box(g,"Bumper on base",(-.455,0,-.021),(.15,.43,.32),"sea",.051)
    return g


for i,kind in enumerate(("arc","veille","balise-main")):
    for near in (True,False):
        variant="near" if near else "far"
        ob=finish(build(kind,near),"TZ_START_"+kind.upper().replace("-","_")+"_"+variant.upper())
        export(ob,a.out/f"TZ-start-{kind}-{variant}-v1.glb")
        col_name="Détail" if near else "Silhouette distante"
        col=bpy.data.collections.get(col_name)
        if col is None:
            col=bpy.data.collections.new(col_name)
            bpy.context.scene.collection.children.link(col)
        for old in list(ob.users_collection):
            old.objects.unlink(ob)
        col.objects.link(ob)
        ob.location=(-.15 if near else 4.2,0,2.50-i*1.25)

bpy.ops.wm.save_as_mainfile(filepath=str(a.out/"TZ-Kit-Depart-v1.blend"))

if not a.no_render:
    bpy.data.collections["Silhouette distante"].hide_render=True
    scene=bpy.context.scene
    scene.render.engine="CYCLES"
    scene.cycles.samples=36
    scene.cycles.use_denoising=False
    scene.world.color=(.19,.19,.19)
    scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage=1050,900,100
    bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.46))
    floor=bpy.data.materials.new("TZ slate stage")
    floor.diffuse_color=(.022,.042,.053,1)
    bpy.context.object.data.materials.append(floor)

    def aim(ob,at):
        ob.rotation_euler=(Vector(at)-ob.location).to_track_quat("-Z","Y").to_euler()

    for name,pos,color,power,size in (
        ("Open bay",(-3,-6,9),(.81,.93,1),1450,7),
        ("Warm edge",(5,-4,4),(1,.78,.49),1050,5),
        ("Workshop rim",(-1,5,6),(.60,.84,1),1250,6),
    ):
        light=bpy.data.lights.new(name,"AREA")
        light.color,light.energy,light.size=color,power,size
        ob=bpy.data.objects.new(name,light)
        scene.collection.objects.link(ob)
        ob.location=pos
        aim(ob,(0,0,1.6))
    lens=bpy.data.cameras.new("Starter line-up")
    cam=bpy.data.objects.new(lens.name,lens)
    scene.collection.objects.link(cam)
    cam.location=(3,-14,5.7)
    lens.type,lens.ortho_scale="ORTHO",5.5
    aim(cam,(.17,0,1.45))
    scene.camera=cam
    scene.render.filepath=str(a.out/"TZ-Kit-Depart-v1.png")
    bpy.ops.render.render(write_still=True)
