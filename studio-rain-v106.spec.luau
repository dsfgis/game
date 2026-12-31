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
    if now>=100 and now<110 then print("CUE106",math.floor((now-100)*30+.5),s.Name,s.PlaybackSpeed,s.Volume) end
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
    task.wait(2)
    local function dump(frame,scene,tag)
        local rows={}
        local function flush()
            print(tag or "RAIN106",frame,table.concat(rows,";"))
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
                    name=p:GetAttribute("CourtFinish") or name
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
        for frame=0,237 do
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
                    if frame==141 then
                        assert(stage:FindFirstChild("Fissure1",true) and stage:FindFirstChild("TurfLip1",true))
                    end
                end
                for _,p in ipairs(s.puddles) do
                    local q=assert(gfx.pools[p.id],"absent print")
                    assert(q.slots.Crack1 and q.slots.Pip1 and q.slots.JuiceFootprint,"incomplete print")
                    if s.time-p.at>.2 and p.untilTime-s.time>.52 then
                        assert(math.abs(q.slots.JuiceFootprint.p.Size.X-2*C.melon.rain[p.wave].puddle*C.studsPerUnit)<.001)
                    end
                end
                for _,name in ipairs({"RainMeteor","KingMelon","ImpactRing","Comet","Crack1","RindShard1","Juice","BrokenTurf1"}) do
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
                    print("KICK106",frame,scene.shake and scene.shake.X or 0,scene.shake and scene.shake.Z or 0)
                    for _,burst in ipairs(scene.bursts) do
                        if burst.label.Name=="MelonDamage" and burst.label.Visible then
                            local caption,gui=burst.label,burst.gui
                            local pos=burst.center+gui.StudsOffsetWorldSpace
                            print("TEXT106",frame,table.concat({caption.Text,caption.TextColor3:ToHex(),caption.TextSize,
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
                    print("BAR106",frame,table.concat({item.button.Name,tostring(item.x),
                        item.title.Text,item.hint.Text,item.color:ToHex(),item.title.TextColor3:ToHex(),tostring(n)},"|"))
                end
                if frame==237 then
                    assert(not next(gfx.pools) and not next(gfx.drops) and #gfx.splash==0,"marks did not expire")
                end
                if frame%12==0 then task.wait() end
            end
        end
        assert(b.hp==140 and a.rainUsed and not a.rain and not C.special(s,1,0),"unexpected total "..b.hp)
        for _,name in ipairs({"RainMeteor","KingMelon","ImpactRing","Comet","Crack1","RindShard1","Juice"}) do
            assert(seen[name],"missing "..name)
        end
        if pass==1 then
            assert(peak>.25 and peak<=.521,"camera "..peak)
            assert(seen.caption and seen.BrokenTurf1)
        end
        controls.update(nil)
        assert(not controls.button.Visible)
        if not observer then View.display({phase="garden"}) assert(not stage.Parent) end
        print("RAINPASS",pass,observer and "observer" or "local",peak,objects)
    end
    overlay:Destroy()
    return "PASS rain controls, direct hits, juice size, cracks, king strike, observer, no shake, reduced motion, cleanup"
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
