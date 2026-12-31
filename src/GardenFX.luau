-- All visual samples are local. Every court has its own bounded set of reusable parts.
local storage=game:GetService("ReplicatedStorage")
local C=require(storage:WaitForChild("Combat"))
local Audio=require(storage:WaitForChild("CourtAudio"))
local Display=require(storage:WaitForChild("DisplaySettings"))
local G={}
local V,F,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,pi,clamp=math.sin,math.cos,math.pi,math.clamp
local up=V(0,1,0)
local flame,gold,ice,cream=rgb(241,79,17),rgb(255,191,37),rgb(108,217,250),rgb(255,241,173)
local tones={Frost=ice,Torch=flame,Husk=rgb(144,69,29),Loop=cream,Boxer=rgb(108,215,58),
    Puff=rgb(210,105,222),Corn=gold,Leaf=rgb(165,217,73)}
local family={Fist="Boxer",Upper="Boxer",UpperPlus="Boxer",Flare="Torch",Ember="Torch",Wyrm="Torch",
    Pop="Puff",Butter="Corn",Heart="Leaf",Catch="Loop",Spike="Frost"}
local function point(s,x,y,height)
    local u,v=C.toWorld(s.field,x,y)
    return V(u,s.field.y+height,v)
end
local function dot(s,k,cf,d,col,alpha,block,glow)
    local pool=s.seeds
    if pool.n+(pool.used or 0)>=pool.cap then return end
    pool.n=pool.n+1
    local p=pool[pool.n]
    if not p or p.Parent~=pool.root then
        p=Instance.new("Part")
        p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
        p.Material=Enum.Material.SmoothPlastic
        p.Parent=pool.root
        pool[pool.n]=p
    end
    local material=glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
    if p.Material~=material then p.Material=material end
    p.Shape=block=="wedge" and Enum.PartType.Wedge or block and Enum.PartType.Block or Enum.PartType.Ball
    p.Name,p.Color,p.CFrame,p.Size,p.Transparency=k,col,cf,d,alpha or 0
end
local function orb(s,k,pos,r,col,alpha)
    dot(s,k,F(pos),V(r,r,r),col,alpha)
end
-- Shared visual templates. Every lobby, seat or spectator has its own small
-- pool of clones, with no physics, light sources or particle callbacks.
local Coconut=require(storage:WaitForChild("Coconut"))
local Dragon=require(storage:WaitForChild("Dragon"))(F,A)
local templates,requested={},{}
local owners,retries={},{}
local factory
local function live(p)
    return p and (not factory or not factory.usable or factory.usable(p))
end
local Five
local effects={Dawn="winterFX",Night="winterFX",Frost="frostFX",FrostFive="frostFX",Husk="coconutFX",Torch="dragonFX",Serpent="serpentFX",AzureTorch="dragonFX",AzureSerpent="serpentFX"}
local function buildFX(id)
    local parts={}
    local incomplete,stopped=false,false
    local blue=id=="AzureTorch" or id=="AzureSerpent"
    local ok,reason=pcall(function()
        factory=require(storage:WaitForChild("PlantModels"))
        local create=factory.surface
        local batches=require(storage:WaitForChild("GardenSkin"))[effects[id]](blue or id=="FrostFive" or id=="Night")
        if effects[id]=="dragonFX" then
            -- A breath can fire well before the first charged drake.
            local priority={BreathStream=1,FlameHeart=2,FlameCurl=3,SolarCrest=4,
                GoldTongue=5,Ribbon=6,FireMote=7,Crescent=8,CinderLeaf=9}
            table.sort(batches,function(a,b)
                local l,r=priority[a.name] or 10,priority[b.name] or 10
                return l==r and a.name<b.name or l<r
            end)
        end
        for _,batch in ipairs(batches) do
            local key=blue and "Azure"..batch.name or batch.name
            owners[key]=id
            if not live(templates[key]) then
                batch.loadAs=id
                local made,why,mesh=pcall(create,batch,batch.name,nil)
                if made and live(mesh) then
                    mesh.Name=key
                    mesh.Material=batch.name=="SerpentCurrent" and Enum.Material.Neon or Enum.Material.SmoothPlastic
                    if blue and batch.name=="SerpentCurrent" then mesh.Color=rgb(121,186,231) end
                    if id=="Husk" then parts[key]=mesh else templates[key]=mesh end
                else
                    incomplete=true
                    stopped=factory.denied and factory.denied(why)
                    warn("Garden effect pending",id,batch.name,why)
                    if stopped or string.find(tostring(why),"unavailable",1,true) or id=="Husk" then break end
                end
            end
        end
    end)
    if ok then
        for name,p in pairs(parts) do templates[name]=p end
    else
        for _,p in pairs(parts) do p:Destroy() end
        warn(id..": using basic effect shapes",reason)
    end
    if ok and not incomplete then
        requested[id],retries[id]="ready",nil
    elseif not stopped and (retries[id] or 0)<2 and task.delay then
        retries[id]=(retries[id] or 0)+1
        task.delay(retries[id]==1 and .68 or 1.89,buildFX,id)
    else
        requested[id]="basic"
    end
end
function G.ready(id)
    return not effects[id] or requested[id]=="ready" or requested[id]=="basic",requested[id]=="ready"
end
local function mesh(pool,name,cf,size,alpha,blue)
    if blue then name="Azure"..name end
    local source=templates[name]
    if not live(source) then
        local id=owners[name]
        if source and id and requested[id]=="ready" then
            templates[name],requested[id]=nil,nil
            G.prepare(id)
        end
        return
    end
    local bin=pool.meshes[name]
    if not bin then bin={n=0,last=0} pool.meshes[name]=bin end
    local n=bin.n+1
    local p=bin[n]
    if not live(p) or p.Parent~=pool.root or bin.template~=source then
        if bin.template~=source then
            for i=1,#bin do bin[i]:Destroy() end
            bin={n=0,last=0,template=source}
            pool.meshes[name]=bin
            n=1
        elseif p then p:Destroy() end
        p=source:Clone()
        if not live(p) then
            if p then p:Destroy() end
            return
        end
        p.Parent=pool.root
        bin[n]=p
    end
    bin.n=n
    pool.used=pool.used+1
    p.Size=source.Size*size
    p.CFrame=cf*F(source.CFrame.Position*size)
    p.Transparency=alpha
    return p
end
-- A client without editable mesh support still gets two beating wings and a bright front.
local function dragonEmitter(s,blue)
    local dot=blue and Five.fallback(dot) or dot
    local function emit(name,cf,sx,sy,sz,alpha)
        local pool=s.seeds
        if alpha>=1 or pool.n+pool.used>=pool.cap then return end
        local size=V(sx,sy,sz)
        if blue and not pool.preview then
            if name=="SunDrake" then
                Five.glow(pool,cf.Position,5.66*sx,4.19*sy,.27*(1-alpha))
            elseif name=="SolarCrest" then
                Five.glow(pool,cf.Position,2.31*sz,1.64*sz,.4*(1-alpha))
            elseif name=="FireCrown" then
                Five.glow(pool,cf.Position+up*.51,2.44*sx,1.81*sz,.35*(1-alpha))
            end
        end
        if blue and (name=="SolarWingR" or name=="SolarWingL") and not pool.light then
            Five.wings(emit,cf,name=="SolarWingR" and 1 or -1,sx,sy,sz,alpha,pool.clock,pool)
        end
        if mesh(pool,name,cf,size,alpha,blue) then return end
        if name=="Ribbon" then
            dot(s,name,cf*F(-.48*sx,.087*sy,0)*A(0,0,-.059),size*V(1,.117,.166),ice,alpha)
        elseif name=="Crescent" then
            for j=-2,2 do
                dot(s,name,cf*A(0,j*.36,0)*F(sx,sy*.107,0),size*V(.084,.094,.48),ice,alpha+.074*math.abs(j)*(1-alpha))
            end
        elseif name=="SolarCrest" then
            dot(s,name,cf,size*V(.82,.69,2),rgb(255,233,79),alpha)
        elseif name=="GoldTongue" then
            dot(s,name,cf*F(-.35*sx,0,0),size*V(1.55,.84,.872),rgb(255,203,20),alpha)
        elseif name=="SunDrake" then
            dot(s,name,cf,size*V(2.39,1.44,1.433),flame,alpha)
            for i=-1,1,2 do
                dot(s,"DrakeHorn",cf*F(-.671*sx,.84*sy,i*.706*sz)*A(0,i*.31,-.62),size*V(2.16,.381,.35),gold,alpha)
            end
        elseif name=="DrakeVeilL" or name=="DrakeVeilR" or name=="DrakeAntlers" or name=="DrakeWick"
            or name=="DrakeWhiskerL" or name=="DrakeWhiskerR" then
            -- Detail layers are optional while their individual meshes load.
            return
        elseif name=="DrakeWick" then
            dot(s,"FlameCurl",cf*F(-.38*sx,.29*sy,0)*A(0,0,-.49),size*V(1.17,.39,.29),gold,alpha)
        elseif name=="DrakeJaw" then
            dot(s,name,cf*F(.68*sx,-.429*sy,0),size*V(1.341,.328,.936),gold,alpha)
        elseif name=="DrakeScale" then
            dot(s,name,cf*F(-.14*sx,0,0),size*(blue and V(1.21,.966,1.14) or V(1.01,.86,.83)),flame,alpha)
        elseif name=="DrakeClawR" or name=="DrakeClawL" then
            local sign=name=="DrakeClawR" and 1 or -1
            dot(s,name,cf*F(.08*sx,-.48*sy,sign*.35*sz)*A(0,0,-.47),size*V(.96,.284,.32),gold,alpha)
        elseif name=="ScorchBed" or name=="ScorchCoal" then
            local hot=name=="ScorchCoal"
            dot(s,name,cf,V(sx,.027,sz*(hot and .54 or .96)),hot and rgb(241,84,6) or rgb(72,42,26),alpha)
        elseif name=="DrakeSmoke" then
            dot(s,name,cf,size*1.61,rgb(134,98,77),alpha)
        elseif name=="BreathStream" then
            dot(s,name,cf*F(-.5*sx,0,0),size*V(1.03,1.43,1.31),rgb(238,124,15),alpha)
        elseif name=="FlameHeart" then
            dot(s,name,cf*F(-.46*sx,.16*sy,0),size*V(1.02,.62,.84),rgb(255,226,79),alpha)
        elseif name=="FlameCurl" then
            dot(s,name,cf*F(-.36*sx,.165*sy,0)*A(0,0,-.28),size*V(1.35,.67,.82),rgb(255,157,17),alpha)
        elseif name=="CinderLeaf" then
            dot(s,name,cf,size*V(1.87,.42,.81),rgb(167,63,25),alpha)
        elseif name=="FireCrown" then
            for j=1,8 do
                local a=j*pi/4
                dot(s,name,cf*F(sx*cos(a),sy*.29,sz*sin(a))*A(0,-a,0),V(.442,sy,.72*sz),flame,alpha)
            end
        elseif name=="WarmAsh" then dot(s,name,cf,size*2,rgb(195,157,117),alpha)
        elseif name=="FireMote" then dot(s,name,cf,size*2,gold,alpha)
        else
            local sign=name=="SolarWingR" and 1 or -1
            dot(s,name,cf*F(-.776*sx,.22*sy,sign*1.478*sz)*A(0,-sign*.377,0),size*V(1.81,.284,3.053),rgb(233,55,12),alpha)
        end
    end
    return emit
end
-- Hits name the victim. Flights, trails, wall contacts and stage cues
-- name the caster. Pick the emitter here, never from the local viewer.
local function dragonFire(s,seat)
    local owner=s.actors and s.actors[seat]
    if owner and owner.torchFive then return s.seeds.azure,Five end
    return s.seeds.emit
end
local function coconutFX(s,stage,frame,age,seed,contact)
    local pool=s.seeds
    local function place(name,x,y,z,sx,sy,sz,rx,ry,rz,alpha,grey)
        if alpha>=1 or pool.n+pool.used>=pool.cap then return end
        local cf=frame*F(x,y,z)*A(rx,ry,rz)
        local size=V(sx,sy,sz)
        local p=mesh(pool,name,cf,size,alpha)
        if not p then
            -- Retain a bright shell, trailing spark and smoke ring without meshes.
            if name=="Pressure" then
                for i=1,9 do
                    local a=i*2*pi/9
                    orb(s,name,(cf*F(0,sy*sin(a),sz*cos(a))).Position,.34,gold:Lerp(rgb(151,144,135),grey),alpha)
                end
            elseif name=="SlipCurl" then
                dot(s,name,cf*F(.156,1.051,0),size*V(.566,.083,.138),cream,alpha)
            elseif name=="Pith" or name=="CoconutMilk" then
                dot(s,name,cf,size*V(1,.43,.65),name=="Pith" and tones.Husk or cream,alpha)
            else
                local c=name=="SunShell" and rgb(198,127,43) or name=="Mist" and rgb(204,199,192) or gold
                dot(s,name,cf,size*1.85,c,alpha)
            end
            return
        end
        if grey then p.Color=rgb(255,213,65):Lerp(rgb(148,148,155),grey) end
    end
    Coconut.effects(stage,age,seed,Display.sparse or (contact and contact.cluster),Display.reduce,place,contact)
end
function G.prepare(id)
    if effects[id] and not requested[id] then
        requested[id]="loading"
        task.defer(buildFX,id)
        if id=="Torch" then G.prepare("Serpent")
        elseif id=="AzureTorch" then G.prepare("AzureSerpent") end
    end
end
local solarModule
local function solarEffects()
    if not solarModule then solarModule=require(storage:WaitForChild("FirePeaFX"))(C,Audio,Display,point,dot) end
    return solarModule
end
local Serpent=require(storage:WaitForChild("SerpentFX"))(C,Audio,Display,Dragon,point,mesh,dot,orb)
local Spiral=require(storage:WaitForChild("SpiralFX"))(C,Audio,Display,Coconut,point,mesh,dot,orb)
local Frost
local function frostEffects()
    if not Frost then
        local flight=require(storage:WaitForChild("CitronFlight"))
        flight.prepareFrost()
        local touch=require(storage:WaitForChild("PlantModels")).light
        Frost=require(storage:WaitForChild("FrostFX"))(C,Audio,Display,point,dot,orb,mesh,flight,require(storage:WaitForChild("GardenCast")))
        Frost.handheld=touch
    end
    return Frost
end
-- Rinds carry gameplay information, so the cosmetic effect budget may never
-- cull them. Only the airborne subset needs its transforms updated each frame.
local function newChip(s,p)
    local own=p.owner==(s.seat or 1)
    local source=templates[own and "RindChip" or "RindChipHot"]
    local shell=source and source:Clone() or Instance.new("WedgePart")
    shell.Name="RindChip"
    -- Span tracks the shared collision diameter on every court. Keep the
    -- reduced-detail wedge pointed in the same local +X direction as the mesh.
    local span=2*C.rind.radius*s.field.scale
    local band
    if source then
        shell.Size=source.Size*span
    else
        shell.Size,shell.Color=V(.36,.59,1)*span,rgb(166,80,29)
        band=Instance.new("Part")
        band.Name,band.Shape="RindMark",Enum.PartType.Cylinder
        band.Size=V(.116,.374,.61)*span
        band.Color=own and rgb(74,221,204) or rgb(255,108,61)
    end
    for _,part in ipairs({shell,band}) do
        part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false
        part.Material=Enum.Material.SmoothPlastic
        part.Parent=s.seeds.root
    end
    local basis=source and F() or A(pi/2,0,0)*A(0,-pi/2,0)
    -- Complete the roll on contact, without spinning rapidly on a short trip.
    local turns=math.max(1,math.floor((p.land-p.born)*2.9+.5))
    return {shell=shell,band=band,path=p,basis=basis,span=span,
        accent=own and rgb(97,223,183) or rgb(255,145,64),
        roll=(p.id%2==0 and 1 or -1)*2*pi*turns}
end
local function syncRinds(s,wire)
    local pool=s.seeds
    if pool.wire==wire then return end
    pool.wire=wire
    local paths=C.rind.decode(wire or "",pool.paths)
    pool.paths=paths
    local all=pool.rinds or {}
    for id,item in pairs(all) do
        if paths[id]~=item.path then
            item.shell:Destroy()
            if item.band then item.band:Destroy() end
            all[id]=nil
        end
    end
    local moving={}
    for id,p in pairs(paths) do
        local item=all[id] or newChip(s,p)
        all[id]=item
        if not item.fixed then moving[#moving+1]=item end
    end
    pool.rinds,pool.moving=all,moving
end
-- Sample the actual reflected path. A short echo can remain on the incoming
-- leg without ever drawing a straight trail through the edge of the court.
local function rindEcho(s,p,time,h,span,accent)
    for i=1,2 do
        local past=time-i*.008
        if past<p.born then break end
        local x,y,_,nx,ny=C.rind.position(p,past)
        local cf=F(point(s,x,y,h))*A(0,-math.atan2(ny,nx),0)
        dot(s,"RindEcho",cf,V(.72,.19,.32)*span*(1-.15*i),i==1 and accent or cream,.53+.132*i)
    end
end
local function rindContact(s,item,leg,time,now,h)
    local path=item.path
    local segment=path.legs[leg]
    local pin=leg==#path.legs
    local t=(time-segment.stop)/(pin and .15 or .11)
    if t<0 or t>=1 then return end
    local pool=s.seeds
    if s.seat and leg>(item.heard or 0) then
        item.heard=leg
        -- A fan can arrive at several edges together. Keep just one tick
        -- per group, with a lower, distinct sound for the final pin.
        local key=pin and "embed" or "bankChip"
        local listener=pool.v.balls[s.seat]
        local near=listener and (segment.tx-listener.x)^2+(segment.ty-listener.y)^2<=128^2
        if near and t<.63 and now-(pool[key] or -1)>.098 then
            pool[key]=now
            Audio.play(s,pin and "brushNut" or "crack",now,pin and .55 or .238,
                pin and .79 or leg==1 and 1.42 or 1.66,key)
        end
    end
    if Display.reduce then return end
    local nextLeg=path.legs[leg+1]
    local nx,ny=-segment.nx,-segment.ny
    if nextLeg then nx,ny=nextLeg.nx,nextLeg.ny end
    local mark=point(s,segment.tx,segment.ty,pin and .36 or h)
    local span=item.span
    for j=1,(Display.sparse and 1 or pin and 4 or 3) do
        local cross=(j%2==1 and -1 or 1)*(.57+.29*j)
        local drift=V(nx-ny*cross,.78+.19*j-t*t,ny+nx*cross)*t*span
        local r=span*(1-.69*t)
        local color=pin and (j==1 and item.accent or rgb(223,166,96))
            or j==1 and cream or leg==2 and gold or item.accent
        local cf=F(mark+drift)*A(j+t*6,-math.atan2(drift.Z,drift.X),.58)
        dot(s,pin and "PinDust" or "RindFleck",cf,(pin and V(.27,.21,.23) or V(.448,.142,.16))*r,color,.1+.87*t)
    end
end
local function drawRinds(s,time,now)
    local moving=s.seeds.moving
    if not moving then return end
    for j=#moving,1,-1 do
        local item=moving[j]
        local p=item.path
        local x,y,landed,nx,ny,leg=C.rind.position(p,time)
        local u=clamp((time-p.born)/math.max(.001,p.land-p.born),0,1)
        local wiggle,dip=0,0
        if landed then wiggle,dip=Coconut.pin(time-p.land,Display.reduce) end
        -- Keep the exact X/Z trap centre. Bury the lower edge, leaving the
        -- coloured band and the back of the shell visible from either seat.
        -- The keyline is .11 below the simulation plane. The settled centre
        -- puts the dark lower lip into the sod and the team stripe above it.
        local h=.017+1.583*(1-u)+(Display.reduce and 0 or .34*sin(pi*u))+.135*u^6
        if landed then h=.017+dip end
        local pitch=-.08-.29*u*u+wiggle
        local spin=Display.reduce and 0 or u*item.roll
        -- The pointed edge follows the current leg, including after a bank.
        local cf=F(point(s,x,y,h))*A(0,-math.atan2(ny,nx),0)*A(0,0,pitch)*A(spin,0,0)
        item.shell.CFrame=cf*item.basis
        if item.band then item.band.CFrame=cf*F(-.168*item.span,0,-.04*item.span) end
        if not landed and not Display.reduce and not Display.sparse then
            rindEcho(s,p,time,h,item.span,item.accent)
            if leg==3 then
                local edge=cf*F(.438*item.span,.114*item.span,-.021*item.span)
                orb(s,"RindTip",edge.Position,.19*item.span,gold,.12)
            end
        end
        for i=1,#p.legs do rindContact(s,item,i,time,now,h) end
        if landed and (Display.reduce or time-p.land>=.15) then
            item.fixed=true
            table.remove(moving,j)
        end
    end
end
function G.sync(s,v)
    if not s.seeds then
        local folder=Instance.new("Folder")
        folder.Name,folder.Parent="GardenSkills",s.root
        s.seeds={root=folder,events={},n=0,meshes={},used=0,emit=dragonEmitter(s)}
    end
    for i=1,2 do
        local id=v.balls and v.balls[i] and v.balls[i].kind or v.choices and v.choices[i]
        local actor=s.actors and s.actors[i]
        if id=="Frost" then frostEffects() end
        if actor and actor.frostFive then G.prepare("FrostFive") end
        if actor and actor.frostStyle then
            G.prepare(actor.frostStyle==2 and "Night" or "Dawn")
            if s.seat==i then G.prepare(actor.frostStyle==2 and "Dawn" or "Night") end
        end
        if actor and actor.torchFive then
            Five=Five or require(storage:WaitForChild("TorchFive"))
            G.prepare("AzureTorch")
            if not s.seeds.azure then
                s.seeds.azure=dragonEmitter(s,true)
                s.seeds.detail=Five
            end
        else G.prepare(id) end
    end
    if s.actors and s.actors[1] and s.actors[2] then
        for i=1,2 do s.actors[i].blueBurn=s.actors[3-i].torchFive end
    end
    syncRinds(s,not v.result and v.rindWire or nil)
    Serpent.sync(s,v)
    s.seeds.v=v
    if v.result and s.drillVoices then
        s.drillHush,s.drillPulse=nil,nil
        for i=1,2 do Audio.spiralDrive(s,i,nil) end
    end
end
local function shellEvent(s,e,now,life)
    local list=s.seeds.events
    if #list>=36 then table.remove(list,1) end
    local item={e=e,at=now,key=e.fx,life=life}
    list[#list+1]=item
    return item
end
function G.event(s,e,now,audible,shake)
    if e.fx=="FirePea" then solarEffects().event(s,e,now,audible,shake,shellEvent) return end
    if Frost and Frost.event(s,e,now,audible,shake,shellEvent) then return end
    if e.fx=="Drill" or e.fx=="DrillCrash" then
        Spiral.event(s,e,now,audible,shake,shellEvent)
        return
    end
    if Serpent.event(s,e,now,audible,shake) then return end
    local k=e.fx
    if k=="Scorch" then
        if audible then Audio.play(s,"burn",now,.319,.87,"hotGround"..e.seat) end
        return
    elseif k=="DragonBurst" then
        -- The wall owns the entire blast, even if the opponent dodges it.
        -- A corresponding hit carries only the confirmed damage and flinch.
        if e.kind~="scatter" then return end
        local item=shellEvent(s,e,now,C.dragon.ash)
        if audible then
            local recent=s.dragonContact and now-s.dragonContact<.164
            if not recent then shake(s,now,e.nx,e.ny,.358,.213,Dragon.impulse) end
            Audio.play(s,"clash",now,recent and .56 or 1.04,.718,"dragonWall")
            item.layers={{at=.052,id="wallNut",gain=recent and .31 or .663,pitch=.67,slot="blastBody"},
                {at=.131,id="burn",gain=.785,pitch=.81,slot="wallFlame"},
                {at=.329,id="brushNut",gain=.387,pitch=.854,slot="fallingCoal"}}
        end
        return
    end
    if k=="Crush" then
        local item=shellEvent(s,e,now,.345)
        if audible then
            shake(s,now,e.nx,e.ny,Coconut.crush.strength,Coconut.crush.duration,Coconut.wave,"crushPulse")
            Audio.play(s,"clash",now,1.13,.81,"crush"..e.seat)
            item.layers={{at=.056,id="wallNut",gain=.65,pitch=1.16,slot="wallDebris"}}
        end
        return
    end
    if k=="Shard" then
        local item=shellEvent(s,e,now,Coconut.shard.life)
        local actor=s.actors[e.seat]
        local previous=actor.rindStreak
        local streak=Coconut.streak(previous,now,e)
        item.pinned,item.banks=e.pinned,e.banks
        item.cluster=previous and now-previous.at<.09
        item.dim=Display.peak==0 or item.cluster
        actor.rindStreak=streak
        if audible then
            shake(s,now,e.nx,e.ny,streak.kick,Coconut.shard.span,Coconut.wave,"shardPulse")
            local pitch=streak.pitch*(e.pinned and .88 or 1.04+.048*(e.banks or 0))
            -- The dry snap and its low follow-through share the same voice limit.
            local snap=Audio.play(s,"crack",now,e.pinned and .99 or .91,pitch,"shard"..e.seat)
            if snap and not e.blocked then
                item.layers={{at=.032,id="hit",gain=e.pinned and .43 or .34,
                    pitch=e.pinned and .66 or .79,slot="rindBody"..e.seat}}
            end
        end
        return
    end
    local id=family[k] or k
    if not tones[id] then return end
    local u=s.actors[e.seat]
    local opened=e.kind=="bloom"
    if opened then u.fire,u.swing=now,e.index end
    if id=="Torch" then
        local big=k=="Wyrm"
        if e.kind=="scatter" then return end
        local hit=e.kind=="hit"
        if k=="Ember" then
            if hit then
                u.burnBeat=now
                if audible then Audio.play(s,"burn",now,.26,1.13,"ember"..e.seat) end
            end
            return
        end
        local item
        if hit then
            local list=s.seeds.events
            if #list>=36 then table.remove(list,1) end
            item={e=e,at=now,key=id,life=big and (e.direct and .5 or .338) or Dragon.flareLife}
            list[#list+1]=item
            local owner=s.actors[3-e.seat]
            if not big then owner.torchConfirm=now
            elseif owner.torchFive then owner.torchPierce=e.t or s.seeds.v.time end
        end
        if not audible then return end
        local own=hit and s.seat==3-e.seat or not hit and s.seat==e.seat
        local gain=own and 1.05 or .803
        if e.kind=="gather" then
            Audio.play(s,"riseTorch",now,gain,1,"wind"..e.seat)
            Audio.play(s,"brushNut",now,.62,.7,"inhale"..e.seat)
            local rise=shellEvent(s,e,now,.54)
            rise.kick=shake
            rise.layers={{at=.161,id="burn",gain=.76,pitch=1.34,slot="updraft"..e.seat},
                {at=.329,id="brushPea",gain=.495,pitch=.73,slot="unfurl"..e.seat}}
        elseif opened then
            if big then
                shake(s,now,-e.nx,-e.ny,own and .262 or .164,.171,Dragon.impulse)
                local item=shellEvent(s,e,now,.44)
                item.layers={{at=.065,id="burn",gain=.469,pitch=1.17,slot="wingFire"..e.seat}}
            end
            Audio.play(s,big and "diveTorch" or "budTorch",now,big and gain or gain*.862,
                big and 1 or .956+.024*(e.id%3-1),"cast"..e.seat)
        elseif hit and big then
            s.dragonContact=now
            shake(s,now,e.nx,e.ny,e.direct and .489 or .306,.228,Dragon.impulse)
            Audio.play(s,"roarTorch",now,e.direct and 1.23 or .73,e.direct and .93 or 1.17,"strike"..e.seat)
            item.layers={{at=.104,id="burn",gain=e.direct and .94 or .56,pitch=.82,slot="afterburn"..e.seat}}
            if e.direct then
                Audio.play(s,"hit",now,.92,.68,"heavy")
                item.layers[2]={at=.048,id="crack",gain=.69,pitch=1.03,slot="drakeBreak"}
            end
        elseif hit then
            local source=s.actors[3-e.seat].snapshot
            local step=math.clamp((source and source.heat or 0)/C.dragon.charge,1,5)
            -- Only a server-confirmed connection earns the second sound and kick.
            local strength=e.blocked and .093 or .145+.011*step
            shake(s,now,e.nx,e.ny,strength,.128,Dragon.impulse)
            Audio.play(s,"popTorch",now,own and 1.12 or .988,.871+.063*step,"strike"..e.seat)
            if not e.blocked then
                item.layers={{at=.036,id="hit",gain=.391+.021*step,pitch=.734+.024*step,slot="flareBody"..e.seat}}
            end
            if step==4 then Audio.play(s,"roarTorch",now,.33,.78,"growl"..e.seat) end
        end
        return
    end
    if k=="Husk" then
        -- Impact also emits hit on the target. Only scatter owns the explosion.
        if e.kind=="hit" then
            s.actors[3-e.seat].shellHit=e
            if audible and not e.dot then
                shake(s,now,e.nx,e.ny,Coconut.impactStrength(e.amount,e.direct),Coconut.impact.duration,Coconut.wave)
            end
            return
        end
        if e.kind=="gather" then
            if audible then
                local item=shellEvent(s,e,now,.35)
                Audio.play(s,"roll",now,.33,.79,"wick"..e.seat)
                item.layers={{at=.151,id="brushNut",gain=.38,pitch=1.18,slot="wickTick"},
                    {at=.272,id="brushNut",gain=.55,pitch=1.51,slot="wickTick"}}
            end
            return
        end
        if not opened and e.kind~="scatter" then return end
        local item=shellEvent(s,e,now,opened and .391 or .521)
        local hit=not opened and u.shellHit and u.shellHit.t==e.t and u.shellHit
        item.direct,item.lethal=hit and hit.direct,hit and hit.lethal
        u.shellHit=nil
        if audible then
            local own=s.seat==e.seat
            local mix=opened and Coconut.release or Coconut.impact
            local gain=own and mix.gain or mix.other
            if opened then
                shake(s,now,-e.nx,-e.ny,own and mix.strength or mix.remote,mix.duration,Coconut.wave)
                Audio.play(s,"budHusk",now,gain,.958,"cast"..e.seat)
                item.layers={{at=.041,id="melonLift",gain=.47,pitch=.83,slot="shellAir"},
                    {at=.321,id="brushNut",gain=.56,pitch=.84,slot="wheel"}}
            else
                Audio.play(s,"popHusk",now,gain*(item.direct and 1 or hit and .81 or .63),
                    item.direct and .92 or 1.09,"ground"..e.seat)
                Audio.play(s,"crack",now,item.direct and .88 or .43,1.07,"shellSplit")
                if hit then
                    item.layers={{at=.036,id="melonPop",gain=item.direct and .77 or .42,pitch=.87,slot="pulp"}}
                    if item.lethal then
                        item.layers[2]={at=.098,id="hit",gain=.68,pitch=.62,slot="heavy"}
                    end
                end
            end
        end
        return
    end
    local list=s.seeds.events
    if #list>=36 then table.remove(list,1) end
    list[#list+1]={e=e,at=now,key=id}
    if not audible then return end
    local pitch=(1+(e.id%5-2)*.027)
    local gain=s.seat==e.seat and .93 or .72
    if e.kind=="gather" then
        Audio.play(s,k=="Spike" and "freeze" or "roll",now,.74,.85,"wind"..e.seat)
    elseif e.kind=="scatter" then
        if k=="Catch" or k=="Loop" or id=="Leaf" or id=="Corn" then
            Audio.play(s,"pop"..id,now,.67,k=="Catch" and 1.28 or pitch,"ground"..e.seat)
        end
    elseif opened then
        local big=k=="Upper" or k=="UpperPlus"
        if big then shake(s,now,e.nx,e.ny,.10,.123) end
        Audio.play(s,"bud"..id,now,gain,big and .86 or pitch,"cast"..e.seat)
    elseif e.kind=="hit" and k~="Ember" then
        local force=math.min(1.1,.48+e.amount/36)
        Audio.play(s,"pop"..id,now,force,k=="Pop" and .67 or pitch,"strike"..e.seat)
        if k=="Spike" or k=="Butter" or (e.amount>=22 and e.amount<100) then
            Audio.play(s,k=="Spike" and "freeze" or k=="Butter" and "melonPop" or "clash",now,.68,.9,"accent")
        end
    end
end
local function projectile(s,q,time)
    local k=q.k
    local f=family[k] or k
    local col=tones[f]
    local age=math.max(0,time-q.born)
    local h=q.roll and .649 or k=="Puff" and .91 or 1.93
    if q.land then
        local t=clamp(age/(q.land-q.born),0,1)
        h=2.69*(1-t)+.51+sin(pi*t)*3.26
        dot(s,"Landing",F(point(s,q.tx,q.ty,.061)),V(1.76,.056,1.76),col,.57)
    end
    local dr=q.roll and 0 or q.speed and math.min(.033,math.max(0,time-s.seeds.v.time))*q.speed or 0
    if k=="Flare" or k=="Wyrm" then dr=math.min(dr,q.left) end
    local p=point(s,q.x+q.nx*dr,q.y+q.ny*dr,h)
    local cf=F(p)*A(0,-math.atan2(q.ny,q.nx),0)
    if k=="Husk" then
        coconutFX(s,"flight",cf,age,q.id or 1)
        return
    elseif k=="Loop" then
        local arm=cf*A(.22,age*24,0)
        for j=-1,1,2 do
            local v=arm*A(0,j*1.03,0)
            dot(s,"Petal",v*F(.67,0,0),V(1.85,.278,.48),cream)
            dot(s,"Amber",v*F(1.04,0,0),V(.28,.29,.468),gold)
        end
        orb(s,"Catch",p,.52,q.back and ice or gold)
    elseif k=="Flare" then
        local left=math.max(0,q.left-dr)
        local span=C.dragon.width(C.dragon.reach-left)*s.field.scale
        local caster=s.actors[q.owner]
        local lips=caster.torchLips
        local distance=(C.dragon.reach-C.dragon.start-left)*s.field.scale
        local emit,detail=dragonFire(s,q.owner)
        Dragon.front(cf*F(0,.074,0),age,span,left/q.speed,Display.sparse,Display.reduce,emit,distance,lips,q.struck,detail,s.seeds)
        return
    elseif k=="Wyrm" then
        -- A point-blank hit may precede the normal end of the dive.
        local b=s.seeds.v.balls[3-q.owner]
        local dx,dy=b.x-q.x,b.y-q.y
        local gap=dx*q.nx+dy*q.ny
        local aligned=math.abs(dx*q.ny-dy*q.nx)<=C.dragon.wing
        local near=aligned and gap>=-6 and clamp((39-gap)/25,0,1) or 0
        local emit,detail=dragonFire(s,q.owner)
        local passed
        if detail and q.struck then
            local stamp=s.actors[q.owner].torchPierce
            -- A late observer may see the shot after its hit event expired.
            -- Start them on the recovered pose instead of freezing the hit.
            passed=stamp and stamp>=q.born and math.max(0,time-stamp) or .6
        end
        Dragon.fly(cf*F(0,-h,0),age,C.dragon.rise,s.seeds.light,Display.reduce,emit,
            (q.left-dr)/q.speed,q.struck and 1 or near,nil,detail,passed,s.seeds)
        return
    elseif k=="Butter" then
        dot(s,"Butter",cf*A(age*7,age*5,age*6),V(1.28,.741,1.11),rgb(255,221,93),0,true)
    elseif f=="Leaf" then
        local a=cf*A(0,0,-age*12)
        local r=k=="Heart" and 1.063 or .786
        orb(s,k,p,r*1.61,col)
        for j=1,5 do
            dot(s,"Leaf",a*A(0,0,j*1.257)*F(.548*r,0,0),V(.631,1.11,1.22)*r,j%2==0 and rgb(110,178,40) or col)
        end
    else
        local r=k=="Puff" and .685 or 1.088
        orb(s,k,p,r,col)
        orb(s,"Gleam",p+V(.14,.357,.196)*r,r*.346,col:Lerp(cream,.55))
    end
    if not q.land and not q.roll then
        for j=1,4 do
            local l=cf*F(-.483*j,sin(time*32+j)*.244,cos(time*32+j)*.24)
            orb(s,"Trail",l.Position,.41-j*.06,col,.12+j*.11)
        end
    end
end
local function groundBurst(s,e,age,wall,heavy)
    local u=age/(wall and .345 or .291)
    if u>=1 then return end
    local x,y,nx,ny=e.x,e.y,e.nx,e.ny
    if wall then
        -- Hit events carry the centre of the defender. Project the debris
        -- onto the actual edge, including glancing approaches to that edge.
        if math.min(x,C.width-x)<math.min(y,C.height-y) then
            nx,ny=x<C.width*.5 and -1 or 1,0
            x=nx==-1 and 0 or C.width
        else
            nx,ny=0,y<C.height*.5 and -1 or 1
            y=ny==-1 and 0 or C.height
        end
    end
    local base=F(point(s,x,y,wall and .52 or .12))*A(0,-math.atan2(ny,nx),0)
    local spread=(Display.reduce and .55 or 1)*(heavy and 1.19 or 1)
    local ageOut=1-(1-u)^2
    local n=Display.sparse and 3 or wall and 9 or 7
    for j=1,n do
        local a=j*2.4+e.id
        local r=(1.03+ageOut*(1.09+.29*(j%4)))*spread
        local dx=wall and -.45*r*ageOut or r*cos(a)
        local dz=wall and (j%2==0 and 1 or -1)*r*(.44+.11*(j%5)) or r*sin(a)
        local dy=4*u*(1-u)*(.312+.17*(j%4))*spread
        local cf=base*F(dx,dy,dz)*A(a+u*4,a,u*5)
        if wall and j%2==1 then
            local size=(.29+.31*ageOut)*spread
            dot(s,"WallDust",cf,V(1.38,.91,1)*size,rgb(240,193,119),.24+.76*u)
        else
            local color=wall and (j%4==0 and gold or cream) or j%2==1 and rgb(114,159,48) or rgb(185,208,67)
            dot(s,wall and "WallFleck" or "TurfKick",cf,V(.41,.111,.209)*spread*(1-.5*u),color,u*u)
        end
    end
end
local function bloom(s,item,age)
    local e=item.e
    local k,col=e.fx,tones[item.key]
    if k=="Wyrm" and e.kind~="hit" then return end
    if k=="DragonBurst" then
        local floor=F(point(s,e.x,e.y,-.109))*A(0,-math.atan2(e.ny,e.nx),0)
        local emit,detail=dragonFire(s,e.seat)
        Dragon.wall(floor,age,C.dragon.outer*s.field.scale,C.dragon.ash,s.seeds.light,Display.reduce,emit,detail)
        if detail then detail.impact(emit,floor*F(.88,1.36,0),age,.44,2.26,true,s.seeds.light) end
        return
    end
    local u=clamp(age/.322,0,1)
    local p=point(s,e.x,e.y,e.kind=="scatter" and .4 or 1.68)
    local cf=F(p)*A(0,-math.atan2(e.ny or 0,e.nx or 1),0)
    if k=="Crush" then
        groundBurst(s,e,age,true,true)
    elseif k=="Shard" then
        -- Anchor to the entry side at impact, not the moving centre of the rig.
        local at=cf*F(-.94*C.radius*s.field.scale,e.pinned and -.9 or -.17,0)
        coconutFX(s,"shatter",at,age,e.id,item)
    elseif k=="Husk" then
        if e.kind=="gather" then return end
        local origin=F(point(s,e.x,e.y,1.93))*A(0,-math.atan2(e.ny,e.nx),0)
        if e.kind=="bloom" then origin=origin*F(1.807,0,0) end
        -- Keep the impact in the camera plane even for shots up or down the court.
        coconutFX(s,e.kind,e.kind=="scatter" and F(origin.Position) or origin,age,e.id)
        if e.kind=="scatter" or e.kind=="bloom" and not Display.sparse then
            groundBurst(s,e,age,false,item.direct)
        end
        if item.lethal and age<.21 and not Display.reduce then
            local f=age/.21
            for j=1,5 do
                local a=j*2*pi/5+e.id
                local radius=1.32+2.21*f
                orb(s,"FinalHusk",origin.Position+V(cos(a)*radius,1.8*f,sin(a)*radius),.391*(1-f*.83),gold,f*f)
            end
        end
    elseif item.key=="Torch" then
        if k=="Flare" then
            local kind=s.actors[e.seat].kind
            local y=kind=="Melon" and -.296 or kind=="Husk" and -.114
                or (kind=="Pea" or kind=="Double") and .493 or kind=="Torch" and .386 or 0
            cf=cf*F(0,y,0)
        end
        local emit,detail=dragonFire(s,3-e.seat)
        Dragon.hit(cf,age,k=="Wyrm",s.seeds.light,Display.reduce,emit,e.direct,false,detail)
        if detail then
            detail.impact(emit,cf,age,item.life,k=="Flare" and 1.62 or e.direct and 2.57 or 1.88,e.direct,s.seeds.light)
        end
        -- At a knockout the simulation stops on contact. Finish the same flight
        -- locally, even if the finisher starts at once. No second hit or sound.
        if e.flight and age<(detail and .1 or .283) and not Display.reduce then
            local travel=age*C.dragon.flight
            local m=F(point(s,e.drakeX+e.nx*travel,e.drakeY+e.ny*travel,0))*A(0,-math.atan2(e.ny,e.nx),0)
            local fade=detail and clamp((age-.046)/.054,0,1) or clamp((age-.142)/.141,0,1)
            Dragon.fly(m,e.flight+age,C.dragon.rise,Display.sparse,false,function(name,f,x,y,z,alpha)
                emit(name,f,x,y,z,alpha+(1-alpha)*fade)
            end,nil,1,nil,detail,age)
        end
    elseif e.kind=="bloom" and item.key=="Boxer" then
        local hand=cf*F(1.565+sin(u*pi)*1.745,k~="Fist" and 2*u or .12,(e.index%2-.5)*1.49)
        dot(s,"Punch",hand,V(1.589,1.526,1.674),col,.21+.78*u)
    elseif e.kind~="bloom" then
        local big=k=="UpperPlus" or k=="Spike"
        local size=big and 3.56 or 1.736
        local count=Display.sparse and 5 or big and 17 or 9
        for j=1,count do
            local a=j*2.399+e.id
            local r=(e.kind=="gather" and 1-u or u)*size*(.63+.09*(j%5))
            local v=p+V(r*cos(a),u*(j%4+2)-u*u*4,r*sin(a))
            dot(s,k,F(v)*A(a,u*5,u*7),V(.183,.434,.187)*(1-u*.655),j%3==0 and col:Lerp(cream,.67) or col,u*.77,k=="Spike" or k=="Butter")
        end
    end
end
local function finishPool(pool,last)
    for _,bin in pairs(pool.meshes) do
        for j=bin.n+1,bin.last do bin[j].Transparency=1 end
    end
    for j=pool.n+1,last do pool[j].Transparency=1 end
    if solarModule and (pool.sunLines or pool.sunFog) then solarModule.finish(pool) end
    if pool.halos then Five.finishGlow(pool) end
    if pool.curves then Five.finishCurves(pool) end
    if Frost and (pool.streams or pool.fog or pool.glows or pool.refractions) then Frost.finish(pool) end
end

-- Render the actual breath and the same flapping drake in the bag. No
-- extra Heartbeat connections: the panel owns the lifetime and the clock.
function G.torchPreview(window,model,winged)
    local cast=require(storage:WaitForChild("GardenCast"))
    Five=Five or require(storage:WaitForChild("TorchFive"))
    G.prepare("AzureTorch")
    local pool={root=Instance.new("Folder"),meshes={},n=0,used=0,cap=118,preview=true}
    pool.root.Name,pool.root.Parent="AzurePreview",window
    local emit=dragonEmitter({seeds=pool},true)
    local u={torchFive=true,light={},snapshot={}}
    local start
    local function mini(name,cf,x,y,z,fade)
        local k=.45
        local pos=cf.Position
        local frame=F(.51,1.71,0)*F(pos*k)*(cf-pos)
        emit(name,frame,x*k,y*k,z*k,fade)
    end
    return function(now)
        if not model.Parent then return end
        start=start or now
        local t=(now-start)%(winged and 2.84 or 2.16)
        if Display.reduce then t=winged and 1.11 or .85 end
        local last=pool.n
        pool.n,pool.used,pool.clock,pool.light=0,0,t,Display.sparse
        for _,bin in pairs(pool.meshes) do bin.last,bin.n=bin.n,0 end
        local origin=F(-1.31,0,0)
        local camera=window.CurrentCamera
        local target=V(.37,winged and 2.62 or 2.15,0)
        camera.CFrame=CFrame.lookAt(target+V(3.65,3.36,10.9),target)
        camera.FieldOfView=winged and 30 or 26
        local age=(t-(winged and 1.23 or .62))*.61
        u.sim,u.fire=t,age>=0 and t-age or nil
        local b=u.snapshot
        b.heat,b.attack=winged and 80 or 40,winged and "Wyrm" or "Flare"
        b.pending=winged and age<0 and "Wyrm" or nil
        b.wind=b.pending and t-age or nil
        cast.pose(model,origin,t,u,Display.reduce)
        Five.pilot(emit,u,t,b.heat,pool.light)
        Dragon.charge(u.torchHead,u.torchFins,t,b.heat,true,Display.reduce,emit)
        if winged and age>-.59 and age<.64 then
            local x=math.max(0,age)*6.1
            local fade=1-clamp((.64-age)/.23,0,1)
            Dragon.fly(F(x,0,0),age,C.dragon.rise,pool.light,Display.reduce,function(name,cf,w,h,d,a)
                mini(name,cf,w,h,d,a+(1-a)*fade)
            end,nil,nil,nil,Five)
        elseif not winged and age>=0 and age<.43 then
            local len=.25+age*8.93
            local p=u.torchLips
            Dragon.front(F(p+V(len,0,0)),age,.41+age*2.11,.43-age,pool.light,Display.reduce,emit,len,p,false,Five)
        end
        finishPool(pool,last)
    end
end
-- The bag reuses the same attack pose and optical surfaces. Its clock
-- belongs to PlantBag so changing rank or closing it leaves no connections.
function G.frostPreview(window,model,heavy,style,five)
    local cast=require(storage:WaitForChild("GardenCast"))
    local fx=frostEffects()
    G.prepare("Frost")
    G.prepare("FrostFive")
    if style then G.prepare(style==2 and "Night" or "Dawn") end
    local pool={root=Instance.new("Folder"),meshes={},n=0,used=0,cap=80,preview=true}
    pool.root.Name,pool.root.Parent="CrystalPreview",window
    local s={seeds=pool}
    local origin=F(-1.48,0,0)
    local u={now=origin.Position,frostStyle=style,frostFive=five~=false,light={},snapshot={attack=heavy and "Spike" or "Frost",series=heavy and 3 or 0}}
    local target=V(.47,2.04,0)
    local start
    return function(now)
        if not model.Parent then return end
        start=start or now
        local t=Display.reduce and 1.045 or (now-start)%2.09
        local age=t-.562
        local last=pool.n
        pool.n,pool.used,pool.clock,pool.light=0,0,t,Display.sparse
        for _,bin in pairs(pool.meshes) do bin.last,bin.n=bin.n,0 end
        local camera=window.CurrentCamera
        camera.CFrame=CFrame.lookAt(target+V(2.76,3.56,11.83),target)
        camera.FieldOfView=28
        u.sim,u.fire,u.due=t,age>=0 and .562 or nil,.562-(heavy and .12 or 0)
        u.shotBlocked=age>=0
        cast.pose(model,origin,t,u,Display.reduce)
        fx.sample(s,u,t,age,heavy)
        finishPool(pool,last)
    end
end
function G.draw(s,now,presenting)
    local pool=s.seeds
    local v,last=pool.v,pool.n
    pool.n,pool.cap=0,Display.sparse and 117 or s.seat and 222 or 141
    pool.light=Display.sparse or not s.seat or (v.fireTrails and #v.fireTrails>1) or false
    if v.balls and (v.balls[1].kind=="Frost" or v.balls[2].kind=="Frost") then
        -- Touch-only clients already build a compact rig. Keep their combat
        -- effects within the same smaller pool, including a standard display.
        if Frost and Frost.handheld then pool.light=true end
        local triple=v.balls[1].echo or v.balls[2].echo
        pool.cap=pool.light and (triple and 237 or 191) or (triple and 418 or 332)
    end
    pool.used=0
    for _,bin in pairs(pool.meshes) do bin.last,bin.n=bin.n,0 end
    local time=(v.time or 0)+math.min(.06,now-s.received)
    pool.clock=time
    pool.haloCount,pool.curveCount=0,0
    if pool.azure then
        for i,unit in ipairs(s.actors) do
            if unit.torchFive and (not presenting or not s.show.winner or s.show.winner==i) then
                local heat=v.balls and v.balls[i].heat or 0
                Five.pilot(pool.azure,unit,presenting and s.show.t or time,heat,pool.light)
            end
        end
    end
    -- A lethal descent still owns its crater while the victory pose starts.
    Serpent.draw(s,now,time)
    if not presenting and not v.result and v.balls and (v.balls[1].kind=="FirePea" or v.balls[2].kind=="FirePea") then
        pool.cap=pool.cap+(pool.light and 198 or 313)
        solarEffects().draw(s,v,time,math.max(0,time-v.time),now)
    elseif s.solarAir or s.solarPressure then
        Audio.endFlights(s)
    end
    if Frost then Frost.draw(s,time,now,presenting) end
    if v.balls and not presenting then
        -- Draw live drakes before long scorch strips, sparks and dust can
        -- exhaust the smaller spectator / low-detail part pool.
        for _,q in ipairs(v.buds or {}) do
            if q.k=="Wyrm" and not (v.result and q.struck) then projectile(s,q,time) end
            if q.k=="Frost" or q.k=="Spike" then Frost.shot(s,q,time) end
        end
        if Frost then Frost.status(s,time) end
        for i,b in ipairs(v.balls) do
            local actor=s.actors[i]
            local p=actor.now
            if b.pending=="Wyrm" then
                local cf=F(p)*A(0,-b.aim,0)
                local left=b.wind-time
                if s.seat and left<=.245 and not actor.wingBeat then
                    actor.wingBeat=true
                    if left>.12 then Audio.play(s,"brushPea",now,.79,.63,"wing"..i) end
                end
                local emit,detail=dragonFire(s,i)
                Dragon.fly(cf,math.min(-.0001,time-b.wind),C.dragon.rise,pool.light,Display.reduce,emit,nil,nil,actor.torchLips,detail,nil,pool)
            else actor.wingBeat=nil end
        end
        drawRinds(s,time,now)
        Spiral.draw(s,now,time)
        if not v.result then
            for _,z in ipairs(v.fireTrails or {}) do
                local base=F(point(s,z.x,z.y,-.115))*A(0,-math.atan2(z.ny,z.nx),0)
                Dragon.trail(base,z,time,s.field.scale,C.dragon,pool.light,Display.reduce,dragonFire(s,z.owner))
            end
        end
        for i,b in ipairs(v.balls) do
            local p=s.actors[i].now
            if i==s.seat and (b.kind=="Corn" or b.kind=="Leaf") and not v.result then
                local x,y=C.gardenTarget(b,v.balls[3-i],s.spot)
                local r=(b.kind=="Corn" and b.series%4==3 and 23 or b.kind=="Leaf" and b.series%3==2 and 18 or 14)*s.field.scale
                local center=point(s,x,y,.087)
                dot(s,"AimArea",F(center),V(2*r,.046,2*r),tones[b.kind],.69)
                for j=1,12 do
                    local a=j*pi/6+time*.44
                    orb(s,"AimPetal",center+V(cos(a)*r,0,sin(a)*r),.175,cream)
                end
            end
            if b.butterUntil then dot(s,"ButterLock",F(p+up*3.26)*A(0,.36,.127),V(1.176,.681,1.1),gold,0,true) end
            if b.frozen then dot(s,"Frozen",F(p+up*1.585)*A(0,.29,0),V(2.862,3.402,2.864),ice,.557,true) end
            if b.parryEnd then orb(s,"Guard",p+up*1.55,3.909,ice,.727) end
            if b.spores then
                for j=1,b.spores do orb(s,"Spore",p+V((j-2)*.424,3.566+sin(time*5)*.13,0),.378,tones.Puff) end
            end
            local actor=s.actors[i]
            if p and b.wallRush and not Display.reduce and not Display.sparse then
                local rush=b.wallRush
                local cf=F(p)*A(0,-math.atan2(rush.ny,rush.nx),0)
                for j=1,4 do
                    local f=(time*6.8+j*.25)%1
                    local side=(j%2==1 and -1 or 1)*(.47+f)
                    dot(s,"RushLeaf",cf*F(-.66-f*2.19,.24+f*.77,side)*A(0,side,f*4),
                        V(.47,.132,.214),j%2==1 and cream or rgb(165,200,68),.19+.8*f)
                end
            end
            if b.burn then
                actor.burning,actor.ashAt=true,nil
            elseif actor.burning then
                actor.burning,actor.ashAt=false,now
            end
            if b.burn or (actor.ashAt and now-actor.ashAt<.43) then
                local tick=actor.burnBeat and now-actor.burnBeat
                local spent=actor.ashAt and now-actor.ashAt
                Dragon.burn(F(p)*A(0,-(actor.facing or b.aim),0),time,Display.sparse,Display.reduce,dragonFire(s,3-i),tick,spent,b.kind=="Melon" or b.kind=="Husk")
            end
            if b.kind=="Torch" and actor.torchHead then
                local confirmed=actor.torchConfirm and now-actor.torchConfirm
                Dragon.charge(actor.torchHead,actor.torchFins,time,b.heat or 0,Display.sparse,Display.reduce,dragonFire(s,i),confirmed)
            end
        end
        for _,q in ipairs(v.buds or {}) do
            if q.k~="FirePea" and q.k~="Wyrm" and q.k~="Frost" and q.k~="Spike" then projectile(s,q,time) end
        end
    elseif presenting and s.show.kind=="FirePea" and s.show.winner and s.show.sunAt then
        pool.cap=pool.cap+(pool.light and 198 or 313)
        solarEffects().finale(s,s.show)
    elseif presenting and s.show.kind=="Frost" and s.show.winner and s.show.frostImpact and Frost then
        Frost.finale(s,s.show)
    elseif presenting and s.show.kind=="Husk" and s.show.winner then
        local show=s.show
        local winner=s.actors[show.winner].showPose
        Spiral.finale(s,show,winner.muzzle)
        local released=show.t-show.drillLaunch
        local struck=show.t-show.drillImpact
        local facing=A(0,-show.yaw,0)
        if released>=0 and released<.391 then
            coconutFX(s,"bloom",F(show.a)*facing*F(1.88,1.77,0),released,show.winner)
        elseif struck>=0 and struck<.521 then
            coconutFX(s,"scatter",F(show.b)*facing*F(-.48,1.75,0),struck,show.winner)
        end
    elseif presenting and s.show.kind=="Torch" and s.show.winner then
        local show=s.show
        local actor=s.actors[show.winner]
        local yaw=A(0,-show.yaw,0)
        local emit,detail=dragonFire(s,show.winner)
        Dragon.finale(F(show.a)*yaw,F(show.b)*yaw,actor.torchHead,actor.torchFins,show.t,
            show.dragonImpact,Display.sparse or not s.seat,Display.reduce,emit,detail,pool)
        if detail then
            local age=show.t-show.dragonImpact
            detail.impact(emit,F(show.b)*yaw*F(0,1.54,0),age,.47,2.83,true,pool.light)
            detail.depart(emit,F(show.b)*yaw,age,pool.light)
            detail.aftershock(emit,F(show.b)*yaw,3.57,age-.171,1,pool.light,true)
        end
    end
    for j=#pool.events,1,-1 do
        local e=pool.events[j]
        if e.layers then Audio.drawLayers(s,e.layers,now,now-e.at) end
        if e.kick and now-e.at>=.168 then
            if now-e.at<.278 and not presenting then
                e.kick(s,now,-e.e.nx,-e.e.ny,.137,.124,Dragon.impulse)
            end
            e.kick=nil
        end
        local life=e.life or .322
        if presenting and e.e.fx=="DragonBurst" then life=.8 end
        if now-e.at>life then table.remove(pool.events,j)
        elseif e.key=="FirePea" then
            if not presenting then solarEffects().burst(s,e,now-e.at) end
        elseif e.frost then
            if not presenting then Frost.burst(s,e,now-e.at) end
        elseif e.key=="Drill" or e.key=="DrillCrash" then Spiral.effect(s,e,now-e.at)
        else bloom(s,e,now-e.at) end
    end
    if Frost and v.balls and not presenting then
        for _,z in pairs(v.ice or {}) do Frost.path(s,z,time) end
        if pool.rimeTraces then Frost.traces(s,now) end
    end
    if pool.sunScars then
        if presenting or v.result then pool.sunScars=nil
        else solarModule.scars(s,now) end
    end
    finishPool(pool,last)
end
return G
