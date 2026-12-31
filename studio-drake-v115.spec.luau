-- Local Studio test only. Drive the real client draw and server simulation
-- from a shared clock, with a staged trajectory to see each landing.
local test=game:GetService("StudioTestService")
local store=game.ReplicatedStorage
local probe=Instance.new("RemoteEvent")
probe.Name="SerpentResult"
probe.Parent=store
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.SerpentResult.OnServerEvent:Once(function(_,msg)
    print("SERPENT SERVER",msg)
    test:EndTest(msg)
end)
task.delay(67,function() test:EndTest("TIMEOUT") end)
]=]
for _,m in ipairs({store.CourtView,store.PlantEffects,store.MelonRig}) do
    m.Source=m.Source:gsub("os%.clock%(%)","(script:GetAttribute('TestNow') or os.clock())")
end
store.CourtAudio.Source=store.CourtAudio.Source:gsub("s:Play%(%)",[=[
    if now>=100 and now<118 then print("CUE115",math.floor((now-100)*60+.5),s.Name,s.PlaybackSpeed,s.Volume) end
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
            print(tag or "FIRE115",frame,table.concat(rows,";"))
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

    display.reduce,display.effects,display.flash=false,2,3
    display.apply()
    View.configure(1,0)
    local s=C.startDuel({"Torch","Pea"},{0,math.pi})
    local a,b=table.unpack(s.balls)
    a.x,a.y,b.x,b.y=62,93,154,71
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    a.nextShot,b.nextShot,b.manual=.05,math.huge,true
    local packet={field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit},phase="fight",
        generation=1,seat=1,balls=s.balls,events=s.events,shots=s.shots,buds=s.buds,ice=s.ice}
    local last,hits,release,direct,wall=0,0,0,0,0
    local wings,tail=false,false
    for tick=0,395 do
        local now=100+tick/60
        for _,m in ipairs({storage.CourtView,storage.PlantEffects,storage.MelonRig}) do m:SetAttribute("TestNow",now) end
        if tick>0 then
            a.aim=math.atan2(b.y-a.y,b.x-a.x)
            C.step(s,1/60)
        end
        packet.time,packet.fireTrails=s.time,s.fireTrails
        for _,e in ipairs(s.events) do
            if e.id>last then
                last=e.id
                if e.kind=="hit" and e.fx=="Flare" then hits=hits+1
                elseif e.kind=="bloom" and e.fx=="Wyrm" then release=tick
                elseif e.fx=="Wyrm" and e.kind=="hit" and e.direct then direct=tick
                elseif e.kind=="scatter" and e.fx=="DragonBurst" then wall=tick end
            end
        end
        if a.pending=="Wyrm" then C.fireControl(s,1,"manual") end
        if tick>=193 or tick%6==0 then
            View.display(packet)
            local scene=View.capture(now,false)
            if tick>=198 then
                local camera=scene.captureCamera
                local center=camera.Focus.Position
                print("CAST115",tick,0,0,0,0,a.heat,a.hp,b.hp,false,
                    center.X,center.Y,center.Z,(camera.CFrame.Position-center).Magnitude)
                dump(tick,scene)
                local m=scene.seeds.meshes
                if m.SolarWingR and m.SolarWingR.n>0 and m.SolarWingL.n>0 then wings=true end
                if m.DrakeScale and m.DrakeScale.n>=5 then tail=true end
            end
            if tick%12==0 then task.wait() end
        end
    end
    print("DRAKE115",hits,release,direct,wall,wings,tail)
    assert(hits==5 and release>0 and direct>release and wall>direct and wings and tail,"charged impact")
    View.display({phase="garden"})
    return "PASS charged dragon, five breath hits, twin wings, tail, core, wall"
end
local ok,msg=pcall(run)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SerpentCheck",msg)
storage.SerpentResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SERPENT RESULT",result)
if result==nil then task.wait(69) end
print("DONE")
