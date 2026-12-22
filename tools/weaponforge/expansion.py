"""Generate local expansion art with Blender -b -P expansion.py -- OUTPUT."""
import math
import sys
from pathlib import Path
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
from build_weapons import box,cylinder,joined,pbr

def material(name,color,metal,rough):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    shader=m.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value=(*color,1)
    shader.inputs["Metallic"].default_value=metal
    shader.inputs["Roughness"].default_value=rough
    return m

def build(out,name,accent,high,textures=None):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    steel=material("Titanium",(.31,.36,.41),.81,.32)
    coat=material("Blue graphite",(.063,.107,.144),.58,.4)
    grip=material("Rubber",(.021,.029,.036),.02,.68)
    paint=material("Enamel",accent,.29,.26)
    if textures:
        steel=pbr("gunmetal",textures)
        coat=pbr("blue_graphite",textures)
        grip=pbr("carbon",textures)
        paint=pbr("accent_teal",textures)
    q,n=(2,24) if high else (0,10)
    short=name=="Revolver"
    long=name=="Marksman"
    reach=1.08 if short else 2.45 if long else 1.53
    parts=[]
    def plate(pos,dims,mat=coat):
        parts.append(box("Panel",pos,dims,mat,q))
    def tube(pos,r,d,mat=steel):
        parts.append(cylinder("Tube",pos,r,d,mat,n))
    plate((0,-.08,.04),(.32,.43,.32))
    def handle(y,z,dims,mat):
        plate((0,y+.23*(z+.15),z),dims,mat)
        parts[-1].rotation_euler[0]=-.225
    handle(-.1,-.38,(.23,.32,.55),grip)
    plate((0,.15,-.31),(.13,.32,.05),steel)
    plate((0,.31,-.23),(.13,.05,.19),steel)
    plate((0,.12,-.19),(.052,.08,.17),paint)
    tube((0,reach/2,.065),.083,reach)
    tube((0,reach-.06,.065),.119,.16,coat)
    tube((0,reach+.024,.065),.065,.01,grip)
    plate((0,reach-.14,.22),(.055,.075,.15),paint)
    if short:
        plate((0,.34,.262),(.28,.64,.078))
        plate((0,.52,-.1),(.29,.12,.32))
        plate((0,.77,-.036),(.23,.45,.12),paint)
        drum=[cylinder("Drum",(0,.27,.03),.207,.36,steel,n)]
        for i in range(6):
            a=math.pi*i/3
            drum.append(cylinder("Bore",(.138*math.cos(a),.084,.03+.138*math.sin(a)),.046,.019,grip,n))
        joined(drum,"Cylinder")
    else:
        plate((0,.31,0),(.34,1.05,.37))
        plate((0,-.51,0),(.19,.62,.155),steel)
        plate((0,-.84,-.03),(.24,.16,.35),grip)
        plate((0,1.31 if long else 1.01,0),(.29,1.17 if long else .55,.31))
        plate((0,.45,.2),(.18,1.08,.06),steel)
        for side in (-1,1):
            plate((side*.17,.44,-.075),(.02,.53,.056),paint)
            if high:
                for k in range(7 if long else 4):
                    plate((side*.15,.83+k*.139,.023),(.018,.083,.11),grip)
        if long:
            plate((0,.29,.285),(.17,.43,.13))
            tube((0,.32,.416),.115,.86,grip)
            for y in (-.08,.71):
                tube((0,y,.416),.142,.1,coat)
            tube((0,-.136,.416),.106,.013,paint)
        else:
            for x in (-.093,.093):
                plate((x,.037,.277),(.044,.094,.133),steel)
        height=.38 if long else .61
        joined([box("Clip",(0,.47,-.15-height/2),(.225,.285,height),grip,q),
                box("Heel",(0,.47,-.15-height),(.245,.31,.06),paint,q)],
               "IRONYARD_VectorSMG_Magazine" if textures else "Magazine")
        box("IRONYARD_VectorSMG_BoltInset" if textures else "BoltInset",
            (.176,.27,.067),(.03,.24,.085),steel,q)
    if high:
        for i in range(5):
            handle(-.1,-.22-i*.083,(.244,.331,.026),coat)
        for side in (-1,1):
            for y in (-.21,.039) if short else (-.147,.091,.68):
                screw=cylinder("Fastener",(.174*side,y,.03),.029,.026,steel,12)
                screw.rotation_euler=(0,math.pi/2,0)
                parts.append(screw)
            if not short:
                plate((.122*side,-.84,-.028),(.014,.081,.237),paint)
                for k in range(3):
                    plate((.176*side,.684+k*.046,-.074),(.015,.023,.056),paint)
        if long:
            plate((0,-.568,.098),(.23,.412,.134),coat)
            for i in range(5):
                tube((0,.584+i*.025,.416),.123,.013,steel)
        if short:
            plate((0,-.164,.164),(.128,.134,.1),steel)
            for k in range(4):
                plate((0,.613+.063*k,.258),(.299,.021,.038),grip)
    joined(parts,"IRONYARD_VectorSMG_Static" if textures else "Receiver")
    box("IRONYARD_WeaponOrigin",(0,0,0),(.10,.10,.10),grip,0)
    stem=name+("_LOD0" if high else "_LOD1")
    bpy.ops.export_scene.gltf(filepath=str(out/(stem+".glb")),export_format="GLB",export_yup=True)
    if high:
        if textures:
            bpy.ops.file.pack_all()
        bpy.ops.wm.save_as_mainfile(filepath=str(out/(name+".blend")))

if __name__=="__main__":
    args=sys.argv[sys.argv.index("--")+1:]
    dst=Path(args[0]).resolve()
    dst.mkdir(parents=True,exist_ok=True)
    if "--vx9-pbr" in args:
        sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"assetforge"))
        from generate_maps import BASES, generate
        from validate_weapon_exports import inspect
        import json

        for high, resolution in ((True,512),(False,256)):
            textures=dst/"textures"/str(resolution)
            textures.mkdir(parents=True,exist_ok=True)
            for key in ("gunmetal","carbon"):
                generate(key,BASES[key],textures,resolution)
            generate("blue_graphite",(64,84,98,148,125),textures,resolution)
            generate("accent_teal",(54,185,173,64,100),textures,resolution,accent=True)
            build(dst,"VectorSMG",(.025,.66,.61),high,textures)
        report={lod:inspect(dst/f"VectorSMG_{lod}.glb","vector_smg")
                for lod in ("LOD0","LOD1")}
        if report["LOD0"]["triangles"] <= report["LOD1"]["triangles"]:
            raise ValueError("VX-9 LOD1 should reduce triangle count")
        (dst/"validation_summary.json").write_text(json.dumps(report,indent=2)+"\n")
        print("VX-9 offline PBR validation",report)
        sys.exit(0)
    for weapon,color in dict(VectorSMG=(.025,.66,.61),Marksman=(.44,.63,.24),Revolver=(.94,.39,.066)).items():
        for level in (True,False):
            build(dst,weapon,color,level)
