"""Blender 4.5. Build the reusable confectionery meshes and bake them for offline Studio."""
import bpy
from math import pi,sin,cos,sqrt,exp,floor
from mathutils import Vector
from pathlib import Path
import struct

base=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
# The authored space is Y up, +X facing. Convert to Z up for Blender.
mat=bpy.data.materials.new('Glazed confectionery')
mat.use_nodes=True
bsdf=mat.node_tree.nodes.get('Principled BSDF')
bsdf.inputs['Roughness'].default_value=.30
paint=mat.node_tree.nodes.new('ShaderNodeVertexColor')
paint.layer_name='Sugar'
mat.node_tree.links.new(paint.outputs['Color'],bsdf.inputs['Base Color'])
def rgb(c):
    return [(c>>k)&255 for k in (16,8,0)]
def blend(a,b,f):
    f=min(1,max(0,f))
    return sum(round(x+(y-x)*f)<<k for x,y,k in zip(rgb(a),rgb(b),(16,8,0)))
def shade(c,f):
    return sum(min(255,max(0,round(i*f)))<<k for i,k in zip(rgb(c),(16,8,0)))
def linear(c):
    return [(i/255/12.92 if i<11 else ((i/255+.055)/1.055)**2.4) for i in rgb(c)]+[1.]
records=[]
def sculpt(name,rows,n,fn):
    coords,colors,faces=[],[],[]
    prev=[]
    for i in range(rows+1):
        ring=[]
        for j in range(n):
            if 0<i<rows or j==0:
                x,y,z,col=fn(i/rows,2*pi*j/n,i)
                coords.append((x,-z,y))
                colors.append(col)
            ring.append(len(coords)-1)
        if i:
            for j in range(n):
                k=(j+1)%n
                if i<rows:faces.append((prev[j],ring[j],ring[k]))
                if i>1:faces.append((prev[j],ring[k],prev[k]))
        prev=ring
    me=bpy.data.meshes.new(name)
    me.from_pydata(coords,[],faces)
    me.update()
    assert not me.validate()
    ob=bpy.data.objects.new(name,me)
    scene.collection.objects.link(ob)
    ob.location=((len(records)%4)*2.15,(len(records)//4)*2.2,0)
    me.materials.append(mat)
    paint=me.color_attributes.new(name='Sugar',type='BYTE_COLOR',domain='POINT')
    for v,c in zip(me.vertices,colors):paint.data[v.index].color=linear(c)
    for f in me.polygons:f.use_smooth=True
    me.update()
    # Store a symmetric, normalised bounding box. Preserve the artist's
    # smoothed vertex normals so the ganache seams survive the import.
    points=[Vector((v.co.x,v.co.z,-v.co.y)) for v in me.vertices]
    lo=Vector([min(v[j] for v in points) for j in range(3)])
    hi=Vector([max(v[j] for v in points) for j in range(3)])
    mid=(hi+lo)/2; dims=hi-lo
    data=bytearray()
    for v,p,c in zip(me.vertices,points,colors):
        nor=v.normal
        assert (p-mid).dot(Vector((nor.x,nor.z,-nor.y)))>-.9
        data+=struct.pack('<hhhBBBbbb',*[round((p[j]-mid[j])/dims[j]*30000) for j in range(3)],*rgb(c),*[round(q*127) for q in (nor.x,nor.z,-nor.y)])
    for f in faces:data+=struct.pack('<HHH',*[v+1 for v in f])
    records.append((name,len(points),data.hex()))
    print('SCULPT',name,len(points),len(faces))

def whip(t,a,i):
    # Seven star-tip ridges twist around a progressively offset centre line.
    ph=7*a-8.65*t-3.5*t*t+.18*sin(2*pi*t)
    lobe=(.5+.5*cos(ph))**.43
    w=(.425+.139*sin(pi*t*1.92))*(1-t)**.48*min(1,sqrt(16*t))
    w*=.716+.334*lobe
    w*=1+.069*sin(t*5.1*pi)
    x=.156*t**2+.179*t**6-.063*t**12
    z=-.12*t**3+.061*sin(t*pi*1.8)
    y=t*.972+.050*sin(ph)*sin(pi*t)-.061*t**6+.048*t**13
    c=blend(0xe6a575,0xffedc7,min(1,t*4)*.9+lobe*.42)
    c=blend(c,0xfffdf7,.19+.67*lobe+.13*t)
    c=blend(c,0xd79e80,.39*(1-lobe)**2*(1-t**3))
    c=blend(c,0xfffefa,.48*t**4)
    return x+cos(a)*w,y,z+sin(a)*w,c

def wafer(t,a,i):
    profile=[(0,-.172,0x713125),(.82,-.168,0x894320),(.94,-.155,0x6d311d),(.965,-.109,0x954328),
     (.972,-.074,0x9a5424),(.998,-.065,0xd67a2d),(1,-.007,0xffc265),(.986,.073,0xd87b2e),(.969,.114,0xffdd8b),
     (.915,.13,0xf9ab52),(.78,.13,0xf8cb7d),(.52,.143,0xfdd285),(0,.142,0xffd463)]
    r,y,c=profile[i]
    k=(.5+.5*cos(24*a))
    r*=1+.013*k
    c=shade(c,(.89+.11*k)*(.96+.045*sin(a*37+i*23)))
    if i==5: c=blend(c,0x8e3036,.69)
    if i==6: c=blend(c,0xffebbd,.68)
    return r*cos(a),y+.013*r*cos(12*a),r*sin(a),c

def strawberry(t,a,i):
    w=.495*sin(pi*t)**.61*(.63+.67*t)
    # Dimpled pits and embedded pale seeds alternate on the cut surface.
    f=round((i-5)/5)
    j=round(a*48/(2*pi))
    d=((j+3*(f%2)+3)%6-3)**2+((i-5-5*f)*.84)**2
    pit=exp(-d*1.14) if 0<=f<5 else 0
    w*=1+.04*sin(3*a)+.025*sin(7*a)
    c=blend(0xb50837,0xff3752,.18+1.02*t)
    c=blend(c,0xff9794,.59*exp(-((t-.74)**2*46+(cos(a)-.75)**2*8)))
    w*=1-.12*pit
    c=blend(c,0x851537,.63*exp(-d*.65))
    if pit>.94: c=0xffdd87
    c=blend(c,0xffc5b3,.46*exp(-65*(t-.73)**2)*max(0,cos(a-1.65))**17)
    return cos(a)*w,t*1.04-.047*t**9,sin(a)*w,c
def blueberry(t,a,i):
    r=.5*sin(pi*t)*(1+.045*cos(5*a))
    w=max(0,t-.725)/.275
    y=-.471*cos(pi*t)-.206*w**1.36+.075*sin(pi*w)*cos(5*a)
    c=blend(0x23204b,0x505dc4,t)
    c=blend(c,0xa09af8,.55*exp(-((t-.693)**2*39+(sin(a)-.64)**2*7)))
    c=blend(c,0xb4bdff,.35*exp(-((t-.686)*8)**2)*(.73+.27*cos(7*a)))
    if w>0:c=blend(c,0x191336,1.95*w+.283*cos(5*a))
    return r*cos(a),y,r*sin(a),c
def grape(t,a,i):
    r=.48*sin(t*pi)
    c=blend(0x967984,0xfff9dc,min(1,t*1.82))
    c=blend(c,0xffffff,.48*sin(pi*t)**2)
    return r*cos(a),-.51*cos(pi*t)-.08*t**16,r*sin(a),c
def herb(t,a,i):
    r=sin(pi*t)**.72*(1+.098*cos(18*pi*t))
    x=cos(a)*r*.392
    z=.076*r*sin(a)-.326*t*t+.219*abs(x)+.136*sin(pi*t)+.023*exp(-700*x*x)
    c=blend(0x16723c,0x95dc43,.17+.78*t)
    c=blend(c,0xddf88b,.73*exp(-(x*24)**2))
    c=shade(c,.923+.071*sin((t-abs(x)*.58)*32))
    c=blend(c,0xdbff84,.54*exp(-((t-abs(x)*.51-.5*round((t-abs(x)*.51)*2))*21)**2))
    return x,t,z,c
def gateau(t,a,i):
    # Tall back, dipped brow, fluted sponge and three uneven ganache drips.
    levels=[(0,0,0x5d2426),(.88,0,0x622625),(.985,.02,0x652224),
        (1,.079,0x8b3c22),(.988,.119,0xffb147),(.981,.22,0xf4a242),
        (.982,.25,0xb25d2b),(.993,.275,0xffe2ac),(.997,.32,0xffecc5),
        (.983,.344,0xbc7843),(.983,.443,0xd59142),(.989,.478,0xffc663),
        (1,.49,0x713426),(1,.546,0x8a3926),(.98,.554,0xffb444),
        (.976,.693,0xffcd6b),(.963,.81,0xdf8f43),(.969,.87,0x9d402b),
        (1,.89,0x65232a),(1,.94,0x8d4a36),(.985,.996,0xffebc5),
        (.945,1.02,0xfff8db),(.7,1.028,0xffe5c1),(0,1.026,0xfff5e6)]
    r,y,c=levels[i]
    wave=.045*sin(6*a)+.022*cos(a*11)
    drip=.26*(.5+.5*cos(a*9+.27))**5+.15*(.5+.5*cos(5*a))**11
    if i==17:c=blend(c,0x391525,.6)
    if i==18:c=blend(c,0xa4563e,.63)
    if i==8:c=blend(c,0xfffaed,.65)
    if i in (17,18):y-=drip
    elif i in (16,19):y-=.29*drip
    back=(1-cos(a))*.5
    y+=r*(wave*.42+(.31*back-.11)*(y-.43)-.084*back)
    if i in (4,5,6,10,11,14,15,16):
        c=shade(c,.924+.07*cos(a*25)+.07*sin(a*39+16*i))
    return r*cos(a),y,r*sin(a)*.98,c
sculpt('Whip',21,35,whip)
sculpt('Crust',12,48,wafer)
sculpt('Strawberry',30,48,strawberry)
sculpt('Blueberry',20,35,blueberry)
sculpt('Glaze',12,18,grape)
sculpt('Mint',27,16,herb)
sculpt('Cake',23,72,gateau)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Candy-V137.blend'),compress=True)
footer="""
local M={}
function M.batch(key)
    local item=packed[key]
    local bin=buffer.fromstring((item[2]:gsub("%x%x",function(v) return string.char(tonumber(v,16)) end)))
    local n=item[1]
    local b={points={},faces={},freeze=true,source="Patisserie"..key}
    for i=0,n-1 do
        local at=i*12
        b.points[i+1]={buffer.readi16(bin,at)/30000,buffer.readi16(bin,at+2)/30000,buffer.readi16(bin,at+4)/30000,
            buffer.readu8(bin,at+6)*65536+buffer.readu8(bin,at+7)*256+buffer.readu8(bin,at+8),
            buffer.readi8(bin,at+9)/127,buffer.readi8(bin,at+10)/127,buffer.readi8(bin,at+11)/127}
    end
    for j=12*n,buffer.len(bin)-6,6 do
        table.insert(b.faces,{buffer.readu16(bin,j),buffer.readu16(bin,j+2),buffer.readu16(bin,j+4)})
    end
    return b
end
return M
"""
with (base/'src/SweetModels.luau').open('w',encoding='utf-8',newline='\n') as f:
    print('-- Generated by bake-candy-v137.py. Baked Blender surfaces, 12 bytes/vertex, 6 bytes/triangle.',file=f)
    print('local packed={',file=f)
    for name,n,s in records:
        print('    '+name+'={'+str(n)+',"'+s+'"},',file=f)
    print('}',file=f)
    f.write(footer)
