-- Instrument the actual GUI callbacks in the test runner only.
local test=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent",game.ReplicatedStorage)
probe.Name="BagProbe"
local server=game.ServerScriptService.Duel
-- Enter the non-Studio branch only in the local harness.
local harvest=game.ReplicatedStorage.Harvest
local replacement,changed=harvest.Source:gsub("C%.testRoster=script[^\n]+","C.testRoster=false")
assert(changed==1)
harvest.Source=replacement
local ui=game.ReplicatedStorage.PlantBag
ui.Source="local clicks={}\n"..ui.Source
ui.Source=ui.Source:gsub("f%.Activated:Connect%(fn%)","clicks[f]=fn f.Activated:Connect(fn)")
ui.Source=ui.Source:gsub("local ui={}","local ui={click=function(f) assert(clicks[f],f:GetFullName())() end}")
ui.Source=ui.Source:gsub("local portrait=sz.X<sz.Y%*1%.04","local portrait=script:GetAttribute('Tall') or sz.X<sz.Y*1.04")
ui.Source=ui.Source:gsub("hit%(entry,", "ui.resize=resize hit(entry,")
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.BagProbe.OnServerEvent:Once(function(p,msg)
    print("RELEASE129 SERVER",msg)
    test:EndTest(msg)
end)
task.delay(54,function() test:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source:gsub("bag%.receive%(v%)","bag.packet=v bag.receive(v)")
client.Source=client.Source.."\n"..[=[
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
    assert(not bag.packet.demo and #Rules.order==6 and #require(Storage.PlantBook).order==6)
    do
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

end
local ok,msg=pcall(runBagTest)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("RELEASE129 CLIENT",msg)
Storage.BagProbe:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("RELEASE129 RESULT",result)
if result==nil then task.wait(27) end
print("DONE")
