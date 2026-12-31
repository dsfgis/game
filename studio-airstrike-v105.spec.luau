-- Studio Play copy only. The normal V105 practice join, input handlers,
-- remote validation, projectile simulation and camera renderer all run.
local test=game:GetService("StudioTestService")
local storage=game:GetService("ReplicatedStorage")
local probe=Instance.new("RemoteEvent")
probe.Name="AirstrikeCheck"
probe.Parent=storage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.AirstrikeCheck.OnServerEvent:Once(function(_,value)
    print("AIR SERVER",value)
    test:EndTest(value)
end)
task.delay(55,function() test:EndTest("TIMEOUT") end)
]=]
storage.CourtView.Source=storage.CourtView.Source:gsub("return View%s*$",[=[
function View.inspectImpact()
    return active and active.shake,active and active.icePulse,active and active.blastPulse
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
    emit("choose","Double")
    untilReady(function() return state.phase=="launch" end,"choose")
    emit("launch",{heading=math.pi/2,manual=true})
    untilReady(function() return state.phase=="fight" and dronePanel.open.Visible end,"launch")
    adjustFeedback(2,0)
    local function key(code)
        beginInput({KeyCode=code,UserInputType=Enum.UserInputType.Keyboard},false)
    end
    key(Enum.KeyCode.E)
    untilReady(function() return dronePanel.slots[1].button.Visible end,"open")
    local stage=assert(workspace:FindFirstChild("DuelCourt_"..state.field.id))
    local audio=require(Storage:WaitForChild("CourtAudio"))
    local heard={droneIce=0,droneBlast=0}
    local position={droneIce=0,droneBlast=0}
    local cues={droneIce=1.03,droneBlast=1.74}
    local function listen()
        for id,duration in pairs(cues) do
            local sound=stage:FindFirstChild("Cue_"..id)
            if sound then
                assert(audio.source(id)=="本地" and sound.SoundId=="rbxasset://sounds/PlantDuelV105/"..id..".wav")
                assert(math.abs(sound.TimeLength-duration)<.015 and sound.PlaybackSpeed==1)
                heard[id]=math.max(heard[id],sound.PlaybackLoudness)
                position[id]=math.max(position[id],sound.TimePosition)
            end
        end
    end
    local pin,thawed,scorch
    local function inspect()
        listen()
        local b=state.balls[3-state.seat]
        if b.sealUntil then
            assert(b.vx==0 and b.vy==0 and b.sealUntil==b.stunUntil,"lost server movement lock")
            assert(stage:FindFirstChild("AbsoluteFreeze",true) and stage:FindFirstChild("FreezeClock",true))
            assert(stage:FindFirstChild("FrostPrint",true))
            if not pin then
                for _,e in ipairs(state.events) do
                    if e.kind=="hit" and e.drop and e.direct and e.drone=="ice" then
                        assert(math.abs(e.t+1-b.sealUntil)<.00001,"wrong deadline")
                        pin={x=b.x,y=b.y,expires=b.sealUntil}
                    end
                end
            elseif b.sealUntil==pin.expires then
                assert(b.x==pin.x and b.y==pin.y,"position drift during freeze")
            end
        elseif pin and not thawed then
            assert(state.time+1e-6>=pin.expires,"early thaw")
            assert(b.vx*b.vx+b.vy*b.vy>0,"no velocity restored")
            thawed=true
        end
        if stage:FindFirstChild("ScorchPrint",true) then scorch=true end
    end
    local function fire(id,code)
        local seen,launched,landed,shake=false,false,false,false
        for attempt=1,2 do
            if attempt==2 then
                untilReady(function()
                    inspect()
                    return Rules.canDrone(state.balls[state.seat],id,state.time)
                end,"cooldown "..id)
            end
            key(code)
            local start=os.clock()
            repeat
                Run.RenderStepped:Wait()
                inspect()
                local d=state.balls[state.seat].drones
                if d and d[id]<3-attempt and not seen then
                    seen=true
                    local slot=dronePanel.slots[id=="ice" and 2 or 3]
                    assert(d.readyAt[id]>state.time and slot.hint.Text:find("冷却"))
                    key(code)
                    emit("drone",id)
                end
                if seen and attempt==1 then assert(d[id]==1,"cooldown consumed ammo") end
                if stage:FindFirstChild("Airstrike_"..id,true) then launched=true end
                if stage:FindFirstChild("Strike_"..id,true) then landed=true end
                local offset,frost,blast=View.inspectImpact()
                if offset and offset.Magnitude>.035 and ((id=="ice" and frost) or (id=="blast" and blast)) then shake=true end
            until (seen and launched and landed and shake and (id~="ice" or pin)) or os.clock()-start>2.65
            if seen and launched and landed and shake and (id~="ice" or pin) then return end
        end
        error(id.." ammo "..tostring(seen).." launch "..tostring(launched).." impact "..tostring(landed).." shake "..tostring(shake))
    end
    fire("ice",Enum.KeyCode.X)
    fire("blast",Enum.KeyCode.C)
    untilReady(function()
        inspect()
        return pin and thawed and scorch and position.droneIce>.08 and position.droneBlast>.2
    end,"lock, thaw, crater or sampled audio")
    for id in pairs(cues) do
        print("IMPACT105",id,position[id],heard[id])
        assert(heard[id]>0,"silent "..id)
    end
    key(Enum.KeyCode.Z)
    untilReady(function() return state.balls[state.seat].drones.flightUntil end,"flight")
    local d=state.balls[state.seat].drones
    assert(math.abs(d.readyAt.flight-d.flightUntil-3)<.001)
    assert(dronePanel.slots[1].hint.Text:find("冷却"))
    untilReady(function() return not state.balls[state.seat].drones.flightUntil end,"flight expiry")
    emit("drone","flight")
    task.wait(.24)
    assert(state.balls[state.seat].drones.flight==1 and not state.balls[state.seat].drones.flightUntil)
    adjustFeedback(0,0)
    Run.RenderStepped:Wait()
    local offset,frost,blast=View.inspectImpact()
    assert(not offset and not frost and not blast,"shake off")
    emit("leave")
    untilReady(function() return not stage.Parent end,"court cleanup")
    return "PASS live E/Z/X/C, three server cooldowns, two audible V105 WAVs, 1 s freeze, thaw, both ground marks, camera on/off and exit"
end
local ok,msg=pcall(check)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("AirstrikeCheck",msg)
Storage.AirstrikeCheck:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("AIRSTRIKE RESULT",result)
if result==nil then task.wait(57) end
print("DONE")
