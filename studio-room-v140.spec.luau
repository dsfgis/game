-- Inspect the four main projectile pairs in the Studio client at two camera distances.
local test=game:GetService("StudioTestService")
local store=game.ReplicatedStorage
local probe=Instance.new("RemoteEvent")
probe.Name="SquadResult"
probe.Parent=store
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.SquadResult.OnServerEvent:Once(function(_,msg)
    print("SQUAD SERVER",msg)
    test:EndTest(msg)
end)
task.delay(94,function() test:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=[=[
local callbacks={}
local function wire(b,fn)
    callbacks[b]=fn
    b.Activated:Connect(fn)
end
]=]..client.Source:gsub("(%w+)%.Activated:Connect%(","wire(%1,").."\n"..[=[
local function testRoom()
    local function press(b)
        assert(callbacks[b],"no action "..b.Name)()
    end
    local function runOne(n,royal)
        assert(phase=="cards" and suit==n and high==royal and aceRow.Visible and not row.Visible,"wrong mode")
        local seen,hit,mark=false,false,false
        local deadline=os.clock()+6
        local scene=assert(workspace:FindFirstChild("DuelCourt_"..field.id))
        assert(scene:FindFirstChild("GiltLens",true),"missing outfit")
        while pack.time<1.26 do
            assert(os.clock()<deadline,"time stopped")
            if scene:FindFirstChild("AceCard_"..suits[n],true) then seen=true end
            if scene:FindFirstChild("BrokenSeal",true) then hit=true end
            if scene:FindFirstChild("SuitMark",true) then mark=true end
            run.Heartbeat:Wait()
        end
        assert(seen and mark and hit==royal,"incorrect shot, mark or exit "..n.." "..tostring(seen).." "..tostring(mark).." "..tostring(hit))
        assert(pack.shotId==2 and pack.balls[2].hp<pack.balls[2].maxHP,"missing attack")
        print("ROOM140",suits[n],high,pack.balls[2].hp)
    end
    runOne(1,true)
    local untilTime=os.clock()+4
    repeat run.Heartbeat:Wait() until suit==2 or os.clock()>untilTime
    assert(suit==2,"no cycle")
    press(loop)
    assert(not rotate)
    runOne(2,true)
    for j=3,4 do
        press(tabs[j])
        runOne(j,true)
    end
    press(mode)
    assert(not close)
    press(rank)
    runOne(4,false)
    press(mode)
    press(again)
    runOne(4,false)
    press(showcase)
    run.Heartbeat:Wait()
    assert(phase=="intro" and row.Visible and not aceRow.Visible,"missing original gallery")
    press(showcase)
    press(rank)
    press(tabs[1])
    runOne(1,true)
    return "PASS V140 close-up and court views, four suits, classic and royal, replay, hold, auto and original gallery"
end
local ok,msg=xpcall(testRoom,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("ROOM140",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(39) end
print("DONE")
