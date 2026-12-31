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
scripts.DuelClient.Source..=[=[

task.defer(function()
    local function check(name,fn,seconds)
        local deadline=os.clock()+(seconds or 12)
        repeat task.wait(.042) until fn() or os.clock()>deadline
        assert(fn(),name.." timed out")
        print("SOLAR checked",name)
    end
    local function runTest()
        check("fire stage",function() return take=="FirePea" and phase=="fight" end,20)
        check("double bank",function()
            for _,e in ipairs(pack.events) do if e.kind=="hit" and e.banks==2 then return true end end
        end)
        check("three rings",function() return pack.balls[2].sunRings==3 end)
        check("finisher",function() return phase=="result" and pack.result==1 end)
        assert(pack.balls[1].fireFinish.mode=="pierce" and pack.balls[1].fireFinish.banks==3)
        check("victory",function() return phase=="victory" end)
        return "Showcase completed"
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
