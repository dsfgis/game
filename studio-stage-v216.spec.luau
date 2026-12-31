-- Local, unsaved Studio exercise of both player and spectator presentation.
local test=game:GetService("StudioTestService")
local store=game.ReplicatedStorage
local result=Instance.new("RemoteEvent",store)
result.Name="FrostResult"
local scripts=game.StarterPlayer.StarterPlayerScripts
for _,o in ipairs(game:GetDescendants()) do
    if o:IsA("LuaSourceContainer") and (o:IsDescendantOf(store) or o:IsDescendantOf(scripts) or o:IsDescendantOf(game.ServerScriptService)) then
        local f,why=loadstring(o.Source)
        assert(f,o.Name.." "..tostring(why))
    end
end
print("FROST compiled")
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.FrostResult.OnServerEvent:Once(function(_,msg) print("FROST SERVER",msg) test:EndTest(msg) end)
task.delay(145,function() test:EndTest("TIMEOUT") end)
]=]
local app=scripts.DuelClient
local live=app.Source
live=live:gsub("local function roll%(now%)",[=[local function roll(now)
    local _,one=cast.ready("Frost",1)
    local _,two=cast.ready("Frost",2)
    local _,day=gardenEffects.ready("Dawn")
    local _,night=gardenEffects.ready("Night")
    print("STAGE gate",winter,math.floor(1000*(now-pendingAt)),one,day,two,night,prepared())
]=])
live=live:gsub("o.Parent=parent", [=[
    if name=="WinterForm" or name=="TorchTier" then
        local e=Instance.new("BindableEvent",o)
        e.Name="Tap"
    end
    o.Parent=parent
]=])
live=live:gsub("frostForm.Activated:Connect","frostForm.Tap.Event:Connect"):gsub("torchTier.Activated:Connect","torchTier.Tap.Event:Connect")
app.Source=live..[=[
task.spawn(function()
    local function runTest()
        local function untilSeen(name,fn,seconds)
            local t=os.clock()
            repeat task.wait(.058) until fn() or os.clock()-t>seconds
            assert(fn(),name.." during "..phase)
            print("STAGE",name)
        end
        assert(take=="Frost" and looks[1].form==1 and looks[1].tier==5 and frostForm.Visible)
        untilSeen("day",function() return phase=="fight" end,17)
        local _,one=cast.ready("Frost",1)
        local _,day=gardenEffects.ready("Dawn")
        print("STAGE first volley",one,day)
        assert(one and day,"white form started before geometry and optics were ready")
        frostForm.Tap:Fire()
        untilSeen("night",function() return looks[1].form==2 and phase=="fight" end,17)
        local _,two=cast.ready("Frost",2)
        local _,night=gardenEffects.ready("Night")
        print("STAGE second volley",two,night)
        assert(two and night,"night started before geometry and optics were ready")
        torchTier.Tap:Fire()
        untilSeen("rank one",function() return looks[1].form==2 and looks[1].tier==1 end,2)
        frostForm.Tap:Fire()
        untilSeen("native",function() return looks[1].skin==1 and not looks[1].form end,2)
        frostForm.Tap:Fire()
        untilSeen("returned",function() return looks[1].skin==2 and looks[1].form==1 end,2)
        torchTier.Tap:Fire()
        untilSeen("rank five",function() return looks[1].tier==5 and phase=="fight" end,17)
        untilSeen("permanent",function() return pack and pack.balls[1].frostUsed end,18)
        untilSeen("three",function() return pack.balls[1].echo~=nil end,7)
        untilSeen("show finish",function() return phase=="result" end,38)
        assert(pack.result==1 and pack.balls[1].frostImages~=nil,"missing end count")
        print("SHOW images",pack.balls[1].frostImages,pack.time)
        local since=workspace:GetServerTimeNow()-start
        assert(since<.42,"entered result late")
        task.wait(2.36-since)
        assert(phase=="result","result returned too soon")
        untilSeen("victory after lake",function() return phase=="victory" end,1.35)
        assert(workspace:GetServerTimeNow()-start>=2.79,"early victory")
        return "PASS Showcase controls, owner forms, three plants and finish"
    end
    local ok,msg=xpcall(runTest,debug.traceback)
    storage.FrostResult:FireServer(ok and msg or "ERROR "..tostring(msg))
end)
]=]
local finished=false
local watch=game:GetService("LogService").MessageOut:Connect(function(message)
    if string.match(message,"^FROST SERVER ") then finished=true end
end)
local answer=test:ExecutePlayModeAsync({})
print("STAGE TEST",answer)
if not answer then
    local limit=os.clock()+156
    repeat task.wait(.5) until finished or os.clock()>=limit
end
watch:Disconnect()
