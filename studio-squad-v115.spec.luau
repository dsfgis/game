-- Local Studio test only. Drive the real client draw and server simulation
-- from a shared clock, with four staged marker positions for a clear take.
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
task.delay(55,function() test:EndTest("TIMEOUT") end)
]=]
for _,m in ipairs({store.CourtView,store.PlantEffects}) do
    m.Source=m.Source:gsub("os%.clock%(%)","(script:GetAttribute('TestNow') or os.clock())")
end
store.CourtAudio.Source=store.CourtAudio.Source:gsub("s:Play%(%)",[=[
    if now>=100 and now<113 then print("CUE101",math.floor((now-100)*30+.5),s.Name,s.PlaybackSpeed,s.Volume)
    elseif now>=400+56/30 and now<406 then print("ENDCUE101",math.floor((now-400)*30+.5)-56,s.Name,s.PlaybackSpeed,s.Volume) end
    s:Play()]=])
store.PlantShow.Source=store.PlantShow.Source:gsub("workspace:GetServerTimeNow%(%)","(script:GetAttribute('TestNow') or workspace:GetServerTimeNow())")
store.CourtView.Source=store.CourtView.Source:gsub("return View%s*$",[=[
function View.capture(t,observer)
    local scene=observer and spectators[99] or active
    draw(scene,t)
    return scene
end
return View
]=])
game.StarterPlayer.StarterPlayerScripts.DuelClient.Source=[=[
local storage=game.ReplicatedStorage
local function run()
    local C=require(storage.Combat)
    local models=require(storage.PlantModels)
    local View=require(storage.CourtView)
    local display=require(storage.DisplaySettings)
    local overlay=Instance.new("Frame")
    local reward=Instance.new("TextLabel",overlay)
    local readout=require(storage.DuelHud).squad(overlay,reward)
    local service=game:GetService("RunService")
    service:UnbindFromRenderStep("GardenCourt")
    models.prepareCourt()
    local deadline=os.clock()+18
    while not (models.courtReady("Pea") and models.courtReady("Double")) and os.clock()<deadline do task.wait(.08) end
    assert(models.courtReady("Pea"),"models not prepared")
    local function dump(frame,scene,tag)
        local rows={}
        local function flush()
            print(tag or "PEA101",frame,table.concat(rows,";"))
            table.clear(rows)
        end
        for _,p in ipairs(scene.root:GetDescendants()) do
            if p:IsA("BasePart") and p.Transparency<.99 and p.Name~="Heading" and p.Name~="Pointer"
                and p.Name~="AimGuide" and p.Name~="AimDot" and p.Position.Y>-.08 then
                local family=p:IsDescendantOf(scene.actors[2].root) and "Double" or "Pea"
                local name=p:IsA("MeshPart") and p.Name or "Oval"
                local size=p.Size
                local values={math.max(p.Transparency,p.LocalTransparencyModifier or 0),size.X,size.Y,size.Z,p.CFrame:GetComponents()}
                for k,x in ipairs(values) do values[k]=string.format("%.6g",x) end
                rows[#rows+1]=family.." "..name.." "..p.Color:ToHex().." "..table.concat(values," ")
                if #rows>=7 then flush() end
            end
        end
        if #rows>0 then flush() end
    end
    for pass=1,3 do
        local observer=pass==2
        display.reduce,display.effects=observer,pass>1 and 1 or 2
        display.flash=pass==3 and 1 or 3
        display.apply()
        local s=C.new({"Pea","Double"},{0,math.pi})
        local a,b=table.unpack(s.balls)
        a.x,a.y,a.vx,a.vy,a.manual=41,108,13,-16,true
        b.x,b.y,b.vx,b.vy,b.manual=166,63,-13,14,true
        a.fired,a.hits,s.shotId=4,2,4
        a.sprouts={{id=1,x=34,y=33},{id=2,x=104,y=37},{id=3,x=193,y=52},{id=4,x=135,y=122}}
        local packet={field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit},phase="fight",
            generation=pass,balls=s.balls,events=s.events,shots=s.shots}
        if not observer then packet.seat=1 end
        local seen,stage={}
        for frame=0,90 do
            local now=100*pass+frame/30
            storage.CourtView:SetAttribute("TestNow",now)
            storage.PlantEffects:SetAttribute("TestNow",now)
            if frame>0 then C.step(s,1/60) C.step(s,1/60) end
            a.aim=math.atan2(b.y-a.y,b.x-a.x)
            if frame==12 then assert(C.special(s,1,a.aim) and not C.special(s,1,a.aim)) end
            packet.time=s.time
            if not observer or (frame>=21 and frame%3==0) then
                if observer then View.observe(packet) else View.display(packet) end
                workspace.CurrentCamera.CFrame=CFrame.lookAt(Vector3.new(0,23,22),Vector3.new(0,1,0))
                local scene=View.capture(now,observer)
                stage=scene.root
                local count,leaves,links=0,0,0
                if not observer then
                    local r=View.reward()
                    if r then reward.Text=r.text end
                    readout(View.squadAge(),r,now,display)
                    if frame==16 then assert(overlay.SquadShade.Visible and overlay:FindFirstChild("SquadTitle",true)) end
                    if frame>=27 then assert(not overlay.SquadShade.Visible) end
                    if r and r.perfect and reward.Text:find("完美齐射") then seen.perfect=true end
                    if scene.actors[2].goldStrike then seen.strike=true end
                end
                for _,p in ipairs(stage:GetDescendants()) do
                    if p:IsA("BasePart") and p.Transparency<.99 then
                        seen[p.Name]=true
                        if p.Name=="SproutLink" then links+=1 end
                    end
                    if p.Name=="SquadPea" then
                        count+=1
                        for _,part in ipairs(p:GetDescendants()) do
                            if part:IsA("BasePart") then
                                assert(part.Anchored and not part.CanCollide and not part.CanTouch and not part.CanQuery)
                            end
                        end
                    elseif p.Name=="SeedLeaf" then leaves+=1
                    elseif p.Name=="PeaHeart" then seen.gold=true
                    elseif p.Name=="GoldenRay" then seen.rays=true
                    elseif p.Name=="BeanSpark" then seen.sparks=true
                    elseif p.Name=="BeanPetal" then seen.flower=true end
                end
                if frame==21 then assert(count==4 and leaves==8,"seedling reconstruction") end
                if frame>=69 then assert(count==0 and leaves==0 and not stage:FindFirstChild("PeaSquad",true),"late seedlings") end
                if not observer and (frame==21 or frame==52) then assert(links==4,"four lock or energy links missing") end
                if frame==90 then
                    for _,name in ipairs({"BeanWave","SquadCannon","SquadCharge","PeaHeart","BeanPetal","SolarCoil"}) do
                        assert(not stage:FindFirstChild(name,true),"leaked "..name)
                    end
                end
                if pass==1 then dump(frame,scene) end
            end
            if frame%12==0 then task.wait() end
        end
        assert(seen.gold and seen.flower,"missing gold shot or impact petals")
        assert((not not seen.rays)==(pass==1) and (not not seen.sparks)==(pass==1),"reduced effects mismatch")
        if observer then
            assert(not seen.SolarCoil and not seen.CannonWave and not seen.BeanWave,"observer effects")
        else
            for _,name in ipairs({"SquadFocus","CannonWave","BeanWave","SolarCoil","perfect","strike"}) do
                assert(seen[name],"missing "..name)
            end
            if pass==1 then assert(seen.SolarHull and seen.SeedBow and seen.GatherRibbon and seen.SolarWake and seen.SeedFan and seen.SeedHusk,"new gold effects") assert(seen.BeanEcho and seen.CannonEcho and seen.FocusStar and seen.SquadTarget) end
        end
        assert(b.hp==176 and a.fired==4 and a.hits==2 and a.squadUsed and not C.special(s,1,0),"damage or passive modified")
        if not observer then View.display({phase="garden"}) assert(not stage.Parent) end
        print("SQUADPASS",pass,observer and "observer" or "local")
    end
    overlay:Destroy()
    display.effects,display.flash,display.reduce=2,3,false
    display.apply()
    -- All eight helpers arrive first. A live 64-point golden hit must be
    -- responsible for the KO before we select its special result sequence.
    local duel=C.new({"Pea","Double"},{0,math.pi})
    local a,b=table.unpack(duel.balls)
    a.x,a.y,a.vx,a.vy,a.manual=50,80,0,0,true
    b.x,b.y,b.vx,b.vy,b.manual,b.hp=151,80,0,0,true,144
    for i=1,4 do a.sprouts[i]={id=i,x=103+i*6,y=49+i*12} end
    duel.shotId=4
    assert(C.special(duel,1,0))
    local packet={field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit},phase="fight",
        generation=4,seat=1,balls=duel.balls,events=duel.events,shots=duel.shots}
    local stage,seen,at=nil,{}
    for frame=0,155 do
        local now=400+frame/30
        for _,m in ipairs({storage.CourtView,storage.PlantEffects,storage.PlantShow}) do m:SetAttribute("TestNow",now) end
        if not duel.result then
            C.step(duel,1/60)
            if not duel.result then C.step(duel,1/60) end
            packet.time=duel.time
            if duel.result then
                at=now+.09
                packet.phase,packet.result,packet.showAt="result",duel.result,at
            end
            View.display(packet)
        end
        local scene=View.capture(now,false)
        stage=scene.root
        if frame>=56 then
            local center,d,eye=require(storage.PlantShow).camera(scene,Vector3.new(-1,1.5,0),23.5,16/9,.5)
            print("ENDCAM101",frame-56,center.X,center.Y,center.Z,d,eye.X,eye.Y,eye.Z)
            workspace.CurrentCamera.CFrame=CFrame.lookAt(center+eye*d,center)
            dump(frame-56,scene,"END101")
        end
        if scene.show and scene.show.goldImpact then
            assert(scene.finisher.squad==9 and scene.finisher.lethal and scene.result==1)
            if stage:FindFirstChild("SolarPea",true) then seen.flight=true end
            if stage:FindFirstChild("VictoryBloom",true) then seen.bloom=true end
            if now-at>2.5 then
                local count=0
                for _,p in ipairs(scene.show.root:GetChildren()) do if p.Name=="VictorySprout" then count+=1 end end
                assert(count==4 and not stage:FindFirstChild("VictoryBloom",true))
                seen.celebrate=true
            end
        end
        if frame%12==0 then task.wait() end
    end
    assert(seen.flight and seen.bloom and seen.celebrate,"missing gold result stages")
    View.display({phase="garden"})
    assert(not stage.Parent,"stale final pose")
    print("GOLDKO PASS live 9th hit, slow flight, victory flower, four helpers and cleanup")
    return "PASS charge, recoil, spiral, two shockwaves, perfect nine, 144 damage, gold KO, reduced and sparse settings, cleanup"
end
local ok,msg=pcall(run)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(57) end
print("DONE")
