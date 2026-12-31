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
-- Only in this unsaved test. Check the built-in thuds as a separate client
-- with local files unavailable. No Studio settings or published assets change.
local backup=store.CourtAudio:Clone()
backup.Name="CheckMissingBank"
backup.Source=backup.Source:gsub('local studio=[^\n]+','local studio=false',1):gsub(
    'for id in pairs%(levels%) do task%.spawn%(preload,id%) end',
    'for id,cue in pairs(solarBank) do if cue~=true and cue[1]=="action_jump_land" then task.spawn(preload,id) end end',1)
backup.Parent=store
Instance.new("RemoteEvent",store).Name="SolarResult"
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.SolarResult.OnServerEvent:Once(function(_,msg)
    print("SOLAR SERVER",msg)
    test:EndTest(msg)
end)
task.delay(164,function() test:EndTest("TIMEOUT") end)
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
store.PlantShow.Source=store.PlantShow.Source:gsub("workspace:GetServerTimeNow%(%)","(script:GetAttribute('ShowClock') or workspace:GetServerTimeNow())")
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
    local engulfCalls=0
    local stamp
    local audio=require(storage.CourtAudio)
    local takes={"sunDraw","sunLatch","sunFire1","sunFire2","sunFire3","sunRush","sunFlight","sunBank1","sunBank2","sunBank3","sunHit1","sunHit2","sunHit3","sunBreach","sunSalvo","sunSeal","sunSpring1","sunSpring2","sunSpring3","sunStep","sunHold","sunPyre","sunGraze","sunGuard"}
    local folder=Instance.new("Folder")
    folder.Parent=game:GetService("SoundService")
    local check={root=folder}
    local timeout=os.clock()+19
    for i,id in ipairs(takes) do
        while audio.source(id)=="加载中" and os.clock()<timeout do task.wait(.06) end
        assert(audio.source(id)=="本地","missing local sound "..id.." "..audio.source(id))
        audio.play(check,id,i*.4,0,1)
        local live=folder:FindFirstChild("Cue_"..id)
        assert(live and live.SoundId:find("PlantDuelV204/"..id..".wav",1,true) and live.IsPlaying,id)
    end
    check.seat=1
    local pair={root=folder,seat=1}
    local graze=audio.play(pair,"sunGraze",20,0,1,"solarBrush")
    local guard=audio.play(pair,"sunGuard",20.004,0,1,"solarGuard")
    local solid=audio.play(pair,"sunHit3",20.011,0,1,"solarImpact")
    assert(graze and guard and solid and solid.IsPlaying and not audio.play(pair,"sunHit3",20.014,0,1,"solarImpact"))
    print("SOLAR direct hit preserved after brush and guard, duplicate suppressed")
    -- Keep the diagnostic silent while probing real, nonzero channel gain.
    local bus=Instance.new("SoundGroup")
    bus.Volume=0
    bus.Parent=game:GetService("SoundService")
    local compat=require(storage.CheckMissingBank)
    timeout=os.clock()+12
    local n=0
    for i,id in ipairs(takes) do
        if i>=23 or (i>=3 and i<=16 and i~=6 and i~=7) then
            while compat.source(id)=="加载中" and os.clock()<timeout do task.wait(.03) end
            assert(compat.source(id)=="兼容","missing fallback "..id)
            local cue=compat.play({root=folder},id,i*.4,0,1)
            assert(cue and cue.IsPlaying and cue.SoundId=="rbxasset://sounds/action_jump_land.mp3",id)
            n=n+1
        end
    end
    assert(n==14)
    print("SOLAR local clips 24, fallback impacts",n)
    for i,lead in ipairs({.024,.032,.039}) do
        local clip=audio.play({root=folder},"sunSpring"..i,0,0,1,"solarRelease"..i,lead-.010)
        assert(clip and clip.IsPlaying and math.abs(clip.TimePosition-(lead-.010))<.004,"untrimmed release "..i.." "..tostring(clip and clip.TimePosition))
        audio.endSpring(clip,.004,.010)
        assert(not clip.IsPlaying,"deferred release escaped cancellation")
    end
    print("SOLAR 3 short-rail seeks and immediate cancellations passed")
    for id,seconds in pairs({sunSpring3=.206,sunHit3=.567}) do
        local cue=audio.play({root=folder},id,45,0,1,"retest"..id)
        assert(cue and cue.IsPlaying,"missing "..id)
        cue.SoundGroup=bus
        local limit=os.clock()+2
        while cue.TimePosition==0 and os.clock()<limit do task.wait() end
        assert(cue.TimePosition>0 and math.abs(cue.TimeLength-seconds)<.005, id.." bad length or playhead")
        print("SOLAR final WAV",id,cue.TimeLength,cue.TimePosition)
    end
    return "PASS final 24 local cues, 14 fallbacks, short walls, Spring3 and Hit3 playing"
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
    local limit=os.clock()+186
    repeat task.wait(.4) until finished or os.clock()>limit
end
conn:Disconnect()
