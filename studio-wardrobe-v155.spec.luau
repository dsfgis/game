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
    print("BAG155 SERVER",msg)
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
    assert(Rules.testRoster and bag.packet.demo and #Rules.catalog==12 and #Rules.order==6 and #Rules.customOrder==2)
    assert(#catalog.order==6 and #catalog.grades==6)
    if bagStart then
        waitFor(function()return bag.isOpen() and book:FindFirstChild("Binding") end)
    else
        assert(not bag.isOpen())
        if practice then
            for _,id in ipairs(Rules.catalog) do assert((root:FindFirstChild("Seed_"..id,true)~=nil)==Rules.isPlayable(id),"choose "..id) end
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
        print("BAG155 TEAM READY")
        task.wait(.6)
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
    assert(not list():FindFirstChild("NextPage") and list().Card_Pea and content():FindFirstChild("Pastry",true))
    local function inspect(portrait)
        Storage.PlantBag:SetAttribute("Tall",portrait)
        bag.resize()
        Run.Heartbeat:Wait()
        local c=content().Controls
        assert(c.Effects.Toggle.AbsolutePosition.X+c.Effects.Toggle.AbsoluteSize.X<c.SkinEffects.Toggle.AbsolutePosition.X,"overlap")
        assert(c.SkinEffects.Toggle.AbsolutePosition.X+c.SkinEffects.Toggle.AbsoluteSize.X<c.Try.AbsolutePosition.X,"try overlap")
        assert(c.SkinEffectsLabel.Text=="装扮特效" and c.SkinEffects.State.Text=="开")
        for _,id in ipairs(Rules.catalog) do
            local pane=list()
            local card=pane:FindFirstChild("Card_"..id)
            assert(Rules.isPlayable(id)==(card~=nil),"bag "..id)
            if card then
                assert(card:FindFirstChild("View_"..id,true) and card.NamePlate.Species.Text==Rules.plants[id].name,"model "..id)
                assert(card.AbsolutePosition.Y+card.AbsoluteSize.Y<=pane.Divider.AbsolutePosition.Y,"divider "..id)
            else assert(not bag.packet.owned[id]) end
        end
    end
    inspect(true)
    inspect(false)
    -- Begin at the first frame to cover late archive syncs.
    local function check(name)
        assert(content():FindFirstChild(name,true),name.." not in preview")
    end
    local selectForm=require(Storage.GardenUI).testClick
    check("SugarCurl")
    check("CandyLight")
    local current=content():FindFirstChild("Pod",true)
    assert(current:GetAttribute("SugarPaint")=="Pod1","no pod art")
    assert(content().Skin3.Rarity:FindFirstChild("Name").Text=="棱彩")
    assert(content().Skin3.Rarity:FindFirstChildOfClass("UIGradient"),"prism gradient")
    assert(catalog.grades[6].name=="棱彩" and catalog.quality.Pea==1 and catalog.quality.Double==3)
    click(list().Card_Double.Select)
    assert(not content().Controls.SkinEffects:FindFirstChild("Toggle"),"no outfit on base")
    click(content().Rank5.Pick)
    for i,id in ipairs({"plain","flame","ice","blue"}) do
        local rig=assert(content():FindFirstChild("DoubleFivePreview",true),"missing tier five pair")
        assert(rig:GetAttribute("Sample")==id and rig:FindFirstChild("DoubleFive_"..id),"wrong sample")
        local panel=assert(content():FindFirstChild("ElementPreview",true),"missing atlas panel")
        local strips=0
        for _,p in ipairs(panel:GetChildren()) do
            if p.Name=="Wake" and p:IsA("ImageLabel") then strips+=1 end
        end
        assert(strips==2,"missing wake images")
        local count=0
        for _,p in ipairs(rig:GetChildren()) do if p.Name=="DoubleFive_"..id then count+=1 end end
        assert(count==2,"expected two main shots")
        click(content().Greenhouse.Tag.PreviewMode.Press)
    end
    click(content().Controls.Effects.Toggle)
    assert(not content():FindFirstChild("DoubleFivePreview",true))
    click(content().Controls.Effects.Toggle)
    click(content().Rank4.Pick)
    assert(not content():FindFirstChild("DoubleFivePreview",true))
    click(content().Rank5.Pick)
    check("DoubleFivePreview")
    assert(bag.packet.owned.Double.skin==1 and bag.packet.owned.Double.skins.AceDouble and bag.packet.owned.Double.skins.AceDoubleA)
    click(content().Skin2.Press)
    assert(content().Skin2.Rarity:FindFirstChild("Name").Text=="红" and not content().Skin2.Rarity:FindFirstChildOfClass("UIGradient"),"red suit" )
    local costume=2
    local function pair(high,id)
        check("CrystalGlass")
        check("SilkTop")
        check("GiltLens")
        check(costume==3 and "PearlCape" or "CrimsonCape")
        local rig=assert(content():FindFirstChild("AcePreview",true),"preview missing")
        assert(rig:GetAttribute("Rank")== (costume==2 and "K" or "A"),"wrong print")
        if costume==3 then
            check("SapphireTie")
            check("PearlCape")
            check("SilverClover")
            local knot=assert(content():FindFirstChild("BlueKnot",true))
            assert(knot.Color.B>knot.Color.R and not content().Greenhouse:FindFirstChild("Form1"),"blue tie, no candy")
        else
            assert(not content():FindFirstChild("SapphireTie",true),"white suit on K")
        end
        assert(rig:GetAttribute("Royal")==high,"rank mismatch")
        if id then assert(rig:GetAttribute("Suit")==id,"suit mismatch") end
        local n=0
        for _,p in ipairs(rig:GetChildren()) do if p.Name=="FlyingAce" then n+=1 end end
        assert(n==2,"need two visible cards")
        assert(not content():FindFirstChild("DoubleFivePreview",true),"stock bleed")
    end
    assert(content().Skin3.Rarity:FindFirstChild("Name").Text=="红" and not content().Skin3.Rarity:FindFirstChildOfClass("UIGradient"),"red A")
    for i=2,3 do
    costume=i
    click(content()["Skin"..i].Press)
    waitFor(function()
        local cape=content():FindFirstChild(costume==2 and "CrimsonCape" or "PearlCape",true)
        return cape and cape:GetAttribute("ClothLive")
    end)
    for _,rank in ipairs({5,1,4,5}) do
        click(content()["Rank"..rank].Pick)
        for _,id in ipairs({"plain","flame","ice","blue"}) do
            pair(rank==5,id)
            click(content().Greenhouse.Tag.PreviewMode.Press)
        end
    end
    click(content().Controls.Effects.Toggle)
    pair(false)
    click(content().Controls.Effects.Toggle)
    pair(true)
    click(content().Controls.SkinEffects.Toggle)
    check("DoubleFivePreview")
    check(costume==2 and "CrimsonCape" or "PearlCape")
    assert(content().Controls.SkinEffects.State.Text=="关" and not content():FindFirstChild("AcePreview",true))
    click(content().Controls.Effects.Toggle)
    assert(not content():FindFirstChild("DoubleFivePreview",true) and not content():FindFirstChild("AcePreview",true))
    click(content().Controls.SkinEffects.Toggle)
    pair(false)
    click(content().Controls.Effects.Toggle)
    pair(true)
    end
    click(content().Skin1.Press)
    check("DoubleFivePreview")
    assert(not content():FindFirstChild("GiltLens",true))
    click(list().Card_Pea.Select)
    check("SugarCurl")
    print("BAG155 PASS prism label and four double previews")
    click(content().Skin2.Press)
    check("CapBadge")
    assert(not content().Controls.SkinEffects:FindFirstChild("Toggle"))
    click(content().Skin1.Press)
    local leak=content():FindFirstChild("Pastry",true)
    assert(not leak,"unexpected pastry after returning to stock "..(leak and leak:GetFullName() or ""))
    click(content().Skin3.Press)
    print("BAG155 READY")
    task.wait(.15)
    for i=1,3 do
        click(content().Greenhouse["Form"..i].Press)
        if i>1 then check("SherbetTwist") end
        click(content().Rank1.Pick)
        check("SugarPearl")
        click(content().Greenhouse.Tag.PreviewMode.Press)
        check("CakeCrown")
        check("Peppermint")
        if i==2 then print("BAG155 CAKE") task.wait(.15) end
        click(content().Rank5.Pick)
        check("SugarCurl")
        click(content().Controls.SkinEffects.Toggle)
        check("Pastry")
        check("RankFivePreview")
        assert(not content():FindFirstChild("CandyLight",true) and not content():FindFirstChild("SugarCurl",true))
        click(content().Greenhouse.Tag.PreviewMode.Press)
        check("FieldHelmet")
        click(content().Controls.SkinEffects.Toggle)
        check("SugarCurl")
        click(content().Controls.Effects.Toggle)
        check("SugarPearl")
        click(content().Controls.Effects.Toggle)
        local save=content().Controls.Save
        print("BAG155 SAVE",i,bag.packet.owned.Pea.form,bag.packet.owned.Pea.tier,save:FindFirstChildWhichIsA("TextLabel",true).Text)
        click(save.Press)
        waitFor(function()return bag.packet and bag.packet.saved and bag.packet.owned.Pea.form==i end)
        assert(bag.packet.owned.Pea.skin==3 and bag.packet.owned.Pea.tier==5)
    end
    print("BAG155 PREVIEW PASS")
    click(list().Card_Double.Select)
    costume=2
    click(content().Skin2.Press)
    click(content().Rank5.Pick)
    pair(true)
    click(content().Controls.Save.Press)
    waitFor(function() return bag.packet.saved and bag.packet.owned.Double.skin==2 end)
    costume=3
    click(content().Skin3.Press)
    pair(true)
    click(content().Controls.SkinEffects.Toggle)
    click(content().Controls.Save.Press)
    waitFor(function() return bag.packet.saved and bag.packet.owned.Double.skin==3 and not bag.packet.owned.Double.skinEffects end)
    assert(bag.packet.owned.Pea.skinEffects and bag.packet.owned.Double.effects)
    check("DoubleFivePreview")
    keyB()
    keyB()
    waitFor(function()return bag.isOpen() end)
    assert(content().Controls.SkinEffects.State.Text=="关")
    click(content().Controls.SkinEffects.Toggle)
    pair(true)
    click(content().Controls.Save.Press)
    waitFor(function() return bag.packet.saved and bag.packet.owned.Double.skinEffects and bag.packet.owned.Double.tier==5 end)
    click(content().Controls.SkinEffects.Toggle)
    click(content().Controls.Try.Press)
    waitFor(function()return state.phase=="launch" end)
    assert(state.looks[1].skin==3 and not state.looks[1].form and state.looks[1].tier==5 and state.looks[1].skinEffects==false and state.looks[1].effects,"launch missing formal wear")
    local court=workspace:FindFirstChild("DuelCourt_"..state.field.id)
    assert(court.Seat1:FindFirstChild("GiltLens",true),"monocle")
    local cape=court.Seat1:FindFirstChild("PearlCape",true)
    local tie=court.Seat1:FindFirstChild("SapphireTie",true)
    local tailor=require(Storage.AceWear)
    print("GEOMETRY AT LAUNCH",tailor.ready, cape and cape.ClassName, tie and tie.ClassName)
    waitFor(function()
        cape=court.Seat1:FindFirstChild("PearlCape",true)
        tie=court.Seat1:FindFirstChild("SapphireTie",true)
        return cape and cape:IsA("MeshPart") and tie and tie:IsA("MeshPart")
    end)
    waitFor(function() return cape:GetAttribute("ClothLive") end)
    print("GEOMETRY FINAL",tailor.ready,cape.ClassName,tie.ClassName)
    emit("launch",{heading=0,manual=false})
    waitFor(function()return state.phase=="fight" and state.time>1.35 end)
    assert(court.Seat1:FindFirstChild("FobChain",true) and court.Seat1:FindFirstChild("SilkTop",true))
    emit("leave")
    waitFor(function()return state.phase=="garden" end)
    keyB()
    waitFor(function()return bag.isOpen() end)
    assert(bag.packet.owned.Double.skin==3 and bag.packet.owned.Pea.form==3 and bag.packet.owned.Double.skinEffects==false,"saved looks")
    return "PASS live wardrobe cloth and practice cape, red K + A formal suits, blue tie, cape, prism candy, all four pairs, rank and effects toggle, stock, candy, layout, save and practice"
end
local ok,msg=xpcall(runBagTest,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("BAG155 CLIENT",msg)
Storage.BagProbe:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("BAG155 RESULT",result)
if result==nil then task.wait(95) end
print("DONE")
