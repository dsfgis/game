-- Exercise the real client modules in an unsaved local Studio session.
local store=game.ReplicatedStorage
local test=game:GetService("StudioTestService")
local scripts=game.StarterPlayer.StarterPlayerScripts
for _,o in ipairs(game:GetDescendants()) do
    if o:IsA("LuaSourceContainer") and (o:IsDescendantOf(store) or o:IsDescendantOf(scripts) or o:IsDescendantOf(game.ServerScriptService)) then
        local ok,err=loadstring(o.Source)
        assert(ok,o.Name.." "..tostring(err))
    end
end
print("SOLAR compiled")
Instance.new("RemoteEvent",store).Name="SolarResult"
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.SolarResult.OnServerEvent:Once(function(_,msg)
    print("SOLAR SERVER",msg)
    test:EndTest(msg)
end)
task.delay(116,function() test:EndTest("TIMEOUT") end)
]=]
for _,m in ipairs({store.CourtView,store.PlantEffects}) do
    m.Source=m.Source:gsub("os%.clock%(%)","(script:GetAttribute('TestNow') or os.clock())")
end
store.CourtView.Source=store.CourtView.Source:gsub("return View%s*$",[=[
function View.capture(t,watch)
    local scene=watch and assert(spectators[99],"missing spectator") or active
    draw(scene,t)
    scene.testShake=shakeOffset(scene,t)
    return scene
end
return View
]=])
scripts.DuelClient.Source=[=[
local function run()
    local storage=game.ReplicatedStorage
    local C=require(storage.Combat)
    local book=require(storage.PlantBook)
    local view=require(storage.CourtView)
    require(storage.PlantModels).prepareCourt()
    local cast=require(storage.GardenCast)
    local gui=require(storage.GardenUI)
    local display=require(storage.DisplaySettings)
    local sounds={}
    local stamp
    local audio=require(storage.CourtAudio)
    local takes={"sunDraw","sunLatch","sunFire1","sunFire2","sunFire3","sunRush","sunFlight","sunBank1","sunBank2","sunBank3","sunHit1","sunHit2","sunHit3","sunBreach","sunSalvo","sunSeal"}
    local folder=Instance.new("Folder")
    folder.Parent=game:GetService("SoundService")
    local check={root=folder}
    local timeout=os.clock()+19
    for i,id in ipairs(takes) do
        while audio.source(id)=="加载中" and os.clock()<timeout do task.wait(.06) end
        assert(audio.source(id)=="本地","missing local sound "..id.." "..audio.source(id))
        audio.play(check,id,i*.4,0,1)
        local live=folder:FindFirstChild("Cue_"..id)
        assert(live and live.SoundId:find("PlantDuelV197/"..id..".wav",1,true) and live.IsPlaying,id)
    end
    check.seat=1
    -- Keep the diagnostic silent while probing real, nonzero channel gain.
    local bus=Instance.new("SoundGroup")
    bus.Volume=0
    bus.Parent=game:GetService("SoundService")
    local first=audio.flight(check,101,1,0,.88)
    local other=audio.flight(check,102,1,0,.97)
    first.SoundGroup,other.SoundGroup=bus,bus
    first.Volume,other.Volume=.13,.17
    assert(first and first.IsPlaying and first.Looped and other~=first,"flight startup")
    assert(audio.flight(check,101,2,.13,1.39)==first and first.PlaybackSpeed>1.38,"pitch lost")
    local endedAt=os.clock()
    audio.endFlights(check,2)
    assert(check.solarAir[101] and not check.solarAir[102],"unexpected active track")
    -- Debris is scheduled by frame. Check the fade and disposal separately.
    local frames,mute,removed=0,nil,nil
    repeat
        game:GetService("RunService").Heartbeat:Wait()
        frames=frames+1
        local dt=os.clock()-endedAt
        if other.Volume<.001 and not mute then mute=dt end
        if not other.Parent then removed=dt end
        assert(first.Parent and first.IsPlaying and math.abs(first.Volume-.13)<.001,"live shot lost at "..dt)
        if frames>=6 and dt>.09 then
            assert(mute or removed,"flight sustained gain "..other.Volume)
        end
    until (removed and os.clock()-endedAt>=.09) or os.clock()-endedAt>.65
    print("SOLAR release",mute,removed,frames,other.Volume,first.IsPlaying)
    assert(removed and not other.Parent,"flight retained after cleanup")
    audio.endFlights(check)
    check.seat=nil
    assert(not first.Parent and not next(check.solarAir) and not audio.flight(check,100,1,.1,1),"spectator cleanup")
    -- Recheck with a running render loop, separating first-load stalls
    -- from normal frame-scheduled TweenService and Debris callbacks.
    for pass=1,4 do
        for i=1,16 do game:GetService("RunService").Heartbeat:Wait() end
        check.seat=1
        local a=audio.flight(check,200,4,0,.97)
        local b=audio.flight(check,201,4,0,1.13)
        a.SoundGroup,b.SoundGroup=bus,bus
        audio.flight(check,200,5,.113,1.49)
        b.Volume=.19
        audio.endFlights(check,5)
        local start=os.clock()
        local silent,removed,frames=nil,nil,0
        repeat
            game:GetService("RunService").Heartbeat:Wait()
            frames=frames+1
            local dt=os.clock()-start
            if b.Volume<.001 and not silent then silent=dt end
            if not b.Parent then removed=dt end
            assert(a.Parent and a.IsPlaying and math.abs(a.Volume-.113)<.001)
        until removed or os.clock()-start>.7
        print("SOLAR warm",pass,silent,removed,frames,b.Volume)
        assert(removed and not b.Parent,"still attached")
        audio.endFlights(check)
        assert(not a.Parent and not next(check.solarAir))
    end
    bus:Destroy()
    folder:Destroy()
    return "PASS warm flight checks"
end
local ok,result=xpcall(run,debug.traceback)
game.ReplicatedStorage.SolarResult:FireServer(ok and result or "ERROR "..tostring(result))
]=]
local finished=false
local conn=game:GetService("LogService").MessageOut:Connect(function(msg)
    if msg:match("^SOLAR SERVER ") then finished=true end
end)
local answer=test:ExecutePlayModeAsync({})
print("SOLAR TEST",answer)
if not answer then
    local limit=os.clock()+80
    repeat task.wait(.4) until finished or os.clock()>limit
end
conn:Disconnect()
