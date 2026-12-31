-- Local Studio test only. Drive the real client draw and server simulation
-- from a shared clock, with a staged trajectory to see each landing.
local test=game:GetService("StudioTestService")
local store=game.ReplicatedStorage
local probe=Instance.new("RemoteEvent")
probe.Name="DroneResult"
probe.Parent=store
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.DroneResult.OnServerEvent:Once(function(_,msg)
    print("DRONE SERVER",msg)
    test:EndTest(msg)
end)
task.delay(95,function() test:EndTest("TIMEOUT") end)
]=]
for _,m in ipairs({store.CourtView,store.PlantEffects}) do
    m.Source=m.Source:gsub("os%.clock%(%)","(script:GetAttribute('TestNow') or os.clock())")
end
store.CourtAudio.Source=store.CourtAudio.Source:gsub("s:Play%(%)",[=[
    if now>=100 and now<113 then print("CUE101",math.floor((now-100)*30+.5),s.Name,s.PlaybackSpeed,s.Volume) end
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
    models.prepareCourt()
    local deadline=os.clock()+18
    while not (models.courtReady("Pea") and models.courtReady("Double")) and os.clock()<deadline do task.wait(.08) end
    assert(models.courtReady("Pea"),"models not prepared")
    local function dump(frame,scene,tag)
        local rows={}
        local function flush()
            print(tag or "POD102",frame,table.concat(rows,";"))
            table.clear(rows)
        end
        for _,p in ipairs(scene.root:GetDescendants()) do
            if p:IsA("BasePart") and p.Transparency<.99 and p.Name~="Heading" and p.Name~="Pointer"
                and p.Name~="AimGuide" and p.Name~="AimDot" and p.Position.Y>-.08 then
                local family=p:IsDescendantOf(scene.actors[1].root) and "Double" or "Pea"
                local name=p:IsA("MeshPart") and p.Name or "Oval"
                if p:IsA("WedgePart") then family,name="Turf","IceWedge" end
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
    local function visible(w,open,armed)
        assert(w.open.Visible==open)
        for _,p in ipairs(w.slots) do assert(p.button.Visible==armed) end
    end
    local controls=hud.drones(factory,true,C)
    local touch=hud.drones(factory,false,C)
    for pass=1,4 do
        local observer=pass==2
        display.reduce,display.effects=pass==4,pass>1 and 1 or 2
        display.flash=pass==3 and 1 or 3
        display.apply()
        View.configure(pass==3 and 0 or 1,0)
        local s=C.new({"Double","Pea"},{0,math.pi})
        local a,b=table.unpack(s.balls)
        a.x,a.y,a.vx,a.vy,a.manual=59,82,2,3,true
        b.x,b.y,b.vx,b.vy,b.manual=144,24,6,11,true
        local packet={field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit},phase="fight",
            generation=pass,balls=s.balls,events=s.events,shots=s.shots}
        if not observer then packet.seat=1 end
        local seen,stage={}
        local presses={[28]="flight",[48]="ice",[98]="blast",[210]="flight",[227]="ice",[250]="blast"}
        for frame=0,330 do
            local now=100*pass+frame/30
            storage.CourtView:SetAttribute("TestNow",now)
            storage.PlantEffects:SetAttribute("TestNow",now)
            if frame>0 then C.step(s,1/60) C.step(s,1/60) end
            -- Let the target move clear of the first print, then overlap the
            -- final two shells. Change course only after the pin is released.
            if frame==109 then assert(not b.sealUntil) b.vx,b.vy=26,39 end
            if frame==134 then a.vy=-1.5 b.vx,b.vy=-14.5,-1.4 end
            a.aim=math.atan2(b.y-a.y,b.x-a.x)
            if frame==9 then assert(C.special(s,1,a.aim) and not C.special(s,1,a.aim)) end
            if presses[frame] then assert(C.useDrone(s,1,presses[frame])) end
            packet.time=s.time
            if not observer or (frame>=66 and frame%3==0) then
                if observer then View.observe(packet) else View.display(packet) end
                workspace.CurrentCamera.CFrame=CFrame.lookAt(Vector3.new(0,23,22),Vector3.new(0,1,0))
                local scene=View.capture(now,observer)
                stage=scene.root
                local wing=scene.actors[1].drones
                if not observer then
                    for _,w in ipairs({controls,touch}) do
                        w.update(a,s.time)
                        visible(w,frame<9,frame>=9)
                        if frame==20 then assert(w.slots[2].title.Text:find("×2")) end
                        if frame==36 then assert(w.slots[1].hint.Text:find("减伤")) end
                        if frame==105 then
                            for _,slot in ipairs(w.slots) do
                                assert(not slot.button.AutoButtonColor and slot.hint.Text:find("冷却"))
                                assert(not C.useDrone(s,1,slot.id) and a.drones[slot.id]==1)
                            end
                        end
                        if frame==118 then
                            assert(not wing.shield and w.slots[1].hint.Text:find("冷却") and not w.slots[1].hint.Text:find("减伤"))
                        end
                        if frame==167 or frame==207 or frame==247 then
                            local index=frame==167 and 2 or frame==207 and 1 or 3
                            assert(w.slots[index].hint.Text:find("0.1 秒",1,true))
                            assert(not w.slots[index].button.AutoButtonColor)
                        end
                        if frame==168 or frame==208 or frame==248 then
                            local index=frame==168 and 2 or frame==208 and 1 or 3
                            assert(w.slots[index].button.AutoButtonColor and not w.slots[index].hint.Text:find("冷却"))
                        end
                        if frame==306 then
                            for _,slot in ipairs(w.slots) do assert(slot.hint.Text=="本场用尽") end
                        end
                    end
                    if frame==20 then
                        assert(wing.pods.ice and wing.pods.blast and wing.pods.flight)
                        assert(controls.slots[2].title.Text:find("X") and not touch.slots[2].title.Text:find("X"))
                    end
                end
                if wing then
                    if wing.shield then seen.shield=true end
                    for _,q in ipairs(a.drones.drops) do
                        local fx=assert(wing.drops[q.id])
                        assert(fx.parts.Shell and fx.parts.Shadow and (fx.parts.LandingZone~=nil)==fx.ice and (fx.parts.Warning1~=nil)==fx.ice)
                        local p=fx.parts.Shell.Position
                        if p.Y>7.8 then seen[q.drone]=true end
                        if s.time-q.born>(q.land-q.born)*.85 then
                            assert((fx.to.X-p.X)*q.nx+(fx.to.Z-p.Z)*q.ny>.15,"lost forward motion")
                            assert(fx.parts.Shell.CFrame.RightVector.Y<-.25,"shell is not diving")
                            seen.plunge=true
                        end
                    end
                end
                for _,g in ipairs(scene.strikes or {}) do
                    if g.parts.Shard1 then seen.freeze=true end
                    if g.parts.Ember1 then seen.explosion=true end
                    if g.steam then seen.steam=true end
                    if g.parts.FlameBlade1 then seen.jet=true end
                    if g.parts.IceChip1 then assert(g.combo and g.mark.parts.Quench1) seen.quench=true end
                    if g.parts.JetSteam1 then seen.jetSteam=true end
                    if g.combo then assert(not g.miss and g.id=="blast") end
                    if g.settled then
                        assert(not next(g.parts),"airborne debris survived the burst")
                        local mark=g.mark.parts
                        if g.id=="ice" and not g.melt then
                            assert(mark.IceCrack6 and mark.Barb1_1 and not mark.Glaze.CanCollide)
                            seen.iceMark=true
                        elseif g.id=="blast" then
                            assert(mark.Furrow0 and mark.Coal and not mark.Burn.CanQuery)
                            seen.crater=true
                        end
                    end
                end
                local lock=scene.actors[2].prison
                if b.sealUntil then
                    assert(lock and not lock.thaw and lock.parts.Plate1 and lock.tenth>0 and lock.tenth<=10)
                    assert(not scene.actors[2].shockSnapshot and b.vx==0 and b.vy==0)
                    if lock.parts.Fork1 then seen.cracks=true end
                    if lock.split then seen.inner=true end
                elseif lock then
                    assert(lock.thaw and not lock.timer.Enabled)
                    seen.thaw=true
                end
                if frame==159 then assert(seen.iceMark and seen.crater and #scene.strikes==2) end
                if pass>1 then
                    assert(not scene.shake and not scene.icePulse and not scene.blastPulse,"muted camera moved")
                elseif scene.shake then
                    assert(scene.shake.Magnitude<=.52001)
                    if scene.icePulse then seen.iceKick=true end
                    if scene.blastPulse then seen.blastKick=true end
                end
                if pass==1 then
                    print("KICK103",frame,scene.shake and scene.shake.X or 0,scene.shake and scene.shake.Z or 0)
                    local function label(gui,caption,point,w,h)
                        local pos=point+gui.StudsOffsetWorldSpace
                        print("TEXT104",frame,table.concat({caption.Text,caption.TextColor3:ToHex(),caption.TextSize,
                            caption.TextTransparency or 0,pos.X,pos.Y,pos.Z,gui.SizeOffset.X*w,gui.SizeOffset.Y*h},"|"))
                    end
                    if lock and not lock.thaw then label(lock.timer,lock.label,scene.actors[2].now,76,21) end
                    for _,burst in ipairs(scene.bursts) do
                        if burst.label.Name=="DroneDamage" then
                            label(burst.gui,burst.label,burst.center,239,48)
                            if burst.label.Text:find("绝对冰封  −16") then seen.iceText=true end
                            if burst.label.Text:find("重炮直击  −32") then seen.blastText=true end
                            if burst.label.Text:find("冰火爆裂  −32") then seen.comboText=true end
                        end
                    end
                    dump(frame,scene)
                    for i=1,4 do
                        local item=panels[i]
                        if item.button.Visible then
                            local n=0
                            for _,mark in ipairs(item.button:GetDescendants()) do
                                if mark.Name=="Tick" and mark.BackgroundColor3==item.color then n=n+1 end
                            end
                            print("BAR102",frame,table.concat({item.button.Name,tostring(item.x),
                                item.title.Text,item.hint.Text,item.color:ToHex(),item.title.TextColor3:ToHex(),tostring(n)},"|"))
                        end
                    end
                end
                if frame==330 then
                    assert(not next(wing.drops) and not next(wing.pods) and not wing.shield)
                    assert(#scene.strikes==1 and not scene.shake and not lock)
                    for _,g in ipairs(scene.strikes) do assert(g.id=="blast") end
                    for _=1,360 do C.step(s,1/60) end
                    packet.time=s.time
                    storage.CourtView:SetAttribute("TestNow",now+6)
                    storage.PlantEffects:SetAttribute("TestNow",now+6)
                    if observer then View.observe(packet) else View.display(packet) end
                    assert(#View.capture(now+6,observer).strikes==0,"ground marks survived cooldown")
                end
                if frame%12==0 then task.wait() end
            end
        end
        assert(b.hp==144 and not a.pendingPair and not C.special(s,1,0),"unexpected total "..b.hp)
        assert(seen.shield and seen.plunge and seen.ice and seen.blast and seen.freeze and seen.explosion,"incomplete sky effects")
        assert(seen.steam and seen.inner and seen.cracks and (seen.thaw or display.reduce),"ice shell or steam missing")
        if pass==1 then
            assert(seen.jet and seen.quench and seen.jetSteam,"missing combo") assert(seen.iceKick and seen.blastKick,"both hits need recoil")
            assert(seen.iceText and seen.blastText and seen.comboText,"damage caption missing")
        end
        controls.update(nil,s.time)
        visible(controls,false,false)
        if not observer then View.display({phase="garden"}) assert(not stage.Parent) end
        print("DRONEPASS",pass,observer and "observer" or "local")
    end
    overlay:Destroy()
    return "PASS independent cooldown dials, keyboard and touch timers, 1 s pin, steam, 156 damage, recoil, observer, muted camera, reduced motion, cleanup"
end
local ok,msg=pcall(run)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("DroneCheck",msg)
storage.DroneResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("DRONE RESULT",result)
if result==nil then task.wait(97) end
print("DONE")
