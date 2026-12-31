-- Exercise the launch button and desktop controls through the production handlers.
local test=game:GetService("StudioTestService")
local event=Instance.new("RemoteEvent")
event.Name="FeelReport"
event.Parent=game.ReplicatedStorage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.FeelReport.OnServerEvent:Once(function(_,report)
    print("FEEL SERVER",report)
    test:EndTest(report)
end)
task.delay(26,function() test:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
local source=client.Source:gsub("Input:GetMouseLocation%(%)","testPointer")
source=source:gsub("Input.MouseEnabled","true"):gsub("Input.KeyboardEnabled","true")
source=source:gsub("el.Activated:Connect%(callback%)","if title=='确认开球' then confirmLaunch=callback end el.Activated:Connect(callback)")
client.Source="local testPointer,confirmLaunch=Vector2.new(120,180),nil\n"..source.."\n"..[=[
local function runFeel()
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
    emit("choose","Double")
    waitFor(function()return state.phase=="launch" and confirmLaunch end,"missing launch button")
    confirmLaunch()
    waitFor(function()return state.phase=="fight" and state.time>1.25 end,"waiting for manual reload")
    local stage=assert(workspace:FindFirstChild("DuelCourt_"..state.field.id))
    local dial=root.ShotDial
    local me=state.balls[1]
    assert(me.manual and not me.lastElement and me.nextShot<state.time,"early automatic shot")
    assert(dial.Visible and modeButton.Visible and modeButton.Text:find("半自动"),"manual UI")
    assert(not stage:FindFirstChild("MoveBearing",true) and stage:FindFirstChild("Sight",true),"attack sight")
    assert(not steer.Visible and not me.turnCharges and not View.previewTurn(true),"ranged HUD")
    local keyW={KeyCode=Enum.KeyCode.W,UserInputType=Enum.UserInputType.Keyboard}
    beginInput(keyW,false)
    assert(not turnHold,"Double can turn")
    endInput(keyW)
    local button={UserInputType=Enum.UserInputType.MouseButton1}
    local function screen(x,y)
        local wx,wz=Rules.toWorld(state.field,x,y)
        local v=workspace.CurrentCamera:WorldToViewportPoint(Vector3.new(wx,state.field.y+2.21,wz))
        return Vector2.new(v.X,v.Y)
    end
    testPointer=screen(8,20)
    beginInput(button,false)
    local start=View.direction()
    testPointer=screen(215,140)
    endInput(button)
    local bearing=View.direction()
    assert(not mouseDown and math.cos(start-bearing)<.5,"last pointer direction lost")
    waitFor(function()
        local b=state.balls[1]
        return b.lastElement and not b.second and not b.pressed and math.abs(b.aim-bearing)<.001
    end,"manual click did not complete both shots")
    local nextTime=state.balls[1].nextShot
    waitFor(function()return state.time>=nextTime+.18 end,"second reload")
    assert(state.balls[1].nextShot==nextTime and not state.balls[1].second,"extra pair on release")
    beginInput(button,false)
    waitFor(function()return state.balls[1].pressed and state.balls[1].nextShot>=nextTime+2 end,"held for two pairs")
    cancelInput()
    waitFor(function()return not state.balls[1].pressed end,"cancel stuck")
    local key={KeyCode=Enum.KeyCode.R,UserInputType=Enum.UserInputType.Keyboard}
    beginInput(key,false)
    waitFor(function()return not state.balls[1].manual and not dial.Visible end,"R to automatic")
    beginInput(key,false)
    waitFor(function()return state.balls[1].manual and dial.Visible end,"R to manual")
    emit("leave")
    waitFor(function()return state.phase=="garden" end,"leave")
    assert(not steer.Visible and not stage.Parent)
    return "PASS desktop launch, manual ready, sight without turn controls, fast release aim, tap pair, hold, cancel, R both ways, cleanup"
end
local ok,report=pcall(runFeel)
report=ok and report or "CLIENT ERROR "..tostring(report)
print("FeelCheck",report)
Storage.FeelReport:FireServer(report)
]=]
local result=test:ExecutePlayModeAsync({audio=true})
print("FEEL RESULT",result)
if result==nil then task.wait(27) end
print("DONE")
