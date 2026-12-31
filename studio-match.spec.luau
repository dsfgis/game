-- Local Studio integration test. Only the temporary server seats the test
-- player by the practice stone. The packaged client and server still exchange
-- normal choose, launch, aim, damage and leave packets through PlantDuel.
local svc=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent")
probe.Name="PracticeCheck"
probe.Parent=game.ReplicatedStorage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[[
local test=game:GetService("StudioTestService")
local probe=Storage:WaitForChild("PracticeCheck")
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
        print("MATCHSERVER",result)
        test:EndTest(result)
    end
end)
task.delay(114,function() test:EndTest("TIMEOUT") end)
]]
-- In the temporary Play copy, simulate an unavailable image budget. The
-- regular surface suite independently checks the shared, full-resolution art.
local cover=game.StarterPlayer.StarterPlayerScripts:FindFirstChild("MeadowCover")
if cover then
    local source,n=cover.Source:gsub('local assets=game:GetService%("AssetService"%)',
        'local assets={CreateEditableImage=function() script:SetAttribute("TestedFallback",true) return nil end}')
    assert(n==1,"expected the meadow image service")
    cover.Source=source
end
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
-- The scripted aim below owns the pointer for this temporary Play run. A
-- physical click in the background would otherwise start a new aim gesture.
local isolated,bindings=client.Source:gsub("Input%.InputBegan:Connect%(beginInput%)",[[Input.InputBegan:Connect(function(event,used)
    if event.UserInputType~=Enum.UserInputType.MouseButton1 and event.UserInputType~=Enum.UserInputType.Touch then
        beginInput(event,used)
    end
end)]])
assert(bindings==1,"missing gameplay input binding")
client.Source=isolated
client.Source=client.Source.."\n"..[[
local probe=Storage:WaitForChild("PracticeCheck")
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
    if Storage:FindFirstChild("Meadow") then
        local cover=player.PlayerScripts:WaitForChild("MeadowCover",3)
        assert(cover and cover:GetAttribute("TestedFallback"),"image limit not simulated")
        local grass,stone=0,0
        for _,part in ipairs(workspace.Garden:GetChildren()) do
            if part.Name=="LawnCheck" then
                assert(part.Transparency==0 and part.LocalTransparencyModifier==0,"fallback hidden")
                grass+=1
            elseif part.Name=="PathSlab" then stone+=1
            elseif part.Name=="DuelBounds" then
                assert(not part:FindFirstChild("MeadowCover"),"unexpected cover without an image")
            end
        end
        assert(grass==540 and stone==380,"missing fallback geometry")
        print("FALLBACKCHECK PASS",grass,stone)
    end
    for _=1,6 do
        probe:FireServer("seat")
        task.wait(.55)
        if state.phase=="choose" then break end
    end
    awaitPhase("choose")
    assert(state.practice and state.seat==1,"practice admission")
    emit("choose","Pea")
    awaitPhase("launch")
    local f=state.field
    local stage=assert(workspace:FindFirstChild("DuelCourt_"..f.id),"court missing")
    task.wait(.65)
    emit("launch",.23)
    awaitPhase("fight")
    local cam=workspace.CurrentCamera
    local screen=cam:WorldToViewportPoint(Vector3.new(f.x+4,f.y+2.21,f.z+1.86))
    target(screen)
    local initial=assert(View.direction(),"aim not accepted")
    local seen,frames,angles,localHP,otherHP={},0,0,840,840
    local fired,total={},0
    local squadShots,squadTotal={},0
    local locked,elapsed=nil,os.clock()
    local afterRelease=0
    local tap=Input.InputBegan:Connect(function(event,used)
        if locked and (event.UserInputType==Enum.UserInputType.MouseButton1 or event.UserInputType==Enum.UserInputType.Touch) then
            afterRelease+=1
            print("PRACTICEINPUT",state.time,tostring(event.UserInputType),used)
        end
    end)
    local last
    repeat
        Run.RenderStepped:Wait()
        frames+=1
        assert(state.phase=="fight","lost match at "..tostring(state.phase))
        local first=state.balls[1]
        assert(special.Visible and specialTitle.Text:find("撒豆成兵"),"missing dedicated squad button")
        if not seen.pressed and Rules.canSquad(first) then
            assert(first.fired>=4 and #first.sprouts==4,"invalid first summon")
            seen.pressed=true
            beginInput({KeyCode=Enum.KeyCode.E,UserInputType=Enum.UserInputType.Keyboard},false)
            specialInput() -- duplicated before the next packet
        end
        if first.nextSquad then
            assert(#first.squadSeeds==4 and first.squadUsed,"missing server formation")
            if stage:FindFirstChild("SquadPea",true) then seen.squad=true end
        end
        if first.squadUsed and not first.nextSquad then
            assert(#first.sprouts==0 and not Rules.canSquad(first))
            seen.spent=specialHint.Text=="本场已用"
        end
        if first.aim~=last then angles+=1 last=first.aim end
        if state.time>.93 and not locked then
            release()
            locked=View.direction()
        end
        if locked then
            assert(View.direction()==locked,"aim moved after release at "..tostring(state.time)
                .." from "..tostring(locked).." to "..tostring(View.direction()).." inputs "..afterRelease)
        end
        for _,id in ipairs({"Seed","Cue_fire","Cue_hit","Cue_leaf","Cue_wallPea","JuiceFlash","Clipping"}) do
            if stage:FindFirstChild(id,true) then seen[id]=true end
        end
        for _,e in ipairs(state.events or {}) do
            if e.kind=="hit" and e.seat==2 then seen.hit=true end
            if e.kind=="fire" and e.seat==1 and e.burst and not fired[e.shotId] then
                fired[e.shotId]=true
                total+=1
                assert(e.burst==(total-1)%5+1,"duplicate burst")
            end
            if e.kind=="fire" and e.seat==1 and e.squad and not squadShots[e.shotId] then
                squadShots[e.shotId]=true
                squadTotal+=1
                assert(e.squad==squadTotal and not e.burst,"duplicate summon or mixed skills")
            end
            if e.kind=="contact" then seen.touch=true end
            if e.kind=="bounce" then seen["wall"..e.seat]=true end
        end
        assert(charge.Visible,"missing progress")
        if charge.Text:find("5 / 5") then seen.fifth=true end
        if life[1].flash then seen.defense=true end
        if first.burstIndex then
            assert(first.fired==0 and first.hits==0,"burst reset")
            seen.progress=charge.Text:find("反弹五连发")~=nil
        end
        localHP,otherHP=View.health(1),View.health(2)
        for i=1,2 do
            assert(life[i].hp.Text==string.format("%d / 840",View.health(i)),"HUD mismatch")
        end
    until state.time>9.3 or os.clock()-elapsed>16
    print("PRACTICE",frames,angles,localHP,otherHP,initial,locked,seen.Seed,seen.Cue_fire,
        seen.Cue_hit,seen.JuiceFlash,seen.Cue_leaf,seen.Clipping)
    tap:Disconnect()
    assert(state.time>9.3 and frames>20,"simulation stalled")
    assert(total>=5 and seen.progress,"missing five-pea volley or progress")
    assert(seen.pressed and seen.squad and seen.spent and squadTotal==9,"missing independent squad volley")
    assert(not stage:FindFirstChild("SquadPea",true),"seedlings leaked")
    print("PRACTICESQUAD PASS E and duplicate input, two waves of four and gold, spent indicator, cleanup")
    assert(seen.fifth and seen.defense,"missing fifth count or defender feedback")
    print("PRACTICEBURST PASS",total,"final count and defender cue")
    assert(seen.wall1 and seen.wall2 and seen.Cue_wallPea,"missing wall response in practice")
    print("PRACTICEWALL PASS both seats rebounded with an audible wall cue")
    assert(locked and angles>=3 and math.abs(initial-locked)>.015,"held point not replicated")
    assert(seen.Seed and seen.Cue_fire and seen.hit and seen.Cue_hit and otherHP<840,"missing shot feedback")
    assert(seen.touch and seen.Cue_leaf and seen.Clipping,"missing body or grass feedback")
    -- Let the same unmodified practice battle finish, including the last feedback
    -- and the result UI. Watch the real server verdict before leaving the court.
    local untilResult=os.clock()+91
    repeat
        Run.RenderStepped:Wait()
        assert(os.clock()<untilResult,"practice did not finish the KO and result")
        if state.phase=="fight" and state.time>16.5 then
            local pea=state.balls[1]
            if not seen.retry then emit("special",pea.aim) seen.retry=true end
            assert(pea.squadUsed and not pea.nextSquad and #pea.sprouts==0,"second use in same fight")
        end
    until state.phase=="result" and not waitingForHit and actions.Visible
    assert(state.result and not state.timeout and (state.balls[1].hp==0 or state.balls[2].hp==0),"expected a KO")
    print("PRACTICEEND PASS",state.time,state.result,state.balls[1].hp,state.balls[2].hp)
    emit("leave")
    awaitPhase("garden")
    assert(not root.Visible and not charge.Visible and not stage.Parent and View.direction()==nil,"exit cleanup")
    return "PASS practice, five-pea volley, aim replication, pea flight, impact, contact, walls, both HP displays, KO, result, exit"
end
local ok,result=pcall(play)
if not ok then result="CLIENT ERROR "..tostring(result) end
print("CourtPracticeCheck",result)
probe:FireServer("finish",result)
]]
print("CourtPracticeCheck START")
local result=svc:ExecutePlayModeAsync({audio=true})
print("CourtPracticeCheck RESULT",result)
if result==nil then task.wait(114) end
print("DONE")
