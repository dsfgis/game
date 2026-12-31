-- Run only against a temporary Studio play session. Hold two targets on
-- parallel tracks and fix four draws. All flight, hits, HUD, sound and
-- replication still use the packaged server and client.
local svc=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent")
probe.Name="ElementCheck"
probe.Parent=game.ReplicatedStorage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[[
local test=game:GetService("StudioTestService")
local original=Combat.new
local order={"ice","flame","blue","plain"}
local rolls=0
Combat.element=function()
    rolls+=1
    return order[rolls] or "plain"
end
Combat.new=function(choices,headings)
    local b=original(choices,headings)
    local a,d=b.balls[1],b.balls[2]
    a.x,a.y,a.vx,a.vy,a.aim=60,90,6,0,0
    d.x,d.y,d.vx,d.vy,d.nextShot=162,90,6,0,9.9
    return b
end
local probe=Storage:WaitForChild("ElementCheck")
probe.OnServerEvent:Connect(function(p,mode,result)
    if mode=="seat" then
        local c=assert(courts[1])
        if membership[p] then send(p) return end
        local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
        local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
        if not root or not h or h.Health<=0 then
            print("AWAIT CHARACTER",root,h,h and h.Health)
            return
        end
        outdoors[p]=true
        p.Character:PivotTo(CFrame.new(c.pad.Position+Vector3.new(0,4,0)))
        print("SEATCHECK",h.Health,(root.Position-c.pad.Position).Magnitude,c.phase)
        join(c,p,true)
        print("JOINCHECK",c.phase,membership[p]==c)
    elseif mode=="finish" then
        print("ELEMENTSERVER",result)
        test:EndTest(result)
    end
end)
task.delay(36,function() test:EndTest("TIMEOUT") end)
]]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[[
local probe=Storage:WaitForChild("ElementCheck")
local function awaitPhase(expected)
    local start=os.clock()
    repeat
        Run.Heartbeat:Wait()
        if state.phase==expected then return end
    until os.clock()-start>5
    error("expected "..expected.." received "..tostring(state.phase))
end
local function play()
    local player=Players.LocalPlayer
    local character=player.Character or player.CharacterAdded:Wait()
    assert(character:WaitForChild("HumanoidRootPart",10),"character missing")
    awaitPhase("house")
    task.wait(3)
    for _=1,6 do
        probe:FireServer("seat")
        task.wait(.55)
        if state.phase=="choose" then break end
    end
    awaitPhase("choose")
    assert(state.practice and state.seat==1,"practice admission")
    emit("choose","Double")
    awaitPhase("launch")
    local f=state.field
    local stage=assert(workspace:FindFirstChild("DuelCourt_"..f.id),"court missing")
    task.wait(.65)
    emit("launch",0)
    awaitPhase("fight")
    local marks,seen,ids={}, {},{}
    local expected={"ice","ice","flame","flame","blue","blue","plain","plain"}
    local damage={8,11,16,22,20,27.5,8,11}
    local required={"IceShard","ColdMist","FrostBreak","FireBloom","BlueFlare","Steam","Cue_freeze","Cue_peaTick","Cue_burn","Cue_blueBurn"}
    local cadence=Rules.plants.Double.interval
    -- The HUD switches to the new element on launch. Inspect each completed pair
    -- before that transition, including the gap needed for visible HP to settle.
    local function afterPair(index)
        local left=(index+1)*cadence-state.time
        if left<.04 or left>.255 then return false end
        assert(#marks==index*2 and state.balls[1].lastElement==expected[index*2],"incorrect active pair "..index)
        return true
    end
    local start=os.clock()
    repeat
        Run.RenderStepped:Wait()
        assert(state.phase=="fight","lost match")
        local a,d=state.balls[1],state.balls[2]
        assert(a.hp==896 and charge.Visible and life[1].hp.Text=="896 / 896","initial health and skill")
        for _,e in ipairs(state.events or {}) do
            if e.kind=="hit" and e.seat==2 and not ids[e.id] then
                ids[e.id]=true
                local index=#marks+1
                print("ELEMENT",index,e.element,e.doubleIndex,e.amount,e.boosted,e.thawed)
                assert(e.element==expected[index] and e.doubleIndex==2-index%2 and e.amount==damage[index],"wrong hit "..index)
                assert((e.boosted==true)==(index%2==0) and (e.thawed==true)==(index==3),"wrong effect "..index)
                marks[index]=e.amount
            end
        end
        for _,n in ipairs(required) do
            if not seen[n] and stage:FindFirstChild(n,true) then seen[n]=true end
        end
        if afterPair(1) then
            assert(d.iceUntil and math.abs(d.vx-4.5)<.001 and d.nextShot>11,"slow")
            assert(View.chilled(2) and life[2].title.Text:find("寒冰") and life[2].hp.Text=="821 / 840" and charge.Text:find("寒冰"),"cold HUD")
            seen.cold=true
        elseif afterPair(2) then
            assert(not d.iceUntil and math.abs(d.vx-6)<.001 and d.nextShot>9.9 and d.nextShot<10.4,"timers on thaw")
            assert(not View.chilled(2) and life[2].hp.Text=="783 / 840" and charge.Text:find("火焰") and charge.Text:find("2 倍"),"warm HUD")
            seen.warm=true
        elseif afterPair(3) then
            assert(life[2].hp.Text=="735.5 / 840" and charge.Text:find("蓝火") and charge.Text:find("2.5 倍",1,true),"blue HUD")
            seen.blue=true
        end
    until afterPair(4) or os.clock()-start>14
    assert(#marks==8 and seen.cold and seen.warm and seen.blue and life[2].hp.Text=="716.5 / 840" and charge.Text:find("普通"),"incomplete round")
    for _,n in ipairs(required) do assert(seen[n],"missing effect "..n) end
    emit("leave")
    awaitPhase("garden")
    assert(not root.Visible and not charge.Visible and not stage.Parent and View.direction()==nil,"exit cleanup")
    return "PASS four paired shots, 8 hits, slow, thaw, 3 elemental cues, particles, decimal HUD and cleanup"
end
local ok,result=pcall(play)
if not ok then result="CLIENT ERROR "..tostring(result) end
print("CourtElementCheck",result)
probe:FireServer("finish",result)
]]
print("CourtElementCheck START")
local result=svc:ExecutePlayModeAsync({audio=true})
print("CourtElementCheck RESULT",result)
-- Some Studio builds return before the test server reports its result.
if result==nil then task.wait(36) end
print("DONE")
