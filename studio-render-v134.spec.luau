local renderer=game.ReplicatedStorage.PlantModels
renderer.Source=renderer.Source:gsub('local mesh=assert%(assets:CreateEditableMesh%(%),"mesh budget"%)',[[
    local mesh=assets:CreateEditableMesh()
    if not mesh then warn("BUDGET134",name,source,staticAvailable,debug.traceback()) end
    assert(mesh,"mesh budget")
]])
local effects=game.ReplicatedStorage.SprayShapes
effects.Source=effects.Source:gsub('local mesh=assert%(assets:CreateEditableMesh%(%),"mesh budget"%)',[[
    local mesh=assets:CreateEditableMesh()
    if not mesh then warn("BUDGET134 spray",name) end
    assert(mesh,"mesh budget")
]])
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
    print("BAG134 SERVER",msg)
    test:EndTest(msg)
end)
task.delay(90,function() test:EndTest("TIMEOUT") end)
]=]
local leagueUI=game.ReplicatedStorage.GardenUI
leagueUI.Source="local clicks={}\n"..leagueUI.Source
leagueUI.Source=leagueUI.Source:gsub("e%.Activated:Connect%(click%)","clicks[e]=click e.Activated:Connect(click)")
leagueUI.Source=leagueUI.Source:gsub("local G={}","local G={testClick=function(b) assert(clicks[b],b:GetFullName())() end}")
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
    if practice then
        keyB()
        waitFor(function()return not bag.isOpen() end)
        local picker=assert(root:FindFirstChild("CandyForms",true))
        assert(picker.Visible and picker.Form1.Title.Text:find("草莓"))
        local press=require(Storage.GardenUI).testClick
        for _,i in ipairs({2,3,1}) do
            press(picker["Form"..i])
            waitFor(function() return bag.packet.owned.Pea.form==i end)
            assert(picker["Form"..i].Title.Text:find("✓"),"selection not active")
            assert(root:FindFirstChild("Seed_Pea",true):FindFirstChild("PeaCandy",true),"team portrait")
        end
        print("BAG134 TEAM READY")
        task.wait(7)
        keyB()
        waitFor(function()return bag.isOpen() end)
    end
    local seen={}
    for _,id in ipairs(catalog.order) do
        local row=bag.packet.owned[id]
        assert(not seen[id] and row and row.xp==700 and row.tier==0 and row.effects and Rules.isPlayable(id),id)
        seen[id]=true
    end
    assert(bag.packet.owned.Pea.skin==3 and bag.packet.owned.Pea.skins.PeaCap)
    assert(list().Page.Text=="1 / 2" and list().Card_Pea and content():FindFirstChild("Pastry",true))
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
    local function check(name)
        assert(content():FindFirstChild(name,true),name.." not in preview")
    end
    local selectForm=require(Storage.GardenUI).testClick
    check("SugarCurl")
    assert(content().Skin3.Rarity:FindFirstChild("Name").Text=="红")
    click(content().Skin2.Press)
    check("CapBadge")
    click(content().Skin1.Press)
    assert(not content():FindFirstChild("Pastry",true))
    click(content().Skin3.Press)
    print("BAG134 READY")
    task.wait(4)
    for i=1,3 do
        click(content().Greenhouse["Form"..i].Press)
        click(content().Rank1.Pick)
        check("SugarPearl")
        click(content().Greenhouse.Tag.PreviewMode.Press)
        check("CakeCrown")
        check("Peppermint")
        if i==2 then print("BAG134 CAKE") task.wait(6) end
        click(content().Rank5.Pick)
        check("SugarCurl")
        click(content().Controls.Effects.Toggle)
        check("SugarPearl")
        click(content().Controls.Effects.Toggle)
        click(content().Controls.Save.Press)
        waitFor(function()return bag.packet and bag.packet.saved and bag.packet.owned.Pea.form==i end)
        assert(bag.packet.owned.Pea.skin==3 and bag.packet.owned.Pea.tier==5)
    end
    print("BAG134 PREVIEW PASS")
    local picker=root:FindFirstChild("CandyForms",true)
    assert(picker,"missing picker")
    click(content().Controls.Try.Press)
    waitFor(function()return state.phase=="launch" end)
    assert(state.looks[1].form==3 and picker.Visible,"launch missing skin")
    selectForm(picker.Form2)
    waitFor(function() return state.looks[1].form==2 end)
    local court=workspace:FindFirstChild("DuelCourt_"..state.field.id)
    assert(court.Seat1.PeaCandy)
    print("BAG134 LAUNCH",picker.Visible,picker.Form2.Title.Text)
    task.wait(3)
    emit("launch",{heading=0,manual=false})
    waitFor(function()return state.phase=="fight" and state.time>.18 end)
    assert(not picker.Visible)
    emit("peaForm",1)
    task.wait(.4)
    assert(state.looks[1].form==2,"unsafe switch")
    emit("leave")
    waitFor(function()return state.phase=="garden" end)
    keyB()
    waitFor(function()return bag.isOpen() end)
    assert(bag.packet.owned.Pea.form==2,"not retained")
    return "PASS saved 3 forms, layout, previews, launch and lock"
end
local ok,msg=xpcall(runBagTest,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("BAG134 CLIENT",msg)
Storage.BagProbe:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("BAG134 RESULT",result)
if result==nil then task.wait(bagStart and 32 or 39) end
print("DONE")
