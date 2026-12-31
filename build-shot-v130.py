# Blender 4.5. Create real editable meshes, F-curves and a short silent close-up.
# Usage: blender --background --factory-startup --python-exit-code 2 --python build-shot-v130.py -- movie
import bpy, math, json, os, sys, re, random, bmesh
from pathlib import Path
from mathutils import Vector, Matrix, Quaternion
from math import sin,cos,pi,sqrt,exp
import bisect
here=Path(__file__).resolve().parent
os.chdir(here)
files=here/'v130-frames'
files.mkdir(exist_ok=True)
data=json.loads(Path('shot-surfaces.v130.json').read_text())
frames={}
shots={}
for line in Path('studio-shoot-final.v130.log').read_text(encoding='utf-8-sig',errors='ignore').splitlines():
    if line.startswith('PART130 '):
        _,ix,id,n,typ,c,vals=line.split()
        frames.setdefault(int(ix),{})[(int(id),n)]=(typ,c,[float(x) for x in vals.split(',')])
    if line.startswith('POSE130 '):
        _,ix,*nums=line.split()
        shots[int(ix)]=list(map(float,nums))
assert len(frames)==112 and len(shots)==112,(len(frames),len(shots))
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
random.seed(130)
rand=random.uniform
choice=random.choice
def collection(n):
    c=bpy.data.collections.new(n)
    sc.collection.children.link(c)
    return c
plant=collection('01   /   Pea · live court mesh')
fx=collection('02   /   Citron · launch and wake')
garden=collection('03   /   Garden')
petals=collection('04   /   Daisies and clover')
lights=collection('05   /   Lighting and camera')
axis=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
def srgb(x):
    return x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4
def rgb(c):
    if type(c) is int: c=f'{c:06x}'
    return tuple(srgb(int(c[i:i+2],16)/255) for i in [0,2,4])+(1,)
def obj(n,mesh=None,coll=plant):
    ob=bpy.data.objects.new(n,mesh)
    coll.objects.link(ob)
    if not mesh: ob.empty_display_size=.25
    return ob
def color_mat(n,c='ffffff',rough=.55,vertex=False,emit=0,translucent=0):
    m=bpy.data.materials.new(n)
    m.use_nodes=True
    m.diffuse_color=rgb(c)
    tree=m.node_tree
    bs=tree.nodes.get('Principled BSDF')
    bs.inputs['Roughness'].default_value=rough
    bs.inputs['Specular IOR Level'].default_value=.21
    bs.inputs['Base Color'].default_value=rgb(c)
    bs.inputs['Emission Strength'].default_value=emit
    bs.inputs['Emission Color'].default_value=rgb(c)
    sock=None
    if vertex:
        vc=tree.nodes.new('ShaderNodeVertexColor')
        vc.layer_name='Garden'
        vc.location=(-730,270)
        mix=tree.nodes.new('ShaderNodeMixRGB')
        mix.blend_type='MULTIPLY'
        mix.inputs[0].default_value=1
        mix.inputs[2].default_value=rgb(c)
        mix.location=(-465,270)
        tree.links.new(vc.outputs[0],mix.inputs[1])
        tree.links.new(mix.outputs[0],bs.inputs['Base Color'])
        tree.links.new(mix.outputs[0],bs.inputs['Emission Color'])
        sock=mix.inputs[2]
    if translucent:
        bs.inputs['Subsurface Weight'].default_value=translucent
        bs.inputs['Subsurface Scale'].default_value=.03
    return m,sock
def paint(n,c,r=.61,e=0):
    return color_mat(n,c,r,False,e)[0]
def geom(n,vs,fs):
    g=bpy.data.meshes.new(n)
    g.from_pydata(vs,[],fs)
    g.update()
    for p in g.polygons:p.use_smooth=True
    return g
def surface(n):
    s=data[n]
    vs=s['v']
    lo=[min(v[j] for v in vs) for j in range(3)]
    hi=[max(v[j] for v in vs) for j in range(3)]
    g=geom(n+' · sculpt',[[(v[i]-lo[i])/(hi[i]-lo[i])-.5 for i in range(3)] for v in vs],s['f'])
    cs=g.color_attributes.new('Garden','FLOAT_COLOR','POINT')
    for v,p in zip(cs.data,vs):v.color=rgb(p[3])
    return g
def sphere(n,seg=22):
    g=bpy.data.meshes.new(n)
    bm=bmesh.new()
    bmesh.ops.create_uvsphere(bm,u_segments=seg,v_segments=max(7,seg//2),radius=.5)
    bm.to_mesh(g)
    bm.free()
    for p in g.polygons:p.use_smooth=True
    return g
balls={}
def oval(n,p,s,m,coll=garden,segments=12):
    key=(m.name,segments)
    g=balls.get(key)
    if not g:
        g=sphere(n,segments)
        g.materials.append(m)
        balls[key]=g
    ob=obj(n,g,coll)
    ob.location=p
    ob.scale=s
    return ob
def key(o,path,f):
    o.keyframe_insert(data_path=path,frame=f)
def lerp(a,b,t):
    return a+(b-a)*t
def limit(x):
    return min(1,max(0,x))
def smooth(x):
    t=limit(x)
    return t*t*(3-2*t)
def linear(o):
    action=o.animation_data and o.animation_data.action
    if action:
        for c in action.fcurves:
            for k in c.keyframe_points: k.interpolation='LINEAR'
# First shot, recovery, second shot with a slow passage through the release.
# Times at the studio capture rate are keyed on a monotone curve.
duration=288
def timeline(frame30):
    return (frame30-1)*2+1
sc.frame_start=1
sc.frame_end=duration
sc.render.fps=60
sc.render.fps_base=1
knots=[(1,-24),(11,-14),(24,-3),(27,0),(32,6),(48,23),(60,33),(79,42),(95,48),(111,55),(125,65),(144,78)]
def slope(i):
    if i==0:i=1
    if i==len(knots)-1:i-=1
    a,b,c=knots[i-1:i+2]
    d,e=(b[1]-a[1])/(b[0]-a[0]),(c[1]-b[1])/(c[0]-b[0])
    return 2*d*e/(d+e)
def sample(f):
    f=1+(f-1)*.5
    for i in range(len(knots)-1):
        a,x=knots[i]
        b,y=knots[i+1]
        if f<=b:
            t=(f-a)/(b-a)
            return x+(y-x)*t*t*(3-2*t)+(b-a)*t*(1-t)*(slope(i)*(1-t)-slope(i+1)*t)
    return 78
def bounds(t):
    a=max(-24,min(86,math.floor(t)))
    return a,a+1,limit(t-a)
def pose(p):
    v=p[2]
    r=Vector(v[:3])
    pos=axis@Vector(v[3:6])
    q=(axis@Matrix((v[6:9],v[9:12],v[12:15]))).to_quaternion()
    return r,pos,q
def pressure_tint(g,m,n):
    # Animate in colour space so that the red bounce in the inflated cheek
    # survives the cool garden fill. Retain the painted shadow in the throat.
    cs=g.color_attributes.new('Pressure','FLOAT_COLOR','POINT')
    for v,org,hot in zip(g.vertices,g.color_attributes['Garden'].data,cs.data):
        x,y,z=v.co*2
        r,b,k,_=org.color
        if n=='Pod':
            mask=.50+.5*exp(-((x-.19)**2*1.14+(y+.11)**2*1.86))
        else:
            mask=.52-.21*smooth((x+.54)*.85)
        dest=(.17+1.1*b,.018+.125*b,.008+.048*b)
        hot.color=tuple(lerp(val,to,mask) for val,to in zip((r,b,k),dest))+(1,)
    tr=m.node_tree
    press=tr.nodes.new('ShaderNodeVertexColor')
    press.layer_name='Pressure'
    press.location=(-730,48)
    mix=next(o for o in tr.nodes if o.type=='MIX_RGB')
    mix.blend_type='MIX'
    tr.links.new(press.outputs[0],mix.inputs[2])
    return mix.inputs[0]

rig=obj('Pea · garden anchor')
rig.empty_display_type='CIRCLE'
rig.empty_display_size=1.33
rig['source']='PlantDuel V130 / captured 60 Hz'
rig['first_release']=timeline(27)
rig['second_release']=timeline(95)
for f,title in [(1,'Ready'),(22,'Hold'),(27,'Release'),(32,'Kick'),(45,'Settle'),(77,'Intake'),(95,'Slow release'),(109,'Recoil'),(126,'Return')]:
    sc.timeline_markers.new(title,frame=timeline(f))
keys=sorted(set().union(*(set(items) for items in frames.values())))
for ident in keys:
    i,n=ident
    rows={k:p[ident] for k,p in frames.items() if ident in p}
    initial=next(iter(rows.values()))
    typ,baseColor,_=initial
    sculpt=typ=='MeshPart'
    if sculpt:
        g=surface(n)
    else:
        g=sphere(n,32 if n in ('Eye','Glint','Calyx') else 18)
    ob=obj(f'{i:02d}   {n}',g)
    ob.parent=rig
    if n in ('Pod','Bell','Stalk','CrownLeaf','Cap'):
        sub=ob.modifiers.new('Silhouette · smooth','SUBSURF')
        sub.render_levels=1
        sub.levels=1
    hot=n in ('Pod','Bell')
    gloss=n in ('Eye','Glint','Iris')
    m,tint=color_mat('Pea / '+n+str(i),'ffffff' if hot else baseColor,.16 if gloss else .53,sculpt,.10 if n=='Glint' else .065 if sculpt else 0)
    if hot:tint=pressure_tint(g,m,n)
    g.materials.append(m)
    ob.rotation_mode='QUATERNION'
    prev=None
    for f in range(1,duration+1):
        src=sample(f)
        a,b,t=bounds(src)
        v0,v1=rows.get(a),rows.get(b)
        if v0 is None and v1 is None:
            ob.scale=(.0001,)*3
            key(ob,'scale',f)
            continue
        s0,l0,q0=pose(v0 or v1)
        s1,l1,q1=pose(v1 or v0)
        ob.location=l0.lerp(l1,t)
        q=q0.slerp(q1,t)
        if prev and prev.dot(q)<0:q.negate()
        ob.rotation_quaternion=q
        prev=q.copy()
        size=s0.lerp(s1,t)
        if not v0:size*=max(.0001,t)
        if not v1:size*=max(.0001,1-t)
        ob.scale=size
        for path in ['location','scale','rotation_quaternion']:key(ob,path,f)
        if hot:
            heat=lerp(shots[a][5],shots[b][5],t)/16
            tint.default_value=heat
            key(tint,'default_value',f)
    linear(ob)

# Facing materials give a diffuse, soft-edged wake rather than a rim of solid white.
def light_fog(n,c,a):
    m=bpy.data.materials.new(n)
    m.use_nodes=True
    tree=m.node_tree
    nd=tree.nodes
    nd.clear()
    out=nd.new("ShaderNodeOutputMaterial")
    mix=nd.new("ShaderNodeMixShader")
    clear=nd.new("ShaderNodeBsdfTransparent")
    hot=nd.new("ShaderNodeEmission")
    hot.inputs[0].default_value=rgb(c)
    hot.inputs[1].default_value=1.6
    fall=nd.new("ShaderNodeLayerWeight")
    mul=nd.new("ShaderNodeMath");mul.operation='MULTIPLY';mul.inputs[1].default_value=a
    inv=nd.new('ShaderNodeMath');inv.operation='SUBTRACT';inv.inputs[0].default_value=1
    for st,socket,en,p in [(fall,1,inv,1),(inv,0,mul,0),(mul,0,mix,0),(clear,0,mix,1),(hot,0,mix,2),(mix,0,out,0)]:
        tree.links.new(st.outputs[socket],en.inputs[p])
    falloff=nd.new('ShaderNodeMath')
    falloff.operation='POWER'
    falloff.inputs[1].default_value=2.75
    tree.links.new(inv.outputs[0],falloff.inputs[0])
    tree.links.new(falloff.outputs[0],mul.inputs[0])
    for i,node in enumerate((out,mix,hot,clear,mul,falloff,inv,fall)):node.location=(400-i*155,((i+1)%2)*135)
    return m
fog=light_fog('Citrus air','cffa23',.42)
streak=light_fog('Speed lines','fff96d',.54)
# The yellow-white nucleus sits a little behind the centre like the court mesh.
# Emit through its own painted gradient. No broadband bloom or scene-wide flash.
sMesh=surface("CitronPea")
# Preserve the small cream highlight through camera exposure and the two shells.
for v,painted in zip(sMesh.vertices,sMesh.color_attributes['Garden'].data):
    x,y,z=v.co
    if z<=0:continue
    core=exp(-((x+.054)**2+(y-.023)**2)*32)
    sheen=exp(-((x+.182)**2*113+(y-.253-.29*x)**2*795))
    painted.color[2]+=.209*core+.235*sheen
shotM,_=color_mat('Sunlit pea / lemon to lime','ffffff',.28,True,.83)
bs=shotM.node_tree.nodes['Principled BSDF']
bs.inputs['Specular IOR Level'].default_value=.065
tr=shotM.node_tree
glow=tr.nodes.new("ShaderNodeEmission")
glow.location=(10,100)
glow.inputs[1].default_value=2.16
vc=next(o for o in tr.nodes if o.type=='VERTEX_COLOR')
gamma=tr.nodes.new('ShaderNodeGamma')
gamma.location=(-330,180)
gamma.inputs[1].default_value=1.96
tr.links.new(vc.outputs[0],gamma.inputs[0])
tr.links.new(gamma.outputs[0],glow.inputs[0])
tr.links.new(glow.outputs[0],tr.nodes["Material Output"].inputs[0])
tr.nodes.remove(bs)
tr.nodes.remove(next(o for o in tr.nodes if o.type=='MIX_RGB'))
sMesh.materials.append(shotM)
def eye_axis(f):
    a=.5-.5*cos(2*pi*(f-1)/(duration-1))
    tilt=.521-.259*a
    return Vector((sin(tilt),-cos(tilt),.166+.112*a)).normalized()

def soft(n,p,s,m):
    ob=oval(n,p,s,m,fx,24)
    ob.visible_shadow=False
    ob.visible_diffuse=False
    ob.visible_glossy=False
    return ob
# A moving ground contact gives the fast pea a readable height in side view.
def contact_mesh():
    n='Ground catch'
    g=geom(n,[(-.5,-.5,0),(.5,-.5,0),(0,0,0),(-.5,.5,0)],[(0,1,2,3)])
    m=bpy.data.materials.new(n)
    m.use_nodes=True
    t=m.node_tree
    nd=t.nodes
    nd.clear()
    out=nd.new('ShaderNodeOutputMaterial')
    coord=nd.new('ShaderNodeTexCoord')
    radial=nd.new('ShaderNodeVectorMath')
    radial.operation='DISTANCE'
    radial.inputs[1].default_value=(.5,.5,0)
    strength=nd.new('ShaderNodeMapRange')
    strength.interpolation_type='SMOOTHERSTEP'
    strength.inputs[1].default_value=.015
    strength.inputs[2].default_value=.50
    strength.inputs[3].default_value=.48
    strength.inputs[4].default_value=0
    mix=nd.new('ShaderNodeMixShader')
    clear=nd.new('ShaderNodeBsdfTransparent')
    dark=nd.new('ShaderNodeEmission')
    dark.inputs[0].default_value=rgb('203a24')
    for a,b,c,d in [(coord,"Object",radial,0),(radial,1,strength,0),(strength,0,mix,0),
                    (clear,0,mix,1),(dark,0,mix,2),(mix,0,out,0)]:
        t.links.new(a.outputs[b],c.inputs[d])
    for i,o in enumerate((out,mix,dark,clear,strength,radial,coord)):o.location=(640-180*i,(i%2)*198)
    g.materials.append(m)
    return g
groundSpot=contact_mesh()
for num,start in enumerate([0,48]):
    ball=obj('Pea %d   /   airborne'%(num+1),sMesh,fx)
    ball.rotation_mode="QUATERNION"
    spot=obj("Moving contact",groundSpot,fx)
    spot.visible_shadow=False
    spot.visible_diffuse=False
    haze=soft("Lime haze",(0,0,0),(1,1,1),fog)
    wake=soft("Short wake",(0,0,0),(1,1,1),fog)
    lines=[soft("Slipstream",(0,0,0),(1,1,1),streak) for _ in range(2)]
    for f in range(1,duration+1):
        t=sample(f)
        u=t-start
        # Grow while emerging, with the first visible centre at the real lip.
        if u<-.825 or u>28:
            for o in [ball,haze,wake,spot]+lines:
                o.scale=(.0001,)*3
                key(o,'scale',f)
            continue
        a,b,k=bounds(max(start,t))
        p,q=shots[a],shots[b]
        x=lerp(p[6],q[6],k)
        z=lerp(p[7],q[7],k)
        if u<0:
            x=shots[start][2]+u*.73
            z=shots[start][3]+.072*(-u)
        ctr=Vector((x,-.025,z))
        ball.location=ctr
        ramp=max(.0001,smooth((u+.85)/1.02))
        dia=1.152*ramp
        stretch=.23*(1-smooth(u/3))
        ball.scale=Vector((1+stretch,1-.44*stretch,1-.44*stretch))*dia
        ball.rotation_quaternion=(-eye_axis(f)).to_track_quat('-Z','Y')@Quaternion((0,0,1),.045*sin(u*.183))
        key(ball,'rotation_quaternion',f)
        haze.location=ctr
        haze.scale=(dia*1.58,)*3
        spot.location=(x+.02,-.014,.011)
        spot.scale=Vector((1.46,.94,1))*max(.0001,dia)
        tail=limit(u/3.5)*dia
        wake.location=ctr-Vector((.84*tail,0,0))
        wake.scale=Vector((1.79,.77,.71))*max(.0001,tail)
        for j,l in enumerate(lines):
            l.location=ctr+Vector((-(.82+j*.135)*tail,.05,(-.274,.265)[j]*tail))
            l.scale=Vector((1.08-j*.07,.06,.051))*max(.0001,tail)
        for ob in [ball,haze,wake,spot]+lines:
            key(ob,'location',f)
            key(ob,'scale',f)
    for ob in [ball,haze,wake,spot]+lines:linear(ob)

# A spring garden, built from local geometry. The gap between the daisies keeps the muzzle readable.
def block(n,loc,size,mat,r=.05,rot=0):
    g=bpy.data.meshes.new(n)
    bm=bmesh.new();bmesh.ops.create_cube(bm,size=1)
    for v in bm.verts:v.co=Vector((v.co.x*size[0],v.co.y*size[1],v.co.z*size[2]))
    bm.to_mesh(g);bm.free()
    g.materials.append(mat)
    o=obj(n,g,garden);o.location=loc;o.rotation_euler.z=rot
    if r:
        mod=o.modifiers.new('Soft edge','BEVEL');mod.width=r;mod.segments=3
        mod.harden_normals=True
    return o
grass=paint('Lawn','87bc52')
block('Lawn',(0,0,-.289),(80,80,.50),grass,0)
slate=[paint('Path '+str(i),col) for i,col in enumerate(['96b5b5','8aa9a9','a1b3a5','709392'])]
for j in range(-12,11):
    o=block('Old garden step',(j*1.63,3.58,0),(rand(1.45,1.595),rand(1.30,1.64),.18),choice(slate),.089,rand(-.062,.062))
hedge=[paint('Foliage '+str(i),col) for i,col in enumerate(['317951','255d4b','4a9e56','6eae48','51985b','6aaf63'])]
for y in [7.52,10.25,13.8]:
    for k in range(-14,14):
        r=rand(2.15,4)
        oval('Laurel',(k*1.9+rand(-.4,.4),y,rand(.1,1.12)+(y-7.52)*.38),(r,2.6,r*1.1),choice(hedge[:3] if y>10 else hedge),garden,20)
picket=paint('Ivory garden fence','f7edd2')
for k in range(-18,21):
    z=rand(2.25,2.5)
    o=block("Picket",(k*.78-1,6.2,z*.5),(.632,.21,z),picket,.088)
    o.rotation_euler.y=rand(-.024,.024)
for h in [.38,1.78]:block("Rail",(0,6.41,h),(32,.16,.248),picket)
for k in range(-39,37):
    x=k*.39
    d=rand(.7,1.76)
    oval("Low hedge",(x,rand(4.82,5.38),rand(.03,.37)),(d,d*.8,d),choice(hedge),garden,14)

# Batches of curved triangular grass blades, grouped into a single lawn mesh.
clrs=[paint("Meadow "+str(i),c) for i,c in enumerate(['90c954','a1d44c','609943','78b843','bddb63','5d9c42'])]
vs=[];fs=[];idx=[]
for _ in range(3250):
    x,y=rand(-9.5,10),rand(-5,6)
    if 2.60<y<4.55 or x*x+y*y<1.57:continue
    h=rand(.045,.236)*(1.65 if abs(y)>2 else .73)
    ang=rand(0,2*pi)
    for j in range(3):
        a=ang+1.82*j
        v=Vector((cos(a),sin(a),0));w=Vector((v.y,-v.x,0))
        p=Vector((x,y,-.049))
        tip=p+v*h*.53+Vector((0,0,h*rand(.66,1.37)))
        mid=p+v*h*.15+Vector((0,0,h*.58))
        i=len(vs)
        vs.extend([p-.123*h*w,p+.123*h*w,mid+.088*h*w,mid-.088*h*w,tip])
        fs.extend([(i,i+1,i+2,i+3),(i+3,i+2,i+4)])
        idx.extend([random.randrange(len(clrs))]*2)
g=geom('Curled grass',vs,fs)
for m in clrs:g.materials.append(m)
for face,k in zip(g.polygons,idx):face.material_index=k
obj('Grass',g,garden)
white=paint('Chamomile','fffce4')
yellow=paint('Golden pollen','ffb51d')
coral=paint('Wild poppy','ff8359')
violet=paint('Aster','aea7ff')
def daisy(x,y,s,tone):
    z=rand(.64,.90)*s
    o=oval('Stem',(x,y,z*.49),(.061*s,.061*s,z+.11),hedge[0],petals,10)
    for j in range(4):
        a=j*1.735
        o=oval('Clover',(x+.19*s*cos(a),y+.19*s*sin(a),.155*s),(.54*s,.212*s,.093*s),choice(hedge[2:]),petals)
        o.rotation_euler=(0,-.51,a)
    root=obj('Flower',None,petals)
    root.location=(x,y,z)
    root.rotation_euler=(rand(.42,1.21),rand(-.38,.47),rand(-.68,.68))
    for i in range(8):
        a=i*pi/4
        p=oval('Petal',(.21*s*cos(a),.21*s*sin(a),0),(.34*s,.185*s,.115*s),tone,petals)
        p.rotation_euler=(.04,-.235,a)
        p.parent=root
    o=oval('Pollen',(0,0,.064*s),(.292*s,.292*s,.188*s),yellow,petals,16);o.parent=root
for _ in range(43):
    daisy(rand(-11,10),rand(4.16,5.23),rand(.51,1.21),choice([white,white,coral,yellow,violet]))
for x,y,s in [(-3.74,.18,.89),(-3.19,-.26,.52),(-4.66,.19,.78),(3.97,.5,.70),(4.43,1.03,.58),(4.86,.25,1),(-1.82,-2.7,.62),(2.62,-2.15,.56),(3.73,-2.81,.94)]:
    daisy(x,y,s,choice([white,white,yellow,coral]))

# Lighting and tracking camera
world=bpy.data.worlds.new('Sky')
sc.world=world;world.use_nodes=True
world.node_tree.nodes.get('Background').inputs[0].default_value=rgb('d2f1fc')
world.node_tree.nodes.get('Background').inputs[1].default_value=.48
def light(name,pos,power,sz,tint):
    a=bpy.data.lights.new(name,'AREA')
    a.energy=power;a.shape='DISK';a.size=sz
    a.color=rgb(tint)[:3]
    o=obj(name,a,lights);o.location=pos
    o.rotation_euler=(Vector((0,0,1.6))-Vector(pos)).to_track_quat('-Z','Y').to_euler()
light('Key',(-3.8,-4.5,8.6),780,5.4,'fff2cd')
light('Cool card',(5.5,-3,4.8),255,4.85,'dcf1ff')
light('Gold rim',(-1.6,4.35,6.75),990,3.33,'fff1a0')
sun=bpy.data.lights.new('Afternoon','SUN')
sun.energy=1.21;sun.angle=.125;sun.color=(1,.95,.78)
s=obj('Sun',sun,lights)
s.rotation_euler=(.59,-.43,-.54)
camData=bpy.data.cameras.new('Garden portrait')
cam=obj('Release',camData,lights);sc.camera=cam
camData.lens=47
camData.dof.use_dof=True
camData.dof.aperture_fstop=.36
camData.dof.aperture_blades=8
for f in range(1,duration+1):
    u=(f-1)/(duration-1)
    t=sample(f)
    k=t-48 if t>23 else t
    a=limit((k+.5)/4)
    impact=exp(-.41*max(0,k))*sin(k*1.32) if k>0 else 0
    ahead=smooth((k+5)/16)*(1-smooth((k-12)/12))
    slide=.5-.5*cos(2*pi*u)
    offs=eye_axis(f)
    dist=11.12+.81*ahead+.34*slide
    focus=Vector((.88+.66*ahead+.06*impact,0,1.95-.039*impact))
    cam.location=focus+offs*dist
    cam.rotation_euler=(-offs).to_track_quat('-Z','Y').to_euler()
    camData.dof.focus_distance=dist-.40
    key(camData.dof,'focus_distance',f)
    key(cam,'location',f);key(cam,'rotation_euler',f)
linear(cam)
sc.render.engine='CYCLES'
sc.cycles.device='GPU'
prefs=bpy.context.preferences.addons['cycles'].preferences
try:
    prefs.compute_device_type='OPTIX'
    prefs.refresh_devices()
    for d in prefs.devices:d.use=d.type=='OPTIX'
    if not any(d.use for d in prefs.devices):sc.cycles.device='CPU'
except Exception:sc.cycles.device='CPU'
sc.cycles.samples=16;sc.cycles.use_denoising=True
if sc.cycles.device=='GPU' and hasattr(sc.cycles,'denoising_use_gpu'):
    sc.cycles.denoising_use_gpu=True
sc.cycles.max_bounces=3;sc.cycles.diffuse_bounces=1;sc.cycles.glossy_bounces=1
sc.cycles.transparent_max_bounces=10
sc.cycles.use_adaptive_sampling=True
sc.render.use_persistent_data=True
sc.render.resolution_x=1920;sc.render.resolution_y=1080
sc.render.resolution_percentage=100
sc.render.image_settings.file_format='PNG'
sc.render.image_settings.color_mode='RGB'
sc.render.film_transparent=False
sc.view_settings.view_transform='Standard'
sc.view_settings.look='None'
sc.view_settings.exposure=-.81
sc.render.filepath='//v130-frames/shot-'
sc.render.use_file_extension=True
sc.frame_set(timeline(106))
for scr in bpy.data.screens:
    for ar in scr.areas:
        if ar.type=='VIEW_3D':
            ar.spaces.active.region_3d.view_perspective='CAMERA'
            ar.spaces.active.overlay.show_overlays=False
            view=ar.spaces.active.shading
            view.type='MATERIAL'
            view.use_scene_lights=True
            view.use_scene_world=True
bpy.context.preferences.filepaths.save_version=0
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
if 'loop' in args:
    # One combat cycle at true speed, 40 frames at 20 ms each. Undo the
    # slow-motion mapping and hold the camera steady through the loop seam.
    cam.animation_data_clear()
    camData.animation_data_clear()
    offset=Vector((.427,-.906,.222)).normalized()
    cam.location=Vector((1.17,0,1.99))+offset*11.88
    cam.rotation_euler=(-offset).to_track_quat('-Z','Y').to_euler()
    camData.dof.focus_distance=11.48
    sc.render.resolution_x=960
    sc.render.resolution_y=540
    sc.cycles.samples=10
    for j in range(40):
        k=-24+j*48/40
        lo,hi=1,110
        for _ in range(20):
            p=(lo+hi)/2
            if sample(p)<k:lo=p
            else:hi=p
        sc.frame_set(int(p),subframe=p-int(p))
        sc.render.filepath=str(files/f'loop-{j:02d}.png')
        bpy.ops.render.render(write_still=True)
else:
    bpy.ops.wm.save_as_mainfile(filepath=str(here/'V130-PeaShot.blend'))
if 'preview' in args:
    sc.render.resolution_percentage=49
    sc.cycles.samples=8
    for f in [106,78,95,88,112,32,102,144]:
        sc.frame_set(timeline(f))
        sc.render.filepath=str(files/f'check-{f}.png')
        bpy.ops.render.render(write_still=True)
if 'movie' in args:
    sc.render.filepath=str(files/'shot-')
    bpy.ops.render.render(animation=True)

