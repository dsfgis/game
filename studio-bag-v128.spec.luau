-- Instrument the actual GUI callbacks in the test runner only.
local test=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent",game.ReplicatedStorage)
probe.Name="BagProbe"
local server=game.ServerScriptService.Duel
local demo=server.Source:find("local bagDemo = RunService:IsStudio()",1,true)~=nil
-- Only the second bout has a staged ending. Exercise the normal result and award path.
if demo then
    server.Source=server.Source:gsub("Combat%.step%(b,1/60%)",[=[
        Combat.step(b,1/60)
        if b.balls[1].kind=="Nut" and b.time>.45 then b.balls[2].hp=0 b.result=1 end
    ]=])
end
local ui=game.ReplicatedStorage.PlantBag
ui.Source="local clicks={}\n"..ui.Source
ui.Source=ui.Source:gsub("f%.Activated:Connect%(fn%)","clicks[f]=fn f.Activated:Connect(fn)")
ui.Source=ui.Source:gsub("local ui={}","local ui={click=function(f) assert(clicks[f],f:GetFullName())() end}")
ui.Source=ui.Source:gsub("local portrait=sz.X<sz.Y%*1%.04","local portrait=script:GetAttribute('Tall') or sz.X<sz.Y*1.04")
ui.Source=ui.Source:gsub("hit%(entry,", "ui.resize=resize hit(entry,")
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.BagProbe.OnServerEvent:Once(function(p,msg)
    print("BAG128 SERVER",msg)
    test:EndTest(msg)
end)
task.delay(54,function() test:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source:gsub("bag%.receive%(v%)","bag.packet=v bag.receive(v)")
client.Source=client.Source.."\nlocal demo="..tostring(demo).."\n"..[=[
local function runBagTest()
    local function waitFor(f)
        local start=os.clock()
        while not f() do
            if os.clock()-start>13 then error("timeout "..tostring(state.phase)) end
            Run.Heartbeat:Wait()
        end
    end
    waitFor(function() return state.phase=="house" and bag.packet end)
    local screen=gui.Parent.PlantInventory
    local book=screen.Curtain.Book
    local function content() return book.Binding.Detail.Content end
    local function list() return book.Binding.Collection end
    local function click(button)
        bag.click(button)
        Run.Heartbeat:Wait()
    end
    local function keyB() assert(bag.input({KeyCode=Enum.KeyCode.B},false)) end
    assert(bag.packet.demo==demo)
    if not demo then
        assert(not next(bag.packet.owned) and not bag.isOpen())
        click(screen.OpenBag.Press)
        assert(list().EmptyTitle and not list():FindFirstChild("Card_Pea"))
        click(list().Browse.Press)
        assert(content().Controls.Locked and not content().Controls:FindFirstChild("Save"))
        click(content().Rank5.Pick)
        click(content().Skin2.Press)
        assert(content():FindFirstChild("CapBadge",true) and content().Greenhouse.Caption.Preview.Text:find("5"))
        click(content().Greenhouse.Tag.PreviewMode.Press)
        assert(content():FindFirstChild("WhiteStar",true))
        assert(not content().Controls:FindFirstChild("Save"))
        bag.packet=nil
        emit("bagSave",{id="Pea",tier=5,skin=2,effects=true,xp=700})
        waitFor(function()return bag.packet end)
        assert(not bag.packet.saved and not next(bag.packet.owned))
        keyB()
        assert(not bag.isOpen())
        return "PASS empty production bag, atlas and locked previews, rejected unowned save, exit"
    end
    waitFor(function()return bag.isOpen() and book:FindFirstChild("Binding") end)
    task.wait(.5)
    assert(content():FindFirstChild("CapBadge",true) and content().Greenhouse.Tag.Loadout.Text:find("棒球帽"))
    assert(content():FindFirstChild("Spark2",true) and not content():FindFirstChild("Spark3",true))
    for _,id in ipairs({"Melon","Nut","Torch","Husk","Pea","Double"}) do
        click(list()["Card_"..id].Select)
        local q=require(Storage.PlantBook).grades[require(Storage.PlantBook).quality[id]]
        local title=content().Greenhouse.Tag
        assert(title.Quality.Label.Text==q.name and title.Species.Text==Rules.plants[id].name)
        assert(content():FindFirstChild("Spark"..q.sparks,true))
        assert(not content():FindFirstChild("Spark"..(q.sparks+1),true))
        print("BAG128 GRADE",id,q.name,q.sparks)
    end
    click(content().Rank5.Pick)
    assert(not content().Controls.Save:FindFirstChild("Press") and content().Greenhouse.Caption.Preview.Text:find("5"))
    click(content().Controls.Effects.Toggle)
    assert(content().Controls.Effects.State.Text=="关")
    click(content().Follow.Press)
    click(content().Rank2.Pick)
    assert(not content():FindFirstChild("Skin2"))
    click(content().Controls.Save.Press)
    waitFor(function() return bag.packet.saved end)
    local r=bag.packet.owned.Double
    assert(r.xp==320 and r.tier==2 and r.skin==1 and not r.effects)
    keyB()
    keyB()
    assert(content().Greenhouse.Tag.Loadout.Text:find("2") and content().Greenhouse.Tag.Earned.Text:find("3"))
    Storage.PlantBag:SetAttribute("Tall",true)
    bag.resize()
    Run.Heartbeat:Wait()
    assert(book.Binding.Collection.AbsolutePosition.Y+book.Binding.Collection.AbsoluteSize.Y<=book.Binding.Detail.AbsolutePosition.Y)
    Storage.PlantBag:SetAttribute("Tall",false)
    bag.resize()
    click(list().Card_Pea.Select)
    click(content().Skin1.Press)
    assert(not content():FindFirstChild("CapBadge",true))
    bag.packet=nil
    click(content().Controls.Save.Press)
    waitFor(function()return bag.packet and bag.packet.saved end)
    assert(bag.packet.owned.Pea.skin==1 and bag.packet.owned.Pea.xp==700)
    click(content().Skin2.Press)
    click(book.Binding.Header.Glow.Press)
    assert(not content():FindFirstChild("Spark1",true) and content():FindFirstChild("CapBadge",true))
    click(content().Greenhouse.Tag.PreviewMode.Press)
    assert(content():FindFirstChild("WhiteStar",true))
    click(content().Controls.Try.Press)
    waitFor(function()return state.phase=="launch" end)
    assert(state.looks[1].tier==5 and state.looks[1].skin==2 and not state.looks[1].quality)
    assert(not bag.isOpen())
    emit("launch",{heading=0,manual=true})
    waitFor(function()return state.phase=="fight" and state.time>.25 end)
    local court=workspace:FindFirstChild("DuelCourt_"..state.field.id)
    local style=assert(court.Seat1:FindFirstChild("PeaCap"))
    local badge=assert(style:FindFirstChild("CapBadge",true))
    assert(style:FindFirstChild("Cap",true) or style:FindFirstChild("HatBill",true))
    assert(not style:FindFirstChildWhichIsA("PointLight",true) and not style:FindFirstChild("Stardust"))
    assert(not court.Seat2:FindFirstChild("CapBadge",true))
    assert((style.Root.Position-badge.Position).Magnitude<5)
    assert(not court:FindFirstChild("FieldHelmet",true) and state.looks[1].effects)
    emit("fireMode",false)
    waitFor(function()return court:FindFirstChild("LimeCore",true) end)
    waitFor(function()return state.balls and Rules.canSquad(state.balls[1]) end)
    specialInput()
    waitFor(function()return court.Seat1:FindFirstChild("FieldHelmet",true) end)
    assert(not court.Seat2:FindFirstChild("FieldHelmet",true))
    assert(court.Seat1:FindFirstChild("WhiteStar",true))
    assert(court.Seat1:FindFirstChild("CapBadge",true).LocalTransparencyModifier==1)
    waitFor(function()return not court.Seat1:FindFirstChild("FieldHelmet",true) end)
    local crest=court.Seat1:FindFirstChild("CrownLeaf",true)
    assert(crest and crest.LocalTransparencyModifier==0 and court.Seat1:FindFirstChild("CapBadge",true).LocalTransparencyModifier==0)
    print("BAG128 MATCH PASS tier 5, auto shot, 4 sprouts, special, helmet, skin restored")
    emit("leave")
    waitFor(function()return not court.Parent end)
    waitFor(function()return state.phase=="garden" end)
    keyB()
    click(list().Card_Nut.Select)
    assert(bag.packet.owned.Nut.xp==240 and content().Greenhouse.Tag.Earned.Text:find("2"))
    click(content().Controls.Try.Press)
    waitFor(function()return state.phase=="launch" end)
    assert(state.looks[1].tier==2 and state.looks[1].skin==1)
    emit("launch",{heading=0,manual=true})
    waitFor(function()return state.phase=="result" end)
    assert(state.earned.id=="Nut" and state.earned.xp==30 and state.earned.up and state.earned.rank==3)
    task.wait(.35)
    emit("sync")
    task.wait(.25)
    assert(bag.packet.owned.Nut.xp==270 and bag.packet.owned.Pea.xp==700 and bag.packet.owned.Double.xp==320)
    assert(bag.packet.owned.Pea.skin==2)
    return "PASS qualities, layouts, tier switch, PeaCap on/off, no quality in battle, Nut +30 once to tier 3"
end
local ok,msg=pcall(runBagTest)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("BAG128 CLIENT",msg)
Storage.BagProbe:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("BAG128 RESULT",result)
if result==nil then task.wait(56) end
print("DONE")
