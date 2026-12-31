-- Cosmetic only. No client part participates in collision or damage.
local Combat = require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"))
local Audio=require(game:GetService("ReplicatedStorage"):WaitForChild("CourtAudio"))
local Motion=require(game:GetService("ReplicatedStorage"):WaitForChild("PlantMotion"))
local Models=require(game:GetService("ReplicatedStorage"):WaitForChild("PlantModels"))
local Orbs=require(game:GetService("ReplicatedStorage"):WaitForChild("OrbEffects"))
local Elements=require(game:GetService("ReplicatedStorage"):WaitForChild("ElementEffects"))
local Feedback=require(game:GetService("ReplicatedStorage"):WaitForChild("ImpactFeedback"))
local Wear=require(game:GetService("ReplicatedStorage"):WaitForChild("PlantWear"))
local Display=require(game:GetService("ReplicatedStorage"):WaitForChild("DisplaySettings"))
local Surface=require(game:GetService("ReplicatedStorage"):WaitForChild("CourtSurface"))
local Juice=require(game:GetService("ReplicatedStorage"):WaitForChild("JuiceEffects"))
local Squad=require(game:GetService("ReplicatedStorage"):WaitForChild("PeaSquad"))
local Drones=require(game:GetService("ReplicatedStorage"):WaitForChild("DoubleDrones"))
local Effects = {feedback=Feedback}
local rgb,vec,move,turn=Color3.fromRGB,Vector3.new,CFrame.new,CFrame.Angles
local pi=math.pi

local function sphere(parent,name,size,color)
    local p=Instance.new("Part")
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Name,p.Size,p.Color=name,size,color
    p.Material=Enum.Material.SmoothPlastic
    local mesh=Instance.new("SpecialMesh")
    mesh.MeshType=Enum.MeshType.Sphere
    mesh.Parent=p
    p.Parent=parent
    return p
end

-- The drone's ice / blue lead carries no doubleIndex. Both the replicated
-- shot and the same-tick fire event use this resolver, including point blank.
function Effects.roundStyle(actor,shot)
    if not actor then return nil end
    local twin=actor.aceKit or actor.doubleFive
    if twin and shot.drone then
        if actor.aceKit then return twin.crest.style(twin,shot.drone) end
        if not shot.drop then
            if shot.drone=="ice" then return twin.styles.ice end
            if shot.drone=="blast" then return twin.styles.blue end
        end
        return nil
    end
    if twin and shot.doubleIndex then
        return twin.styles[shot.element or shot.pair and shot.pair.element or "plain"]
    end
    return actor.candy or actor.fifth
end

-- Layered pea: lime body, a darker crescent below and a rolling reflection.
function Effects.seed(parent,diameter,ground,element,index,fifth)
    local group=Instance.new("Folder")
    -- diameter is display-only. The server sweep, muzzle position and bounce path stay unchanged.
    if fifth then diameter=diameter*(fifth.candy and index==Combat.peaSquad.count and fifth.bigScale or fifth.scale) end
    group.Name="Seed"
    group.Parent=parent
    local function oval(name,x,y,z,color)
        return sphere(group,name,vec(x,y,z)*diameter,color)
    end
    -- The pre-graded seed mesh has baked lime colours. Use a tintable
    -- three-layer sphere of the same radius for the elemental versions.
    local body
    if fifth then
        if not fifth.candy and not fifth.twin then body=Models.citron() end
    elseif not Elements.palette[element] then body=Models.seed() end
    local graded=body~=nil
    if graded then
        body.Size=vec(diameter,diameter,diameter)
        body.Parent=group
    else
        body=oval("PeaSkin",1,1,1,rgb(174,243,52))
    end
    body.Reflectance=.010
    local glint=oval("SunGlint",.098,.30,.046,rgb(236,250,169))
    glint.Material=Enum.Material.SmoothPlastic
    local shadow=oval("SeedShadow",.87,.043,.74,rgb(49,76,51))
    shadow.Transparency=.54
    local edge=oval("ShadowSoft",1.04,.038,.87,rgb(45,72,27))
    edge.Transparency=.83
    local seed={part=group,diameter=diameter,body=body,shadow=shadow,edge=edge,ground=ground,
        cap=not graded and not fifth and oval("PeaShade",.978,.852,.91,rgb(83,179,42)),
        crown=not graded and not fifth and oval("PeaLight",.94,.85,.97,rgb(228,255,145)),
        glint=glint,spark=oval("PinLight",.070,.070,.068,rgb(233,249,187))}
    -- Camera-facing matte silhouette behind the seed. Does not scale the hit sphere.
    seed.ink=oval("SeedInk",1.12,1.12,.074,Elements.palette[element] and rgb(43,68,81) or rgb(49,102,25))
    if not (fifth and fifth.twin) then Elements.attach(seed,element,sphere) end
    if fifth then fifth.attach(seed,index==Combat.peaSquad.count,sphere)
    elseif index==Combat.peaSquad.count then Squad.core(seed,sphere) end
    return seed
end
-- Short tapered streaks sit behind the projectile. The sphere and its hit radius stay unchanged.
function Effects.trail(shot,s,seat)
    if not s.vx or not s.vy then return end
    shot.axis=vec(s.vx/Combat.shotSpeed,0,s.vy/Combat.shotSpeed)
    local own=s.owner==seat
    local tint=not seat and rgb(255,237,145) or own and rgb(182,240,128) or rgb(255,135,62)
    local palette=Elements.palette[shot.element]
    if palette then tint=palette.rim:Lerp(tint,.12) end
    shot.tail=sphere(shot.part,own and "FriendlyWake" or "OtherWake",vec(.28,.26,1.04),tint)
    shot.tip=sphere(shot.part,"WakeTip",vec(.086,.091,1.08),palette and palette.hot or s.burst and rgb(255,245,121) or tint)
    if shot.heart then
        shot.tip.Color=rgb(255,208,49)
        shot.tail.Size=vec(.47,.45,1.88)
        shot.tip.Size=vec(.18,.15,1.99)
    elseif s.squad and s.squad>Combat.peaSquad.seeds then
        shot.tip.Color=rgb(255,235,90)
        shot.tail.Size=vec(.32,.31,1.38)
        shot.tip.Size=vec(.13,.12,1.52)
    end
    if shot.fifth then shot.fifth.flight.track(shot,s,sphere) end
    if s.squad and s.squad>Combat.peaSquad.seeds and not (shot.fifth and shot.fifth.candy) then
        Squad.trail(shot,sphere)
    end
    -- A late observer starts at the current position without replaying old turns.
    shot.crossed=s.turns and #s.turns or 0
end

-- Each blend starts at its own last sampled point. Skip completed turns and
-- retain any pending ones across duplicate or coalesced snapshots.
function Effects.rail(shot,s,field)
    local first=(shot.crossed or 0)+1
    shot.firstTurn,shot.lastTurn=first,s.turns and #s.turns or 0
    if not s.turns or first>#s.turns then return end
    shot.rails=shot.rails or {}
    for i=first,#s.turns do
        if not shot.rails[i] then
            local r=s.turns[i]
            local x,z=Combat.toWorld(field,r.x,r.y)
            shot.rails[i]={point=vec(x,field.y+2.53,z),axis=vec(r.nx,0,r.ny)}
        end
    end
    shot.exitOffset,shot.emitter,shot.departure=nil,nil,nil
end
local function distance(a,b)
    local d=a-b
    return math.sqrt(d.X*d.X+d.Y*d.Y+d.Z*d.Z)
end
local function flightLength(shot,a,b)
    local length=0
    if shot.rails then
        for i=shot.firstTurn,shot.lastTurn do
            local point=shot.rails[i].point
            length=length+distance(a,point)
            a=point
        end
    end
    return length+distance(a,b)
end
function Effects.flight(shot,a,b,t)
    if not shot.rails or not shot.rails[shot.firstTurn] then return a:Lerp(b,t) end
    local travel=flightLength(shot,a,b)*t
    for i=shot.firstTurn,shot.lastTurn do
        local rail=shot.rails[i]
        local leg=distance(a,rail.point)
        if travel<leg then return a:Lerp(rail.point,travel/leg) end
        if shot.tail then shot.axis=rail.axis end
        if i>(shot.crossed or 0) then
            shot.turnSpark=rail.point
            shot.crossed=i
        end
        travel=travel-leg
        a=rail.point
    end
    local last=distance(a,b)
    return a:Lerp(b,last>0 and math.min(1,travel/last) or 0)
end
-- A pair of tapered strokes, reused for every turn of the same shot.
local function star(parent,name,color)
    local rays={}
    for i=1,2 do
        local p=sphere(parent,name,vec(.1,.1,.1),color)
        p.Material,p.Transparency=Enum.Material.Neon,1
        rays[i]=p
    end
    return rays
end
local function shineAt(rays,center,camera,age,size,opacity)
    local f=math.min(1,math.max(0,age/.116))
    local axes=move(center)*camera.CFrame.Rotation*turn(0,0,.31+.36*f)
    for i,p in ipairs(rays) do
        p.CFrame=axes*turn(0,0,(i-1)*pi*.5)
        p.Size=vec(.17-.14*f,(i==1 and 1.56 or 1.17)*size*(1+.52*f),.065)
        p.Transparency=1-(1-f*f)*opacity
    end
    return f==1
end
local edgeGold={rgb(243,193,50),rgb(249,148,30),rgb(228,99,22)}
local tailGold={rgb(237,199,59),rgb(248,167,39),rgb(253,139,33)}
local function bankTrail(shot,rank,d)
    if shot.element or rank<1 or rank==shot.goldRank then return end
    shot.goldRank=rank
    shot.ink.Color=shot.fifth and shot.fifth.edge or edgeGold[rank]
    if not shot.fifth then shot.ink.Size=vec(1.15,1.15,.076)*d end
    shot.tail.Color,shot.tip.Color=shot.fifth and shot.fifth.light or tailGold[rank],shot.fifth and shot.fifth.lime or rgb(255,225,96)
    shot.tail.Size=vec(.30+.028*rank,.28+.025*rank,1.12+.21*rank)*d
    shot.tip.Size=vec(.102,.097,1.04+.18*rank)*d
    if rank>=2 and not shot.sparks then
        shot.sparks={}
        for i=1,Display.count(3) do
            shot.sparks[i]=sphere(shot.part,"BankDust",vec(.111,.11,.13),shot.fifth and shot.fifth.light or rgb(254,213,64))
        end
    end
end
function Effects.spin(shot,cam,t,position)
    if not cam then return end
    local d=shot.diameter
    position=position or shot.now
    local ground=shot.ground or (position.Y-2.53)
    shot.shadow.CFrame=move(position.X,ground+.041,position.Z)
    shot.edge.CFrame=move(position.X,ground+.033,position.Z)
    if shot.axis then
        local fade=1-math.min(1,t/.046)
        local axis=shot.axis
        local path=CFrame.lookAt(position,position+axis)
        local rank=math.min(3,shot.crossed or 0)
        bankTrail(shot,rank,d)
        if not shot.fifth then
            shot.tail.CFrame=path*move(0,0,(.71+.106*rank)*d)
            shot.tip.CFrame=path*move(0,0,(1.38+.231*rank)*d)
        end
        for i,p in ipairs(shot.sparks or {}) do
            local age=(t*4.6+i/3)%1
            p.CFrame=path*move(.22*math.sin(6.28*age+i*4),.19*math.cos(7*age+i*3),(.95+1.77*age)*d)
            p.Transparency=1-Display.trail*(1-age*age)
        end
        if shot.turnSpark then
            local court=shot.court
            if court and court.seat then
                local now=os.clock()
                if now-(court.edgeTick or -1)>.093 then
                    Audio.play(court,"peaTick",now,.24+.05*rank,.87+.132*rank,"ricochet")
                    court.edgeTick=now
                end
            end
            shot.rays=shot.rays or star(shot.part,"BankStar",shot.fifth and shot.fifth.white or rgb(250,204,69))
            shot.sparkAt,shot.corner,shot.turnSpark=t,shot.turnSpark,nil
        end
        if shot.sparkAt and shineAt(shot.rays,shot.corner,cam,t-shot.sparkAt,1,Display.strength(false)) then shot.sparkAt=nil end
        if shot.crossed>=3 and not shot.golden then
            shot.golden=true
            if not shot.fifth then
                shot.tail.Color,shot.tip.Color=rgb(247,177,51),rgb(249,227,136)
                shot.tail.Material=Enum.Material.SmoothPlastic
            end
            shot.rim=star(shot.part,"BankRim",shot.fifth and shot.fifth.light or rgb(255,208,65))
            for _,p in ipairs(shot.rim) do
                p.Transparency=1
                p.Size=vec(.082,d*.61,.074)
            end
        end
        if shot.fifth then
            shot.fifth.flight.trail(shot,cam.CFrame,t,position)
        else
            shot.tail.Transparency=1-.77*(1-fade)*Display.trail
            shot.tip.Transparency=1-.44*(1-fade)*Display.trail
        end
        if shot.element then Elements.fly(shot,path,t) end
        if shot.strands then Squad.twist(shot,path,t,d,rank) end
    end
    local cf=cam.CFrame
    local angle=shot.spin+t*11
    local facing
    if shot.fifth and shot.axis then
        shot.fifth.flight.body(shot,cf,t,position)
        facing=shot.body.CFrame
    else
        facing=move(position)*cf.Rotation*turn(0,0,.045*math.sin(angle))
        -- Brief elongation along the screen-space trajectory. Never scale the
        -- collision sweep, or leave the tintable pieces stretched after launch.
        if shot.axis and (not Display.reduce and t<.07 or shot.stretching) then
            local k=Display.reduce and 0 or math.max(0,1-t/.07)^2
            local axis=cf:VectorToObjectSpace(shot.axis)
            local yaw=math.atan2(axis.Y,axis.X)
            if yaw>pi*.5 then yaw=yaw-pi elseif yaw < -pi*.5 then yaw=yaw+pi end
            shot.body.Size=vec(1+.31*k,1-.114*k,1-.114*k)*d
            facing=facing*turn(0,0,yaw*math.min(1,k*4))
            shot.stretching=k>0
        end
        shot.body.CFrame=facing
        shot.ink.CFrame=facing*move(0,0,-.105*d)
        if shot.fifth then shot.fifth.spin(shot,facing,d,t)
        elseif shot.heart then Squad.spin(shot,facing,d,angle,t) end
    end
    if shot.rim then
        for i,p in ipairs(shot.rim) do
            p.Transparency=1-.81*Display.trail
            p.CFrame=facing*turn(0,0,(i==1 and .78 or -.78)+angle)*move(d*.46,0,0)
        end
    end
    if shot.fifth then return end
    if shot.cap then
        shot.cap.CFrame=facing*move(0,-.093*d,0)
        shot.crown.CFrame=facing*move(0,.086*d,0)
    end
    -- Travel around the sphere, keeping the bright streak tangent to the surface.
    local u=-.62+.19*math.sin(angle)
    local v=.56+.11*math.cos(angle)
    local tilt=facing*turn(0,u,0)*turn(-v,0,0)
    shot.glint.CFrame=tilt*move(0,0,.501*d)*turn(0,0,-.45+.25*math.cos(angle))
    shot.spark.CFrame=tilt*move(.101*d,.104*d,.469*d)
    shot.body.Reflectance=.012+(Display.reduce and 0 or .006*math.sin(angle))
    shot.glint.Transparency=1-Display.trail
    shot.spark.Transparency=1-Display.trail
end

local leaves={Rosette=1,LeafLeft=2,LeafRear=3,LeafFar=4,LeafTip=1,LeafVein=1}
local crown={CrownLeaf=true,CrownTip=true,LeafRib=true,Curl=true,CurlTip=true}
local lip={Bell=true,BlossomBack=true,BlossomRim=true,BlossomShade=true,Mouth=true,RimGlint=true}
local function health(unit,tint)
    local bar=Instance.new("BillboardGui")
    bar.Name="Health"
    bar.Size=UDim2.fromOffset(62,9)
    bar.StudsOffsetWorldSpace=vec(0,4.08,0)
    bar.Adornee=unit.model.PrimaryPart
    bar.MaxDistance=175
    bar.AlwaysOnTop=true
    bar.Parent=unit.root
    local bg=Instance.new("Frame")
    bg.BackgroundColor3=rgb(28,55,43)
    bg.BorderSizePixel=0
    bg.Size=UDim2.fromScale(1,1)
    bg.Parent=bar
    local fill=Instance.new("Frame")
    fill.BackgroundColor3=tint
    fill.Size=UDim2.new(1,-4,1,-4)
    fill.Position=UDim2.fromOffset(2,2)
    fill.BorderSizePixel=0
    fill.Parent=bg
    -- The leading edge is always exact. Only the amber afterimage trails it.
    fill.Name,fill.ZIndex="Remaining",3
    local loss=Instance.new("Frame")
    loss.Name,loss.Position,loss.Size="FreshLoss",fill.Position,fill.Size
    loss.BorderSizePixel,loss.BackgroundColor3,loss.ZIndex=0,rgb(255,191,76),2
    loss.Visible=false
    loss.Parent=bg
    local sheen=Instance.new("Frame")
    sheen.Name,sheen.ZIndex="LeafSheen",4
    sheen.BorderSizePixel,sheen.BackgroundColor3,sheen.BackgroundTransparency=0,rgb(230,246,164),.68
    sheen.Position,sheen.Size=UDim2.fromScale(.04,.1),UDim2.fromScale(.92,.31)
    sheen.Parent=fill
    for _,obj in ipairs({bg,fill,loss,sheen}) do Instance.new("UICorner",obj).CornerRadius=UDim.new(1,0) end
    for i=1,3 do
        local nick=Instance.new("Frame")
        nick.Name,nick.ZIndex,nick.BorderSizePixel="Quarter",5,0
        nick.Position,nick.Size=UDim2.new(i*.25,-1,1,-4),UDim2.fromOffset(1,2)
        nick.BackgroundColor3,nick.BackgroundTransparency=bg.BackgroundColor3,.26
        nick.Parent=bg
    end
    unit.loss=loss
    unit.bar,unit.fill=bar,fill
    bar.Enabled=false
end
local capParts={Pastry=true,Cap=true,CapBadge=true,CapButton=true,CapDome=true,HatBill=true,HatLining=true,CapBand=true,CapTop=true}
local function bindParts(unit)
    unit.capParts,unit.capInflation=nil,nil
    local model=unit.model
    unit.parts,unit.groups,unit.mouthParts,unit.surfaces={},{},{},{}
    unit.body,unit.bodyBind,unit.bodySize,unit.muzzle=nil,nil,nil,nil
    -- Groups share the root bind frame. Motion can pivot about the stem or lip
    -- without accumulating transformations on successive network snapshots.
    for _,p in ipairs(model:GetChildren()) do
        if not unit.gourd and p:IsA("BasePart") and p~=model.PrimaryPart then
            local name=p.Name
            if name=="Pod" or name=="Hull" or name=="Head" or name=="Cheeks" then
                unit.body,unit.bodySize=p,p.Size
                if p.ClassName=="MeshPart" and p:GetAttribute("CourtFinish") then
                    unit.bodyBind=p.CFrame.Position
                end
            end
            local leaf=leaves[name]
            if leaf and p.ClassName=="Part" then
                -- The compatibility model stores each blade as several ovals.
                leaf=(p.CFrame.X<0 and 2 or 0)+(p.CFrame.Z<0 and 2 or 1)
            end
            -- A trim piece follows the plant base but never receives a torn leaf mesh.
            local trim=name=="CreamToe" or name=="SugarBead"
            local group=(leaf or trim) and "Base" or crown[name] and "Crest"
                or lip[name] and "Lip" or (name=="Stalk" or name=="StemMid" or name=="StemTip") and "Stem" or "Head"
            if not unit.groups[group] then
                local g=Instance.new("Model")
                g.Name=group
                g.Parent=model
                unit.groups[group]=g
            end
            -- The card and the rig share authored freckles, calyx and brows.
            p.Parent=unit.groups[group]
            Motion.attach(unit,p)
            if p.ClassName=="MeshPart" then unit.surfaces[#unit.surfaces+1]=p end
            if unit.kind=="Pea" and capParts[name] then
                unit.capParts=unit.capParts or {}
                table.insert(unit.capParts,{part=p,bind=p.CFrame,size=p.Size})
            end
            table.insert(unit.parts,{part=p,color=p.Color,bind=p.CFrame,leaf=leaf,crown=crown[name]})
            if lip[name] then
                table.insert(unit.mouthParts,{part=p,size=p.Size})
                if name=="Bell" or name=="Mouth" then unit.muzzle=p end
            end
        end
    end
    for _,group in pairs(unit.groups) do group.WorldPivot=model.PrimaryPart.CFrame end
    if unit.kind=="Double" and (unit.skin==2 or unit.skin==3) then
        unit.formal=require(game:GetService("ReplicatedStorage"):WaitForChild("AceWear"))
        unit.formal.bind(unit)
    end
end
-- A fast join can precede the last mesh bake. Replace just the cosmetic
-- descendants at a frame boundary, retaining the primary part, UI, pose
-- history, all hit timings and the displayed health of this same actor.
local function finishCourt(unit,switch,emergency)
    if not switch then
        if not Models.courtReady(unit.kind) then return end
        if unit.formal and not unit.formal.readyFor(unit.skin) then return end
    end
    local fresh=Models.clone(unit.kind,true,unit.skin,unit.form,nil,emergency)
    local pending=fresh:GetAttribute("AwaitCourt") or fresh:GetAttribute("AwaitSuit")
    fresh.PrimaryPart=fresh:FindFirstChild("Root")
    fresh:ScaleTo(Combat.visualScale)
    for _,group in pairs(unit.groups) do group:Destroy() end
    for _,part in ipairs(unit.faceBits or {}) do part:Destroy() end
    if unit.cleanHull then unit.cleanHull:Destroy() end
    unit.faceBits,unit.face,unit.cleanHull,unit.sculpt=nil,nil,nil,nil
    unit.shown,unit.stage,unit.noSwap=nil,nil,nil
    unit.rig.stem,unit.rig.spine,unit.rig.segments={},nil,nil
    local model=unit.model
    for _,p in ipairs(fresh:GetChildren()) do
        if p:IsA("BasePart") and p~=fresh.PrimaryPart then p.Parent=model end
    end
    fresh:Destroy()
    -- The existing root is already in world space, while replacement parts
    -- are in bind space. Re-establish the bind pivot before the next pose.
    model.PrimaryPart.CFrame=move()
    bindParts(unit)
    model:SetAttribute("AwaitCourt",nil)
    model:SetAttribute("AwaitSuit",nil)
    unit.awaitCourt=switch and not emergency and not Models.compat() and pending or nil
    unit.modelMode=Display.modelMode
end
local contactTint={rgb(38,86,60),rgb(29,74,52),rgb(24,63,42)}
-- Separate low contact under each supporting leaf from the broad canopy.
-- The shooter rosette stays fixed in world space even when its head turns.
local seats={
    Pea={.63,-.814,2.303,-2.466},
    Double={.63,-.814,2.303,-2.466},
    Melon={pi/6,pi/2,5*pi/6,7*pi/6,3*pi/2,11*pi/6},
    Husk={.68,-.68,2.27,-2.27},
    Torch={.64,-.64,2.41,-2.41}
}
local function leafShadows(unit)
    local angles=seats[unit.kind]
    if not angles then return end
    local pads={}
    local radius=unit.kind=="Melon" and .86 or unit.kind=="Double" and .87 or .78
    for j,a in ipairs(angles) do
        local span=unit.kind=="Husk" and .94 or radius*(j%2==1 and 1.66 or 1.51)
        local p=sphere(unit.root,"LeafContact",vec(span,.012,.61),rgb(18,70,49))
        p.Transparency=1
        pads[j]={part=p,seat=turn(0,a,0)*move(radius,0,0)}
    end
    unit.pads=pads
end
function Effects.rig(unit,seat,tint)
    local model=unit.model
    if Combat.plants[unit.kind].custom then unit.cast=require(game:GetService("ReplicatedStorage"):WaitForChild("GardenCast")) end
    unit.expressionInput={}
    if unit.kind=="Melon" then unit.gourd=require(game:GetService("ReplicatedStorage"):WaitForChild("Melon")) end
    Motion.bind(unit,seat)
    unit.phase=seat*1.77
    unit.life=1
    unit.modelMode=Display.modelMode
    unit.awaitCourt=Models.courtReady and (model:GetAttribute("AwaitCourt") or model:GetAttribute("AwaitSuit"))
    if not unit.cast then bindParts(unit) end
    local light=Instance.new("Highlight")
    light.Name="HitLight"
    light.Adornee=model
    -- Use a translucent coloured silhouette. Stronger accents live in the
    -- mesh at shell joints, rolled lips and folded edges, in object space.
    light.OutlineColor=unit.kind=="Nut" and rgb(102,49,25) or unit.kind=="Double" and rgb(15,66,48) or unit.kind=="Melon" and rgb(16,73,39) or rgb(39,83,30)
    light.OutlineTransparency=.16
    light.DepthMode=Enum.HighlightDepthMode.Occluded
    light.FillColor=rgb(249,255,226)
    light.FillTransparency=1
    light.Enabled=true
    light.Parent=model
    unit.light=light
    -- Keep the feathered contact patch outside the highlighted model.
    unit.footprint={}
    for i=1,3 do
        local p=sphere(unit.root,"SoftContact",vec(1,.018,1),contactTint[i])
        p.Transparency=1
        unit.footprint[i]=p
    end
    leafShadows(unit)
    health(unit,tint)
end

function Effects.sample(unit,b,time,scene,seat)
    unit.bar.Enabled=b~=nil
    if unit.kind=="Pea" and scene then Squad.sync(unit,scene,seat,b,time,scene.received,sphere) end
    if unit.kind=="Double" and scene then Drones.sync(unit,scene,b,time,sphere) end
    if scene and (unit.prison or (b and b.sealUntil)) then Drones.freeze(unit,scene,b,time,sphere) end
    if not b then return end
    local maxHP=b.maxHP or Combat.plants[unit.kind].life
    if unit.maxHP~=maxHP then unit.painted=nil end
    unit.maxHP=maxHP
    unit.confirmed=b.hp
    if unit.cast then unit.snapshot,unit.sim=b,time end
    if unit.gourd then unit.gourd.sample(unit,b,time) end
    unit.shockSnapshot=not b.sealUntil and b.stunUntil~=nil and b.stunUntil>time
    if unit.kind=="Nut" then
        unit.frontGuard,unit.backGuard=b.frontGuard,b.backGuard
        unit.matchAge=time
        unit.aegis,unit.orbitScale=b.aegis,scene and scene.field.scale or Combat.studsPerUnit
        unit.aegisLocked=b.drillHeld or b.stunUntil or b.sealUntil
        unit.pool={}
        for _,id in ipairs(b.orbs or {}) do unit.pool[id]=true end
        unit.bowling=not b.stunUntil and b.rollUntil~=nil and b.rollUntil>time
        unit.rollYaw=unit.bowling and math.atan2(b.vy,b.vx) or nil
    end
    unit.coldSnapshot=b.iceUntil~=nil and b.iceUntil>time
    unit.secondDue=b.second~=nil
    unit.summoning=b.nextSquad~=nil
    unit.followBurst=b.nextBurst~=nil
    unit.shotBlocked=b.drillHeld or b.sealUntil or b.stunUntil or b.butterUntil
    unit.speed=math.min(1.45,math.sqrt(b.vx*b.vx+b.vy*b.vy)/Combat.meleeSpeed)
    local finish=b.squadIndex==Combat.peaSquad.count and b.nextSquad
    local left=math.min(b.nextShot or math.huge,b.second or math.huge,b.nextBurst or math.huge,finish or math.huge)-time
    unit.readyPose=b.manual and not Combat.wantsShot(b,time) and not b.second and not b.nextBurst and not b.nextSquad
    local stamp=os.clock()
    if unit.cast and b.pending=="Spike" then unit.frostClock=stamp end
    unit.due=stamp+left
end
local function pulse(now,stamp,duration)
    if not stamp then return 0 end
    local f=math.max(0,math.min(1,(now-stamp)/duration))
    return math.sin(pi*f)*(1-f)*1.6
end
-- Advance the stalk, head and crown at different rates. No frame-rate dependent lerps.
local function follow(value,target,hz,dt)
    return value+(target-value)*(1-math.exp(-hz*dt))
end
-- Only the shooting client queues directional motion. Store the projectile's
-- world direction so turning after a shot cannot drag the reaction with it.
local function sway(unit,e,now,hit)
    local x,z=e.nx or 0,e.ny or 0
    local size=math.sqrt(x*x+z*z)
    if size<.0001 then return end
    local double=unit.kind=="Double"
    local heavy=e.squad==Combat.peaSquad.count
    local quick=e.burst and e.burst<Combat.peaBurst.count
    local angle=hit and (unit.kind=="Nut" and .091 or .127) or (double and .062 or heavy and .154 or quick and .069 or .096)
    local duration=hit and .218 or (double and .151 or heavy and .225 or quick and Combat.peaBurst.gap or .171)
    if hit then
        if e.boosted then angle=angle*1.28 end
        if e.element=="ice" then angle,duration=angle*.67,.14
        elseif e.element=="flame" then angle=angle*1.10
        elseif e.element=="blue" then angle,duration=angle*1.21,.226 end
        if e.drone and e.drop and e.direct and not Display.reduce then
            angle,duration=e.drone=="ice" and .135 or .175,e.drone=="ice" and .245 or .31
        end
    elseif double then
        angle=unit.followShot and .126 or .077
        duration=unit.followShot and .168 or .122
    end
    unit.sways=unit.sways or {}
    table.insert(unit.sways,{x=x/size,z=z/size,at=now+(hit and (e.doubleIndex and .010 or .027) or 0),angle=angle,duration=duration})
end

-- Rotate around the base, never translate the root. Project back into the
-- current facing frame and bound the sum of two close impacts.
local function swayFrame(unit,cf,now,heading)
    local list=unit.sways
    if not list then return cf end
    local x,z=0,0
    for i=#list,1,-1 do
        local s=list[i]
        local t=(now-s.at)/s.duration
        if t>=1 then
            table.remove(list,i)
        elseif t>0 then
            local a=s.angle*1.64*math.sin(2*pi*t)*(1-t)^2
            x,z=x+a*s.x,z+a*s.z
        end
    end
    if #list==0 then unit.sways=nil end
    local angle=math.min(.136,math.sqrt(x*x+z*z))
    if angle<.00001 then return cf end
    local yaw=math.atan2(z,x)-heading
    return cf*turn(0,-yaw,0)*turn(0,0,-angle)*turn(0,yaw,0)
end

local function smooth(t)
    t=math.min(1,math.max(0,t))
    return t*t*(3-2*t)
end

-- A few cut blades stay at the point where the plant brushed the grass.
-- Reuse the same pair, with no trail or graphic attached under the root.
local function brush(unit,position,now,speed)
    local r=unit.rig
    if speed>.55 and r.moved==now and r.distance>(r.nextBrush or 2.9+unit.phase) then
        r.nextBrush=r.distance+(unit.bowling and 2.15 or 3.81+.74*math.sin(r.distance*2.27))
        if not r.blades then
            r.blades={
                sphere(unit.root,"Clipping",vec(.086,.077,.31),rgb(157,211,64)),
                sphere(unit.root,"Clipping",vec(.06,.061,.22),rgb(197,224,88))
            }
        end
        local back=vec(-r.dirX,0,-r.dirZ)
        local side=vec(back.Z,0,-back.X)*math.sin(r.distance*1.71)
        r.brushed,r.back,r.side=now,back,side
        r.at=position+back*.87+side*.54
    end
    if not r.brushed then return end
    local t=math.min(1,(now-r.brushed)/.19)
    for i,p in ipairs(r.blades) do
        local pos=r.at+r.back*(t*.43)+r.side*(i==1 and t*.34 or -.22*t)
            +vec(0,.045+(i==1 and 1.01 or .73)*t*(1-t),0)
        p.CFrame=CFrame.lookAt(pos,pos+r.back+r.side*(i-.75))*turn(2.6*t+i,0,0)
        p.Transparency=.16+.84*t*t
    end
    if t>=1 then r.brushed=nil end
end

-- The displaced grass starts at the contact patch, independent of aim.
-- Two small tufts alternate sides and die in place, even on a quick bank.
local function wake(unit,position,now,speed)
    local r=unit.rig
    if unit.bowling and not unit.finished and speed>.3 and r.moved==now then
        if not r.wake then
            r.wake={}
            for j=1,4 do
                local p=sphere(unit.root,"HuskWake",vec(.14,.11,.56),j%2==0 and rgb(241,214,123) or rgb(193,224,82))
                p.Transparency=1
                r.wake[j]={blade=p}
            end
        end
        if not r.toss or now-r.toss>.056 then
            r.toss=now
            r.tuft=(r.tuft or 0)%4+1
            local w=r.wake[r.tuft]
            w.t,w.pos=now,position
            w.back=vec(-r.dirX,0,-r.dirZ)
            w.side=vec(w.back.Z,0,-w.back.X)*(r.tuft%2==0 and 1 or -1)
        end
    end
    for _,w in ipairs(r.wake or {}) do
        if w.t then
            local t=math.min(1,(now-w.t)/.205)
            local p=w.pos+w.back*(.46+.78*t)+w.side*(.42+.51*t)+vec(0,.085+1.95*t*(1-t),0)
            w.blade.CFrame=CFrame.lookAt(p,p+w.back+w.side*.3)*turn(.65-1.35*t,0,0)
            w.blade.Transparency=.24+.76*t*t
            if t>=1 then w.t=nil end
        end
    end
end

-- A soft canopy offset, a mid shadow and a small contact core. Ground is
-- independent of flying and tumbling joints, including on the scripted stage.
local widths={Pea=3.22,Double=3.32,Nut=2.72,Melon=3.52,Husk=3.63,Torch=3.21}
local function ground(unit,cf,lift,press)
    local floor=unit.now and unit.now.Y or cf.Y
    local height=math.max(0,cf.Y-floor+lift)
    local air=math.min(1,height*.38)
    local width=(widths[unit.kind] or 3.05)*(1+.29*press)/(1+.104*height)
    local yaw=(unit.bowling and unit.rollYaw or unit.kind=="Husk" and unit.facing) or 0
    local stretch=unit.bowling and .21 or unit.kind=="Husk" and .16 or 0
    -- The dark core stays near the roots. A light outer lobe follows the
    -- upper body, so direction changes never turn the ground lighting.
    for i,p in ipairs(unit.footprint) do
        local span=width*(1.44-.294*i)
        local d=(3-i)*.091+.025
        local alpha=(.022+.055*i)*(1-air*(.34+.19*i))
        local x=cf.X+d+(unit.shadowX or 0)
        local z=cf.Z+d*.72+(unit.shadowZ or 0)
        p.Size=vec(span*(1+stretch),.016,span*(.84-stretch*.28))
        p.CFrame=move(x,floor-.05+.007*i,z)*turn(0,-yaw,0)
        p.Transparency=1-alpha
    end
    if unit.pads then
        local fixed=unit.kind=="Pea" or unit.kind=="Double"
        local low=move(cf.X+(unit.shadowX or 0),floor-.044,cf.Z+(unit.shadowZ or 0))
        local base=low*(fixed and unit.rig.base or cf.Rotation)
        local strength=Display.sparse and 0 or math.max(0,1-height*2.7)*(.146+.094*press)
        for j,pad in ipairs(unit.pads) do
            local part=pad.part
            if strength>0 then
                local load=Display.reduce and 0 or (unit.swayLift or 0)*(j%2==0 and .32 or -.32)
                part.CFrame=base*pad.seat
                part.Transparency=1-math.min(.29,strength*(1+load))
            elseif part.Transparency<1 then part.Transparency=1 end
        end
    end
end

-- Delayed recoil in leaf tips and crowns. Short individual taps settle
-- before the following shot. A heavy hit has a longer, two-part recovery.
local function weight(unit,now,dt)
    local playing=not unit.finished and not unit.showPose and unit.life>0
    local tired=playing and smooth((.38-unit.life)/.28) or 0
    unit.fatigue=follow(unit.fatigue or 0,tired,7,dt)
    local motion=playing and not Display.reduce
    unit.pant=motion and unit.fatigue*math.sin((now+unit.phase)*6.7) or 0
    unit.springBack=0
    if motion and unit.blowAt then
        local t=now-unit.blowAt
        local heavy=unit.blowPower
        local start=heavy>1 and .081 or .049
        unit.springBack=heavy*(pulse(t,start,.179)-.41*pulse(t,start+.127,.174))
    end
    unit.shadowX,unit.shadowZ,unit.shadowLift,unit.shadowPress=0,0,0,0
end

local function frostLight(unit,now)
    if not unit.frostFlash or not unit.light then return end
    local x=(now-unit.frostFlash)/unit.flashDuration
    if x>=1 or unit.showPose then unit.frostFlash=nil return end
    unit.light.FillColor=unit.guardColor
    unit.light.FillTransparency=1-unit.flashOpacity*Display.strength(unit.flashHeavy)*(1-x*x)
end
function Effects.pose(unit,cf,now,isWinner)
    if unit.lossAt then
        local f=Display.reduce and 1 or smooth((now-unit.lossAt-.074)/.206)
        if f>=1 or unit.showPose then
            unit.lossAt,unit.lossFraction=nil,nil
            unit.loss.Visible=false
        elseif f>0 then
            local v=unit.lossFrom+(unit.life-unit.lossFrom)*f
            unit.lossFraction=v
            unit.loss.Size=UDim2.new(v,-4*v,1,-4)
        end
    end
    local dt=math.min(.06,math.max(0,now-(unit.poseTime or now)))
    unit.poseTime=now
    weight(unit,now,dt)
    -- One displacement sample per rendered actor, including the rigs
    -- that return early. The simulation and aiming coordinates stay fixed.
    local speed=Motion.travel(unit,cf.Position,now,dt,Display.reduce or isWinner or unit.life<=0)
    if isWinner or unit.life<=0 then speed=0 end
    if unit.press and unit.press.style and not Display.reduce then
        local axis,lean,lift,slide=Feedback.recoil(unit,now)
        if axis then
            local yaw=axis-(unit.facing or unit.angle)
            cf=move(math.cos(axis)*slide,lift,math.sin(axis)*slide)*cf
                *turn(0,-yaw,0)*turn(0,0,-lean)*turn(0,yaw,0)
        end
    end
    if unit.goldStrike then
        local age=now-unit.goldStrike.at
        if age>=.34 or Display.reduce or unit.showPose then
            unit.goldStrike=nil
        else
            local f=math.max(0,(age-.06)/.28)
            local yaw=unit.goldStrike.heading-(unit.facing or unit.angle)
            local lean=-.151*math.cos(f*5.29)*(1-f)^2
            cf=move(0,.16*math.sin(pi*f)*(1-f),0)*cf*turn(0,-yaw,0)*turn(0,0,lean)*turn(0,yaw,0)
        end
    end
    if unit.shellReaction then
        local angle,lean,rise=Feedback.shellPose(unit,now)
        if angle and not Display.reduce then
            local yaw=angle-(unit.facing or unit.angle)
            cf=move(0,rise,0)*cf*turn(0,-yaw,0)*turn(0,0,-lean)*turn(0,yaw,0)
        end
    end
    -- Project each card's edge onto the receiver before any rig-specific
    -- early return. The combat centre and barrel direction stay unchanged.
    local nick=unit.cardNick
    if nick then
        local t=now-nick.at
        if t>=.136 or Display.reduce or unit.showPose then
            unit.cardNick=nil
        else
            local amount=nick.scale*(pulse(t,0,.074)-.42*pulse(t,.056,.08))
            local yaw=nick.angle-(unit.facing or unit.angle)
            cf=move(0,nick.sign*amount*.034,0)*cf*turn(0,-yaw,0)*turn(0,0,-.049*amount)*turn(0,yaw,0)
        end
    end
    local cardPulse=unit.acePulse
    if cardPulse then
        local f=math.clamp((now-cardPulse.at)/.132,0,1)
        local a=Display.reduce and 0 or (1-f)^2*math.min(1,Display.peak)
        unit.light.OutlineColor=cardPulse.base:Lerp(cardPulse.color,a)
        if unit.cast or unit.gourd then cf=cf*move(-.078*a,-.064*math.sin(pi*f)*a,0) end
        if f>=1 then unit.acePulse=nil end
    end
    if unit.cast then
        if unit.kind=="Torch" then
            local b=unit.snapshot
            local inRange=b and (b.manual or unit.opposite and unit.now and
                (unit.opposite-unit.now).Magnitude<=Combat.dragon.reach*Combat.studsPerUnit)
            unit.breathDue=inRange and not unit.finished and not unit.showPose and not b.pending
                and not b.stunUntil and not b.butterUntil and Combat.wantsShot(b,unit.sim)
                and unit.due or nil
        end
        Orbs.draw(unit,cf.Position,now,dt)
        unit.cast.pose(unit.model,cf,now,unit,Display.reduce)
        frostLight(unit,now)
        ground(unit,cf,unit.shadowLift,unit.shadowPress)
        return
    end
    if not unit.gourd and not unit.exitParts then
        if unit.modelMode~=Display.modelMode then
            unit.repairedShell,unit.retryShell=nil,nil
            finishCourt(unit,true)
        elseif unit.awaitCourt then
            finishCourt(unit)
        end
        -- Keep all authored meshes (including leaves and costumes) under
        -- observation. Do not touch intentional damage stages or debris.
        if not unit.nextShellCheck or now>=unit.nextShellCheck or now<unit.nextShellCheck-1 then
            unit.nextShellCheck=now+.36
            local lost=(unit.body and not unit.body.Parent) or (unit.muzzle and not unit.muzzle.Parent)
            for _,surface in ipairs(unit.surfaces) do
                if not surface.Parent or not Models.usable(surface) then lost=true break end
            end
            if lost then
                local repeatLoss=unit.repairedShell and now<unit.repairedShell
                finishCourt(unit,true,repeatLoss)
                unit.repairedShell=now+3
                unit.retryShell=repeatLoss and now+1.25 or nil
            elseif unit.retryShell and (now>=unit.retryShell or now<unit.retryShell-2) and not Models.compat() then
                unit.retryShell,unit.repairedShell=nil,nil
                finishCourt(unit,true)
            end
        end
    end
    if unit.gourd then
        Orbs.draw(unit,cf.Position,now,dt)
        unit.gourd.pose(unit,cf,now,isWinner)
        frostLight(unit,now)
        ground(unit,cf,unit.shadowLift,unit.shadowPress)
        return
    end
    local t=now+unit.phase
    local nut=unit.kind=="Nut"
    local force=unit.force or 0
    local double=unit.kind=="Double"
    local age=unit.impact and now-unit.impact or 1
    local shock=pulse(now,unit.impact,nut and .116 or double and .072 or .09)*force
    local release=pulse(age,nut and .071 or double and .042 or .057,
        nut and .194 or double and .124 or .177)*force
    local rebound=pulse(age,nut and .156 or double and .113 or .148,
        nut and .123 or double and .085 or .128)*force
    local volley=unit.volley and 1-smooth((now-unit.volley-Combat.peaBurst.gap)/.12) or 0
    local quick=double or volley>0
    local finishPair=double and unit.followShot
    local kick=pulse(now,unit.fire,finishPair and .103 or double and .076 or quick and .089 or .098)
    local recover=pulse(now,unit.fire and unit.fire+(finishPair and .062 or quick and .048 or .056),
        finishPair and .128 or double and .072 or quick and .096 or .128)
    local pressure,axis,lag=Feedback.sample(unit,now)
    local vertical=unit.press and unit.press.vertical
    if Display.reduce then pressure,lag=pressure*.46,lag*.46 end
    local hurt=pulse(now,unit.hit,unit.peaHit and .092 or .13)
    local uncoil=pulse(now,unit.hit and unit.hit+.06,nut and .151 or .126)
    local spring=pulse(now,unit.start,.31)
    local pea=unit.kind=="Pea"
    local focus=pea and Squad.focus(unit,now) or 0
    local cannon=unit.cannonAt and pulse(now,unit.cannonAt,.215) or 0
    local wilt=nut and 0 or smooth((.76-unit.life)/.56)
    local still=(not unit.finished and (unit.speed or 0)<.08) and 1 or 0
    -- Smoothly varying intervals, never a random value per render frame.
    local listen=still*math.max(0,math.sin(t*1.133+.77*math.sin(t*.51)))^10
    local sniff=still*math.max(0,math.sin(t*1.59+.8*math.sin(t*.82)))^14
    local tempo=double and 3.12 or nut and 2.73 or 3.6
    local breath=math.sin(tempo*(1+.24*wilt)*t+.32*math.sin(1.7*t))*(1+.45*listen)
    breath=breath*(1-wilt)+wilt*math.sin(t*6.01)*(1+.27*wilt)+.41*unit.pant
    if Display.reduce then breath=breath*.23 end
    local left=(unit.due or math.huge)-now
    local prep,seal,open=0,0,0
    if not nut and unit.readyPose and not unit.finished and left<.17 then
        prep=.39*smooth((.17-left)/.16)
    elseif not nut and not unit.finished and left>=-.065 then
        -- Shape the intake and release separately. Start opening BEFORE the
        -- expected shot; the server still owns the exact release and flight.
        local lead=double and not unit.secondDue and .171 or quick and .117 or .18
        local phase=1-left/lead
        prep=smooth(phase/.61)
        open=smooth((phase-.64)/.316)
        seal=smooth((phase-.23)/.34)*(1-open)
        if left<0 then
            local wait=1-smooth(-left/.065)
            prep,open=prep*wait,open*wait
        end
    end
    if unit.fire then
        local dtFire=now-unit.fire
        local releaseTime=quick and .046 or .074
        prep=math.max(prep,(unit.charged or 0)*(1-smooth(dtFire/(double and .034 or .055))))
        -- Missing a wind-up frame must never leave the bell shut on a shot.
        open=math.max(open,1-smooth(dtFire/releaseTime))
        if dtFire<releaseTime then seal=0 end
    end
    -- Stay inflated during the seedlings' shots. Only the parent fires the finisher.
    prep=math.max(prep,.72*volley,unit.summoning and .79 or 0)
    seal=seal*(1-.40*volley)
    -- One intake for the pair. Hold a little air, close briefly between
    -- releases, then allow the heavier second impulse to settle.
    if double and unit.secondDue and unit.fire then
        prep=math.max(prep,.48*(1-smooth((now-unit.fire-.115)/.065)))
    end
    local stroke
    if pea and not (Display.reduce or unit.showPose or unit.finished or unit.shotBlocked or unit.life<=0) then
        unit.rig.stroke=unit.rig.stroke or {}
        stroke=Motion.peaStroke(unit.rig.stroke,left,unit.fire and now-unit.fire or math.huge,
            unit.rapidShot,unit.goldShot,unit.readyPose,unit.followBurst,unit.fifth)
        prep=math.max(stroke.pre,unit.readyPose and .32*prep or 0,.47*volley,unit.summoning and .69 or 0)
        seal=stroke.pre
        open=math.min(1,math.max(open,stroke.fire))
    end
    unit.prep=prep
    brush(unit,cf.Position,now,unit.finished and 0 or speed)
    local cue=unit.showPose
    if not cue or not cue.intro or cue.intro>=.54 then
        Orbs.draw(unit,cf.Position,now,dt)
    end
    local heading=unit.facing or unit.angle
    local run,side=Motion.flex(unit,cf,speed,dt)
    local drag=unit.stemTilt-unit.headTilt
    unit.curl=follow(unit.curl or 0,.88*kick-.43*recover,double and 18 or 12,dt)
    unit.sweep=follow(unit.sweep or 0,unit.bank or 0,double and 15 or 10,dt)
    local hop,settle,shiftX,shiftZ=0,0,0,0
    local phase,beat
    local brace=0
    if nut then
        wake(unit,cf.Position,now,speed)
        brace=follow(unit.brace or 0,unit.primed and not unit.finished and 1 or 0,unit.primed and 21 or 42,dt)
        if brace<.001 then brace=0 end
        unit.brace=brace
        local rig=unit.rig
        phase=(rig.roll or .27)*2*pi
        beat=math.sin(phase)
        hop=.056*beat^2*rig.weight*(1-.83*brace)
        if unit.bowling then
            hop=.026*math.sin(rig.arc or 0)^2+.145*pulse(now,unit.rollStart,.152)+.088*release
        end
        settle=(1-math.abs(beat))^4*math.min(1,speed)
        local bank=beat*rig.weight*.047*(1-brace)
        shiftX,shiftZ=-(rig.dirZ or 0)*bank,(rig.dirX or 1)*bank
    end
    unit.bank=follow(unit.bank or 0,unit.turnLoad or 0,nut and 11 or 19,dt)
    -- A locked impact, a short recoil, then a weighted landing. Animation
    -- offsets never change the authoritative root or the pointing direction.
    local endAge=unit.finishAt and now-unit.finishAt or -1
    local popUp=pulse(endAge,.15,.244)
    local drop=pulse(endAge,.382,.171)
    if isWinner and not unit.victoryAt then unit.victoryAt=now end
    local winAge=isWinner and now-unit.victoryAt or -1
    local cheer=pulse(winAge,.042,.36)+.52*pulse(winAge,.404,.28)
    local lift=(nut and .25 or .52)*popUp+(nut and .46 or .65)*cheer+spring*.32+hop
        +(nut and .05 or double and .096 or .139)*release-.028*rebound
    if unit.life<=0 then unit.deathAt=unit.deathAt or now else unit.deathAt=nil end
    local fall=unit.finishAt and smooth((endAge-.282)/.22)
        or unit.deathAt and smooth((now-unit.deathAt)/.48) or 0
    if cue then fall=0 end
    local dx,dz=unit.dx or 0,unit.dz or 0
    local push=shock*(nut and .07 or double and .127 or .155)-release*.052+rebound*.017
    local posed=swayFrame(unit,cf,now,heading)
    local base=move(dx*push+shiftX,0,dz*push+shiftZ)*posed
        *move(0,lift+.042,0)*turn(0,0,fall*(nut and 1.22 or -.72))
    local pitch=unit.headTilt*(nut and -.07 or .132)
    if not nut then
        pitch=pitch+(isWinner and (double and .17 or .092) or 0)+(Display.reduce and 0 or .032*wilt*math.sin(t*11))
    end
    local roll=-unit.sideTilt*.143+.196*unit.bank
    if nut then
        local rock=unit.bowling and .014*beat or (.126*beat+.031*math.sin(phase*2))*(1-brace)
        pitch=pitch-rock*run+.029*beat*speed+.105*brace
        roll=roll+rock*side+.048*math.cos(phase)*speed*(1-brace)
    end
    local compression=.076*brace+(nut and .081 or double and .125 or .156)*shock
        -(nut and .024 or .061)*release+.016*rebound
        +(nut and .025 or unit.heavyHit and .062 or .051)*hurt-.017*uncoil
    if unit.cardNick then
        compression=compression+.026*unit.cardNick.scale*pulse(now,unit.cardNick.at,.088)
    end
    if unit.acePulse and not Display.reduce and not unit.showPose then
        local at=unit.acePulse.at
        compression=compression+.052*pulse(now,at,.075)-.024*pulse(now,at+.055,.083)
    end
    if unit.bodyBind and not Display.reduce then
        -- A held guard braces, compresses, then lets the shell spring back.
        local blocked=nut and pulse(now,unit.guardAt,.114) or 0
        local relief=nut and pulse(now,unit.guardAt and unit.guardAt+.091,.151) or 0
        compression=compression+.082*blocked-.039*relief+.027*settle*unit.rig.weight
        if not nut then compression=compression-.012*breath end
    end
    local bend=(shock-.51*release+.14*rebound)*(nut and .72 or double and .85 or 1)
    local incoming=unit.impactHeading or 0
    pitch=pitch-.124*bend*math.cos(incoming-heading)
    roll=roll+.124*bend*math.sin(incoming-heading)
    if double then
        -- Store the first impulse in the cheeks and let the neck settle
        -- on the second release. The base and collision centre stay fixed.
        compression=compression+.048*seal-.032*kick+.023*recover
    end
    if not cue then
        -- Settle in the opposite direction once the peak compression is over.
        compression=compression-(nut and .017 or .038)*unit.springBack
        pitch=pitch+(nut and .019 or .049)*unit.springBack*math.cos((unit.blowAngle or 0)-heading)
            +.034*unit.pant
        roll=roll-.047*unit.springBack*math.sin((unit.blowAngle or 0)-heading)
    end
    local slam=unit.press and unit.press.airstrike
    local frozen=slam and unit.press.style=="ice"
    local tilt=pressure*(vertical and .026 or nut and .058 or frozen and .047 or slam and .13 or double and .168 or .204)
    if nut then
        roll=roll+.19*popUp-.076*drop+.082*cheer
    else
        pitch=pitch+.18*popUp-.16*drop+.23*cheer
    end
    pitch=pitch-tilt*math.cos(axis-heading)
    roll=roll+tilt*math.sin(axis-heading)
    if nut then roll=roll+.036*lag*math.sin(now*94) end
    compression=math.min(.254,compression+pressure*(vertical and (nut and .074 or .159) or slam and (nut and .073 or .121) or nut and .045 or .117)
        +(nut and .049 or .105)*drop-.048*popUp-.041*cheer)
    -- Project contact onto the model axes. The soft cheek compresses along
    -- the incoming normal and bulges across it without moving the root.
    local dent=(nut or vertical or slam) and 0 or pressure*(double and .114 or .126)
    local frontal=math.cos(axis-heading)^2
    if cue then compression=math.min(.32,compression+cue.squash) end
    if stroke then compression=compression+stroke.squash end
    if unit.solarDent then compression=math.clamp(compression+unit.solarDent*(nut and .62 or 1),-.12,.32) end
    local squash=1-compression
    local landing=pulse(age,.087,.15)*force
    unit.shadowX,unit.shadowZ=base.X-cf.X,base.Z-cf.Z
    ground(unit,cf,lift,compression+.21*landing+.042*prep)
    local accent=unit.accent or 1
    local lean=pitch-.024*breath+(nut and 0 or .058*prep-.024*open+.037*drag-.101*wilt+.068*listen-.109*fall)
    if cue then lean=lean+cue.tilt end
    roll=roll+(nut and 0 or .093*listen)
    local flex=double and .91 or 1
    local aperture=1+flex*(-.348*seal+.132*open+.031*kick*accent-.041*recover-.054*sniff)+.013*breath
    local length=1+flex*(-.115*seal+.057*open+.059*kick*accent-.031*recover)
    if stroke then
        length=1+stroke.stretch
        aperture=1+stroke.flare+.013*breath-.035*sniff
    elseif pea then
        length=length+.027*kick-.014*recover
        aperture=aperture+.036*open
    end
    if double then
        aperture=aperture+.059*open-.048*seal+.019*kick*accent
        length=length+.065*kick*accent-.038*recover
    end
    if cue then aperture=aperture+cue.mouth length=length+cue.mouth*.42 end
    local cheek=(pea and .165 or .155)*prep*(1-.54*open)*(double and 1 or accent)+.055*volley
    length=length-.073*pressure-.30*dent*frontal
    local height=nut and 1.51 or 2.43
    local drive=Display.reduce and .34 or 1
    local thrust=-.148*brace-(pea and .156 or .163)*prep*(1-.82*open)+.071*kick
    if stroke then
        thrust=stroke.push-.148*brace
        lean=lean-.058*prep+.024*open+stroke.pitch
        cheek=stroke.swell+.049*volley+(unit.readyPose and .091*prep or 0)
    end
    if focus>0 or cannon>0 then
        cheek=cheek+drive*(focus*.18+cannon*.06)
        aperture=aperture+drive*(.18*focus+.31*cannon)
        lean=lean+drive*(.11*focus+.175*cannon)
        thrust=thrust-drive*(.23*focus+.33*cannon)
    end
    if not nut and not stroke then
        local snapBack=pulse(now,unit.fire and unit.fire+.036,quick and .087 or .119)
        thrust=thrust+drive*((finishPair and .096 or .053)*kick-(finishPair and .139 or unit.goldShot and .24 or quick and .084 or .116)*snapBack)
    end
    if double then thrust=thrust+.072*kick*accent-.045*recover end
    if unit.formal and not Display.reduce and not cue then
        thrust=thrust+.091*kick*accent-.056*prep-.036*recover
        lean=lean+.047*prep-.074*kick*accent
        roll=roll+(finishPair and -.041 or .031)*kick
        cheek=cheek*.63
    end
    if not nut and not cue and not Display.reduce and not stroke then
        local tail=pulse(now,unit.fire and unit.fire+(quick and .067 or .106),quick and .089 or .151)
        thrust=thrust+(finishPair and .086 or quick and .037 or .069)*tail-.084*seal
        lean=lean+.055*open-.038*tail
    end
    local soft=1-math.min(1,prep+open+shock+kick+pressure)
    local rise=unit.swayLift*soft*(pea and .098 or .058)
    if stroke then rise=rise+stroke.lift+height*.55*stroke.squash-.04*prep end
    local head=base*move(thrust,height*(1-compression*.55)+(pea and .055 or .036)*breath+(pea and .04 or -.086)*prep-.043*settle-(double and .046 or 0)-.186*wilt+rise-(nut and 0 or .68*fall),0)
        *turn(roll,0,lean)*move(0,-height,0)
    if nut then
        head=Motion.bowling(unit,head,now)
    else
        head=head*move(-.144*unit.headTilt,0,-.142*unit.sideTilt)
    end
    if pressure~=0 or lag~=0 then
        local pushBack=(pressure+.38*lag)*(vertical and .021 or frozen and .034 or nut and .053 or double and .132 or .17)
        head=move(math.cos(axis)*pushBack,lag*(nut and .028 or .112),math.sin(axis)*pushBack)*head
    end
    local fold
    head,length,fold=Motion.clearance(unit,cf,head,length,aperture)
    local g=unit.groups
    unit.model.PrimaryPart.CFrame=cf
    if g.Head then g.Head:PivotTo(head) end
    if g.Base then Motion.rosette(unit,cf.Position) end
    if g.Stem then Motion.stem(unit,cf,head,prep,shock) end
    if g.Crest then
        local flickTime=unit.fire and unit.fire+(pea and .034 or .026)
        local toss=pulse(now,flickTime,pea and .156 or finishPair and .132 or .086)
        local flick=pea and (-.36*prep+.31*toss-.15*recover+.083*breath-.18*unit.curl)
            or (.039*breath-.196*prep-.21*unit.curl+.282*toss*accent-.142*recover)
        if stroke then flick=stroke.crest+.083*breath-.18*unit.curl end
        if unit.bodyBind and not Display.reduce then
            flick=flick+(pea and .231 or .168)*(unit.headTilt-unit.crestTilt)
                +(pea and .057 or .028)*math.sin(t*3.24+.52)*still
        end
        flick=flick-.21*unit.crestTilt+.14*(unit.headTilt-unit.crestTilt)+lag*(double and .62 or .49)
            +.124*pulse(now,unit.hit and unit.hit+.127,.164)*(unit.heavyHit and 1 or .48)
        flick=flick+.112*unit.springBack-.091*unit.pant+(pea and .19 or .124)*unit.swayTip*(.45+.55*soft)
        if cue then flick=flick+cue.flick end
        local twist=-.3*unit.sweep-.14*unit.bank+.12*sniff-.22*unit.crestSide
        flick=flick-.32*popUp+.25*drop+.29*cheer+.15*sniff+.59*wilt-1.27*fold+.15*toss*(accent-1)
        g.Crest:PivotTo(head*move(-.84,2.55,0)*turn(0,twist,flick+.17*release-.09*shock)*move(.84,-2.55,0))
    end
    if g.Lip then
        -- Scale the actual hollow bell, including its throat. The rear collar
        -- stays inside the cheek as the front edge draws in and springs open.
        for _,item in ipairs(unit.mouthParts) do
            local s=item.size
            item.part.Size=vec(s.X*length,s.Y*aperture,s.Z*(1+(aperture-1)*.69+cheek*.61))
        end
        g.Lip:PivotTo(head*move(.46*(length-1)-.24*cheek,.084*cheek,0))
    end
    local body=unit.body
    if body and (unit.bodyBind or cue or popUp>0 or drop>0 or cheer>0 or unit.press or brace>0 or age<.32 or unit.deforming or hurt>0 or uncoil>0 or prep>0 or kick>0) then
        local size=unit.bodySize
        local cross=dent*(1-2*frontal)
        body.Size=vec(size.X*(1+compression*.53+.028*kick-.022*prep+cross),
            size.Y*(squash+.45*cheek),size.Z*(1+compression*.46+cheek-cross))
        if unit.formal and unit.bodyBind then body.Size=body.Size*vec(.99,.954,.94) end
        unit.deforming=math.abs(compression)+prep+kick+hurt+uncoil>.0001
    end
    -- The cap moves as a unit as the pod swells. Read the original offsets
    -- every frame, including the first neutral frame after a hit or grip.
    local intake=stroke and stroke.pre or 0
    local lag=stroke and stroke.cap or 0
    if unit.capParts and (intake>0 or lag~=0 or unit.capInflation) then
        local hat=head*move(lag,(unit.fifth and .15 or .13)*intake+math.abs(lag)*.36,0)
        if lag~=0 then hat=hat*move(-.12,3.15,0)*turn(0,0,-lag*.57)*move(.12,-3.15,0) end
        local width=(unit.fifth and .20 or .163)*intake
        for _,piece in ipairs(unit.capParts) do
            local v=piece.size
            if piece.part.Name=="Cap" or piece.part.Name=="CapDome" then
                piece.part.Size=vec(v.X,v.Y,v.Z*(1+width))
            end
            local bounce=unit.candyWear and (piece.part:GetAttribute("Wobble") or 0) or 0
            local slack=bounce>.7 and .037 or .018
            local jolt=bounce*(lag*.61+.042*intake+math.sin((now-(unit.fire or now))*52)*slack*kick)
            piece.part.CFrame=hat*move(-jolt,.51*math.abs(jolt),piece.bind.Z*width)*piece.bind*turn(0,0,jolt*.7)
        end
        unit.capInflation=intake>0 or lag~=0
    end
    local input=unit.expressionInput
    input.intake=intake
    input.gaze=unit.targetAngle and math.sin(unit.targetAngle-heading) or .66*listen-.55*sniff
    input.prep,input.seal,input.kick,input.open=prep,seal,kick,open
    input.volley,input.cheek,input.compression=volley,cheek,compression
    local proud=pulse(now,unit.flourish,.32)
    -- The physical hit always restarts motion. A second pea cannot restart the light.
    local elapsed=unit.flashAt and now-unit.flashAt or 1
    local duration=unit.flashDuration or .105
    local strength=Display.strength(unit.flashHeavy)
    local flash=elapsed<duration and strength>0
    unit.light.OutlineTransparency=.16+.14*proud
    if flash then
        local palette=Elements.palette[unit.hitElement]
        unit.light.FillColor=unit.hitElement=="thunder" and rgb(207,174,255) or unit.guardColor or palette and palette.hot or unit.receivedHit and rgb(255,143,99) or nut and rgb(246,211,117) or double and rgb(145,228,81) or rgb(192,237,84)
        unit.light.FillTransparency=1-unit.flashOpacity*strength*(1-(elapsed/duration)^2)
    elseif unit.chilled then
        unit.light.FillColor=rgb(37,176,255)
        unit.light.FillTransparency=.50+(Display.reduce and 0 or .042*math.sin(t*5))
    elseif (focus>0 or cannon>0) and Display.peak>0 then
        unit.light.FillColor=unit.candy and unit.candy.light or unit.fifth and unit.fifth.light or rgb(255,217,52)
        unit.light.FillTransparency=1-math.max(focus,cannon)*.52*Display.strength(true)
    elseif volley>0 and Display.peak>0 then
        unit.light.FillColor=unit.candy and unit.candy.light or rgb(218,255,82)
        unit.light.FillTransparency=1-volley*(.15+.12*kick)*Display.strength(false)
    else
        unit.light.FillTransparency=1
    end
    local stage=Wear.draw(unit,head,cf,now,isWinner,sphere)
    if unit.formal then unit.formal.pose(unit,head,now,kick,speed,prep) end
    -- A short warm flush belongs to the cheek and bell only. Keep the hat, eyes
    -- and foliage intact, and always give an incoming hit or freeze priority.
    local flush=stroke and unit.fifth and not unit.candy and not flash and not unit.chilled and math.floor(stroke.flush*16+.5) or 0
    if unit.flush~=flush or unit.flash~=flash or (flash and unit.flashScale~=strength) or unit.stage~=stage or unit.paintedCold~=unit.chilled then
        unit.flush=flush
        for _,item in ipairs(unit.parts) do
            local p=item.part
            local color=item.color
            if not nut and stage>0 then
                if item.leaf or item.crown then
                    if unit.candyWear then
                        -- Preserve the flavour and the icing on worn leaves.
                        local edge=unit.candyWear.edge:Lerp(unit.candyWear.light,.55)
                        color=color:Lerp(edge,stage*(item.torn and .103 or .043))
                    else
                        local tiredLeaf=item.leaf==2 or item.leaf==3
                        color=color:Lerp(tiredLeaf and rgb(224,155,65) or rgb(201,197,119),stage*(tiredLeaf and .19 or .118))
                    end
                elseif p==body then
                    color=unit.candyWear and color:Lerp(unit.candyWear.light,stage*.056) or color:Lerp(rgb(222,184,133),stage*.082)
                end
            end
            if flush>0 and (p==body or lip[p.Name] or p.Name=="CheekShade" or p.Name=="PodNeck" or p.Name=="PodThroat") then
                local target=p.ClassName=="MeshPart" and rgb(255,111,87) or rgb(235,106,50)
                if unit.fifth and p==body then target=target:Lerp(item.color,.16) end
                if lip[p.Name] then target=target:Lerp(item.color,unit.fifth and .62 or .33) end
                if p.Name~="Mouth" then color=color:Lerp(target,math.min(1,flush/16)) end
            end
            if unit.chilled then color=color:Lerp(rgb(76,197,255),.5) end
            p.Color=flash and color:Lerp(unit.light.FillColor,.23*strength) or color
        end
        unit.flashScale=strength
        unit.flash,unit.stage,unit.paintedCold=flash,stage,unit.chilled
    end
end

-- Allocate one burst per resolved contact. A ram has its own damage event,
-- so the shared collision only contributes a few small shell fragments.
local blueHits={Flare=true,Ember=true,Wyrm=true,Scorch=true,DragonBurst=true,
    SerpentHit=true,SerpentImpact=true,PearlHit=true}
local function blueFire(scene,e)
    if not blueHits[e.fx] or e.kind~="hit" then return false end
    local owner=scene.actors[3-e.seat]
    return owner and owner.torchFive or false
end
local blueSpray={rgb(66,179,255),rgb(43,98,238),rgb(155,236,255),rgb(45,61,182)}
local function burst(scene,e,now,shell,count,bank,muted,audible,combo)
    combo=combo or count
    local damage=e.amount~=nil
    local azure=blueFire(scene,e)
    local juice=e.kind=="hit"
    local style=Elements.palette[e.element]
    local target=scene.actors and scene.actors[e.seat]
    local shooter=juice and (e.shotId or e.drone) and scene.actors and scene.actors[3-e.seat]
    local fifth=shooter and (shooter.candy or shooter.fifth)
    local kind=target and target.kind or (shell and "Nut" or "Pea")
    local level=Juice.level(e,bank or 0,count or 0)
    if e.aegis then level=(e.element=="flame" or e.bonus>0) and 4 or 3 end
    if e.kind=="shell" and level>=3 then
        if scene.slamAt==now then level=1 else scene.slamAt=now end
    end
    local x,z=Combat.toWorld(scene.field,e.x,e.y)
    local height=e.kind=="contact" and .89 or kind=="Nut" and 1.63 or e.kind=="shell" and 1.72
        or kind=="Melon" and 1.39 or kind=="Husk" and 1.55 or kind=="Torch" and 2.26 or 2.53
    local center=vec(x,scene.field.y+height,z)
    local root=Instance.new("Folder")
    root.Name="Impact"
    root.Parent=scene.root
    local card=shooter and shooter.aceKit and Effects.roundStyle(shooter,e)
    local spray,ace
    if card then
        -- A landing already has an area effect, including the miss case.
        -- Only the direct projectile should draw the card's piercing cut.
        if not e.drop then ace=shooter.aceKit.hit.new(root,e,center,card,target,now,scene,audible) end
    else
        spray=Juice.create(scene,root,center,now,e,kind,level,sphere,muted,count,bank,azure and blueSpray or fifth and fifth.sugar)
    end
    local pop=sphere(root,"SplashCore",vec(.8,.8,.8),card and card.light or spray.palette[1])
    pop.Transparency=1
    pop.CFrame=card and move(center) or CFrame.lookAt(center,spray.origin)
    local gui=Instance.new("BillboardGui")
    gui.Size=UDim2.fromOffset(86,32)
    gui.Adornee=pop
    gui.AlwaysOnTop=true
    gui.Parent=root
    local label=Instance.new("TextLabel")
    label.Size=UDim2.fromScale(1,1)
    label.BackgroundTransparency=1
    gui.Enabled=damage
    label.TextTransparency=juice and 1 or 0
    label.TextStrokeTransparency=juice and 1 or .1
    label.Text=damage and ((e.boosted and "连击 −" or "−")..Combat.points(e.amount)) or ""
    local received=damage and scene.seat==e.seat
    label.TextColor3=received and rgb(255,161,131) or shell and rgb(255,201,84) or rgb(255,250,208)
    if style and not received then label.TextColor3=style.hot end
    if e.kind=="shell" and e.element then
        local name=e.element=="thunder" and "雷 · 麻痹" or e.element=="ice" and "冰 · 减速" or "火焰"
        if e.face then
            local guard=(e.face=="front" and "正" or "背")..e.guard.."%"
            name=(e.element=="thunder" and "雷" or e.element=="ice" and "冰" or "火").." · "..guard
        end
        if e.aegis then
            name=e.element=="thunder" and "雷震" or e.element=="ice" and "霜击" or "炎爆"
            if e.bonus>0 then name=name.." · 反击" end
        end
        label.Text=name.." −"..Combat.points(e.amount)
        if e.element=="thunder" then label.TextColor3=rgb(222,190,255) end
        gui.Size=UDim2.fromOffset(220,40)
    elseif e.face then
        local side=e.face=="front" and "正面" or "背面"
        local guard=side.."减伤 "..(e.guard or 0).."%"
        label.Text=guard.."  −"..Combat.points(e.amount)
        label.TextColor3=e.refund and rgb(255,221,95) or e.blocked and rgb(146,255,222) or rgb(255,136,94)
        gui.Size=UDim2.fromOffset(245,40)
    elseif e.boosted then gui.Size=UDim2.fromOffset(158,38) end
    local rebound=damage and bank and bank>0
    local loud=damage and (rebound or count==5 or e.boosted or e.bowling)
    if rebound and not (received and e.face) then
        local name=bank==3 and "极限反弹" or bank==2 and "二次反弹" or "反弹"
        local prefix=e.element=="ice" and "冰" or e.element=="thunder" and "雷" or e.element=="flame" and "火" or ""
        label.Text="−"..Combat.points(e.amount).."  "..prefix..name
        label.TextColor3=received and rgb(255,151,91) or rgb(255,216,75)
        gui.Size=UDim2.fromOffset(235,47)
    elseif e.kind=="hit" and style and not e.face then
        local name=e.element=="ice" and "寒冰" or e.element=="blue" and "蓝火" or "火焰"
        label.Text="−"..Combat.points(e.amount).."  "..name..(e.boosted and "连击" or "")
        gui.Size=UDim2.fromOffset(222,44)
    elseif damage and e.boosted and not received then
        label.TextColor3=rgb(255,184,73)
    elseif count==5 and not e.face then
        label.Text="−"..Combat.points(e.amount)..(e.squad and (fifth and fifth.candy and "  风车糖果" or fifth and "  荧光豌豆" or "  金心豌豆") or "  五连击")
        gui.Size=UDim2.fromOffset(207,44)
    end
    if e.fruit then
        local combo=e.chain==3 and "三连击 " or e.chain==2 and "二连击 " or ""
        label.Name="MelonDamage"
        if e.wave then
            local last=scene.rainLabels or {}
            scene.rainLabels=last
            if last[e.seat] and last[e.seat].Parent then last[e.seat].Visible=false end
            last[e.seat]=label
            combo=e.wave==4 and (e.direct and "巨瓜重击 " or "巨瓜溅射 ") or e.wave==3 and "重瓜 " or ""
            gui.SizeOffset=Vector2.new(0,.83)
        end
        label.Text=combo.."−"..Combat.points(e.amount)
        label.TextColor3=received and rgb(255,149,130) or e.chain==3 and rgb(255,204,75)
            or e.direct and rgb(255,229,149) or rgb(255,186,155)
        gui.Size=UDim2.fromOffset(186,46)
    end
    if (e.drone and e.drop) or e.iceFire then
        label.Name="DroneDamage"
        local name=e.iceFire and (e.drop and e.drone=="blast" and "冰火爆裂" or e.element=="blue" and "蓝火引燃" or "冰上灼烧") or e.drone=="ice" and (e.direct and "绝对冰封" or "寒冰溅射")
            or (e.direct and "重炮直击" or "高爆溅射")
        local guard=e.face and ("  "..(e.face=="front" and "正" or "背")..e.guard.."%") or ""
        label.Text=name..guard.."  −"..Combat.points(e.amount)
        if not received then label.TextColor3=e.iceFire and rgb(255,226,138) or e.drone=="ice" and rgb(152,240,255) or rgb(255,178,67) end
        gui.Size=UDim2.fromOffset(e.face and 318 or 239,48)
        -- Keep the clock readable through a blue lead and a heavy landing.
        -- The follow-up caption rises in a separate lane from the lead.
        local side=e.x>Combat.width*.5 and -1 or 1
        gui.SizeOffset=e.drop and Vector2.new(0,1.12) or Vector2.new(side*.53,.55)
    end
    local shard=e.fx=="Shard" and damage and not e.face
    local fireHit=(e.fx=="Flare" or e.fx=="Wyrm" or e.fx=="DragonBurst") and damage and not e.face
    if shard then
        local streak=target and target.rindStreak
        local n=streak and streak.count or 1
        local caption=e.pinned and "钉壳" or e.banks==2 and "二次反弹" or e.banks==1 and "反弹" or "飞壳"
        if n>1 then
            caption="碎片 ×"..n
            -- Keep one readable total per defender. Guard numbers remain separate.
            for _,b in ipairs(scene.bursts) do
                if b.shardSeat==e.seat then b.gui.Enabled=false end
            end
        end
        label.Name="ShardDamage"
        label.Text=caption.."  −"..Combat.points(n>1 and streak.total or e.amount)
        label.TextColor3=received and rgb(255,154,112) or rgb(255,212,106)
        gui.Size=UDim2.fromOffset(210,44)
    elseif e.fx and damage and not e.face then
        local caption=({Spike="冰锥",Pop="孢爆",Flare="龙息",Ember="灼烧",Wyrm=e.direct and "火龙重击" or "翼焰",Butter="黄油",Husk=e.direct and "重击" or "溅射",Crush="撞墙",Upper="上勾拳",UpperPlus="重拳"})[e.fx]
            or e.back and "回旋" or e.banks and e.banks>0 and "反弹"
        if e.fx=="FirePea" then
            local turns={"烈焰折射","流火回旋",e.lethal and "天火绝杀" or "极限流光"}
            caption=e.solar and "烈阳禁环" or e.contact=="wall" and "终点爆燃" or e.contact=="graze" and "火焰传导"
                or e.contact=="pierce" and (e.banks==3 and "极限折射·烈阳贯穿" or "贯环重击") or turns[e.banks] or (e.stage==3 and e.direct and not (e.blocked or e.aegis) and "满蓄直击" or nil)
            label.TextColor3=received and rgb(255,165,90) or rgb(255,222,97)
        end
        if e.fx=="Scorch" then caption="火痕" elseif e.fx=="DragonBurst" then caption="撞墙爆燃" end
        if e.frost then
            caption=e.full and "失温满层" or e.frost==0 and "挂霜" or ("失温 ×"..e.frost)
            label.TextColor3=received and rgb(255,162,128) or rgb(152,237,255)
        end
        if e.fx=="DrillCrash" then
            caption=e.level==Combat.spiral.cap and "满层破城" or "螺旋撞墙"
        elseif e.fx=="SerpentImpact" then
            caption=e.direct and "焚天龙陨" or "龙陨余波"
            label.TextColor3=received and rgb(255,151,113) or rgb(255,218,91)
        elseif e.fx=="SerpentHit" then
            caption=e.direct and (e.level==Combat.serpent.total and (azure and "苍焰追击" or "赤金追击") or "龙首冲撞") or "龙身擦击"
        elseif e.fx=="PearlHit" then
            caption=e.direct and "火珠直击" or "火珠余焰"
        end
        if caption then
            label.Text=caption.."  −"..Combat.points(e.amount)
            gui.Size=e.fx=="FirePea" and UDim2.fromOffset(e.banks==3 and 302 or 238,52) or UDim2.fromOffset(207,44)
        end
        if fireHit then
            label.Name="FlareDamage"
            label.TextColor3=received and rgb(255,157,99) or rgb(255,218,91)
        end
    end
    label.Font=Enum.Font.GothamBold
    label.TextSize=22
    label.TextStrokeColor3=rgb(60,43,22)
    label.Parent=gui
    if damage and scene.seat==3-e.seat and combo>=3 and not e.face and not rebound then
        label.Text=label.Text.."   ×"..combo
        gui.Size=UDim2.fromOffset(222,45)
    end
    if e.squad==Combat.peaSquad.count then
        if not e.face and not rebound then label.Text="−"..Combat.points(e.amount) end
        if not received and not e.face then label.TextColor3=fifth and fifth.light or rgb(255,222,65) end
        label.Name=fifth and "LimeDamage" or "GoldDamage"
        gui.Size=UDim2.fromOffset(306,63)
    end
    if e.dot then label.TextColor3=e.fx=="Chill" and rgb(154,242,255) or rgb(254,182,99) end
    if azure and not e.face then
        label.TextColor3=received and rgb(171,223,255) or rgb(115,231,255)
        label.TextStrokeColor3=rgb(16,32,76)
    end
    local elementFX=not card and style and damage and Elements.burst(root,center,e,sphere)
    local accent=level>=3
    table.insert(scene.bursts,{root=root,stamp=now,muted=muted or e.dot,level=level,dot=e.dot,
        flower=e.squad==Combat.peaSquad.count and Squad.flower(root,sphere,e,fifth) or nil,
        fifth=fifth,flash=fifth and not muted and fifth.impact(root,e.squad==Combat.peaSquad.count,sphere,e),
        shardSeat=shard and e.seat,
        ace=ace,aceCombo=ace and ace.combo,layers=audible and spray and not (fifth and fifth.candy) and Audio.layers(e,level,spray.dry,count) or nil,
        beat=count or 0,loud=loud,inward=e.x>Combat.width*.8 and -1 or e.x<Combat.width*.2 and 1 or nil,
        fruitSize=e.wave and ({19,21,24,30})[e.wave] or e.fruit and (e.chain==3 and 29 or e.direct and 24 or 19) or e.drone and e.drop and (e.direct and 26 or 20),
        fireSize=e.fx=="FirePea" and e.direct and e.stage==3 and not (e.solar or e.blocked or e.aegis) and (e.banks==3 and 27 or 25) or fireHit and (e.fx=="Flare" and 23 or e.fx=="DragonBurst" and 21 or e.direct and 29 or 24),
        ember=e.fx=="Ember",
        scorch=e.fx=="Scorch",wallBlast=e.fx=="DragonBurst",
        offset=e.fruit=="slice" and ((e.index or 2)-2)*1.5 or damage and (e.burst or e.squad) and (((combo>0 and combo or e.burst or e.squad)-1)%3-1) or 0,
        strong=accent or e.boosted or e.element=="blue" or e.bowling or shell and damage and e.amount>8,
        dualSide=e.kind=="shell" and e.face and e.seat,juice=juice,heavy=e.boosted or shell and damage and e.amount>8,follow=e.doubleIndex==2,elementFX=elementFX,spray=spray,center=center,pop=pop,gui=gui,label=label})
end
local function impulse(u,now,x,z,power)
    u.impact,u.dx,u.dz,u.force=now,x,z,power
    u.impactHeading=math.atan2(z,x)
end
local function pulseCamera(scene,now,x,z,strength,duration,wave,channel)
    if not scene.seat or Feedback.camera==0 or Display.reduce then return end
    local last=scene.punch
    if channel then
        -- Keep the wall beat separate even if hit and wall arrived in one packet.
        if channel=="crushPulse" and last and last.strength>=.5 then
            now=math.max(now,last.at+.079)
        end
        scene[channel]={at=now,x=x,z=z,strength=strength,duration=duration,wave=wave}
        return
    end
    if last and now-last.at<(last.wave and last.duration*.7 or .065) and last.strength>=strength then return end
    scene.punch={at=now,x=x,z=z,strength=math.min(wave and .52 or .31,strength),duration=duration,wave=wave}
end

-- Defer the presentation of only the damage whose visual has yet to land.
-- The same target may have two peas and a body hit on the same snapshot.
local function hold(unit,e)
    unit.held=Combat.roundHP((unit.held or 0)+e.amount)
end

function Effects.health(scene)
    for _,u in ipairs(scene.actors) do
        if u.confirmed then
            local hp=u.confirmed
            if (u.held or 0)>0 then
                hp=math.min(u.hp or u.maxHP or Combat.plants[u.kind].life,Combat.roundHP(hp+u.held))
            else
                u.chilled=u.coldSnapshot
                u.stunned=u.shockSnapshot
            end
            u.hp=hp
            if hp~=u.painted then
                local life=hp/(u.maxHP or Combat.plants[u.kind].life)
                if u.loss then
                    if u.painted and life<u.life and hp>0 and not Display.reduce then
                        u.lossFrom=math.max(u.lossFraction or 0,u.life)
                        u.lossAt=os.clock()
                        u.lossFraction=u.lossFrom
                        u.loss.Size=UDim2.new(u.lossFrom,-4*u.lossFrom,1,-4)
                        u.loss.Visible=true
                    else
                        u.lossAt,u.lossFraction=nil,nil
                        u.loss.Visible=false
                    end
                end
                u.painted,u.life=hp,life
                u.fill.Size=UDim2.new(u.life,-4*u.life,1,-4)
            end
        end
    end
end

local function impact(scene,e,unit,now,mine,deferred,ramAudible)
    local count,bank=Feedback.reward(scene,e,now)
    if e.shielded and unit.drones and unit.drones.shield then
        local shield=unit.drones.shield
        shield.hit,shield.angle=e.t,math.atan2(-(e.ny or 0),-(e.nx or 1))
    end
    if deferred then
        unit.held=math.max(0,Combat.roundHP(unit.held-e.amount))
        if unit.hp then unit.hp=math.max(unit.confirmed,Combat.roundHP(unit.hp-e.amount)) end
    end
    if not count then return end
    -- Keep the nine-hit counter separate from the five levels of impact and audio.
    local combo=count
    if e.squad then count=e.squad==Combat.peaSquad.count and 5 or math.min(4,math.ceil(combo/2)) end
    -- A periodic burn has its own glow and small damage number. It must not
    -- reset the face, flash, or recovery of a simultaneous direct impact.
    if (e.fx=="Ember" or e.fx=="Scorch") and not e.lethal then
        burst(scene,e,now,false,count,0,true,false)
        return
    end
    local golden=e.squad==Combat.peaSquad.count
    local feedback=e
    if e.frostCopy and scene.seat~=3-e.seat and scene.actors[3-e.seat] and scene.actors[3-e.seat].frostStyle then
        -- Keep the decoy's flash and recoil identical in public views.
        feedback=table.clone(e)
        feedback.frostCopy=nil
    end
    local lance=e.fx=="Spike" and not feedback.frostCopy and scene.actors[3-e.seat]
    local attacker=scene.actors[3-e.seat]
    Feedback.hit(unit,feedback,now,count,golden,lance and lance.frostFive,attacker and attacker.frostStyle)
    if e.iceFire and e.drop and e.drone=="blast" then Drones.fracture(unit,scene,now) end
    if golden and scene.seat then
        -- Leave a short quiet beat before the directional recoil.
        pulseCamera(scene,now,e.nx,e.ny,.43,.225,function(t)
            if t<.24 then return 0 end
            local x=(t-.24)/.76
            return math.sin(x*math.pi*2.64)*(1-x)^1.65
        end)
        if not Display.reduce then Feedback.request(scene,.65) end
    end
    Wear.hit(unit,e,now,scene.seat~=nil,scene)
    local attacker=scene.actors[3-e.seat]
    if attacker then
        attacker.flourish=now
        attacker.delighted=count==5 or bank>=2 or e.boosted
    end
    if e.lethal or (not unit.lastBlow and scene.result and unit.confirmed==0 and (unit.held or 0)==0) then
        unit.lastBlow=e
    end
    if e.orbGain then
        unit.orbPulse=unit.orbPulse or {}
        unit.orbPulse[e.orbGain]=now
    end
    if scene.seat==e.seat and e.blocked then
        Audio.play(scene,"wallNut",now,e.refund and .92 or .62,e.refund and 1.64 or 1.36,"guard")
    end
    -- Only colour the defender's own view, and only once the pea lands.
    unit.receivedHit=scene.seat==e.seat
    unit.hit=now
    local iceContact=not e.face and not e.blocked and (e.fx=="Frost" or e.fx=="Spike" or e.fx=="Chill")
    unit.frostFlash=nil
    unit.guardColor=e.face and (e.blocked and rgb(102,246,214) or rgb(255,113,70))
        or iceContact and (e.fx=="Chill" and rgb(139,231,255) or rgb(211,252,255))
        or (e.fx=="FirePea" or e.fx=="Flare" or e.fx=="Wyrm" or e.fx=="DragonBurst") and rgb(255,181,51) or nil
    if attacker and attacker.aceKit and (e.doubleIndex or e.drone) and not e.face then
        local ink=Effects.roundStyle(attacker,e)
        if ink then
            unit.guardColor=ink.lime:Lerp(ink.light,.49)
            if not Display.reduce and not e.drop then
                unit.cardNick={at=now,angle=math.atan2(e.ny or 0,e.nx or 1),sign=e.doubleIndex==1 and -1 or 1,
                    scale=(ink.high and 1 or .65)*(ink.air and .8 or 1)*(e.boosted and 1.22 or 1)}
            end
        end
    end
    unit.pairHit,unit.boostHit=e.doubleIndex,e.boosted
    if e.element=="thunder" then unit.stunned=true
    elseif e.element=="ice" and not unit.aegis then unit.chilled=true
    elseif (e.element=="flame" or e.element=="blue") and not e.iceFire then unit.chilled=false end
    unit.peaHit=e.kind=="hit"
    unit.bankHit=bank>0
    unit.heavyHit=unit.bankHit or e.squad==Combat.peaSquad.count or count>=4 or e.boosted or e.element=="blue" or not unit.peaHit and e.amount>8
    if e.fx and e.amount>=22 then unit.heavyHit=true end
    local serpent=e.fx=="SerpentImpact" or e.fx=="SerpentHit" or e.fx=="PearlHit"
    if serpent then
        unit.heavyHit=e.direct and (e.fx=="SerpentImpact" or e.fx=="SerpentHit" and e.level==Combat.serpent.total)
        unit.guardColor=e.direct and rgb(255,207,88) or rgb(255,131,56)
    end
    unit.blueHit=blueFire(scene,e) and not e.face
    if unit.blueHit then unit.guardColor=e.direct==false and rgb(43,134,245) or rgb(90,209,255) end
    if e.fruit then unit.heavyHit=e.direct and (e.fruit~="slice" or e.chain==3) end
    if e.drone and e.drop then unit.heavyHit=e.direct end
    if not e.dot then
        local depth=unit.heavyHit and 1.23 or e.blocked and .34 or .63
        if not unit.blowAt or now-unit.blowAt>.098 or depth>=unit.blowPower then
            unit.blowAt,unit.blowPower=now,depth
            unit.blowAngle=math.atan2(e.ny or 0,e.nx or 1)
        end
    end
    local first=Display.beginHit(unit,now) or e.fruit~=nil
    Surface.hit(scene,e,now,bank,count,first)
    if scene.seat and (bank>0 or count==5 or e.boosted) then
        scene.accentUntil=now+.13
    end
    if first then
        unit.flashAt,unit.hitElement=now,e.element
        unit.flashHeavy=unit.heavyHit or count==5 or bank==3
        unit.flashDuration=e.lethal and .15 or unit.pairHit and (unit.boostHit and .109 or .067) or unit.peaHit and .105 or .087
        unit.flashOpacity=unit.pairHit and (unit.boostHit and .85 or .64) or unit.peaHit and .75 or unit.heavyHit and .79 or .57
        if iceContact then
            unit.frostFlash=now
            unit.flashDuration=e.lethal and .15 or e.full and .124 or e.fx=="Chill" and .091 or .067
            unit.flashOpacity=e.full and .806 or e.fx=="Spike" and .715 or e.amount<=1 and .321 or .604
        end
    end
    if e.drone and e.drop then
        if scene.seat then sway(unit,e,now,true) end
        if scene.seat and e.direct and not Display.reduce then Feedback.request(scene,e.drone=="ice" and .33 or .48) end
        burst(scene,e,now,false,0,0,not first,false)
        return
    end
    if e.fruit then
        if scene.seat then sway(unit,e,now,true) end
        if scene.seat and e.wave and e.direct and e.wave>=3 and not Display.reduce then
            Feedback.request(scene,e.wave==4 and .65 or .34)
        end
        if scene.gourd then scene.gourd.event(scene,e,now,scene.seat~=nil,pulseCamera) end
        burst(scene,e,now,false,0,0,false,false)
        return
    end
    if e.fx then
        if serpent then
            if scene.seat and not Display.reduce then
                local force=e.fx=="SerpentImpact" and .74 or e.fx=="PearlHit" and .27 or .34
                Feedback.request(scene,force*(e.direct and 1 or .42))
            end
        elseif e.fx=="DrillCrash" and scene.seat and not Display.reduce then
            Feedback.request(scene,e.lethal and .91 or .68)
        elseif e.fx=="Shard" and not Display.reduce then
            Feedback.request(scene,e.pinned and .28 or .21)
        elseif e.fx=="Flare" and not Display.reduce then
            Feedback.request(scene,e.blocked and .14 or .235)
        end
        if scene.seat and e.fx~="FirePea" and not serpent and not e.dot and e.fx~="DrillCrash" and e.fx~="Husk" and e.fx~="Wyrm" and e.fx~="Flare" and e.fx~="DragonBurst" and e.fx~="Shard" and e.fx~="Crush" then
            pulseCamera(scene,now,e.nx or 0,e.ny or 0,math.min(.27,.018+.0036*e.amount),e.amount>21 and .17 or .084)
        end
        burst(scene,e,now,false,count,0,not first,false)
        return
    end
    if mine then
        sway(unit,e,now,true)
        local style=Elements.palette[e.element]
        if e.squad and combo==Combat.peaSquad.count then Audio.squad(scene,"perfect",now) end
        if attacker and attacker.aceKit and e.doubleIndex and not e.drone then
            attacker.aceKit.hit.cutSound(scene,e,now,attacker.aceKit)
        elseif attacker and attacker.candy and e.shotId then
            Audio.candyImpact(scene,now,count,golden)
        elseif golden then
            Audio.squad(scene,"strike",now)
        elseif e.drone then
            Audio.droneLead(scene,e.drone,now)
            if attacker and attacker.aceKit then
                Audio.play(scene,"aceCut",now,.58,attacker.aceKit.air and 1.22 or .99,"aceLeadCut")
            end
        elseif style then
            -- A connected pair shares one take. If the opener missed,
            -- the unboosted follow-up gets the complete recording.
            Audio.play(scene,e.boosted and "peaTick" or style.cue,now,.96,1,"hit")
        else
            Audio.peaImpact(scene,unit.kind,now,count,e.boosted)
        end
        if bank>0 and now-(scene.bankAt or -1)>.065 then
            scene.bankAt=now
            Audio.play(scene,"peaTick",now,.78,1.12+.09*bank,"bank")
        end
        -- A light tick for ordinary hits. Accents take priority when hits overlap.
        local strength=math.max(bank>0 and .076+.025*bank or 0,count==5 and .155 or 0,
            e.boosted and .108 or style and style.punch or (.018+.014*count))
        if attacker and attacker.aceKit and e.doubleIndex and not e.drone then
            local high=attacker.aceKit.high
            strength=e.boosted and (high and .089 or .068) or (high and .061 or .031)
            local weight=(e.element=="blue" and 1.17 or 1)*(attacker.aceKit.air and .89 or 1)
            pulseCamera(scene,now,e.nx or 0,e.ny or 0,strength*weight,high and .078 or .061)
        elseif strength>0 and not golden then
            pulseCamera(scene,now,e.nx or 0,e.ny or 0,strength,style and style.span or .11)
        end
    end
    if e.banked and scene.seat==3-e.seat then
        Audio.play(scene,"peaTick",now,.84,1.21,"bank")
    end
    burst(scene,e,now,e.kind=="shell",count,bank,not first,mine or ramAudible,combo)
end

-- Complete an already visible shot from the last position actually drawn,
-- including any muzzle correction. Reuse its mesh, trail, spin and shadow.
local function finishFlight(scene,e,events,serverTime,now,mine)
    if not e.shotId or serverTime-e.t>.105 then return false end
    local field=scene.field
    local x,z=Combat.toWorld(field,e.x,e.y)
    local target=vec(x,field.y+2.53,z)
    local pellet=scene.shots and scene.shots[e.shotId]
    local bridge
    if pellet and pellet.drawn then
        if not pellet.display then return false end
        Effects.rail(pellet,e,field)
        local remaining=flightLength(pellet,pellet.display,target)
        local duration=math.min(.11,remaining/(Combat.shotSpeed*field.scale))
        if duration<=now-pellet.displayTime+.00001 then return false end
        bridge={shot=pellet,start=pellet.displayTime,duration=duration,from=pellet.display,seen=true}
        scene.shots[e.shotId]=nil
    else
        -- The same tick can both create and consume a pea. Only this case
        -- needs a new visual, with its first pose sampled at the animated lip.
        for _,f in ipairs(events) do
            if f.kind=="fire" and f.shotId==e.shotId and f.seat==3-e.seat
                and e.t>=f.t and e.t-f.t<=.09 then
                local sx,sz=Combat.toWorld(field,f.x,f.y)
                local small=f.squad and f.squad<Combat.peaSquad.count
                pellet=Effects.seed(scene.root,2*Combat.peaRadius(f.squad)*field.scale,field.y,e.element,f.squad,Effects.roundStyle(scene.actors[f.seat],f))
                pellet.court=scene
                Effects.trail(pellet,{owner=f.seat,squad=f.squad,doubleIndex=f.doubleIndex,drone=f.drone,vx=f.nx*Combat.shotSpeed,vy=f.ny*Combat.shotSpeed},scene.seat)
                pellet.spin=e.shotId*.79
                pellet.part.Name="ShortFlight"
                pellet.shadow.Transparency,pellet.edge.Transparency=1,1
                bridge={shot=pellet,start=now,duration=.061,unit=not small and scene.actors[f.seat],
                    angle=math.atan2(f.ny,f.nx),from=vec(sx,field.y+(small and 1.30 or 2.53),sz)}
                break
            end
        end
    end
    if not bridge then return false end
    if not bridge.seen then Effects.rail(pellet,e,field) end
    bridge.to,bridge.event,bridge.mine=target,e,mine
    hold(scene.actors[e.seat],e)
    scene.bridges=scene.bridges or {}
    table.insert(scene.bridges,bridge)
    return true
end

local function drawBridges(scene,now)
    for _,b in ipairs(scene.bridges) do
        if not b.seen then
            b.seen,b.start=true,now
            local lip=b.unit and b.unit.muzzle
            if lip and math.cos(b.angle-(b.unit.facing or b.angle))>.83 then
                b.from=(lip.CFrame*move(lip.Size.X*.47,0,0)).Position
            end
        end
        local t=math.min(1,(now-b.start)/b.duration)
        local age=now-(b.shot.created or b.start)
        Effects.spin(b.shot,workspace.CurrentCamera,age,Effects.flight(b.shot,b.from,b.to,t))
    end
end

-- Release art only. The combat simulation has already removed the round.
function Effects.retire(shot,now)
    if shot.fifth and shot.fifth.twin then shot.fifth.flight.release(shot,now) end
    shot.part:Destroy()
end

-- Contact and its shell damage share a clock. One material cue wins over
-- any simultaneous wall rebound, including on opposite event orders.
local function contacts(scene,now,time)
    local pendingContact,walls,elementHit
    local queue=scene.contacts
    local i=1
    while i<=#queue do
        local item=queue[i]
        if time+.000001<item.at then
            i=i+1
        else
            table.remove(queue,i)
            local e=item.event
            local x,z,power=e.nx or 0,e.ny or 0,e.force or .35
            if e.kind=="contact" then
                local a,b=scene.actors[1],scene.actors[2]
                local heavy=a.kind=="Nut" or b.kind=="Nut"
                local front=item.front
                if e.front~=nil then front=e.front end
                if e.bowling then front,power=true,math.max(.92,power) end
                local weight=power*(e.bowling and 1.24 or heavy and (front and 1.12 or .77) or .93)
                impulse(a,now,-x,-z,weight)
                impulse(b,now,x,z,weight)
                if heavy then
                    local span=e.bowling and .07 or .05
                    Feedback.press(a,now,-x,-z,weight,span)
                    Feedback.press(b,now,x,z,weight,span)
                    if e.bowling and not e.lethal then
                        Feedback.request(scene,.6)
                    end
                end
                burst(scene,e,now,heavy,0,0,not Display.beginHit(scene,now),false)
                if item.audible and (not pendingContact or weight>pendingContact.weight) then
                    pendingContact={a=a.kind,b=b.kind,force=power,front=front,weight=weight}
                end
                if item.audible and heavy and power>.68 then
                    pulseCamera(scene,now,x,z,(e.bowling and .21 or front and .178 or .091)*power,front and .145 or .108)
                end
            elseif e.kind=="bounce" then
                local u=scene.actors[e.seat]
                Surface.wall(scene,e,u,now)
                if not u.impact or now-u.impact>.048 or u.force<.55*power then
                    impulse(u,now,x,z,(u.bowling and .87 or .65)*power)
                end
                if item.audible then
                    walls=walls or {}
                    walls[e.seat]=math.max(walls[e.seat] or 0,power)
                end
            else
                impact(scene,e,scene.actors[e.seat],now,false,true,item.audible)
                if e.element then
                    local source=scene.actors[3-e.seat]
                    if e.aegis then
                        source.aegisHit={at=now,id=e.element}
                        local heavy=e.element=="flame" or e.bonus>0
                        if item.audible then
                            pulseCamera(scene,now,x,z,heavy and .265 or .18,heavy and .17 or .115)
                            Audio.play(scene,"wallNut",now,heavy and .85 or .53,heavy and .79 or .93,"aegisBody")
                        end
                    end
                    if source.pendingOrbs then source.pendingOrbs[e.element]=nil end
                    if item.audible then
                        local cue=e.element=="thunder" and "thunder" or Elements.palette[e.element].cue
                        Audio.play(scene,cue,now,elementHit and .52 or .93,1,"orb"..e.seat)
                        elementHit=true
                    end
                end
            end
        end
    end
    if pendingContact then
        local c=pendingContact
        local id,gain,pitch=Audio.contact(c.a,c.b,c.force,c.front)
        Audio.play(scene,id,now,elementHit and gain*.4 or gain,pitch)
    elseif walls then
        local both=walls[1] and walls[2]
        for seat,power in pairs(walls) do
            Audio.wall(scene,seat,scene.actors[seat].kind,power,now,both)
        end
    end
end

-- Begin at visible HP zero, never at packet receipt. The HUD is not gated by the animation.
function Effects.finish(scene,now)
    if not scene.finish then
        scene.finish=now
        if scene.timeout then return end
        for i,u in ipairs(scene.actors) do
            local e=u.lastBlow
            if u.hp==0 and e then
                u.finishAt,u.hit=now,now
                Feedback.press(u,now,e.nx,e.ny,1.8,.10)
                scene.finisher=scene.finisher or e
            end
        end
        if scene.finisher then
            local e=scene.finisher
            pulseCamera(scene,now,e.nx or 1,e.ny or 0,.29,.18)
            Feedback.request(scene,1)
        end
    end
    if scene.finisher and not scene.exploded and now-scene.finish+1e-7>=.15 then
        scene.exploded=true
        -- The Ace result owns its lift and final flash. Don't play the
        -- generic explosion on the abandoned gameplay position as well.
        if scene.show and scene.show.winner and scene.actors[scene.show.winner].aceKit then return end
        local e=scene.finisher
        local shell=scene.actors[e.seat].kind=="Nut"
        local center=scene.actors[e.seat].now
        if scene.result=="simultaneous" then center=(scene.actors[1].now+scene.actors[2].now)*.5 end
        local x,y=Combat.fromWorld(scene.field,center.X,center.Z)
        local final={kind="finish",id=e.id,seat=e.seat,element=e.element,x=x,y=y,nx=e.nx,ny=e.ny}
        Surface.hit(scene,final,now,0,0,true)
        burst(scene,final,now,shell,0,0,false,scene.seat~=nil)
        if scene.seat then
            Audio.play(scene,shell and "wallNut" or "wallDouble",now,1.19,shell and .68 or .76,"finish")
        end
    end
end

-- Resolve finished events before posing the actors, so the burst, sound,
-- both health bars and the first flash all belong to one rendered frame.
function Effects.advance(scene,now,time)
    local dirty=false
    if scene.contacts and #scene.contacts>0 and time then
        contacts(scene,now,time)
        dirty=true
    end
    if scene.bridges then
        for i=#scene.bridges,1,-1 do
            local b=scene.bridges[i]
            if (b.seen and now-b.start>=b.duration-.00001) or now-b.start>.15 then
                Effects.retire(b.shot,now)
                table.remove(scene.bridges,i)
                impact(scene,b.event,scene.actors[b.event.seat],now,b.mine,true)
                dirty=true
            end
        end
    end
    if dirty then Effects.health(scene) end
end

function Effects.receive(scene,events,now,localGame,serverTime,previous)
    scene.bursts=scene.bursts or {}
    scene.contacts=scene.contacts or {}
    local start=scene.beginTime or serverTime
    for _,e in ipairs(events or {}) do
        if e.id>(scene.latest or 0) then
            scene.latest=e.id
            local unit=scene.actors[e.seat]
            if serverTime-e.t<=.32 then
                if e.fx and scene.garden then scene.garden.event(scene,e,now,localGame,pulseCamera) end
                if e.kind=="deploy" or e.kind=="flight" or e.kind=="loft" or e.kind=="landing" then
                    Drones.event(scene,unit,e,now,localGame,pulseCamera,sphere)
                elseif e.kind=="toss" or e.kind=="sprout" or e.kind=="splat" or e.kind=="rain" then
                    if scene.gourd then scene.gourd.event(scene,e,now,localGame,pulseCamera) end
                    if e.kind=="toss" and unit then Surface.launch(scene,unit,e,now) end
                elseif e.kind=="turn" then
                    unit.turnAt,unit.turnAngle=now,math.atan2(e.ny,e.nx)
                    if localGame then
                        Audio.play(scene,"leaf",now,scene.seat==e.seat and .60 or .32,1.28,"turn"..e.seat)
                    end
                elseif e.kind=="aegis" then
                    if localGame then
                        Audio.play(scene,"clash",now,.74,1.21,"aegisOpen")
                        pulseCamera(scene,now,0,1,.085,.105)
                    end
                elseif e.kind=="bowl" then
                    unit.rollStart=now
                    Surface.launch(scene,unit,e,now)
                    if localGame then
                        Audio.play(scene,"roll",now,scene.seat==e.seat and 1 or .65,1,"roll"..e.seat)
                    end
                elseif e.kind=="charge" then
                    for _,u in pairs(scene.actors) do u.start=now end
                elseif e.kind=="contact" or e.kind=="bounce" or e.kind=="shell" then
                    local at=scene.crossings and scene.crossings[e.id] or e.t
                    local front=false
                    if e.kind=="shell" then
                        hold(unit,e)
                        if e.element and not e.aegis then
                            local source=scene.actors[3-e.seat]
                            source.pendingOrbs=source.pendingOrbs or {}
                            source.pendingOrbs[e.element]=true
                        end
                    else
                        -- Use the actual damage event, never the (possibly newer) aim.
                        for _,s in ipairs(events) do
                            if s.t==e.t then
                                if s.kind=="shell" and s.amount>8 then front=true end
                                if s.kind=="contact" then at=e.t end
                            end
                        end
                    end
                    if e.t==previous then at=start end
                    table.insert(scene.contacts,{at=at,event=e,front=front,audible=localGame})
                elseif e.kind=="hit" then
                    local mine=localGame and scene.seat==3-e.seat
                    if not finishFlight(scene,e,events,serverTime,now,mine) then
                        impact(scene,e,unit,now,mine,false)
                    end
                elseif e.kind=="fire" and e.squad and e.squad<Combat.peaSquad.count then
                    Squad.fire(unit,e,now)
                    if localGame and scene.seat==e.seat then
                        if unit.candy or unit.fifth then Audio.fifthShot(scene,now,e)
                        else Audio.squad(scene,"bud",now,e.squad) end
                    end
                elseif e.kind=="fire" then
                    local double=unit.kind=="Double"
                    local second=e.doubleIndex==2 or (not e.doubleIndex and not e.drone and double and unit.lastFire and e.t-unit.lastFire<.3)
                    if unit.aceKit then unit.aceKit.hit.fire(unit,e,now) end
                    unit.followShot=second
                    unit.fire,unit.lastFire=now,e.t
                    Surface.launch(scene,unit,e,now)
                    unit.goldShot=e.squad==Combat.peaSquad.count
                    unit.rapidShot=e.burst~=nil and e.burst~=false
                    if unit.goldShot then
                        unit.cannonAt=now
                        if not scene.result then Squad.launch(unit,e,now,sphere) end
                    end
                    unit.droneAim=e.drone
                    unit.volley=(e.burst or e.squad or e.drone) and now or nil
                    unit.volleyYaw=unit.volley and math.atan2(e.ny,e.nx) or nil
                    unit.accent=e.squad and 1.46 or second and 1.34 or (double and .98 or 1+.055*math.sin(e.id*2.45))
                    unit.charged=unit.prep
                    if localGame and scene.seat==e.seat then
                        sway(unit,e,now,false)
                        if unit.aceKit and (e.doubleIndex or e.drone) then
                            unit.aceKit.hit.castSound(scene,now,second)
                        elseif unit.candy or unit.fifth then
                            Audio.fifthShot(scene,now,e)
                        elseif unit.goldShot then
                            Audio.squad(scene,"cannon",now)
                        else
                            Audio.play(scene,"fire",now,e.burst and .78 or double and (second and .91 or .82) or .93,
                                e.burst and (1.015+.021*e.burst) or double and (second and 1.105 or .995) or 1+.022*math.sin(e.id*1.7))
                        end
                        if unit.goldShot then pulseCamera(scene,now,-e.nx,-e.ny,.13,.132) end
                    end
                end
            end
        end
    end
    if #scene.contacts>0 then contacts(scene,now,start) end
end
function Effects.draw(scene,now,time)
    Drones.draw(scene,now,time)
    for _,unit in ipairs(scene.actors or {}) do
        if unit.aceKit then unit.aceKit.hit.actor(unit,now) end
        if unit.fifth then
            unit.fifth.flight.muzzle(unit,now,sphere)
        elseif unit.muzzleFX then
            unit.muzzleFX.root:Destroy()
            unit.muzzleFX=nil
        end
        if unit.squad then Squad.draw(unit,now) end
        if unit.cannon then Squad.blast(unit,now) end
    end
    if scene.fadeTwin then scene.fadeTwin(scene,now) end
    if scene.fadeCards then scene.fadeCards(scene,now) end
    if scene.show and scene.show.goldImpact then Squad.finale(scene.show,sphere) end
    Surface.draw(scene,now)
    Feedback.flush(scene)
    if scene.bridges and #scene.bridges>0 then
        Effects.advance(scene,now)
        drawBridges(scene,now)
    end
    for i=#scene.bursts,1,-1 do
        local b=scene.bursts[i]
        local age=now-b.stamp
        if b.spray and (age>=b.spray.duration or age>=.54) then
            Juice.release(scene,b.spray)
            b.spray=nil
            b.pop.Transparency=1
        end
        local mark=b.ace
        -- Run the hit clock once. Its end can move earlier as another card
        -- approaches. Damage captions still have their own independent life.
        if mark and not mark.draw(mark,age) then b.ace,mark=nil,nil end
        if mark and mark.combo and mark.meet>0 and not mark.pulsed and mark.artTime>=mark.meet then
            mark.pulsed=true
            if not Display.reduce and not scene.show and mark.artTime-mark.meet<.085 then
                local victim=mark.target
                if victim.light and (not victim.acePulse or now-victim.acePulse.at>.105) then
                    victim.acePulse={at=now,owner=mark,base=victim.acePulse and victim.acePulse.base or victim.light.OutlineColor,
                        color=mark.k.lime:Lerp(mark.k.light,.34)}
                    pulseCamera(scene,now,mark.normal.X,mark.normal.Z,mark.heavy and (mark.k.air and .112 or .144) or .071,.067)
                end
            end
        end
        if age>=.54 and b.ace then
            -- Damage text expires normally even if the card is still flying.
            b.gui.Enabled=false
        elseif age>=.54 then
            b.root:Destroy()
            table.remove(scene.bursts,i)
        else
            local peak=b.muted and 0 or Display.strength(b.strong)
            if b.flower then Squad.bloom(b.flower,b.center,age,scene.field.y,peak) end
            if b.flash then b.fifth.flash(b.flash,b.center,age,peak) end
            if b.layers then Audio.drawLayers(scene,b.layers,now,age) end
            if b.elementFX and not Elements.draw(b.elementFX,age,peak) then b.elementFX=nil end
            if b.spray then Juice.draw(b.spray,b.pop,age,peak) end
            local lift=1-(1-age/.54)^2
            local dir=b.inward or (b.follow and -1 or 1)
            local shift=b.aceCombo and 1.27 or b.inward and 1.37 or .56
            b.gui.StudsOffsetWorldSpace=vec(dir*(shift+.38*lift)+b.offset*.62,
                (b.scorch and -.26 or b.ember and .69 or b.wallBlast and 2.97 or b.juice and 1.68 or 1.42)+2.04*lift+(b.follow and .72 or 0)+b.offset*.34,0)
            if b.dualSide then
                -- Simultaneous rams otherwise draw both numbers on the same point.
                b.gui.StudsOffsetWorldSpace=vec((b.dualSide==1 and -1 or 1)*1.15,1.36+2*lift+(b.dualSide-1)*1.32,0)
            end
            local size=b.dot and 15 or b.fireSize or b.fruitSize or b.beat==5 and 28 or b.loud and 25 or (b.shardSeat or b.heavy) and 22 or 18+math.max(0,b.beat-1)
            local scale=.76+.24*smooth(age/.046)+.32*pulse(age,0,.135)-.062*pulse(age,.088,.1)
            if b.flower then
                size=b.label.Text:find("减伤") and 25 or b.label.Text:find("反弹") and 31 or 42
                scale=scale+.18*pulse(age,.032,.154)
            end
            if b.dot or Display.reduce then scale=1 end
            b.label.TextSize=math.floor(size*scale+.5)
            local fadeIn=b.juice and .36*(1-smooth(age/.035)) or 0
            b.label.TextTransparency=math.max(fadeIn,(age-.32)/.22)
            b.label.TextStrokeTransparency=.1+.9*b.label.TextTransparency
        end
    end
end
return Effects
