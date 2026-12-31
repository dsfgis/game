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
local step=Combat.step
Combat.step=function(s,dt)
    step(s,dt)
    if s.time>.78 then
        s.balls[1].hp,s.balls[2].hp=448,0
        s.result=1
    end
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
            print("DUALSERVER PASS private draft and sun match")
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
    local function stage(k)
        local at=os.clock()
        repeat task.wait(.06) until state.season and state.season.stage==k or os.clock()-at>8
        assert(state.season.stage==k,k)
    end
    local picks=first and {"Double","Torch"} or {"Nut","Husk"}
    assert(not state.season.sides[3-seat].pool)
    emit("team",{picks=picks})
    stage("draft")
    assert(#state.season.offers==2 and state.season.pool[1]==picks[1] and not state.season.sides[3-seat].pool,"draft privacy")
    assert(state.season.public[1]=="Pea" and state.season.public[2]=="Melon")
    for _,id in ipairs(state.season.offers) do assert(Rules.isPlayable(id)) end
    emit("draft",{state.season.offers[1],state.season.offers[2]})
    stage("shop")
    assert(state.season.sides[1].sun==350)
    emit("deploy",{id=first and "Double" or "Husk"})
    untilPhase("intro")
    assert(state.choices[1]=="Double" and state.choices[2]=="Husk")
    assert(state.season.sides[1].sun==225 and state.season.sides[2].sun==100)
    untilPhase("launch")
    emit("launch",first and 0 or math.pi)
    untilPhase("fight")
    untilPhase("result")
    local a,b=state.season.sides[1],state.season.sides[2]
    assert(a.carry.hp==160 and a.sun==300 and b.sun==200 and not b.carry and a.wins==1,"payout")
    local t=os.clock()
    repeat task.wait(.1) until root.GardenResult.Visible or os.clock()-t>6
    assert(root.GardenResult.Visible)
    emit("again")
    untilPhase("choose")
    stage("shop")
    assert(state.season.game==2)
    emit("deploy",first and {id="Double",keep=true} or {id="Pea"})
    untilPhase("intro")
    assert(state.season.sides[1].sun==300 and state.season.sides[2].sun==125)
    untilPhase("launch")
    emit("launch",first and 0 or math.pi)
    untilPhase("fight")
    assert(state.balls[1].initialHP==448 and state.balls[2].initialHP==840)
    return "PASS seat "..seat.." private draft, purchase, payout, next game and carry"
end
local ok,res=pcall(runDual)
probe:FireServer("report",ok and res or "CLIENT ERROR "..tostring(res))
]]
print("DUAL START")
local result=test:ExecuteMultiplayerTestAsync(2,{})
print("SEASON RESULT",result)
if result==nil then task.wait(48) end
print("DONE")
