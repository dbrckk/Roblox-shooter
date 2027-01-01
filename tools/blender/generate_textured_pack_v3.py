"""Offline V3 prototype generator; never modifies or uploads V2 assets."""
import argparse
import hashlib
import json
import math
import random
import sys
from pathlib import Path
import bpy
sys.path.insert(0, str(Path(__file__).resolve().parent))
from generate_industrial_pack import build

KINDS = ("barricade", "crate", "container", "gantry", "duct", "facade")
RES = 256

def image(name, pixels, linear=False):
    im = bpy.data.images.new(name, width=RES, height=RES, alpha=False)
    if linear:
        im.colorspace_settings.name = "Non-Color"
    im.pixels.foreach_set(pixels)
    im.update()
    im.pack()
    return im

def texture_material(mat):
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    base = tuple(bsdf.inputs["Base Color"].default_value)[:3]
    rough = bsdf.inputs["Roughness"].default_value
    rng = random.Random(mat.name)
    heights = [rng.random() for _ in range(RES*RES)]
    color, roughness, normal = [], [], []
    for y in range(RES):
        for x in range(RES):
            i = y*RES+x
            grain = heights[i]-.5
            scratch = .14 if (x*17+y*3)%113 == 0 else 0
            color.extend([min(1,max(0,c*(1+grain*.16)+scratch)) for c in base]+[1])
            v = min(1,max(.08,rough+grain*.16+scratch))
            roughness.extend([v,v,v,1])
            dx = (heights[y*RES+(x+1)%RES]-heights[y*RES+(x-1)%RES])*.12
            dy = (heights[((y+1)%RES)*RES+x]-heights[((y-1)%RES)*RES+x])*.12
            length = math.sqrt(1+dx*dx+dy*dy)
            normal.extend([.5+dx/(2*length),.5+dy/(2*length),.5+1/(2*length),1])
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    for suffix,pixels,linear,socket in (
        ("color",color,False,"Base Color"),
        ("rough",roughness,True,"Roughness"),
        ("normal",normal,True,"Normal"),
    ):
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = image(mat.name+"_"+suffix,pixels,linear)
        if suffix == "normal":
            n = nodes.new("ShaderNodeNormalMap")
            links.new(tex.outputs["Color"],n.inputs["Color"])
            links.new(n.outputs["Normal"],bsdf.inputs[socket])
        else:
            links.new(tex.outputs["Color"],bsdf.inputs[socket])

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--output-dir",required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    out = Path(args.output_dir).resolve()
    out.mkdir(parents=True,exist_ok=False)
    rows = []
    for kind in KINDS:
        build(kind)
        meshes = [o for o in bpy.context.scene.objects if o.type=="MESH"]
        mats = {m for o in meshes for m in o.data.materials}
        for mat in sorted(mats,key=lambda m:m.name):
            texture_material(mat)
        triangles = sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons)
        if not 0 < triangles <= 5000:
            raise ValueError("triangle budget exceeded")
        bpy.ops.object.select_all(action="DESELECT")
        for o in meshes: o.select_set(True)
        bpy.context.view_layer.objects.active = meshes[0]
        bpy.ops.object.join()
        path = out / ("iy_v3_"+kind+".glb")
        bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",
            use_selection=True,export_apply=True,export_yup=True)
        if path.stat().st_size > 8*1024*1024:
            raise ValueError("GLB size budget exceeded")
        rows.append(dict(file=path.name,triangles=triangles,sha256=hashlib.sha256(path.read_bytes()).hexdigest(),
            size_bytes=path.stat().st_size,status="generated_not_uploaded"))
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.object.delete(use_global=False)
        for mat in list(bpy.data.materials):
            if mat.users==0: bpy.data.materials.remove(mat)
        for im in list(bpy.data.images):
            if im.users==0: bpy.data.images.remove(im)
    (out/"catalog.json").write_text(json.dumps(dict(schema_version=3,assets=rows),indent=2)+"\n")
if __name__=="__main__":
    main()
