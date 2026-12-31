"""Original industrial modular kit. Run with Blender 4.5 in background."""
import argparse
import hashlib
import json
import sys
from pathlib import Path
import bpy
sys.path.insert(0, str(Path(__file__).resolve().parent))
from generate_cover import cube, material

def build(kind):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    steel = material("Charcoal steel", (.09,.13,.16), .75,.4)
    edge = material("Brushed alloy", (.32,.36,.39), .8,.36)
    orange = material("Safety amber", (.9,.25,.035), .3,.48)
    dark = material("Recess", (.025,.035,.045), .3,.65)
    def c(n,x,y,z,w,d,h,m=steel,b=.012):
        return cube(n,(x,y,z),(w,d,h),m,b)
    if kind == "barricade":
        c("Armored core",0,0,.6,2.8,.65,1.2)
        for x in (-1.25,1.25):
            c("Foot",x,0,.09,.28,1,.18,edge)
        for x in (-.85,0,.85):
            c("Inset",x,-.335,.65,.7,.04,.65,dark)
            c("Marker",x,-.36,.42,.55,.02,.07,orange)
    elif kind == "crate":
        c("Cargo shell",0,0,.55,1.4,1.1,1.1)
        for x in (-.62,.62):
            for y in (-.48,.48):
                c("Corner",x,y,.55,.13,.13,1.1,edge)
        for z in (.16,.94):
            c("Front rail",0,-.56,z,1.3,.08,.1,edge)
        c("Latch",0,-.61,.62,.22,.07,.17,orange)
    elif kind == "container":
        c("Shell",0,0,1.3,4,2.2,2.6)
        for i in range(13):
            for y in (-1.12,1.12):
                c("Corrugation",-1.8+i*.3,y,1.3,.12,.08,2.3,edge,0)
        for x in (-1.94,1.94):
            for y in (-1.04,1.04):
                c("Corner post",x,y,1.3,.14,.14,2.6,edge)
        for y in (-.53,.53):
            c("Door",2.015,y,1.3,.04,1,2.3,dark)
            c("Lock bar",2.06,y,1.3,.06,.07,2.1,edge)
    elif kind == "gantry":
        for x in (-1.4,1.4):
            c("Column",x,0,1.5,.22,.3,3,edge)
            c("Base",x,0,.08,.55,.65,.16)
        c("Crossbeam",0,0,3,3.2,.35,.3)
        for x in (-1.15,1.15):
            brace=c("Brace",x,0,2.65,.12,.22,.8,edge)
            brace.rotation_euler.y = .65 if x<0 else -.65
        c("Warning strip",0,-.19,3,2.8,.025,.08,orange)
    elif kind == "duct":
        c("Duct shell",0,0,.55,2.8,.8,1.1)
        for x in (-1.3,0,1.3):
            c("Flange",x,0,.55,.12,.94,1.18,edge)
        for i in range(8):
            c("Vent slot",-.98+i*.28,-.415,.65,.16,.03,.45,dark)
    elif kind == "facade":
        c("Wall panel",0,0,1.5,3,.25,3)
        for x in (-1.4,0,1.4):
            c("Vertical seam",x,-.15,1.5,.08,.08,2.9,edge)
        for x in (-.72,.72):
            c("Recessed bay",x,-.15,1.65,1.15,.04,1.7,dark)
            c("Sill",x,-.2,.78,1.2,.14,.09,edge)
        c("Safety band",0,-.16,.25,2.8,.03,.12,orange)
    else:
        raise ValueError(kind)

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--output-dir",required=True)
    a=p.parse_args(sys.argv[sys.argv.index("--")+1:])
    out=Path(a.output_dir).resolve()
    out.mkdir(parents=True,exist_ok=True)
    catalog=[]
    for kind in ("barricade","crate","container","gantry","duct","facade"):
        build(kind)
        meshes=[o for o in bpy.context.scene.objects if o.type=="MESH"]
        bpy.ops.object.select_all(action="DESELECT")
        for o in meshes: o.select_set(True)
        bpy.context.view_layer.objects.active=meshes[0]
        name="iy_v2_"+kind
        path=out/(name+".glb")
        bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",use_selection=True,export_apply=True,export_yup=True)
        triangles=sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons)
        if not 0<triangles<=5000: raise ValueError(f"{name}: triangle budget {triangles}")
        row=dict(asset_name=name,file=path.name,sha256=hashlib.sha256(path.read_bytes()).hexdigest(),size_bytes=path.stat().st_size,triangles=triangles,roblox_asset_id=None,status="generated_not_uploaded",collision="native_proxy",license="original_project_asset")
        catalog.append(row)
        (out/(name+".manifest.json")).write_text(json.dumps(row,indent=2)+"\n")
    (out/"catalog.json").write_text(json.dumps({"schema_version":2,"assets":catalog},indent=2)+"\n")
if __name__=="__main__": main()
