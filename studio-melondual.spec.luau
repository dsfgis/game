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
local original=Combat.startDuel
Combat.startDuel=function(choices,headings)
    local s=original(choices,headings)
    local a,b=s.balls[1],s.balls[2]
    a.x,b.x,a.vx,b.vx,a.vy,b.vy=74,150,0,0,0,10
    b.y=40
    a.load,a.nextShot,b.nextShot="whole",.62,math.huge
    b.hp=219
    return s
end
local step=Combat.step
Combat.step=function(s,dt)
    step(s,dt)
    local a=s.balls[1]
    if a.thrown=="giant" then s.firedGiant=true end
    if s.firedGiant then a.load="whole"
    elseif s.time>.64 and a.rounds<3 then a.load="slice" end
end
probe.OnServerEvent:Connect(function(p,key,data)
    if key=="seat" and not membership[p] and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
        outdoors[p]=true
        local c=courts[1]
        p.Character:PivotTo(CFrame.new(c.pad.Position+Vector3.new(0,4,0)))
        join(c,p,false)
    elseif key=="report" then
        print("DUAL CLIENT",p.Name,data)
        if not string.find(data,"^PASS") then service:EndTest(data) return end
        reports[p]=data
        if #courts[1].players==2 and reports[courts[1].players[1]] and reports[courts[1].players[2]] then
            print("DUALSERVER PASS synchronized melon KO and rematch")
            service:EndTest("PASS "..reports[courts[1].players[1]].." / "..reports[courts[1].players[2]])
        end
    end
end)
task.delay(52,function() service:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[[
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
    local start=os.clock()
    local stage=workspace:WaitForChild("DuelCourt_"..state.field.id,4)
    local wet,shown,clean=false,false,false
    local full,landed=false,false
    local seen={}
    repeat
        Run.RenderStepped:Wait()
        assert(os.clock()-start<14,"no result")
        if state.phase=="fight" then
            local rounds=state.balls[1].rounds
            seen[rounds]=true
            assert(state.pieces==nil and not stage:FindFirstChild("HarvestSlice",true))
            if stage:FindFirstChild("RindShard1",true) and stage:FindFirstChild("FruitSpray",true) then landed=true end
            if rounds==3 then
                assert(state.balls[1].load=="giant")
                if first then assert(charge.Text:find("3/3",1,true),"missing HUD") end
                full=true
            end
        end
        if state.phase=="fight" and state.balls[2].inJuice then
            local a,b=state.balls[1],state.balls[2]
            assert(not a.inJuice and b.hp>0 and #state.puddles>0 and #state.puddles==1 and a.rounds==0)
            assert(math.abs(b.vy-10*Rules.melon.rate)<.001,"bad speed")
            assert(life[2].title.Text:find("汁液减速",1,true),"missing status")
            local juice=stage:FindFirstChild("WatermelonJuice",true)
            if juice and juice.Transparency<1 then shown=true end
            wet=true
        end
        if state.phase=="result" and not stage:FindFirstChild("WatermelonJuice",true) then clean=true end
    until state.phase=="result" and note.Visible and actions.Visible
    assert(full and landed and seen[1] and seen[2],"missing synchronized volleys and shattering")
    assert(state.result==1 and wet and shown and clean,"missing pool or cleanup")
    assert(state.balls[1].hp==1008 and View.health(2)==0 and #state.puddles==0)
    assert(stage:FindFirstChild("Finale_Melon") and Display.reduce==(not first))
    emit("again")
    untilPhase("choose")
    assert(state.generation~=generation and not stage.Parent and not View.reward(),"stale feedback")
    assert(Display.mode==(first and 2 or 1) and Display.reduce==(not first),"reset on rematch")
    return "PASS seat "..seat.." 3 volleys, broken rind and damage spray, visible pool, 65% velocity, clean KO and rematch"
end
local ok,res=pcall(runDual)
probe:FireServer("report",ok and res or "CLIENT ERROR "..tostring(res))
]]
print("DUAL START")
local result=test:ExecuteMultiplayerTestAsync(2,{})
print("MELONDUAL RESULT",result)
if result==nil then task.wait(48) end
print("DONE")
