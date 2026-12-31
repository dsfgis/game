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
    a.x,b.x,a.vx,b.vx,a.vy,b.vy=50,120,0,0,0,0
    a.hits=5
    b.hp=36.4 -- guarded 6 + 6.8 + 7.6 + 8 + 8
    b.orbs={}
    return s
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
            print("DUALSERVER PASS synchronized 5 hit KO and rematch")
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
    -- A busy client can deliver both packets between two polling frames.
    -- Keep the intro packet so its timing and skip rules are still checked.
    local intro
    local watch=channel.OnClientEvent:Connect(function(packet)
        if packet.phase=="intro" and packet.seat==seat then intro=packet end
    end)
    emit("choose",first and "Pea" or "Nut")
    untilPhase("launch")
    watch:Disconnect()
    local at=assert(intro and intro.showAt,"missing intro packet")
    assert(not intro.canSkip)
    assert(workspace:GetServerTimeNow()-at>=1.52,"early launch")
    task.wait(.36)
    emit("launch",first and 0 or math.pi)
    local start=os.clock()
    local stage=workspace:WaitForChild("DuelCourt_"..state.field.id,4)
    local hit,guard,fifth,finish=false,false,false,false
    local frames=0
    repeat
        Run.RenderStepped:Wait()
        frames+=1
        assert(os.clock()-start<12,"dual timeout "..tostring(state.phase))
        hit=hit or stage:FindFirstChild("Cue_hit",true)~=nil
        guard=guard or stage:FindFirstChild("Cue_wallNut",true)~=nil and state.phase=="fight"
        fifth=fifth or (reward.Visible and reward.Text:find("5 连击",1,true)~=nil)
        finish=finish or stage:FindFirstChild("FinishSpray",true)~=nil and state.phase=="result"
    until state.phase=="result" and note.Visible and finish
    assert(state.result==1 and View.health(2)==0 and life[2].hp.Text=="0 / 1260","result not aligned")
    assert(hit==first and fifth==first and guard~=first,"seat audio or reward "..tostring(hit).."/"..tostring(fifth).."/"..tostring(guard))
    assert(state.showAt and workspace:GetServerTimeNow()-state.showAt>=2.28,"early result")
    assert(stage:FindFirstChild("Finale_Pea") and actions.Visible,"finale or rematch hidden")
    assert(Display.reduce==(not first) and Display.sparse==(not first),"preferences leaked")
    assert(stage:FindFirstChild("JoyLid",true) and stage:FindFirstChild("Spiral",true),"winner or loser face absent")
    assert((stage:FindFirstChild("DizzyStar",true)~=nil)==first,"face motion settings leaked")
    if not first then assert(not life[2].flash,"defender HUD flashed") end
    emit("again")
    untilPhase("choose")
    assert(state.generation~=generation and not stage.Parent and not View.reward(),"stale feedback")
    assert(Display.mode==(first and 2 or 1) and Display.reduce==(not first),"reset on rematch")
    return "PASS seat "..seat.." frames "..frames.." synchronized death, faces, audio, HUD, cleanup, independent display"
end
local ok,res=pcall(runDual)
probe:FireServer("report",ok and res or "CLIENT ERROR "..tostring(res))
]]
print("DUAL START")
local result=test:ExecuteMultiplayerTestAsync(2,{})
print("DUAL RESULT",result)
if result==nil then task.wait(48) end
print("DONE")
