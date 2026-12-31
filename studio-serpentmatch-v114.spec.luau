-- This hook is loaded only by the Studio CLI. The place keeps its real controllers.
local test=game:GetService("StudioTestService")
local storage=game:GetService("ReplicatedStorage")
local probe=Instance.new("RemoteEvent")
probe.Name="SerpentMatchCheck"
probe.Parent=storage
local server=game.ServerScriptService.Duel
-- Read both positions on the exact simulation tick, before snapshot throttling.
local checked,steps=server.Source:gsub("Combat%.step%(b,1/60%)",[=[
local previous=b.eventId
Combat.step(b,1/60)
if b.eventId>previous then
    for _,e in ipairs(b.events) do
        if e.id>previous and e.fx=="PearlFall" then
            local x,y=b.balls[1],b.balls[2]
            assert(math.abs(e.x-(x.x+y.x)/2)<1e-6 and math.abs(e.y-(x.y+y.y)/2)<1e-6)
            print("MIDPOINT114",e.index,e.x,e.y)
        end
    end
end
]=])
assert(steps==1)
server.Source=checked
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.SerpentMatchCheck.OnServerEvent:Once(function(_,value)
    print("SERPENT SERVER",value)
    test:EndTest(value)
end)
task.delay(65,function() test:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[=[
local function check()
    local function waitUntil(pred,description,timeout)
        local start=os.clock()
        while not pred() do
            if os.clock()-start>(timeout or 16) then error(description.." in "..tostring(state.phase)) end
            Run.Heartbeat:Wait()
        end
    end
    waitUntil(function() return state.phase=="choose" end,"join")
    emit("choose","Torch")
    waitUntil(function() return state.phase=="launch" end,"choose")
    emit("launch",{heading=.49,manual=false})
    waitUntil(function() return state.phase=="fight" and serpentPanel.button.Visible end,"launch")
    assert(steer.Visible,"turn missing")
    local function press()
        beginInput({KeyCode=Enum.KeyCode.E,UserInputType=Enum.UserInputType.Keyboard},false)
    end
    press()
    local stage=assert(workspace:FindFirstChild("DuelCourt_"..state.field.id))
    local seen={}
    local warnings={}
    local expectedParts={"SerpentBlaze","SerpentFlow","SerpentCurrent","SerpentPearl","SerpentPlume","RestoringLight","BurningTail","Detonation"}
    local last,cast,count,level,gifts,slam=0,0,0,0,0,0
    local function inspect()
        assert(state.phase=="fight","early exit")
        local b=state.balls[state.seat]
        if b.serpentUsed and not seen.active then
            seen.active=true
            assert(not serpentPanel.button.AutoButtonColor)
            press()
            emit("special",0)
        end
        local d=b.serpent
        if d then
            assert(d.speed>=80 and d.speed<=160)
            seen[d.phase]=true
            if d.phase=="rise" or d.phase=="dive" then assert(not d.available) end
            assert(#d.path==24 and d.level>=level and d.gifts>=gifts and d.gifts<=3 and d.level<=5)
            level,gifts=d.level,d.gifts
        end
        for _,e in ipairs(state.events) do
            if e.id>last then
                last=e.id
                if e.seat==state.seat then
                    if e.fx=="SerpentCall" then cast=cast+1 end
                    if e.fx=="SerpentDive" then seen.mark=e end
                    if e.fx=="SerpentCrash" then
                        slam=slam+1
                        assert(seen.mark and e.x==seen.mark.x and e.y==seen.mark.y)
                    end
                    if e.fx=="PearlFall" then warnings[e.index]=e end
                    if e.fx=="PearlBurst" then
                        count=count+1
                        assert(e.index==count,"landing order")
                        local w=assert(warnings[count],"missing warning")
                        assert(w.x==e.x and w.y==e.y,"landing drift")
                    end
                end
            end
        end
        assert(not stage:FindFirstChild("PearlWarning",true) and not stage:FindFirstChild("DragonWarning",true),"unexpected friendly warning")
        if stage:FindFirstChild("DragonCrater",true) then seen.crater=true end
        if stage:FindFirstChild("DragonPulse",true) then seen.spread=true end
        if stage:FindFirstChild("PitHeart",true) then seen.trace=true end
        for _,name in ipairs(expectedParts) do
            if not seen[name] and stage:FindFirstChild(name,true) then seen[name]=true end
        end
        return b.serpentUsed and not d and state.time>18.5
    end
    waitUntil(inspect,"timeout",30)
    print("SERPENT114",cast,count,level,gifts,seen.hunt,seen.rise,seen.dive,slam)
    assert(slam==1 and seen.rise and seen.dive and seen.crater and seen.spread and seen.trace and (level<5 or seen.hunt))
    assert(not workspace.CurrentCamera:FindFirstChild("SerpentDusk"))
    for _,name in ipairs(expectedParts) do
        assert(seen[name],"missing "..name)
    end
    assert(cast==1 and count==5 and level>0)
    press()
    task.wait(.25)
    assert(not state.balls[state.seat].serpent)
    for _,p in ipairs(stage:GetDescendants()) do
        if p.Name:match("^Serpent") and p:IsA("BasePart") then assert(p.Transparency==1,p.Name) end
    end
    emit("leave")
    waitUntil(function() return not stage.Parent end,"cleanup")
    return "PASS live practice, E, duplicate protection, five midpoints, rise, dive, fixed slam, radial energy and fire pit, no friendly rings, exit"
end
local ok,msg=pcall(check)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SerpentMatchCheck",msg)
Storage.SerpentMatchCheck:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SERPENTMATCH RESULT",result)
if result==nil then task.wait(67) end
print("DONE")
