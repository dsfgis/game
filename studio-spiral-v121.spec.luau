-- Studio local test. Only this test process has a fixed rendering clock.
local test=game:GetService("StudioTestService")
local store=game.ReplicatedStorage
local probe=Instance.new("RemoteEvent",store)
probe.Name="SpiralResult"
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.SpiralResult.OnServerEvent:Once(function(_,msg)
    print("SPIRAL SERVER",msg)
    test:EndTest(msg)
end)
task.delay(91,function() test:EndTest("TIMEOUT") end)
]=]
for _,m in ipairs({store.CourtView,store.PlantEffects}) do
    m.Source=m.Source:gsub("os%.clock%(%)","(script:GetAttribute('TestNow') or os.clock())")
end
-- Writing per-frame geometry can take longer than the simulated match.
-- Retain only sustained handles until spiralDrive destroys them. The
-- unmodified expiry and live playback are tested separately in Practice.
store.CourtAudio.Source=store.CourtAudio.Source:gsub(":AddItem%(s,duration%)",":AddItem(s, (s.Name=='Cue_drillRotor' or s.Name=='Cue_drillGrind' or s.Name=='Cue_drillWind') and 100 or duration)")
store.CourtAudio.Source=store.CourtAudio.Source:gsub("s:Play%(%)",[=[
    if now>=100 and now<108 then print("CUE121",math.floor((now-100)*30+.5),s.Name,s.PlaybackSpeed,s.Volume) end
    s:Play()]=])
store.CourtView.Source=store.CourtView.Source:gsub("return View%s*$",[=[
function View.capture(t,observer)
    local scene=observer and spectators[99] or active
    if not observer then
        local cam=workspace.CurrentCamera
        if not scene.entry then scene.entry,scene.entered=cam.CFrame,t-1 end
        local test={ViewportSize=Vector2.new(1280,720)}
        cameraFrame(test)
        cam.CFrame,cam.Focus=test.CFrame,test.Focus
        scene.captureCamera=test
    else scene.shake=shakeOffset(scene,t) end
    draw(scene,t)
    return scene
end
return View
]=])
game.StarterPlayer.StarterPlayerScripts.DuelClient.Source=[=[
local store=game.ReplicatedStorage
local function dump(k,scene)
    local cc=scene.captureCamera
    local p=cc.Focus.Position
    print("CAM121",k,p.X,p.Y,p.Z,(cc.CFrame.Position-p).Magnitude)
    local rows={}
    local function flush()
        if #rows>0 then print("COLD121",k,table.concat(rows,";")) table.clear(rows) end
    end
    for _,obj in ipairs(scene.root:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Transparency<.99 and obj.Name~="Heading" and obj.Name~="Pointer"
            and obj.Name~="AimGuide" and obj.Name~="AimDot" and obj.Position.Y>-.09 then
            local family=obj:IsDescendantOf(scene.actors[2].root) and "Pea" or "Husk"
            local name=obj:IsA("MeshPart") and obj.Name or "Oval"
            local profile=obj:GetAttribute("Profile")
            if profile then family,name="Turf",profile end
            local size=obj.Size
            local values={math.max(obj.Transparency,obj.LocalTransparencyModifier or 0),size.X,size.Y,size.Z,obj.CFrame:GetComponents()}
            for j,x in ipairs(values) do values[j]=string.format("%.6g",x) end
            rows[#rows+1]=family.." "..name.." "..obj.Color:ToHex().." "..table.concat(values," ")
            if #rows>=7 then flush() end
        end
    end
    flush()
end
local function run()
    local C=require(store.Combat)
    local models=require(store.PlantModels)
    local View=require(store.CourtView)
    local display=require(store.DisplaySettings)
    game:GetService("RunService"):UnbindFromRenderStep("GardenCourt")
    models.prepareCourt()
    local cast=require(store.GardenCast)
    require(store.GardenFX).prepare("Husk")
    local deadline=os.clock()+16
    while not (cast.ready("Husk") and models.courtReady("Pea")) and os.clock()<deadline do task.wait(.08) end
    task.wait(1.2)
    for pass=1,4 do
        local observer=pass==4
        display.reduce,display.effects=pass==2,pass==2 and 1 or 2
        display.apply()
        local s=C.new({"Husk","Pea"},{0,math.pi})
        local a,b=table.unpack(s.balls)
        a.x,b.x,a.aim,a.nextShot=42,C.width-C.radius,2.9,.11
        a.vx,a.vy,b.vx,b.vy=0,0,0,0
        b.manual=true
        b.hp,b.maxHP=pass==3 and 120 or 170,840
        local packet={field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit},phase="fight",
            generation=pass,balls=s.balls,events=s.events,shots=s.shots,buds=s.buds,ice=s.ice}
        if not observer then packet.seat=pass==3 and 2 or 1 end
        local seen,stage,high,peak={},nil,0,0
        local windPeak,windPitch,windLow=0,0,2
        local latched,span,driveFrames,peakPitch,lowMix=nil,nil,0,0,1
        for frame=0,345 do
            local now=100*pass+frame/30
            store.CourtView:SetAttribute("TestNow",now)
            store.PlantEffects:SetAttribute("TestNow",now)
            if frame==33 then a.aim=math.atan2(b.y-a.y,b.x-a.x) end
            if frame==64 then assert(C.special(s,1,a.aim)) end
            if frame>0 then C.step(s,1/60) C.step(s,1/60) end
            if a.drillUsed then a.manual=true end
            if b.drillHeld then latched=a.drill.at end
            for _,e in ipairs(s.events) do
                if e.fx=="DrillCrash" and not span then
                    span=e.t-latched
                    print("DURATION121",pass,span,frame)
                end
            end
            packet.time,packet.rindWire=s.time,s.rindWire
            if frame<=222 or frame==285 or frame==345 then
                if not observer or frame%3==0 then
                    if observer then View.observe(packet) else View.display(packet) end
                    local scene=View.capture(now,observer)
                    stage=scene.root
                    local pool=scene.seeds
                    local pair=scene.drillVoices and scene.drillVoices[1]
                    if pair then
                        assert(not observer and pair.rotor and pair.grind and b.drillHeld,"wrong audio route")
                        assert(pair.rotor.Parent==stage and pair.grind.Parent==stage and pair.wind and pair.wind.Parent==stage)
                        assert(pair.wind.SoundId:find("PlantDuelV120",1,true),"wind not loaded locally")
                        windPeak=math.max(windPeak,pair.wind.Volume)
                        windPitch=math.max(windPitch,pair.wind.PlaybackSpeed)
                        if b.drillHeld-s.time<.06 then windLow=math.min(windLow,pair.wind.Volume) end
                        driveFrames+=1
                        peakPitch=math.max(peakPitch,pair.rotor.PlaybackSpeed)
                        lowMix=math.min(lowMix,pair.rotor.Volume)
                        if pass==1 then
                            print("DRIVE121",frame,pair.rotor.Volume,pair.rotor.PlaybackSpeed,pair.grind.Volume,pair.grind.PlaybackSpeed,pair.wind.Volume,pair.wind.PlaybackSpeed)
                        end
                    end
                    if span then assert(not pair and not stage:FindFirstChild("Cue_drillRotor") and not stage:FindFirstChild("Cue_drillWind"),"audio leaked past impact") end
                    if observer then assert(not scene.drillVoices and not stage:FindFirstChild("Cue_drillZip") and not stage:FindFirstChild("Cue_drillGust"),"audible observer") end
                    high=math.max(high,pool.n+pool.used)
                    if scene.shake then peak=math.max(peak,scene.shake.Magnitude) end
                    for _,v in ipairs(pool.root:GetDescendants()) do
                        if v:IsA("BasePart") and v.Transparency<.99 then
                            if frame==345 then assert(v.Name~="RailCrack" and v.Name~="MilkPool" and v.Name~="Plough" and v.Name~="DrillSoil","stale "..v.Name) end
                            seen[v.Name]=true
                        end
                    end
                    if pass==1 and frame<=222 then dump(frame,scene) end
                    if frame==285 then
                        local scar=false
                        for _,v in ipairs(pool.root:GetChildren()) do
                            if v.Name=="RailCrack" and v.Transparency<.99 then scar=true end
                        end
                        assert(scar,"scar missing before expiry")
                    end
                end
            end
            if frame%12==0 then task.wait() end
        end
        print("SPIRAL121",pass,b.hp,high,peak,seen.DrillPlate,seen.DrillAir,seen.CoreWave)
        assert(b.hp==(pass==3 and 0 or 20),"unexpected hp")
        assert(span and span>=2.8-1e-6 and span<=3.2+1e-6,"push time")
        print("MIX121",pass,driveFrames,peakPitch,lowMix,seen.SpiralWind,seen.SpiralVein,seen.SnapGlint,seen.BreachFlash,seen.AirShear,seen.WallStress)
        print("WIND121",pass,windPeak,windPitch,windLow)
        if not observer then assert(windPeak>1.08 and windLow<.19 and windPitch>1.25,"wind/hush") end
        if not observer then assert(driveFrames>=80 and peakPitch>1.3 and lowMix<.22,"drive envelope") end
        if display.reduce then assert(not seen.RailRip and not seen.MilkJet,"rail motion")
        else assert(seen.RailRip and seen.MilkJet and seen.RailCrest,"split wave") end
        assert(seen.CoreIgnition and (seen.SpiralVein or seen.HeatLine),"missing armor heat")
        if display.reduce then
            assert(not seen.AirShear and not seen.BreachFlash and not seen.SnapGlint,"reduce motion")
        elseif not observer then
            assert(seen.AirShear and seen.BreachFlash and seen.SnapGlint and seen.WallStress,"missing contact or break")
            assert(seen.ChipRattle and seen.RindEcho and seen.LockSpark and seen.PinSplinter,"missing pickup")
        end
        assert(seen.Plough or seen.DrillSoil,"missing furrow")
        for _,k in ipairs({"Inflow","WindIn","PressWind","DrillPlate","SpiralCore","DrillTooth","BreachWave","CoreWave","CrushDent","MilkPool"}) do
            assert(seen[k],"missing "..k)
        end
        if not display.reduce then assert(seen.SuctionWake and seen.DrillAir and seen.PullArc and seen.PloughSpray,"motion layers") end
        if observer or display.reduce then assert(peak==0,"unexpected camera kick") else assert(peak>0,"no kick") end
        if not observer then View.display({phase="garden"}) assert(not stage.Parent) end
    end
    return "PASS wind, motor pitch, ground, hush, plate animation, cleanup, 3-second push, pull from wall, charge, 5 plates, damage, break, waves, scar expiry and camera in 4 views"
end
local ok,msg=pcall(run)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SpiralCheck",msg)
store.SpiralResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("V121 RESULT",result)
if result==nil then task.wait(94) end
print("DONE")
