"""Render generated GLBs in Blender Cycles. Pass the export directory after --."""
import bpy,sys,math
from pathlib import Path
from mathutils import Vector
dst=Path(sys.argv[sys.argv.index("--")+1]).resolve()
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
s.render.engine="CYCLES"
s.cycles.samples=24
s.cycles.use_denoising=False
s.render.resolution_x,s.render.resolution_y=1200,1000
s.render.resolution_percentage=100
s.world=bpy.data.worlds.new("Hangar")
s.world.color=(.075,.115,.16)
s.view_settings.view_transform="AgX"
s.view_settings.look="AgX - Medium High Contrast"
single="--vx9-pbr" in sys.argv
weapons=[("VectorSMG",-.34,0)] if single else [
    ("Marksman",-.75,1.35),("VectorSMG",-.25,.02),("Revolver",-.27,-1.34)]
for w,y,z in weapons:
    bpy.ops.import_scene.gltf(filepath=str(dst/(w+"_LOD0.glb")))
    group=bpy.data.objects.new(w,None)
    s.collection.objects.link(group)
    for obj in bpy.context.selected_objects:
        if 'WeaponOrigin' in obj.name: obj.hide_render=True
        if not obj.parent: obj.parent=group
    group.location=(0,y,z)
    group.rotation_euler[2]=-.24
def aim(obj):
    obj.rotation_euler=(-obj.location).to_track_quat('-Z','Y').to_euler()
for pos,power,tint in [((3,-3,5),550,(1,.85,.66)),((-2,2,3),720,(.38,.8,1)),((4,3,-2),300,(.7,.82,1))]:
    bpy.ops.object.light_add(type="AREA",location=pos)
    lamp=bpy.context.object
    lamp.data.energy=power
    lamp.data.color=tint
    lamp.data.size=4
    aim(lamp)
bpy.ops.object.camera_add(location=(10,0,2.1))
s.camera=bpy.context.object
s.camera.data.type='ORTHO'
s.camera.data.ortho_scale=3.0 if single else 5.1
aim(s.camera)
s.render.filepath=str(dst/("VX-9.png" if single else "Arsenal.png"))
bpy.ops.render.render(write_still=True)
