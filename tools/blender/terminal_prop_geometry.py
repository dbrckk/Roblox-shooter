"""Shared atlas, silhouette tools, and glTF orientation for Terminal Zero props."""
import math

import bpy
from mathutils import Matrix

PALETTE={
    "petrol":(.10,.24,.28), "sea":(.16,.42,.45), "slate":(.13,.21,.25), "rubber":(.047,.065,.078),
    "salt":(.77,.83,.76), "amber":(.91,.42,.14), "copper":(.51,.28,.15), "mint":(.21,.76,.68),
    "blue":(.19,.57,.79), "hinge":(.31,.40,.42), "sand":(.62,.54,.38), "ice":(.56,.84,.83)
}
TILE={k:(i%4,i//4) for i,k in enumerate(PALETTE)}

def init_palette(colors=None, label="TZ starter palette"):
    global mat,TILE
    colors=PALETTE if colors is None else colors
    assert 0<len(colors)<=16,"The palette has sixteen padded tiles"
    TILE={k:(i%4,i//4) for i,k in enumerate(colors)}
    atlas=bpy.data.images.new(label,128,128,alpha=False)
    pix=[.08,.08,.08,1.0]*(128**2)
    for name,(tx,ty) in TILE.items():
        for y in range(ty*32,(ty+1)*32):
            for x in range(tx*32,(tx+1)*32):
                i=(y*128+x)*4
                pix[i:i+4]=[*colors[name],1.]
    atlas.pixels.foreach_set(pix)
    atlas.file_format="PNG"
    atlas.pack()
    mat=bpy.data.materials.new("TZ polymer and dock markings")
    mat.use_nodes=True
    nodes=mat.node_tree.nodes
    bs=nodes.get("Principled BSDF")
    bs.inputs["Roughness"].default_value=.65
    im=nodes.new("ShaderNodeTexImage")
    im.image=atlas
    im.interpolation="Closest"
    mat.node_tree.links.new(im.outputs["Color"],bs.inputs["Base Color"])


def bind(g,ob,color):
    ob.data.materials.append(mat)
    for layer in list(ob.data.uv_layers):
        ob.data.uv_layers.remove(layer)
    uv=ob.data.uv_layers.new(name="Dock pigmentation")
    x,y=TILE[color]
    for f in ob.data.polygons:
        for i,k in enumerate(f.loop_indices):
            angle=math.tau*i/f.loop_total
            uv.data[k].uv=((x+.5+.22*math.cos(angle))/4,(y+.5+.22*math.sin(angle))/4)
    g.append(ob)


def bevel(ob,width):
    mod=ob.modifiers.new("Soft edge","BEVEL")
    mod.width,mod.segments=width,1
    bpy.context.view_layer.objects.active=ob
    bpy.ops.object.modifier_apply(modifier=mod.name)


def box(g,name,pos,size,color,edge=.024):
    bpy.ops.mesh.primitive_cube_add(size=1,location=pos)
    ob=bpy.context.object
    ob.name=name
    ob.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if edge:
        bevel(ob,edge)
    bind(g,ob,color)


def cut(g,name,contour,y,w,color,edge=.02):
    # Side silhouette traced in the X/Z plane; concave polygons allowed.
    # Convert to a consistent clockwise winding before extrusion.
    if sum(x*z2-x2*z for (x,z),(x2,z2) in zip(contour,contour[1:]+contour[:1]))<0:
        contour=contour[::-1]
    n=len(contour)
    verts=[(x,y+s*w/2,z) for s in (-1,1) for x,z in contour]
    faces=[tuple(range(n)),tuple(reversed(range(n,2*n)))]
    faces += [(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)]
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    ob=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(ob)
    ob.select_set(True)
    if edge:
        bevel(ob,edge)
    bind(g,ob,color)


def shard(g,name,x,y,z,r,w,color,edge=.014):
    cut(g,name,[(x+math.cos(math.tau*i/6)*r,z+math.sin(math.tau*i/6)*r)
                for i in range(6)],y,w,color,edge)


def finish(g,name):
    # Rebase combined geometry around the authored hold, not the mesh centre.
    bpy.ops.object.select_all(action="DESELECT")
    for ob in g:
        ob.select_set(True)
    bpy.context.view_layer.objects.active=g[0]
    bpy.ops.object.join()
    ob=bpy.context.object
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    bpy.context.scene.cursor.location=(0,0,0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    ob.name=name
    ob.data.name=name+"_MESH"
    return ob


def export(ob,path):
    # +X authoring direction becomes -Y Blender and +Z in the glTF file.
    to_view=Matrix.Rotation(-math.pi/2,4,"Z")
    ob.data.transform(to_view)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active=ob
    bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",
                              use_selection=True,export_animations=False)
    ob.data.transform(to_view.inverted())
