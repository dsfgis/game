-- Studio Play copy only. The normal V107 practice join, input handlers,
-- remote validation, projectile simulation and camera renderer all run.
local test=game:GetService("StudioTestService")
local storage=game:GetService("ReplicatedStorage")
local probe=Instance.new("RemoteEvent")
probe.Name="RainMatchCheck"
probe.Parent=storage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.RainMatchCheck.OnServerEvent:Once(function(_,value)
    print("RAINMATCH SERVER",value)
    test:EndTest(value)
end)
task.delay(55,function() test:EndTest("TIMEOUT") end)
]=]
storage.CourtView.Source=storage.CourtView.Source:gsub("return View%s*$",[=[
function View.inspectImpact()
    return active and active.shake,active and active.punch
end
return View
]=])
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[=[
local function check()
    local function untilReady(predicate,description)
        local start=os.clock()
        while not predicate() do
            if os.clock()-start>15 then error(description.." in "..tostring(state.phase)) end
            Run.Heartbeat:Wait()
        end
    end
    untilReady(function() return state.phase=="choose" end,"join")
    emit("choose","Melon")
    untilReady(function() return state.phase=="launch" end,"choose")
    emit("launch",{heading=math.pi/2,manual=true})
    untilReady(function() return state.phase=="fight" and rainPanel.button.Visible end,"launch")
    adjustFeedback(2,0)
    local function key(code)
        beginInput({KeyCode=code,UserInputType=Enum.UserInputType.Keyboard},false)
    end
    key(Enum.KeyCode.E)
    local stage=assert(workspace:FindFirstChild("DuelCourt_"..state.field.id))
    local seen,heard={},{}
    local last,cast,count=0,0,0
    local peak=0
    local function inspect()
        assert(state.phase=="fight","fight ended before rain")
        local b=state.balls[state.seat]
        if b.rainUsed and not seen.active then
            seen.active=true
            assert(not rainPanel.button.AutoButtonColor and b.manual and not b.holding)
            key(Enum.KeyCode.E)
            emit("special",0)
        end
        if b.rain and b.rain.landed==10 then seen.pause=true end
        for _,event in ipairs(state.events) do
            if event.id>last then
                last=event.id
                if event.seat==state.seat then
                    if event.kind=="rain" then cast=cast+1 end
                    if event.kind=="splat" and event.wave then
                        count=count+1
                        assert(event.index==count,"repeated or missing landing")
                    end
                end
            end
        end
        for _,name in ipairs({"RainMeteor","KingMelon","Comet","ImpactRing","Crack1","EarthRim","CrushedRind","JuiceCrown","KingGold","JuiceFootprint","RindShard1"}) do
            if not seen[name] and stage:FindFirstChild(name,true) then seen[name]=true end
        end
        local offset,p=View.inspectImpact()
        if p and offset then peak=math.max(peak,offset.Magnitude) end
        for _,id in ipairs({"melonSmash","wallNut","droneBlast"}) do
            local cue=stage:FindFirstChild("Cue_"..id)
            if cue then heard[id]=math.max(heard[id] or 0,cue.PlaybackLoudness) end
        end
        return b.rainUsed and not b.rain and not b.inJuice and count>=11 and (heard.droneBlast or 0)>0
    end
    untilReady(inspect,"eleven impacts and king sound, current count "..count)
    assert(cast==1 and count==11 and seen.pause)
    for _,name in ipairs({"RainMeteor","KingMelon","Comet","ImpactRing","Crack1","EarthRim","CrushedRind","JuiceCrown","KingGold","JuiceFootprint","RindShard1"}) do
        assert(seen[name],"missing "..name)
    end
    assert((heard.melonSmash or 0)>0 and peak>.055,"missing melon hit or recoil")
    print("RAINMATCH107",cast,count,peak,heard.melonSmash,heard.wallNut,heard.droneBlast)
    adjustFeedback(0,0)
    Run.RenderStepped:Wait()
    emit("special",0)
    task.wait(.25)
    assert(not state.balls[state.seat].rain and not View.inspectImpact())
    emit("leave")
    untilReady(function() return not stage.Parent end,"court cleanup")
    return "PASS live E, server one-use guard, 11 impacts, juice, cracks, camera, sound and exit"
end
local ok,msg=pcall(check)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("RainMatchCheck",msg)
Storage.RainMatchCheck:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("RAINMATCH RESULT",result)
if result==nil then task.wait(57) end
print("DONE")
