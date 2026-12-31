-- Validate the fire rig, impact visibility and palettes on both courts.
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
task.delay(100,function() test:EndTest("TIMEOUT") end)
]=]
for _,m in ipairs({store.CourtView,store.PlantEffects}) do
    m.Source=m.Source:gsub("os%.clock%(%)","(script:GetAttribute('TestNow') or os.clock())")
end
store.CourtView.Source=store.CourtView.Source:gsub("return View%s*$",[=[
function View.capture(t,observer)
    local scene=observer and spectators[99] or active
    draw(scene,t)
    return scene
end
return View
]=])
store.GardenFX.Source=store.GardenFX.Source:gsub("return G%s*$","function G.probe(name) return templates[name] end\nreturn G")
game.StarterPlayer.StarterPlayerScripts.DuelClient.Source=[=[
local storage=game.ReplicatedStorage
local function run()
    local C=require(storage.Combat)
    local models=require(storage.PlantModels)
    local View=require(storage.CourtView)
    local service=game:GetService("RunService")
    service:UnbindFromRenderStep("GardenCourt")
    local cast=require(storage.GardenCast)
    local fx=require(storage.GardenFX)
    local hud=require(storage.DuelHud)
    local display=require(storage.DisplaySettings)
    local timing=require(storage.ShowTiming)
    local audio=require(storage.CourtAudio)
    audio.play=function() end
    local clock=101
    local function stamp()
        storage.CourtView:SetAttribute("TestNow",clock)
        storage.PlantEffects:SetAttribute("TestNow",clock)
    end
    local function render(s,observer)
        stamp()
        if observer then View.observe(s) else View.display(s) end
        return View.capture(clock,observer)
    end
    models.prepareCourt()
    fx.prepare("AzureTorch")
    local timeout=os.clock()+39
    local gui=Instance.new("Frame")
    local w,m=require(storage.GardenUI).portrait(gui,"Torch",false,1)
    local samples={}
    for _,wing in ipairs({false,true}) do
        local play=fx.torchPreview(w,m,wing)
        local fallback=false
        repeat
            play(0)
            play(wing and 1.37 or .87)
            task.wait(.15)
            local label=wing and "AzureSolarWingR" or "AzureBreathStream"
            local found=false
            for _,p in ipairs(w.AzurePreview:GetChildren()) do
                if p.Name==label then
                    if p:IsA("MeshPart") and p.Transparency<1 then found=true
                    elseif p:IsA("Part") then fallback=true end
                end
            end
            if found then print("READY157",label,fallback) break end
            assert(os.clock()<timeout,"missing mesh "..label.." template="..tostring(fx.probe(label)))
        until false
        w.AzurePreview:Destroy()
    end
    gui:Destroy()
    print("BAG157 two meshes, breath + wing")
    repeat task.wait(.12) until cast.ready("Torch") or os.clock()>timeout
    for _,id in ipairs({"Torch","AzureTorch"}) do fx.prepare(id) end
    for _,name in ipairs({"BreathStream","SerpentBlaze","AzureRibbon","AzureSerpentRim","AzureSerpentWave","AzureSerpentBasin","AzureSerpentFault","AzureSerpentPearl"}) do
        repeat task.wait(.1) until fx.probe(name) or os.clock()>timeout
        assert(fx.probe(name),"missing template "..name)
    end
    local ready,baked=cast.ready("Torch")
    assert(ready and baked,"no rig")
    local dragon=require(storage.Dragon)(CFrame.new,CFrame.Angles)
    local detail=require(storage.TorchFive)
    local function finishHead(t,fx)
        local o=CFrame.new()
        local len,alpha
        dragon.finale(o,CFrame.new(8,0,0),o,o,t,1.98,false,false,function(name,cf,x,y,z,fade)
            if name=="SunDrake" then len,alpha=x,fade end
        end,fx)
        return len,alpha
    end
    local peak=finishHead(1.29,detail)
    local contact,press=finishHead(2.04,detail)
    assert(peak and math.abs(peak/.996-2.0745)<.001,"wrong azure finish size")
    assert(contact and contact<peak and press>.55,"dragon obscures finisher")
    assert(not finishHead(2.081,detail) and finishHead(2.081,nil),"incorrect exit or altered normal finish")
    print("EXIT157",peak,press)
    local function curves(pool)
        local active=0
        local count=pool.curveCount or 0
        assert(count<=7 and #(pool.curves or {})<=7,"unbounded flame curves")
        for i,q in ipairs(pool.curves or {}) do
            assert(i<=count or not q.visible,"stale curve")
            if q.visible then
                active+=1
                for j=1,q.n do
                    local p=q[j]
                    assert(p.line.Enabled and p.wire.Enabled and p.soft,"lost thread")
                    assert(p.knot.WorldPosition.Magnitude<300 and p.line.Width1<.45,"invalid filament")
                    assert((p.knot.WorldPosition-q[j-1].knot.WorldPosition).Magnitude<12,"disconnected filament")
                end
            else
                assert(not q[1].line.Enabled and not q[1].wire.Enabled,"leaking curve")
            end
        end
        if display.reduce or pool.light or display.peak==0 then assert(active==0,"simplified mode emitted curves") end
        return active
    end
    local function dump(frame,scene,tag)
        for seat,rig in pairs(scene.seeds.spines or {}) do
            if not rig.mesh then continue end
            for i=0,#rig.rows do
                local row={}
                for _,v in ipairs(rig.rows[i]) do
                    local p=rig.shell.CFrame*rig.mesh:GetPosition(v.id)
                    local n=rig.mesh:GetNormal(v.normal)
                    local c=rig.mesh:GetColor(v.color)
                    assert(p.Magnitude<250 and math.abs(n.Magnitude-1)<.001,"spine vertex out of range")
                    row[#row+1]=string.format("%.5f %.5f %.5f %d %.4f %.4f %.4f",p.X,p.Y,p.Z,tonumber(c:ToHex(),16),n.X,n.Y,n.Z)
                end
                print("LOFT157",frame,seat,i,table.concat(row,";"))
            end
        end
        for _,q in ipairs(scene.seeds.curves or {}) do
            if not q.visible then continue end
            local row={}
            for j=0,q.n do
                local knot=q[j].knot
                local p=knot.WorldPosition
                local normal=knot.WorldAxis*q[j].handle
                local rec=q[math.max(j,1)]
                local line,wire=rec.line,rec.wire
                row[#row+1]=string.format("%.5f %.5f %.5f %.5f %.5f %.5f %.5f %.5f %.5f %.5f",p.X,p.Y,p.Z,normal.X,normal.Y,normal.Z,
                    j==0 and line.Width0 or line.Width1,j==0 and wire.Width0 or wire.Width1,line.Transparency.Keypoints[1].Value,wire.Transparency.Keypoints[1].Value)
            end
            print("FLOW157",frame,table.concat(row,";"))
        end
        local rows={}
        local function flush()
            print(tag or "FIRE157",frame,table.concat(rows,";"))
            table.clear(rows)
        end
        for _,p in ipairs(scene.root:GetDescendants()) do
            if p:IsA("BasePart") and p.Transparency<.99 and p.Name~="AzureFlameSpine" and p.Name~="Heading" and p.Name~="Pointer"
                and p.Name~="AimGuide" and p.Name~="AimDot" and p.Position.Y>-.08 then
                local family=p:IsDescendantOf(scene.actors[2].root) and scene.actors[2].kind or "Torch"
                local name=p:IsA("MeshPart") and p.Name or "Oval"
                if p:IsA("Part") and p.Shape==Enum.PartType.Block and not p:FindFirstChildWhichIsA("DataModelMesh") then
                    family,name="Turf","Block"
                end
                if p:IsA("WedgePart") or (p:IsA("Part") and p.Shape==Enum.PartType.Wedge) then family,name="Turf","IceWedge" end
                local profile=p:GetAttribute("Profile")
                if profile then family,name="Turf",profile end
                if family=="Torch" and p:IsA("MeshPart") then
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


    local function sample(frame,scene)
        if samples[frame] then return end
        samples[frame]=true
        dump(frame,scene)
    end
    local function shown(pool,name)
        return pool.meshes[name] and pool.meshes[name].n or 0
    end
    local function proportion(pool,pose)
        local face=pool.meshes.AzureSunDrake
        local back=pool.meshes.AzureDrakeScale
        assert(face and face.n==1 and back and back.n>=9,"missing parts "..pose)
        local wide,index=0,0
        for i=1,back.n do
            if back[i].Size.Z>wide then wide,index=back[i].Size.Z,i end
            if i>1 then
                assert((back[i].Position-back[i-1].Position).Magnitude<(back[i].Size.X+back[i-1].Size.X)*.5,
                    "gap in spine "..pose)
            end
        end
        local ratio=face[1].Size.Z/wide
        print("RATIO157",pose,ratio,face[1].Size.Z,wide,index,back.n)
        assert(index>=3 and index<back.n*.65 and back[1].Size.Z<wide*.84 and back[back.n].Size.Z<wide*.57,
            "missing shoulder taper "..pose)
        -- SunDrake now excludes both independently moving whiskers and horns.
        assert(ratio>=1.55 and ratio<=1.85,"muzzle and chest "..pose)
        for _,key in ipairs({"AzureDrakeAntlers","AzureDrakeWhiskerL","AzureDrakeWhiskerR"}) do
            local bin=pool.meshes[key]
            assert(bin and bin.n==1 and (bin[1].Position-face[1].Position).Magnitude<face[1].Size.X,"loose "..key)
        end
    end
    local function new(plants,gen)
        local s=C.new(plants,{0,math.pi})
        s.field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit}
        s.phase,s.generation,s.seat="fight",gen,1
        s.looks={{tier=5,skin=1,effects=true},{tier=1,skin=1,effects=true}}
        return s
    end
    local panel=hud.serpent(function()
        local p=Instance.new("TextButton")
        return p, Instance.new("TextLabel",p),Instance.new("TextLabel",p)
    end,true,C)
    for pass,values in ipairs({{5,true},{1,true},{4,true},{5,false},{5,true}}) do
        local s=new({"Torch","Pea"},pass)
        local blue=pass==1 or pass==5
        s.looks[1].tier,s.looks[1].effects=table.unpack(values)
        local a,b=table.unpack(s.balls)
        a.x,a.y,b.x,b.y=62,93,155,71
        a.vx,a.vy,b.vx,b.vy=0,0,0,0
        a.nextShot,b.nextShot,b.manual=.05,math.huge,true
        local prefix=blue and "Azure" or ""
        local hits,last,launch,wall,core=0,0,0,0,0
        local seen={}
        for tick=0,pass<=2 and 447 or 44 do
            if tick>0 then
                a.aim=math.atan2(b.y-a.y,b.x-a.x)
                C.step(s,1/60)
            end
            if a.pending=="Wyrm" then C.fireControl(s,1,"manual") end
            if tick%2==0 then
                clock+=1/30
                local scene=render(s)
                local unit,pool=scene.actors[1],scene.seeds
                local active=curves(pool)
                assert(unit.torchFive==blue)
                panel.update(a,s.time,s.looks[1])
                local pearl=panel.button.SkillDial.Pearl.BackgroundColor3
                assert((pearl.B>pearl.R)==blue,"HUD stale")
                if blue then assert(unit.model.Breath.Transparency==1,"yellow mouth") end
                if tick==14 then
                    assert((pool.haloCount>0)==blue,"missing or stale halo pass="..pass.." count="..pool.haloCount)
                    if blue then
                        assert(active>=2,"breath seam missing")
                        assert(pool.halos and pool.halos[1].image and pool.halos[1].image.gui.Enabled,"no feathered glow")
                    end
                end
                if not blue then assert(not pool.azure or pool.haloCount==0,"stale emission") end
                for name,bin in pairs(pool.meshes) do
                    if bin.n>0 then
                        assert((name:sub(1,5)=="Azure")==blue,"wrong emitter "..name)
                        seen[name]=true
                    end
                end
                for _,e in ipairs(s.events) do
                    if e.id>last then
                        last=e.id
                        if e.fx=="Flare" and e.kind=="hit" then hits+=1
                        elseif e.fx=="Wyrm" and e.kind=="bloom" then launch=tick
                        elseif e.fx=="Wyrm" and e.kind=="hit" then core=tick
                        elseif e.fx=="DragonBurst" and e.kind=="scatter" then wall=tick end
                    end
                end
                if pass==1 then
                    if tick==14 or tick==24 or tick==32 or tick==48 or tick==220 then sample(tick,scene) end
                    if a.pending=="Wyrm" and a.wind-s.time<.139 then sample(250,scene) end
                    if launch>0 and tick==launch+12 then assert(active>=2,"wing trails") proportion(pool,"flight") sample(260,scene) end
                    if core>0 and tick==core+4 then
                        sample(270,scene)
                        assert(shown(pool,"AzureSunDrake")==0 or pool.meshes.AzureSunDrake[1].Transparency>.45,"face still covered")
                    end
                    if core>0 and wall==0 then
                        if tick==core+8 then sample(271,scene) end
                        if tick==core+16 then sample(272,scene) end
                        if tick==core+24 then sample(273,scene) end
                        print("BEFORE157",tick-core,shown(pool,"AzureSunDrake"),shown(pool,"AzureSolarWingR"))
                    end
                    if core>0 and tick==core+8 and wall==0 then
                        assert(shown(pool,"AzureSunDrake")==0 and shown(pool,"AzureSolarWingR")==0,"dragon lingered")
                        assert(shown(pool,"AzureFlameHeart")>0,"missing through shot")
                    end
                    if wall>0 and tick==wall+8 then
                        assert(shown(pool,"AzureCrescent")>=3 and shown(pool,"AzureFlameHeart")>0, "incomplete wall burst")
                        for k=1,shown(pool,"AzureFireMote") do
                            assert(pool.meshes.AzureFireMote[k].Size.Magnitude<2.6, "enlarged spark hides wall")
                        end
                        sample(280,scene)
                    end
                elseif pass==2 then
                    if tick==24 then sample(25,scene) end
                    if launch>0 and tick==launch+12 then
                        sample(261,scene)
                        assert(shown(pool,"SunDrake")==1 and shown(pool,"SolarWingR")>0 and shown(pool,"DrakeScale")>=5,"warm drake")
                        assert(shown(pool,"AzureDrakeAntlers")==0 and shown(pool,"AzureDrakeVeilR")==0,"blue art on orange")
                    end
                end
                if tick%44==0 then task.wait() end
            end
        end
        assert(core>0 and wall>core+24 and samples[272],"missing test window")
        return "PASS V157 flight recorded, head missing after hit"
    end
end
local ok,msg=xpcall(run,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(46) end
print("DONE")
