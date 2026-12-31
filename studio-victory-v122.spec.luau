-- Studio local test. Only this test process has a fixed rendering clock.
local test=game:GetService("StudioTestService")
local store=game.ReplicatedStorage
local probe=Instance.new("RemoteEvent",store)
probe.Name="SpiralResult"
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.SpiralResult.OnServerEvent:Once(function(_,msg)
    print("VICTORY SERVER",msg)
    test:EndTest(msg)
end)
task.delay(46,function() test:EndTest("TIMEOUT") end)
]=]
for _,m in ipairs({store.CourtView,store.PlantEffects}) do
    m.Source=m.Source:gsub("os%.clock%(%)","(script:GetAttribute('TestNow') or os.clock())")
end
store.PlantShow.Source=store.PlantShow.Source:gsub("workspace:GetServerTimeNow%(%)","script:GetAttribute('ServerClock')")
store.CourtAudio.Source=store.CourtAudio.Source:gsub("s:Play%(%)",[=[
    if now>=100 and now<108 then print("CUE122",math.floor((now-100)*30+.5),s.Name,s.PlaybackSpeed,s.Volume) end
    s:Play()]=])
store.CourtView.Source=store.CourtView.Source:gsub("return View%s*$",[=[
function View.capture(t,observer)
    local scene=observer and spectators[99] or active
    draw(scene,t)
    if not observer then
        local cam=workspace.CurrentCamera
        if not scene.entry then scene.entry,scene.entered=cam.CFrame,t-1 end
        local test={ViewportSize=Vector2.new(1280,720)}
        cameraFrame(test)
        cam.CFrame,cam.Focus=test.CFrame,test.Focus
        scene.captureCamera=test
    else scene.shake=shakeOffset(scene,t) end
    return scene
end
return View
]=])
game.StarterPlayer.StarterPlayerScripts.DuelClient.Source=[=[
local store=game.ReplicatedStorage
local function dump(k,scene)
    local cc=scene.captureCamera
    local p=cc.Focus.Position
    local offset=cc.CFrame.Position-p
    print("CAM122",k,p.X,p.Y,p.Z,offset.Magnitude,offset.Unit.X,offset.Unit.Y,offset.Unit.Z)
    local rows={}
    local function flush()
        if #rows>0 then print("COLD122",k,table.concat(rows,";")) table.clear(rows) end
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
    local timing=require(store.ShowTiming)
    for pass=1,5 do
        local win=(pass==2 or pass==3) and 2 or 1
        local watch=pass==4
        display.reduce=pass==3
        display.effects=pass==3 and 1 or 2
        display.apply()
        View.configure(1,0)
        local a=C.new(win==1 and {"Husk","Pea"} or {"Pea","Husk"},{0,math.pi})
        local w,l=a.balls[win],a.balls[3-win]
        w.x,l.x=win==1 and 52 or 181,win==1 and 173 or 40
        w.y,l.y=80,80
        if pass==2 then w.x,l.x,w.y,l.y=208,208,139,14 end
        w.hp,l.hp=172,0
        w.drillUsed=nil
        local base=pass*100
        local packet={field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit},phase="result",
            generation=pass,balls=a.balls,events={},shots={},buds={},ice={},time=8.25,
            showAt=base,result=win,timeout=pass==5}
        if not watch then packet.seat=(pass==2 and 1 or win) end
        local scene,peak,last,entry,trail,scatter,barrel,release=nil,0,nil,nil,false,false,false,false
        local hits=0
        for k=0,83 do
            local now=base+k/30
            store.CourtView:SetAttribute("TestNow",now)
            store.PlantEffects:SetAttribute("TestNow",now)
            store.PlantShow:SetAttribute("ServerClock",now)
            if k==0 or k==32 or k==40 then
                if watch then View.observe(packet) else View.display(packet) end
            end
            scene=View.capture(now,watch)
            local seen={}
            for _,o in ipairs(scene.root:GetDescendants()) do
                if o:IsA("BasePart") and o.Transparency<.99 then
                    seen[o.Name]=(seen[o.Name] or 0)+1
                    if o.Name=="SunShell" then
                        local dx=(o.Position-scene.show.a):Dot(scene.show.axis)
                        if last and k<40 then assert(dx>last,"shell drift") end
                        last=dx
                    end
                end
                if watch then assert(o.ClassName~="Sound" or not o.Name:find("ShowCue_"),"audible observer") end
            end
            assert(not seen.Overdrive,"generic ball")
            if pass==5 then
                assert(not scene.show and not seen.DrillPlate,"timeout has a kill")
            else
                local show=assert(scene.show,"no victory scene")
                assert(show.winner==win and show.kind=="Husk" and show.duration==timing.duration.Husk)
                assert(w.hp==172 and l.hp==0 and not w.drill and not w.drillUsed and #packet.events==0,"mutated match")
                if seen.DrillFuse then barrel=true end
                if k>=27 and k<=39 then
                    assert(seen.CoreIgnition and seen.DrillPlate==5 and seen.DrillTooth==5,"wrong casing")
                    if pass==1 then assert(seen.SpiralVein==5 and seen.SunShell,"missing shared meshes") end
                    entry=entry or last
                    if seen.SpiralWind and seen.DrillAir then trail=true end
                    if seen.BreachWave or seen.CrushDent then error("fake wall") end
                end
                -- The first .06 s holds the compressed shell under the milk
                -- splash. Only count detached armour after the hold ends.
                if k>=43 and seen.CoconutMilk and seen.DrillPlate then scatter=true end
                if k==45 and scene.actors[3-win].showPose.pos~=show.b then release=true end
                if k>=59 then
                    assert(not seen.DrillPlate and not seen.SunShell and not seen.DrillAir and not seen.CoreIgnition and not seen.CoconutMilk,"stale shell")
                end
                peak=math.max(peak,show.hitZoom)
                if pass==1 then dump(k,scene) end
            end
        end
        if pass~=5 then
            assert(barrel and release and entry and last and last>entry+4,"no release")
            if display.reduce then assert(not trail and not scatter,"reduced motion")
            elseif pass==1 then assert(trail and scatter,"no trail or opening") end
            if watch or display.reduce then assert(peak==0,"unexpected feedback") else assert(peak>.4) end
            assert(scene.actors[3-win].departed and scene.show.celebrating,"victory handoff")
            print("SHOT122",pass,entry,last,peak,trail,scatter)
        end
        if not watch then View.display({phase="garden"}) assert(not scene.root.Parent) end
    end
    return "PASS normal kill, both sides, five plates, coil, travel, break, timing, reduced motion, silent observer, timeout and teardown"
end
local ok,msg=pcall(run)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("VictoryShot",msg)
store.SpiralResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("V122 RESULT",result)
if result==nil then task.wait(49) end
print("DONE")
