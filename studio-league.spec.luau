-- Studio in-memory test only. The saved places are untouched.
local test=game:GetService("StudioTestService")
local event=Instance.new("RemoteEvent")
event.Name="LeagueReport"
event.Parent=game.ReplicatedStorage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.LeagueReport.OnServerEvent:Once(function(_,report)
    print("LEAGUE SERVER",report)
    test:EndTest(report)
end)
task.delay(65,function() test:EndTest("TIMEOUT") end)
local tick=Combat.step
local forced=false
Combat.step=function(s,dt)
    tick(s,dt)
    if not forced and s.time>.96 then
        forced=true
        s.balls[1].hp=47
        s.balls[2].hp=0
        s.result=1
    end
end
]=]
local ui=game.ReplicatedStorage.GardenUI
ui.Source=ui.Source:gsub("local function box","local clicks={} local function box"):gsub("e.Activated:Connect%(click%)","clicks[name]=click e.Activated:Connect(click)"):gsub("return G%s*$","G._clicks=clicks return G")
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[=[
local function runCheck()
    local function waitFor(ok,label)
        local start=os.clock()
        repeat
            Run.RenderStepped:Wait()
            if ok() then return end
        until os.clock()-start>10
        error(label.." "..tostring(state.phase))
    end
    waitFor(function() return state.phase=="choose" end,"practice shortcut")
    assert(state.practice and state.seat==1)
    local clicks=require(Storage.GardenUI)._clicks
    local frame=root.GardenDeck
    local function click(key)
        assert(frame:FindFirstChild(key) and clicks[key],key)
        clicks[key]()
    end
    waitFor(function()return frame:FindFirstChild("Seed_Husk") and frame.Seed_Husk.Visible end,"hand")
    local function selected()
        local n=0
        for _,k in ipairs(Rules.order) do
            local c=frame:FindFirstChild("Seed_"..k)
            if c and c.Chosen.Visible then n+=1 end
        end
        return n
    end
    local function checkVisible(total)
        local n=0
        for _,child in ipairs(frame:GetChildren()) do
            local id=child.Name:match("^Seed_(.+)$")
            if id then assert(Rules.isPlayable(id),"hidden "..id) n+=1 end
        end
        assert(n==total,"seed count "..n)
    end
    checkVisible(6)
    for _,k in ipairs(Rules.order) do
        local vp=frame["Seed_"..k]["View_"..k]
        assert(vp.CurrentCamera and vp:FindFirstChildWhichIsA("Model"),"viewport "..k)
    end
    for _,id in ipairs({"Puff","Leaf","Loop","Boxer","Frost","Corn"}) do
        assert(not game.SoundService:FindFirstChild("Template_bud"..id),"hidden audio "..id)
        assert(not require(Storage.GardenCast).ready(id),"hidden mesh "..id)
    end
    click("Mode") click("Seed_Torch")
    assert(selected()==1 and frame.Seed_Torch.Chosen.Visible)
    click("EditSide") click("Seed_Husk")
    assert(selected()==1 and frame.Seed_Husk.Chosen.Visible)
    click("Mode") click("Clear") click("Seed_Husk") click("Random")
    assert(selected()==2 and frame.Seed_Husk.Chosen.Visible,"pinned choice")
    click("Random") assert(selected()==2)
    for _=1,5 do click("Presets") assert(selected()==2,"AI preset") end
    click("Clear") click("Seed_Double") click("Seed_Nut")
    click("Difficulty") click("EditSide") click("Clear")
    click("Seed_Torch") click("Seed_Husk") click("Seed_Pea")
    assert(selected()==2 and not frame.Seed_Pea.Chosen.Visible,"third starter")
    assert(frame.Confirm.Title.Text=="确认阵容")
    click("Confirm")
    waitFor(function()return state.season.stage=="draft" end,"draft")
    assert(state.level==4 and #state.aiTeam==2 and state.aiTeam[2]=="Nut")
    assert(state.season.public[1]=="Pea" and state.season.public[2]=="Melon","shared picks")
    assert(#state.season.offers==2 and #state.season.pool==4)
    checkVisible(2)
    for j=1,2 do click("Seed_"..state.season.offers[j]) end
    click("Confirm")
    waitFor(function()return state.season.stage=="shop" end,"shop")
    assert(state.season.sides[1].sun==350 and #state.season.pool==6)
    checkVisible(6)
    click("Seed_Torch") click("Confirm")
    waitFor(function()return state.phase=="launch" end,"launch")
    assert(state.choices[1]=="Torch" and state.season.sides[1].sun==150)
    assert(state.choices[2]=="Double" or state.choices[2]=="Nut")
    emit("launch",{heading=0,manual=false})
    waitFor(function()return state.phase=="fight" end,"bout")
    waitFor(function()return state.phase=="result" and root.GardenResult.Visible end,"result")
    local a=state.season.sides[1]
    assert(a.sun==225 and a.wins==1 and a.carry.hp==165 and a.carry.id=="Torch","settlement")
    emit("again")
    waitFor(function()return state.phase=="choose" and state.season.stage=="shop" and frame:FindFirstChild("Carry") end,"carry option")
    click("Carry") click("Confirm")
    waitFor(function()return state.phase=="intro" end,"carry match")
    emit("skip")
    waitFor(function()return state.phase=="launch" end,"next launch")
    emit("launch",0)
    waitFor(function()return state.phase=="fight" end,"carried fight")
    local a=state.balls[1]
    assert(a.maxHP==(state.balls[2].kind=="Nut" and 330 or 924))
    assert(a.initialHP==a.maxHP*.5 and state.season.sides[1].sun==225)
    print("LEAGUE CARRY",a.initialHP,a.maxHP)
    emit("leave")
    waitFor(function()return state.phase=="garden" end,"leave")
    return "PASS 6 visible cards, 2 starters, quick picks, random fills, AI presets, public Pea, free draft, payment, 50% HP carry"
end
local ok,report=pcall(runCheck)
report=ok and report or "CLIENT ERROR "..tostring(report)
print("LeagueCheck",report)
Storage.LeagueReport:FireServer(report)
]=]
local result=test:ExecutePlayModeAsync({audio=true})
print("LEAGUE RESULT",result)
if result==nil then task.wait(67) end
print("DONE")
