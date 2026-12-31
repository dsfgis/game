-- Loaded only by the local Studio test runner. Pin the training positions so
-- this exercises real input, snapshots, contact and release on every run.
local test=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent",game.ReplicatedStorage)
probe.Name="GuardCheck"
local server=game.ServerScriptService.Duel
local source,n=server.Source:gsub("Combat%.step%(b,1/60%)",[=[
if b.time==0 then
    local a,z=table.unpack(b.balls)
    assert(z.kind=="Husk")
    a.x,a.y,z.x,z.y=135,80,195,80
    z.nextShot=1.5
    a.vx,a.vy,z.vx,z.vy=0,0,0,0
end
b.balls[2].aim=math.pi
Combat.step(b,1/60)
]=])
assert(n==1)
source,n=source:gsub('court%.quick%[2%]="Pea"','court.quick[2]="Husk"')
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
    local shot,crash,rush,full,core,leaf,dust=false,false,false,false,false,false,false
    local first,last
    waitFor(function()
        local me=state.balls[1]
        assert(me.aegis and me.aegis.at==at,"aegis cancelled")
        local orb=stage:FindFirstChild("Orb_thunder",true)
        core=core or (orb and orb.Core.Size.X>2)
        leaf=leaf or stage:FindFirstChild("RushLeaf",true)~=nil
        dust=dust or stage:FindFirstChild("WallDust",true)~=nil
        if me.wallRush and me.x<130 and me.x>10 then rush=true end
        for _,e in ipairs(state.events or {}) do
            if e.fx=="Husk" and e.direct then
                assert(e.blocked and e.amount==45)
                first=e.x
                shot=true
            elseif e.fx=="Crush" then
                assert(e.blocked and e.amount==8.5 and math.abs(e.x-Rules.radius)<.001)
                last=e.x
                crash=true
            end
        end
        if me.aegis.bonus==20 and key.CounterPower.Visible then full=true end
        return state.time>2.75
    end)
    print("NUTPUSH125",first,last,shot,crash,rush,core,full,leaf,dust)
    assert(leaf and dust and shot and crash and rush and core and full and first-last>120,"replicated carry missing")
    assert(not state.balls[1].wallRush and not state.balls[1].drillHeld)
    emit("leave")
    waitFor(function() return not stage.Parent end)
    assert(not key.Visible,"guard survived exit")
    return "PASS direct coconut vs active F, 126.75-unit push, wall crush, guard maintained, counter charged and exit"
end
local ok,msg=pcall(check)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("GuardMatch",msg)
Storage.GuardCheck:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("V125 MATCH RESULT",result)
if result==nil then task.wait(48) end
print("DONE")
