-- Portable geometry check. Only the API surface exercised in this fixture.
-- No Studio services, mesh rendering or sound playback are simulated here.
math.clamp=function(x,a,b) assert(a<=b) return math.min(math.max(x,a),b) end
math.atan2=math.atan
math.round=function(x) return math.floor(x+.5) end
math.sign=function(x) return x>0 and 1 or x<0 and -1 or 0 end
table.create=function(n,a) local t={} if a then for j=1,n do t[j]=a end end return t end
table.clear=function(t) for k in pairs(t) do t[k]=nil end end
local sin,cos,abs,max,min=math.sin,math.cos,math.abs,math.max,math.min
local vec={}
local function V(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},vec) end
Vector3={new=V,zero=V(),one=V(1,1,1),xAxis=V(1,0,0),yAxis=V(0,1,0),zAxis=V(0,0,1)}
function vec.__index(v,k)
    if k=="Magnitude" then return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z) end
    if k=="Unit" then return v/v.Magnitude end
    return vec[k]
end
function vec.__add(a,b) return V(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function vec.__sub(a,b) return V(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function vec.__unm(a) return V(-a.X,-a.Y,-a.Z) end
function vec.__mul(a,b)
    if type(a)=="number" then return b*a end
    if type(b)=="number" then return V(a.X*b,a.Y*b,a.Z*b) end
    return V(a.X*b.X,a.Y*b.Y,a.Z*b.Z)
end
function vec.__div(a,b)
    if type(b)=="number" then return V(a.X/b,a.Y/b,a.Z/b) end
    return V(a.X/b.X,a.Y/b.Y,a.Z/b.Z)
end
function vec:Cross(b) return V(self.Y*b.Z-self.Z*b.Y,self.Z*b.X-self.X*b.Z,self.X*b.Y-self.Y*b.X) end
function vec:Dot(b) return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
function vec:Lerp(b,t) return self+(b-self)*t end
local mat={}
local X,Y,Z=Vector3.xAxis,Vector3.yAxis,Vector3.zAxis
local function basis(p,a,b,c) return setmetatable({Position=p,XVector=a,YVector=b,ZVector=c or a:Cross(b)},mat) end
local function F(x,y,z) return basis(type(x)=="table" and x or V(x,y,z),X,Y,Z) end
function mat.__index(m,k)
    if k=="Rotation" then return basis(V(),m.XVector,m.YVector,m.ZVector) end
    if k=="LookVector" then return -m.ZVector end
    if k=="UpVector" then return m.YVector end
    if k=="RightVector" then return m.XVector end
    if k=="p" then return m.Position end
    return mat[k]
end
function mat.__add(m,v) return basis(m.Position+v,m.XVector,m.YVector,m.ZVector) end
function mat.__sub(m,v) return m+(-v) end
local function rotate(m,v)
    local x,y,z=m.XVector,m.YVector,m.ZVector
    return V(x.X*v.X+y.X*v.Y+z.X*v.Z,x.Y*v.X+y.Y*v.Y+z.Y*v.Z,x.Z*v.X+y.Z*v.Y+z.Z*v.Z)
end
mat.VectorToWorldSpace=rotate
function mat.__mul(m,d)
    if getmetatable(d)==vec then return m.Position+rotate(m,d) end
    return basis(m*d.Position,rotate(m,d.XVector),rotate(m,d.YVector),rotate(m,d.ZVector))
end
function mat:VectorToObjectSpace(d) return V(d:Dot(self.XVector),d:Dot(self.YVector),d:Dot(self.ZVector)) end
function mat:PointToObjectSpace(d) return self:VectorToObjectSpace(d-self.Position) end
function mat:ToObjectSpace(b) return self:Inverse()*b end
function mat:Inverse()
    return basis(self:VectorToObjectSpace(-self.Position),self:VectorToObjectSpace(X),self:VectorToObjectSpace(Y),self:VectorToObjectSpace(Z))
end
function mat:GetComponents()
    local p,x,y,z=self.Position,self.XVector,self.YVector,self.ZVector
    return p.X,p.Y,p.Z,x.X,y.X,z.X,x.Y,y.Y,z.Y,x.Z,y.Z,z.Z
end
local function A(x,y,z)
    local a,b,c,d,e,f=cos(x),sin(x),cos(y),sin(y),cos(z),sin(z)
    return basis(V(),V(c*e,a*f+b*d*e,b*f-a*d*e),V(-c*f,a*e-b*d*f,b*e+a*d*f),V(d,-b*c,a*c))
end
local function look(p,b,up)
    local z=(p-b).Unit
    local x=(up or Y):Cross(z).Unit
    return basis(p,x,z:Cross(x),z)
end
CFrame={new=F,fromMatrix=basis,Angles=A,lookAt=look,identity=F()}
local col={}
col.__index=col
local function color(r,g,b) return setmetatable({R=r,G=g,B=b},col) end
Color3={new=color,fromRGB=function(r,g,b) return color(r/255,g/255,b/255) end}
function col:Lerp(o,k) return color(self.R+(o.R-self.R)*k,self.G+(o.G-self.G)*k,self.B+(o.B-self.B)*k) end
function col:hex() return string.format("%02x%02x%02x",math.round(self.R*255),math.round(self.G*255),math.round(self.B*255)) end
local function keys(t) return {Keypoints=t} end
ColorSequence,NumberSequence={new=keys},{new=keys}
ColorSequenceKeypoint,NumberSequenceKeypoint={new=function(t,x) return {Time=t,Value=x} end},{new=function(t,x) return {Time=t,Value=x} end}
Instance={new=function(_,parent) return {Parent=parent} end}
local sanity=F(1,2,3)*A(.747,.11,-.65)
assert(((sanity:Inverse()*sanity)*X-X).Magnitude<1e-8 and (A(0,math.pi/2,0)*X+Z).Magnitude<1e-8)
function vec:Min(b) return V(min(self.X,b.X),min(self.Y,b.Y),min(self.Z,b.Z)) end
function vec:Max(b) return V(max(self.X,b.X),max(self.Y,b.Y),max(self.Z,b.Z)) end
local function loadModule(name) return assert(load(readSource(name),"@"..name))() end
dofile=loadModule
local D={modelMode=1,peak=1,reduce=false}
local modules={DisplaySettings=D,Dragon=function()return {} end,Coconut={}}
function require(name)
    modules[name]=modules[name] or loadModule("src/"..name..".luau")
    return modules[name]
end
game={GetService=function(t) return t end,WaitForChild=function(_,k) return k end}
task={defer=function()end}
local C,Lake,Skin,Cast,Timing=require("Combat"),require("WinterLake"),require("GardenSkin"),require("GardenCast"),require("ShowTiming")
local white=color(1,1,1)
local function bounds(g)
    local x,y,z,a,b,c=1e6,1e6,1e6,-1e6,-1e6,-1e6
    for _,q in ipairs(g.points) do
        x,y,z=min(x,q[1]),min(y,q[2]),min(z,q[3])
        a,b,c=max(a,q[1]),max(b,q[2]),max(c,q[3])
    end
    return {Name=g.name,joint=g.joint,Size=V(a-x,b-y,c-z),cf=F((a+x)/2,(b+y)/2,(c+z)/2)}
end
local rigs,library={},{}
for i=1,2 do
    rigs[i]={}
    for _,g in ipairs(Skin.build("Frost",true,i)) do rigs[i][#rigs[i]+1]=bounds(g) end
    for _,list in ipairs({Skin.winterFX(i==2),Skin.frostFX(i==2)}) do
        for _,g in ipairs(list) do library[g.name]=bounds(g) end
    end
end
local methods={}
methods.__index=methods
function methods:IsA(k) return k=="BasePart" end
function methods:Destroy() self.Transparency=1 end
function methods:ClearAllChildren() end
function methods:Clone()
    local item={}
    for k,v in pairs(self) do item[k]=v end
    return setmetatable(item,methods)
end
local function obj(name,cf,size,a,col)
    return setmetatable({Name=name,CFrame=cf,Size=size,MeshSize=size,Color=col or white,
       Transparency=a or 0,LocalTransparencyModifier=0,Archivable=true},methods)
end
local function model()
    local m={PrimaryPart={},list={}}
    function m:GetChildren() return self.list end
    function m:Destroy() self.list={} end
    m.GetDescendants=m.GetChildren
    return m
end
function Cast.model(id,court,style)
    local m=model()
    local r={groups={},height=2.706,id="Frost",variant="FrostCourt",style=style,court=true,fine=true,preference=1}
    for _,item in ipairs(rigs[style]) do
        local p=obj(item.Name,item.cf,item.Size,item.joint:match("^ice") and .061 or 0)
        p.Parent=m
        m.list[#m.list+1]=p
        r.groups[item.joint]={{p=p,cf=item.cf,original=item.Size}}
    end
    Cast.rigs[m]=r
    return m
end
Cast.winter=function()return true end
local function mesh(pool,name,cf,size,alpha)
    local g=library[name]
    if not g then return end
    local p=obj(name,cf*F(g.cf.Position*size),size*g.Size,alpha)
    p.source=name
    pool.fx[#pool.fx+1]=p pool.used=pool.used+1
    return p
end
local function dot(s,k,cf,size,c,fade,block)
    local pool=s.seeds
    if pool.n+pool.used>=pool.cap then return end
    local p=obj(block and "Block_"..k or k,cf,size,fade,c)
    pool.fx[#pool.fx+1]=p pool.n=pool.n+1
    return p
end
local function point(s,x,y,h)return V(x*s.field.scale,h,y*s.field.scale)end
local writing=nil
local function cue(s,id,t,gain,pitch,key,skip,effect)
    assert(type(t)=="number" and gain>0 and pitch>0 and not id:match("^halo") and not id:match("^noct"))
    if writing then emit("cues",table.concat({writing,t,id,gain,pitch,key or id,skip or 0,effect or 0}," ")) end
end
local FX=require("FrostFX")(C,{play=cue},D,point,dot,dot,mesh,nil,Cast)
local function start(style,low)
    D.reduce=low
    local function actor(k)
        return {model=Cast.model("Frost",true,k),frostStyle=k,frostFive=true,kind="Frost",sim=0,phase=0,
            image=true,snapshot={frostImages=2},now=V()}
    end
    local a=actor(style)
    a.reflection=actor(3-style)
    local b={model=model(),kind="Pea",lastBlow={together=true,fx="Spike"}}
    local s={actors={a,b},seat=1,field={scale=C.studsPerUnit},seeds={v={time=0,balls={{x=-50,y=0},{x=67,y=0}}},
        root={},flowMax=low and 96 or 202,light=low,cap=low and 180 or 540}}
    return s,a,b
end
local function reset(s,t)
    local pool=s.seeds
    pool.n,pool.used,pool.flowN,pool.fx,pool.v.time=0,0,0,{},t
    for _,u in pairs(pool.refractions or {}) do u.visible=false end
    return pool
end
-- Use the unchanged opposing Pea's neutral bind from the archived V211 scene.
-- Root, tilt, crystal, opacity and actual mirrored stencil come from the new show.
local old=assert(load(oldPea))()
local function opponent(b,p)
    local basis0=look(V(0,.726,.69).Unit*38,V())
    local cf=F(p.pos)*A(0,-p.yaw,0)
    local m=b.model
    local delta
    for i,r in ipairs(old) do
        local rel=basis0*basis(V(r[6],r[7],r[8]),V(r[9],r[12],r[15]),V(r[10],r[13],r[16]),V(r[11],r[14],r[17]))
        delta=delta or V(-rel.Position.X,0,-rel.Position.Z)
        local offset=rel.Position+delta
        local mcf=cf*A(0,math.pi,0)*A(0,0,-p.tilt)*F(offset*V(1,1-p.squash,1))*rel.Rotation
        m.list[i]=obj(r[1],mcf,V(r[3],r[4]*(1-p.squash),r[5]),1-r[2]*(1-p.fade))
    end
end
local a,b=start(1,false)
reset(a,0)
Cast.pose(b.model,F(),0,b,false)
report("PASS offline 3D rig, both forms loaded, "..#old.." reference opponent parts")

local function number(v)
    assert(v==v and abs(v)<1e5,"invalid position")
    return tostring(math.round(v*1000))
end
local function capture(kind,style,j,cam,scene,stage,actor2)
    local pool=scene.seeds
    local rows={}
    local function save(p,kind)
        local alpha=(1-p.Transparency)*(1-p.LocalTransparencyModifier)
        if alpha<.04 then return end
        local cf=cam:ToObjectSpace(p.CFrame)
        if cf.Position.Z>0 then return end
        local row={"FROSTPOSE",style,j,kind,p.source and (p.Name.."@"..p.source) or p.Name,p.Color:hex(),number(alpha),number(p.Size.X),number(p.Size.Y),number(p.Size.Z)}
        for _,v in ipairs({cf:GetComponents()}) do row[#row+1]=number(v) end
        rows[#rows+1]=table.concat(row," ")
    end
    for _,p in ipairs(pool.fx) do save(p,0) end
    if stage then
        for _,r in ipairs(stage.print or {}) do save(r[5],5) end
        for _,p in ipairs(scene.actors[2].model.list) do save(p,2) end
    end
    for _,p in ipairs(scene.actors[1].model.list) do save(p,1) end
    if actor2 then for _,p in ipairs(actor2.model.list) do save(p,3) end end
    for _,u in pairs(pool.refractions or {}) do
        if u.visible then for _,p in ipairs(u.model.list) do save(p,u.style~=style and 3 or 4) end end
    end
    for i=1,pool.flowN do
        local r=pool.streams[i]
        local b,a,d=r[1],r[2].CFrame,r[3].CFrame
        local row={"FROSTARC",style,j,b.Name,number(b.Width1),number(1-b.Transparency.Keypoints[3].Value)}
        for _,p in ipairs({a.Position,a.Position+a.XVector*b.CurveSize0,d.Position-d.XVector*b.CurveSize1,d.Position}) do
            local v=cam:PointToObjectSpace(p)
            for _,x in ipairs({v.X,v.Y,v.Z}) do row[#row+1]=number(x) end
        end
        row[#row+1]=number(b.Width0)
        rows[#rows+1]=table.concat(row," ")
    end
    emit(kind,table.concat(rows,"\n"))
end
local function smooth(x) x=math.clamp(x,0,1) return x*x*(3-2*x) end
local function camera(stage,low)
    local dir,d,aim,close=Lake.camera(stage,1.6,low)
    local blend=smooth(stage.t/.45)
    dir=V(0,.726,.69).Unit:Lerp(dir,blend).Unit
    d=38+(d-38)*blend
    d=d+(13.6-d)*close
    local focus=stage.b:Lerp(aim,blend)
    return look(focus+dir*d,focus)
end
local function pose(hero,pos,yaw,t)
    hero.now=pos
    Cast.pose(hero.model,F(pos)*A(0,-yaw,0),t,hero,D.reduce)
end
local noop=function()end
local function findByName(pool,name)
    for _,p in ipairs(pool.fx) do if p.Name==name then return p end end
end
local function final(style,count,low,reverse)
    local scene,hero,opp=start(style,low)
    local duration,at=Timing.finish("Frost",{skin=2,form=style})
    hero.snapshot.frostImages=count
    local sign=reverse and -1 or 1
    local axis=X*sign
    local stage={axis=axis,side=Z,a=axis*-9.9,b=V(),winner=1,duration=duration,lake=style,impact=at}
    local lz,hz,lo,hi,peak,joints,beams,track,changes,delta=999,-999,999,-999,0,0,0,{},0,0
    local tally,prior,meet=0,-1,false
    local function soundtrack(s,at,id,gain,pitch,key)
        if at>prior and at<=s.t then
            tally=tally+1
            cue(s,id,at+35/30,gain,pitch,key)
        end
    end
    if count==2 and not low and not reverse then writing=style end
    for j=0,84 do
        local t=j/30
        local pool=reset(scene,t)
        stage.t=t
        local w,l={pos=stage.a,yaw=reverse and math.pi or 0},{pos=stage.b,yaw=reverse and 0 or math.pi}
        Lake.sample(stage,scene,w,l,{sound=soundtrack,beat=noop},low)
        prior=t
        hero.showPose=w
        pose(hero,w.pos,w.yaw,t)
        opponent(opp,l)
        local g=FX.tools(scene,stage,1)
        g.style(style)
        Lake.draw(scene,stage,g)
        local cam=camera(stage,low)
        if j<84 and not low and not reverse and count==2 then capture('lake',style,j,cam,scene,stage) end
        assert(pool.flowN<=pool.flowMax and pool.n+pool.used<=pool.cap,"pool")
        assert(abs(l.pos.X)<.001 and abs(l.pos.Z)<.001,"projectile throw")
        if low then assert(not findByName(pool,"WaveLip") and not findByName(pool,"RisingShard")) end
        if j==36 or style==2 and j==51 then
            local pressure=false
            for i=1,pool.flowN do if pool.streams[i][1].Name=="PressureCrest" then pressure=true end end
            assert(pressure,"no impact")
            if not low then assert(findByName(pool,"WaveLip") and findByName(pool,"RisingShard")) end
        end
        if j==84 then assert(#pool.fx==0 and pool.flowN==0) end
        if t>2.35 then assert(l.fade==1) end
        local seen=0
        for k,u in pairs(pool.refractions or {}) do
            if u.visible then
                seen=seen+1
                local loc=u.model.PrimaryPart.CFrame.Position
                if k=="FinalReflection1" then lo,hi=min(lo,loc.Z),max(hi,loc.Z) end
                local cue=u.showPose
                if cue.frostLag and abs(cue.frostLag[1]-cue.frostLag[3])>.14 then changes=changes+1 end
                if track[k] then delta=max(delta,(track[k]-loc).Magnitude) end
                track[k]=loc
            end
        end
        assert(seen<=count)
        if t>.565 and t<.729 then assert(seen==count,"early images") end
        if t>1.067 and t<2.208 then assert(seen==math.min(1,count),"late images") end
        if count>0 and j==22 then
            local loc=track.FinalReflection1
            assert(abs(loc.X-w.pos.X)<1 and abs(loc.Z-w.pos.Z)>2.64,"crossing "..loc.X.." "..loc.Z.." "..w.pos.X.." "..w.pos.Z)
            meet=true
        end
        peak=max(peak,pool.flowN)
        local tail
        for i=1,pool.flowN do
            local r=pool.streams[i]
            local q=r[1]
            if q.Name=="TwinCurrent" then
                beams=beams+1
                local a,d=r[2].CFrame,r[3].CFrame
                lz,hz=min(lz,a.Position.Z,d.Position.Z),max(hz,a.Position.Z,d.Position.Z)
                if tail and (a.Position-tail[1].Position).Magnitude<1e-5 then
                    assert(a.XVector:Dot(tail[1].XVector)>.997 and abs(q.Width0-tail[2])<.003,"arc seam")
                    joints=joints+1
                end
                tail={d,q.Width1}
            end
        end
    end
    assert(beams>10 and lz<-1 and hz>1 and joints>5,table.concat({beams,lz,hz,joints}," "))
    writing=nil
    assert(tally==(style==1 and 8 or 9)+count*2,"final cues "..tally)
    if count>0 then assert(meet and hi-lo>(low and .84 or 2.116) and changes>0 and delta<.96,table.concat({hi-lo,changes,delta}," ")) end
    report(("PASS finale form=%d mirrors=%d reduced=%s reverse=%s depth=%.2f..%.2f mirror_range=%.2f max_step=%.3f smooth_joins=%d peak_beams=%d"):format(style,count,tostring(low),tostring(reverse),lz,hz,math.max(0,hi-lo),delta,joints,peak))
end
local function rite(style)
    local scene,hero=start(style,false)
    local a,b=V(-3.72,0,.88),V(3.72,0,-.88)
    local center=a:Lerp(b,.5)+Y*2.449
    local cam=look(center+V(0,.683,.762).Unit*22.95,center)
    local item
    writing=style
    scene.seeds.events={}
    FX.event(scene,{seat=1,kind="mirror",fx="MirrorAwake",t=0},0,true,noop,function(_,e,at,life)
        item={e=e,at=at,life=life}
        return item
    end)
    hero.now,hero.reflection.now=a,b
    local left,right=0,0
    for j=0,34 do
        local t=j/30
        local pool=reset(scene,t)
        FX.rite(scene,item,t)
        pose(hero,a,0,t)
        pose(hero.reflection,b,math.pi,t)
        if findByName(pool,'CrossSilk') then left=left+1 end
        if findByName(pool,'SilkTurn') then right=right+1 end
        capture('lake',style,100+j,cam,scene,nil,hero.reflection)
    end
    writing=nil
    assert(item.chime and item.slice and item.smash and item.residue)
    assert(left>4 and right>4)
    report(("PASS rite form=%d silk_frames=%d turn_frames=%d"):format(style,left,right))
end
for style=1,2 do
    final(style,2,false,false)
    rite(style)
    final(style,0,false,true)
    final(style,1,true,true)
    final(style,1,false,true)
    final(style,2,true,false)
    final(style,0,true,false)
end
-- Comparison uses the saved V211 projectile and ice-path code with the
-- same camera, scalars, stage and actor. Do not import V211's test result.
local oldFX=assert(load(oldFlight,"@baseline/FrostFX.luau"))()(C,{},D,point,dot,dot,mesh,nil,Cast)
local priorFX=assert(load(priorFlight,"@v217/FrostFX.luau"))()(C,{},D,point,dot,dot,mesh,nil,Cast)
-- Compare mesh parameters, transform, alpha and beam geometry with each reference,
-- excluding only the two added feather meshes and their inlaid vein.
local function signature(pool,keep)
    local seq={}
    for _,p in ipairs(pool.fx) do
        if keep or (p.Name~="LancePlume" and p.Name~="LanceBarb") then
            local row={p.Name,p.source or "-",p.Color:hex(),number(p.Transparency),number(p.Size.X),number(p.Size.Y),number(p.Size.Z)}
            for _,v in ipairs({p.CFrame:GetComponents()}) do row[#row+1]=number(v) end
            seq[#seq+1]=table.concat(row," ")
        end
    end
    for j=1,pool.flowN do
        local r=pool.streams[j]
        local b=r[1]
        if keep or b.Name~="PlumeRachis" then
            local row={b.Name,number(b.Width0),number(b.Width1),number(b.CurveSize0),number(b.CurveSize1)}
            for _,point in ipairs({r[2],r[3]}) do
                for _,v in ipairs({point.CFrame:GetComponents()}) do row[#row+1]=number(v) end
            end
            seq[#seq+1]=table.concat(row," ")
        end
    end
    return table.concat(seq,"|")
end
local function volley(style,low)
    local scene,hero=start(style,low)
    hero.fire=0
    local banks=0
    local function shot(spike,reflected,age,slot,tier5)
        local x=1.61
        local pool=reset(scene,age)
        hero.frostFive=tier5
        hero.snapshot.attack=spike and "Spike" or "Frost"
        local q={owner=1,id=slot,nx=1,ny=0,x=x/C.studsPerUnit,y=0,
          k=hero.snapshot.attack,born=0,speed=200,image=reflected,firstMirror=reflected}
        pose(hero,V(-5,0,0),0,age)
        FX.shot(scene,q,age)
        local name=spike and (tier5 and "CrownLance" or "IceHarpoon") or "LightPinion"
        local body=assert(findByName(pool,name),name)
        if spike then
            assert(not findByName(pool,"LongPinion") and not findByName(pool,"LightPinion"))
            if age>.176 then
                local feather=assert(findByName(pool,"LancePlume"),"missing feather")
                assert(feather.CFrame.Position.X<body.CFrame.Position.X,"feather ahead of point")
                if low or reflected then assert(not findByName(pool,"LanceBarb")) end
            end
        end
        local reference=start(style,low)
        reference.actors[1]=hero
        reset(reference,age)
        local version=spike and oldFX or priorFX
        version.shot(reference,q,age)
        assert(signature(pool,not spike)==signature(reference.seeds,true),"shape mismatch "..slot.." form "..style.." reduced "..tostring(low))
        local center=V(-.74,2.421,0)
        if not low and slot<600 then
            local view=look(center+V(.57,3.77,12.14),center)
            capture('combat',style,slot,view,scene)
            if not spike then reset(reference,age) oldFX.shot(reference,q,age) end
            capture('prior',style,slot,view,reference)
        end
        if spike and tier5 then
            q.struck=true
            reset(scene,age)
            FX.shot(scene,q,age)
            reset(scene,age+.195)
            FX.shot(scene,q,age+.195)
            assert(findByName(pool,"PiercedCore") and findByName(pool,"PiercedJet"),"pierce")
            reset(reference,age)
            oldFX.shot(reference,q,age)
            reset(reference,age+.195)
            oldFX.shot(reference,q,age+.195)
            assert(signature(pool,true)==signature(reference.seeds,true),"pierced mismatch")
        end
        return body.Size
    end
    local light=shot(false,false,.254,208,true)
    local heavy=shot(true,false,.233,358,true)
    shot(false,true,.256,656,true)
    shot(true,true,.231,664,true)
    shot(false,false,.244,672,false)
    shot(true,false,.25,754,false)
    shot(true,false,.25,359,false)
    shot(true,false,.364,360,true)
    for i,age in ipairs({.021,.044,.092,.149,.31,.486}) do
        shot(true,false,age,901+i,true)
        shot(true,false,age,921+i,false)
        shot(false,false,age,943+i,true)
    end
    for i,length in ipairs({.75,2,6,18,94,177,219}) do
        local z={owner=1,id=3,nx=1,ny=0,dx=length,dy=0,x=-length/2,y=0,ends=C.frost.duration}
        for j,t in ipairs({.067,.859,z.ends-.133,z.ends}) do
            local pool=reset(scene,t)
            FX.path(scene,z,t)
            if t>=z.ends then assert(pool.flowN==0 and #pool.fx==0)
            else
                local cnt=0
                for _,p in ipairs(pool.fx) do
                    assert(not ({Block_Channel=1,Block_RimeBorder=1,Channel=1,RimeBorder=1})[p.Name],"pavement")
                end
                local base=start(style,low)
                base.actors[1]=hero
                reset(base,t)
                oldFX.path(base,z,t)
                local function inventory(pool)
                    local items={}
                    local function add(n)
                        if n~="Block_Channel" and n~="Block_RimeBorder" and n~="Channel" and n~="RimeBorder" then
                            items[#items+1]=n
                        end
                    end
                    for _,p in ipairs(pool.fx) do add(p.Name) end
                    for n=1,pool.flowN do add(pool.streams[n][1].Name) end
                    return table.concat(items,"|")
                end
                local layers=inventory(pool)
                assert(layers==inventory(base.seeds),"V211 path drift "..layers)
                if length>16 and j==2 then
                    assert(layers:find("GlacierBed") and layers:find("GlacierPlate") and layers:find("IceRiver"),layers)
                end
                cnt=layers:find("IceRiver") and 1 or 0
                banks=banks+cnt
                if not low and i==5 and j<=2 then
                    pose(hero,V(-6.72,0,0),0,t)
                    local p=V(0,.5,0)
                    local d=j==1 and V(2.2,10,15) or V(8,12,12)
                    capture('combat',style,j==1 and 388 or 546,look(p+d,p),scene)
                    local compare=start(style,low)
                    compare.actors[1]=hero
                    reset(compare,t)
                    oldFX.path(compare,z,t)
                    assert(findByName(compare.seeds,"Block_Channel"))
                    capture('prior',style,j==1 and 388 or 546,look(p+d,p),compare)
                end
            end
        end
    end
    report(("PASS flight form=%d low=%s length/width ordinary %.3f/%.3f spike %.3f/%.3f ice_rivers=%d; V211 spike and piercing core, V217 ordinary, copies, lower tier, 7 ice lengths, expiry"):format(style,tostring(low),light.X,light.Y,heavy.X,heavy.Y,banks))
end
for i=1,2 do volley(i,false) volley(i,true) end
