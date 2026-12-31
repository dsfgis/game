-- Offline lifecycle test of the real renderer; no Roblox graphics or networking.
math.atan2=math.atan2 or math.atan
local Combat = dofile("src/Combat.luau")
local clock = 1
local function vec(x,y,z)
    local p = {X=x,Y=y,Z=z}
    function p:Lerp(b,t) return self+(b-self)*t end
    function p:Cross(q)return vec(self.Y*q.Z-self.Z*q.Y,self.Z*q.X-self.X*q.Z,self.X*q.Y-self.Y*q.X) end
    return setmetatable(p,{
        __add=function(a,b)return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end,
        __unm=function(a)return vec(-a.X,-a.Y,-a.Z)end,
        __sub=function(a,b)return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end,
        __mul=function(a,b)
            if type(a)=="number" then return b*a end
            if type(b)=="table" then return vec(a.X*b.X,a.Y*b.Y,a.Z*b.Z) end
            return vec(a.X*b,a.Y*b,a.Z*b)
        end,
        __index=function(a,k)
            if k=="Magnitude" then return math.sqrt(a.X^2+a.Y^2+a.Z^2) end
            if k=="Unit" then return a*(1/math.sqrt(a.X^2+a.Y^2+a.Z^2)) end
        end})
end
local function frame(x,y,z,r)
    if x==nil then return frame(0,0,0) end
    if type(x)=="table" then return frame(x.X,x.Y,x.Z) end
    local cf={X=x,Y=y,Z=z,r=r or {1,0,0,0,1,0,0,0,1},Lerp=function(_,b)return b end}
    function cf:PointToObjectSpace(p) return self:VectorToObjectSpace(p-self.Position) end
    function cf:VectorToObjectSpace(v)
        local a=self.r
        local function dot(i) return a[i]*v.X+a[i+3]*v.Y+a[i+6]*v.Z end
        return vec(dot(1),dot(2),dot(3))
    end
    function cf:VectorToWorldSpace(v)
        local a=self.r
        local function dot(i) return a[i]*v.X+a[i+1]*v.Y+a[i+2]*v.Z end
        return vec(dot(1),dot(4),dot(7))
    end
    return setmetatable(cf,{
        __index=function(a,k) if k=="Rotation" then return frame(0,0,0,a.r) elseif k=="Position" then return vec(a.X,a.Y,a.Z) end end,
        __mul=function(a,b)
            local A,B,R=a.r,b.r,{}
            local function row(i,x,y,z) return A[i]*x+A[i+1]*y+A[i+2]*z end
            for i=1,9,3 do
                for j=1,3 do R[i+j-1]=row(i,B[j],B[j+3],B[j+6]) end
            end
            return frame(a.X+row(1,b.X,b.Y,b.Z),a.Y+row(4,b.X,b.Y,b.Z),a.Z+row(7,b.X,b.Y,b.Z),R)
        end,
        __add=function(a,b)return frame(a.X+b.X,a.Y+b.Y,a.Z+b.Z,a.r)end})
end
local function angles(x,y,z)
    local c,s=math.cos,math.sin
    return frame(0,0,0,{1,0,0,0,c(x),-s(x),0,s(x),c(x)})
        *frame(0,0,0,{c(y),0,s(y),0,1,0,-s(y),0,c(y)})
        *frame(0,0,0,{c(z),-s(z),0,s(z),c(z),0,0,0,1})
end
local objects,plays={},0
local function object(name)
    local p={Name=name}
    objects[#objects+1]=p
    function p:Destroy() self.dead=true end
    function p:ScaleTo(n) self.scale=n end
    function p:PivotTo(cf) self.cf=cf end
    function p:WaitForChild(id) return {Name=id,CFrame=frame(0,0,0)} end
    function p:Clone() local copy=object(self.Name) copy.SoundId=self.SoundId return copy end
    function p:Play() plays=plays+1 end
    function p:IsA(id) return id=="BasePart" end
    function p:FindFirstChildOfClass() return {Scale=vec(1,1,1)} end
    function p:GetChildren()
        local list={}
        for _,id in ipairs({"Eye","CrownLeaf",self.Name=="Pea" and "Bell" or "BlossomRim","Rosette","Stalk","Chip","Split"}) do
            local part=object(id)
            part.Color=vec(90,128,60)
            part.Size=vec(.95,1.4,1.35)
            part.CFrame=frame(90.34,6.57,108)
            list[#list+1]=part
        end
        return list
    end
    return p
end
local function live(n)
    local count,last=0,nil
    for _,obj in ipairs(objects) do
        if obj.Name==n then
            local p=obj
            while p and not p.dead do p=p.Parent end
            if not p then count=count+1 last=obj end
        end
    end
    return count,last
end
local orbs,feedback,wear,display,surface,juice,face,squad,drones
local render,effects,servicesAudio,motion,path,elements,show,showFX
local storage={WaitForChild=function(_,id)
    if id=="PlantShow" then return show end
    if id=="ShowEffects" then return showFX end
    if id=="ShowTiming" then return dofile("src/ShowTiming.luau") end
    if id=="DisplaySettings" then return display end
    if id=="PlantShape" then return dofile("src/PlantShape.luau") end
    if id=="PlantFace" then return face end
    if id=="PlantWear" then return wear end
    if id=="Combat" then return Combat end
    if id=="OrbEffects" then return orbs end
    if id=="ImpactFeedback" then return feedback end
    if id=="CourtSurface" then return surface end
    if id=="SprayShapes" then return dofile("src/SprayShapes.luau") end
    if id=="JuiceEffects" then return juice end
    if id=="ElementEffects" then return elements end
    if id=="PlantMotion" then return motion end
    if id=="CourtPath" then return path end
    if id=="PlantEffects" then return effects end
    if id=="PeaSquad" then return squad end
    if id=="DoubleDrones" then return drones end
    if id=="PlantModels" then return {clone=object,seed=function()return nil end} end
    if id=="CourtAudio" then return servicesAudio end
    return {WaitForChild=function(_,kind)
        return {Clone=function()return object(kind)end}
    end}
end}
local services={Debris={AddItem=function()end},ReplicatedStorage=storage,RunService={BindToRenderStep=function(_,_,_,cb)render=cb end}}
services.RunService.IsStudio=function()return true end
services.ContentProvider={PreloadAsync=function(_,items)
    items[1].TimeLength=.12
    items[1].IsLoaded=true
end}
local camera={CameraType="follow",FieldOfView=70,CFrame=frame(1,2,3),Focus=frame(4,5,6),ViewportSize={X=1280,Y=720}}
function camera:ViewportPointToRay(x,y)
    return {Origin=vec(x,100,y), Direction=vec(0,-1,0)}
end
local env=setmetatable({
    script={GetAttribute=function()return nil end},task={spawn=function(fn,id)fn(id)end},
    print=function()end,math=setmetatable({round=function(v)return math.floor(v+.5)end},{__index=math}),
    game={GetService=function(_,id)return services[id]end},workspace={CurrentCamera=camera},
    os={clock=function()return clock end}, require=function(m)return m end,
    Vector2={new=vec}, Vector3={new=vec}, Color3={fromRGB=vec}, Instance={new=object},
    CFrame={new=frame,Angles=angles,lookAt=frame},
    UDim={new=vec},UDim2={new=vec,fromScale=vec,fromOffset=vec},
    Enum={HighlightDepthMode={Occluded=1},Font={GothamBold=1},MeshType={Sphere=2},CameraType={Scriptable="court"},RenderPriority={Camera={Value=200}},
        Material={SmoothPlastic=1,Plastic=2,Neon=4},PartType={Cylinder=2,Ball=3}}
},{__index=_G})
servicesAudio=assert(loadfile("src/CourtAudio.luau","t",env))()
local leaf,soft,high=servicesAudio.contact("Pea","Double",.13)
local wood,medium=servicesAudio.contact("Nut","Pea",.61)
local shell,loud,low=servicesAudio.contact("Nut","Nut",1)
assert(leaf=="leaf" and wood=="nut" and shell=="clash")
assert(soft<medium and medium<loud and low<high)
path=assert(loadfile("src/CourtPath.luau","t",env))()
motion=assert(loadfile("src/PlantMotion.luau","t",env))()
display=assert(loadfile("src/DisplaySettings.luau","t",env))()
orbs=assert(loadfile("src/OrbEffects.luau","t",env))()
elements=assert(loadfile("src/ElementEffects.luau","t",env))()
feedback=assert(loadfile("src/ImpactFeedback.luau","t",env))()
face=assert(loadfile("src/PlantFace.luau","t",env))()
wear=assert(loadfile("src/PlantWear.luau","t",env))()
surface=assert(loadfile("src/CourtSurface.luau","t",env))()
juice=assert(loadfile("src/JuiceEffects.luau","t",env))()
squad=assert(loadfile("src/PeaSquad.luau","t",env))()
if Combat.droneSkill then drones=assert(loadfile("src/DoubleDrones.luau","t",env))() end
effects=assert(loadfile("src/PlantEffects.luau","t",env))()
if arg and arg[1]=="--shard-feedback" then
    return dofile("shard-feedback.lua")(env,storage,effects,display,objects)
end
if arg and arg[1]=="--dragon-feedback" then
    return dofile("dragon-feedback.lua")(env,storage,effects,display,objects)
end
-- Export the exact cue volumes and playback rates from the renderer so a
-- local listening sample follows the same seat and timing rules as Play.
if arg and arg[1]=="--juice-mix" then
    local field={x=0,y=4,z=0,scale=Combat.studsPerUnit}
    for k,kind in ipairs({"Pea","Pea","Nut","Pea"}) do
        local victim={kind=kind,now=vec(0,4,0),hp=k==3 and 0 or 292}
        local scene={root=object("Preview"),seat=1,field=field,actors={{kind="Pea",hp=300},victim}}
        local hit={id=1,t=1,kind="hit",seat=2,x=112,y=80,nx=1,ny=0,amount=8,burst=1,turns=k==2 and {{}} or {},lethal=k==3}
        for frame=0,39 do
            local now=1+frame/60
            local first=#objects+1
            if k==4 and frame%8==0 then
                local n=frame/8+1
                local event={id=n,t=now,kind="hit",seat=2,x=112,y=80,nx=1,ny=0,amount=8,
                    burst=({2,1,4,5,3})[n],turns={},volleyId=71,shotId=70+n}
                effects.receive(scene,{event},now,true,now)
            elseif frame==0 then
                effects.receive(scene,{hit},now,true,1)
            end
            if hit.lethal then effects.finish(scene,now) end
            effects.draw(scene,now)
            for i=first,#objects do
                local obj=objects[i]
                if obj.Name:sub(1,4)=="Cue_" then
                    print(k,frame,obj.Name:sub(5),obj.Volume,obj.PlaybackSpeed)
                end
            end
        end
        scene.root:Destroy()
    end
    return
end
-- Sample the same expression parts used by the running game.
if arg and arg[1]=="--wear" then
    for stage=1,4 do
        local actor={kind="Nut",life=(5-stage)/5,parts={},root=object("Folder")}
        wear.draw(actor,frame(0,0,0),frame(0,0,0),2,false,function(parent,name,size,c)
            return {Name=name,Size=size,Color=c}
        end)
        for _,p in ipairs(actor.faceBits) do
            local c,cf,s=p.Color,p.CFrame,p.Size
            print(table.concat({stage,c.X*65536+c.Y*256+c.Z,s.X/1.04,s.Y/1.04,s.Z/1.04,cf.X/1.04,cf.Y/1.04,cf.Z/1.04,table.unpack(cf.r)}," "))
        end
    end
    return
end
-- Optional model samples for the offline geometry renderer.
if arg and arg[1]=="--seeds" then
    camera.CFrame=frame(0,0,0)
    local seed=effects.seed(nil,2*Combat.shotRadius*Combat.studsPerUnit)
    seed.spin=0
    for i=0,2 do
        seed.now=vec((i-1)*1.22,0,0)
        effects.spin(seed,camera,i*.205)
        for _,part in ipairs({seed.body,seed.cap,seed.crown,seed.glint,seed.spark}) do
            local cf,col,size=part.CFrame,part.Color,part.Size
            print(table.concat({col.X*65536+col.Y*256+col.Z,size.X,size.Y,size.Z,cf.X,cf.Y,cf.Z,table.unpack(cf.r)}," "))
        end
    end
    return
end
for name,palette in pairs(elements.palette) do
    local s=effects.seed(nil,.96,1,name)
    s.spin,s.now=0,vec(0,0,0)
    effects.trail(s,{owner=1,vx=180,vy=0},1)
    effects.spin(s,camera,.1)
    assert(s.tip.Color==palette.hot and s.stream.Transparency<1 and s.halo.Transparency<1)
    assert(math.abs(s.tail.Transparency-(1-.77*.72))<.001 and s.body.Reflectance<.019)
    assert(s.glint.Transparency>=.27 and s.glint.Transparency<.4)
    assert(#s.bits==(name=="ice" and 3 or 5) and s.bits[1].Transparency<1)
    s.part:Destroy()
end
showFX=assert(loadfile("src/ShowEffects.luau","t",env))()
show=assert(loadfile("src/PlantShow.luau","t",env))()
local view=assert(loadfile("src/CourtView.luau","t",env))()
-- Export the actual local aiming parts for the optional static preview.
if arg and arg[1]=="--guide" then
    local field={id=3,x=0,y=tonumber(arg[2]),z=-96,scale=Combat.studsPerUnit}
    local angle=tonumber(arg[3])
    local b=Combat.new({"Pea","Nut"},{0,angle})
    view.display({field=field,generation=1,seat=2,phase="fight",time=0,balls=b.balls})
    local x,z=Combat.toWorld(field,b.balls[2].x,b.balls[2].y)
    view.aim({X=x+20*math.cos(angle),Y=z+20*math.sin(angle)})
    local orbMode=arg[4]=="orbs" or arg[4]=="seal"
    if not orbMode then assert(view.preview(true)) end
    if arg[4]=="bank" then view.stick(100*math.cos(angle),100*math.sin(angle)) end
    render()
    if orbMode then
        for _=1,(arg[4]=="seal" and 21 or 89) do
            clock=clock+1/60
            render()
        end
    end
    for _,obj in ipairs(objects) do
        local parent=obj.Parent
        local orbPart=parent and parent.Name and not parent.dead and (parent.Name=="BlueSeal" or parent.Name:find("^Orb_"))
        local guidePart=obj.Name=="RollGuide" or obj.Name:find("^Guard_")
        if (orbMode and orbPart and obj.Name~="Aura") or (not orbMode and guidePart) then
            local cf,col,size=obj.CFrame,obj.Color,obj.Size
            if obj.Transparency<1 then
                local data={col.X*65536+col.Y*256+col.Z,size.X,size.Y,size.Z,cf.X,cf.Y,cf.Z,table.unpack(cf.r)}
                data[17]=obj.Shape==env.Enum.PartType.Ball and 1 or 0
                print(table.concat(data," "))
            end
        end
    end
    return
end
do
    local field={x=0,y=4,z=0,scale=Combat.studsPerUnit}
    local shot=effects.seed(nil,.96,4)
    shot.spin=0
    effects.trail(shot,{owner=1,vx=180,vy=0},1)
    local turns={}
    local start=vec(0,6.53,0)
    for i=1,3 do
        turns[i]={x=i*42,y=Combat.shotRadius,nx=1,ny=0}
        effects.rail(shot,{turns=turns},field)
        local corner=shot.rails[i].point
        local finish=corner+vec(1,0,0)
        shot.now=effects.flight(shot,start,finish,1)
        effects.spin(shot,camera,i)
        assert(math.abs(shot.rays[1].Transparency-.30)<.001 and shot.corner==corner and shot.crossed==i)
        assert(shot.goldRank==i and shot.ink.Size.X>.96 and shot.tail.Size.Z>1.2 and (shot.sparks~=nil)==(i>=2))
        assert((shot.rim~=nil)==(i==3) and math.abs(shot.body.Size.X-.96)<.001)
        effects.flight(shot,start,finish,1)
        effects.spin(shot,camera,i+.13)
        assert(not shot.sparkAt and shot.rays[1].Transparency==1,"repeated bank")
        start=finish
    end
    shot.part:Destroy()
    print("PASS: V43 one corner sparkle per turn, third gold rim, unchanged shot diameter")
    local gold=effects.seed(nil,2*Combat.peaSquad.goldRadius*field.scale,4,nil,Combat.peaSquad.count)
    gold.spin=0
    effects.trail(gold,{owner=1,vx=200,vy=0,squad=Combat.peaSquad.count},1)
    effects.rail(gold,{turns={turns[1]}},field)
    gold.now=effects.flight(gold,start,gold.rails[1].point+vec(1,0,0),1)
    effects.spin(gold,camera,1)
    assert(gold.goldRays and gold.rays and gold.goldRays~=gold.rays)
    effects.spin(gold,camera,1.15)
    assert(gold.rays[1].Transparency==1 and gold.goldRays[1].Transparency<1)
    assert(gold.goldRank==1 and gold.strands and gold.arc[1].Transparency==1)
    for rank=2,3 do
        local path={}
        for i=1,rank do path[i]=turns[i] end
        effects.rail(gold,{turns=path},field)
        gold.now=effects.flight(gold,gold.now,gold.rails[rank].point+vec(1,0,0),1)
        effects.spin(gold,camera,rank)
        assert(gold.goldRank==rank and gold.arc[1].Transparency<1)
        assert((gold.light.Material==env.Enum.Material.Neon)==(rank==3))
        assert(math.abs(gold.body.Size.X-2*Combat.peaSquad.goldRadius*field.scale)<.0001)
    end
    gold.part:Destroy()
    print("PASS: separate wall sparks, double helix, electric arcs and white core on third bounce")
end
local v={phase="choose",generation=15,seat=1,field={id=3,x=99,y=4,z=108,scale=Combat.studsPerUnit}}
-- V48: measure mark lifetimes and budget in the same renderer as Studio.
do
    local function count(s,name)
        local n=0
        for _,m in ipairs(s.surface.items) do
            local p=m.part
            assert(p.Anchored and not p.CanQuery and not p.CanTouch and not p.CanCollide and not p.CastShadow)
            assert(p.Transparency>=0 and p.Transparency<=1)
            if p.Name==name and p.Transparency<1 then n=n+1 end
        end
        return n
    end
    for _,fps in ipairs({30,60,120}) do
        local s={root=object("Folder"),seat=1,field=v.field}
        local u={kind="Nut",bowling=true,rig={dirX=1,dirZ=0}}
        for i=1,math.floor(.72*fps) do
            local t=i/fps
            u.now=vec(v.field.x-10+28*t,v.field.y+.055,v.field.z)
            u.rig.distance,u.rig.moved=28*t,t
            surface.travel(s,u,t)
            surface.draw(s,t)
        end
        assert(count(s,"RollPrint")>=14 and count(s,"RollPrint")<=17 and count(s,"RollSpeed")>0)
        surface.wall(s,{x=Combat.radius,y=80,nx=1,ny=0,force=1},u,.73)
        surface.draw(s,.81)
        assert(count(s,"RimPulse")==1 and count(s,"GrassFan")>0)
        surface.draw(s,1.72)
        assert(count(s,"RollPrint")>0 and count(s,"RollEcho")==0)
        surface.draw(s,2)
        assert(#s.surface.items==0,"marks survived roll lifetime")
        s.root:Destroy()
    end
    local s={root=object("Folder"),field=v.field,seat=1}
    local e={id=1,x=112,y=80,nx=1,ny=0,kind="hit",burst=2,turns={{}},amount=8,seat=2}
    for _,kind in ipairs({"flame","ice","thunder","blue"}) do
        e.element=kind
        s.grassWaveAt=nil
        surface.hit(s,e,10,1,1,true)
        surface.draw(s,10.08)
        assert(count(s,"GrassFan")==8 and count(s,"BentGrass")==4 and count(s,"ElementPrint")==0 and count(s,"ElementSpot")==0)
        surface.draw(s,10.54)
        assert(count(s,"BentGrass")==0 and count(s,"ElementSpot")==0)
        surface.draw(s,11.2)
        assert(#s.surface.items==0)
    end
    for _,sparseMode in ipairs({false,true}) do
        display.reduce,display.effects=sparseMode,sparseMode and 1 or 2
        display.apply()
        -- Independent wall contacts exercise the pool even when grass waves are throttled.
        for i=1,25 do surface.wall(s,{x=112,y=80,nx=-1,ny=0,force=1},{},12) end
        surface.draw(s,12.1)
        assert(#s.surface.items==(sparseMode and 34 or 94))
        surface.draw(s,13.5)
        assert(#s.surface.items==0)
    end
    display.reduce,display.effects=false,2
    display.apply()
    s.root:Destroy()
    print("PASS: V50 roll at 30/60/120 Hz, edge pulse, four clean element hits, 34/94 active limits, fade and reuse")
end

do
    local shot={axis=vec(-1,0,0),tail={}}
    local rail=Combat.shotRadius
    local s={turns={{x=rail,y=90,nx=1,ny=0}}}
    effects.rail(shot,s,v.field)
    local corner=shot.rails[1].point
    local origin,finish=corner+vec(1,0,0),corner+vec(3,0,0)
    local before=effects.flight(shot,origin,finish,.125)
    assert(math.abs(before.X-corner.X-.5)<1e-6 and shot.axis.X==-1)
    local after=effects.flight(shot,origin,finish,.5)
    assert(math.abs(after.X-corner.X-1)<1e-6 and shot.axis.X==1)
    assert(effects.flight(shot,origin,finish,1).X==finish.X)
    effects.rail(shot,s,v.field)
    assert(shot.firstTurn==2 and effects.flight(shot,finish,origin,.5).X==corner.X+2)
    s.turns[2]={x=Combat.width-rail,y=rail+3,nx=-.8,ny=-.6}
    s.turns[3]={x=Combat.width-rail-4,y=rail,nx=-.8,ny=.6}
    effects.rail(shot,s,v.field)
    local right,top=shot.rails[2].point,shot.rails[3].point
    local start=right+vec(-4,0,3)*v.field.scale
    local stop=top+vec(-4,0,3)*v.field.scale
    local middle=effects.flight(shot,start,stop,.5)
    assert(math.abs(middle.X-(right.X+top.X)/2)<.00001 and shot.axis.Z<0 and shot.crossed==2)
    effects.rail(shot,s,v.field)
    assert(shot.firstTurn==3)
    local point=effects.flight(shot,middle,stop,.75)
    assert(point.Z>top.Z and shot.crossed==3 and shot.axis.Z>0)
    effects.rail(shot,s,v.field)
    assert(shot.firstTurn==4 and effects.flight(shot,point,stop,1).X==stop.X)
    print("PASS: all three turns, two turns per snapshot, no replay and correct wake direction")
end
view.display(v)
render()
assert(camera.CameraType=="court" and live("DuelCourt_3")==1 and live("Pea")==0)
v.phase="launch"
v.choices={"Pea","Nut"}
view.display(v)
render()
local count,pea=live("Pea")
local spawnX=Combat.toWorld(v.field,Combat.startPosition(1))
assert(count==1 and math.abs(pea.PrimaryPart.CFrame.X-spawnX)<1e-6 and pea.PrimaryPart.CFrame.Z==108 and live("Nut")==1 and live("Aim")==7)
assert(math.abs(view.aim({X=spawnX,Y=113})-math.pi/2)<.001)
for _,p in ipairs({{0,0},{198,0},{198,216},{0,216}}) do
    assert(math.abs(view.aim({X=p[1],Y=p[2]})-math.atan2(p[2]-108,p[1]-spawnX))<1e-5)
end
v.phase="fight"
v.balls=Combat.new(v.choices,{0,math.pi}).balls
v.time=.72
view.display(v)
render()
local _,bell=live("Bell")
assert(bell.Size.Y<1.4 and live("Purse")==0 and live("Puff")==0)
local narrowed=bell.Size.Y
v.balls[1].x=v.balls[1].x+3
v.shots={{id=2,owner=1,x=70,y=90,vx=180,vy=0,born=.8}}
v.time=.80
v.balls[1].nextShot=1.60
v.balls[2].hp=45
v.events={{id=1,t=.8,kind="fire",seat=1,x=68,y=90,nx=1,ny=0},{id=2,t=.8,kind="hit",seat=2,x=200,y=90,amount=8,nx=1,ny=0}}
view.display(v)
view.display(v)
render()
local _,launched=live("PeaSkin")
assert(bell.Size.Y>1.52,"muzzle must be open on first visible frame")
assert(math.abs(launched.CFrame.X-(bell.CFrame.X+bell.Size.X*.47))<1e-5)
clock=clock+.02
render()
assert(pea.PrimaryPart.CFrame.X>spawnX and pea.PrimaryPart.CFrame.X<spawnX+.4 and live("Aim")==0 and live("Seed")==1)
assert(live("Impact")==1 and live("ShellSpray")==1 and live("KernelBit")==3 and live("ShellFlake")==6 and live("JuiceDrop")==0 and plays==2)
assert(live("Sight")==3 and live("FriendlyWake")==1 and live("SoftContact")==6 and live("Team")==0 and live("Soil")==0)
local _,chip=live("Chip")
assert(chip.Transparency==1,"crack should not precede compression")
local _,skin=live("PeaSkin")
local _,glint=live("SunGlint")
local relative=glint.CFrame.X-skin.CFrame.X
local gloss=skin.Reflectance
local _,shade=live("SeedShadow")
local _,light=live("HitLight")
assert(light.Enabled and bell.Size.Y>narrowed)
assert(live("SunGlint")==1 and skin.Size.X>.96 and skin.Size.X<=.96*1.31 and skin.Size.Y<.96,"muzzle stretch")
assert(shade.CFrame.X==skin.CFrame.X and math.abs(shade.CFrame.Y-4.041)<.001)
clock=clock+.1
render()
assert(chip.Transparency==0 and live("Cue_crack")==1 and live("ShellShard")==8,"timed fracture")
assert(math.abs(skin.CFrame.X-Combat.toWorld(v.field,70,90))<1e-6)
assert(light.Enabled and light.FillTransparency==1 and light.OutlineTransparency<.2 and math.abs(skin.Size.X-.96)<.001 and skin.Reflectance~=gloss and math.abs(glint.CFrame.X-skin.CFrame.X-relative)>.01)
-- A heavy impact must not park the plant at the contact point for 44 ms.
local previousX=pea.PrimaryPart.CFrame.X
v.balls[1].x=v.balls[1].x-Combat.speed/30
v.events={{id=3,t=.8,kind="contact",seat=0,x=126,y=90,nx=1,ny=0,force=.9},
    {id=4,t=.8,kind="shell",seat=1,x=135,y=90,amount=22}}
view.display(v)
view.display(v)
clock=clock+.02
render()
assert(plays==4 and live("Cue_nut")==1 and live("GroundShade")==0)
local expected=Combat.toWorld(v.field,v.balls[1].x,v.balls[1].y)
assert(pea.PrimaryPart.CFrame.X<previousX and pea.PrimaryPart.CFrame.X>expected,"impact paused or teleported the shooter")
clock=clock+.02
render()
assert(math.abs(pea.PrimaryPart.CFrame.X-expected)<.0001,"root fell behind the rebound")
print("PASS: immediate root motion through a heavy contact with feedback intact")
v.shots={}
v.phase="result"
v.result=1
view.display(v)
render()
assert(live("Seed")==0 and live("SeedShadow")==0 and live("ShadowSoft")==0)
assert(live("FriendlyWake")==0 and live("Sight")==0)
clock=clock+.58
render()
assert(live("Impact")==0 and plays==4)
v.events,v.result=nil,nil
v.phase="choose"
v.generation=16
v.choices,v.balls=nil,nil
view.display(v)
render()
assert(live("Pea")==0 and live("DuelCourt_3")==1)
camera.ViewportSize={X=380,Y=800}
render()
view.display({phase="garden"})
render()
assert(camera.CameraType=="follow" and camera.FieldOfView==70 and camera.CFrame.X==1)
assert(live("DuelCourt_3")==0)
-- Fire was aimed left but by the time it arrived the shooter had turned right.
-- Its root must never snap left or drag the pea through the back of the head.
v.phase,v.choices,v.time="fight",{"Pea","Nut"},.82
v.balls=Combat.new(v.choices,{0,math.pi}).balls
v.shots={{id=11,owner=1,x=40,y=90,vx=-180,vy=0,born=.8}}
v.events={{id=11,t=.8,kind="fire",seat=1,x=40,y=90,nx=-1,ny=0}}
view.display(v)
render()
local _,turned=live("Pea")
local _,late=live("PeaSkin")
assert(turned.PrimaryPart.CFrame.r[1]>.999 and math.abs(late.CFrame.X-Combat.toWorld(v.field,40,90))<1e-6)
view.display({phase="garden"})
v.balls,v.shots,v.events=nil,nil,nil
print("PASS: a delayed release does not turn the shooter back or move the pea across its head")
v.phase="observe"
v.seat=nil
v.choices={"Double","Pea"}
view.observe(v)
render()
assert(camera.CameraType=="follow" and live("Double")==1 and live("Pea")==1)
clock=clock+.6
render()
assert(live("DuelCourt_3")==0)
for seat=1,2 do
    local other=3-seat
    local duel={seat=seat,field=v.field,actors={{kind="Double"},{kind="Double"}},root=object("Test")}
    local function projectile(first,owner)
        local x,z=first<5 and -.6 or .8,first<5 and .8 or .6
        return {{id=first,t=1,kind="fire",seat=owner,nx=x,ny=z},
            {id=first+1,t=1,kind="hit",seat=3-owner,x=100,y=90,amount=7,nx=x,ny=z}}
    end
    local before=plays
    effects.receive(duel,projectile(1,other),1,true,1)
    assert(plays==before and not duel.cueTime)
    assert(not duel.actors[other].sways and not duel.actors[seat].sways)
    assert(duel.actors[other].fire==1 and duel.actors[seat].hit==1 and #duel.bursts==1)
    effects.receive(duel,projectile(3,seat),1,true,1)
    assert(plays==before+2 and duel.cueTime.fire and duel.cueTime.hit)
    assert(#duel.actors[seat].sways==1 and #duel.actors[other].sways==1)
    effects.receive(duel,projectile(5,other),1.16,true,1)
    assert(plays==before+2)
    effects.receive(duel,projectile(7,seat),1.16,true,1)
    effects.receive(duel,projectile(7,seat),1.26,true,1)
    assert(plays==before+4)
    effects.receive(duel,projectile(9,seat),1.28,false,1)
    assert(plays==before+4)
    -- Only the local shots have a sway, even after a duplicate and a spectator snapshot.
    for _,actor in ipairs(duel.actors) do
        local kicks=actor.sways
        assert(#kicks==2 and not actor.impact)
        assert(math.abs(kicks[1].x+.6)<.0001 and math.abs(kicks[1].z-.8)<.0001)
        assert(math.abs(kicks[2].x-.8)<.0001 and math.abs(kicks[2].z-.6)<.0001)
    end
end
print("PASS: shooter-only sway for retargeted double shots, no duplicate or bullet displacement")
-- Both shooters may trigger together. Replay the real event history at 30 Hz
-- for either seat and for a spectator, including duplicate snapshots.
do
    local sim=Combat.new({"Pea","Pea"},{0,math.pi})
    sim.balls[1].x,sim.balls[2].x=32,Combat.width-32 -- keep impacts outside this fire-only window
    for _,b in ipairs(sim.balls) do
        b.hits,b.vx,b.vy=5,0,0
    end
    local scenes={}
    for seat=0,2 do
        scenes[seat]={seat=seat,field=v.field,actors={{kind="Pea"},{kind="Pea"}},root=object("Test")}
    end
    local cues={[0]=0,0,0}
    for frame=1,20 do
        Combat.step(sim,1/60)
        Combat.step(sim,1/60)
        for seat=0,2 do
            local scene=scenes[seat]
            local before=plays
            for duplicate=1,2 do
                effects.receive(scene,sim.events,2+sim.time,seat~=0,sim.time)
            end
            cues[seat]=cues[seat]+plays-before
            for i,actor in ipairs(scene.actors) do
                assert(actor.volley and actor.volleyYaw)
                assert((i==seat)==(actor.sways~=nil))
            end
        end
    end
    assert(cues[0]==0 and cues[1]==5 and cues[2]==5,"volley audio leaked or repeated")
    print("PASS: simultaneous volleys, five local fire cues per seat, silent spectators and no duplicate firing")
end
for _,sign in ipairs({-1,1}) do
    local duel={seat=1,field=v.field,actors={{kind="Double"},{kind="Pea"}},root=object("Test")}
    local event={id=1,kind="hit",seat=1,t=1,x=121,y=90,nx=sign,ny=0,amount=7}
    local before=plays
    effects.receive(duel,{event},1,true,1)
    effects.receive(duel,{event},1,true,1)
    assert(#duel.bursts==1)
    local b=duel.bursts[1]
    effects.draw(duel,1.022)
    local spray=b.spray
    assert(b.pop.Size.Z<.75*b.pop.Size.X and b.pop.Size.Z>.6*b.pop.Size.X and spray.particles[1].p.Transparency==1 and b.label.TextTransparency<.3)
    assert(spray.glint.Transparency>.5 and spray.glint.Transparency<.7 and spray.particles[1].lobe and spray.particles[2].lobe)
    effects.draw(duel,1.055)
    assert(spray.particles[1].lobe.Transparency<1 and spray.particles[7].p.Transparency==1 and b.label.TextTransparency==0)
    effects.draw(duel,1.091)
    assert(spray.particles[5].p.Transparency<1 and b.label.TextTransparency==0 and spray.glint.Transparency==1)
    for _,drop in ipairs(spray.particles) do
        local p=drop.p
        assert((p.CFrame.X-b.center.X)*sign<0 and p.Transparency<1 and p.Size.Z/p.Size.X<1.5)
    end
    effects.draw(duel,1.16)
    assert(spray.particles[1].lobe.Size.X<spray.particles[1].p.Size.X and spray.particles[1].p.Transparency<1 and b.label.TextTransparency==0)
    event.id,event.t=2,1.16
    effects.receive(duel,{event},1.16,true,1.16)
    effects.draw(duel,1.25)
    assert(b.spray and duel.bursts[2].spray and plays==before)
    effects.draw(duel,1.54)
    assert(not b.spray and spray.folder.dead and plays==before)
    effects.draw(duel,1.71)
    assert(#duel.bursts==0)
end
print("PASS: reverse spray, rounded lobes before beads, independent double hits, silent enemy, cleanup")
print("PASS: both seats mute opponent fire and hits, keep visuals, simultaneous own fire, double shots and spectator silence")
local test={field=v.field,actors={{kind="Nut"},{kind="Nut"}},root=object("Test"),bursts={}}
local pair={{id=1,t=2,kind="bounce",seat=1,x=12,y=90,force=.9},
    {id=2,t=2,kind="contact",seat=0,x=22,y=90,nx=1,ny=0,force=.88}}
effects.receive(test,pair,2,true,2)
assert(live("Cue_clash")==1 and live("Cue_wallNut")==0)
effects.receive(test,{{id=3,t=2.3,kind="bounce",seat=1,x=12,y=90,force=.9}},2.3,true,2.3)
assert(live("Cue_wallNut")==1)
test.actors[1].kind,test.actors[2].kind="Pea","Double"
pair[1].id,pair[2].id,pair[1].t,pair[2].t=4,5,3,3
effects.receive(test,pair,3,true,3)
assert(live("Cue_leaf")==1 and live("Cue_wallNut")==1)
print("PASS: strongest contact overrides wall sound, shell and leaf selection")
print("PASS: camera and actor lifecycle, launch direction, interpolation, animated mouth, emission origin, projected shadows, hit light, hit deduplication, damage states, rematch, observer cleanup")
for _,id in ipairs({"fire","hit","leaf","nut","clash","brushPea","wallPea","brushDouble","wallDouble","brushNut","wallNut","freeze","burn","blueBurn","thunder","peaTick","roll"}) do
    local s=servicesAudio.play(test,id,10+plays,1,1)
    assert(s.SoundId=="rbxasset://sounds/PlantDuelV41/"..id..".wav")
end
print("PASS: all match cues use dedicated WAVs")
do
    local field={x=0,y=0,z=0,scale=Combat.studsPerUnit}
    for _,id in ipairs({"ice","blast"}) do
        local cue=id=="ice" and "droneIce" or "droneBlast"
        local scene={seat=1,field=field,root=object("DroneMix"),actors={{kind="Double"},{kind="Pea"}}}
        local level={}
        for i=1,4 do
            local landing={id=i,t=i,kind="landing",seat=1,drone=id,drop=i,nx=1,ny=0,x=135,y=80,direct=i==1,missed=i==3}
            local before=live("Cue_"..cue)
            effects.receive(scene,{landing},i,i~=4,i)
            effects.receive(scene,{landing},i,i~=4,i)
            local count,sound=live("Cue_"..cue)
            assert(count==before+(i==4 and 0 or 1))
            assert(sound.SoundId=="rbxasset://sounds/PlantDuelV105/"..cue..".wav" and sound.PlaybackSpeed==1)
            level[i]=sound.Volume
        end
        assert(level[1]>level[2] and level[2]>level[3] and level[3]>0)
        local first=id=="ice" and "freeze" or "blueBurn"
        local _,old=live("Cue_"..first)
        local same=assert(servicesAudio.play(scene,first,6,.96,1,"hit"))
        servicesAudio.droneLead(scene,id,6)
        local _,lead=live("Cue_"..first)
        assert(lead~=old and lead.Volume>same.Volume)
    end
    print("PASS V105 sampled reports, no double playback, direct > splash > miss, louder leads and silent spectators")
end
for id,element in pairs({freeze="ice",burn="flame",blueBurn="blue"}) do
    local scene={seat=1,field=v.field,root=object("DoubleMix"),actors={{kind="Double"},{kind="Pea"}}}
    local function strike(i,t,index,boosted)
        effects.receive(scene,{{id=i,kind="hit",seat=2,t=t,x=100,y=80,amount=8,
            element=element,boosted=boosted,doubleIndex=index,nx=1,ny=0}},t,true,t)
    end
    local count,taps=live("Cue_"..id),live("Cue_peaTick")
    strike(1,1,1,false)
    strike(2,1+8/60,2,true)
    local n,first=live("Cue_"..id)
    local k,tick=live("Cue_peaTick")
    assert(n==count+1 and k==taps+1 and first.PlaybackSpeed==1 and tick.PlaybackSpeed==1)
    strike(3,2,2,false)
    local m,solo=live("Cue_"..id)
    assert(m==count+2 and solo.Volume==first.Volume and solo.PlaybackSpeed==1)
    local normal=assert(servicesAudio.play(scene,"hit",2+8/60,1,1,"hit"))
    assert(math.abs(normal.Volume-1.38*.76)<1e-5)
    scene.seat=2
    strike(4,3,1,false)
    strike(5,3+8/60,2,true)
    assert(live("Cue_"..id)==m and live("Cue_peaTick")==k)
end
print("PASS: single native-speed take, short follow-up tick, full solo, muted opponent")
-- Exercise real bounce forces at both seats on all four walls, including
-- approaches far below the old cutoff. No new server-side events required.
do
    local count=0
    for _,kind in ipairs({"Pea","Double","Nut"}) do
        for seat=1,2 do
            for wall=1,4 do
                local graze
                for _,ratio in ipairs({.08,1}) do
                    local sim=Combat.new({kind,kind},{0,math.pi})
                    local b=sim.balls[seat]
                    local speed=kind=="Nut" and Combat.meleeSpeed or Combat.speed
                    local sign=wall%2==0 and 1 or -1
                    local normal,tangent=sign*speed*ratio,speed*math.sqrt(1-ratio^2)
                    local edge=Combat.radius+.012
                    if wall<3 then
                        b.x,b.vx,b.vy=sign>0 and Combat.width-edge or edge,normal,tangent
                    else
                        b.y,b.vx,b.vy=sign>0 and Combat.height-edge or edge,tangent,normal
                    end
                    Combat.step(sim,1/60)
                    assert(#sim.events==1 and sim.events[1].kind=="bounce")
                    local scene={root=object("Court"),seat=seat,actors={{kind=kind},{kind=kind}}}
                    local before=plays
                    effects.receive(scene,sim.events,2,true,sim.time)
                    effects.receive(scene,sim.events,2.3,true,sim.time)
                    assert(plays==before+1,"missing or repeated wall")
                    local _,sound=live("Cue_"..(ratio==1 and "wall" or "brush")..kind)
                    assert(sound and sound.Parent==scene.root and sound.Volume>0)
                    if ratio==1 then assert(sound.Volume>graze,"heavy impact too quiet")
                    else graze=sound.Volume end
                    local spectator={root=object("Observer"),actors={{kind=kind},{kind=kind}}}
                    effects.receive(spectator,sim.events,2,false,sim.time)
                    assert(plays==before+1 and spectator.actors[seat].impact,"spectator sound or missing bend")
                    count=count+1
                end
            end
        end
    end
    assert(count==48)
    print("PASS: 48 real wall hits, all plants, both seats, four directions, skim, heavy and spectator silence")
    local scene={root=object("Corner"),seat=1,actors={{kind="Double"},{kind="Double"}}}
    local function wall(id,seat,at,force)
        return {id=id,seat=seat,t=at,kind="bounce",nx=1,ny=0,force=force}
    end
    local before=plays
    effects.receive(scene,{wall(1,1,1,.72),wall(2,2,1,.72)},1,true,1)
    assert(plays==before+2,"one plant muted the other")
    local _,first=live("Cue_wallDouble")
    effects.receive(scene,{wall(3,1,1.03,.19)},1.03,true,1.03)
    assert(plays==before+2,"corner chatter")
    effects.receive(scene,{wall(4,1,1.45,.72)},1.45,true,1.45)
    local _,nextCue=live("Cue_wallDouble")
    assert(plays==before+3 and first.PlaybackSpeed~=nextCue.PlaybackSpeed)
    scene.cueTime.hit=1.92
    effects.receive(scene,{wall(5,1,1.94,.72)},1.94,true,1.94)
    local _,ducked=live("Cue_wallDouble")
    assert(plays==before+4 and ducked.Volume<nextCue.Volume and ducked.Volume>.1)
    print("PASS: paired wall hits, isolated corner cooldown, pitch variation and quieter rebound after a hit")
end
-- The entire rosette translates with the displayed position, even when
-- the player changes heading, pauses or bounces back the way they came.
for _,fps in ipairs({30,60,120}) do
    for seat,kind in ipairs({"Pea","Double"}) do
        local base=object("Base")
        local u={kind=kind,groups={Base=base},speed=.75}
        motion.bind(u,seat)
        local pos,dt=vec(0,1.055,0),1/fps
        local initial=angles(0,seat==2 and math.pi or 0,0)
        for i=0,2*fps do
            local t=i*dt
            u.facing=8*t
            local d=Combat.speed*Combat.studsPerUnit*dt
            if t<.61 then pos=pos+vec(d,0,0)
            elseif t<1.03 then pos=pos-vec(d,0,0)
            elseif t>1.36 then pos=pos+vec(0,0,d) end
            motion.travel(u,pos,t,dt)
            motion.rosette(u,pos)
            assert(base.cf.X==pos.X and base.cf.Y==pos.Y and base.cf.Z==pos.Z)
            for j=1,9 do assert(math.abs(initial.r[j]-base.cf.r[j])<1e-6) end
        end
        assert(not u.rig.roll,"shooter inherited rolling motion")
    end
end
print("PASS: constant leaf pose through stops, reversals and aim changes at 30, 60 and 120 Hz")
-- The server can remove a pea in the very tick in which it was launched.
-- Exercise the real combat event stream, with and without a prior render.
do
    local arena=Combat.new({"Pea","Pea"},{0,math.pi})
    local a,b=arena.balls[1],arena.balls[2]
    a.x,b.x,a.vx,a.vy,b.vx,b.vy,a.nextShot=100,122.5,0,0,0,0,0
    Combat.step(arena,1/60)
    assert(#arena.shots==0 and #arena.events==2 and b.hp==288)
    local fire,hit=arena.events[1],arena.events[2]
    assert(fire.kind=="fire" and hit.kind=="hit" and fire.shotId and fire.shotId==hit.shotId)
    for _,seat in ipairs({1,2,0}) do
        local seen=plays
        local duel={seat=seat,field=v.field,actors={{kind="Pea"},{kind="Pea"}},root=object("Test"),shots={}}
        effects.receive(duel,arena.events,9,seat~=0,arena.time)
        effects.receive(duel,arena.events,9,seat~=0,arena.time)
        assert(#duel.bridges==1 and #duel.bursts==0)
        effects.draw(duel,9)
        effects.draw(duel,9.036)
        assert(#duel.bridges==1 and #duel.bursts==0)
        assert(not duel.actors[2].receivedHit,"defender feedback before impact")
        effects.draw(duel,9.08)
        assert(duel.actors[2].receivedHit==(seat==2),"defender flash viewer")
        assert((duel.bursts[1].label.TextColor3.Y<200)==(seat==2),"defender damage number")
        assert(#duel.bridges==0 and #duel.bursts==1 and b.hp==288)
        assert(plays==seen+(seat==1 and 2 or 0))
        effects.draw(duel,9.8)
        assert(#duel.bursts==0)
    end
    local duel={seat=2,field=v.field,actors={{kind="Pea"},{kind="Pea"}},root=object("Test"),shots={}}
    duel.shots[fire.shotId]={drawn=true}
    effects.receive(duel,arena.events,11,true,arena.time)
    assert(duel.bridges==nil and #duel.bursts==1)
end
print("PASS: same-tick damage, one short flight, no replay, enemy and observer silence")
-- Replay the actual 60 Hz simulation with a packet on either half of a
-- 30 Hz snapshot interval. Use the rendered root, never the server position.
do
    local seats={}
    local pose=effects.pose
    effects.pose=function(u,...)
        seats[u.root.Name=="Seat1" and 1 or 2]=u
        return pose(u,...)
    end
    local generation=100
    local function begin(one,two)
        generation=generation+1
        local b=Combat.new({one,two},{0,math.pi})
        if one=="Nut" then b.balls[1].orbs={} end -- ordinary collision fixture
        local packet={phase="fight",generation=generation,seat=1,balls=b.balls,
            events=b.events,shots=b.shots,field={id=3,x=0,y=4,z=0,scale=Combat.studsPerUnit}}
        clock=generation*10
        local function update()
            packet.time=b.time
            view.display(packet)
        end
        return b,update
    end
    for _,kind in ipairs({"Pea","Double","Nut"}) do
        local b,send=begin(kind,"Double")
        send()
        render()
        local u=seats[1]
        local aim={X=u.now.X,Y=u.now.Z+10}
        view.aim(aim,true)
        for i=1,43 do
            clock=clock+1/60
            Combat.step(b,1/60)
            if i%2==0 then send() end
            render()
            local expected=math.atan2(aim.Y-u.now.Z,aim.X-u.now.X)
            assert(math.abs(u.facing-expected)<.0001 and u.facing==view.direction(),"held aim drift")
        end
        assert(u.rig.blades and #u.rig.blades==2,"no grass interaction")
        view.release()
        local released=u.facing
        for i=1,5 do
            clock=clock+1/60
            Combat.step(b,1/60)
            send()
            render()
            assert(u.facing==released,"release changed direction")
        end
    end
    print("PASS: held point tracks all three moving plants on the next render, release locks angle")
    -- Holding a world point and releasing it is independent of the display
    -- rate, a burst animation, or a new opponent position in a snapshot.
    for _,hz in ipairs({30,60,120}) do
        local b,send=begin("Pea","Double")
        local step,locked=0,nil
        send()
        render()
        assert(view.aim({X=4,Y=1.86},true))
        for f=1,hz*4 do
            clock=clock+1/hz
            while step+1<=f*60/hz do
                step=step+1
                if step==83 then b.balls[1].hits=5 end
                Combat.step(b,1/60)
                if step%2==0 then send() end
            end
            render()
            if step>=56 and not locked then
                view.release()
                locked=assert(view.direction())
            end
            if locked then assert(view.direction()==locked,"release drift at "..hz.." Hz, step "..step) end
        end
        assert(math.abs(view.aim({X=-12,Y=-5},true,nil,true)-locked)>.01,"new aim ignored")
        view.release()
    end
    print("PASS: released direction stable through moving snapshots and volley at 30/60/120 Hz, new aim accepted")
    -- The automatic burst must still follow its own five firing directions.
    for _,fps in ipairs({30,60,120}) do
        local b,send=begin("Pea","Double")
        local a,other=b.balls[1],b.balls[2]
        a.x,a.y,a.vx,a.hits=55,60,0,5
        other.x,other.y,other.vx=180,130,0
        local expected=math.atan2(70,125)
        local start=clock
        send()
        render()
        view.aim({X=seats[1].now.X+9,Y=seats[1].now.Z},true)
        local frame=0
        for n=1,math.floor(fps*.74) do
            clock=start+n/fps
            while frame+1<=n*60/fps do
                frame=frame+1
                Combat.step(b,1/60)
                if frame%2==0 then send() end
            end
            render()
            if frame>=2 and frame<=34 then
                assert(math.abs(seats[1].facing-expected)<.001,"muzzle drifted between peas")
                assert(math.abs(view.direction())<.00001,"auto aim took the pointer")
            end
        end
        assert(not seats[1].volleyYaw and math.abs(seats[1].facing-view.direction())<.001,"muzzle did not settle after fifth pea")
    end
    -- Trigger only the separate active ability, without touching the passive.
    for _,fps in ipairs({30,60,120}) do
        local b,send=begin("Pea","Double")
        local a,other=b.balls[1],b.balls[2]
        a.x,a.y,a.vx,a.manual=55,60,0,true
        other.x,other.y,other.vx=180,130,0
        other.nextShot=math.huge
        for i=1,4 do a.sprouts[i]={id=i,x=10+i*21,y=50} end
        b.shotId=4
        assert(Combat.special(b,1,0))
        local expected=math.atan2(70,125)
        local start=clock
        send()
        render()
        -- The first wave now connects before the finisher. Translate the mock
        -- ray with the camera as the engine does during those impact kicks.
        local base,ray=camera.CFrame,camera.ViewportPointToRay
        camera.ViewportPointToRay=function(self,x,y)
            return ray(self,x+self.CFrame.X-base.X,y+self.CFrame.Z-base.Z)
        end
        view.aim({X=seats[1].now.X+9,Y=seats[1].now.Z},true)
        local frame=0
        for n=1,math.floor(fps*1.79) do
            clock=start+n/fps
            while frame+1<=n*60/fps do
                frame=frame+1
                Combat.step(b,1/60)
                if frame%2==0 then send() end
            end
            render()
            if frame>=2 and frame<88 then
                assert(math.abs(seats[1].facing)<.001,"seedling hijacked parent aim")
                assert(math.abs(view.direction())<.00001,"auto aim took the pointer")
                if frame>22 then assert(live("SquadPea")==4 and live("SeedLeaf")==8) end
                if frame==80 then
                    assert(squad.focus(seats[1],clock)>.25 and live("SproutLink")==4 and live("SquadFocus")==1)
                end
            elseif frame==88 then
                assert(math.abs(seats[1].facing-expected)<.001 and live("PeaHeart")==1,"gold muzzle or heart missing")
                local _,heart=live("PeaHeart")
                local coils=0
                for _,p in ipairs(objects) do
                    if p.Parent==heart.Parent and p.Name=="SolarCoil" then coils=coils+1 end
                end
                assert(live("CannonWave")==12 and live("CannonEcho")==10 and coils==8,"cannon rings or gold spiral missing")
            end
        end
        assert(live("SquadPea")==0 and live("PeaCharge")==0 and live("SquadCannon")==0,"seedlings not retired")
        camera.ViewportPointToRay=ray
        assert(not seats[1].volleyYaw and math.abs(seats[1].facing-view.direction())<.001,"muzzle did not settle after gold pea")
    end
    do
        local b,send=begin("Pea","Double")
        b.balls[1].hits=5
        Combat.step(b,1/60)
        send()
        render()
        local u=seats[1]
        view.release()
        view.aim({X=u.now.X-8,Y=u.now.Z},true)
        clock=clock+.016
        render()
        assert(math.abs(math.abs(u.facing)-math.pi)<.001 and not u.volleyYaw,"late shot locked input")
    end
    print("PASS: four seedlings, untouched parent aim and gold finish at 30/60/120 Hz, immediate manual turn and cleanup")
    do
        local b,send=begin("Nut","Pea")
        send()
        render()
        local u=seats[1]
        assert(view.preview(true) and u.primed)
        view.aim({X=u.now.X-100,Y=u.now.Z})
        local locked,auto=view.bowlDirection()
        assert(auto and math.abs(locked)<.001 and math.abs(view.direction())>3.14)
        view.flip()
        local same,stillAuto=view.bowlDirection()
        assert(stillAuto and math.abs(same-locked)<.0001,"flip reversed auto preview")
        local opponent=seats[2]
        local original=opponent.now
        opponent.now=vec(u.now.X,u.now.Y,u.now.Z+6)
        assert(math.abs(view.bowlDirection()-math.pi/2)<.0001,"moving target lost")
        opponent.now=original
        view.bowlTarget({X=u.now.X,Y=u.now.Z+120})
        local manual,manualAuto=view.bowlDirection()
        assert(not manualAuto and math.abs(manual-math.pi/2)<.0001)
        view.flip()
        assert(math.abs(view.bowlDirection()-manual)<.0001,"flip reversed manual preview")
        -- A straight return must not cover the outbound strip. Locate
        -- the tinted strips by their exact width, independent of arrow count.
        view.aim({X=u.now.X,Y=u.now.Z+120})
        render()
        local tracks={}
        for _,part in ipairs(objects) do
            if part.Name=="RollGuide" and part.Transparency<1 and part.Size.Z==.24 then
                tracks[#tracks+1]=part.CFrame.X
            end
        end
        assert(#tracks==2 and math.abs(tracks[1]-tracks[2])>.56,"straight bank concealed outbound line")
        local function sweep(rate)
            view.release()
            view.setSensitivity(rate)
            view.aim({X=u.now.X+150,Y=u.now.Z},true)
            view.aim({X=u.now.X,Y=u.now.Z+120},true)
            clock=clock+1/60
            render()
            return view.direction()
        end
        local slow=sweep(.5)
        assert(live("RollGuide")>3 and b.balls[1].charges==2)
        local fast=sweep(2)
        assert(slow>0 and fast>slow*3.99,"sensitivity did not affect turn rate")
        view.release()
        local guarding=view.direction()
        view.stick(-100,0)
        for i=1,6 do clock=clock+1/60 render() end
        assert(math.abs(view.bowlDirection())>3.14,"button drift")
        assert(math.abs(view.direction()-guarding)<.001,"bank changed defending face")
        view.stick(0,0)
        local _,reset=view.bowlDirection()
        assert(reset,"stick release did not re-lock")
        view.setSensitivity(1)
        view.preview(false)
        view.release()
        assert(not u.primed and live("BowlPreview")==0 and live("RollGuide")==0)
        print("PASS: off-court aim, live lock, independent flip and bank, wide lines and local-only preview")
    end
    do
        local b,send=begin("Nut","Pea")
        local a,d=b.balls[1],b.balls[2]
        d.vx,d.nextShot=0,math.huge
        send()
        render()
        local u=seats[1]
        view.aim({X=u.now.X+6,Y=u.now.Z},true)
        assert(math.abs(view.flip())>3.14)
        render()
        assert(math.abs(u.facing)>3.14 and a.vx>0,"held aim cancelled shell flip")
        view.release()
        assert(math.abs(view.flip())<.001)
        assert(Combat.bowl(b,1,view.direction()))
        local spin,hit=false,false
        for i=1,80 do
            clock=generation*10+i/60
            Combat.step(b,1/60)
            if i%2==0 then send() end
            render()
            if u.rig.spin and u.rig.spin.r[5]<-.4 then spin=true end
            if view.health(2)==280 then hit=true end
        end
        assert(spin and hit and not u.rig.spin and d.hp==280)
        assert(u.guard[1].part.Transparency<1 and u.model.PrimaryPart.CFrame.X==u.now.X)
        print("PASS: held flip, full tumble, depleted contact label, 20 damage, settled pose and stable root")
    end
    do
        local b,send=begin("Nut","Pea")
        local a,d=b.balls[1],b.balls[2]
        a.orbs={"thunder","flame","ice"}
        a.vx,d.vx,d.nextShot=0,0,math.huge
        send()
        render()
        assert(live("BlueSeal")==1 and live("Orb_thunder")==0)
        local function frames(n)
            for i=1,n do
                clock=clock+1/60
                Combat.step(b,1/60)
                if i%2==0 then send() end
                render()
            end
        end
        frames(66)
        assert(live("BlueSeal")==0 and live("OrbTrail")>=20)
        local shocked=false
        for n=1,3 do
            assert(live("Orb_ice")+live("Orb_flame")+live("Orb_thunder")==4-n)
            a.x,d.x=50,68
            frames(8)
            local e=b.events[#b.events]
            local cue=({flame="burn",ice="freeze",thunder="thunder"})[e.element]
            assert(e.kind=="shell" and live("Orb_"..e.element)==0 and live("Cue_"..cue)>0)
            if e.element=="thunder" then
                assert(view.stunned(2) and live("Paralysis")==1)
                shocked=true
            end
            d.x=115
            frames(6)
        end
        assert(live("OrbTrail")==0 and view.health(2)==225 and shocked)
        frames(126)
        assert(not view.stunned(2) and live("Paralysis")==0)
        print("PASS: seal, trio, trail, synchronized contact cues, depletion and recovery")
    end
    local hard,soft
    local gap=(2*Combat.radius+Combat.nut.reach)*Combat.studsPerUnit
    local distance=Combat.startPosition(2)-Combat.startPosition(1)
    local contactFrame=math.ceil((distance-20)*60/(Combat.meleeSpeed+Combat.speed))+2
    for _,offset in ipairs({0,1}) do
        for _,front in ipairs({true,false}) do
            local b,send=begin("Nut","Pea")
            b.balls[1].aim=front and 0 or math.pi
            b.balls[2].nextShot=math.huge -- isolate the body cue from a preceding guard
            local before=plays
            send()
            render()
            local previous=seats[1].now
            for j=1,66 do
                clock=generation*10+j/60
                Combat.step(b,1/60)
                if j%2==offset then send() end
                render()
                local a,d=seats[1],seats[2]
                if j<contactFrame then
                    assert(not a.impact and before==plays and view.health(2)==300,"early body feedback")
                elseif j==contactFrame then
                    assert(math.abs(d.now.X-a.now.X-gap)<.0001 and a.now.X-previous.X>.08,"cut across contact")
                    assert(a.impact==clock and d.hit==clock and plays==before+1,"contact mismatch")
                    assert(view.health(2)==280,"early or late shell damage")
                    local _,cue=live("Cue_nut")
                    if front then hard=cue else soft=cue end
                else
                    local dx,dz=a.now.X-previous.X,a.now.Z-previous.Z
                    assert(dx<0 and math.abs(dz)<.0001 and math.abs(math.sqrt(dx*dx+dz*dz)-Combat.meleeSpeed*Combat.studsPerUnit/60)<.0001,"post-contact speed")
                end
                previous=a.now
            end
        end
    end
    assert(hard.PlaybackSpeed<soft.PlaybackSpeed and hard.Volume>soft.Volume,"shell accent")
    print("PASS: contact, shell damage and material cue on the 20-unit contact frame, front and glance differentiated")
    -- Deliver the very same simulation with alternating delays, then
    -- coalesce two snapshots on one frame. The plants must not stutter.
    for _,pattern in ipairs({{0,1},{1,0,0,2,0}}) do
        local b,send=begin("Nut","Pea")
        send()
        render()
        local packets={}
        local last=seats[1].now.X
        local hit=false
        for i=1,73 do
            clock=generation*10+i/60
            Combat.step(b,1/60)
            if i%2==0 then
                local frame=i+pattern[1+(i/2-1)%#pattern]
                local v={phase="fight",time=b.time,seat=1,generation=generation,shots={},events={},balls={},
                    field={id=3,x=0,y=4,z=0,scale=Combat.studsPerUnit}}
                for seat,ball in ipairs(b.balls) do
                    v.balls[seat]={}
                    for key,value in pairs(ball) do v.balls[seat][key]=value end
                end
                for j,e in ipairs(b.events) do v.events[j]=e end
                packets[frame]=packets[frame] or {}
                table.insert(packets[frame],v)
            end
            for _,v in ipairs(packets[i] or {}) do view.display(v) end
            render()
            local a,d=seats[1],seats[2]
            if i>=12 and i<=48 then
                assert(math.abs(a.now.X-last-Combat.meleeSpeed*Combat.studsPerUnit/60)<.0001,"packet jitter changed visual speed")
            end
            if not hit and a.impact then
                assert(math.abs(d.now.X-a.now.X-gap)<.0001,"batched snapshot skipped turn")
                hit=true
            end
            last=a.now.X
        end
        assert(hit)
    end
    print("PASS: uniform travel for 37 frames under alternating and coalesced arrivals, intact contact")
    -- A wall, shell and second wall can all occur in a single physics tick.
    do
        local b,send=begin("Nut","Pea")
        local a,d=b.balls[1],b.balls[2]
        a.x,d.x,d.vx=Combat.width-25.05,Combat.width-8.4,Combat.speed
        local before=plays
        send()
        render()
        for j=1,7 do
            clock=generation*10+j/60
            Combat.step(b,1/60)
            if j%2==1 then send() end
            render()
            assert(seats[2].now.X<=(Combat.width/2-Combat.radius)*Combat.studsPerUnit+.0001,"left court at wall")
            if j==3 then
                assert(math.abs(seats[2].now.X-seats[1].now.X-gap)<.0001,"wall compressed pair")
                assert(seats[2].force==seats[1].force and seats[2].force>1,"wall overrode contact")
            end
        end
        assert(plays==before+1 and view.health(2)==280,"double wall sound or damage")
        print("PASS: same-tick wall and body collision retains one strong impact")
    end
    -- A wall turn happens within a physics tick. Interpolation should
    -- reach the boundary and produce just one sound even on repeat receipt.
    for _,sign in ipairs({-1,1}) do
        local b,send=begin("Nut","Double")
        local a=b.balls[1]
        a.x=sign==1 and Combat.width-Combat.radius-.8 or Combat.radius+.8
        a.vx=75*sign
        send()
        render()
        local count=plays
        for j=1,6 do
            clock=generation*10+j/60
            Combat.step(b,1/60)
            if j%2==0 then send() send() end
            render()
            if j==3 then
                assert(math.abs(seats[1].now.X-sign*(Combat.width/2-Combat.radius)*Combat.studsPerUnit)<.0001 and plays==count+1,"wall missed")
            end
        end
        assert(plays==count+1,"wall replayed")
    end
    print("PASS: both wall crossings unfold to the actual boundary once")
    for _,fps in ipairs({30,60,120}) do
        local farthest=0
        for _,offset in ipairs({0,1}) do
            for _,near in ipairs({false,true}) do
                local b,send=begin("Pea","Double")
                if near then
                    b.balls[1].x=70
                    b.balls[2].x=70+2*.8*Combat.speed+22.5
                end
                send()
                render()
                -- The mock lip has a constant world frame, skip only that
                -- correction here; Studio separately exercises the real lip.
                seats[1].muzzle=nil
                local before,priorImpacts=plays,live("Impact")
                local previous,point
                local sim=0
                for j=1,fps*1.08 do
                    clock=generation*10+j/fps
                    while (sim+1)/60<=j/fps+.00001 do
                        Combat.step(b,1/60)
                        sim=sim+1
                        if sim%2==offset then
                            send()
                            for _,e in ipairs(b.events) do
                                if e.kind=="hit" then point=(e.x-Combat.width/2)*Combat.studsPerUnit end
                            end
                        end
                    end
                    render()
                    if seats[2].hit then
                        assert(previous and point and view.health(2)==308 and seats[2].flash,"late HUD or flash")
                        assert(plays==before+2 and live("Impact")==priorImpacts+1 and live("PeaSkin")==0,"hit replayed")
                        local gap=math.abs(previous-point)
                        if not near then
                            assert(gap<=Combat.shotSpeed*Combat.studsPerUnit/fps+.0001,"skipped last flight")
                            farthest=math.max(farthest,gap)
                        end
                        break
                    else
                        assert(view.health(2)==320 and seats[2].life==1,"early HP")
                    end
                    local _,pellet=live("PeaSkin")
                    if pellet then previous=pellet.CFrame.X end
                end
                assert(seats[2].hit,"no visible impact")
            end
        end
        print(string.format("PASS: %d fps final travel %.3f stud, ordinary and point-blank HP, flash and cue aligned",fps,farthest))
    end
    -- Batched double impact: a visible pea lands while the short second
    -- shot is still in flight. Keep each HP change on its own frame.
    do
        local b,send=begin("Double","Pea")
        local packet={generation=generation,field={id=3,x=0,y=4,z=0,scale=Combat.studsPerUnit},
            phase="fight",seat=1,balls=b.balls,time=1,shots={{id=3,owner=1,x=146,y=90,vx=180,vy=0,born=.82,pair={element="flame"},doubleIndex=1}}}
        b.balls[1].x,b.balls[2].x,b.balls[2].hp=136,163,21.5
        view.display(packet)
        render()
        packet.time,packet.phase,packet.result,packet.shots=1.03,"result",1,{}
        packet.events={
            {id=7,shotId=3,t=1.02,kind="hit",seat=2,x=151,y=90,nx=1,ny=0,amount=16,element="flame",doubleIndex=1},
            {id=8,shotId=4,t=1.03,kind="fire",seat=1,x=148,y=90,nx=1,ny=0,element="flame",doubleIndex=2},
            {id=9,shotId=4,t=1.03,kind="hit",seat=2,x=151,y=90,nx=1,ny=0,amount=22,element="flame",doubleIndex=2,boosted=true}}
        b.balls[2].hp=0
        view.display(packet)
        view.display(packet)
        render()
        assert(view.health(2)==21.5 and not seats[1].finished,"overkill announced early")
        clock=clock+.035
        render()
        assert(view.health(2)==5.5 and not seats[1].finished,"first HP step")
        clock=clock+.035
        render()
        assert(view.health(2)==0 and seats[1].finished and live("ShortFlight")==0,"last HP step")
        print("PASS: overlapping flame pair updates 21.5, 5.5, 0 HP and celebrates after the last hit")
    end
    view.display({phase="garden"})
    effects.pose=pose
end
-- V42: verify the actual presenter, including blocked and duplicate inputs.
do
    for _,fps in ipairs({30,60,120}) do
        for _,kind in ipairs({"Nut","Pea","Double"}) do
            local u={kind=kind}
            feedback.press(u,3,1,0,1.45,.09)
            feedback.press(u,3.02,-1,0,.62,.02)
            local frame=0
            while feedback.sample(u,3+frame/fps)==1.45 do frame=frame+1 end
            assert(frame/fps>=.09 and frame/fps<=.09+1/fps and u.press.heading==0)
            assert(feedback.sample(u,3.4)==0 and not u.press)
        end
    end
    local u={kind="Double"}
    feedback.hit(u,{doubleIndex=2},1,0)
    assert(math.abs(u.press.release-1.015)<.00001)
    feedback.hit(u,{doubleIndex=2,boosted=true},2,0)
    assert(math.abs(u.press.release-2.035)<.00001)
    feedback.hit(u,{element="blue",boosted=true},3,0)
    assert(math.abs(u.press.release-3.053)<.00001)
    print("PASS: V42 peak hold and recovery at 30/60/120 fps, strongest hit wins, pair and blue accents")
end
do
    local function duel(seat)
        return {seat=seat,field=v.field,actors={{kind="Pea"},{kind="Nut"}},root=object("Test"),shots={}}
    end
    local attack,defend,observe=duel(1),duel(2),duel(nil)
    local pitch=0
    for n,index in ipairs({2,1,4,5,3}) do
        local at=n*.14
        local e={id=n,kind="hit",seat=2,t=at,x=130,y=90,nx=1,ny=0,amount=8,burst=index,
            volleyId=16,shotId=15+index,turns=n==5 and {{},{},{}} or nil,
            face="front",guard=n<=3 and 35-n*10 or 0,blocked=n<=3}
        local before=plays
        effects.receive(defend,{e},at,true,at)
        effects.receive(defend,{e},at,true,at)
        effects.receive(observe,{e},at,false,at)
        assert(plays==before+(n<=3 and 1 or 0) and not defend.reward and not observe.reward)
        assert(defend.actors[2].guardPulse.blocked==(n<=3) and not observe.punch)
        effects.receive(attack,{e},at,true,at)
        effects.receive(attack,{e},at,true,at)
        local _,hit=live("Cue_hit")
        assert(hit.PlaybackSpeed>pitch and #attack.bursts==n)
        pitch=hit.PlaybackSpeed
        if n>=3 then assert(attack.reward.text:find(n.." 连击")) end
        if n==4 then assert(attack.reward.text=="4 连击") end
    end
    assert(attack.reward.text=="5 连击 · 极限反弹！" and attack.bursts[5].level==4 and attack.bursts[5].spray.dry)
    assert(feedback.reward(attack,{volleyId=16,shotId=18,seat=2,burst=3},1)==nil)
    assert(feedback.reward(attack,{volleyId=31,shotId=31,seat=2,burst=1},1)==1)
    assert(feedback.reward(attack,{volleyId=16,shotId=16,seat=1,burst=1},1)==1)
    assert(feedback.reward(attack,{shotId=80,seat=2},1)==0)
    for i,text in ipairs({"反弹命中","精彩反弹","极限反弹！"}) do
        local turns={}
        for j=1,i do turns[j]={} end
        feedback.reward(attack,{seat=2,burst=1,turns=turns},i+2)
        assert(attack.reward.text==text)
    end
    feedback.reward(attack,{seat=2,banked=true},7)
    assert(attack.reward.text=="反弹命中")
    effects.draw(attack,8)
    assert(attack.juiceLoad==0 and #attack.bursts==0)
    print("PASS: V42 2/1/4/5/3 order, four versus five, rounds and seats, banks, three guard cues, spectator silence")
end
do
    local function endScene(result,timeout)
        local e={kind="hit",id=1,seat=2,nx=1,ny=0,element="blue"}
        local a={kind="Pea",hp=30,now=vec(0,0,0)}
        if result=="simultaneous" then a.hp=0 a.lastBlow={id=2,nx=-1,seat=1,bowling=true} end
        return {seat=1,result=result,timeout=timeout,root=object("Test"),bursts={},field=v.field,
            actors={a,{kind="Nut",hp=0,lastBlow=e,now=vec(1,0,0)}}}
    end
    for _,result in ipairs({"simultaneous",1}) do
        local s=endScene(result)
        local before=plays
        effects.finish(s,10)
        effects.finish(s,10.14)
        assert(s.actors[2].finishAt==10 and not s.exploded)
        if result=="simultaneous" then assert(s.actors[1].finishAt==10) end
        effects.finish(s,10.16)
        effects.finish(s,10.4)
        assert(plays==before+1 and #s.bursts==1 and s.bursts[1].level==5 and #s.bursts[1].spray.particles==30)
        effects.draw(s,11)
        assert(#s.bursts==0 and s.juiceLoad==0)
    end
    -- Inspect each finishing accent and dismiss it mid-animation.
    for _,source in ipairs({"blue","third","rolling"}) do
        local s=endScene(1)
        local last=s.actors[2].lastBlow
        if source=="third" then
            last.element,last.turns,last.burst=nil,{{},{},{}},3
        elseif source=="rolling" then
            last.element,last.bowling,last.kind=nil,true,"shell"
        end
        effects.finish(s,12)
        assert(s.finisher==last and s.actors[2].press.release==12.10)
        effects.finish(s,12.16)
        local fx=s.bursts[1].spray
        local color=fx.palette[1]
        assert(fx.dry and fx.folder.Name=="FinishSpray" and fx.level==5)
        if source=="blue" then assert(color.Z==239 and color.X<70)
        else assert(color.X==156 and color.Y==77) end
        s.root:Destroy()
    end
    print("PASS: V42 blue, third ricochet and rolling finish accents, 100 ms hold")
    local timeout=endScene(1,true)
    effects.finish(timeout,10)
    effects.finish(timeout,11)
    assert(not timeout.finisher and not timeout.exploded)
    print("PASS: V42 single and mutual KO, one explosion after hold, timeout bypass and cleanup")
end
do
    local s={seat=1,root=object("Test"),punch={},shake={}}
    assert(not feedback.configure(s,0,1) and not s.punch and not s.shake and feedback.vibration==0)
    services.UserInputService={TouchEnabled=true}
    env.Enum.KeyInterpolationMode={Linear=1}
    env.Enum.HapticEffectType={Custom=1}
    env.FloatCurveKey={new=function(t,value)return {t,value}end}
    local spawn=env.Instance.new
    env.Instance.new=function(name)
        local p=spawn(name)
        function p:Stop() self.stopped=true end
        function p:SetWaveformKeys(keys) self.wave=keys end
        return p
    end
    assert(feedback.configure(s,.5,.5))
    feedback.request(s,.6)
    feedback.request(s,1)
    local before=plays
    feedback.flush(s)
    local m=s.motor
    assert(plays==before+1 and m.wave[1][2]==.5 and m.wave[3][2]==0)
    feedback.configure(s,1,0)
    assert(m.stopped and m.dead and not s.motor and not s.rumble)
    env.Instance.new=spawn
    feedback.configure(s,.5,0)
    print("PASS: V42 simulated haptic capability, unsupported fallback, peak merge, stop and disposal")
end
do
    local s={seat=1,root=object("Test"),field=v.field,actors={{kind="Nut"},{kind="Nut"}}}
    local events={
        {id=1,t=3,x=112,y=80,seat=0,kind="contact",nx=1,ny=0,force=.86,bowling=true},
        {id=2,t=3,x=105,y=80,seat=1,kind="shell",nx=-1,ny=0,amount=15,face="front",guard=25,blocked=true,orbGain="ice",refund=3},
        {id=3,t=3,x=119,y=80,seat=2,kind="shell",nx=1,ny=0,amount=22.5,face="back",guard=25,blocked=true,bowling=true,orbGain="flame"}}
    local before=plays
    effects.receive(s,events,3,true,3)
    effects.receive(s,events,3,true,3)
    assert(#s.bursts==3 and s.bursts[1].level==1 and s.bursts[2].level==2 and s.bursts[3].level==3 and s.bursts[3].spray.dry and plays==before+2,"one guard and one shared shell")
    assert(s.reward.text:find("冰球 +1",1,true) and s.reward.text:find("冷却 −3秒",1,true) and s.actors[1].orbPulse.ice==3 and s.actors[1].guardPulse.side=="front")
    feedback.reward(s,{seat=1,orbFull=true,refund=3},3.1)
    assert(s.reward.text=="元素球已满  ·  冷却 −3秒" and s.reward.accent)
    feedback.reward(s,{seat=1,orbFull=true},3.2)
    assert(s.reward.text=="元素球已满" and not s.reward.accent)
    s.reward=nil
    feedback.reward(s,{seat=1,guard=15,blocked=true},3.3)
    assert(not s.reward)
    assert(s.actors[1].dx==-1 and s.actors[2].dx==1 and s.punch.strength>.18)
    assert(s.actors[1].press.heading~=s.actors[2].press.heading)
    feedback.configure(s,0,0)
    assert(not s.punch and not s.shake)
    feedback.configure(s,.5,0)
    effects.draw(s,4)
    assert(s.juiceLoad==0)
    print("PASS: V42 one heavy burst and one clash on dual ram, guard side and ready reward, no stacked pulses")
end
do
    local s=Combat.new({"Pea","Double"},{0,math.pi})
    local a=s.balls[1]
    a.x=25 -- keep separation above the automatic zoom threshold
    local packet={generation=900,phase="fight",seat=1,field=v.field,balls=s.balls,time=0}
    clock=20000
    view.display(packet)
    render()
    -- Emulate the translation of the ray origin by the current camera kick.
    clock=clock+.8
    render()
    local base=camera.CFrame
    local ray=camera.ViewportPointToRay
    camera.ViewportPointToRay=function(self,x,y)
        return ray(self,x+self.CFrame.X-base.X,y+self.CFrame.Z-base.Z)
    end
    local x,z=Combat.toWorld(v.field,a.x,a.y)
    local point={X=x+7,Y=z+4}
    local initial=view.aim(point,true)
    packet.events={{id=1,t=0,kind="hit",seat=2,x=101,y=80,nx=1,ny=0,amount=12}}
    s.balls[2].hp=308
    view.display(packet)
    clock=clock+.02
    render()
    local tapOffset=math.abs(camera.CFrame.X-base.X)
    assert(tapOffset>0 and tapOffset<.04 and math.abs(view.direction()-initial)<.00001,"light kick steered aim")
    packet.events={{id=2,t=0,kind="hit",seat=2,x=101,y=80,nx=1,ny=0,amount=8,burst=1,turns={{}}}}
    s.balls[2].hp=300
    view.display(packet)
    clock=clock+.02
    render()
    assert(math.abs(camera.CFrame.X-base.X)>tapOffset and math.abs(view.direction()-initial)<.00001,"bank kick steered aim")
    local function land(id,drone,direct,missed,sign)
        return {id=id,t=0,kind="landing",seat=2,drone=drone,drop=id,x=101,y=80,
            nx=.8*sign,ny=.6*sign,direct=direct,missed=missed}
    end
    local function kick(events,level)
        clock=clock+.45
        render()
        view.configure(level,0)
        packet.events=events
        view.display(packet)
        clock=clock+.02
        render()
        assert(math.abs(view.direction()-initial)<.00001,"airstrike moved aim")
        local dx,dz=camera.CFrame.X-base.X,camera.CFrame.Z-base.Z
        assert(math.abs(.6*dx-.8*dz)<.00001,"off-axis recoil")
        return .8*dx+.6*dz
    end
    local heavy=kick({land(3,"blast",true,false,1)},1)
    assert(heavy>.4 and heavy<=.52)
    clock=clock+.05
    render()
    assert(camera.CFrame.X<base.X,"missing return kick")
    clock=clock+.065
    render()
    assert(camera.CFrame.X>base.X,"missing aftershock")
    local splash=kick({land(4,"blast",false,false,1)},1)
    assert(math.abs(splash/heavy-.47)<.0001)
    local light=kick({land(5,"blast",true,false,-1)},.5)
    assert(math.abs(light/heavy+.5)<.0001)
    assert(kick({land(6,"ice",false,true,1)},1)==0)
    assert(kick({land(7,"ice",true,false,1)},0)==0)
    local ice=kick({land(8,"ice",true,false,1)},1)
    assert(ice>.2 and ice<heavy)
    local both=kick({land(9,"ice",true,false,1),land(10,"blast",true,false,1)},1)
    assert(math.abs(both-.52)<.0001,"simultaneous kicks not capped")
    view.configure(0,0)
    view.configure(1,0)
    render()
    assert(math.abs(camera.CFrame.X-base.X)<.00001,"old shake returned")
    print("PASS V103 camera strength, aftershock, reversed direction, miss, splash, held aim and overlap cap")
    view.configure(0,0)
    view.display({phase="garden"})
    assert(feedback.camera==0 and not view.reward())
    view.configure(.5,0)
    camera.ViewportPointToRay=ray
    print("PASS: V42 camera compensation while holding aim and preference across exit")
end
do
    local field={x=0,y=0,z=0,scale=Combat.studsPerUnit}
    local function sphere(_,name) return object(name) end
    for _,id in ipairs({"ice","blast"}) do
        for _,path in ipairs({{0,0},{1,-1},{-87,36},{183,-123},{-192,-130}}) do
            local x,y=path[1],path[2]
            local angle=math.atan2(y,x)
            local nx,ny=math.cos(angle),math.sin(angle)
            local q={drone=id,id=1,x=112-x*.5,y=80-y*.5,tx=112+x*.5,ty=80+y*.5,
                nx=nx,ny=ny,born=0,land=Combat.droneSkill[id].air}
            local unit={root=object("Folder"),now=vec(0,0,0)}
            local scene={field=field,phase="fight",actors={unit},received=0}
            local b={drones={drops={q},started=0,flight=0,ice=0,blast=0}}
            local function sample(k)
                local t=k*q.land
                scene.received=t
                drones.sync(unit,scene,b,t,sphere)
                drones.draw(scene,t,t)
                local g=unit.drones.drops[1]
                local cf=g.parts.Shell.CFrame
                local axis=cf:VectorToWorldSpace(vec(1,0,0))
                local p=cf.Position+axis*(id=="ice" and 1.46 or .96)
                local delta=g.to-p
                return delta.X*nx+delta.Z*ny,-delta.Y,axis
            end
            local _,start=sample(0)
            local top,high=sample(.4)
            local mid,h=sample(.7)
            local early=sample(.80)
            local late,low=sample(.90)
            local final,ground,axis=sample(1)
            assert(high>start and high>h and h>low and low>ground)
            assert(top>mid and mid>early and early>late and late>0 and late>early-late)
            assert(math.abs(final)<1e-5 and math.abs(ground)<1e-5)
            assert(math.abs(-math.deg(math.asin(axis.Y))-(id=="ice" and 52 or 45))<.35)
            assert(axis.X*nx+axis.Z*ny>.5,"lost forward velocity")
        end
    end
    print("PASS V103 exact landing, acceleration and 52/45 degree incidence for short, reversed and corner shots")
end
do
    for hp=0,450 do
        assert(wear.level(hp/450)==(hp>360 and 0 or hp>270 and 1 or hp>180 and 2 or hp>90 and 3 or 4))
    end
    local function sphere(parent,name,size,color)
        local p=object(name)
        p.Parent,p.Size,p.Color=parent,size,color
        return p
    end
    for _,seat in ipairs({1,2,0}) do
        local scene={root=object("Stage")}
        local u={root=scene.root,model={PrimaryPart={CFrame=frame(0,0,0)}},kind="Nut",life=1,parts={}}
        local function tick(t)
            u.stage=wear.draw(u,frame(0,0,0),frame(0,0,0),t,false,sphere)
        end
        local before=plays
        tick(1)
        wear.hit(u,{nx=1,ny=0},2,seat~=0,scene)
        u.life=.8
        tick(2)
        wear.hit(u,{nx=1,ny=0},2.04,seat~=0,scene)
        u.life=.18
        tick(2.04)
        tick(2.091)
        assert(u.shown==4 and u.debris and #u.debris==8)
        tick(2.25)
        assert(u.debris[1].Transparency<1)
        tick(2.9)
        assert(plays==before+(seat==0 and 0 or 1) and not u.debris and u.mood=="grit")
        scene.root:Destroy()
    end
    print("PASS: V45 all 451 HP values, rapid stage skips, one crack on either seat, spectator silence and cleanup")
end
do
    local lamp={Brightness=3,MorningSky={},Spring={},Sunbeams={}}
    function lamp:WaitForChild(name) return assert(self[name]) end
    display.bind(lamp)
    assert(display.peak==1 and display.trail==.72 and lamp.Spring.Saturation==.043)
    assert(lamp.Spring.Contrast==.010 and lamp.Sunbeams.Intensity==.003 and lamp.MorningSky.Glare==.004 and lamp.ShadowSoftness==.95)
    assert(display.strength(false)==.7 and display.strength(true)==.85 and not display.sparse)
    local function scene()
        return {seat=1,field=v.field,actors={{kind="Pea"},{kind="Double"}},root=object("Test")}
    end
    local function fire(s,id,t,element)
        local e={id=id,kind="hit",seat=2,t=t,x=100,y=80,nx=1,ny=0,amount=7,element=element}
        effects.receive(s,{e},t,false,t)
        effects.draw(s,t)
        local hit=s.bursts[#s.bursts]
        assert(hit.label.Text:find("7",1,true) and hit.gui.Enabled)
        assert(s.actors[2].hit==t and s.actors[2].press.at==t)
        return hit
    end
    local s=scene()
    for i=1,5 do
        local hit=fire(s,i,1+.105*(i-1))
        assert((hit.pop.Transparency<1)==(i==1) and (hit.spray.glint~=nil and hit.spray.glint.Transparency<1)==(i==1))
        assert(s.actors[2].flashAt==1,"consecutive flashes")
    end
    assert(fire(s,6,1.61).pop.Transparency<1 and s.actors[2].flashAt==1.61)
    s.root:Destroy()
    display.shadows,display.effects,display.flash,display.reduce=1,1,2,true
    for _,mode in ipairs({1,3,2,3,2}) do
        display.mode=mode
        display.apply()
        assert(display.peak==0 and display.trail<=.45 and display.sparse and not lamp.GlobalShadows)
        assert(lamp.Brightness==2.60*({.94,1,1.04})[mode])
        s=scene()
        local hit=fire(s,1,1)
        assert(hit.pop.Transparency==1 and hit.spray.glint.Transparency==1)
        assert(#hit.spray.particles==5 and hit.spray.particles[1].lobe and not hit.spray.particles[2].lobe)
        for id,name in ipairs({"flame","blue","ice"}) do
            local b=fire(s,id+1,id+1,name)
            assert(b.pop.Transparency==1 and not b.elementFX.core)
            assert(#b.elementFX.bits==3)
            effects.draw(s,id+1.07)
            assert(b.elementFX.bits[1].part.Transparency<1)
        end
        effects.draw(s,5)
        assert(#s.bursts==0)
        s.root:Destroy()
    end
    display.reduce=false
    display.apply()
    assert(display.peak==.5 and lamp.Brightness==2.60)
    display.flash=1
    display.apply()
    assert(display.peak==0 and display.trail==.72)
    display.shadows,display.effects,display.flash=2,2,3
    display.apply()
    assert(display.peak==1 and not display.sparse and lamp.GlobalShadows)
    print("PASS: V47 spring grade, reduced trail, one peak for five hits, all damage and motion, three palettes, no drift, sparse elemental effects, flash off and cleanup")
end
-- Exercise real event dispatch, sound timing and exact landing centres at
-- multiple frame rates. These are cosmetic objects, never candidate contacts.
do
    local function localScene(kind,seat)
        return {root=object("Test"),seat=seat,field=v.field,actors={{kind="Pea"},{kind=kind}}}
    end
    local function strike(s,id,t,n,element)
        local turns={}
        for _=1,n do turns[#turns+1]={} end
        local e={id=id,t=t,seat=2,x=112,y=80,nx=.8,ny=.6,amount=8,kind="hit",element=element,burst=1,turns=turns}
        effects.receive(s,{e},t,s.seat~=nil,t)
        effects.receive(s,{e},t,s.seat~=nil,t)
        return s.bursts[#s.bursts]
    end
    -- Five ricochets can reach a client together. The final connected one
    -- still has a spray, followed by its own independent KO reserve.
    for _,sparse in ipairs({false,true}) do
        display.effects,display.reduce=sparse and 1 or 2,sparse
        display.apply()
        local s=localScene("Pea",1)
        local target=s.actors[2]
        local previous=0
        for n,idx in ipairs({4,2,3,5,1}) do
            local e={id=n,t=1,seat=2,x=112,y=80,nx=.8,ny=.6,amount=8,kind="hit",
                burst=idx,turns={{},{},{}},volleyId=431,shotId=430+idx}
            effects.receive(s,{e},1,true,1)
            effects.receive(s,{e},1,true,1)
            assert(#s.bursts==n and s.bursts[n].beat==n)
            assert(target.press.power>previous)
            previous=target.press.power
        end
        assert(#s.bursts[5].spray.particles>0 and s.juiceLoad<=(sparse and 22 or 71))
        assert(not sparse or not s.punch,"camera moved in reduced mode")
        target.hp,target.now,target.lastBlow=0,vec(v.field.x,v.field.y,v.field.z),{id=6,kind="hit",nx=1,seat=2}
        effects.finish(s,1)
        effects.finish(s,1.149)
        assert(not s.exploded)
        effects.finish(s,1.15)
        local ko=s.bursts[6].spray
        assert(ko and ko.level==5 and #ko.particles>0 and s.juiceLoad<=(sparse and 32 or 96))
        assert(ko.particles[1].start<ko.particles[#ko.particles].start)
        effects.draw(s,2.4)
        assert(s.juiceLoad==0 and #s.bursts==0)
        s.root:Destroy()
    end
    display.effects,display.reduce=2,false
    display.apply()
    print("PASS: V52 simultaneous and repeated volley contacts, fifth and KO reserves, reduced camera")
    assert(juice.level({kind="contact"},0,0)==1)
    assert(juice.level({kind="shell",bowling=true},0,0)==3)
    assert(juice.level({kind="hit"},0,5)==4 and juice.level({kind="finish"},0,0)==5)
    for n=0,3 do
        local s=localScene("Pea",1)
        local b=strike(s,1,1,n)
        assert(b.level==math.min(4,n+2) and #b.spray.particles==({9,16,22,22})[n+1])
        assert(#s.bursts==1 and b.label.Text:find("8"))
        if n==0 then assert(not s.surface,"ordinary hit created a ground effect") end
        effects.draw(s,1.69)
        assert(s.juiceLoad==0 and (not s.surface or #s.surface.items==0),"lingering splash")
        s.root:Destroy()
    end
    local first
    for _,fps in ipairs({30,60,120}) do
        local s=localScene("Pea",1)
        local b=strike(s,1,2,1)
        local d=b.spray.particles[1]
        local landed=2+d.start+d.land
        local back
        for _,m in ipairs(s.surface.items) do
            assert(m.part.Name~="JuiceStain" and m.part.Name~="JuiceSpot" and m.part.Name~="JuiceRim")
            if m.part.Name=="SplashBack" and math.abs(m.at-landed)<1e-6 then back=m end
        end
        assert(back and back.part.Transparency==1 and d.shine and d.lobe)
        assert(not d.p.CanCollide and not d.p.CanQuery and not d.p.CanTouch and not d.p.CastShadow)
        local before=plays
        for i=0,math.floor(fps*.2) do
            effects.draw(s,2+i/fps)
            assert(back.part.Transparency==1)
        end
        local p=d.p.CFrame
        local split=d.lobe.CFrame
        assert(d.lobe.Transparency<1 and math.abs(p.X-split.X)+math.abs(p.Z-split.Z)>d.p.Size.X,"unseparated drop")
        if first then
            assert(math.abs(first.X-p.X)+math.abs(first.Y-p.Y)+math.abs(first.Z-p.Z)<1e-6)
        else first=p end
        assert(plays==before+2 and s.cueTime.splashBody<s.cueTime.splashTail)
        effects.draw(s,landed-.0001)
        local late=d.p.CFrame
        assert(math.abs(late.X-back.cf.X)+math.abs(late.Z-back.cf.Z)<.003 and late.Y<p.Y)
        effects.draw(s,landed+.05)
        assert(d.p.Transparency==1 and back.part.Transparency<1 and back.part.CFrame.Y>back.cf.Y)
        effects.draw(s,landed+.6)
        assert(#s.bursts==0 and s.juiceLoad==0 and #s.surface.items==0 and back.part.Transparency==1)
        effects.draw(s,4.45)
        assert(#s.surface.items==0 and plays==before+2)
        s.root:Destroy()
    end
    for _,profile in ipairs({"full","sparse","spectator"}) do
        local low=profile~="full"
        display.effects=profile=="sparse" and 1 or 2
        display.reduce=low
        display.apply()
        local s=localScene("Double",1)
        if profile=="spectator" then s.seat=nil end
        local old=plays
        local firstHit=strike(s,1,1,3)
        assert(#firstHit.spray.particles==(low and 12 or 22))
        for i=2,10 do strike(s,i,1,3) end
        assert(s.juiceLoad<=(low and 22 or 71) and #s.surface.items<=(low and 34 or 94))
        local u=s.actors[2]
        u.hp,u.now,u.lastBlow=0,vec(v.field.x,v.field.y,v.field.z),{id=12,kind="hit",nx=1,seat=2}
        effects.finish(s,1)
        effects.finish(s,1.16)
        local ending=s.bursts[#s.bursts]
        assert(ending.level==5 and #ending.spray.particles>0 and s.juiceLoad<=(low and 32 or 96))
        effects.draw(s,1.24)
        if low then assert(ending.pop.Transparency==1 and ending.spray.particles[1].p.Transparency<1) end
        effects.draw(s,3.7)
        assert(s.juiceLoad==0 and #s.surface.items==0 and #s.bursts==0)
        if not s.seat then assert(plays==old) end
        s.root:Destroy()
    end
    display.effects,display.reduce=2,false
    display.apply()
    local stunned={kind="Double",stunned=true,root=object("Test")}
    orbs.draw(stunned,vec(0,0,0),4,.01)
    assert(#stunned.shockFX==14)
    for _,p in ipairs(stunned.shockFX) do
        assert(p.Name=="StaticDrop" and p.Shape==env.Enum.PartType.Ball and p.Material==env.Enum.Material.SmoothPlastic)
    end
    local group=stunned.shockFX.root
    stunned.stunned=false
    orbs.draw(stunned,vec(0,0,0),4.2,.01)
    assert(group.dead and not stunned.shockFX)
    local edge=localScene("Pea",1)
    surface.rebound(edge,1,vec(v.field.x+Combat.width*v.field.scale*.5,v.field.y,v.field.z),0,vec(1,1,1),1)
    assert(not edge.surface,"rebound outside boundary")
    for _,name in ipairs({"ImpactInk","ImpactStar","JuiceStreak","ImpactArc","WhiteCore","JuiceStain","JuiceSpot","JuiceRim","ElementPrint","ElementSpot"}) do assert(live(name)==0,name) end
    print("PASS: V52 five tiers, clean frame-independent landings, split drops, audio timing, bounded bursts, reserved KO, observers and cleanup")
end
-- Exercise short transitions and overlapping cues without depending on Studio frame rate.
do
    local cf=frame(0,0,0)
    local function sphere(_,name,size,color) return {Name=name,Size=size,Color=color} end
    local function draw(u,t,wanted,part,win)
        face.draw(u,cf,t,wear.level(u.life),win,sphere)
        assert(u.mood==wanted,u.kind.." "..tostring(u.mood).." expected "..wanted)
        local found=false
        for i,p in ipairs(u.faceBits) do
            assert((p.Transparency==0)==(i<=u.face.used),"unused facial feature still visible")
            if p.Transparency==0 and p.Name==part then found=true end
        end
        assert(not part or found,wanted.." missing "..tostring(part))
    end
    local reduce=display.reduce
    for _,id in ipairs({"Pea","Double","Nut"}) do
        local nut=id=="Nut"
        local u={kind=id,life=1,parts={}}
        local neutral=id=="Double" and "ready" or "calm"
        display.reduce=false
        draw(u,1,neutral)
        wear.hit(u,{blocked=nut},2,false)
        if nut then
            draw(u,2.05,"grin","Smirk")
            u.bowling=true
            draw(u,2.32,"rush","Teeth")
            u.bowling=false
            wear.hit(u,{blocked=false},3,false)
        else
            draw(u,2.11,"hurt","SqueezeLid")
            u.secondDue=true
            draw(u,2.24,"charge")
            u.secondDue=nil
            wear.hit(u,{},3,false)
        end
        u.heavyHit=true
        draw(u,3.02,"shock")
        draw(u,3.19,"hurt")
        u.chilled=true
        draw(u,3.26,"cold")
        u.stunned=true
        draw(u,3.30,"stunned",nut and "DizzyStar" or "DazedEye")
        display.reduce=true
        draw(u,3.4,"stunned",nut and "Spiral" or "DazedEye")
        assert(u.face.wobble==0 and u.face.twinkle==0)
        for _,p in ipairs(u.faceBits) do
            assert(p.Name~="DizzyStar" or p.Transparency==1)
        end
        u.stunned,u.chilled=false,false
        u.life=.17
        draw(u,4,"grit",nut and "Tear" or "DewTear")
        draw(u,4.1,"cheer",nut and "Laugh" or "JoyLid",true)
        if id=="Double" then
            assert(u.face.wink==1)
            u.facing=math.pi
            draw(u,4.18,"cheer","JoyLid",true)
            assert(u.face.wink==1,"switched eyes during one wink")
            draw(u,4.7,"cheer",nil,true)
            assert(not u.face.wink)
            draw(u,7.86,"cheer","JoyLid",true)
            assert(u.face.wink==-1,"mirrored player wink hidden")
        end
        u.life=0
        draw(u,8.2,"dizzy",nut and "Spiral" or "DazedEye",true)
        u.life=1
        draw(u,9,neutral)
    end
    display.reduce=reduce
    print("PASS facial reactions, guard, heavy impact, chill, stun, low life, reduced motion and cleanup")
end

-- Sample the actual production timeline without relying on wall-clock frame rates.
do
    local timing=dofile("src/ShowTiming.luau")
    local field={x=19,y=3,z=90,scale=Combat.studsPerUnit}
    local function actorAt(x,z)
        local wx,wz=Combat.toWorld(field,x,z)
        return {to=vec(wx,field.y+.055,wz),angle=0}
    end
    local tm=0
    env.workspace.GetServerTimeNow=function()return 500+tm end
    local function play(kind,seat,fromX,fromY,toX,toY,watch)
        local actors={actorAt(fromX,fromY),actorAt(toX,toY)}
        local packet={result=seat,showAt=500,balls={{hp=0},{hp=0}}}
        packet.balls[seat]={kind=kind,hp=3}
        local scene={root=object("Court"),actors=actors,field=field}
        if not watch then scene.seat=seat end
        local initial=plays
        show.sync(scene,packet)
        local current=scene.show
        local at=timing.impact[kind]
        for _,tick in ipairs({.06,.29,at+.015,at+.065,timing.duration[kind]-.145,timing.duration[kind]+.02}) do
            tm=tick
            assert(show.sample(scene,tm,seat))
            assert(current.used<=current.limit)
            for _,aspect in ipairs({.48,1.33,2.1}) do
                local center,d,dir=show.camera(scene,vec(19,5,90),60,aspect,1)
                assert(d>=10 and math.abs(dir.Magnitude-1)<1e-5 and center.X==center.X)
            end
            if tick==at+.015 then
                local played=plays
                show.sync(scene,packet)
                assert(show.sample(scene,tm,seat) and current==scene.show and plays==played,"duplicate cue")
                if watch or display.reduce then assert(current.shakeX==0 and current.shakeY==0) end
            end
        end
        local l=actors[3-seat].showPose
        local x,z=Combat.fromWorld(field,l.pos.X,l.pos.Z)
        assert(l.fade==1 and (x<0 or x>Combat.width or z<0 or z>Combat.height),"exit remained on lawn")
        assert(packet.balls[seat].hp==3 and packet.balls[3-seat].hp==0 and current.celebrating)
        if watch then assert(plays==initial and not scene.rumble) else assert(plays>initial) end
        local folder=current.root
        show.sync(scene,{})
        assert(folder.dead and not scene.show and not actors[1].showPose and not actors[2].showPose)
    end
    local reduced,sparse=display.reduce,display.sparse
    for _,id in ipairs({"Pea","Double","Nut"}) do
        display.reduce,display.sparse=false,false
        play(id,1,8.25,8.25,215.75,151.75,false)
        play(id,2,215.75,10,215.75,31,true)
        display.reduce,display.sparse=true,true
        play(id,2,8.25,151.75,29,151.75,false)
    end
    display.reduce,display.sparse=reduced,sparse
    assert(not timing.winner({result="simultaneous"}) and not timing.winner({result="draw"}))
    assert(not timing.winner({result=1,timeout=true,balls={{hp=20},{hp=0}}}))
    print("PASS: V57 synchronized exits at corners, both seats, reduced effects, three aspect ratios, silent spectators, no replay or banked effects")
end
-- Each cue fails independently. Missing Studio files must be visible to the tester.
local warnings=0
env.warn=function() warnings=warnings+1 end
env.script.GetAttribute=function(_,id)
    if id=="fire" then return "rbxassetid://123" end
    if id=="hit" then return "rbxassetid://404" end
end
services.ContentProvider.PreloadAsync=function(_,items)
    local s=items[1]
    s.TimeLength=.13
    if s.SoundId=="rbxassetid://404" then error("invalid asset") end
    s.IsLoaded=not (s.SoundId:find("nut.wav",1,true) or s.Name=="Template_wallPea")
end
local function checkAudio()
    return assert(loadfile("src/CourtAudio.luau","t",env))()
end
local mixed=checkAudio()
assert(mixed.source("fire")=="资产" and mixed.source("hit")=="本地")
assert(mixed.source("nut")=="兼容" and mixed.source("wallPea")=="缺失" and warnings>0)
assert(mixed.play(test,"wallPea",44,1,1)==nil)
assert(mixed.play(test,"fire",45,1,1).SoundId=="rbxassetid://123")
services.RunService.IsStudio=function() return false end
local online=checkAudio()
assert(online.source("fire")=="资产" and online.source("leaf")=="兼容")
print("PASS: asset override, failed asset, missing local WAV, isolation and non-Studio fallback")
