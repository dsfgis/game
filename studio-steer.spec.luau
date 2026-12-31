-- Run only with Studio --task RunScript. Two local players use the actual match channel.
local test=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent")
probe.Name="DualProbe"
probe.Parent=game.ReplicatedStorage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[=[
local probe=Storage.DualProbe
local service=game:GetService("StudioTestService")
local reports={}
local tapRead={}
local original=Combat.new
Combat.new=function(choices,headings)
    local s=original(choices,headings)
    local a,b=s.balls[1],s.balls[2]
    a.x,b.x,a.vx,b.vx,a.vy,b.vy=59,163,9,-8,0,0
    a.nextShot,b.nextShot=math.huge,math.huge
    if a.kind=="Melon" then a.nextShot,a.load,a.vx,b.vx=3.2,"whole",5,-4 end
    return s
end
local step=Combat.step
Combat.step=function(s,dt)
    local a,b=s.balls[1],s.balls[2]
    if s.time>8.4 and a.kind=="Melon" then b.hp=0 end
    step(s,dt)
    if a.kind=="Melon" and s.time>3.23 and s.time<4.3 then a.load="slice" end
end
probe.OnServerEvent:Connect(function(p,key,data)
    if key=="seat" and not membership[p] and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
        outdoors[p]=true
        local c=courts[1]
        p.Character:PivotTo(CFrame.new(c.pad.Position+Vector3.new(0,4,0)))
        join(c,p,false)
    elseif key=="tapRead" then
        tapRead[p]=true
        local players=courts[1].players
        if tapRead[players[1]] and tapRead[players[2]] then probe:FireAllClients("resume") end
    elseif key=="report" then
        print("DUAL CLIENT",p.Name,data)
        if not string.find(data,"^PASS") then service:EndTest(data) return end
        reports[p]=data
        if #courts[1].players==2 and reports[courts[1].players[1]] and reports[courts[1].players[2]] then
            print("DUALSERVER PASS no ranged steering, manual targets, close-range steering and replay")
            service:EndTest("PASS "..reports[courts[1].players[1]].." / "..reports[courts[1].players[2]])
        end
    end
end)
task.delay(52,function() service:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
-- Synthetic pointer locations enter the production input handlers. No desktop
-- cursor motion or virtual input permissions are needed.
local source=client.Source:gsub("Input:GetMouseLocation%(%)","testMouse")
client.Source="local testMouse=Vector2.new(200,200)\n"..source.."\n"..[[
local probe=Storage:WaitForChild("DualProbe")
local function runDual()
    local function untilPhase(phase)
        local start=os.clock()
        while state.phase~=phase do
            assert(os.clock()-start<14,"await "..phase.." stuck in "..tostring(state.phase))
            if phase=="choose" and not state.seat then probe:FireServer("seat") end
            task.wait(.14)
        end
    end
    untilPhase("choose")
    local seat=state.seat
    local first=seat==1
    local generation=state.generation
    if not first then
        displayMenu.open()
        displayMenu.select("reduce",2)
        displayMenu.select("effects",1)
        displayMenu.select("mode",1)
        displayMenu.close()
    end
    emit("choose",first and "Melon" or "Double")
    untilPhase("intro")
    local at=assert(state.showAt)
    assert(not state.canSkip)
    untilPhase("launch")
    assert(workspace:GetServerTimeNow()-at>=1.52,"early launch")
    task.wait(.36)
    emit("launch",first and 0 or math.pi)
    untilPhase("fight")
    local stage=workspace:WaitForChild("DuelCourt_"..state.field.id,4)
    local function check(fn,label,seconds)
        local start=os.clock()
        repeat
            Run.RenderStepped:Wait()
            if fn() then return end
        until os.clock()-start>(seconds or 3)
        error(label.." at "..tostring(state.time).." "..tostring(state.phase))
    end
    local function screen(x,y)
        local wx,wz=Rules.toWorld(state.field,x,y)
        local v=workspace.CurrentCamera:WorldToViewportPoint(Vector3.new(wx,state.field.y,wz))
        return Vector3.new(v.X,v.Y,0)
    end
    local function near(x,y) return math.abs(x-y)<.06 end
    local function at(field,x,y)
        local zone=stage:FindFirstChild(field,true)
        if not zone then return false end
        local gx,gy=Rules.fromWorld(state.field,zone.Position.X,zone.Position.Z)
        return near(gx,x) and near(gy,y)
    end
    local function finger(x,y)
        return {UserInputType=Enum.UserInputType.Touch,Position=Vector3.new(x,y,0)}
    end
    local function key(code)
        return {KeyCode=code,UserInputType=Enum.UserInputType.Keyboard,Position=Vector3.zero}
    end
    check(function() return state.time>.38 end,"start")
    local function assertRanged()
        assert(not steer.Visible and not bowl.Visible and not flip.Visible and modeButton.Visible)
        assert(not stage:FindFirstChild("MoveBearing",true) and not stage:FindFirstChild("TurnPreview",true))
        assert(not turnHold and not View.previewTurn(true))
        for i,b in ipairs(state.balls) do
            assert(b.turnCharges==nil and not b.turnReadyAt and not b.turnLock and not Rules.canTurn(b,state.time))
            assert(near(b.vx,i==1 and 5 or -4) and near(b.vy,0),"server allowed ranged steering "..b.kind)
        end
    end
    assertRanged()
    emit("turn","reverse")
    emit("turn",math.pi/2)
    if first then
        local aimFinger=finger(1,1)
        aimFinger.Position=screen(105,92)
        beginInput(aimFinger,false)
        check(function() return at("Mark0",105,92) end,"first touch does not match projection")
        local splash,core=stage:FindFirstChild("Splash0",true),stage:FindFirstChild("Core0",true)
        assert(near(splash.Size.X,2*Rules.melon.whole.radius*state.field.scale) and near(core.Size.X,30*state.field.scale),"wrong footprint")
        aimFinger.Position=screen(116,89)
        moveAim(aimFinger)
        local cancel=finger(640,520)
        startTurn(cancel)
        cancel.Position=Vector3.new(512,520,0)
        moveAim(cancel)
        cancel.UserInputState=Enum.UserInputState.Cancel
        endInput(cancel)
        assert(not turnHold and not stage:FindFirstChild("TurnPreview",true) and not state.balls[1].turnReadyAt)
        local stick=finger(640,520)
        startTurn(stick)
        stick.Position=Vector3.new(640,387,0)
        moveAim(stick)
        endInput(finger(120,200))
        check(function() return at("Mark0",116,89) end,"target drifted with thrower")
        endInput(stick)
        assert(touch==aimFinger and not turnHold,"second touch disturbed aim")
        assertRanged()
        endInput(aimFinger)
        check(function() local b=state.balls[1] return not b.holding and b.targetX and near(b.targetX,116) end,"queued touch")
    else
        assert(not stage:FindFirstChild("MelonAim",true),"opponent can see aim")
        assert(not steer.Visible,"unexpected keyboard hint")
        local mouse={UserInputType=Enum.UserInputType.MouseButton1}
        local m=screen(41,68)
        testMouse=Vector2.new(m.X,m.Y)
        beginInput(mouse,false)
        local e=key(Enum.KeyCode.E)
        beginInput(e,false)
        assert(not turnHold and not bowlHold,"E still takes over aim")
        endInput(e)
        local down=key(Enum.KeyCode.S)
        beginInput(down,false)
        assert(mouseDown and not turnHold and not stage:FindFirstChild("TurnPreview",true),"keyboard captured mouse")
        m=screen(47,33)
        testMouse=Vector2.new(m.X,m.Y)
        moveAim({UserInputType=Enum.UserInputType.MouseMovement})
        check(function()
            local b=state.balls[seat]
            return not b.turnReadyAt and near(b.vy,0) and near(b.vx,-4) and math.sin(b.aim)<-.15
        end,"S changed Double velocity or interrupted aim")
        endInput(down)
        assert(mouseDown and not turnHold and math.cos(View.direction())<-.75,"S release cancelled aim")
        endInput(mouse)
        print("WASD DOUBLE PASS S ignored while mouse aims up-left")
    end
    check(function()return state.time>2 end,"server turn rejection")
    assertRanged()
    check(function()
        for _,s in ipairs(state.melons) do
            if s.fruit=="whole" then return near(s.tx,116) and near(s.ty,89) end
        end
    end,"manual throw missed target")
    -- Each client must see the first tap clear before either can send a
    -- fresh pointer position over the shared server snapshot.
    assert(not state.balls[1].targetX,"tap did not expire, seat "..seat.." x="..tostring(state.balls[1].targetX))
    local ready=false
    probe.OnClientEvent:Once(function(key) ready=key=="resume" end)
    probe:FireServer("tapRead")
    check(function()return ready end,"both clients read cleared tap")
    if first then
        local mouse={UserInputType=Enum.UserInputType.MouseButton1}
        local p=screen(87,94)
        testMouse=Vector2.new(p.X,p.Y)
        beginInput(mouse,false)
        check(function() return at("Mark0",87,94) end,"mouse down")
        p=screen(112,103)
        testMouse=Vector2.new(p.X,p.Y)
        moveAim({UserInputType=Enum.UserInputType.MouseMovement})
        check(function() return at("Mark0",112,103) and stage:FindFirstChild("Mark1",true).Transparency<.2 end,"mouse moved")
        endInput(mouse)
    end
    check(function()
        for _,shot in ipairs(state.melons) do
            if shot.fruit=="slice" and shot.index==2 then return near(shot.tx,112) and near(shot.ty,103) end
        end
    end,"slice center or burst changed")
    assertRanged()
    print("RANGED PASS",state.balls[seat].kind,"denied drag, reverse, remote turn, normal attack aim")
    untilPhase("result")
    check(function() return actions.Visible and note.Visible end,"victory",6)
    assert(not steer.Visible and not stage:FindFirstChild("TurnPreview",true))
    emit("again")
    untilPhase("choose")
    assert(state.generation~=generation and not stage.Parent)
    emit("choose",first and "Torch" or "Nut")
    untilPhase("launch")
    emit("launch",first and 0 or math.pi)
    untilPhase("fight")
    stage=workspace:WaitForChild("DuelCourt_"..state.field.id,4)
    check(function()return state.time>.35 end,"new bout")
    assert(not state.balls[1].turnReadyAt and not state.balls[2].turnReadyAt)
    if first then
        assert(steer.Visible and modeButton.Visible and stage:FindFirstChild("MoveBearing",true))
        assert(not keys or steerTitle.Text:find("WASD"),"missing keyboard hint")
        local w,a=key(Enum.KeyCode.W),key(Enum.KeyCode.A)
        beginInput(w,false)
        beginInput(a,false)
        endInput(w)
        endInput(a)
    else
        assert(not steer.Visible and bowl.Visible and flip.Visible)
        local d=key(Enum.KeyCode.D)
        beginInput(d,false)
        assert(not turnHold and not bowlHold,"Nut accepted D")
        endInput(d)
        emit("turn","reverse")
    end
    check(function()
        local b=state.balls[1]
        return b.turnReadyAt and near(b.vx,-9/math.sqrt(2)) and near(b.vy,b.vx)
    end,"Torch W+A diagonal, same speed")
    local due=state.balls[1].turnReadyAt
    assert(not state.balls[2].turnReadyAt and state.balls[1].turnCharges==1)
    if first then
        assert(steerTitle.Text:find("1/2") and steerHint.Text:find("秒恢复一格"))
        check(function()return Rules.canTurn(state.balls[1],state.time) end,"first turn lock")
        local stick=finger(640,520)
        startTurn(stick)
        stick.Position=Vector3.new(640,387,0)
        moveAim(stick)
        check(function()return stage:FindFirstChild("TurnChevron",true) and near(View.turnDirection(),-math.pi/2) end,"touch guide")
        endInput(stick)
    end
    check(function()return state.balls[1].turnCharges==0 and near(state.balls[1].vy,-9) end,"Torch touch turn")
    assert(due==state.balls[1].turnReadyAt,"second turn reset refill")
    check(function() return state.time>due-.8 end,"no early recharge",4)
    if first then emit("turn","reverse") end
    check(function()return state.time>due+.1 end,"charge refill")
    assert(state.balls[1].turnCharges==1 and state.balls[1].vy< -8.9 and not state.balls[2].turnCharges)
    if first then
        local tap=finger(640,520)
        startTurn(tap)
        endInput(tap)
    end
    check(function()return state.balls[1].vy>8.9 and state.balls[1].turnCharges==0 end,"Torch tap reverse")
    if not first then emit("bowl",math.pi) end
    check(function()return state.balls[2].rollUntil and state.balls[2].charges==1 end,"Nut roll")
    return "PASS seat "..seat.." ranged turns blocked, touch, mouse aim, Torch WASD, drag, refill, tap, Nut roll"
end
local ok,res=pcall(runDual)
probe:FireServer("report",ok and res or "CLIENT ERROR "..tostring(res))
]]
print("DUAL START")
local result=test:ExecuteMultiplayerTestAsync(2,{})
print("STEER RESULT",result)
if result==nil then task.wait(48) end
print("DONE")
