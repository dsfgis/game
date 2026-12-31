"""Import three posed character meshes from the Studio capture for material and silhouette review."""
import bpy, json, math
from pathlib import Path
from mathutils import Vector
D=Path(__file__).resolve().parent
data=json.loads((D/'work/FirePea195/poses.json').read_text())
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.world=bpy.data.worlds.new("Daylight")
scene.world.color=(.07,.094,.12)
scene.render.engine='CYCLES'
scene.cycles.samples=8
scene.cycles.use_denoising=True
scene.cycles.max_bounces=4
scene.render.resolution_x,scene.render.resolution_y=1440,650
scene.render.resolution_percentage=100
scene.view_settings.view_transform='AgX'
scene.cycles.transparent_max_bounces=19
scene.view_settings.look='AgX - Medium High Contrast'
scene.view_settings.exposure=-.165
def linear(s):
    v=s/255
    return v/12.92 if v<.04045 else ((v+.055)/1.055)**2.4
def material(name,light,gloss):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    tree=m.node_tree
    shader=tree.nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value=gloss
    color=tree.nodes.new('ShaderNodeVertexColor')
    color.layer_name='Glaze'
    color.location=(-370,224)
    tree.links.new(color.outputs['Color'],shader.inputs["Base Color"])
    if light:
        shader.inputs['Emission Strength'].default_value=light
        tree.links.new(color.outputs['Color'],shader.inputs['Emission Color'])
        tree.links.new(color.outputs['Alpha'],shader.inputs['Alpha'])
    elif name.startswith("05 /"):
        # Match the single-sided render path used by the game for the inverted outline shell.
        m.use_backface_culling=True
        output=tree.nodes.get('Material Output')
        facing=tree.nodes.new('ShaderNodeNewGeometry')
        facing.location=(-400,-427)
        transparent=tree.nodes.new('ShaderNodeBsdfTransparent')
        transparent.location=(123,-209)
        mx=tree.nodes.new('ShaderNodeMixShader')
        mx.location=(387,62)
        output.location=(644,62)
        path=tree.nodes.new('ShaderNodeLightPath')
        path.location=(-400,-700)
        mask=tree.nodes.new('ShaderNodeMath')
        mask.operation="LESS_THAN"
        mask.location=(-120,-402)
        tree.links.new(facing.outputs['Backfacing'], mask.inputs[0])
        tree.links.new(path.outputs['Is Camera Ray'], mask.inputs[1])
        tree.links.new(mask.outputs[0],mx.inputs[0])
        tree.links.new(shader.outputs[0],mx.inputs[2])
        tree.links.new(transparent.outputs[0],mx.inputs[1])
        tree.links.new(mx.outputs[0],output.inputs["Surface"])
    return m
edge=material("05 / 描线",0,.56)
skin=material("01 / 果皮与茎叶",0,.49)
lens=material("02 / 琥珀眼",0,.32)
plumes=material("03 / 外焰",.34,.55)
heart=material("04 / 焰芯",.875,.43)
pose_names=["01  待机","02  满蓄","03  后坐"]
for i,parts in enumerate(data):
    col=bpy.data.collections.new(pose_names[i])
    scene.collection.children.link(col)
    parent=bpy.data.objects.new(pose_names[i],None)
    # The recoil pose tilts both front leaves. Rest each sample on its lowest vertex.
    low=min(v[1] for part in parts for v in part['pos'])
    parent.location=((i-1)*5.78,0,-.024-low)
    parent.rotation_euler.z=math.radians([-32,-24,-35][i])
    col.objects.link(parent)
    for p in parts:
        name=p['name']
        vertices=p['pos']
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata([(x,-z,y) for x,y,z,_ in vertices],[],p['faces'])
        mesh.update()
        attr=mesh.color_attributes.new(name='Glaze',type='FLOAT_COLOR',domain='POINT')
        for j,(*_,k) in enumerate(vertices):
            a=p['alpha'][j]/15 if p.get('alpha') else 1.
            attr.data[j].color=(linear((k>>16)&255),linear((k>>8)&255),linear(k&255),a)
        mesh.materials.append((heart if name in ('Hearth5','Hearth6') else plumes) if name.startswith('Hearth') else lens if 'Eye' in name else skin)
        outline={'SolarIcePod':0x781525,'SolarIceCheeks':0x781525,'SolarIceBell':0x81172a,'SolarIceFold':0x81172a,'SolarIceSoft':0x81172a,'SolarFrostCalyx':0x6e1927}.get(name)
        if outline:
            mesh.materials.append(edge)
            mesh.polygons.foreach_set('material_index',[int(all(vertices[j][3]==outline for j in t)) for t in p['faces']])
        mesh.polygons.foreach_set('use_smooth',[True]*len(mesh.polygons))
        obj=bpy.data.objects.new(name,mesh)
        obj.parent=parent
        col.objects.link(obj)
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.025))
floor=bpy.context.object
floor.name='松石绿背景'
m=bpy.data.materials.new('Backdrop')
m.diffuse_color=(.017,.063,.063,1)
m.use_nodes=True
m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=(.013,.052,.05,1)
floor.data.materials.append(m)
def face(obj,target):
    obj.rotation_euler=(Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()
for name,pos,watts,size,color in [('Key',(2,-5,9),993,7,(1,.862,.702)),('Filament',(-3,4,6.9),1000,5,(1,.521,.237)),('Sky',(-6,-4,5),528,6,(.59,.811,1)),('Rim',(6,2,6.8),854,4,(.631,.939,1))]:
    l=bpy.data.lights.new(name,'AREA')
    l.energy,l.shape,l.size,l.color=watts,'DISK',size,color
    tool=bpy.data.objects.new(name,l)
    scene.collection.objects.link(tool)
    tool.location=pos
    face(tool,(0,0,1.254))
camera=bpy.data.cameras.new('Pose view')
camera.type='ORTHO'
camera.ortho_scale=19.45
cam=bpy.data.objects.new('三姿态对照',camera)
scene.collection.objects.link(cam)
cam.location=(-.22,-16,8.8)
face(cam,(-.22,0,3.48))
scene.camera=cam
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.region_3d.view_perspective='CAMERA'
        area.spaces.active.shading.color_type='VERTEX'
        area.spaces.active.shading.show_backface_culling=True
        area.spaces.active.overlay.show_overlays=False
scene.render.filepath="//FirePea-Atelier-V195.png"
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(D/'FirePea-Model-V195.blend'))
bpy.ops.render.render(write_still=True)
print('READY',len(data),len(bpy.data.meshes)-1)
