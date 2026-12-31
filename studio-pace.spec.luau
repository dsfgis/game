-- Play an entire quick match at real speed via the normal server, including its AI.
local svc=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent")
probe.Name="ShowProbe"
probe.Parent=game.ReplicatedStorage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
local probe=Storage.ShowProbe
probe.OnServerEvent:Connect(function(p,key,data)
    if key=="seat" and not membership[p] and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
        outdoors[p]=true
        local c=courts[1]
        p.Character:PivotTo(CFrame.new(c.pad.Position+Vector3.new(0,4,0)))
        join(c,p,true)
    elseif key=="finish" then
        print("SHOW SERVER",data)
        test:EndTest(data)
    end
end)
task.delay(122,function() test:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[=[
local probe=Storage:WaitForChild("ShowProbe")
local function waitFor(check,reason,seconds)
    local start=os.clock()
    repeat
        Run.RenderStepped:Wait()
        if check() then return end
    until os.clock()-start>(seconds or 6)
    error(reason.." phase "..tostring(state.phase))
end
local function phase(id) waitFor(function() return state.phase==id end,id) end
local function run()
    phase("house")
    task.wait(2)
    for j=1,12 do
        probe:FireServer("seat")
        task.wait(.3)
        if state.phase=="choose" then break end
    end
    phase("choose")
    emit("team",{quick=true,player="Pea",bot="Melon",level=3})
    phase("intro")
    emit("skip")
    phase("launch")
    assert(status.Text==Rules.plants.Pea.name.."  对阵  "..Rules.plants.Melon.name,"unexpected match title")
    emit("launch",{heading=.45,manual=false})
    phase("fight")
    local stage=workspace:WaitForChild("DuelCourt_"..state.field.id,2)
    waitFor(function()return state.time>.25 end,"initial HP")
    assert(state.balls[1].initialHP==840 and state.balls[2].initialHP==1008,"opening HP")
    assert(life[1].hp.Text=="840 / 840" and life[2].hp.Text=="1008 / 1008","initial HUD")
    waitFor(function()return state.time>20 or state.phase=="result" end,"extended play",32)
    assert(state.phase=="fight" and state.balls[1].hp<840,"no extended play")
    for i,b in ipairs(state.balls) do
        local health=View.health(i)
        assert(life[i].hp.Text==Rules.points(health).." / "..b.maxHP,"HP mismatch")
        assert(math.abs(life[i].fill.Size.X.Scale-health/b.maxHP)<.001,"bar mismatch")
    end
    print("PACE MID",state.time,life[1].hp.Text,life[2].hp.Text)
    waitFor(function()return state.phase=="result" end,"KO",80)
    print("PACE RESULT",state.time,state.result,state.balls[1].hp,state.balls[2].hp)
    assert(not state.timeout and state.result and state.time>20,"missing KO")
    waitFor(function()return actions.Visible end,"victory",9)
    assert(View.health(3-state.result)==0,"last hit")
    emit("again")
    phase("choose")
    assert(not stage.Parent,"rematch leak")
    return "PASS full HP, live level 3 AI, HUD, KO and rematch"
end
local ok,res=pcall(run)
local message=ok and res or "CLIENT ERROR "..tostring(res)
print("PaceCheck",message)
probe:FireServer("finish",message)
]=]
print("PaceCheck START")
local result=svc:ExecutePlayModeAsync({audio=true})
print("PaceCheck RESULT",result)
if result==nil then task.wait(122) end
print("DONE")
