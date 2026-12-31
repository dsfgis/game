-- Instrument the actual GUI callbacks in the test runner only.
local test=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent",game.ReplicatedStorage)
probe.Name="BagProbe"
local server=game.ServerScriptService.Duel
local bagStart=server.Source:find("local openBackpack = true",1,true)~=nil
local practice=server.Source:find("local function quickStart",1,true)~=nil
local ui=game.ReplicatedStorage.PlantBag
ui.Source="local clicks={}\n"..ui.Source
ui.Source=ui.Source:gsub("f%.Activated:Connect%(fn%)","clicks[f]=fn f.Activated:Connect(fn)")
ui.Source=ui.Source:gsub("local ui={}","local ui={click=function(f) assert(clicks[f],f:GetFullName())() end}")
ui.Source=ui.Source:gsub("local portrait=sz.X<sz.Y%*1%.04","local portrait=script:GetAttribute('Tall') or sz.X<sz.Y*1.04")
ui.Source=ui.Source:gsub("hit%(entry,", "ui.resize=resize hit(entry,")
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.BagProbe.OnServerEvent:Once(function(p,msg)
    print("ROSTER129 SERVER",msg)
    test:EndTest(msg)
end)
task.delay(90,function() test:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source:gsub("bag%.receive%(v%)","bag.packet=v bag.receive(v)")
client.Source=client.Source.."\nlocal bagStart,practice="..tostring(bagStart)..","..tostring(practice).."\n"..[=[
local function runBagTest()
    local function waitFor(f)
        local start=os.clock()
        while not f() do
            if os.clock()-start>13 then error("timeout "..tostring(state.phase)) end
            Run.Heartbeat:Wait()
        end
    end
    waitFor(function() return state.phase==(practice and "choose" or "house") and bag.packet end)
    local screen=gui.Parent.PlantInventory
    local book=screen.Curtain.Book
    local function content() return book.Binding.Detail.Content end
    local function list() return book.Binding.Collection end
    local function click(button)
        bag.click(button)
        Run.Heartbeat:Wait()
    end
    local function keyB() assert(bag.input({KeyCode=Enum.KeyCode.B},false)) end
    local catalog=require(Storage.PlantBook)
    assert(Rules.testRoster and bag.packet.demo and #Rules.catalog==12 and #Rules.order==12 and #Rules.customOrder==8)
    assert(#catalog.order==12 and #catalog.grades==6)
    if bagStart then
        waitFor(function()return bag.isOpen() and book:FindFirstChild("Binding") end)
    else
        assert(not bag.isOpen())
        if practice then
            for _,id in ipairs(Rules.catalog) do assert(root:FindFirstChild("Seed_"..id,true),"missing "..id) end
        end
        keyB()
    end
    local seen={}
    for _,id in ipairs(catalog.order) do
        local row=bag.packet.owned[id]
        assert(not seen[id] and row and row.xp==700 and row.tier==0 and row.effects and Rules.isPlayable(id),id)
        seen[id]=true
    end
    assert(bag.packet.owned.Pea.skin==2 and bag.packet.owned.Pea.skins.PeaCap)
    assert(list().Page.Text=="1 / 2" and list().Card_Pea and content():FindFirstChild("CapBadge",true))
    local function inspect(portrait)
        Storage.PlantBag:SetAttribute("Tall",portrait)
        bag.resize()
        Run.Heartbeat:Wait()
        for page=1,2 do
            local pane=list()
            assert(pane.Page.Text==page.." / 2")
            assert(pane.Page.TextBounds.X<=pane.Page.AbsoluteSize.X+1,"page width")
            for i=(page-1)*6+1,page*6 do
                local id=catalog.order[i]
                local card=assert(pane:FindFirstChild("Card_"..id),id)
                assert(card.AbsolutePosition.Y+card.AbsoluteSize.Y<=pane.Divider.AbsolutePosition.Y,"divider "..id)
                assert(card:FindFirstChild("View_"..id,true) and card.NamePlate.Species.Text==Rules.plants[id].name,"model "..id)
                if page==2 then assert(card.Quality.Label.Text=="待定") end
            end
            if page==1 then click(pane.NextPage.Press) else click(pane.PrevPage.Press) end
        end
    end
    inspect(true)
    inspect(false)
    click(list().Atlas.Press)
    click(list().NextPage.Press)
    click(list().Card_Boxer.Select)
    click(list().Owned.Press)
    assert(list().Card_Boxer and content().Greenhouse.Tag.Species.Text=="菜问")
    click(content().Rank3.Pick)
    bag.packet=nil
    click(content().Controls.Save.Press)
    waitFor(function()return bag.packet and bag.packet.saved end)
    keyB() keyB()
    assert(bag.packet.owned.Boxer.tier==3 and list().Page.Text=="2 / 2")
    click(content().Rank5.Pick)
    bag.packet=nil
    click(content().Controls.Save.Press)
    waitFor(function()return bag.packet and bag.packet.saved end)
    assert(bag.packet.owned.Boxer.tier==5 and bag.packet.owned.Pea.tier==0)
    print("ROSTER129 GRID PASS",practice,bagStart)
    if not bagStart then return "PASS 12 owned, normal entry, both layouts, two pages, save and restore" end
    click(list().PrevPage.Press)
    for i,id in ipairs(catalog.order) do
        if i==7 then click(list().NextPage.Press) end
        click(list()["Card_"..id].Select)
        assert(content().Greenhouse.Tag.Species.Text==Rules.plants[id].name)
        assert(content():FindFirstChild("View_"..id,true) and not content().Controls:FindFirstChild("Locked"))
        click(content().Controls.Try.Press)
        waitFor(function()return state.phase=="launch" end)
        assert(state.looks[1].tier==5 and state.choices[1]==id and state.looks[1].effects and not state.looks[1].quality)
        emit("launch",{heading=0,manual=false})
        waitFor(function()return state.phase=="fight" and state.time>.44 end)
        local court=workspace:FindFirstChild("DuelCourt_"..state.field.id)
        assert(state.balls[1].kind==id and court and court.Seat1:FindFirstChild(id=="Pea" and "PeaCap" or id),id)
        print("ROSTER129 PLAY",i,id,Rules.plants[id].name)
        emit("leave")
        waitFor(function()return state.phase=="garden" and not court.Parent end)
        keyB()
    end
    return "PASS 12 owned and playable, two pages, saved tier and equipped skin"
end
local ok,msg=pcall(runBagTest)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("ROSTER129 CLIENT",msg)
Storage.BagProbe:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("ROSTER129 RESULT",result)
if result==nil then task.wait(bagStart and 92 or 30) end
print("DONE")
