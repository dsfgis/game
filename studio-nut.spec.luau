-- Studio-only practice test. Freeze the practice opponent, serve a pea from
-- the same side on request, and use the live client controls and server rules.
local svc=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent")
probe.Name="NutCheck"
probe.Parent=game.ReplicatedStorage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[[
local test=game:GetService("StudioTestService")
local original=Combat.new
local function lineUp(b)
    local a,d=b.balls[1],b.balls[2]
    a.x,a.y,a.vx,a.vy=52,90,0,0
    if d.stunUntil then d.stunVX,d.stunVY=0,0 end
    d.x,d.y,d.vx,d.vy,d.nextShot=182,90,0,0,math.huge
end
Combat.new=function(choices,headings)
    local b=original(choices,headings)
    lineUp(b)
    return b
end
local probe=Storage:WaitForChild("NutCheck")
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
    elseif mode=="reset" then
        lineUp(membership[p].battle)
    elseif mode=="ram" then
        local b=membership[p].battle
        lineUp(b)
        b.balls[2].x=72 -- exactly 20 units
    elseif mode=="strike" then
        local b=membership[p].battle
        local a=b.balls[1]
        b.shotId+=1
        table.insert(b.shots,{owner=2,id=b.shotId,x=a.x+7,y=a.y,vx=-180,vy=0,born=b.time})
    elseif mode=="finish" then
        print("NUTSERVER",result)
        test:EndTest(result)
    end
end)
task.delay(36,function() test:EndTest("TIMEOUT") end)
]]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[[
local probe=Storage:WaitForChild("NutCheck")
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
    emit("choose","Nut")
    awaitPhase("intro")
    local f=state.field
    local stage=assert(workspace:FindFirstChild("DuelCourt_"..f.id),"court missing")
    local introAt=state.showAt
    local seal=false
    while state.phase=="intro" do
        Run.RenderStepped:Wait()
        seal=seal or stage:FindFirstChild("BlueSeal",true)~=nil
        if workspace:GetServerTimeNow()-introAt>3 then error("stuck in intro") end
    end
    assert(seal,"entry seal")
    awaitPhase("launch")
    task.wait(.22)
    assert(not stage:FindFirstChild("BlueSeal",true),"seal should fade")
    for _,id in ipairs({"flame","ice","thunder"}) do
        local orb=assert(stage:FindFirstChild("Orb_"..id,true),id)
        assert(orb:FindFirstChild("Core") and orb:FindFirstChild("OrbTrail"),"trail")
    end
    print("ORBENTRY PASS")
    emit("launch",0)
    awaitPhase("fight")
    local function waitFor(condition,reason)
        local t=os.clock()
        repeat
            Run.RenderStepped:Wait()
            if condition() then return end
        until os.clock()-t>3
        error(reason.." time "..tostring(state.time))
    end
    assert(flip.Visible and bowl.Visible and life[1].hp.Text=="1260 / 1260","starting HUD")
    assert(flip.SkillDial:FindFirstChild("Seam") and bowl.SkillDial:FindFirstChild("Motion"),"guard and roll dials")
    assert(life[1].face:FindFirstChild("Shell") and root.GardenCounter.Visible,"nut portrait and counter")
    local hull=assert(stage:FindFirstChild("Hull",true),"nut hull missing")
    local guard=assert(stage:FindFirstChild("Guard_front",true),"guard missing")
    assert(sensitivity.Visible and setting.Text=="灵敏度 100%")
    changeRate(-.5)
    assert(setting.Text=="灵敏度 50%")
    changeRate(2)
    assert(setting.Text=="灵敏度 200%")
    changeRate(-1)
    local cam=workspace.CurrentCamera
    local screen=cam:WorldToViewportPoint(Vector3.new(f.x-2*Rules.width*f.scale,f.y+2.21,f.z))
    local outside=View.aim(screen)
    assert(outside and math.cos(outside)<-.95,"outside aim")
    local finger={UserInputType=Enum.UserInputType.Touch,Position=Vector3.new(440,520,0)}
    startBowl(finger)
    finger.Position=Vector3.new(440,390,0)
    moveAim(finger)
    waitFor(function()
        return View.bowlDirection() and math.sin(View.bowlDirection())<-.99 and stage:FindFirstChild("RollGuide",true)
    end,"drag and guide")
    cancelInput()
    endInput(finger)
    task.wait(.16)
    assert(not stage:FindFirstChild("BowlPreview",true) and state.balls[1].charges==2,"cancel spent a charge")
    print("NUTPREVIEW PASS",outside,setting.Text)
    local consumed={}
    local function checkOrb(id)
        consumed[id]=true
        local cue=({flame="burn",ice="freeze",thunder="thunder"})[id]
        assert(stage:FindFirstChild("Cue_"..cue,true),"no "..cue.." cue")
        local stored=table.find(state.balls[1].orbs,id)~=nil
        assert((stage:FindFirstChild("Orb_"..id,true)~=nil)==stored,"orbit disagrees with remaining stack")
        if id=="thunder" then
            assert(state.balls[2].stunUntil and View.stunned(2) and stage:FindFirstChild("Paralysis",true),"shock")
            assert(stage:FindFirstChild("StaticDrop",true) and not stage:FindFirstChild("ArcCore",true),"stun particles")
        elseif id=="ice" then
            assert(state.balls[2].iceUntil and View.chilled(2),"chill")
        end
        print("ORBIMPACT PASS",id,state.balls[2].hp,#state.balls[1].orbs)
    end
    local function testRoll(first)
        local hp,id
        local old=state.balls[2].hp
        local rolled,sounded,labelled,started=false,false,false,false
        local prior=state.balls[1].charges
        local press={KeyCode=Enum.KeyCode.E}
        local target=workspace.CurrentCamera:WorldToViewportPoint(Vector3.new(f.x+27,f.y+2.21,f.z+(90-Rules.height*.5)*f.scale))
        if first then
            View.aim(target)
            startBowl(press)
            local heading,locked=View.bowlDirection()
            assert(locked and math.cos(heading)>.999,"initial auto lock")
        else
            press={UserInputType=Enum.UserInputType.Touch,Position=Vector3.new(420,450,0)}
            startBowl(press)
            press.Position=Vector3.new(580,450,0)
            moveAim(press)
            endInput({UserInputType=Enum.UserInputType.Touch})
        end
        nutAction("flip")
        waitFor(function() return math.cos(state.balls[1].aim)<-.99 end,"defensive flip")
        task.wait(.175)
        assert(stage:FindFirstChild("BowlPreview",true) and stage:FindFirstChild("RollGuide",true),"no route")
        assert(state.balls[1].charges==prior and not state.balls[1].rollUntil,"rolled on press")
        local angle,auto=View.bowlDirection()
        assert(auto==first and math.cos(angle)>.999 and math.cos(View.direction())<-.99,"Q reversed the dash")
        print("NUTLOCK PASS",auto,angle,View.direction(),reloadHint.Text)
        if not first then
            local lines={}
            for _,part in ipairs(stage:GetDescendants()) do
                if part.Name=="RollGuide" and part.Transparency<1 and math.abs(part.Size.Z-.24)<.001 then
                    table.insert(lines,part.Position.Z)
                end
            end
            assert(#lines==2 and math.abs(lines[1]-lines[2])>.56,"overlapping head-on bank")
            print("NUTBANK PASS",#lines,math.abs(lines[1]-lines[2]))
        end
        endInput(press)
        endInput(press)
        assert(not stage:FindFirstChild("BowlPreview",true),"guide lingered")
        local contactRange
        waitFor(function()
            local a=state.balls[1]
            for _,e in ipairs(state.events or {}) do
                if e.kind=="contact" and e.bowling then contactRange=e.reach end
                if e.kind=="shell" and e.bowling and e.seat==2 and e.element then
                    id=e.element
                    hp=old-Rules.nut.orbDamage[id]
                end
            end
            if a.rollUntil then
                assert(math.cos(a.aim)<-.99,"dash changed defense")
                assert(math.abs(math.sqrt(a.vx*a.vx+a.vy*a.vy)-210)<.01,"roll speed")
                if hull.CFrame.UpVector.Y<-.25 then rolled=true end
            end
            if stage:FindFirstChild("Cue_roll",true) then started=true end
            if stage:FindFirstChild("Cue_nut",true) then sounded=true end
            if not labelled and state.balls[2].hp==hp then
                for _,el in ipairs(stage:GetDescendants()) do
                    if el:IsA("TextLabel") and el.Text:find("−"..(old-hp),1,true) then
                        checkOrb(id)
                        labelled=true
                        break
                    end
                end
            end
            return not a.rollUntil and state.balls[2].hp==hp and life[2].hp.Text==hp.." / 840"
        end,"roll contact missing")
        assert(contactRange==26,"missing expanded hit")
        assert(rolled and started and sounded and labelled,"need full spin, rolling and impact sound, and damage label")
        print("NUTROLL PASS",hp,state.balls[1].charges,hull.Size)
    end
    testRoll(true)
    local deadline=state.balls[1].reloadAt
    assert(state.balls[1].charges==1 and deadline,"charge missing")
    probe:FireServer("reset")
    waitFor(function() return state.balls[1].x==52 end,"reset positions")
    nutAction("flip")
    waitFor(function() return math.cos(state.balls[1].aim)>.99 end,"turn to front")
    local expectedHP={1251,1240.8,1229.4,1217.4,1208.4,1199.4,1190.4,1181.4,1172.4}
    local inventory
    for n,hp in ipairs(expectedHP) do
        if n>=5 then
            nutAction("flip")
            waitFor(function()
                return math.cos(state.balls[1].aim)*(n%2==1 and -1 or 1)>.99
            end,"flip")
        end
        probe:FireServer("strike")
        waitFor(function()
            return state.balls[1].hp==hp and life[1].hp.Text==Rules.points(hp).." / 1260"
        end,"damage "..n)
        local a=state.balls[1]
        assert(#a.orbs==3 and not a.powerHit and charge.Text:find("3/3",1,true),"wrong orb total or legacy bonus")
        if n==1 then
            inventory=table.concat(a.orbs,",")
            waitFor(function() return reward.Text:find("球 +1",1,true) end,"missing orb reward")
            print("ORBGAIN PASS",charge.Text,reward.Text)
        else
            assert(table.concat(a.orbs,",")==inventory,"full stock was changed")
        end
        local counts={}
        for _,item in ipairs(a.orbs) do counts[item]=(counts[item] or 0)+1 end
        for id,count in pairs(counts) do
            local name=({thunder="雷",flame="火",ice="冰"})[id]
            assert(charge.Text:find(count==1 and name or name.."×"..count,1,true),"HUD stack "..id)
        end
        assert(a.blocks==({1,1,1,1,2,3,4,5,0})[n] and guard.Transparency<.5 and charge.Text:find("回充 "..a.blocks.."/6",1,true),"guard progress")
        if n==8 then
            assert(a.charges==1 and a.reloadAt==deadline,"cooldown changed on fifth guard")
            print("FIFTH PASS",charge.Text,"deadline unchanged")
        end
        assert(a.frontGuard==({15,5,0,0,25,15,25,15,25})[n] and a.backGuard==((n==5 or n==7 or n==9) and 15 or 25),"face")
        assert(guardHint.Text==string.format("减伤  正 %d%%  ·  背 %d%%",a.frontGuard,a.backGuard),"guard readout")
        print("NUTGUARD PASS",n,guardHint.Text,a.hp,a.blocks,charge.Text)
    end
    local a=state.balls[1]
    assert(not charge.Text:find("+10",1,true),"legacy bonus shown")
    waitFor(function() return reward.Text:find("元素球已满",1,true) and reward.Text:find("冷却 −3秒",1,true) end,"missing full refund reward")
    assert(not reward.Text:find("+1",1,true),"granted ball on overflow")
    print("ORBCAP PASS",charge.Text,reward.Text)
    assert((a.reloadAt and math.abs(deadline-a.reloadAt-3)<.001) or a.charges==2,"cooldown refund")
    nutAction("flip")
    waitFor(function() return math.cos(state.balls[1].aim)>.99 end,"restore facing after sixth guard")
    testRoll(false)
    assert(#state.balls[1].orbs==2,"second roll should consume one of three")
    for remaining=2,0,-1 do
        probe:FireServer("reset")
        waitFor(function() return state.balls[1].x==52 and state.balls[2].x==182 end,"separate")
        task.wait(.18)
        local before=state.balls[2].hp
        local start=state.time
        local hit
        probe:FireServer("ram")
        waitFor(function()
            for _,e in ipairs(state.events) do
                if e.kind=="shell" and e.t>start and e.seat==2 then hit=e end
            end
            return hit and View.health(2)==before-hit.amount
        end,"ram "..remaining)
        assert(hit.amount==(Rules.nut.orbDamage[hit.element] or 20),"damage")
        assert(#state.balls[1].orbs==math.max(0,remaining-1),"one consumption per contact")
        if remaining>0 then
            checkOrb(assert(hit.element))
        else
            assert(not hit.element and not stage:FindFirstChild("OrbTrail",true),"depleted")
        end
    end
    assert(consumed.thunder and consumed.flame and consumed.ice and charge.Text:find("普通 20"))
    print("ORBEMPTY PASS",charge.Text,state.balls[2].hp)
    emit("leave")
    awaitPhase("garden")
    assert(not flip.Visible and not bowl.Visible and not root.Visible and not charge.Visible and not stage.Parent and View.direction()==nil,"exit cleanup")
    return "PASS lock-on and manual bank independent of Q, wide line, 20/26 reach, 3-orb cap and no overflow carry, depleted ram, 25/15/5/0 defense, strict >15% count and 3 s refund on sixth guard only, audio, motion and HUD"
end
local ok,result=pcall(play)
if not ok then result="CLIENT ERROR "..tostring(result) end
print("CourtNutCheck",result)
probe:FireServer("finish",result)
]]
print("CourtNutCheck START")
local result=svc:ExecutePlayModeAsync({audio=true})
print("CourtNutCheck RESULT",result)
-- Some Studio builds return before the test server reports its result.
if result==nil then task.wait(36) end
print("DONE")
