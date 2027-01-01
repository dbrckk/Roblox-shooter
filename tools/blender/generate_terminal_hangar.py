"""Original cosmetic meshes for Terminal Zero's warehouse and crossing kit."""
import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0,str(Path(__file__).resolve().parent))
import terminal_prop_geometry as geo


# Map layout is validated against SurvivalGatePlan, MapService and CatwalkDeckPlan.
WALL_WIDTH,WALL_HEIGHT,GAP,HEADROOM,WALL_DEPTH=64,16,11,11,3
DECK_WIDTH,DECK_DEPTH=64,52
RAMP_LENGTH=math.hypot(57-(26-.15),13)
RAMP_WIDTH=10
PARTS=("portal","shutter","wall-bay","roof-bay","deck-trim",
       "ramp-trim","landing-trim","step-trim","title","direction")


def box(g,name,pos,size,tone,edge=.04):
    geo.box(g,name,pos,size,tone,edge)


def title_text(g):
    text=bpy.data.curves.new("TERMINAL ZÉRO","FONT")
    text.body="TERMINAL ZÉRO"
    text.align_x="CENTER"
    text.align_y="CENTER"
    text.extrude=.013
    text.resolution_u=4
    ob=bpy.data.objects.new("Baked terminal title",text)
    bpy.context.collection.objects.link(ob)
    ob.rotation_euler.x=math.pi/2
    ob.location=(.55,-.203,.05)
    bpy.context.view_layer.update()
    ob.scale*=min(12.15/ob.dimensions.x,1.31/ob.dimensions.z)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active=ob
    bpy.ops.object.convert(target="MESH")
    geo.bind(g,bpy.context.object,"salt")


def build(name):
    g=[]
    half_gap=GAP/2
    if name=="portal":
        w=(WALL_WIDTH-GAP)/2
        for sign in (-1,1):
            cx=sign*(half_gap+w/2)
            box(g,"Industrial bulkhead wing",(cx,0,8),(w,WALL_DEPTH,16),"petrol",0)
            for i in range(5):
                x=sign*(half_gap+2.6+i*5.25)
                box(g,"Standing seam panel",(x,-1.62,8),(4.97,.27,14.4),"slate" if i%2 else "petrol",.09)
                box(g,"Vertical panel rib",(x-1.6,-1.80,9.3),(.22,.38,11.3),"hinge",.065)
            box(g,"High clerestory recess",(cx,-1.86,12.95),(w-2.0,.38,2.34),"rubber",.13)
            for i in range(4):
                x=cx+(i-1.5)*5.35
                box(g,"Cold diffuse clerestory panel",(x,-2.085,12.96),(4.98,.12,1.78),"sea",.08)
            box(g,"Ambulatory side beam",(cx,-1.91,2.57),(w-1.15,.42,.18),"sand",.06)
            box(g,"Portal upright",(sign*6.24,-1.88,5.55),(1.40,.63,11.05),"hinge",.10)
            for i in range(5):
                box(g,"Non-flashing hazard tab",(sign*6.30,-2.235,1.6+i*.85),(.53,.10,.46),"amber",.045)
            box(g,"Low bumper set into side wall",(sign*8.15,-1.88,1.0),(2.14,.72,1.79),"slate",.12)
        box(g,"Lintel body",(0,0,(WALL_HEIGHT+HEADROOM)/2),(GAP,WALL_DEPTH,WALL_HEIGHT-HEADROOM),"petrol",0)
        box(g,"Gate transom header",(0,-1.79,11.27),(13.8,.78,.48),"hinge",.06)
        box(g,"Secondary ventilation grille",(0,-1.85,15.38),(10.7,.57,.45),"rubber",.045)
        for i in range(-4,5):
            box(g,"Grille fin",(i*1.12,-2.17,15.38),(.23,.18,.35),"hinge",.04)

    elif name=="shutter":
        # Separate, grounded moving skin. The game retains the real shutter.
        box(g,"Closed door face",(0,0,5.5),(10.96,2.91,11),"slate",0)
        for side in (-1,1):
            for i in range(7):
                box(g,"Continuous shutter slat",(0,side*1.468,.85+i*1.55),(10.90,.17,1.24),
                    "hinge" if i in (0,6) else "petrol",.06)
            for x in (-3.9,3.9):
                box(g,"Contrast vertical edge",(x,side*1.57,5.45),(.20,.075,9.2),"sand",.028)
            box(g,"Stamped center warning",(0,side*1.57,2.23),(5.1,.07,.29),"amber",.026)

    elif name=="wall-bay":
        # Six bays cover the 72-stud length of each native side wall.
        box(g,"Compact standing seam wall",(0,0,8),(12,3,16),"petrol",0)
        for s in (-1,1):
            for i in range(4):
                x=(i-1.5)*2.83
                box(g,"Reusable wall coat",(x,s*1.54,8.0),(2.72,.12,15.0),"slate" if i%2 else "petrol",.05)
            box(g,"Horizontal relief",(0,s*1.66,11.3),(11.85,.30,.34),"hinge",.04)
            box(g,"Service stripe",(0,s*1.67,2.3),(11.85,.20,.22),"sand",.04)

    elif name=="roof-bay":
        # Open-sided canopy skin above the 16-stud walls, not a walkable roof.
        geo.cut(g,"Creased canopy profile",
                [(-6,0),(-5.75,.34),(0,1.48),(5.75,.34),(6,0),(0,1.13)],0,7.0,"slate",0)
        for i in range(5):
            box(g,"Seam underside brace",(0,(i-2)*1.6,-.12),(11.8,.13,.23),"hinge",.03)
        for s in (-1,1):
            box(g,"Warm edge fascia",(s*5.93,0,.03),(.13,7.1,.36),"sand",.03)

    elif name=="deck-trim":
        # Top origin: everything is at or below top, outside the playable surface.
        for s in (-1,1):
            box(g,"Side edge beam",(s*32.03,0,-1.4),(.19,52,2.70),"slate")
            box(g,"Visible side strip",(s*32.15,0,-.60),(.12,51.8,.25),"amber")
            for i in range(6):
                box(g,"Gusset block",(s*32.13,(i-2.5)*8.55,-1.65),(.30,.66,1.45),"hinge")
        for y in (-26.02,26.02):
            box(g,"End edge, below ramp and landing joins",(0,y,-.97),(64,.14,1.45),"petrol")
            for i in range(8):
                box(g,"End face reflective tick",((i-3.5)*7.8,y+math.copysign(.13,y),-.96),
                    (2.9,.12,.19),"amber")

    elif name=="ramp-trim":
        for s in (-1,1):
            box(g,"Ramp skirt",(s*RAMP_WIDTH/2+.065*s,0,-.42),(.18,RAMP_LENGTH,.72),"petrol",.025)
            for i in range(7):
                box(g,"Ramp skirt rhythm",(s*5.18,(i-3)*4.65,-.42),(.11,1.42,.25),"amber",.032)

    elif name=="landing-trim":
        for s in (-1,1):
            box(g,"Landing edge dress",(s*2.55,0,-.61),(.16,5,1.15),"slate",.03)
            box(g,"Landing highlight",(s*2.65,0,-.34),(.095,4.7,.19),"amber",.025)

    elif name=="step-trim":
        # One repeated riser aligned to the top of each 18×5 tread.
        box(g,"Tread front skirt",(0,-2.54,-.58),(18,.16,1.04),"slate",.035)
        for x in (-7.92,-3.96,0,3.96,7.92):
            box(g,"Tread reflectors",(x,-2.65,-.34),(1.7,.105,.19),"amber",.035)

    elif name=="title":
        box(g,"Monument nameplate",(0,0,0),(15.1,.36,2.03),"rubber",.14)
        box(g,"Header edge stripe",(0,-.191,-.94),(14.6,.083,.15),"sea",.039)
        box(g,"Orange logo block",(-6.40,-.22,.04),(1.36,.117,1.34),"amber",.09)
        box(g,"Inset checkpoint slot",(-6.40,-.292,.04),(.38,.065,.75),"slate",.046)
        title_text(g)

    elif name=="direction":
        box(g,"Direction bracket",(0,0,0),(4.9,.34,1.64),"petrol",.12)
        box(g,"Neutral inset reserved for localized text",(-.62,-.195,0),(3.04,.082,1.27),"rubber",.045)
        geo.cut(g,"Exit arrow",[(.95,-.2),(1.45,-.2),(1.45,-.43),(2.12,0),(1.45,.43),
                (1.45,.2),(.95,.2)],-.24,.074,"mint",.016)
    return g


def save_glb(obj,path):
    # The art is authored in map coordinates, so don't rotate about Z
    # like handheld props. Blender (X,Y,Z) -> glTF (X,Z,-Y).
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",
                              use_selection=True,export_animations=False)


def stage_scene(objects):
    objects["title"].location=(0,-2.20,13.50)
    objects["shutter"].location=(0,0,0)
    objects["direction"].location=(13,-2.15,8.5)
    objects["wall-bay"].location=(-24,-11,0)
    objects["wall-bay"].rotation_euler.z=math.pi/2
    for i in range(4):
        ob=objects["roof-bay"] if i==0 else objects["roof-bay"].copy()
        if i:
            bpy.context.collection.objects.link(ob)
        ob.location=(-18+12*i,-.9,16.3)
    # Store separate reusable trim pieces in a second collection outside the render.
    trim=bpy.data.collections.new("Passerelles — pièces réutilisables")
    bpy.context.scene.collection.children.link(trim)
    for i,key in enumerate(("deck-trim","ramp-trim","landing-trim","step-trim")):
        ob=objects[key]
        for col in list(ob.users_collection):
            col.objects.unlink(ob)
        trim.objects.link(ob)
        ob.location=(70+20*i,0,2)


def preview(out):
    scene=bpy.context.scene
    bpy.data.collections["Passerelles — pièces réutilisables"].hide_render=True
    scene.render.engine="CYCLES"
    scene.cycles.samples=38
    scene.cycles.use_denoising=False
    scene.world.color=(.20,.20,.20)

    def aim(ob,at):
        ob.rotation_euler=(Vector(at)-ob.location).to_track_quat("-Z","Y").to_euler()

    floor=bpy.data.materials.new("Warehouse night yard")
    floor.diffuse_color=(.044,.067,.079,1)
    bpy.ops.mesh.primitive_plane_add(size=500,location=(0,0,-.014))
    bpy.context.object.data.materials.append(floor)
    for name,pos,color,power,size in (
        ("Cold overcast",(-28,-28,43),(.63,.82,1),48000,43),
        ("Warm passage and title",(9,-13,15),(1,.75,.49),5200,13),
        ("Roof and panel rim",(28,5,23),(.39,.89,.86),23000,27),
    ):
        source=bpy.data.lights.new(name,"AREA")
        source.color,source.energy,source.size=color,power,size
        ob=bpy.data.objects.new(name,source)
        scene.collection.objects.link(ob)
        ob.location=pos
        aim(ob,(0,0,7))
    lens=bpy.data.cameras.new("Terminal architecture")
    cam=bpy.data.objects.new(lens.name,lens)
    scene.collection.objects.link(cam)
    cam.location=(26,-62,26)
    lens.type,lens.ortho_scale="ORTHO",76
    aim(cam,(0,-1,7))
    scene.camera=cam
    scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage=1350,740,100
    scene.render.filepath=str(out/"TZ-Hangar-v1.png")
    bpy.ops.render.render(write_still=True)

    # Second view inventories the four trim pieces on simple review volumes.
    # These review volumes are never included in GLBs or the editable source.
    trim=bpy.data.collections["Passerelles — pièces réutilisables"]
    trim.hide_render=False
    for ob in list(scene.objects):
        if ob.type=="MESH" and ob not in trim.objects.values():
            ob.hide_render=True
    stage=[("TZ_HANGAR_DECK_TRIM",(-24,0,3),(64,52,3)),("TZ_HANGAR_RAMP_TRIM",(27,4,3.2),(10,RAMP_LENGTH,.8)),
           ("TZ_HANGAR_LANDING_TRIM",(40,4,3.2),(5,5,1.5)),("TZ_HANGAR_STEP_TRIM",(38,-15,3.2),(18,5,2))]
    review=bpy.data.materials.new("Reference colliders • not exported")
    review.diffuse_color=(.105,.18,.21,1)
    for tag,pos,size in stage:
        scene.objects[tag].location=pos
        bpy.ops.mesh.primitive_cube_add(size=1,location=(pos[0],pos[1],pos[2]-size[2]/2))
        ob=bpy.context.object
        ob.dimensions=size
        ob.data.materials.append(review)
    cam.location=(42,-95,86)
    lens.ortho_scale=116
    aim(cam,(0,-4,2))
    scene.render.filepath=str(out/"TZ-Passerelles-v1.png")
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
    geo.init_palette()
    objects={}
    for name in PARTS:
        ob=geo.finish(build(name),"TZ_HANGAR_"+name.upper().replace("-","_"))
        save_glb(ob,a.out/f"TZ-hangar-{name}-v1.glb")
        objects[name]=ob
    stage_scene(objects)
    bpy.ops.wm.save_as_mainfile(filepath=str(a.out/"TZ-Hangar-v1.blend"))
    if not a.no_render:
        preview(a.out)


if __name__=="__main__":
    main()
