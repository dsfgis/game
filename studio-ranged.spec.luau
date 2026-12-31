-- Ordinary practice match. Check a Pea player and a level 5 Husk bot using manual fire.
local test=game:GetService("StudioTestService")
local event=Instance.new("RemoteEvent")
event.Name="RangedReport"
event.Parent=game.ReplicatedStorage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.RangedReport.OnServerEvent:Once(function(_,report)
    print("RANGED SERVER",report)
    test:EndTest(report)
end)
task.delay(26,function() test:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[=[
local function runRanged()
    local function waitFor(ok,label)
        local start=os.clock()
        repeat
            Run.RenderStepped:Wait()
            if ok() then return end
        until os.clock()-start>8
        error(label.." "..tostring(state.phase))
    end
    waitFor(function()return state.phase=="choose" end,"practice shortcut")
    assert(state.practice and state.seat==1)
    emit("team",{quick=true,player="Pea",bot="Husk",level=5})
    waitFor(function()return state.phase=="launch" end,"quick pick")
    emit("launch",{heading=.45,manual=true})
    waitFor(function()return state.phase=="fight" and state.time>1 end,"manual combat")
    local stage=assert(workspace:FindFirstChild("DuelCourt_"..state.field.id))
    local function checkControls()
        assert(not steer.Visible and modeButton.Visible and not turnHold,"Pea controls")
        assert(not stage:FindFirstChild("TurnPreview",true) and not stage:FindFirstChild("MoveBearing",true))
        for _,b in ipairs(state.balls) do
            assert(b.turnCharges==nil and not b.turnReadyAt and not b.turnLock and not b.steerAt,b.kind)
        end
    end
    checkControls()
    local a,h=state.balls[1],state.balls[2]
    assert(a.manual and h.manual and a.fired==0 and h.kind=="Husk","manual mode missing")
    assert(math.abs(a.vx-Rules.speed*math.cos(.45))<.01,"launch heading lost")
    local key={KeyCode=Enum.KeyCode.W,UserInputType=Enum.UserInputType.Keyboard}
    beginInput(key,false)
    assert(not turnHold,"Pea keyboard turn")
    endInput(key)
    local finger={Position=Vector3.new(376,286,0),UserInputType=Enum.UserInputType.Touch}
    startTurn(finger)
    assert(not turnHold and not View.previewTurn(true),"Pea touch preview")
    emit("turn","reverse")
    beginInput(finger,false)
    endInput(finger)
    waitFor(function()return state.balls[1].fired==1 end,"tap attack")
    waitFor(function()return state.time>4.1 and state.balls[2].attack=="Husk" end,"bot firing while turns disabled")
    assert(state.balls[1].fired==1 and state.balls[2].series==1,"unexpected attack count")
    checkControls()
    toggleMode()
    waitFor(function()return not state.balls[1].manual and state.balls[1].fired>=2 end,"auto fire")
    emit("leave")
    waitFor(function()return state.phase=="garden" end,"leave")
    assert(not steer.Visible and not stage.Parent)
    return "PASS Pea launch, blocked keyboard, drag, reverse, tap and auto fire, level 5 Husk bot shot without steering"
end
local ok,report=pcall(runRanged)
report=ok and report or "CLIENT ERROR "..tostring(report)
print("RangedCheck",report)
Storage.RangedReport:FireServer(report)
]=]
local result=test:ExecutePlayModeAsync({audio=true})
print("RANGED RESULT",result)
if result==nil then task.wait(27) end
print("DONE")
