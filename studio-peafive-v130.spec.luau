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
    for pass=1,5 do
        local enhanced=pass<=3
        local kit={tier=pass==4 and 4 or 5,effects=pass~=5,skin=pass==2 and 1 or 2}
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
            looks={kit,{skin=1,tier=5,effects=true}},generation=pass,balls=s.balls,events=s.events,shots=s.shots}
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
                local me=scene.actors[1]
                assert(not scene.actors[2].fifth,"Double must keep its own FX")
                local helmet=stage:FindFirstChild("FieldHelmet",true)
                if helmet then
                    seen.helmet=true
                    assert(helmet.SteelDome and helmet.WhiteStar and helmet.Strap)
                    assert((helmet.WhiteStar.Position-me.model.Root.Position).Magnitude<6)
                    assert(me.model:FindFirstChild("CrownLeaf",true).LocalTransparencyModifier==1)
                end
                if frame==21 then assert((helmet~=nil)==enhanced,"helmet activation") end
                if frame>=72 then
                    assert(not helmet,"helmet did not clear")
                    local crest=assert(me.model:FindFirstChild("CrownLeaf",true))
                    assert(crest.LocalTransparencyModifier==0 and crest.Parent.Name=="Crest","hidden crest")
                    if kit.skin==2 then assert(me.model:FindFirstChild("CapBadge",true).LocalTransparencyModifier==0) end
                end
                for _,shot in pairs(scene.shots) do
                    if shot.fifth then
                        assert(shot.part:FindFirstChild("LimeCore") and shot.part:FindFirstChild("LimeHalo"))
                        if shot.heart then
                            seen.finish=true
                            assert((shot.sculpt or shot.body.Color==shot.fifth.lime) and not shot.part:FindFirstChild("SolarHull"))
                            assert(math.abs(shot.diameter/(C.peaSquad.goldRadius*2*C.studsPerUnit)-1.2)<.001,"heavy scale")
                        end
                    end
                end
            end
            if frame%12==0 then task.wait() end
        end
        if enhanced then
            assert(seen.helmet and seen.LimeCore and seen.flower and not seen.gold,"fifth look")
            if not observer then
                assert(seen.finish,"no final ball")
                if display.peak>0 then
                    assert(seen.CitronFlash,"impact flash")
                    assert(seen.CitronSpike and seen.CitronRing,"impact star")
                else
                    assert(not seen.CitronFlash and not seen.CitronSpike,"flash limit ignored")
                end
            end
        else
            assert(seen.gold and seen.flower and not seen.LimeCore and not seen.helmet,"legacy visuals")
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
        generation=6,seat=1,looks={{tier=5,effects=true,skin=2},{tier=1,skin=1,effects=true}},balls=duel.balls,events=duel.events,shots=duel.shots}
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
        if scene.show and scene.show.goldImpact then
            assert(scene.finisher.squad==9 and scene.finisher.lethal and scene.result==1)
            if stage:FindFirstChild("SolarPea",true) then
                assert(stage:FindFirstChild("LimeCore",true),"finale ball")
                assert(stage:FindFirstChild("FieldHelmet",true),"finale uniform")
                seen.flight=true
            end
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
    -- Same species on both seats, separate styles, both firing directions.
    for i=1,3 do
        local s=C.new({"Pea","Pea"},{0,math.pi})
        local first,second=table.unpack(s.balls)
        first.x,first.y,first.vx,first.vy,first.manual=42,74,0,0,true
        second.x,second.y,second.vx,second.vy,second.manual=i==3 and 69 or 158,74,0,0,true
        first.aim,second.aim=0,math.pi
        -- Tap only when both opening attack cooldowns have elapsed.
        first.nextShot,second.nextShot=0,0
        if i==2 then first.hits,first.fired=5,8
        else assert(C.fireControl(s,1,"down") and C.fireControl(s,1,"up")) end
        if i==1 then assert(C.fireControl(s,2,"down") and C.fireControl(s,2,"up")) end
        local normal={field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit},phase="fight",generation=8+i,
            seat=1,looks={{skin=2,tier=5,effects=true},{skin=1,tier=4,effects=true}},
            balls=s.balls,events=s.events,shots=s.shots}
        local seen,flash,bridge={},false,false
        for tick=1,78 do
            local now=600+i*5+tick/60
            for _,m in ipairs({storage.CourtView,storage.PlantEffects}) do m:SetAttribute("TestNow",now) end
            C.step(s,1/60)
            if i~=3 or tick>=6 then
                normal.time=s.time
                View.display(normal)
                local scene=View.capture(now,false)
                for _,r in ipairs(s.shots) do
                    local shot=scene.shots[r.id]
                    if shot then
                        local scale=shot.diameter/(2*C.shotRadius*C.studsPerUnit)
                        if r.owner==1 then
                            assert(shot.fifth and shot.lumen and math.abs(scale-1.2)<.001,"normal size")
                            assert(shot.wisps and #shot.wisps==2,"short wake")
                            assert(shot.lumen.Size.X<.4*shot.diameter and shot.halo.Transparency>.79,"core and halo")
                            for _,p in ipairs(shot.part:GetChildren()) do
                                if p:IsA("BasePart") then assert(p.Material~=Enum.Material.Neon,p.Name.." glare") end
                            end
                            seen[r.id]=true
                        else assert(math.abs(scale-1)<.001 and not shot.fifth and not shot.lumen) end
                    end
                end
                flash=flash or scene.root:FindFirstChild("CitronFlash",true)~=nil
                local short=scene.root:FindFirstChild("ShortFlight",true)
                if short then bridge=short:FindFirstChild("LimeCore")~=nil end
                assert(not scene.root:FindFirstChild("FieldHelmet",true))
            end
        end
        local n=0
        for id in pairs(seen) do n=n+1 end
        print("LIME130",i,n,flash,bridge)
        assert(flash and (i==3 and bridge or i==2 and n==5 or i==1 and n==1),"normal, burst or close impact")
        View.display({phase="garden"})
    end
    return "PASS diameter +20%, small matte core, rank 5 Pea, normal/5/9, close hit, helmet restore, observer, reduced, off, tier 4, 144 and KO"
end
local ok,msg=pcall(run)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(36) end
print("DONE")
