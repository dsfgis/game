"""Run Blender in background with --factory-startup. Local X is shot direction, Y is height in Luau."""
from pathlib import Path
import bpy, json
from mathutils import Vector
from mathutils.geometry import interpolate_bezier
folder=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
# root, and five offsets (back, elevation, transverse offset, radius).
shapes=[
 ((-.82,.06,0),[(0,0,0,.08),(-.43,.54,.04,.51),(-.65,1.09,-.07,.398),(-.47,1.67,.04,.21),(-.91,2.39,.12,0)]),
 ((-1.11,-.18,0),[(0,0,0,.11),(-.42,.36,.016,.39),(-.98,.64,-.034,.257),(-1.385,.98,.06,.129),(-1.36,1.51,.165,0)]),
 ((-.81,-.135,.325),[(0,0,0,.054),(-.4,.339,.277,.34),(-.72,.709,.349,.222),(-.6,1.12,.28,.136),(-.92,1.49,.35,0)]),
 ((-.78,-.11,-.34),[(0,0,0,.06),(-.51,.26,-.21,.35),(-.9,.65,-.3,.241),(-1.03,1.051,-.207,.095),(-.85,1.425,-.339,0)]),
 ((-.56,.315,.02),[(0,0,0,.05),(-.128,.486,.038,.299),(-.28,.744,.007,.181),(-.177,1.036,.016,.119),(-.39,1.453,.01,0)]),
 ((-.907,-.008,.01),[(0,0,0,.04),(-.4,.421,.019,.402),(-.521,.841,.0,.266),(-.438,1.174,.0,.157),(-.624,1.759,-.055,0)])]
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
(folder/'work/FirePea191/guides.json').write_text(json.dumps(out))
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(folder/'FirePea-Crown-V191.blend'))
print('EXPORTED',len(out),len(out[0][1]))
