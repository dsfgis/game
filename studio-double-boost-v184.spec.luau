-- Exercise a temporary Play session with the packaged client, server and UI callbacks.
local test=game:GetService("StudioTestService")
local event=Instance.new("RemoteEvent",game.ReplicatedStorage)
event.Name="DoubleReport"
local server=game.ServerScriptService.Duel
local src,count=server.Source:gsub("Combat%.step%(b,1/60%)",[=[
local x,y=b.balls[1],b.balls[2]
x.x,x.y,y.x,y.y=51,80,174,80
x.vx,x.vy,y.vx,y.vy=0,0,0,0
x.aim=0
y.nextShot=999
-- Fire one reproducible normal pair per round, then wait for the player's drones.
Combat.element=function() return "plain" end
if x.lastElement then x.nextShot=999 end
if not x.broughtBean and b.time>5 then x.hp,y.hp=0,0 end
Combat.step(b,1/60)
]=])
assert(count==1)
server.Source=src..[=[

local test=game:GetService("StudioTestService")
game.ReplicatedStorage.DoubleReport.OnServerEvent:Once(function(_,msg)
    print("TWIN TEST",msg)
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
        print("TWIN STEP",name)
    end
    local function tap(control)
        assert(control and control.Visible, "missing control")
        control.Tap:Fire()
        task.wait(.08)
    end
    local function launch(withBean)
        check("select",function() return state.phase=="choose" end)
        emit("team",{quick=true,player="Double",bot="Pea",level=3})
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
        assert(a.maxHP==896 and b.maxHP==840)
        assert(dronePanel.open.Visible==withBean)
        assert(not actions:FindFirstChild("BringBean"))
        emit("launch",{heading=0,manual=false,bringBean=not withBean,botBringBean=withBean})
        check(withBean and "armed pair" or "unarmed pair",function()
            return state.phase=="fight" and math.abs(state.balls[2].hp-820.8)<.01
        end)
        assert(charge.Visible and charge.Text:find("8 + 11.2",1,true))
        assert(state.balls[1].broughtBean==withBean and state.balls[2].broughtBean~=withBean)
    end
    local function run()
        launch(false)
        emit("special",0)
        emit("drone","blast")
        task.wait(.4)
        assert(not state.balls[1].drones and math.abs(state.balls[2].hp-820.8)<.01)
        check("result",function() return state.phase=="result" end)
        emit("again")
        launch(true)
        specialInput()
        check("deployed",function() return state.balls[1].drones and not dronePanel.open.Visible end)
        for _,slot in ipairs(dronePanel.slots) do
            assert(slot.button.Visible and state.balls[1].drones[slot.id]==2)
        end
        droneInput("ice")
        check("ice 10 + 18",function() return math.abs(state.balls[2].hp-792.8)<.01 end)
        droneInput("blast")
        check("blast 20 + 36",function() return math.abs(state.balls[2].hp-736.8)<.01 end)
        local d=state.balls[1].drones
        assert(d.ice==1 and d.blast==1 and d.flight==2)
        return "PASS V184 two launches, 19.2 pairs and HUD both modes, no-bean denial, ice 28, blast 56 and independent ammo"
    end
    local ok,msg=xpcall(run,debug.traceback)
    game.ReplicatedStorage.DoubleReport:FireServer((ok and "" or "ERROR ")..tostring(msg))
end)
]=]
local finished=false
local log=game:GetService("LogService").MessageOut:Connect(function(line)
    if line:match("^TWIN TEST ") then finished=true end
end)
local answer=test:ExecutePlayModeAsync({})
print("TWIN result",answer)
if not answer then
    local deadline=os.clock()+90
    repeat task.wait(.5) until finished or os.clock()>deadline
end
log:Disconnect()
