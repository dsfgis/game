-- Local Studio test only. Drive the real client draw and server simulation
-- from a shared clock, with a staged trajectory to see each landing.
local test=game:GetService("StudioTestService")
local store=game.ReplicatedStorage
local probe=Instance.new("RemoteEvent")
probe.Name="RainResult"
probe.Parent=store
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.RainResult.OnServerEvent:Once(function(_,msg)
    print("RAIN SERVER",msg)
    test:EndTest(msg)
end)
task.delay(55,function() test:EndTest("TIMEOUT") end)
]=]
for _,m in ipairs({store.CourtView,store.PlantEffects,store.MelonRig}) do
    m.Source=m.Source:gsub("os%.clock%(%)","(script:GetAttribute('TestNow') or os.clock())")
end
store.CourtAudio.Source=store.CourtAudio.Source:gsub("s:Play%(%)",[=[
    if now>=100 and now<110 then print("CUE107",math.floor((now-100)*30+.5),s.Name,s.PlaybackSpeed,s.Volume) end
    s:Play()]=])
store.PlantShow.Source=store.PlantShow.Source:gsub("workspace:GetServerTimeNow%(%)","(script:GetAttribute('TestNow') or workspace:GetServerTimeNow())")
store.CourtView.Source=store.CourtView.Source:gsub("return View%s*$",[=[
function View.capture(t,observer)
    local scene=observer and spectators[99] or active
    scene.shake=shakeOffset(scene,t)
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
    local hud=require(storage.DuelHud)
    local service=game:GetService("RunService")
    service:UnbindFromRenderStep("GardenCourt")
    require(storage.Melon)
    models.prepareCourt()
    local deadline=os.clock()+18
    while not (models.courtReady("Pea") and models.courtReady("Double")) and os.clock()<deadline do task.wait(.08) end
    assert(models.courtReady("Pea"),"models not prepared")
    local rig=require(storage.MelonRig)
    while not rig.stormReady("Section") and os.clock()<deadline do task.wait(.1) end
    for _,shape in ipairs(require(storage.RainShapes).names) do assert(rig.stormReady(shape),"missing surface "..shape) end
    local function dump(frame,scene,tag)
        local rows={}
        local function flush()
            print(tag or "RAIN107",frame,table.concat(rows,";"))
            table.clear(rows)
        end
        for _,p in ipairs(scene.root:GetDescendants()) do
            if p:IsA("BasePart") and p.Transparency<.99 and p.Name~="Heading" and p.Name~="Pointer"
                and p.Name~="AimGuide" and p.Name~="AimDot" and p.Position.Y>-.08 then
                local family=p:IsDescendantOf(scene.actors[2].root) and "Pea" or "Melon"
                local name=p:IsA("MeshPart") and p.Name or "Oval"
                local profile=p:GetAttribute("Profile")
                if profile then family,name="Turf",profile end
                if family=="Melon" and p:IsA("MeshPart") then
                    name=p:GetAttribute("StormShape") or p:GetAttribute("CourtFinish") or name
                    if name:match("^RindShard") then name="Shard" end
                    if name=="Spring" then name="Coil" end
                end
                local size=p.Size
                local values={math.max(p.Transparency,p.LocalTransparencyModifier or 0),size.X,size.Y,size.Z,p.CFrame:GetComponents()}
                for k,x in ipairs(values) do values[k]=string.format("%.6g",x) end
                rows[#rows+1]=family.." "..name.." "..p.Color:ToHex().." "..table.concat(values," ")
                if #rows>=7 then flush() end
            end
        end
        if #rows>0 then flush() end
    end
    local panels={}
    local function factory(name,x,color)
        local btn=Instance.new("TextButton",overlay)
        btn.Name=name
        local title,hint=Instance.new("TextLabel",btn),Instance.new("TextLabel",btn)
        title.TextColor3=color
        panels[#panels+1]={button=btn,title=title,hint=hint,color=color,x=x}
        return btn,title,hint
    end
    local controls=hud.rain(factory,true,C)
    local touch=hud.rain(factory,false,C)
    for pass=1,4 do
        local observer=pass==2
        display.reduce,display.effects=pass==4,pass>1 and 1 or 2
        display.flash=pass==3 and 1 or 3
        display.apply()
        View.configure(pass==3 and 0 or 1,0)
        local s=C.new({"Melon","Pea"},{0,math.pi})
        local a,b=table.unpack(s.balls)
        a.x,a.y,a.vx,a.vy,a.manual,a.load=58,88,2,-1,true,"whole"
        b.x,b.y,b.vx,b.vy,b.manual=108,53,18,12,true
        local packet={field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit},phase="fight",
            generation=pass,balls=s.balls,events=s.events,shots=s.shots,melons=s.melons,puddles=s.puddles}
        if not observer then packet.seat=1 end
        local stage,peak,objects=nil,0,0
        local seen={}
        for frame=0,294 do
            local now=100*pass+frame/30
            for _,m in ipairs({storage.CourtView,storage.PlantEffects,storage.MelonRig}) do m:SetAttribute("TestNow",now) end
            if frame>0 then C.step(s,1/60) C.step(s,1/60) end
            a.aim=math.atan2(b.y-a.y,b.x-a.x)
            if frame==15 then assert(C.special(s,1,a.aim) and not C.special(s,1,a.aim)) end
            packet.time=s.time
            if not observer or (frame>=65 and frame%3==0) then
                if observer then View.observe(packet) else View.display(packet) end
                workspace.CurrentCamera.CFrame=CFrame.lookAt(Vector3.new(0,23,22),Vector3.new(0,1,0))
                local scene=View.capture(now,observer)
                stage=scene.root
                local gfx=assert(scene.fruitFX)
                if pass==1 then
                    if frame==14 then seen.cradle=scene.actors[1].cradle.Y end
                    if frame==21 then
                        assert(scene.actors[1].cradle.Y>seen.cradle+.75 and stage:FindFirstChild("RainLaunch",true),"spring release")
                    end
                    if frame==122 then
                        assert(scene.rainGrade and scene.rainPull and scene.rainHush,"missing local sky")
                        assert(stage:FindFirstChild("Orbit1",true) and stage:FindFirstChild("Float1",true))
                    elseif frame==134 then
                        assert(stage:FindFirstChild("CrushedRind",true) and stage:FindFirstChild("SplitRind6",true),"no compression")
                    elseif frame==141 then
                        assert(stage:FindFirstChild("EarthRim",true) and stage:FindFirstChild("TurfLip1",true))
                        assert(stage:FindFirstChild("JuiceCrown",true) and stage:FindFirstChild("Echo",true))
                        assert(stage:FindFirstChild("PulpSheet1",true) and stage:FindFirstChild("JuiceTip1",true),"liquid sheet") assert(stage:FindFirstChild("PulpJet1",true),"missing juice jets")
                        assert(stage:FindFirstChild("RindRibbon1",true),"cut rind ribbon")
                    elseif frame==145 then
                        assert(stage:FindFirstChild("ForkJet1",true),"jet separated into two streams")
                    elseif frame==155 then
                        local taps=0
                        for j=1,6 do
                            if stage:FindFirstChild("RindTap"..j,true) then taps+=1 end
                        end
                        assert(taps>=4,"wedge landing "..taps)
                    elseif frame==234 then
                        assert(not next(s.puddles) and not b.inJuice and next(gfx.pools),"cosmetic cracks must outlive wet speed")
                        for _,g in pairs(gfx.pools) do assert(g.slots.JuiceFootprint.p.Transparency==1) end
                    end
                end
                if pass>1 or frame>=151 then assert(not scene.rainGrade,"sky leak") end
                for _,p in ipairs(s.puddles) do
                    local q=assert(gfx.pools[p.id],"absent print")
                    assert(q.slots.Crack1 and q.slots.Pip1 and q.slots.JuiceFootprint,"incomplete print")
                    if s.time-p.at>.2 and p.untilTime-s.time>.52 then
                        assert(math.abs(q.slots.JuiceFootprint.p.Size.X-2*C.melon.rain[p.wave].puddle*C.studsPerUnit)<.001)
                    end
                end
                for _,name in ipairs({"RainMeteor","KingMelon","ImpactRing","Comet","Crack1","RindShard1","Juice4","EarthRim"}) do
                    if not seen[name] and stage:FindFirstChild(name,true) then seen[name]=true end
                end
                if scene.shake then peak=math.max(peak,scene.shake.Magnitude) end
                if pass~=1 then assert(not scene.shake and not scene.punch,"unexpected recoil") end
                if observer then assert(not stage:FindFirstChild("Cue_melonSmash",true),"spectator audio") end
                if not observer then
                    controls.update(a)
                    touch.update(a)
                    assert(controls.button.Visible and touch.button.Visible)
                    assert(controls.button.AutoButtonColor==(frame<15))
                    assert(not panels[2].title.Text:find(" E"))
                    if frame==0 then assert(panels[1].title.Text:find(" E")) end
                    if frame==100 then assert(panels[1].hint.Text=="巨瓜压轴") end
                    if frame==136 then assert(panels[2].hint.Text=="本场已用") end
                end
                if pass==1 then
                    objects=math.max(objects,#gfx.root:GetDescendants())
                    print("KICK107",frame,scene.shake and scene.shake.X or 0,scene.shake and scene.shake.Z or 0)
                    print("SKY107",frame,scene.rainGrade and -scene.rainGrade.Brightness/.068 or 0,scene.rainPull or 0)
                    for _,burst in ipairs(scene.bursts) do
                        if burst.label.Name=="MelonDamage" and burst.label.Visible then
                            local caption,gui=burst.label,burst.gui
                            local pos=burst.center+gui.StudsOffsetWorldSpace
                            print("TEXT107",frame,table.concat({caption.Text,caption.TextColor3:ToHex(),caption.TextSize,
                                caption.TextTransparency or 0,pos.X,pos.Y,pos.Z,gui.SizeOffset.X*186,gui.SizeOffset.Y*46},"|"))
                            if caption.Text:find("巨瓜重击") then seen.caption=true end
                        end
                    end
                    if frame<=190 then dump(frame,scene) end
                    local item=panels[1]
                    local n=0
                    for _,mark in ipairs(item.button:GetDescendants()) do
                        if mark.Name=="Tick" and mark.BackgroundColor3==item.color then n=n+1 end
                    end
                    print("BAR107",frame,table.concat({item.button.Name,tostring(item.x),
                        item.title.Text,item.hint.Text,item.color:ToHex(),item.title.TextColor3:ToHex(),tostring(n)},"|"))
                end
                if frame==294 then
                    assert(not next(gfx.pools) and not next(gfx.drops) and not next(gfx.impacts) and #gfx.splash==0,"marks did not expire")
                end
                if frame%12==0 then task.wait() end
            end
        end
        assert(b.hp==140 and a.rainUsed and not a.rain and not C.special(s,1,0),"unexpected total "..b.hp)
        for _,name in ipairs({"RainMeteor","KingMelon","ImpactRing","Comet","Crack1","RindShard1","Juice4"}) do
            assert(seen[name],"missing "..name)
        end
        if pass==1 then
            assert(peak>.25 and peak<=.521,"camera "..peak)
            assert(seen.caption and seen.EarthRim)
        end
        controls.update(nil)
        assert(not controls.button.Visible)
        if not observer then View.display({phase="garden"}) assert(not stage.Parent) end
        print("RAINPASS",pass,observer and "observer" or "local",peak,objects)
    end
    -- Simulate the optional mesh quota being unavailable. Use the real
    -- course clock, then leave during the camera effect to check teardown.
    local nativePut=rig.put
    rig.stormReady=function() return false end
    rig.put=function(g,key,cf,size,tint,alpha,shape)
        if shape and shape:sub(1,5)=="Storm" then shape=nil end
        return nativePut(g,key,cf,size,tint,alpha,shape)
    end
    display.reduce,display.flash,display.effects=false,3,1
    display.apply()
    local duel=C.new({"Melon","Melon"},{0,math.pi})
    for i,b in ipairs(duel.balls) do
        b.manual,b.vx,b.vy=true,0,0
        assert(C.special(duel,i,0))
    end
    local packet={field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit},phase="fight",seat=2,
        generation=5,balls=duel.balls,events=duel.events,shots=duel.shots,melons=duel.melons,puddles=duel.puddles}
    for frame=0,105,3 do
        local now=500+frame/30
        for _,m in ipairs({storage.CourtView,storage.PlantEffects,storage.MelonRig}) do m:SetAttribute("TestNow",now) end
        if frame>0 then for _=1,6 do C.step(duel,1/60) end end
        packet.time=duel.time
        View.display(packet)
        local scene=View.capture(now,false)
        if frame==36 then assert(scene.root:FindFirstChild("ImpactRing1",true),"fallback ripple") end
        if frame==105 then
            local grade=assert(scene.rainGrade)
            assert(grade.Parent and scene.root:FindFirstChild("KingMelon",true))
            View.display({phase="garden"})
            assert(not grade.Parent and not scene.root.Parent,"camera persisted after exit")
        end
    end
    overlay:Destroy()
    return "PASS four waves, all ten surfaces, split shell, splash, residue, peer and observer, reduced motion, dual fallback, camera cleanup"
end
local ok,msg=pcall(run)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("RainCheck",msg)
storage.RainResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("RAIN RESULT",result)
if result==nil then task.wait(57) end
print("DONE")
