-- Exercise the V157 Practice shortcut and both live health plaques, without replacing the game scripts.
local svc=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent")
probe.Name="ShowProbe"
probe.Parent=game.ReplicatedStorage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.ShowProbe.OnServerEvent:Once(function(_,message)
    print("PACE157 SERVER",message)
    test:EndTest(message)
end)
task.delay(55,function() test:EndTest("TIMEOUT") end)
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

local function hasLabel(root,needle)
    for _,obj in ipairs(root:GetDescendants()) do
        if obj:IsA("TextLabel") and obj.Text:find(needle,1,true) then return true end
    end
    return false
end
local function checkLeague()
    local L=require(Storage.SunLeague)(Rules)
    local m=L.new()
    for i=1,2 do assert(L.team(m,i,{"Nut","Pea"},true)) end
    assert(L.buy(m,1,"Nut",false) and L.buy(m,2,"Pea",false))
    local s=Rules.startDuel({"Nut","Pea"},{0,math.pi},m.start)
    local root=Instance.new("Frame")
    root.Visible=false
    root.Parent=gui
    local panel=require(Storage.GardenUI).attach(root,function() end)
    for i,hp in ipairs({832.7,1}) do
        local expected=i==1 and 832.7 or 630
        s.balls[1].hp,s.balls[2].hp,s.result=hp,0,1
        assert(L.settle(m,s))
        panel.sync({season=L.view(m,1),seat=1,phase="result",generation=i})
        assert(hasLabel(root.GardenResult.Ledger1,expected.." 生命"),"carry label "..i)
        assert(L.advance(m) and L.buy(m,1,"Nut",true) and L.buy(m,2,"Pea",false))
        s=Rules.startDuel({"Nut","Pea"},{0,math.pi},m.start)
        assert(s.balls[1].hp==expected and s.balls[1].maxHP==1260,"carry mismatch")
    end
    root:Destroy()
end

local function run()
    waitFor(function() return state.phase=="choose" end,"practice",23)
    assert(state.practice and state.season.stage=="team","practice selection")
    assert(hasLabel(gui,"840 生命上限"),"draft health")
    checkLeague()
    emit("team",{quick=true,player="Nut",bot="Pea",level=3})
    local title=Rules.plants.Nut.name.."  对阵  "..Rules.plants.Pea.name
    phase("intro")
    assert(status.Text==title,"intro "..status.Text)
    phase("launch")
    assert(status.Text==title,"launch "..status.Text)
    emit("launch",{heading=.45,manual=false})
    phase("fight")
    waitFor(function() return state.time>.25 end,"first snapshot")
    for seat,n in ipairs({1260,840}) do
        local b=state.balls[seat]
        assert(b.initialHP==n and b.maxHP==n,"opening cap "..seat)
        assert(life[seat].hp.Text==n.." / "..n,"initial HUD "..life[seat].hp.Text)
    end
    waitFor(function() return state.time>4 and state.balls[1].hp<1260 end,"first hit",15)
    waitFor(function()
        local health=View.health(1)
        return health and health<1260 and life[1].hp.Text==Rules.points(health).." / 1260"
            and math.abs(life[1].fill.Size.X.Scale-health/1260)<.001
    end,"damaged nut HUD")
    return "PASS selection, league UI and carry (832.7, 630), intro and launch titles, Nut 1260, Pea 840, after hit "..life[1].hp.Text
end
local ok,res=pcall(run)
local message=ok and res or "CLIENT ERROR "..tostring(res)
print("PACE157",message)
probe:FireServer(message)
]=]
print("PACE157 START")
local result=svc:ExecutePlayModeAsync({audio=true})
print("PACE157 RESULT",result)
if result==nil then task.wait(55) end
print("DONE")
