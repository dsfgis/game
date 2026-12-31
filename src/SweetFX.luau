-- Actor-local highlights, dressing room morph and short candy wakes.
local S=game:GetService("ReplicatedStorage")
local Display=require(S:WaitForChild("DisplaySettings"))
local Flight=require(S:WaitForChild("CitronFlight"))
local FX={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi,max,min,clamp=math.sin,math.cos,math.pi,math.max,math.min,math.clamp
local white=Color3.fromRGB(255,253,241)
local function box(parent,name)
    local root=Instance.new("Folder")
    root.Name,root.Parent=name,parent
    return root
end
local function puff(parent,name,col)
    local p=Instance.new("Part")
    p.Name,p.Size,p.Color=name,V(.1,.1,.1),col
    p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
    p.Transparency,p.Material=1,Enum.Material.Neon
    local m=Instance.new("SpecialMesh")
    m.MeshType,m.Parent=Enum.MeshType.Sphere,p
    p.Parent=parent
    return p
end
local function star(parent,col)
    return {puff(parent,"SugarStar",white),puff(parent,"SugarStar",col)}
end
local function gleam(pair,frame,d,a)
    for i,p in ipairs(pair) do
        p.CFrame=frame*A(0,0,pi*i*.5)
        p.Size=V(max(.018,d*(i==1 and 1.14 or .933)),max(.018,d*.176),.029)
        p.Transparency=1-clamp(a,0,1)
    end
end
local function segment(p,v,w,r,strength)
    local length=(w-v).Magnitude
    if length<.0001 or strength<=.001 then p.Transparency=1 return end
    p.Size=V(r,r*1.18,1.42*length)
    p.CFrame=CFrame.lookAt((v+w)*.5,w)
    p.Transparency=1-min(1,strength)
end
local function morph(parent,kit)
    if Display.reduce or Display.peak<=0 then return end
    local root=box(parent,"SherbetTwist")
    local count=Display.sparse and 7 or 13
    local arcs={}
    for j,c in ipairs({kit.lime,white,kit.edge}) do
        local row={}
        for i=1,count do row[i]=puff(root,"SugarThread",c) end
        arcs[j]=row
    end
    return {at=os.clock(),arcs=arcs,root=root,n=count}
end
local function turn(fx,base)
    local twist=fx.twist
    if not twist then return end
    local t=clamp((os.clock()-twist.at)*2,0,1)
    if t>=1 or Display.reduce then twist.root:Destroy() fx.twist=nil return end
    local gain=sin(t*pi)^.58*min(1,Display.peak)
    for j,row in ipairs(twist.arcs) do
        local prev
        for i=0,twist.n do
            local u=i/twist.n
            local a=(1.63*t+j/3-u*.94)*pi*2
            local y=.12+3.912*t+.76-1.91*u
            local r=(1.263+.19*y)*(.716+.284*gain)
            local pos=base:PointToWorldSpace(V(r*cos(a),max(.108,y),r*sin(a)))
            if prev then segment(row[i],prev,pos,.062+.231*(1-u),gain*(.82-.43*u)) end
            prev=pos
        end
    end
end
local function make(parent,kit,switch)
    local fx={root=box(parent,"CandyBloom"),stars={}}
    if not Display.reduce then
        for j=1,Display.sparse and 1 or 3 do fx.stars[j]=star(fx.root,kit.light) end
    end
    if switch then fx.twist=morph(fx.root,kit) end
    return fx
end
local function twinkle(fx,base,cam,t,k)
    turn(fx,base)
    for j,s in ipairs(fx.stars) do
        local cycle=t*.71+j*.363
        local u=cycle%1
        local a=math.floor(cycle)*1.82+j*2.395
        local v=base:PointToWorldSpace(V(1.757*cos(a),.505+(a*1.608)%2.6+.457*u,1.396*sin(a)))
        local b=sin(u*pi)^6
        gleam(s,C(v)*cam*A(0,0,.16+u*.64),.064+.29*b,Display.reduce and 0 or k*b)
    end
end
function FX.actor(unit,now)
    local kit=unit.candy
    if not kit or not unit.model.PrimaryPart or not unit.body then return end
    local fx=unit.confection
    if not fx then
        fx=make(unit.root,kit,unit.candySwap)
        unit.confection=fx
        fx.anchor=puff(fx.root,"SoftEdge",kit.lime)
        fx.glow,fx.pool=Flight.bloom(fx.root,fx.anchor,kit.mist)
    end
    -- The fruit and the taller cake need more room above the head.
    local height=unit.fieldHelmet and 5.59 or 4.97
    if unit.bar and fx.height~=height then
        unit.bar.StudsOffsetWorldSpace=V(0,height,0)
        fx.height=height
    end
    local base=unit.model.PrimaryPart.CFrame
    local cam=workspace.CurrentCamera
    local view=cam and cam.CFrame.Rotation or C()
    local k=(unit.departed or unit.chilled or (unit.life or 1)<=0) and 0 or min(1,Display.peak)
    local pulse=Display.reduce and 0 or .5+.5*cos(now*3.25)
    local shot=Display.reduce and 0 or max(0,1-(now-(unit.fire or -10))/.204)
    local d=4.74+.186*pulse+.195*shot
    if unit.light then
        unit.light.OutlineColor=kit.edge:Lerp(kit.light,.29+.127*pulse)
        unit.light.OutlineTransparency=.3+.08*pulse
    end
    fx.anchor.CFrame=C(unit.body.Position)*view*C(0,0,-.672)
    Flight.glow(fx.glow,d,d,0,k*(.34+.104*pulse+.168*shot))
    if fx.pool then
        fx.pool.root.CFrame=base*C(0,.046,0)
        fx.pool.image.Transparency=1-k*(.31+.093*pulse+.175*shot)
    end
    twinkle(fx,base,view,now,k)
end
-- ViewportFrames do not display Billboards or Highlights. Translucent
-- layers sit behind the mesh, with their centres kept clear.
function FX.preview(window,model,kit,salvo,switch)
    local fx=make(window,kit,switch)
    local layers={}
    for i=1,3 do layers[i]=puff(fx.root,"CandyLight",kit.lime) end
    return function(t)
        local cam=window.CurrentCamera.CFrame.Rotation
        local k=min(1,Display.peak)
        local pulse=Display.reduce and 0 or .5+.5*cos(t*3.25)
        for i,p in ipairs(layers) do
            local d=2.78+.237*i+pulse*.104
            p.CFrame=C(-.155,2.31,0)*cam*C(0,0,-1.083-.039*i)
            p.Size=V(d,d,.12)
            p.Transparency=1-k*(.143-.036*i)
        end
        twinkle(fx,C(),cam,t,k)
    end
end
function FX.switch(parent,kit)
    local fx=make(parent,kit,true)
    return function(t,camera)
        twinkle(fx,C(),camera.CFrame.Rotation,t,min(1,Display.peak))
        if not fx.twist then fx.root:Destroy() return true end
    end
end
-- The shell supplies the fine spiral. Its two softer afterimages share
-- a small alpha mask. No sphere mesh or per-frame texture is duplicated.
function FX.wake(shot)
    if Display.sparse or Display.reduce then return end
    local kit=shot.fifth
    local f={ghosts={},sparkles={},sugar={}}
    shot.sherbet=f
    local compact=shot.rapid or shot.helper
    for i=1,compact and 1 or 2 do
        local p=puff(shot.part,"SugarEcho",kit.lime)
        f.ghosts[i]={part=p,print=Flight.sprite(p,shot.heart and "MintPrint" or "SwirlPrint",
            "RibbonPrint",shot.diameter,kit.glow)}
        f.sparkles[i]=star(shot.part,kit.glow)
        f.sugar[i]=puff(shot.part,"CasterSugar",i==1 and kit.mist or kit.glow)
    end
    if not compact then
        f.strands={{},{}}
        for j,row in ipairs(f.strands) do
            for i=1,5 do row[i]=puff(shot.part,"CandySilk",j==1 and kit.glow or kit.mist) end
        end
    end
end
local function side(view,delta)
    local n=view.ZVector:Cross(delta)
    if n.Magnitude<.00001 then return view.UpVector end
    return n.Unit
end
function FX.trail(shot,view,t,life,sample,force)
    local fx=shot.sherbet
    if not fx then return end
    local d,w=shot.diameter,shot.wake
    local intensity=min(force*(shot.rapid and .62 or shot.helper and .56 or 1),1)
    local seed=shot.spin or 0
    for j,ghost in ipairs(fx.ghosts) do
        local p=ghost.part
        local at=sample(w,t-life*(j==1 and .427 or .686))
        local size=d*(j==1 and .85 or .65)
        p.CFrame=C(at)
        p.Size=V(size,size,size)
        p.Transparency=1-intensity*(j==1 and .064 or .031)
        local alpha=intensity*(j==1 and .262 or .137)
        Flight.glow(ghost.print,size,size,-(shot.heart and 3.83 or 7.74)*t+.38*j,alpha)
        local k=(t*4.19+.49*j+seed)%1
        local sampleAt=t-life*(.4+.60*k)
        local pos=sample(w,sampleAt)
        local v=side(view,sample(w,sampleAt+.005)-sample(w,sampleAt-.005))
        local a=j==1 and -1 or 1
        local pulse=sin(pi*k)
        local sparkle=pos+v*(a*d*(.396+.132*k))
        gleam(fx.sparkles[j],C(sparkle)*view*A(0,0,.62*k),
            d*(.015+.102*pulse^5),intensity*pulse^7)
        local fleck=fx.sugar[j]
        fleck.CFrame=C(at-v*(a*d*(.40+.097*k)))*view*A(0,0,seed+5*k)
        fleck.Size=V(.066,.043,.04)*d
        fleck.Transparency=1-intensity*pulse*.61
    end
    if fx.strands then
        for j,row in ipairs(fx.strands) do
            local prev
            for i=0,#row do
                local f=i/#row
                local at=t-life*(.164+.713*f)
                local v=sample(w,at)
                local across=side(view,sample(w,at+.004)-sample(w,at-.004))
                local ripple=.035*sin(8.63*t+f*4.16+j*2.29+seed)
                local width=d*(.389-.258*f+ripple)
                local pos=v+across*((j==1 and 1 or -1)*width)
                if prev then
                    segment(row[i],prev,pos,d*(.042-.029*f),intensity*(.285-.264*f)*(shot.heart and .64 or 1))
                end
                prev=pos
            end
        end
    end
end
return FX
