-- Exercise a temporary Play session with the packaged client, server and UI callbacks.
local test=game:GetService("StudioTestService")
local event=Instance.new("RemoteEvent",game.ReplicatedStorage)
event.Name="BeanReport"
local server=game.ServerScriptService.Duel
local src,count=server.Source:gsub("Combat%.step%(b,1/60%)",[=[
local x,y=b.balls[1],b.balls[2]
if not x.swapped then
    x.x,x.y,y.x,y.y=51,80,174,80
    x.vx,x.vy,y.vx,y.vy=0,0,0,0
    x.aim=0
    y.nextShot=999
elseif b.time>x.swapped+.7 then
    -- End the first duel without a victory sequence.
    x.hp,y.hp=0,0
end
Combat.step(b,1/60)
]=])
assert(count==1)
server.Source=src..[=[

local test=game:GetService("StudioTestService")
game.ReplicatedStorage.BeanReport.OnServerEvent:Once(function(_,msg)
    print("BEAN TEST",msg)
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
        print("BEAN STEP",name)
    end
    local function tap(control)
        assert(control and control.Visible, "missing control")
        control.Tap:Fire()
        task.wait(.08)
    end
    local function launch(withBean)
        check("select",function() return state.phase=="choose" end)
        emit("team",{quick=true,player="Frost",bot="Frost",level=3})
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
        assert((withBean and theirs or mine).Text:find("无豆强化"))
        if not withBean then assert(note.Text:find("756")) end
        preferManual=false
        tap(ok)
        check("fight",function() return state.phase=="fight" end)
        local a,b=state.balls[1],state.balls[2]
        assert(a.broughtBean==withBean and b.broughtBean~=withBean)
        assert(a.maxHP==(withBean and 714 or 756) and b.maxHP==(withBean and 756 or 714))
        assert(not actions:FindFirstChild("BringBean"))
        assert(special.Visible and specialTitle.Text:find(withBean and "霜镜双生" or "无豆强化"))
        assert(special.Active==withBean)
        emit("launch",{heading=0,manual=false,bringBean=not withBean,botBringBean=withBean})
        check("real spike",function() return state.balls[1].mirror and swap.Visible end)
        local g=state.balls[1].mirror
        assert(math.abs(g.ends-g.born-(withBean and 1.3 or 1.8))<.001)
        check("six stacks",function() return state.balls[2].frost==6 end)
        assert(state.balls[1].broughtBean==withBean and state.balls[2].broughtBean~=withBean)
        assert((state.balls[1].frostReady==true)==withBean)
    end
    local function run()
        launch(false)
        emit("special",0)
        task.wait(.22)
        assert(not state.balls[1].frostUsed and not specialHint.Text:find("解锁"))
        check("legal swap",function() return Rules.canSwap(state.balls[1],state.time,state.balls[2]) end)
        swapInput()
        check("swap",function() return state.phase=="fight" and state.balls[1].swapped end)
        check("result",function() return state.phase=="result" end)
        emit("again")
        launch(true)
        specialInput()
        check("permanent",function() return state.balls[1].frostUsed end)
        local a=state.balls[1]
        assert(a.broughtBean and a.maxHP==714 and Rules.frostProfile(a).base==4.4)
        assert(a.mirror.free and not Rules.canFrost(a))
        return "PASS V183 two launches, both toggles, invalid input, cooldown, six stacks, Q, rematch and spent bean"
    end
    local ok,msg=xpcall(run,debug.traceback)
    game.ReplicatedStorage.BeanReport:FireServer((ok and "" or "ERROR ")..tostring(msg))
end)
]=]
local finished=false
local log=game:GetService("LogService").MessageOut:Connect(function(line)
    if line:match("^BEAN TEST ") then finished=true end
end)
local answer=test:ExecutePlayModeAsync({})
print("BEAN result",answer)
if not answer then
    local deadline=os.clock()+90
    repeat task.wait(.5) until finished or os.clock()>deadline
end
log:Disconnect()
