"""Run Blender in background with --factory-startup. Local X is shot direction, Y is height in Luau."""
from pathlib import Path
import bpy, json
from mathutils import Vector
from mathutils.geometry import interpolate_bezier
folder=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
# root, and five offsets (back, elevation, transverse offset, radius).
shapes=[
 ((-.82,.06,0),[(0,0,0,.09),(-.34,.45,.059,.552),(-.77,1.033,-.028,.449),(-.662,1.556,.092,.245),(-.87,2.08,.027,.099),(-1.288,2.58,-.102,0)]),
 ((-1.11,-.18,0),[(0,0,0,.12),(-.41,.287,.023,.416),(-.845,.468,-.13,.296),(-1.287,.78,-.117,.142),(-1.553,1.238,.011,.056),(-1.94,1.39,.101,0)]),
 ((-.81,-.135,.325),[(0,0,0,.085),(-.36,.244,.321,.389),(-.661,.814,.431,.257),(-.535,1.195,.321,.139),(-.804,1.533,.395,.068),(-1.09,1.81,.31,0)]),
 ((-.78,-.11,-.34),[(0,0,0,.075),(-.484,.172,-.313,.336),(-1.023,.67,-.35,.279),(-1.131,1.063,-.307,.156),(-1.05,1.421,-.321,.056),(-1.224,1.733,-.241,0)]),
 ((-.56,.315,.02),[(0,0,0,.072),(-.089,.268,-.008,.342),(-.26,.628,.041,.273),(-.165,.95,.025,.152),(-.235,1.391,-.02,.08),(-.51,1.62,.058,0)]),
 ((-.907,-.008,.01),[(0,0,0,.063),(-.408,.316,.024,.439),(-.58,.663,.05,.331),(-.772,1.069,-.033,.218),(-.616,1.521,-.028,.087),(-.791,1.931,-.143,0)])]
out=[]
for idx,(base,shape) in enumerate(shapes,1):
    curve=bpy.data.curves.new('Wick %02d'%idx, 'CURVE')
    curve.dimensions='3D'
    curve.resolution_u=14
    curve.bevel_depth=1
    curve.bevel_resolution=4
    spline=curve.splines.new('BEZIER')
    spline.bezier_points.add(len(shape)-1)
    nodes=spline.bezier_points
    for pt,(x,y,z,r) in zip(nodes,shape):
        pt.co=(x,-z,y)
        pt.handle_left_type=pt.handle_right_type='AUTO'
        pt.radius=r
    obj=bpy.data.objects.new(curve.name,curve)
    bpy.context.collection.objects.link(obj)
    obj.location=(base[0],-base[2],base[1])
    mat=bpy.data.materials.new('Amber %02d'%idx)
    mat.diffuse_color=[(1,.27,.009,1),(1,.112,.007,1),(1,.32,.018,1),(1,.21,.012,1),(1,.61,.019,1),(1,.92,.304,1)][idx-1]
    curve.materials.append(mat)
    bpy.context.view_layer.update()
    pts=[]
    for i in range(len(shape)-1):
        a,b=nodes[i],nodes[i+1]
        samples=interpolate_bezier(a.co,a.handle_right,b.handle_left,b.co,7)
        for j,p in enumerate(samples if i+2==len(shape) else samples[:-1]):
            t=j/6
            r=a.radius*(1-t)+b.radius*t
            pts.append([round(k,5) for k in (p.x,p.z,-p.y,r)])
    out.append([base,pts])
(folder/'work/FirePea192/guides.json').write_text(json.dumps(out))
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(folder/'FirePea-Crown-V192.blend'))
print('EXPORTED',len(out),len(out[0][1]))
