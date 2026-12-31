-- Loaded only by the local Studio test runner. Pin the training positions so
-- this exercises real input, snapshots, contact and release on every run.
local test=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent",game.ReplicatedStorage)
probe.Name="GuardCheck"
local server=game.ServerScriptService.Duel
local source,n=server.Source:gsub("Combat%.step%(b,1/60%)",[=[
if b.time==0 then
    local a,z=table.unpack(b.balls)
    a.x,a.y,z.x,z.y=81,80,154,80
    a.vx,a.vy,z.vx,z.vy=0,0,0,0
end
Combat.step(b,1/60)
]=])
assert(n==1)
server.Source=source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.GuardCheck.OnServerEvent:Once(function(_,msg)
    print("GUARD MATCH SERVER",msg)
    test:EndTest(msg)
end)
task.delay(46,function() test:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source:gsub("league%.sync%(v%)",[=[
if v.phase=="fight" then
    v.season={stage="battle",round=2,game=3,sides={{sun=215,life=3,wins=2},{sun=90,life=1,wins=0}}}
end
league.sync(v)
]=])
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
    emit("choose","Nut")
    waitFor(function() return state.phase=="launch" end)
    emit("launch",{heading=0,manual=true})
    waitFor(function() return state.phase=="fight" and aegisPanel.key.Visible end)
    local stage=assert(workspace:FindFirstChild("DuelCourt_"..state.field.id))
    waitFor(function() return root.AbsoluteSize.X>0 and root.GardenScore.Visible end)
    local board=root.GardenScore
    assert(board.Position.Y.Scale>=.91 and board.Round.Title.Text:find("2"),"round placement")
    assert(not root:FindFirstChild("ImpactOptions") and not root:FindFirstChild("Sensitivity"))
    local key=aegisPanel.key
    assert(flip.Visible and bowl.Visible and not modeButton.Visible and not note.Visible,"three skills")
    local function fits(left,right)
        return left.AbsolutePosition.X+left.AbsoluteSize.X<right.AbsolutePosition.X
    end
    assert(fits(flip,key) and fits(key,bowl),"skills collide")
    assert(key.AbsolutePosition.Y+key.AbsoluteSize.Y<board.AbsolutePosition.Y,"board overlaps")
    local function press(k)
        beginInput({KeyCode=k,UserInputType=Enum.UserInputType.Keyboard},false)
    end
    press(Enum.KeyCode.F)
    waitFor(function() return state.balls[1].aegis end)
    local at=state.balls[1].aegis.at
    assert(not key.AutoButtonColor)
    emit("special",0)
    local charged=false
    waitFor(function()
        local g=state.balls[1].aegis
        charged=g and g.bonus>0 and key.CounterPower.Visible
        return charged
    end)
    local core=assert(stage:FindFirstChild("Orb_thunder",true)).Core
    assert(core.Size.X>2,"wrong size")
    local before=state.balls[1].aim
    press(Enum.KeyCode.Q)
    waitFor(function() return math.cos(state.balls[1].aim-before)<-.8 end)
    press(Enum.KeyCode.E)
    assert(bowlHold,"E hold failed")
    finishBowl(false)
    local spent,impact,hit=false,false,false
    waitFor(function()
        local b=state.balls[1]
        spent=spent or b.charges<2
        for _,e in ipairs(state.events or {}) do
            if e.aegis then
                hit=true
                if e.bonus>0 then impact=true end
            end
        end
        if b.aegis then assert(at==b.aegis.at,"duplicate cast") end
        return state.time-at>8.25
    end)
    print("GUARD124",spent,hit,impact,charged)
    assert(spent and hit and impact and charged,"input or charge failed")
    local function labelMatches(button,text)
        for _,v in ipairs(button:GetChildren()) do
            if v:IsA("TextLabel") and v.Text:find(text,1,true) then return true end
        end
    end
    assert(labelMatches(key,"全场护体") and not key.AutoButtonColor,"duration HUD")
    assert(charge.Text:find("冲刺回充",1,true),"wrong counter")
    assert(core.Parent and core.Size.X>2 and state.balls[1].aegis.at==at,"expired during fight")
    press(Enum.KeyCode.F)
    emit("special",0)
    task.wait(.25)
    assert(state.balls[1].aegis.at==at and core.Parent,"duplicate refresh")
    for _,id in ipairs(Rules.nut.elements) do
        local o=assert(stage:FindFirstChild("Orb_"..id,true))
        assert(o.Core.Size.X>2 and o:FindFirstChild("OrbTrail"),"no sustained orb")
    end
    print("ACTIVE124",state.time-at,charge.Text)
    emit("leave")
    waitFor(function() return not stage.Parent end)
    assert(not core.Parent and not key.Visible,"guard survived exit")
    return "PASS F, Q, E, contact, charge, orbs after 8s, duplicate rejection, persistent HUD, board and exit"
end
local ok,msg=pcall(check)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("GuardMatch",msg)
Storage.GuardCheck:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("V124 MATCH RESULT",result)
if result==nil then task.wait(48) end
print("DONE")
