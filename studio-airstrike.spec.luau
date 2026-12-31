-- Studio Play copy only. The normal V103 practice join, input handlers,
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
    local function fire(id,code)
        local seen,launched,landed,shake=false,false,false,false
        for attempt=1,2 do
            key(code)
            local start=os.clock()
            repeat
                Run.RenderStepped:Wait()
                local d=state.balls[state.seat].drones
                if d and d[id]<3-attempt then seen=true end
                if stage:FindFirstChild("Airstrike_"..id,true) then launched=true end
                if stage:FindFirstChild("Strike_"..id,true) then landed=true end
                local offset,frost,blast=View.inspectImpact()
                if offset and offset.Magnitude>.035 and ((id=="ice" and frost) or (id=="blast" and blast)) then shake=true end
            until (seen and launched and landed and shake) or os.clock()-start>2.65
            if seen and launched and landed and shake then return end
        end
        error(id.." ammo "..tostring(seen).." launch "..tostring(launched).." impact "..tostring(landed).." shake "..tostring(shake))
    end
    fire("ice",Enum.KeyCode.X)
    fire("blast",Enum.KeyCode.C)
    adjustFeedback(0,0)
    Run.RenderStepped:Wait()
    local offset,frost,blast=View.inspectImpact()
    assert(not offset and not frost and not blast,"shake off")
    emit("leave")
    untilReady(function() return not stage.Parent end,"court cleanup")
    return "PASS live practice E/X/C, two server launches, both impacts, camera on/off and exit"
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
