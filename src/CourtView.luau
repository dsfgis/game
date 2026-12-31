-- Each renderer is local to a real Garden court, including nearby games.
local Storage = game:GetService("ReplicatedStorage")
local Display = require(Storage:WaitForChild("DisplaySettings"))
local Combat = require(Storage:WaitForChild("Combat"))
local Path = require(Storage:WaitForChild("CourtPath"))
local Effects = require(Storage:WaitForChild("PlantEffects"))
local Show = require(Storage:WaitForChild("PlantShow"))
local Surface = require(Storage:WaitForChild("CourtSurface"))
local templates = require(Storage:WaitForChild("PlantModels"))
local PeaFive
local Run = game:GetService("RunService")
local View = {}
local sensitivity=1
local spectators = {}
local active, savedCamera
local team = {Color3.fromRGB(71,224,218),Color3.fromRGB(248,119,71)}
local function decoration(parent, name, size, tint)
    local p = Instance.new("Part")
    p.Name, p.Size, p.Color = name, size, tint
    p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true,false,false,false
    p.CastShadow = false
    p.Material = Enum.Material.SmoothPlastic
    p.Parent = parent
    return p
end

local function newScene(v)
    local folder = Instance.new("Folder")
    folder.Name = "DuelCourt_"..v.field.id
    folder.Parent = workspace
    return {root=folder,field=v.field,generation=v.generation,actors={},shots={},dots={}}
end

local function actor(scene,seat,kind,skin,form)
    local unit = scene.actors[seat]
    if unit and unit.kind == kind and unit.skin==skin and unit.form==form then return unit end
    local swap=kind=="Pea" and unit and unit.skin==3 and skin==3 and unit.form~=form and scene.phase=="launch"
    if unit then unit.root:Destroy() end
    local folder = Instance.new("Folder")
    folder.Name = "Seat"..seat
    folder.Parent = scene.root
    local model = templates.clone(kind,true,skin,form)
    model.PrimaryPart = model:WaitForChild("Root")
    if not Combat.plants[kind].custom then model:ScaleTo(Combat.visualScale) end
    model.Parent = folder
    local arrow = decoration(folder,"Heading",Vector3.new(1.13,.075,.24),team[seat])
    local fins = {}
    for i=1,2 do fins[i]=decoration(folder,"Pointer",Vector3.new(.62,.085,.23),team[seat]) end
    unit = {root=folder,model=model,kind=kind,skin=skin,form=form,candySwap=swap,arrow=arrow,fins=fins}
    if kind=="Nut" then
        -- Two interrupted arcs remain aligned to the guard rather than the
        -- spinning mesh. No physics, shadow or targetable parts.
        unit.guard={}
        for _,face in ipairs({"front","back"}) do
            for j=-2,2 do
                local yaw=(face=="front" and 0 or math.pi)+j*.51
                local p=decoration(folder,"Guard_"..face,Vector3.new(.105,.056,.72),team[seat])
                table.insert(unit.guard,{part=p,side=face,
                    offset=CFrame.Angles(0,yaw,0)*CFrame.new(1.56,.07,0)})
            end
        end
    end
    Effects.rig(unit,seat,team[seat])
    scene.actors[seat] = unit
    return unit
end
local function point(scene,x,y,height)
    local wx,wz = Combat.toWorld(scene.field,x,y)
    return Vector3.new(wx,scene.field.y+height,wz)
end
local function track(object,position,progress)
    -- Blend from the last predicted display position, even if no frame was drawn
    -- between two incoming snapshots (low frame rates and bursty replication).
    object.from = object.to and Effects.flight(object,object.from,object.to,progress) or object.now or position
    object.to = position
    object.now = object.from
end
-- Keep the old temporary rig alive if a permanent shooter joins mid-volley.
local function sampleImage(scene,u,b,v,i,progress,g,key)
    local m=u[key]
    -- Resolve the costume from this viewer's seat and the current slot.
    -- A temporary reflection can keep its uid when it becomes the third plant.
    local form=u.form
    if u.skin==2 and scene.seat==i and key=="reflection" then form=3-(form or 1) end
    if m and (not g or m.uid~=g.uid or m.form~=form) then
        m.root:Destroy()
        u[key],m=nil,nil
    end
    if not g then return end
    if not m then
        m=actor({root=u.root,actors={}},i,"Frost",u.skin,form)
        m.uid,m.born,m.phase,m.start=g.uid,g.born,u.phase,u.start
        u[key]=m
    end
    m.frostStyle=u.frostStyle and form or nil
    local p=point(scene,g.x,g.y,.055)
    if not m.to or (m.swapped~=b.swapped and b.swapUid==g.uid) then
        m.from,m.now,m.swapped=p,p,b.swapped
        m.facing=g.aim or b.aim
    else m.from=m.from:Lerp(m.to,progress) end
    m.to,m.angle,m.vx,m.vy=p,g.aim or b.aim,g.vx,g.vy
    if g.hitAt and m.glance~=g.hitAt then m.hit,m.glance=scene.received,g.hitAt end
    Effects.sample(m,b,v.time,scene,i)
end
local function sampleTwin(scene,u,b,v,i,progress)
    if b and b.echo and u.reflection and u.reflection.uid==b.echo.uid then
        if u.echoRig then u.echoRig.root:Destroy() end
        u.echoRig,u.reflection=u.reflection,nil
    end
    sampleImage(scene,u,b,v,i,progress,b and b.mirror,"reflection")
    sampleImage(scene,u,b,v,i,progress,b and b.echo,"echoRig")
    if not u.reflection then u.mirrorPoint=nil end
end
local function targetActor(scene,i)
    local u,z=scene.actors[i],scene.actors[3-i]
    if not z.reflection or not u.snapshot and not u.aimRecord then return z end
    local target=Combat.visibleTarget(u.aimRecord or u.snapshot,z.snapshot)
    if z.echoRig and target==z.snapshot.echo then return z.echoRig end
    return target==z.snapshot and z or z.reflection
end
local function update(scene,v)
    local now=os.clock()
    local cadence=scene==active and 1/30 or .1
    local elapsed=scene.received and now-scene.received or cadence
    local progress=math.min(1,elapsed/(scene.blend or cadence))
    scene.blend=cadence
    scene.received=now
    local start=scene.phase~="fight" and v.phase=="fight"
    scene.timeout=v.timeout
    scene.result=v.result
    scene.phase,scene.seat = v.phase,v.seat
    scene.swapAim=scene==active and v.phase=="fight" and v.seat and v.balls
        and not v.result and Combat.swapAimLeft(v.balls[v.seat],v.time)>0 or false
    -- Drop the old world bearing, but keep a held mouse or finger. On
    -- expiry its position will be projected from the new origin.
    if scene.swapAim then scene.override=nil end
    if not v.choices and not v.balls then return end
    if scene==active and v.seat and templates.prioritize and not scene.warm and (v.balls or v.choices[1] and v.choices[2]) then
        local ids=v.balls and {v.balls[1].kind,v.balls[2].kind} or v.choices
        templates.prioritize(ids,v.looks,v.seat)
        scene.warm=true
    end
    for i=1,2 do
        local b = v.balls and v.balls[i]
        local look=v.looks and v.looks[i]
        local unit = actor(scene,i,b and b.kind or v.choices[i],look and look.skin or 1,look and look.form)
        unit.frostFive=unit.kind=="Frost" and look and look.tier==5 and look.effects==true or false
        unit.torchFive=unit.kind=="Torch" and look and look.tier==5 and look.effects==true or false
        local powered=unit.kind=="Pea" and look and look.tier==5 and look.effects
        -- Keep the equipped model and its wear palette even with stock attacks.
        local useOutfit=look and look.skinEffects~=false
        unit.frostStyle=useOutfit and unit.kind=="Frost" and unit.skin==2 and (unit.form or 1) or nil
        if unit.kind=="Frost" and unit.skin==2 and scene.seat==i and not unit.warmedTwin then
            -- Load the opposite reflection before the first icicle lands.
            unit.warmedTwin=true
            require(Storage:WaitForChild("GardenCast")).winter(3-(unit.form or 1))
        end
        unit.candyWear=unit.kind=="Pea" and unit.skin==3 and
            require(Storage:WaitForChild("CandyPea")).kit(unit.form,powered) or nil
        unit.candy=useOutfit and unit.candyWear or nil
        if powered or unit.candy then PeaFive=PeaFive or require(Storage:WaitForChild("PeaFive")) end
        unit.fifth=powered and (unit.candy or PeaFive) or nil
        -- The card costume has its own projectiles and result choreography.
        -- Keep it independent of Pea's tier-five firing rig.
        unit.aceKit=useOutfit and unit.kind=="Double" and (unit.skin==2 or unit.skin==3) and
            require(Storage:WaitForChild("AceCards")).kit(look and look.tier==5 and look.effects,unit.skin) or nil
        unit.doubleFive=unit.kind=="Double" and not unit.aceKit and look and look.tier==5 and look.effects
            and require(Storage:WaitForChild("DoubleFive")) or nil
        if unit.aceKit then unit.aceKit.hit.observe(unit,v,i,now) end
        Effects.sample(unit,b,v.time or 0,scene,i)
        unit.aimRecord=b
        if unit.kind=="Frost" then sampleTwin(scene,unit,b,v,i,progress) end
        unit.iceLeft=b and b.iceUntil and math.max(0,b.iceUntil-v.time) or 0
        unit.iceRate=b and b.iceRate
        unit.sunLeft=b and b.sunRings and Combat.nut.rollTime or 0
        if start then unit.start=scene.received end
        if b then unit.turnStock=b.turnCharges end
        unit.angle = b and b.aim or (i==1 and 0 or math.pi)
        -- Snap both ends of the swap in the same frame for every viewer.
        if b and b.swapped and b.swapped~=unit.swapped then unit.facing=unit.angle end
        unit.spiralAim=b and b.drill and b.drill.phase=="charge" and (b.lockAim or b.drill.aim) or nil
        if b then unit.vx,unit.vy=b.vx,b.vy end
        if b and not b.sealUntil and Combat.plants[b.kind].ground and not b.targetX then
            local enemy=Combat.visibleTarget(b,v.balls[3-i])
            unit.angle=math.atan2(enemy.y-b.y,enemy.x-b.x)
        end
    end
    if v.buds or (scene.actors[1] and (scene.actors[1].cast or scene.actors[2].cast)) then
        scene.garden=scene.garden or require(Storage:WaitForChild("GardenFX"))
        scene.garden.sync(scene,v)
    end
    Show.sync(scene,v)
    if scene.actors[1].kind=="Melon" or scene.actors[2].kind=="Melon" then
        scene.gourd=scene.gourd or require(Storage:WaitForChild("Melon"))
        scene.fruit,scene.puddles,scene.sim,scene.snapshot=v.melons or {},v.puddles or {},v.time or 0,v.balls
    end
    local previous=scene.endTime
    local remaining=Path.record(scene,v,progress)
    -- Use simulation time for both roots and pellets. A long/short pair
    -- of network intervals must not accelerate the whole court. Allow two
    -- snapshots of headroom and catch up after a more serious interruption.
    if remaining and remaining>.00001 then
        scene.blend=math.max(cadence,math.min(remaining,2*cadence))
    end
    -- Look at the other plant without rotating the aiming pointer.
    for i,unit in ipairs(scene.actors) do
        local delta=targetActor(scene,i).to-unit.to
        unit.targetAngle=v.phase=="fight" and math.atan2(delta.Z,delta.X) or nil
    end
    Effects.receive(scene,v.events,scene.received,scene==active,v.time or 0,previous)
    Effects.health(scene)
    local alive = {}
    for _,s in ipairs(not scene.show and v.shots or {}) do
        local small=s.squad and s.squad<Combat.peaSquad.count
        local age=math.max(0,(v.time or 0)-(s.born or 0))
        local shot = scene.shots[s.id]
        if not shot then
            local shooter=scene.actors[s.owner]
            shot = Effects.seed(scene.root,2*Combat.peaRadius(s.squad)*scene.field.scale,scene.field.y,s.element or s.pair and s.pair.element,s.squad,Effects.roundStyle(shooter,s))
            shot.spin=s.id*.79
            shot.court=scene
            Effects.trail(shot,s,scene.seat)
            shot.created=scene.received
            shot.late=age>=.105 or s.turns~=nil
            -- Only fresh spawns originate at the animated mouth. A late snapshot
            -- should show a pea in flight, not replay a launch across the court.
            if not small and not s.turns and s.vx and s.vy and s.born and age<.105 then
                shot.emitter=scene.actors[s.owner]
                shot.flightYaw=math.atan2(s.vy,s.vx)
            end
            scene.shots[s.id]=shot
        end
        local target=point(scene,s.x,s.y,small and 1.30+1.23*math.min(1,age/.14) or 2.53)
        if small and not shot.to and age<.105 then
            -- The stationary seedling fired after integration. Use its own
            -- muzzle height, even when the parent's barrel points the same way.
            local launch=target-shot.axis*(age*Combat.shotSpeed*scene.field.scale)
            shot.now=Vector3.new(launch.X,scene.field.y+1.30,launch.Z)
        elseif not shot.to and shot.emitter and
            math.cos(shot.flightYaw-(shot.emitter.facing or shot.emitter.angle))>.8 then
            -- The first packet already includes at least one tick of travel.
            -- Spend the first blend moving out of the lip instead of hovering.
            local age=math.min(scene.blend,math.max(0,v.time-s.born+1/60))
            shot.now=target-shot.axis*(age*Combat.shotSpeed*scene.field.scale)
        end
        track(shot,target,progress)
        if s.turns then Effects.rail(shot,s,scene.field) end
        alive[s.id]=true
    end
    for id,shot in pairs(scene.shots) do
        if not alive[id] then Effects.retire(shot,now) scene.shots[id]=nil end
    end
end
local function angleDiff(a,b)
    return math.atan2(math.sin(a-b),math.cos(a-b))
end

-- Keep the muzzle on the acquired line between successive peas instead of
-- returning it to the pointer five times. Never steer input or projectiles.
local function volleyFacing(unit,other,aim,now)
    if not unit.volleyYaw then return aim end
    local age=now-unit.volley
    local gap=Combat.peaBurst.gap
    local hold=unit.droneAim and .075 or unit.followBurst and gap or .036
    local delta=angleDiff(unit.volleyYaw,aim)
    if age>=hold+.085 or (not unit.droneAim and math.abs(delta)>Combat.peaBurst.halfAngle+.001) then
        unit.volleyYaw=nil
        return aim
    end
    if unit.followBurst then
        local offset=other.now-unit.now
        local target=angleDiff(math.atan2(offset.Z,offset.X),aim)
        if math.abs(target)<=Combat.peaBurst.halfAngle then
            -- Keep the release aligned with the actual pea before following.
            local follow=math.max(0,math.min(1,(age-.025)/(gap-.025)))
            delta=delta+(target-delta)*follow
        end
    end
    local fade=math.max(0,math.min(1,(age-hold)/.085))
    return aim+delta*(1-fade*fade*(3-2*fade))
end

-- Render only on the caster's client. Reuse a few low strips, direction
-- chevrons and contact diamonds for the entire hold.
local guardTint={
    [25]=Color3.fromRGB(100,244,205), [15]=Color3.fromRGB(180,240,105),
    [5]=Color3.fromRGB(255,182,66), [0]=Color3.fromRGB(251,99,72)
}
local directTint=Color3.fromRGB(255,226,119)
local bankTint=Color3.fromRGB(109,244,242)
local routeInk=Color3.fromRGB(39,75,57)
local function drawRoute(scene,u,angle,now,automatic)
    local route=scene.route
    local x,y=Combat.fromWorld(scene.field,u.now.X,u.now.Z)
    local path=Combat.bowlPath(x,y,angle,u.iceLeft,u.iceRate,u.sunLeft)
    local used=0
    local function mark(cf,w,d,tint,alpha)
        used=used+1
        local p=route.parts[used]
        if not p then
            p=decoration(route.root,"RollGuide",Vector3.new(1,.045,1),tint)
            route.parts[used]=p
        end
        p.Size=Vector3.new(w,.045,d)
        p.CFrame,p.Color,p.Transparency=cf,tint,alpha
    end
    if automatic then
        -- Brackets track the opponent. The shell arcs stay on the defender.
        local center=CFrame.new(u.opposite)
        local radius=1.77+.075*math.sin(now*6)
        for i=0,3 do
            local side=center*CFrame.Angles(0,(i+.5)*math.pi/2,0)*CFrame.new(radius,.125,0)
            mark(side,.26,.86,routeInk,.18)
            mark(side*CFrame.new(0,.032,0),.15,.70,directTint,0)
        end
    end
    for i=2,#path do
        local a,b=path[i-1],path[i]
        local dx,dy=b.x-a.x,b.y-a.y
        local length=math.sqrt(dx*dx+dy*dy)*scene.field.scale
        local yaw=math.atan2(dy,dx)
        local start=CFrame.new(point(scene,a.x,a.y,.128))*CFrame.Angles(0,-yaw,0)
        local color=i==2 and directTint or bankTint
        if length>.04 then
            -- A perpendicular bank retraces the first line. Separate the
            -- returning arrows by a stroke width, keeping both markers exact.
            local strip=start
            if i>2 then
                local prev=path[i-2]
                local back=math.atan2(prev.y-a.y,prev.x-a.x)
                local overlap=angleDiff(back,yaw)
                if math.abs(overlap)<.10 then
                    local shift=math.min(.61,length*.24)*(1-math.abs(overlap)/.10)
                    strip=start*CFrame.new(0,.012,overlap>0 and -shift or shift)
                end
            end
            local mid=strip*CFrame.new(length*.5,0,0)
            mark(mid,length,.42,routeInk,.21)
            mark(mid*CFrame.new(0,.028,0),length,.24,color,.015)
            local at=(now*4.1)%2.45+.28
            while at<length-.31 do
                for _,side in ipairs({-1,1}) do
                    mark(strip*CFrame.new(at,.062,side*.16)*CFrame.Angles(0,side*.68,0),.56,.14,color,0)
                end
                at=at+2.45
            end
        end
        local tip=start*CFrame.new(length,.092,0)*CFrame.Angles(0,.7854,0)
        local size=b.wall and .76 or .94
        mark(tip,size,size,routeInk,.1)
        mark(tip*CFrame.new(0,.035,0),size*.77,size*.77,b.wall and bankTint or directTint,0)
        if b.wall then mark(tip*CFrame.new(0,.07,0),.30,.30,routeInk,0) end
    end
    for i=used+1,#route.parts do route.parts[i].Transparency=1 end
end

function View.preview(enabled)
    if not active then return false end
    local u=active.actors[active.seat]
    if enabled and active.phase=="fight" and u and u.kind=="Nut" and not active.result then
        if not active.route then
            local folder=Instance.new("Folder")
            folder.Name,folder.Parent="BowlPreview",active.root
            active.route={root=folder,parts={}}
        end
        u.primed=true
        return true
    end
    if active.route then active.route.root:Destroy() active.route=nil end
    if u then u.primed=false end
    return false
end

-- Touch smoothing and the manual nut bank retain their own sensitivity.
-- Desktop fire bearings and final pointer positions bypass rate limiting.
function View.setSensitivity(value)
    sensitivity=math.max(.5,math.min(2,value))
    return sensitivity
end

local function turnToward(current,target,dt)
    if current and dt then
        local delta=angleDiff(target,current)
        local step=math.rad(1440)*sensitivity*math.max(0,math.min(dt,.06))
        if math.abs(delta)>step then
            return angleDiff(current+(delta>0 and step or -step),0)
        end
    end
    return target
end

local function projectPointer(scene,pos,height)
    local cam=workspace.CurrentCamera
    if not cam then return end
    local ray=cam:ViewportPointToRay(pos.X,pos.Y)
    if ray.Direction.Y>=-.001 then return end
    local p=ray.Origin+ray.Direction*((scene.field.y+height-ray.Origin.Y)/ray.Direction.Y)
    -- A cosmetic camera kick must never steer a held shot.
    return scene.shake and p-scene.shake or p
end

function View.mirrorAt(pos,touch)
    local cam=workspace.CurrentCamera
    if not cam or not active or not active.seat then return false end
    local unit=active.actors[active.seat]
    if not unit or not unit.reflection then return false end
    local function over(m)
        if not m or not m.now then return false end
        local p,visible=cam:WorldToViewportPoint(m.now+Vector3.new(0,1.78,0))
        if not visible then return false end
        local edge=cam:WorldToViewportPoint(m.now+Vector3.new(1.92,1.78,0))
        local radius=math.max(math.abs(edge.X-p.X),touch and 24 or 13)
        return (pos.X-p.X)^2+(pos.Y-p.Y)^2<=radius^2
    end
    -- Every input asks for the same server-selected destination.
    return over(unit.reflection) or over(unit.echoRig)
end

local function pointerAngle(scene,pos)
    local unit=scene.actors[scene.seat]
    if not unit then return end
    local fruit=Combat.plants[unit.kind].ground and scene.phase=="fight"
    local p=projectPointer(scene,pos,fruit and 0 or 2.21)
    if not p then return end
    -- The aim plane is unbounded. The court only limits plant movement.
    if fruit then
        local x,y=Combat.fromWorld(scene.field,p.X,p.Z)
        x,y=math.clamp(x,0,Combat.width),math.clamp(y,0,Combat.height)
        if not scene.spot or scene.spot.x~=x or scene.spot.y~=y then scene.spot={x=x,y=y} end
    end
    local offset=p-unit.now
    if offset.X^2+offset.Z^2<(scene.snap and .0001 or .025/(sensitivity*sensitivity)) then return end
    return math.atan2(offset.Z,offset.X)
end

-- A dash and the defending face are independent controls. Only an
-- intentional drag can override lock-on for a bank off the wall.
function View.stick(x,y)
    local route=active and active.route
    if not route then return end
    route.pointer=nil
    if x*x+y*y<(10/sensitivity)^2 then
        route.manual,route.angle=nil,nil
        return
    end
    route.manual=math.atan2(y,x)
    route.angle=route.angle or route.manual
end

function View.bowlTarget(pos)
    local route=active and active.route
    if not route then return end
    local a=pointerAngle(active,pos)
    if not a then return end
    route.pointer,route.manual=pos,a
    route.angle=route.angle or a
end

function View.bowlDirection()
    if not active or not active.route then return end
    if active.route.manual then return active.route.angle,false end
    local u,v=active.actors[active.seat],targetActor(active,active.seat)
    return math.atan2(v.now.Z-u.now.Z,v.now.X-u.now.X),true
end

-- Only the on-screen button uses a drag preview. Its direction is
-- independent of the pointer aiming the attack.
function View.previewTurn(enabled)
    if not active then return false end
    if active.turnGuide then active.turnGuide.root:Destroy() active.turnGuide=nil end
    if not enabled or active.phase~="fight" or active.result then return false end
    local u=active.actors[active.seat]
    if not u or not Combat.hasTurn(u.kind) then return false end
    local root=Instance.new("Folder")
    root.Name,root.Parent="TurnPreview",active.root
    active.turnGuide={root=root,parts={}}
    return true
end
function View.turnStick(x,y)
    local guide=active and active.turnGuide
    if not guide then return end
    guide.angle=x*x+y*y>=12*12 and math.atan2(y,x) or nil
end
function View.turnDirection()
    local guide=active and active.turnGuide
    if not guide then return end
    if guide.angle then return guide.angle,false end
    local u=active.actors[active.seat]
    return math.atan2(-u.vy,-u.vx),true
end
local function chevrons(group,pos,angle,fade,offset,tint)
    local base=CFrame.new(pos)*CFrame.Angles(0,-angle,0)
    local n=0
    for j=1,3 do
        for side=-1,1,2 do
            n=n+1
            local p=group.parts[n]
            if not p then
                p=decoration(group.root,"TurnChevron",Vector3.new(.65,.055,.17),tint)
                group.parts[n]=p
            end
            p.CFrame=base*CFrame.new(1.66+j*.64+offset,.167,.17*side)*CFrame.Angles(0,.62*side,0)
            p.Transparency=math.min(1,fade+(j-1)*.12)
        end
    end
end
local function drawTurn(scene,unit,mine,now,presenting)
    -- A small mint V tracks velocity at the feet. The shooting sight stays gold.
    if mine and Combat.hasTurn(unit.kind) then
        local visible=not presenting and scene.phase=="fight" and not scene.turnGuide
            and unit.vx and unit.vx^2+unit.vy^2>.001
        if visible then
            local c=CFrame.new(unit.now)*CFrame.Angles(0,-math.atan2(unit.vy,unit.vx),0)
            unit.driftArrow=unit.driftArrow or {}
            for i=1,2 do
                local sign=i==1 and -1 or 1
                local p=unit.driftArrow[i]
                if not p then
                    p=decoration(unit.root,"MoveBearing",Vector3.new(.56,.047,.13),bankTint)
                    unit.driftArrow[i]=p
                end
                p.CFrame=c*CFrame.new(2.23,.09,sign*.15)*CFrame.Angles(0,.66*sign,0)
                p.Transparency=unit.turnStock==0 and .45 or .08
            end
        elseif unit.driftArrow then
            for _,p in ipairs(unit.driftArrow) do p.Transparency=1 end
        end
    end
    if mine and scene.turnGuide then
        chevrons(scene.turnGuide,unit.now,View.turnDirection(),.04,0,directTint)
    end
    local f=unit.turnAt and (now-unit.turnAt)/.31 or 1
    if f<1 and not presenting and scene.phase~="result" then
        if not unit.turnPulse then
            local root=Instance.new("Folder")
            root.Name,root.Parent="TurnPulse",unit.root
            unit.turnPulse={root=root,parts={}}
        end
        chevrons(unit.turnPulse,unit.now,unit.turnAngle,f*f,Display.reduce and 0 or f*.86,bankTint)
    elseif unit.turnPulse then
        unit.turnPulse.root:Destroy()
        unit.turnPulse=nil
    end
end

local function drawTwin(scene,u,m,now,dt,mine,presenting)
    if not m then return end
    local before=m.facing or m.angle
    m.facing=before+angleDiff(m.angle,before)*(1-math.exp(-dt*48))
    m.turnLoad=math.clamp(angleDiff(m.angle,before)*.94,-1,1)
    -- Set only on the local shooter copy. Neither snapshot nor template is mutated.
    m.frostGhost,m.frostFive=mine==true,u.frostFive
    m.fire,m.due,m.finished,m.blueBurn=u.fire,u.due,u.finished,u.blueBurn
    m.frostClock,m.shotBlocked,m.readyPose=u.frostClock,u.shotBlocked,u.readyPose
    m.life,m.hp,m.opposite=u.life,u.hp,u.opposite
    m.bar.Enabled=u.bar.Enabled
    m.fill.Size,m.fill.BackgroundColor3=u.fill.Size,u.fill.BackgroundColor3
    m.loss.Size,m.loss.Visible=u.loss.Size,u.loss.Visible
    local cf=CFrame.new(m.now)*CFrame.Angles(0,-m.facing,0)
    Effects.pose(m,cf,now,false)
    if not presenting then Surface.travel(scene,m,now) end
    local pointer=CFrame.new(m.now)*CFrame.Angles(0,-m.angle,0)
    m.arrow.Color,m.arrow.Transparency=u.arrow.Color,mine and 1 or u.arrow.Transparency
    m.arrow.CFrame=pointer*CFrame.new(1.36,.08,0)
    for j,p in ipairs(m.fins) do
        local sign=j==1 and -1 or 1
        p.Color,p.Transparency=m.arrow.Color,m.arrow.Transparency
        p.CFrame=pointer*CFrame.new(1.78,.08,.157*sign)*CFrame.Angles(0,.65*sign,0)
    end
end
local function draw(scene,now)
    if not scene.actors[1] then return end
    local alpha=math.min(1,(now-scene.received)/scene.blend)
    local time=Path.draw(scene,alpha)
    Effects.advance(scene,now,time)
    if scene==active then
        local dt=now-(scene.aimTime or now)
        scene.aimTime=now
        if scene.pointer then View.aim(scene.pointer,false,dt) end
        local route=scene.route
        if route and route.manual then
            if route.pointer then View.bowlTarget(route.pointer) end
            route.angle=turnToward(route.angle,route.manual,dt)
        end
    end
    local result=scene.result
    if result then
        for _,unit in ipairs(scene.actors) do
            if unit.confirmed~=unit.hp then result=nil break end
        end
    end
    if result then Effects.finish(scene,now) end
    local presenting=Show.sample(scene,now,result)
    for _,u in ipairs(scene.actors) do
        local m=u.reflection
        if m then
            m.now=m.from:Lerp(m.to,alpha)
            u.mirrorPoint=m.now
            local h=u.echoRig
            if h then h.now=h.from:Lerp(h.to,alpha) end
        end
    end
    for i,unit in ipairs(scene.actors) do
        local position=unit.now
        if unit.kind=="Nut" then unit.orbitTime=time end
        local target=targetActor(scene,i)
        unit.opposite=target.now
        local a=unit.angle
        local mine=scene==active and scene.seat==i
        local tracking=mine and scene.swapAim
        local direct=mine and (tracking or scene.override~=nil)
        if direct and not tracking then a=scene.override end
        if unit.spiralAim then a=unit.spiralAim direct=false end
        local cf=CFrame.new(position)*CFrame.Angles(0,-a,0)
        local dt=math.min(.09,now-(unit.lastDraw or now))
        unit.lastDraw=now
        a=volleyFacing(unit,target,a,now)
        if unit.prison and not unit.prison.thaw then a=unit.angle end
        local yaw=unit.facing or a
        local delta=angleDiff(a,yaw)
        local response=unit.kind=="Nut" and 43 or 48
        if unit.kind~="Nut" then
            local lateTurn=math.min(1,math.abs(delta)*1.4)
            local releasing=(unit.due and math.abs(unit.due-now)<.087) or (unit.fire and now-unit.fire<.045)
            response=response+lateTurn*(releasing and 85 or 33)
        end
        -- Local aim is exact on this draw. Only the flexible parts trail it.
        unit.facing=direct and a or yaw+delta*(1-math.exp(-dt*response))
        unit.turnLoad=math.max(-1,math.min(1,delta/math.max(.28,dt*17)))
        unit.finished=result~=nil
        if result then unit.speed=0 end
        local celebrate=result==i and (not scene.finisher or now-scene.finish>=.65)
        local cue=unit.showPose
        if cue then
            unit.facing=cue.yaw
            unit.opposite=nil
            unit.bar.Enabled=false
            celebrate=result==i and scene.show.celebrating
        end
        if not unit.departed then
            local origin=CFrame.new(cue and cue.pos or position)
            unit.solarDent=nil
            local jolt=unit.solarJolt
            if jolt then
                local u=(now-(unit.solarContact or now))/jolt.duration
                if cue or u>=1 or result or not unit.solarContact then
                    unit.solarJolt=nil
                elseif u>=0 and not Display.reduce and not (unit.snapshot and unit.snapshot.frozen) then
                    local clamp=math.clamp
                    local dent=math.sin(math.pi*clamp((u+.086)/.383,0,1))
                    local returnSwing=math.sin(math.pi*clamp((u-.615)/.385,0,1))
                    local force=jolt.gain*(math.sin(math.pi*clamp((u-.043)/.572,0,1))-.32*returnSwing)
                    unit.solarDent=jolt.gain*(.196*dent-.065*returnSwing)
                    -- Rotate at the planted foot in world space, never the server root,
                    -- bar or seal centre. A light shot cannot launch a rooted victim.
                    origin=origin*CFrame.Angles(jolt.axis.Z*.244*force,0,-jolt.axis.X*.244*force)
                end
            end
            Effects.pose(unit,origin*CFrame.Angles(0,-unit.facing,0),now,celebrate)
            -- Apply the same very brief contact tint to every rig, after
            -- its own pose has refreshed the existing Highlight.
            local since=unit.solarContact and now-unit.solarContact or 1
            if since>=0 and since<.071 and not Display.reduce and Display.peak>0
                and unit.light and not (unit.snapshot and unit.snapshot.frozen) then
                local weight=math.min(1,(.071-since)/.035)*math.min(1,Display.peak)
                local hot=1-math.clamp((since-.021)/.034,0,1)
                unit.light.FillColor=unit.light.FillColor:Lerp(Color3.fromRGB(255,84+math.floor(157*hot),18+math.floor(186*hot)),weight)
                unit.light.FillTransparency=math.min(unit.light.FillTransparency,1-(.614+.15*hot)*weight)
            elseif since>=.071 and not unit.solarJolt then
                unit.solarContact=nil
            end
            if cue then Show.afterPose(unit) end
        end
        if unit.candy or unit.fifth or unit.fieldHelmet then
            PeaFive.uniform(unit,now,scene.show and scene.show.winner==i and scene.show)
            if unit.candy then unit.candy.fx.actor(unit,now) end
        end
        if not result and not presenting then Surface.travel(scene,unit,now) end
        drawTurn(scene,unit,mine,now,presenting)
        local extend=mine and .25 or 0
        local pointer=cf
        local dash,automatic
        if mine and scene.route then
            dash,automatic=View.bowlDirection()
            pointer=CFrame.new(position)*CFrame.Angles(0,-dash,0)
        elseif unit.bowling and unit.rollYaw then
            pointer=CFrame.new(position)*CFrame.Angles(0,-unit.rollYaw,0)
        end
        unit.arrow.Transparency=presenting and 1 or mine and 0 or .42
        local ranged=mine and scene.phase=="fight" and unit.kind~="Nut"
        unit.arrow.Color=ranged and directTint or team[i]
        if ranged then unit.arrow.Transparency=1 end
        unit.arrow.CFrame=pointer*CFrame.new(1.36+extend,.08,0)
        if unit.guard then
            for _,segment in ipairs(unit.guard) do
                local p=segment.part
                local shield=segment.side=="front" and unit.frontGuard or unit.backGuard
                p.CFrame=cf*segment.offset
                p.Color=guardTint[shield] or guardTint[Combat.nut.guard]
                p.Transparency=(not mine or result or scene.phase~="fight") and 1 or shield==0 and .24 or .05
                local flash=unit.guardPulse
                local lit=flash and flash.side==segment.side and flash.at==unit.flashAt and Display.peak>0 and now-flash.at<.16
                p.Material=lit and Display.peak>=1 and Enum.Material.Neon or Enum.Material.SmoothPlastic
                if lit then
                    local tint=flash.refund~=nil and directTint or flash.blocked and Color3.fromRGB(129,238,227) or Color3.fromRGB(242,103,66)
                    p.Color=p.Color:Lerp(tint,Display.strength(flash.refund~=nil))
                    p.Transparency=math.min(p.Transparency,1-(.92-.65*((now-flash.at)/.16)^2)*Display.strength(flash.refund~=nil))
                end
            end
        end
        for j,p in ipairs(unit.fins) do
            local sign=j==1 and -1 or 1
            p.Transparency=unit.arrow.Transparency
            p.Color=unit.arrow.Color
            p.CFrame=pointer*CFrame.new(1.78+extend,.08,.157*sign)*CFrame.Angles(0,.65*sign,0)
        end
        if unit.reflection then drawTwin(scene,unit,unit.reflection,now,dt,mine,presenting) end
        if unit.echoRig then drawTwin(scene,unit,unit.echoRig,now,dt,mine,presenting) end
        if mine and scene.route then
            drawRoute(scene,unit,dash,now,automatic)
            for _,p in ipairs(scene.dots) do p.Transparency=1 end
        elseif mine and Combat.plants[unit.kind].ground and scene.phase=="fight" then
            for _,p in ipairs(scene.dots) do p.Transparency=1 end
        elseif mine and (scene.phase=="launch" or scene.phase=="fight") then
            local launch=scene.phase=="launch"
            local count=launch and 7 or 3
            -- A small travelling pulse on the existing sight, timed to the
            -- next shot. Its position always follows the player's pointer.
            local lead=not launch and unit.kind~="Nut" and unit.due and (unit.due-now) or nil
            for j=1,count do
                if not scene.dots[j] then
                    local size=launch and .19 or .196-.024*j
                    local p=decoration(scene.root,launch and "Aim" or "Sight",Vector3.new(size,size,size),Color3.fromRGB(255,246,172))
                    p.Shape=Enum.PartType.Ball
                    scene.dots[j]=p
                end
                if unit.kind=="Frost" then
                    scene.dots[j].Color=tracking and Color3.fromRGB(119,237,255) or Color3.fromRGB(255,246,172)
                end
                local pos=cf*CFrame.new(2.1+j*(launch and .67 or .43),ranged and 2.21 or .16,0)
                local x,y=Combat.fromWorld(scene.field,pos.X,pos.Z)
                local glow=0
                if lead then
                    glow=Display.reduce and 0 or math.max(0,1-math.abs(lead-(3-j)*.047)/.065)
                    local size=.19-.024*j+.068*glow
                    scene.dots[j].Size=Vector3.new(size,size,size)
                end
                scene.dots[j].Transparency=(x<0 or x>Combat.width or y<0 or y>Combat.height) and 1 or (launch and 0 or .13*j*(1-glow))
                scene.dots[j].CFrame=pos
            end
        end
    end
    -- Sample breath, embers and nose smoke at this frame's animated joints.
    if scene.garden then scene.garden.draw(scene,now,presenting) end
    Effects.draw(scene,now,time)
    if scene.gourd then scene.gourd.draw(scene,now) end
    for _,shot in pairs(scene.shots) do
        shot.drawn=true
        shot.now=Effects.flight(shot,shot.from,shot.to,alpha)

        local age=now-shot.created
        if shot.emitter then
            local lip=shot.emitter.muzzle
            if lip then
                -- A player may have turned while the packet was in flight. Fade
                -- the muzzle correction out rather than snapping their aim back.
                local alignment=math.cos(shot.flightYaw-shot.emitter.facing)
                local weight=math.max(0,math.min(1,(alignment-.8)/.18))
                local exit=lip.CFrame*CFrame.new(lip.Size.X*.47,0,0)
                shot.exitOffset=(exit.Position-shot.from)*weight
                if shot.emitter.kind=="Pea" and weight>=.99 and shot.axis then
                    shot.departure=exit.Position
                    shot.exitOffset=exit.Position-shot.now
                end
            end
            shot.emitter,shot.flightYaw=nil,nil
        end
        -- Apply only to the rendered pea. Never feed the correction back to
        -- track(), the movement simulation, the camera, or the damage test.
        local display=shot.now
        if shot.exitOffset and age<.065 then
            display=display+shot.exitOffset*(1-age/.065)^2
        else
            shot.exitOffset=nil
        end
        -- The forward lunge can pass the first interpolated snapshot. Leave the
        -- moving lip in one direction even with the slower observer cadence.
        if shot.departure then
            local dir=shot.axis
            local delta=display-shot.departure
            local along=delta.X*dir.X+delta.Z*dir.Z
            -- Carry half speed until the incoming track catches up, blending
            -- the two velocities over the last fraction of a ball diameter.
            local advance=.51*Combat.shotSpeed*scene.field.scale*math.min(age,.225)
            local margin=math.min(.44,age*5)
            local gap=advance-along
            if gap>=margin then
                display=display+dir*gap
            elseif gap<=-margin then
                shot.departure=nil
            else
                display=display+dir*((gap+margin)^2/(4*margin))
            end
        end
        shot.display,shot.displayTime=display,now
        Effects.spin(shot,workspace.CurrentCamera,age,display)
    end
end

function View.observe(v)
    if active then return end
    local id=v.field.id
    local scene=spectators[id]
    if not scene or scene.generation~=v.generation then
        if scene then scene.root:Destroy() end
        scene=newScene(v)
        spectators[id]=scene
    end
    update(scene,v)
end

local function cameraKick(scene,channel,now)
    local p=scene[channel]
    if not p then return 0,0 end
    local t=(now-p.at)/p.duration
    if t>=1 or Display.reduce or Effects.feedback.camera==0 then
        scene[channel]=nil
        return 0,0
    end
    if t<0 then return 0,0 end
    local value=p.wave and p.wave(t) or math.sin(t*math.pi*2)*(1-t)
    return p.x*p.strength*value,p.z*p.strength*value
end
-- Keep a separate envelope per shell so a hit or a second drop cannot
-- cancel the first recoil. Aim compensation uses this exact capped sum.
local function shakeOffset(scene,now)
    if not (scene.punch or scene.crushPulse or scene.shardPulse or scene.icePulse or scene.blastPulse or scene.drillPulse
        or scene.solarShotPulse or scene.solarRailPulse or scene.solarWallPulse or scene.solarHitPulse or scene.solarTakenPulse) then return nil end
    local x,z=cameraKick(scene,"punch",now)
    local wx,wz=cameraKick(scene,"crushPulse",now)
    local sx,sz=cameraKick(scene,"shardPulse",now)
    local ix,iz=cameraKick(scene,"icePulse",now)
    local bx,bz=cameraKick(scene,"blastPulse",now)
    local dx,dz=cameraKick(scene,"drillPulse",now)
    x,z=x+wx+sx+ix+bx+dx,z+wz+sz+iz+bz+dz
    if scene.solarShotPulse or scene.solarRailPulse or scene.solarWallPulse or scene.solarHitPulse or scene.solarTakenPulse then
        local ax,az=cameraKick(scene,"solarShotPulse",now)
        local rx,rz=cameraKick(scene,"solarRailPulse",now)
        local hx,hz=cameraKick(scene,"solarHitPulse",now)
        local tx,tz=cameraKick(scene,"solarTakenPulse",now)
        local kx,kz=cameraKick(scene,"solarWallPulse",now)
        -- In close quarters suppress the older undertow of this shot.
        -- Other seats and non-solar camera channels keep their own gain.
        local strike=scene.solarHitPulse
        if strike and now>=strike.at then
            if scene.solarRailPulse and scene.solarRailPulse.at<=strike.at then rx,rz=rx*.17,rz*.17 end
            if scene.solarShotPulse and scene.solarShotPulse.at<=strike.at then ax,az=ax*.29,az*.29 end
        end
        x,z=x+ax+rx+hx+tx+kx,z+az+rz+hz+tz+kz
    end
    local d=math.sqrt(x*x+z*z)
    if d>0 then return Vector3.new(x,0,z)*(Effects.feedback.camera*math.min(1,.52/d)) end
    return nil
end
-- Fit the outer edge and the raised wall chips between the actual HUD rows.
-- The camera slides along its up vector. This changes screen Y only, so a
-- wide screen does not need the same padding as a phone with a top inset.
local hud
function View.hudBounds(root,top,bottom)
    hud={root=root,top=top,bottom=bottom,gui=game:GetService("GuiService")}
end
local function fitRails(center,distance,field,halfX,halfZ,aspect,tan,top,bottom)
    local up,back=.726,.69
    local height=center.Y-field.y
    local z=center.Z-field.z
    local function edge(d,h)
        local y,x=h-height,d-z
        return x*up-y*back,x*back+y*up
    end
    -- This includes the 0.52-stud camera kick even at the closest zoom.
    local high,far=edge(-halfZ-.81,1.93)
    local low,near=edge(halfZ+.81,-.16)
    local _,corner=edge(halfZ+.81,1.93)
    local t,b=(top-.5)*2*tan,(bottom-.5)*2*tan
    local span=(low-high+b*near-t*far)/(b-t)
    local width=(halfX+.86)/(aspect*tan)+corner
    distance=math.max(distance,span,width)
    local lo=t*(distance-far)-high
    local hi=b*(distance-near)-low
    local shift=math.max(lo,math.min(hi,0))
    return center+Vector3.new(0,back,-up)*shift,distance
end
local function cameraFrame(camera)
    local f=active.field
    local size=camera.ViewportSize
    -- Vertical FOV and the narrower of the two screen axes determine framing.
    local aspect=math.max(.2,size.X/math.max(1,size.Y))
    local halfX,halfZ=Combat.width*f.scale*.5,Combat.height*f.scale*.5
    local tan=math.tan(math.rad(18))
    local distance=math.max((halfZ+1.5)/tan,(halfX+2)/aspect/tan+halfZ*.69+1.25)
    local center=Vector3.new(f.x,f.y+1.2,f.z+1.6)
    local now=os.clock()
    local dt=math.min(.075,now-(active.cameraTime or now))
    active.cameraTime=now
    local a,b=active.actors[1],active.actors[2]
    local zoom=0
    if active.phase=="fight" and a and b then
        local sep=a.now-b.now
        local focus=(a.now+b.now)*.5
        local reach=math.max(math.abs(focus.X-f.x)/(halfX-6),math.abs(focus.Z-f.z)/(halfZ-4.8))
        for _,s in pairs(active.shots) do
            reach=math.max(reach, math.abs(s.now.X-f.x)/(halfX-2),math.abs(s.now.Z-f.z)/(halfZ-2.8))
        end
        zoom=.046*math.max(0,1-math.sqrt(sep.X^2+sep.Z^2)/18)*math.max(0,1-reach)
    end
    if not active.pointer and not active.route then
        local age=active.squadAt and now-active.squadAt
        if age and age>=0 and age<.34 and not Display.reduce then
            zoom=zoom+.046*math.sin(math.pi*age/.34)*Effects.feedback.camera
        end
        active.zoom=(active.zoom or 0)+(zoom-(active.zoom or 0))*(1-math.exp(-dt*4))
    end
    distance=distance*(1-(active.zoom or 0))
    -- Keep the complete court in frame while the king is descending.
    if active.rainPull and active.phase=="fight" and not Display.reduce and not active.spot then
        distance=distance*(1+active.rainPull*Effects.feedback.camera)
    end
    -- Give the airborne tail room above the court. Freeze this adjustment
    -- during aiming so a stationary pointer still targets the same spot.
    if active.serpentLift or active.serpentFrame then
        if Display.reduce or Effects.feedback.camera==0 then
            active.serpentFrame=nil
        elseif not (active.pointer or active.spot or active.route) then
            local wanted=active.phase=="fight" and active.serpentLift or 0
            local f=active.serpentFrame or 0
            f=f+(wanted-f)*(1-math.exp(-dt*13))
            active.serpentFrame=f>.001 and f or nil
        end
        local lift=(active.serpentFrame or 0)*math.min(1,Effects.feedback.camera)
        center=center+Vector3.new(0,3.5*lift,0)
        distance=distance*(1+.135*lift)
    end
    if hud and (active.phase=="fight" or active.phase=="launch") and not active.show and size.Y>0 then
        local inset=hud.gui:GetGuiInset()
        local h=hud.root.AbsoluteSize.Y
        if h>0 then
            local y0=math.min(.39,(inset.Y+hud.top*h)/size.Y)
            local y1=math.clamp((inset.Y+hud.bottom*h)/size.Y,.61,.97)
            center,distance=fitRails(center,distance,f,halfX,halfZ,aspect,tan,y0,y1)
        end
    end
    -- Apply shake only after framing. projectPointer subtracts precisely
    -- this translation, so feedback cannot change a held shot's direction.
    active.shake=shakeOffset(active,now)
    if active.shake then center=center+active.shake end
    local winner=active.actors[active.result]
    local direction=Vector3.new(0,.726,.69).Unit
    if active.show then
        center,distance,direction=Show.camera(active,center,distance,aspect,Effects.feedback.camera)
    elseif winner and active.finish then
        local age=now-active.finish
        if active.finisher and Effects.feedback.camera>0 and not Display.reduce then
            -- Ease towards the last visible contact during the pose hold, then release.
            local e=active.finisher
            local f=math.max(0,math.min(1,age/.15,(.62-age)/.47))
            local weight=f*f*(3-2*f)*Effects.feedback.camera
            center=center:Lerp(point(active,e.x,e.y,1.38),.13*weight)
            distance=distance*(1-.098*weight)
        end
        local zoom=math.min(1,math.max(0,(age-.65)/.35))
        zoom=zoom*zoom*(3-2*zoom)
        center=center:Lerp(winner.now+Vector3.new(0,1.7,0),zoom)
        distance=distance*(1-.55*zoom)
    end
    camera.CameraType=Enum.CameraType.Scriptable
    camera.FieldOfView=36
    local target=CFrame.lookAt(center+direction*distance,center)
    local fader=math.min(1,(now-active.entered)/.38)
    camera.CFrame=active.entry:Lerp(target,1-(1-fader)^3)
    camera.Focus=CFrame.new(center)
end
function View.configure(camera,vibration)
    return Effects.feedback.configure(active,camera,vibration)
end

function View.reward()
    local r=active and active.reward
    if r and os.clock()-r.at<.66 then return r end
end

function View.squadAge()
    if active and active.phase=="fight" and active.squadAt then
        local age=os.clock()-active.squadAt
        if age<.42 then return age end
    end
end

function View.display(v)
    local inMatch=v.phase=="choose" or v.phase=="intro" or v.phase=="launch" or v.phase=="fight" or v.phase=="result"
    if active and (not inMatch or active.generation~=v.generation) then
        Effects.feedback.stop(active)
        if active.rainGrade then active.rainGrade:Destroy() active.rainGrade=nil end
        if active.serpentGrade then active.serpentGrade:Destroy() active.serpentGrade=nil end
        active.root:Destroy()
        active=nil
    end
    if not inMatch then
        if savedCamera then
            local cam=workspace.CurrentCamera
            if cam then
                cam.FieldOfView=savedCamera.fov
                cam.CFrame=savedCamera.frame
                cam.Focus=savedCamera.focus
                cam.CameraType=savedCamera.mode
            end
            savedCamera=nil
        end
        return
    end
    if not active then
        for id,scene in pairs(spectators) do scene.root:Destroy() spectators[id]=nil end
        active=newScene(v)
    end
    if active.phase~=v.phase then
        View.preview(false)
        View.previewTurn(false)
        active.override,active.pointer,active.reverse,active.spot,active.queuedSpot,active.snap=nil,nil,nil,nil,nil,nil
        for i,p in pairs(active.dots) do p:Destroy() active.dots[i]=nil end
    end
    update(active,v)
end

function View.chilled(i)
    local u=active and active.actors[i]
    return u and u.chilled or false
end

function View.stunned(i)
    local u=active and active.actors[i]
    return u and u.stunned or false
end

function View.health(i)
    local u=active and active.actors[i]
    return u and u.hp
end

function View.release(queue)
    if not active then return end
    if active.spot then
        active.queuedSpot=queue and active.spot or nil
        active.queuedUntil=os.clock()+.18
        active.override,active.spot=nil,nil
    end
    active.pointer,active.reverse,active.snap=nil,nil,nil
end

-- Holding an aim point while flipping tracks that point with the other
-- face until release. The last absolute orientation then stays locked.
function View.flip()
    if not active or active.phase~="fight" then return end
    local u=active.actors[active.seat]
    if not u or u.kind~="Nut" then return end
    local a=active.override or u.angle
    active.override=a>=0 and a-math.pi or a+math.pi
    if active.pointer then active.reverse=not active.reverse end
    return active.override
end

function View.melonSpot()
    return active and active.spot
end

function View.direction()
    return active and active.override
end

function View.aim(pos,held,dt,instant)
    if not active then return end
    if held then
        local tracking=active.pointer~=nil
        active.pointer,active.snap=pos,instant
        if tracking and not instant and active.override and not active.spot then return active.override end
    end
    if active.swapAim then return end
    local target=pointerAngle(active,pos)
    if not target then return active.override end
    if active.reverse then target=target>=0 and target-math.pi or target+math.pi end
    active.override=active.snap and target or turnToward(active.override,target,dt)
    return active.override
end

Run:BindToRenderStep("GardenCourt",Enum.RenderPriority.Camera.Value+1,function()
    local now=os.clock()
    if active then
        local cam=workspace.CurrentCamera
        if cam then
            savedCamera=savedCamera or {frame=cam.CFrame,focus=cam.Focus,mode=cam.CameraType,fov=cam.FieldOfView}
            if not active.entry then active.entry,active.entered=cam.CFrame,now end
            if not active.show then cameraFrame(cam) end
        end
        draw(active,now)
        if cam and active.show then cameraFrame(cam) end
    end
    for id,scene in pairs(spectators) do
        if now-scene.received>.55 then
            scene.root:Destroy()
            spectators[id]=nil
        else draw(scene,now) end
    end
end)
return View
