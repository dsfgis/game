"""Run Blender in background with --factory-startup. Local X is shot direction, Y is height in Luau."""
from pathlib import Path
import bpy, json
from mathutils import Vector
from mathutils.geometry import interpolate_bezier
folder=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
# root, and five offsets (back, elevation, transverse offset, radius).
shapes=[
 ((-.82,.06,0),[(0,0,0,.10),(-.36,.44,.032,.496),(-.89,.922,-.064,.332),(-.978,1.467,.055,.20),(-.85,1.995,.04,.084),(-1.294,2.58,-.139,0)]),
 ((-1.11,-.18,0),[(0,0,0,.096),(-.344,.24,.035,.322),(-.88,.356,-.107,.242),(-1.354,.508,-.119,.103),(-1.732,.91,.017,.048),(-2.124,1.002,.164,0)]),
 ((-.81,-.135,.325),[(0,0,0,.081),(-.42,.263,.326,.315),(-.79,.67,.43,.229),(-.776,1.051,.454,.114),(-.951,1.505,.38,.051),(-1.423,1.841,.247,0)]),
 ((-.78,-.11,-.34),[(0,0,0,.067),(-.405,.22,-.264,.286),(-.926,.58,-.399,.234),(-1.31,1.05,-.306,.141),(-1.348,1.475,-.395,.039),(-1.695,1.825,-.227,0)]),
 ((-.56,.315,.02),[(0,0,0,.063),(-.083,.258,-.02,.275),(-.211,.623,.064,.208),(-.144,.92,.038,.083),(-.273,1.247,-.021,.044),(-.13,1.616,.035,0)]),
 ((-.907,-.008,.01),[(0,0,0,.09),(-.357,.33,.036,.379),(-.624,.608,.03,.308),(-.711,.975,-.008,.174),(-.507,1.294,-.036,.075),(-.61,1.722,-.064,0)])]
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
(folder/'work/FirePea193/guides.json').write_text(json.dumps(out))
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(folder/'FirePea-Crown-V193.blend'))
print('EXPORTED',len(out),len(out[0][1]))
