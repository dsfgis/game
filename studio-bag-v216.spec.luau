-- Only the Studio test copy is instrumented. The shipping startup is exercised.
local store=game.ReplicatedStorage
local test=game:GetService("StudioTestService")
local scripts=game.StarterPlayer.StarterPlayerScripts
Instance.new("RemoteEvent",store).Name="SolarResult"
local server=game.ServerScriptService.Duel
server.Source..=[=[

local solarTest=game:GetService("StudioTestService")
game.ReplicatedStorage.SolarResult.OnServerEvent:Once(function(_,msg)
    print("SOLAR SERVER",msg)
    solarTest:EndTest(msg)
end)
task.delay(74,function() solarTest:EndTest("TIMEOUT") end)
]=]
local bagModule=store.PlantBag
bagModule.Source=bagModule.Source:gsub("f.Activated:Connect%(fn%)",[=[
    f.Activated:Connect(fn)
    local tap=Instance.new("BindableEvent",f)
    tap.Name="Tap"
    tap.Event:Connect(fn)
]=])
scripts.DuelClient.Source..=[=[

task.defer(function()
    local function check(name,fn,seconds)
        local deadline=os.clock()+(seconds or 12)
        repeat task.wait(.042) until fn() or os.clock()>deadline
        assert(fn(),name.." timed out")
        print("SOLAR checked",name)
    end
    local function runTest()
        check("startup",function() return bag.isOpen() end,20)
        local book=gui.Parent:WaitForChild("PlantInventory",4)
        local function go(key,button)
            local item=assert(book:FindFirstChild(key,true),key)
            local f=button and item[button] or item.Press
            assert(f.Visible and f.AbsoluteSize.X>0,key)
            f.Tap:Fire()
            task.wait(.16)
        end
        check("inventory",function() return bag.isOpen() end)
        local function quality(id,word,code)
            if not book:FindFirstChild("Card_"..id,true) then go("NextPage") end
            local item=assert(book:FindFirstChild("Card_"..id,true))
            local function mark(obj)
                local panel=assert(obj:FindFirstChild("Quality",true),"quality missing "..id)
                assert(panel.Label.Text==word, id.." wrong grade "..panel.Label.Text)
                assert(panel.BackgroundColor3:ToHex():upper()==code, id.." wrong frame "..panel.BackgroundColor3:ToHex())
            end
            mark(item)
            go("Card_"..id,"Select")
            local panel=book:FindFirstChild("Detail",true)
            assert(panel:FindFirstChild("Species",true).Text==require(game.ReplicatedStorage.Combat).plants[id].name,"selected "..id)
            mark(panel)
            print("SOLAR grade",id,word,code)
        end
        quality("Frost","橙","B75518")
        quality("FirePea","紫","8045AD")
        go("Close")
        check("exit",function() return not bag.isOpen() end)
        return "Backpack auto-open, page, fire card, details, exit"
    end
    local ok,msg=xpcall(runTest,debug.traceback)
    game.ReplicatedStorage.SolarResult:FireServer((ok and "PASS " or "ERROR ")..tostring(msg))
end)
]=]
local finished=false
local conn=game:GetService("LogService").MessageOut:Connect(function(msg)
    if msg:match("^SOLAR SERVER ") then finished=true end
end)
local answer=test:ExecutePlayModeAsync({})
print("SOLAR TEST",answer)
if not answer then
    local limit=os.clock()+28
    repeat task.wait(.4) until finished or os.clock()>limit
end
conn:Disconnect()
