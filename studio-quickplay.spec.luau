-- Check a normal random practice match. No fixed movement or firing schedule.
local test=game:GetService("StudioTestService")
local event=Instance.new("RemoteEvent")
event.Name="QuickReport"
event.Parent=game.ReplicatedStorage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.QuickReport.OnServerEvent:Once(function(_,report)
    print("QUICK SERVER",report)
    test:EndTest(report)
end)
task.delay(26,function() test:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[=[
local function runQuick()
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
    local count=0
    for _,p in ipairs(root.GardenDeck:GetChildren()) do
        if p:IsA("TextButton") and p.Name:sub(1,5)=="Seed_" then
            assert(p:FindFirstChildWhichIsA("ViewportFrame"),"card viewport")
            count+=1
        end
    end
    assert(count==6 and status.Visible and not steer.Visible and not root.GardenCounter.Visible,"picker changed")
    assert(not life[1].plaque.Visible and not clockPanel.Visible,"battle panel in picker")
    emit("team",{quick=true,player="Melon",bot="Pea",level=3})
    waitFor(function()return state.phase=="launch" end,"plant choice")
    emit("launch",{heading=.45,manual=true})
    waitFor(function()return state.phase=="fight" and state.time>.31 end,"kick-off")
    local stage=assert(workspace:FindFirstChild("DuelCourt_"..state.field.id))
    assert(not steer.Visible and stage:FindFirstChild("MelonAim",true))
    assert(life[1].icon.AbsoluteSize.X>10 and root.GardenCounter.Visible and life[1].hp.Text=="1008 / 1008","health HUD")
    assert(not stage:FindFirstChild("MoveBearing",true) and not View.previewTurn(true),"unexpected movement preview")
    print("CARD CHECK PASS six plant viewports, no combat controls on picker")
    waitFor(function()return state.time>1.64 end,"wait to fire")
    assert(state.balls[1].manual and not state.balls[1].thrownAt and #state.melons==0 and modeButton.Visible,"unrequested shot")
    local x,y=124,state.balls[2].y<80 and 131 or 29
    assert(math.abs(y-state.balls[2].y)>=51,"outside aim assist")
    local wx,wz=Rules.toWorld(state.field,x,y)
    local pos=workspace.CurrentCamera:WorldToViewportPoint(Vector3.new(wx,state.field.y,wz))
    local finger={Position=pos,UserInputType=Enum.UserInputType.Touch}
    beginInput(finger,false)
    endInput(finger)
    local switch={Position=Vector3.new(400,300,0),UserInputType=Enum.UserInputType.Touch}
    startTurn(switch)
    endInput(switch)
    assert(not turnHold and not stage:FindFirstChild("TurnPreview",true),"unexpected touch turn")
    emit("turn","reverse")
    waitFor(function()return #state.melons>0 end,"manual throw")
    for _,b in ipairs(state.balls) do
        assert(b.turnCharges==nil and not b.turnReadyAt and not b.steerAt,"steering stock or AI turn")
    end
    local a=state.balls[1]
    assert(math.abs(math.sqrt(a.vx*a.vx+a.vy*a.vy)-Rules.speed*.9)<.01)
    local landed=false
    waitFor(function()
        for _,shot in ipairs(state.melons) do
            if shot.owner==1 and (shot.fruit=="whole" or shot.index==2)
                and math.abs(shot.tx-x)<.15 and math.abs(shot.ty-y)<.15 then landed=true end
        end
        return landed
    end,"real attack off target")
    beginInput({KeyCode=Enum.KeyCode.R,UserInputType=Enum.UserInputType.Keyboard},false)
    waitFor(function()return not state.balls[1].manual and modeButton.Text:find("自动攻击") end,"toggle auto")
    emit("leave")
    waitFor(function()return state.phase=="garden" end,"leave")
    assert(not steer.Visible and not stage.Parent)
    return "PASS normal plant picker, manual hold, tap to fire, R to auto, Melon and bot Pea cannot steer, return to garden"
end
local ok,report=pcall(runQuick)
report=ok and report or "CLIENT ERROR "..tostring(report)
print("QuickCheck",report)
Storage.QuickReport:FireServer(report)
]=]
local result=test:ExecutePlayModeAsync({audio=true})
print("QUICK RESULT",result)
if result==nil then task.wait(27) end
print("DONE")
