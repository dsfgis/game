-- Loaded only by the local Studio test runner. Pin the training positions so
-- this exercises real input, snapshots, contact and release on every run.
local test=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent",game.ReplicatedStorage)
probe.Name="SpiralCheck"
local server=game.ServerScriptService.Duel
local source,n=server.Source:gsub("Combat%.step%(b,1/60%)",[=[
if b.time==0 then
    local a,z=table.unpack(b.balls)
    a.x,a.y,z.x,z.y=40,80,215.75,80
    a.vx,a.vy,z.vx,z.vy=0,0,0,0
end
Combat.step(b,1/60)
]=])
assert(n==1)
server.Source=source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.SpiralCheck.OnServerEvent:Once(function(_,msg)
    print("SPIRAL MATCH SERVER",msg)
    test:EndTest(msg)
end)
task.delay(46,function() test:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[=[
local function check()
    local function waitFor(f)
        local start=os.clock()
        while not f() do
            if os.clock()-start>11 then error("timeout "..state.phase) end
            Run.Heartbeat:Wait()
        end
    end
    waitFor(function() return state.phase=="choose" end)
    emit("choose","Husk")
    waitFor(function() return state.phase=="launch" end)
    emit("launch",{heading=0,manual=true})
    waitFor(function() return state.phase=="fight" and spiralPanel.button.Visible end)
    local stage=assert(workspace:FindFirstChild("DuelCourt_"..state.field.id))
    local cast,held,slow,done=0,false,false,false
    local top,drawn,mid=0,false,false
    local at,span,heard,peak= nil,nil,false,0
    local press=function()
        beginInput({KeyCode=Enum.KeyCode.E,UserInputType=Enum.UserInputType.Keyboard},false)
    end
    press()
    waitFor(function()
        local a,z=table.unpack(state.balls)
        if a.drillUsed and not done then
            done=true
            assert(not spiralPanel.button.AutoButtonColor)
            press()
            emit("special",0)
        end
        if z.drawIn and z.x<215 then drawn=true end
        if a.drill and z.x<121 then mid=true end
        if z.drillSlow then slow=true end
        if z.drillHeld then
            held=true at=a.drill.at
            local drive=stage:FindFirstChild("Cue_drillRotor")
            local soil=stage:FindFirstChild("Cue_drillGrind")
            local wind=stage:FindFirstChild("Cue_drillWind")
            if drive and soil and wind and wind.IsPlaying and drive.IsPlaying and soil.IsPlaying then
                assert(wind.SoundId:find("PlantDuelV120",1,true),"wind fallback")
                assert(drive.SoundId:find("PlantDuelV119",1,true) and soil.SoundId:find("PlantDuelV119",1,true),"fallback")
                heard=true
                peak=math.max(peak,drive.PlaybackSpeed)
            end
        end
        for _,e in ipairs(state.events or {}) do
            if e.id>top then
                top=e.id
                if e.fx=="Drill" and e.kind=="bloom" then cast+=1 end
                if e.fx=="DrillCrash" then
                    assert(e.amount==110 and e.direct)
                    span=e.t-at
                    assert(span>=2.8-1e-6 and span<=3.2+1e-6)
                    print("PRESSURE120",span)
                end
            end
        end
        return span and state.time>at+span+.28
    end)
    print("SPIRALMATCH",cast,held,slow,done,drawn,mid)
    print("MOTORS120",heard,peak)
    assert(heard and peak>1 and not stage:FindFirstChild("Cue_drillRotor") and not stage:FindFirstChild("Cue_drillGrind") and not stage:FindFirstChild("Cue_drillWind"),"spin playback and cleanup")
    assert(cast==1 and held and slow and done and drawn and mid)
    assert(not state.balls[2].drillHeld and stage:FindFirstChild("CrushDent",true))
    emit("leave")
    waitFor(function() return not stage.Parent end)
    return "PASS E, wind with cleanup, timed push, wall to mid, duplicate rejection, snapshots, pressure, wall damage, scar and exit"
end
local ok,msg=pcall(check)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SpiralMatch",msg)
Storage.SpiralCheck:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("V120 MATCH RESULT",result)
if result==nil then task.wait(48) end
print("DONE")
