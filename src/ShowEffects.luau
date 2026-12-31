-- Per-court effects. Sampling absolute cue age keeps a late spectator on the
-- same trajectory, without creating a chain of delayed tasks or a second RNG.
local Storage=game:GetService("ReplicatedStorage")
local Display=require(Storage:WaitForChild("DisplaySettings"))
local Audio=require(Storage:WaitForChild("CourtAudio"))
local Feedback=require(Storage:WaitForChild("ImpactFeedback"))
local FX={}
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,pi=math.sin,math.cos,math.pi
local up=V(0,1,0)
local colors={
    spore={rgb(190,96,201),rgb(240,150,218),rgb(255,209,240),rgb(136,64,173)},
    pea={rgb(130,226,41),rgb(199,249,61),rgb(235,255,138),rgb(74,177,40)},
    citron={rgb(157,201,41),rgb(210,229,54),rgb(252,248,200),rgb(241,237,109)},
    leaf={rgb(48,152,52),rgb(139,214,43),rgb(209,246,70),rgb(86,187,65)},
    soil={rgb(165,103,55),rgb(222,153,72),rgb(238,189,115),rgb(137,90,52)},
    ice={rgb(62,180,251),rgb(105,228,253),rgb(196,247,251),rgb(40,120,211)},
    blue={rgb(56,87,243),rgb(38,172,255),rgb(125,236,255),rgb(68,51,191)},
    fire={rgb(245,66,20),rgb(255,151,20),rgb(255,222,86),rgb(215,55,16)},
    thunder={rgb(255,174,25),rgb(255,226,55),rgb(255,247,151),rgb(240,136,4)},
}
local labels={spore="Spore",pea="Dew",citron="LimeWake",leaf="Leaf",soil="Clod",ice="Frost",blue="BlueFire",fire="Flame",thunder="Spark"}
local function clamp(x) return math.max(0,math.min(1,x)) end
local function rand(n)
    local r=sin(n*47.317+4.132)*43817.3
    return r-math.floor(r)
end
function FX.begin(s,scene,now,t)
    if not s.root then
        local root=Instance.new("Folder")
        root.Name=s.winner and "Finale_"..s.kind or "PlantEntrance"
        root.Parent=scene.root
        s.root=root
        s.pools={drop={},chip={},shard={}}
        s.floor=scene.field.y+.055
        s.localGame=scene.seat~=nil
    end
    s.now,s.t,s.used=now,t,0
    s.candyCount=0
    s.density=(s.localGame and 1 or .32)*(Display.sparse and .52 or 1)*(Display.reduce and .44 or 1)
    s.limit=math.floor(30+230*s.density)
    for _,pool in pairs(s.pools) do pool.n=0 end
end
function FX.done(s)
    if s.candyPool then
        for i=#s.candyPool,s.candyCount+1,-1 do
            local root=s.candyPool[i].root
            if s.celebrating then root:Destroy() s.candyPool[i]=nil
            elseif root.Parent then root.Parent=nil end
        end
    end
    for _,pool in pairs(s.pools) do
        for i=pool.n+1,pool.visible or 0 do pool[i].Transparency=1 end
        pool.visible=pool.n
        -- Keep only the handful of particles used for victory idles.
        if s.celebrating then
            for i=#pool,math.max(pool.n,12)+1,-1 do
                pool[i]:Destroy()
                pool[i]=nil
            end
        end
    end
    s.prev=s.t
end
function FX.clear(s)
    if s and s.candyPool then
        for _,item in ipairs(s.candyPool) do item.root:Destroy() end
        s.candyPool=nil
    end
    if s and s.root then s.root:Destroy() s.root,s.pools=nil,nil end
end
local function mark(s,shape,name,cf,size,color,fade,hot)
    if s.used>=s.limit or fade>=1 then return end
    s.used=s.used+1
    local pool=s.pools[shape]
    local i=pool.n+1
    pool.n=i
    local p=pool[i]
    if not p then
        p=Instance.new(shape=="shard" and "WedgePart" or "Part")
        if shape=="drop" then p.Shape=Enum.PartType.Ball end
        p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
        pool[i]=p
    end
    if p.Name~=name then p.Name=name end
    p.Material=hot and Display.peak>=.9 and Enum.Material.Neon or Enum.Material.SmoothPlastic
    p.Size,p.Color,p.Transparency=size,color,math.max(0,fade)
    p.CFrame=cf
    if not p.Parent then p.Parent=s.root end
end
local function puff(s,name,v,r,col,alpha,hot)
    mark(s,"drop",name,C(v),V(r,r,r),col,alpha or 0,hot)
end
-- A cue is eligible for precisely one crossed interval. Never catch up a
-- whole soundtrack when the application resumes or an observer arrives late.
function FX.sound(s,at,id,gain,pitch,slot)
    if s.peaFive and s.peaFive.candy then
        if id=="fire" then id,pitch=gain>1 and "candyBig" or "candyFire",1
        elseif id=="hit" then id,pitch="candyHit",gain>1 and .88 or 1 end
    end
    if not s.localGame or s.t<at or (s.prev or -1)>=at or s.t-at>.15 then return end
    local sound=Audio.play(s,id,s.now,gain,pitch,"show_"..(slot or id))
    if sound then sound.Name="ShowCue_"..id end
end
function FX.beat(s,scene,at,amount,len)
    local age=s.t-at
    if age<0 or age>=len or not s.localGame or Display.reduce then return end
    if (s.prev or -1)<at and age<.1 then Feedback.request(scene,amount) end
    local phase=age/len
    local mag=amount*(1-phase)^2
    local axis=(s.kind=="Nut" and .83 or .49)
    s.shakeX=s.shakeX+mag*axis*cos(phase*17)
    s.shakeY=s.shakeY+mag*(1.16-axis)*sin(phase*23+1.17)
    s.hitZoom=math.max(s.hitZoom,mag)
end
-- Stylised solid core, offset reflection and separate small satellites.
function FX.orb(s,key,v,d,name)
    if d<.03 then return end
    local c=colors[key]
    if key=="citron" and s.peaFive.candy then
        local big=name=="GiantPea" or name=="SolarCharge" or name=="SolarPea"
        s.candyCount=s.candyCount+1
        s.candyPool=s.candyPool or {}
        local saved=s.candyPool[s.candyCount]
        if not saved or saved.big~=big then
            if saved then saved.root:Destroy() end
            local draw,root=require(Storage:WaitForChild("CandyPea")).display(s.root,s.peaFive,big)
            saved={draw=draw,root=root,big=big}
            s.candyPool[s.candyCount]=saved
        end
        saved.root.Parent=s.root
        local camera=workspace.CurrentCamera
        saved.draw(C(v)*(camera and camera.CFrame.Rotation or C()),d*(big and s.peaFive.bigScale or s.peaFive.scale),s.t)
        return
    end
    if key=="citron" then
        d=d*s.peaFive.scale
        local camera=workspace.CurrentCamera
        local plane=C(v)*(camera and camera.CFrame.Rotation or C())
        puff(s,name or labels[key],v,d,c[2],.015)
        puff(s,"LimeMantle",plane:PointToWorldSpace(V(-.016,.014,.23)*d),d*.73,c[4],.32)
        puff(s,"LimeCore",plane:PointToWorldSpace(V(-.05,.018,.38)*d),d*.4,c[3],.47)
        puff(s,"OrbGleam",plane:PointToWorldSpace(V(-.16,.28,.39)*d),d*.115,c[3],.12)
        puff(s,"LimeHalo",v,d*1.22,c[1],.86)
        if not Display.sparse then puff(s,"LimeAura",v,d*1.40,c[2],.947) end
        return
    end
    puff(s,name or labels[key],v,d,c[2],.015)
    puff(s,"OrbGleam",v+V(-.14,.33,.18)*d,d*.26,c[3],.08,true)
    if key=="pea" then return end
    puff(s,"Aura",v,d*1.24,c[1],.74)
    local n=Display.sparse and 3 or 6
    for i=1,n do
        local a=i*2*pi/n+s.t*6
        local q=v+V(cos(a),sin(a),.4*sin(2*a))*d*.59
        local chip=key=="ice" or key=="thunder"
        mark(s,chip and "shard" or "drop",labels[key],C(q)*A(a,.3,-a),
            V(.14,chip and .4 or .25,.16)*d,c[i%3+1],.1,i%3==0)
    end
end
-- Ballistic showers, with a lower angle for displaced turf. No persistent decals.
function FX.burst(s,at,key,v,count,scale,span,flat)
    local age=s.t-at
    if age<0 or age>=span then return end
    local palette=key=="citron" and s.peaFive.palette or colors[key]
    local seed=at*231+#key*53
    local n=math.max(2,math.ceil(count*s.density))
    for i=1,n do
        if s.used>=s.limit then return end
        local j=seed+i*13
        local u=age/(span*(.62+.38*rand(j)))
        if u<1 then
            local a=i*2.39996+seed
            local r=.36+.72*rand(j+1)
            local dist=scale*r*(.13+1.06*u-.31*u*u)
            local y=scale*((flat and .45 or 1.45)*(.16+rand(j+2))*u-(flat and .56 or 1.39)*u*u)
            local pos=v+V(cos(a)*dist,y,sin(a)*dist)
            if pos.Y>=s.floor then
                local size=(.105+.28*rand(j+3))*(.66+scale*.075)*(1-.65*u)
                local dims=V(.94,1.32,1)
                local shape="drop"
                if key=="leaf" then dims=V(1.66,.23,.8)
                elseif key=="soil" then shape="chip"
                elseif key=="ice" or key=="thunder" then
                    shape="shard"
                    dims=key=="ice" and V(.86,2.4,1.07) or V(.5,1.88,.72)
                elseif key=="fire" or key=="blue" then dims=V(.96,1.92,.91) end
                mark(s,shape,labels[key],C(pos)*A(a+u*7,a*3,u*5-a),dims*size,palette[i%4+1],
                    .04+.95*clamp((u-.61)/.39),i%7==0 and key~="leaf" and key~="soil")
            end
        end
    end
end
function FX.gather(s,key,v,progress,radius)
    if progress<=0 or progress>=1 then return end
    local palette=key=="citron" and s.peaFive.palette or colors[key]
    for i=1,math.ceil(34*s.density) do
        local a=i*2.39996+progress*3.8
        local u=(progress*1.75+rand(i))%1
        local d=radius*(1-u)
        local p=v+V(cos(a)*d,sin(a)*d,d*(rand(3*i)-.5))
        puff(s,labels[key],p,.115+.12*sin(u*pi),palette[i%3+1],1-math.min(1,sin(u*pi)*2,progress*6),i%6==0)
    end
end
function FX.flight(s,key,from,to,start,finish,diameter,name)
    if s.t<start or s.t>=finish then return end
    local u=(s.t-start)/(finish-start)
    local p=from:Lerp(to,u)
    FX.orb(s,key,p,diameter,name)
    local n=math.ceil(18*s.density)
    for i=1,n do
        local k=i/n
        local a=i*2.39+start*51
        local at=math.max(0,u-k*.42)
        local r=diameter*(.12+.67*k)*rand(i)
        local q=from:Lerp(to,at)+V(cos(a)*r,sin(a)*r,.65*r*cos(2*a))
        puff(s,labels[key],q,diameter*(.07+.19*(1-k)),(key=="citron" and s.peaFive.palette or colors[key])[i%3+1],.05+.83*k)
    end
end
function FX.freeze(s,v,amount,crack)
    if amount<=0 then return end
    local c=colors.ice
    local r=amount
    local base=v+up*(1.72*r)
    mark(s,"chip","IcePrison",C(base)*A(0,.29,.035),V(3.65,3.74*r,3.58),c[1],.57)
    for i=1,10 do
        local a=i*pi/5
        local h=r*(1.6+2.21*rand(i))
        local n=V(cos(a),0,sin(a))
        local p=v+n*(1.56+crack*.12)+up*(h*.47)
        mark(s,"shard","IceFacet",C(p)*A(0,-a,.12+.25*crack),V(.82,h,1.17),
            c[i%3+1],.47+(i%2)*.18)
        if crack>0 then
            puff(s,"BlueCore",p+n*.46+up*(sin(a*3)*.56),.29*crack,c[3],.24,true)
        end
    end
end
return FX
