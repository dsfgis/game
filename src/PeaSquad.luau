-- Four ground markers belong to a single court actor. No target, health,
-- collision, input or simulation state lives in these client-side models.
local storage=game:GetService("ReplicatedStorage")
local Combat=require(storage:WaitForChild("Combat"))
local Models=require(storage:WaitForChild("PlantModels"))
local Display=require(storage:WaitForChild("DisplaySettings"))
local Audio=require(storage:WaitForChild("CourtAudio"))
local skill=Combat.peaSquad
local vec,move,turn,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local pi,sin,cos=math.pi,math.sin,math.cos
local gold,lemon,cream=rgb(255,177,34),rgb(255,231,82),rgb(255,250,192)
local lime,mint=rgb(196,251,71),rgb(113,247,186)
local up=vec(0,1,0)
local Squad={}

local function ease(t)
    t=math.min(1,math.max(0,t))
    return t*t*(3-2*t)
end

-- Short-lived geometry is owned by the court, actor or projectile. All
-- curves are evaluated in local space on the current rendered frame.
local function bits(parent,sphere,name,n,color)
    local list={}
    for i=1,n do
        local p=sphere(parent,name,vec(.1,.1,.1),color)
        p.Transparency=1
        list[i]=p
    end
    return list
end
local function streak(p,a,b,width,alpha)
    local len=(b-a).Magnitude
    if len<.02 or alpha<=0 then p.Transparency=1 return end
    p.CFrame=CFrame.lookAt(a,b)*move(0,0,-len*.5)
    p.Size=vec(width,width,len+width*.5)
    p.Transparency=1-math.min(1,alpha)
end
local function ring(parts,base,r,width,alpha)
    if not parts then return end
    for i,p in ipairs(parts) do
        p.CFrame=base*turn(0,0,2*pi*i/#parts)*move(0,r,0)
        p.Size=vec(r*6.63/#parts,width,width)
        p.Transparency=1-math.min(1,math.max(0,alpha))
    end
end
local function cameraPlane(pos)
    return move(pos)*workspace.CurrentCamera.CFrame.Rotation
end
local function shine(p,hot)
    p.Material=hot and Display.peak>=.9 and Enum.Material.Neon or Enum.Material.SmoothPlastic
end

local function plant(q,scene,seed,seat,sphere)
    local root=Instance.new("Folder")
    root.Name="PeaSprout"
    root.Parent=q.root
    local x,z=Combat.toWorld(scene.field,seed.x,seed.y)
    local ground=vec(x,scene.field.y+.065,z)
    local tint=seat==(scene.seat or 1) and rgb(56,214,201) or rgb(255,137,70)
    local patch=sphere(root,"SproutMark",vec(.94,.052,.73),tint)
    patch.CFrame=move(ground)
    patch.Transparency=.31
    local leaves={}
    for i=-1,1,2 do
        local color=i==1 and rgb(193,239,66) or rgb(104,196,47)
        if q.candy then color=i==-1 and q.candy.light or q.candy.lime end
        local blade=sphere(root,"SeedLeaf",vec(.70,.18,.43),color)
        blade.CFrame=move(ground)*turn(0,.77*seed.id,0)*move(i*.28,.18,0)*turn(0,0,i*.43)
        leaves[#leaves+1]=blade
    end
    return {root=root,ground=ground,patch=patch,leaves=leaves,candy=q.candy,skin=q.skin,form=q.form}
end

local function seedling(parent,name,scale,skin,form)
    local model=Models.clone("Pea",true,skin,form,true)
    model.Name=name
    model.PrimaryPart=model:WaitForChild("Root")
    model:ScaleTo(scale)
    local parts={}
    for _,part in ipairs(model:GetChildren()) do
        if part:IsA("BasePart") then
            part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false
            parts[#parts+1]={p=part,opacity=1-(part.Transparency or 0)}
        end
    end
    model.Parent=parent
    return model,parts
end

local function lift(p,index,sphere)
    local model,parts=seedling(p.root,"SquadPea",.52,p.skin,p.form)
    model:PivotTo(move(p.ground)*move(0,-2,0))
    p.parts=parts
    p.model,p.index=model,index
    p.patch.Size=vec(1.48,.06,1.24)
    if not Display.reduce then
        p.line=bits(p.root,sphere,"SproutLink",1,mint)[1]
        if not Display.sparse then p.ribbon=bits(p.root,sphere,"GatherRibbon",4,lemon) end
        p.flares=bits(p.root,sphere,"SproutGleam",Display.sparse and 0 or 2,cream)
    end
    if not Display.sparse and not Display.reduce then
        p.clods={}
        for j=1,5 do
            local leaf=j%2==0
            local bit=sphere(p.root,leaf and "SproutFlake" or "SproutSoil",
                leaf and vec(.31,.076,.13) or vec(.16,.127,.14),p.candy and (leaf and p.candy.lime or p.candy.white) or leaf and rgb(180,227,52) or rgb(128,80,40))
            bit.Transparency=1
            p.clods[j]=bit
        end
    end
end

local function formation(q,scene,seat,sphere)
    local root=Instance.new("Folder")
    root.Name,root.Parent="SquadCharge",q.root
    q.fx=root
    local fifth=scene.actors[seat].candy or scene.actors[seat].fifth
    q.orb=bits(root,sphere,"SquadFocus",1,fifth and fifth.lime or lemon)[1]
    if fifth then
        q.halo=bits(root,sphere,"FocusHalo",1,fifth.edge)[1]
        q.white=bits(root,sphere,"FocusCore",1,fifth.white)[1]
        q.halo.Material,q.white.Material=Enum.Material.SmoothPlastic,Enum.Material.SmoothPlastic
    end
    if not Display.sparse and not Display.reduce then
        q.target=bits(root,sphere,"SquadTarget",4,mint)
        q.cross=bits(root,sphere,"FocusStar",2,cream)
        q.motes=bits(root,sphere,"FocusLeaf",8,fifth and fifth.candy and fifth.lime or lime)
    end
    if scene.seat==seat and q.rise<.18 then
        scene.squadAt=q.sample-q.rise
        Audio.squad(scene,"rise",q.sample)
    end
end

local function elapsed(q,now)
    return q.paused and 0 or math.max(0,math.min(.1,now-q.sample))*q.rate
end
function Squad.focus(unit,now)
    local q=unit.squad
    if not q or not q.gather then return 0 end
    return ease((q.gather+elapsed(q,now))/skill.finishGap)
end

-- Reconstruct the current formation even for a spectator joining mid-volley.
-- A seed's shot id remains stable when the oldest entry rolls out of the list.
function Squad.sync(unit,scene,seat,b,time,now,sphere)
    local q=unit.squad
    if not b or scene.phase~="fight" or scene.result then
        if q then q.root:Destroy() unit.squad=nil end
        return
    end
    local seeds=b.sprouts or {}
    if not q and #seeds==0 and not b.squadSeeds then return end
    if not q then
        local root=Instance.new("Folder")
        root.Name="PeaSquad"
        root.Parent=unit.root
        -- Keep the summoner's outfit on the formation, including late joins.
        q={root=root,plants={},candy=unit.candy,skin=unit.skin,form=unit.form}
        unit.squad=q
    end
    if b.nextSquad then
        local rate=b.iceUntil and Combat.double.attackRate or 1
        local left=math.max(0,b.nextSquad-time)*rate
        q.rise=b.squadIndex==1 and math.max(0,skill.rise-left) or skill.rise
        q.sample,q.paused,q.rate=now,b.stunUntil~=nil,rate
        if not q.fx then formation(q,scene,seat,sphere) end
        if b.squadIndex==skill.count then
            if not q.gather and scene.seat==seat and left>.13 then Audio.squad(scene,"gather",now) end
            q.gather=math.max(0,skill.finishGap-left)
        end
    elseif q.fx then
        q.fx:Destroy()
        q.rise,q.gather,q.fx=nil,nil,nil
        q.orb,q.target,q.cross,q.motes=nil,nil,nil,nil
        q.halo,q.white,q.sugar=nil,nil,nil
    end
    local current={}
    local function marker(seed)
        local p=q.plants[seed.id]
        if not p then
            p=plant(q,scene,seed,seat,sphere)
            q.plants[seed.id]=p
        end
        current[seed.id]=true
        return p
    end
    for _,seed in ipairs(seeds) do marker(seed) end
    for index,seed in ipairs(b.squadSeeds or {}) do
        local p=marker(seed)
        if not p.model then lift(p,index,sphere) end
    end
    for id,p in pairs(q.plants) do
        if not current[id] then
            if p.model then p.retire=p.retire or now
            else p.root:Destroy() q.plants[id]=nil end
        end
    end
end

function Squad.fire(unit,e,now)
    if not unit.squad then return end
    local slot=Combat.squadSlot(e.squad)
    if not slot then return end
    for _,p in pairs(unit.squad.plants) do
        if p.index==slot then
            p.shot,p.yaw,p.heavy=now,math.atan2(e.ny,e.nx),e.squad>skill.seeds
            return
        end
    end
end

local function pose(p,age,now,enemy,focus,lip,lock)
    local growth=ease(age/.146)
    local sink=p.retire and ease((now-p.retire-.046)/.195) or 0
    local delta=enemy-p.ground
    local yaw=p.shot and now-p.shot<.135 and p.yaw or math.atan2(delta.Z,delta.X)
    if focus>0 then
        local d=lip-p.ground
        local diff=math.atan2(d.Z,d.X)-yaw
        yaw=yaw+math.atan2(sin(diff),cos(diff))*ease(focus*3.5)
    end
    local recoil=p.shot and sin(pi*math.min(1,(now-p.shot)/.135)) or 0
    recoil=recoil*(p.heavy and 1.63 or 1)
    local hop=Display.reduce and 0 or .36*sin(pi*ease(age/.218))+.27*focus
    local height=1-growth+sink
    if not Display.reduce then yaw=yaw+(p.index%2==0 and 1 or -1)*.72*(1-ease(age/.19)) end
    p.model:PivotTo(move(p.ground)*turn(0,-yaw,0)*move(-.09*recoil,hop-height*2.1,0)
        *turn(0,0,Display.reduce and 0 or .14*recoil+.29*sink))
    p.patch.Transparency=.31+.69*sink
    for _,blade in ipairs(p.leaves) do blade.Transparency=sink end
    -- Dissolve each helper towards the barrel. Keep its original opacity
    -- (including invisible pivots) and never restore it after the launch.
    if focus>0 or p.fade then
        p.fade=math.max(p.fade or 0,ease((focus-.26)/.68))
        for _,item in ipairs(p.parts) do item.p.Transparency=1-item.opacity*(1-p.fade) end
        p.patch.Transparency=.31+.69*math.max(p.fade,sink)
        for _,blade in ipairs(p.leaves) do blade.Transparency=math.max(p.fade,sink) end
    end
    if p.line then
        local from=p.ground+vec(.74*cos(yaw),1.24+hop,.74*sin(yaw))
        local to=focus>0 and lip or enemy+up*1.52
        local weight=focus>0 and math.sin(pi*focus)^.5 or lock
        if p.retire or Display.reduce then weight=0 end
        p.line.Color=focus>0 and (p.candy and p.candy.light or lemon) or (p.candy and p.candy.lime or mint)
        shine(p.line,focus>0)
        local bent=p.ribbon and focus>0
        local bend=up*(.91+.24*focus)+vec(-sin(yaw),0,cos(yaw))*(p.index%2==0 and .62 or -.62)
        local elbow=bent and from:Lerp(to,.2)+bend*sin(pi*.2) or to
        streak(p.line,from,elbow,focus>0 and .092 or .046,weight*Display.trail)
        if p.ribbon then
            local start=elbow
            for j,part in ipairs(p.ribbon) do
                local f=(j+1)/5
                local spot=from:Lerp(to,f)+bend*sin(pi*f)
                local hot=1-ease(math.abs(f-focus)*2)
                part.Color=(p.candy and p.candy.lime or mint):Lerp(p.candy and p.candy.white or cream,math.min(1,focus*.85+.36*hot))
                streak(part,start,spot,.066+.129*hot,bent and weight*Display.trail or 0)
                start=spot
            end
        end
        for j,part in ipairs(p.flares) do
            local t=math.min(1,focus*(1.27-.27*(j-1)))
            local spot=from:Lerp(to,t)+bend*sin(pi*t)
            local r=.11+.19*weight
            part.Size=focus>0 and vec(r,r,r) or vec(.36,.062,.064)
            part.CFrame=cameraPlane(spot)*turn(0,0,j*pi*.5)
            part.Transparency=1-weight*Display.strength(true)
        end
    end
    if p.clods then
        local t=math.min(1,math.max(0,age/.28))
        for j,part in ipairs(p.clods) do
            local a=j*2.4+p.index
            local r=.23+t*(.7+.16*(j%3))
            part.CFrame=move(p.ground)*move(r*cos(a),(.71+.15*(j%3))*4*t*(1-t),r*sin(a))*turn(t*5,a,t*9)
            part.Transparency=(Display.reduce or t==0) and 1 or ease((t-.54)/.46)
        end
        if t>=1 then
            for _,bit in ipairs(p.clods) do bit:Destroy() end
            p.clods=nil
        end
    end
end

local function muzzle(unit)
    local lip=unit.muzzle
    if lip and lip.CFrame then return (lip.CFrame*move(lip.Size.X*.47,0,0)).Position end
    return unit.now+up*2.53
end

local function channel(q,unit,now,lock,focus,lip)
    local motion=not Display.reduce and not q.paused
    local a=motion and now*2.4 or 0
    if q.target then
        for i,mark in ipairs(q.target) do
            local rot=i*pi/2+.47+a*.32
            mark.Size=vec(.39,.056,.94)
            mark.CFrame=move(unit.opposite)*turn(0,rot,0)*move(0,.075,2.18-.57*lock)
            mark.Transparency=1-lock*Display.trail
        end
    end
    local orb=(.13+focus*1.26)*(unit.candy and unit.candy.bigScale or q.halo and unit.fifth.scale or 1)
    if unit.candy and focus>0 then
        -- Match the opening frame of the tracked shot, including the
        -- launch compression. The last petal settles as the cream arrives.
        orb=unit.candy.finishDiameter*(.069+.74*focus)
        q.sugar=q.sugar or unit.candy.charge(q.fx)
        q.sugar(cameraPlane(lip),orb,(focus*focus-1)*.68,focus)
    end
    q.orb.Size=vec(orb,orb,orb)
    q.orb.CFrame=move(lip)
    q.orb.Transparency=unit.candy and 1 or 1-ease(focus*3)*.96
    shine(q.orb,not q.halo)
    if q.halo then
        q.halo.Size,q.halo.CFrame=q.orb.Size*1.24,q.orb.CFrame
        q.halo.Transparency=1-ease(focus*3)*(Display.reduce and .07 or unit.candy and .092 or .15)
        q.white.Size=q.orb.Size*.41
        q.white.CFrame=cameraPlane(lip)*move(-.052*orb,.038*orb,.384*orb)
        q.white.Transparency=unit.candy and 1 or 1-ease(focus*3)*.59
    end
    if q.cross then
        for i,part in ipairs(q.cross) do
            part.Size=vec(.21+2.49*focus,.106,.072)
            part.CFrame=cameraPlane(lip)*turn(0,0,i*pi*.5+.22)*move(0,0,.54)
            part.Transparency=1-ease((focus-.54)/.46)*Display.strength(true)
        end
        for i,p in ipairs(q.motes) do
            local angle=i*pi/4+a
            local t=ease((focus-.026*i)*1.33)
            local start=unit.now+vec(2.32*cos(angle),.13,2.32*sin(angle))
            p.CFrame=move(start:Lerp(lip,t)+up*sin(t*pi)*1.13)*turn(angle,t*6,angle)
            p.Size=vec(.38,.091,.16)
            p.Transparency=Display.reduce and 1 or 1-sin(t*pi)*Display.trail
        end
    end
end

function Squad.draw(unit,now)
    local q=unit.squad
    if not q then return end
    local age=q.rise and q.rise+elapsed(q,now) or skill.rise
    local focus=Squad.focus(unit,now)
    local lock=Display.reduce and 0 or ease((age-.205)/.072)*(1-ease((age-.344)/.056))
    local lip=muzzle(unit)
    if q.fx then channel(q,unit,now,lock,focus,lip) end
    for id,p in pairs(q.plants) do
        if p.retire and now-p.retire>=.25 then
            p.root:Destroy()
            q.plants[id]=nil
        elseif p.model then
            pose(p,age-.065-.032*(p.index-1),now,unit.opposite,focus,lip,lock)
        end
    end
    if not q.fx and not next(q.plants) then q.root:Destroy() unit.squad=nil end
end

-- The launch rings stay where the shot left the muzzle, even if the player
-- immediately turns. Their lifetime is independent of a point-blank hit.
function Squad.launch(unit,e,now,sphere)
    if Display.reduce then return end
    local root=Instance.new("Folder")
    root.Name,root.Parent="SquadCannon",unit.root
    unit.cannon={root=root,stamp=now,yaw=math.atan2(e.ny,e.nx),
        wave=bits(root,sphere,"CannonWave",Display.sparse and 8 or 12,cream),
        echo=not Display.sparse and bits(root,sphere,"CannonEcho",10,unit.candy and unit.candy.lime or unit.fifth and unit.fifth.lime or gold),
        dust=bits(root,sphere,"CannonDust",Display.sparse and 0 or 7,unit.candy and unit.candy.light or lime)}
end
function Squad.blast(unit,now)
    local c=unit.cannon
    local age=now-c.stamp
    if age>=.29 or Display.reduce then c.root:Destroy() unit.cannon=nil return end
    if not c.origin then
        c.origin=move(muzzle(unit))*turn(0,-c.yaw,0)
        c.ground=move(unit.now)*turn(0,-c.yaw,0)
    end
    local t=math.min(1,age/.222)
    local u=math.max(0,(age-.047)/.245)
    local plane=c.origin*turn(0,pi*.5,0)
    ring(c.wave,plane*move(0,0,.86*t),.46+1.63*(2*t-t*t),.14-.09*t,(1-t*t)*Display.trail)
    ring(c.echo,plane*move(0,0,-.66*u),.36+1.34*u,.107,math.sin(pi*u)*Display.trail)
    local f=age/.29
    for i,p in ipairs(c.dust) do
        p.Size=vec(.49,.081,.16)
        p.CFrame=c.ground*turn(0,(i-4)*.34,0)*move(-.84-f*(1.16+.16*(i%3)),.14+.75*sin(f*pi),0)*turn(0,i,f*5)
        p.Transparency=1-(1-f)*Display.trail
    end
end

-- A translucent gold hull around two offset, counter-rotating highlights.
function Squad.core(shot,sphere)
    local d=shot.diameter
    shot.body.Transparency=.46
    shot.shell=sphere(shot.part,"SolarHull",vec(1.035,1.035,1.035)*d,gold)
    shot.shell.Transparency=.21
    shot.heart=sphere(shot.part,"PeaHeart",vec(.83,.83,.34)*d,lemon)
    shot.light=sphere(shot.part,"PeaHoney",vec(.59,.52,.19)*d,cream)
    shot.ink.Color=rgb(171,98,23)
    shot.glint.Color=cream
    if not Display.sparse and not Display.reduce then
        shot.goldRays={}
        for i=1,8 do
            shot.goldRays[i]=sphere(shot.part,"GoldenRay",vec(.086,i%2==0 and .33 or .18,.08)*d,i%2==0 and lemon or cream)
        end
        shot.arc=bits(shot.part,sphere,"GoldArc",6,cream)
        shot.bow=bits(shot.part,sphere,"SeedBow",10,cream)
        shot.wake=bits(shot.part,sphere,"SolarWake",3,gold)
    end
end

function Squad.trail(shot,sphere)
    if Display.reduce or Display.sparse and not shot.heart then return end
    local n=shot.heart and not Display.sparse and 8 or 4
    local f=shot.fifth
    shot.strands={bits(shot.part,sphere,"SolarCoil",n,f and f.white or lemon),
        bits(shot.part,sphere,"LeafCoil",n,f and f.edge or lime)}
end

-- The fifth-rank spiral samples the travelled arc. Classic shells retain
-- their directional wake and contact wave.
function Squad.twist(shot,path,t,d,rank)
    local k=shot.heart and 1 or .68
    local length=(shot.heart and 3.24+.44*rank or 1.85)*math.min(1,t/.082)
    local fade=Display.reduce and 0 or Display.trail*ease(t/.048)*(shot.fifth and .60 or 1)
    -- A shallow convex wave faces travel. It and the taper turn on the
    -- same tick as the projectile, without cutting through a banked corner.
    if shot.bow then
        local function point(index)
            local a=2*pi*index/#shot.bow
            local r=.574+.064*cos(2*a+8*t)
            return (path*move(r*d*cos(a),r*d*sin(a),d*(-.371+.091*sin(a*2+8*t)))).Position
        end
        for j,p in ipairs(shot.bow) do
            streak(p,point(j-1),point(j),d*.073,(j%5==0 and .13 or .79)*fade)
        end
        for j,p in ipairs(shot.wake) do
            local f=j/3
            p.Size=vec(.49-.31*f,.49-.31*f,.45+length*f)*d
            p.Color=j==3 and cream or gold
            p.CFrame=path*move(0,0,(.42+length*f*.48)*d)
            p.Transparency=1-fade*(.86-.45*f)
        end
    end
    for j,parts in ipairs(shot.strands) do
        local start
        for i=0,#parts do
            local f=i/#parts
            local a=j*pi+t*14-f*(shot.heart and 7.19 or 4.51)
            local r=(shot.heart and (.52+.14*sin(f*pi*1.72)-.31*f) or .36-.21*f)*d*k
            local point
            if shot.fifth and shot.wake then
                point=shot.fifth.flight.coil(shot,t,f,a,r)
            else
                point=(path*move(r*cos(a),r*sin(a),d*(.31+length*f))).Position
            end
            if start then
                local part=parts[i]
                if shot.fifth then
                    part.Color=j==1 and shot.fifth.white or shot.fifth.lime
                elseif shot.heart then
                    part.Color=j==1 and cream or rank>=1 and gold or lemon
                elseif rank>=1 then part.Color=j==1 and cream or gold end
                streak(part,start,point,d*(shot.heart and .192-.146*f or .099-.055*f),fade*(1-.66*f))
            end
            start=point
        end
    end
end
function Squad.spin(shot,facing,d,angle,t)
    local rank=shot.goldRank or 0
    local roll=Display.reduce and 0 or angle
    -- The shell flexes around the unchanged reference diameter on banks.
    local squeeze=not Display.reduce and shot.sparkAt and math.max(0,1-(t-shot.sparkAt)/.079)^2 or 0
    if squeeze>0 and shot.axis then
        local axis=workspace.CurrentCamera.CFrame:VectorToObjectSpace(shot.axis)
        shot.shell.CFrame=facing*turn(0,0,math.atan2(axis.Y,axis.X))
        shot.shell.Size=vec(1.035-.14*squeeze,1.035+.26*squeeze,1.035)*d
    else
        shot.shell.CFrame=facing
        shot.shell.Size=shot.body.Size*1.035
    end
    shot.heart.CFrame=facing*turn(0,0,-roll)*move(.036*d,0,.39*d)
    shot.light.CFrame=facing*turn(0,0,roll)*move(0,.088*d,.5*d)
    if rank>=1 then
        shot.heart.Color=rank>=3 and cream or lemon
        shot.light.Color=rank>=3 and rgb(255,255,240) or cream
    end
    shine(shot.light,rank>=3)
    if shot.goldRays then
        for i,p in ipairs(shot.goldRays) do
            p.CFrame=facing*turn(0,0,i*pi/4+angle*(.46+.1*rank))*move(0,d*(.64+.025*rank),0)
            p.Transparency=Display.reduce and 1 or 1-.88*Display.trail
        end
        if rank>=2 then
            for i,p in ipairs(shot.arc) do
                local a=angle*.87+math.floor((i-1)/3)*pi
                local j=(i-1)%3
                local function point(k)
                    return (facing*turn(0,0,a+k*.55)*move(0,d*(k%2==0 and .58 or .82),0)).Position
                end
                streak(p,point(j),point(j+1),.055*d,Display.reduce and 0 or Display.trail)
            end
        end
    end
end

function Squad.flower(root,sphere,e,fifth)
    local gold,lemon,cream,lime=fifth and fifth.lime or gold,fifth and fifth.light or lemon,
        fifth and fifth.white or cream,fifth and fifth.edge or lime
    local flower={gold=gold,cream=cream,lime=lime,candy=fifth and fifth.candy}
    if flower.candy and not Display.reduce and not Display.sparse then
        flower.puddles=bits(root,sphere,"SherbetDrop",9,gold)
    end
    if e and not Display.reduce then
        flower.axis=math.atan2(e.ny,e.nx)
        flower.pierce=bits(root,sphere,"SeedFan",Display.sparse and 5 or 11,cream)
        flower.husks=bits(root,sphere,"SeedHusk",Display.sparse and 0 or 7,gold)
    end
    for i=1,5 do
        local shard=flower.candy and not Display.reduce and fifth.fragment and fifth.fragment()
        if shard then
            shard.Parent=root
            shard.Transparency=1
            flower[i]=shard
        else
            flower[i]=sphere(root,"BeanPetal",vec(.1,.1,.1),i%2==0 and cream or lemon)
        end
    end
    flower.center=sphere(root,"BeanPollen",vec(.83,.83,.44),gold)
    if not Display.reduce then
        flower.glint=bits(root,sphere,"BeanFlash",Display.sparse and 0 or 2,cream)
        flower.ring=bits(root,sphere,"BeanWave",Display.sparse and 8 or 16,lemon)
        flower.echo=not Display.sparse and bits(root,sphere,"BeanEcho",12,lime)
        flower.leaves=bits(root,sphere,"BeanLeaf",Display.sparse and 0 or 8,lime)
        flower.rays={}
        for i=1,Display.sparse and 0 or 10 do
            flower.rays[i]=sphere(root,"BeanSpark",vec(.14,1,.14),i%2==0 and gold or cream)
        end
    end
    return flower
end
function Squad.bloom(flower,center,age,floor,peak,scale)
    -- Keep the launch palette through every impact frame, including the replay.
    local gold,cream,lime=flower.gold,flower.cream,flower.lime
    scale=scale or 1
    local progress=ease((age-.058)/.207)
    local fade=ease((age-.187)/.259)
    local base=cameraPlane(center)*move(0,0,1.23)
    local spread=Display.reduce and .72 or progress
    if flower.pierce then
        local axis=move(center)*turn(0,-flower.axis,0)
        local strength=Display.reduce and 0 or Display.trail
        for i,p in ipairs(flower.pierce) do
            local u=math.min(1,age/(.16+.021*(i%4)))
            local a=i*2.4
            local dir=axis*turn(0,.46*sin(a),.12+.43*cos(a))
            local dist=(1-(1-u)^2)*(3.14+.74*(i%3))*scale
            p.Size=vec((.12+2.8*(1-u))*(1+.22*(i%2)),.19,.134)*scale
            p.CFrame=dir*move(.72+dist,0,0)
            p.Color=i%2==0 and gold or cream
            p.Transparency=1-(1-u*u)*strength
        end
        for i,p in ipairs(flower.husks) do
            local u=math.min(1,math.max(0,(age-.047)/(.32+.038*(i%4))))
            local a=i*2.42
            p.CFrame=axis*move(4.25*u,4*u*(1-u)*(1.72+cos(a))-1.65*u,2.14*u*sin(a))*turn(a,u*9,u*7)
            p.Size=vec(.61,.18,.308)*(1-.52*u)
            p.Color=i%2==0 and lime or gold
            p.Transparency=1-sin(pi*u)*strength
        end
    end
    for i,p in ipairs(flower) do
        local bloom=Display.reduce and spread or ease((age-.064-.014*(i%3))/.168)
        p.CFrame=base*turn(0,0,i*2*pi/5+.42*spread)*move(0,(.62+bloom*1.94)*scale,0)
        p.Size=vec(1.13,1.04+1.12*bloom,.37)*((1-.84*fade)*scale)
        p.Transparency=1-(1-fade)*(.38+.5*Display.trail)*ease((age-.054)/.076)
        if p.Name=="CandyShard" then
            local a=i*2*pi/5+.71+.54*spread
            local r=(.45+(1.99+.32*(i%2))*bloom)*scale
            p.CFrame=base*move(r*cos(a),r*sin(a)+(.32*bloom-1.21*fade)*scale,0)
                *turn(.84*bloom,i*.37*bloom,a-.65+(i%2==0 and 1 or -1)*bloom*2.83)
            p.Size=vec(1.24,1.49,.71)*((1-.69*fade)*scale)
            p.Transparency=1-(1-fade)*ease((age-.012)/.052)
        end
    end
    if flower.puddles then
        local v=ease((age-.071)/.218)
        local strength=Display.reduce and 0 or Display.trail
        for i,p in ipairs(flower.puddles) do
            local a=i*2.4
            local r=(1.21+.856*(i%4))*scale*v
            local z=1-ease((age-.31)/.201)
            p.CFrame=move(center.X+r*cos(a),floor+.047,center.Z+r*sin(a))*turn(0,-a,0)
            p.Size=vec(.74+.14*(i%3),.044,.39)*math.max(.01,scale*v*z)
            p.Color=i%3==1 and cream or gold
            p.Transparency=1-strength*v*z
        end
    end
    local flash=(1-ease(age/.11))*peak
    local r=(1.17+1.52*flash)*scale
    flower.center.CFrame=base*move(0,0,.16)
    flower.center.Size=vec(r,r,r*.5)
    flower.center.Color=flash>.23 and cream or gold
    shine(flower.center,flash>.48)
    flower.center.Transparency=math.max(fade,.79*ease((age-.062)/.101))
    if flower.rays then
        for i,p in ipairs(flower.glint) do
            p.CFrame=base*turn(0,0,pi*i*.5+.37)*move(0,0,.47)
            p.Size=vec((3.45+3.2*flash)*scale,.27,.19)
            p.Transparency=1-flash
        end
        local ground=move(center.X,floor+.085,center.Z)*turn(pi*.5,0,0)
        local f=math.max(0,math.min(1,(age-.055)/.34))
        local g=math.max(0,math.min(1,(age-.12)/.39))
        local strength=Display.reduce and 0 or Display.trail
        ring(flower.ring,ground,(.63+4.19*f*(2-f))*scale,.18-.11*f,math.sin(f*pi)^.5*strength)
        ring(flower.echo,ground,(.68+3.33*g*(2-g))*scale,.144-.096*g,math.sin(g*pi)*strength)
        for i,p in ipairs(flower.leaves) do
            local a=2.4*i
            local distance=(2.4+.68*(i%3))*g*scale
            p.CFrame=move(center)*turn(0,a,0)*move(distance,1.12*math.sin(g*pi)-1.77*g,0)*turn(g*8,a,g*5)
            p.Size=vec(.55,.112,.245)*scale
            p.Transparency=1-math.sin(g*pi)*strength
        end
        local t=math.min(1,age/.38)
        for i,p in ipairs(flower.rays) do
            p.CFrame=base*turn(0,0,pi*i/5+.38)*move(0,(.88+(2*t-t*t)*(2.88+.83*(i%2)))*scale,0)
            p.Transparency=Display.reduce and 1 or 1-(1-t*t)*Display.trail
        end
    end
end

-- Gold KOs use the normal result timeline. Only this winner gets the
-- larger blossom and the four seedlings joining the victory pose.
function Squad.finale(s,sphere)
    local age=s.t-s.goldImpact
    if age>=0 and age<.54 then
        if not s.goldBloom then
            local root=Instance.new("Folder")
            root.Name,root.Parent="VictoryBloom",s.root
            s.goldBloom={root=root,flower=Squad.flower(root,sphere,nil,s.peaFive)}
        end
        Squad.bloom(s.goldBloom.flower,s.b+up*2.17,age,s.floor,Display.strength(true),1.43)
    elseif s.goldBloom then
        s.goldBloom.root:Destroy()
        s.goldBloom=nil
    end
    local t=s.t-s.duration+.28
    if t<0 then return end
    if not s.friends then
        s.friends={}
        for i=1,skill.seeds do
            s.friends[i]=seedling(s.root,"VictorySprout",.43,s.peaSkin,s.peaForm)
        end
    end
    local side=up:Cross(s.side).Unit
    for i,m in ipairs(s.friends) do
        local dx=i-2.5
        local elapsed=t-i*.047
        local y=Display.reduce and 0 or .34*math.max(0,sin(elapsed*8))^2
        local from=s.a+side*(dx*1.74)+s.side*(math.abs(dx)>.8 and .42 or 1.58)
        local yaw=math.atan2(s.side.Z,s.side.X)+dx*.17
        m:PivotTo(move(from+up*(y-1.9*(1-ease(elapsed/.19))))*turn(0,-yaw,0)*turn(0,0,y*.48))
    end
end
return Squad
