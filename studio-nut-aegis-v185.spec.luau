-- Exercise a temporary Play session with the packaged client, server and UI callbacks.
local test=game:GetService("StudioTestService")
local event=Instance.new("RemoteEvent",game.ReplicatedStorage)
event.Name="AegisReport"
local server=game.ServerScriptService.Duel
local src,count=server.Source:gsub("Combat%.step%(b,1/60%)",[=[
local x,y=b.balls[1],b.balls[2]
x.x,x.y,y.x,y.y=91,80,178,80
x.vx,x.vy,y.vx,y.vy=0,0,0,0
x.aim=0
y.nextShot=999
if not x.broughtBean and b.time>3.5 then x.hp,y.hp=0,0 end
if x.aegis then
    local tick=math.floor((b.time-x.aegis.at)*60+.5)
    -- Fixed pea contacts test the same guard, HP loss, counter and HUD as a live shot.
    if tick==18 or (tick>=84 and tick<92) then
        b.shotId=b.shotId+1
        table.insert(b.shots,{id=b.shotId,x=x.x+12,y=x.y,vx=-Combat.shotSpeed,vy=0,owner=2,born=b.time})
    end
    local index=({[160]=2,[204]=1,[205]=1,[250]=3})[tick]
    if index then
        local dx,dy=Combat.aegisOffset(x.aegis,index,b.time)
        y.x,y.y=x.x+dx*1.4,x.y+dy*1.4
    end
end
Combat.step(b,1/60)
]=])
assert(count==1)
server.Source=src..[=[

local test=game:GetService("StudioTestService")
game.ReplicatedStorage.AegisReport.OnServerEvent:Once(function(_,msg)
    print("AEGIS TEST",msg)
    test:EndTest(msg)
end)
task.delay(85,function() test:EndTest("Deadline") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
local main,installed=client.Source:gsub("el%.Activated:Connect%(callback%)",[=[
el.Activated:Connect(callback)
local tap=Instance.new("BindableEvent",el)
tap.Name="Tap"
tap.Event:Connect(callback)
]=])
assert(installed==1)
client.Source=main..[=[

task.defer(function()
    local function check(name,ok)
        local limit=os.clock()+17
        repeat task.wait(.04) until ok() or os.clock()>limit
        assert(ok(),name.." timed out in "..tostring(state.phase))
        print("AEGIS STEP",name)
    end
    local function tap(control)
        assert(control and control.Visible, "missing control")
        control.Tap:Fire()
        task.wait(.08)
    end
    local function launch(withBean)
        check("select",function() return state.phase=="choose" end)
        emit("team",{quick=true,player="Nut",bot="Pea",level=3})
        check("pick beans",function() return state.phase=="launch" and actions:FindFirstChild("BringBean") end)
        local mine,theirs=actions.BringBean,actions.BotBringBean
        local ok
        for _,el in ipairs(actions:GetChildren()) do
            if el:IsA("TextButton") and el.Text=="确认开球" then ok=el end
        end
        assert(ok and mine.Text:find("带能量豆") and theirs.Text:find("带能量豆"))
        assert(mine.AbsolutePosition.X+mine.AbsoluteSize.X <= ok.AbsolutePosition.X+1)
        assert(ok.AbsolutePosition.X+ok.AbsoluteSize.X <= theirs.AbsolutePosition.X+1)
        emit("launch",{heading=0,manual=false,bringBean="false"})
        task.wait(.18)
        assert(state.phase=="launch","ill-typed choice accepted")
        tap(withBean and theirs or mine)
        assert((withBean and theirs or mine).Text:find("不带豆"))
        preferManual=false
        tap(ok)
        check("fight",function() return state.phase=="fight" end)
        local a,b=state.balls[1],state.balls[2]
        assert(a.broughtBean==withBean and b.broughtBean~=withBean)
        assert(a.maxHP==1260 and b.maxHP==840)
        assert(aegisPanel.key.Visible==withBean)
        assert(not actions:FindFirstChild("BringBean"))
    end
    local function counter(text)
        for _,el in ipairs(aegisPanel.key:GetChildren()) do
            if el:IsA("TextLabel") and el.Text==text then return true end
        end
        return false
    end
    local function run()
        launch(false)
        emit("special",0)
        task.wait(.35)
        assert(not state.balls[1].aegis)
        check("result",function() return state.phase=="result" end)
        emit("again")
        launch(true)
        nutAction("aegis")
        check("deployed",function() return state.balls[1].aegis end)
        check("guarded 9 damage -> counter 1.8",function()
            return state.balls[1].hp==1251 and counter("反击 +1.8 / 16")
        end)
        check("capped counter",function() return counter("反击 +16 / 16") end)
        check("flame 38 + 16",function() return state.balls[2].hp==786 and counter("反击 +0 / 16") end)
        check("thunder 30",function() return state.balls[2].hp==756 and state.balls[2].stunUntil end)
        check("ice 26",function() return state.balls[2].hp==730 and state.balls[2].iceRate==.6 end)
        assert(state.balls[1].aegisUsed and not Rules.canAegis(state.balls[1]))
        return "PASS V185 no-bean denial, rematch, activation, guard, HUD and all three damage values"
    end
    local ok,msg=xpcall(run,debug.traceback)
    game.ReplicatedStorage.AegisReport:FireServer((ok and "" or "ERROR ")..tostring(msg))
end)
]=]
local finished=false
local log=game:GetService("LogService").MessageOut:Connect(function(line)
    if line:match("^AEGIS TEST ") then finished=true end
end)
local answer=test:ExecutePlayModeAsync({})
print("AEGIS result",answer)
if not answer then
    local deadline=os.clock()+90
    repeat task.wait(.5) until finished or os.clock()>deadline
end
log:Disconnect()
