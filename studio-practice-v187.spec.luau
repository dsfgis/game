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
        check("seed",function() return state.phase=="choose" and root:FindFirstChild("Seed_FirePea",true) end,20)
        task.wait(.51)
        local card=root:FindFirstChild("Seed_FirePea",true)
        assert(state.practice and card.Visible and card.AbsoluteSize.X>0 and card.AbsoluteSize.Y>0)
        local bounds=root.AbsolutePosition+root.AbsoluteSize
        assert(card.AbsolutePosition.X+card.AbsoluteSize.X<=bounds.X+1 and card.AbsolutePosition.Y+card.AbsoluteSize.Y<=bounds.Y+1)
        local book=gui.Parent:WaitForChild("PlantInventory",4)
        local function go(key,button)
            local item=assert(book:FindFirstChild(key,true),key)
            local f=button and item[button] or item.Press
            assert(f.Visible and f.AbsoluteSize.X>0,key)
            f.Tap:Fire()
            task.wait(.16)
        end
        bag.input({KeyCode=Enum.KeyCode.B},false)
        check("inventory",function() return bag.isOpen() end)
        if not book:FindFirstChild("Card_FirePea",true) then go("NextPage") end
        go("Card_FirePea","Select")
        check("name",function() return book:FindFirstChild("Detail",true):FindFirstChild("Species",true).Text=="火焰豌豆射手" end)
        go("Close")
        emit("team",{quick=true,player="FirePea",bot="Pea",level=1})
        check("launch",function() return state.phase=="launch" end)
        assert(state.choices[state.seat]=="FirePea")
        emit("launch",{heading=0,manual=true,bringBean=true})
        check("fight",function() return state.phase=="fight" and special.Visible end)
        local function me() return state.balls[state.seat] end
        assert(me().maxHP==784 and me().manual and specialTitle.Text:find("烈阳禁环"))
        check("ready",function() return state.time>me().nextShot end)
        emit("trigger",{angle=.5,down=true})
        check("hold",function() return me().fireSince and state.time-me().fireSince>=1.2 end)
        assert(me().series==0 and math.abs(me().pace-.45)<.0001)
        emit("trigger",{angle=0,down=false})
        check("release",function() return me().series==1 and me().fireStage==3 and not me().fireSince end)
        specialInput()
        check("salvo",function() return me().sunUsed and me().series==4 end)
        emit("fireMode",false)
        check("automatic",function() return me().series>=5 and me().fireStage==1 end)
        return "Local Studio picker, bag, server launch, hold, release, ultimate, auto"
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
    local limit=os.clock()+124
    repeat task.wait(.4) until finished or os.clock()>limit
end
conn:Disconnect()
