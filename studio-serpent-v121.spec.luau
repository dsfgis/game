-- Local Studio test only. Drive the real client draw and server simulation
-- from a shared clock, with a staged trajectory to see each landing.
local test=game:GetService("StudioTestService")
local store=game.ReplicatedStorage
-- Read back the actual flight points in this isolated test place only.
local fx,n=store.SerpentFX.Source:gsub("return points,gather,dive,elapsed",[=[
    if i==1 then
        local offset=points[0]-center
        print("ORBIT121",elapsed,offset.X,offset.Y,offset.Z,center.X,center.Z)
    end
    return points,gather,dive,elapsed]=])
assert(n==1)
store.SerpentFX.Source=fx
local probe=Instance.new("RemoteEvent")
probe.Name="SerpentResult"
probe.Parent=store
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.SerpentResult.OnServerEvent:Once(function(_,msg)
    print("SERPENT SERVER",msg)
    test:EndTest(msg)
end)
task.delay(124,function() test:EndTest("TIMEOUT") end)
]=]
for _,m in ipairs({store.CourtView,store.PlantEffects,store.MelonRig}) do
    m.Source=m.Source:gsub("os%.clock%(%)","(script:GetAttribute('TestNow') or os.clock())")
end
store.CourtAudio.Source=store.CourtAudio.Source:gsub("s:Play%(%)",[=[
    if now>=100 and now<118 then print("CUE121",math.floor((now-100)*30+.5),s.Name,s.PlaybackSpeed,s.Volume) end
    s:Play()]=])
store.PlantShow.Source=store.PlantShow.Source:gsub("workspace:GetServerTimeNow%(%)","(script:GetAttribute('TestNow') or workspace:GetServerTimeNow())")
store.CourtView.Source=store.CourtView.Source:gsub("return View%s*$",[=[
function View.capture(t,observer)
    local scene=observer and spectators[99] or active
    if not observer then
        local cam=workspace.CurrentCamera
        if not scene.entry then scene.entry,scene.entered=cam.CFrame,t-1 end
        local test={ViewportSize=Vector2.new(1280,720)}
        local held=t>=113.98 and t<114.12
        local old=scene.serpentFrame
        if held then scene.pointer=Vector2.new(640,360) end
        cameraFrame(test)
        if held then
            assert(old and old==scene.serpentFrame,"lift changed during aim")
            scene.pointer=nil
        end
        cam.CFrame,cam.Focus=test.CFrame,test.Focus
        scene.captureCamera=test
    else scene.shake=shakeOffset(scene,t) end
    draw(scene,t)
    return scene
end
return View
]=])
game.StarterPlayer.StarterPlayerScripts.DuelClient.Source=[=[
local storage=game.ReplicatedStorage
local function run()
    local C=require(storage.Combat)
    local models=require(storage.PlantModels)
    local View=require(storage.CourtView)
    local display=require(storage.DisplaySettings)
    local overlay=Instance.new("Frame")
    local hud=require(storage.DuelHud)
    local service=game:GetService("RunService")
    service:UnbindFromRenderStep("GardenCourt")
    require(storage.Melon)
    models.prepareCourt()
    local castRig=require(storage.GardenCast)
    local deadline=os.clock()+22
    while not (castRig.ready("Torch") and models.courtReady("Pea")) and os.clock()<deadline do task.wait(.08) end
    local _,baked=castRig.ready("Torch")
    assert(baked,"detailed court model not ready")
    assert(models.courtReady("Pea"),"models not prepared")
    require(storage.GardenFX).prepare("Torch")
    task.wait(2.2)
    local function dump(frame,scene,tag)
        local rows={}
        local function flush()
            print(tag or "FIRE121",frame,table.concat(rows,";"))
            table.clear(rows)
        end
        for _,p in ipairs(scene.root:GetDescendants()) do
            if p:IsA("BasePart") and p.Transparency<.99 and p.Name~="Heading" and p.Name~="Pointer"
                and p.Name~="AimGuide" and p.Name~="AimDot" and p.Position.Y>-.08 then
                local family=p:IsDescendantOf(scene.actors[2].root) and "Pea" or "Torch"
                local name=p:IsA("MeshPart") and p.Name or "Oval"
                local profile=p:GetAttribute("Profile")
                if profile then family,name="Turf",profile end
                if family=="Torch" and p:IsA("MeshPart") then
                    name=p:GetAttribute("StormShape") or p:GetAttribute("CourtFinish") or name
                    if name:match("^RindShard") then name="Shard" end
                    if name=="Spring" then name="Coil" end
                end
                local size=p.Size
                local values={math.max(p.Transparency,p.LocalTransparencyModifier or 0),size.X,size.Y,size.Z,p.CFrame:GetComponents()}
                for k,x in ipairs(values) do values[k]=string.format("%.6g",x) end
                rows[#rows+1]=family.." "..name.." "..p.Color:ToHex().." "..table.concat(values," ")
                if #rows>=7 then flush() end
            end
        end
        if #rows>0 then flush() end
    end

    local function factory(name,x,color)
        local btn=Instance.new("TextButton",overlay)
        btn.Name=name
        local title,hint=Instance.new("TextLabel",btn),Instance.new("TextLabel",btn)
        title.TextColor3=color
        return btn,title,hint
    end
    local controls=hud.serpent(factory,true,C)
    local touch=hud.serpent(factory,false,C)
    for pass=1,3 do
        local observer=pass==2
        display.reduce,display.effects=pass==3,pass>1 and 1 or 2
        display.flash=pass==3 and 1 or 3
        display.apply()
        View.configure(pass==3 and 0 or 1,0)
        local s=C.startDuel({"Torch",pass==1 and "Pea" or "Torch"},{0,math.pi})
        local a,b=table.unpack(s.balls)
        a.x,a.y,b.x,b.y=52,84,146,92
        a.vx,a.vy,b.vx,b.vy=32,26,-28,-32
        a.hp,a.nextShot,b.nextShot,b.manual=611,.41,math.huge,true
        local packet={field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit},phase="fight",
            generation=pass,balls=s.balls,events=s.events,shots=s.shots,buds=s.buds,ice=s.ice}
        if not observer then packet.seat=1 end
        local stage,objects,peak=nil,0,0
        local last,number,restore,cast,contact=0,0,0,0,0
        local mesh=false
        local stages={}
        local slam,caught=0,0
        -- Capture every physics tick across the landing for a true 1/2-speed replay.
        local lastTick=0
        local spine,tailY,headY,headKick
        for tick=0,1056,(pass==1 and 1 or 6) do
            if tick%2==1 and (tick<810 or tick>=1020) then continue end
            local frame=tick/2
            local now=100*pass+frame/30
            for _,m in ipairs({storage.CourtView,storage.PlantEffects,storage.MelonRig}) do m:SetAttribute("TestNow",now) end
            if frame>0 then
                for n=lastTick+1,tick do
                    -- In the direct-hit take the target stops 0.16 seconds
                    -- after the lead has been fixed. Leave dual passes moving.
                    if pass==1 and n==810 then a.manual,a.nextShot=true,math.huge end
                    if pass==1 and n==872 then b.vx,b.vy=0,0 end
                    a.aim=math.atan2(b.y-a.y,b.x-a.x)
                    C.step(s,1/60)
                end
            else
                assert(C.special(s,1,a.aim) and not C.special(s,1,a.aim))
                if pass~=1 then assert(C.special(s,2,b.aim)) end
            end
            lastTick=tick
            packet.time,packet.fireTrails=s.time,s.fireTrails
            for _,e in ipairs(s.events) do
                if e.id>last then
                    last=e.id
                    if e.fx=="PearlBurst" then number=number+1
                    elseif e.fx=="SerpentGift" then restore=restore+1
                    elseif e.fx=="Wyrm" and e.kind=="bloom" then cast=cast+1
                    elseif e.fx=="SerpentHit" then contact=contact+1
                    elseif e.fx=="SerpentCrash" then slam=slam+1
                    elseif e.fx=="SerpentImpact" then caught=caught+1 end
                end
            end
            if observer then View.observe(packet) else View.display(packet) end
            workspace.CurrentCamera.CFrame=CFrame.lookAt(Vector3.new(0,23,22),Vector3.new(0,1,0))
            local scene=View.capture(now,observer)
            if pass~=1 then assert(not scene.serpentFrame,"observer or reduced camera moved") end
            stage=scene.root
            local pool=scene.seeds
            assert(not pool.meshes.SerpentMask and not pool.meshes.SerpentJaw and not pool.meshes.SerpentScale,"old rig")
            if pool.meshes.SerpentBlaze and pool.meshes.SerpentBlaze.n==(pass==1 and 1 or 2) then mesh=true end
            objects=math.max(objects,pool.n+pool.used)
            if scene.shake then peak=math.max(peak,scene.shake.Magnitude) end
            controls.update(a,s.time)
            touch.update(a,s.time)
            if a.serpent then stages[a.serpent.phase]=true end
            if frame>=432 and frame<450 then
                assert((scene.serpentGrade~=nil)==(pass==1),"flash preference")
                assert((stage:FindFirstChild("DragonWarning",true)~=nil)==(pass~=1),"red warning on opponent only")
            end
            if frame>=450 and frame<=455 then
                if pass==1 and frame<=453 then
                    local body=scene.actors[2].press
                    assert(body and body.style=="dive" and body.vertical and math.abs(body.release-body.at-.106)<.0001,"missing direct dive pose")
                    assert(stage:FindFirstChild("BoreRock",true),"missing forward debris")
                    print("RECOIL121",body.style,body.power,body.release-body.at)
                end
                assert(stage:FindFirstChild("DragonCrater",true) and not scene.serpentGrade,"impact")
            end
            if frame==447 then spine=assert(pool.serpents[1].route,"missing dive path") end
            if frame>=450 then
                local pits,waves=0,0
                for j=1,pool.n do
                    local p=pool[j]
                    if p.Name=="DragonCrater" then
                        assert(math.abs(p.Size.X-p.Size.Z)<.001,"non-circular crater")
                        pits=pits+1
                    elseif p.Name=="DragonPulse" then waves=waves+1
                    elseif p.Name=="DragonScorch" or p.Name=="LavaFront" or p.Name=="DragonWarning" then
                        error("stale floor effect")
                    end
                end
                local heads,tails=pool.meshes.SerpentBlaze,pool.meshes.SerpentPlume
                local active=pass==1 and 1 or 2
                if frame==450 then
                    local matched=false
                    for _,piece in ipairs(pool.emberEvents) do
                        if piece.e.fx=="SerpentCrash" and piece.e.seat==1 then matched=piece.route==spine end
                    end
                    assert(matched and pits==active and waves>0,"missing radial impact")
                    headY,tailY=heads[1].Position.Y,tails[1].Position.Y
                    local axis=heads[1].CFrame.RightVector
                    assert(heads.n==active and tails.n==active and tailY-headY>6 and axis.Y<-.74 and math.abs(axis.X)>.18,"head must point down")
                    if pass==1 then
                        assert(scene.serpentFrame>.96,"no overhead clearance")
                        local cam=scene.captureCamera
                        local tail=cam.CFrame:PointToObjectSpace(tails[1].Position)
                        local top=tail.Y/(-tail.Z*math.tan(math.rad(cam.FieldOfView/2)))
                        print("FRAMING121",scene.serpentFrame,top)
                        assert(top<.92 and tail.Z<0,"tail outside shot")
                    end
                    print("ENTRY121",pass,headY,tailY,axis)
                elseif frame==451 and pass==1 then
                    headKick=assert(scene.shake,"missing head feedback").Magnitude
                    assert(headKick>.38 and headKick<=.521,"head peak")
                elseif frame==456 then
                    assert(heads.n==0 and tails.n==active and tails[1].Position.Y<tailY-3,"tail must follow the head")
                elseif frame==462 then
                    assert(pits==active and waves>0 and tails.n==active and tails[1].Position.Y<headY,"tail must enter the pit")
                    print("IMPACT121",pass,pits,waves,tails[1].Position.Y)
                elseif pass==1 and frame==463 then
                    -- Both impulses sampled 33 ms after contact, before their
                    -- first zero crossing. The delayed pulse must be weaker.
                    local tailKick=assert(scene.shake,"missing tail feedback").Magnitude
                    assert(tailKick>.14 and tailKick<headKick*.65,"tail prominence")
                    print("TAIL121",headKick,tailKick)
                elseif frame>=465 then
                    assert(heads.n==0 and tails.n==0,"late dragon")
                    if pass==1 and frame==469 then
                        assert(stage:FindFirstChild("RimRunner",true) and stage:FindFirstChild("TailCinder",true),"rim and tail")
                    end
                    if frame==490 then assert(waves==0 and pits==active and not scene.serpentFrame,"pit should persist after camera settles") end
                    if frame==528 then assert(pits==0 and waves==0,"stale crater") end
                end
            end
            if pass==1 then
                local d=a.serpent
                local camera=scene.captureCamera
                local center=camera.Focus.Position
                print("CAST121",frame,scene.shake and scene.shake.X or 0,scene.shake and scene.shake.Z or 0,
                    d and d.level or -1,d and d.gifts or 0,a.heat,a.hp,b.hp,d and d.available or false,
                    center.X,center.Y,center.Z,(camera.CFrame.Position-center).Magnitude)
                if frame>=405 then dump(frame,scene) end
            end
            if frame%12==0 then task.wait() end
        end
        print("SERPENTPASS",pass,number,restore,cast,contact,mesh,objects,peak)
        print("DRAGON121",pass,stages.hunt,stages.rise,stages.dive,slam,caught)
        assert(stages.rise and stages.dive and slam==(pass==1 and 1 or 2),"missing slam")
        if pass==1 then assert(stages.hunt and caught==1) else assert(peak==0,"unwanted shake") end
        assert(mesh and number==(pass==1 and 5 or 10),"missing head or drop")
        assert(not a.serpent and not b.serpent and not C.special(s,1,0))
        if pass==1 then assert(restore>0 and cast>0 and contact>0 and peak>.1) end
        controls.update(nil)
        assert(not controls.button.Visible)
        if not observer then View.display({phase="garden"}) assert(not stage.Parent) end
    end
    overlay:Destroy()
    return "PASS real 3D player, ordinary dragon, dual spectator, reduced motion and teardown"
end
local ok,msg=pcall(run)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SerpentCheck",msg)
storage.SerpentResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SERPENT RESULT",result)
if result==nil then task.wait(126) end
print("DONE")
