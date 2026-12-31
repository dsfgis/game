-- Local, unsaved Studio exercise of both player and spectator presentation.
local test=game:GetService("StudioTestService")
local store=game.ReplicatedStorage
local result=Instance.new("RemoteEvent",store)
result.Name="FrostResult"
local scripts=game.StarterPlayer.StarterPlayerScripts
for _,o in ipairs(game:GetDescendants()) do
    if o:IsA("LuaSourceContainer") and (o:IsDescendantOf(store) or o:IsDescendantOf(scripts) or o:IsDescendantOf(game.ServerScriptService)) then
        local f,why=loadstring(o.Source)
        assert(f,o.Name.." "..tostring(why))
    end
end
print("FROST compiled")
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.FrostResult.OnServerEvent:Once(function(_,msg) print("FROST SERVER",msg) test:EndTest(msg) end)
task.delay(258,function() test:EndTest("TIMEOUT") end)
]=]
for _,m in ipairs({store.CourtView,store.PlantEffects}) do
    m.Source=m.Source:gsub("os%.clock%(%)","(script:GetAttribute('TestNow') or os.clock())")
end
store.GardenFX.Source=store.GardenFX.Source:gsub("return G%s*$",[=[
function G.frostWarm()
    local count=0
    for _,k in ipairs({"IceMirror","FrostShard","IceFloe","GlacierGlass","QuartzBlade","FrostWake","FrostWave","RimeArc","PolarJet","RimeDart","CrownLance","AuroraSail","PrismWing","IceHeart"}) do
        if templates[k] then count=count+1 end
    end
    for _,tag in ipairs({"Dawn","Night"}) do
        for _,k in ipairs({"IceMirror","FrostShard","IceFloe","GlacierGlass","QuartzBlade","FrostWake","FrostWave","RimeArc","PolarJet","RimeDart","CrownLance","AuroraSail","PrismWing","IceHeart","Vane","Facet","Plume","Pearl","Cygnus","FlightWing","Pane1","Pane2","Pane3"}) do
            if templates[tag..k] then count=count+1 end
        end
    end
    return count
end
return G
]=])
store.CourtView.Source=store.CourtView.Source:gsub("return View%s*$",[=[
function View.capture(t,watch,final)
    local scene=watch and spectators[99] or active
    if final then scene.show.at=workspace:GetServerTimeNow()-final end
    draw(scene,t)
    return scene
end
return View
]=])
scripts.DuelClient.Source=[=[
-- Batch the numeric geometry records so the Studio log panel never has
-- to queue a separate redraw per mesh, especially during three-body casts.
local rawPrint=print
local pending={}
local function flush()
    if #pending>0 then rawPrint(table.concat(pending,"\n")) table.clear(pending) end
end
local function print(name,...)
    if name=="FROSTPOSE" or name=="FROSTSHOT" or name=="FROSTARC" or name=="FROSTFOG" then
        local row={name}
        for j=1,select("#",...) do row[j+1]=tostring(select(j,...)) end
        pending[#pending+1]=table.concat(row," ")
        if #pending==14 then flush() end
    else
        flush()
        rawPrint(name,...)
    end
end
local function run()
    local storage=game.ReplicatedStorage
    local C=require(storage.Combat)
    local book=require(storage.PlantBook)
    local view=require(storage.CourtView)
    require(storage.PlantModels).prepareCourt()
    local cast=require(storage.GardenCast)
    local gui=require(storage.GardenUI)
    local cues={}
    local recordEnd=false
    local showfx=require(storage.ShowEffects)
    local playCue=showfx.sound
    showfx.sound=function(stage,sec,id,gain,pitch,slot)
        if recordEnd and stage.t>=sec and (stage.prev or -1)<sec and stage.t-sec<.15 then
            print("FROSTEND",sec,id,gain,pitch,slot or id)
        end
        return playCue(stage,sec,id,gain,pitch,slot)
    end
    require(storage.CourtAudio).play=function(scene,id,at,gain,pitch,key)
        if scene.seat==1 and type(key)=="string" and (key:sub(1,3)=="ice" or key:sub(1,6)=="sixIce" or key:sub(1,6)=="mirror" or key:match("^exchange") or key:match("^quill") or key:match("^lance") or key:match("^sixthFrost") or key:match("^promoted")) then
            print("FROSTCUE",math.floor(.5+(at-135)*60),id,gain,pitch,key)
            cues[key]=at
        end
    end
    local display=require(storage.DisplaySettings)
    game:GetService("RunService"):UnbindFromRenderStep("GardenCourt")
    assert(C.isPlayable("Frost") and table.find(book.order,"Frost"))
    local panel=Instance.new("Frame")
    local style=2
    local port,card=gui.portrait(panel,"Frost",true,2,style)
    cast.winter(3-style)
    local deadline=os.clock()+40
    repeat task.wait(.12) until cast.ready("Frost") and cast.winter(1) and cast.winter(2) or os.clock()>deadline
    local loaded,sculpt=cast.ready("Frost")
    assert(loaded,"bake timeout")
    print("FROST sculpt",sculpt,card:GetAttribute("Sculpted"))
    assert(sculpt,"Frost should load high detail geometry on the test machine")
    for _,name in ipairs({"IcePod","IceBell","GlacierEyes","GlacierEyeR","IceLids","IceLidR","IceBreath","IceCheeks","IceClosed","IceSoft","IceRound","IceSeal","IceFull","IceBurst","IceTight","IcePurse","IcePrism1","IcePrism5","IcePrism8","FrostLeafRight","FrostLeafBackL","FrostLeafBackR","MintStem","FrostLeaves","FrostCalyx"}) do
        assert(card:FindFirstChild(name) and card[name]:IsA("MeshPart"),name.." not baked")
    end
    local skin=require(storage.GardenSkin)
    local join=Vector3.new(require(storage.PlantShape).frostJoin,0,0)
    local origin={}
    local function edge(rig,poses)
        local p
        for _,pose in ipairs(poses) do
            local mesh=rig[pose[2]]
            if mesh.Transparency==0 then assert(not p) p=mesh end
        end
        assert(p and p.Material==Enum.Material.Plaster,"unpainted surface")
        return p.CFrame:PointToWorldSpace(origin[p.Name]*p.Size)
    end
    local size=card.IcePod.Size
    assert(math.abs(size.X-size.Z)<.068 and size.X/size.Y<1.04 and size.Y>2.28 and size.Y<2.39,"head proportion")
    assert(card.IcePrism3.Transparency>0 and card.IcePrism3.Transparency<.09)
    assert(not card.FrostCalyx.DoubleSided and not card.IceBell.DoubleSided and not card.IcePod.DoubleSided)
    assert(card.FrostCalyx.Transparency==0 and card.MintStem.Transparency==0)
    print("FROST fresh model",card.IceBell.Size,card.FrostLeaves.Size)
    print("FROST diameter",size)
    local function portrait(m,frame)
        for _,part in ipairs(m:GetChildren()) do
            if part:IsA("BasePart") and part.Transparency<1 then
                print("FROSTPOSE",frame,part.Name,part.Size,m.PrimaryPart.CFrame:ToObjectSpace(part.CFrame),part.Transparency)
            end
        end
    end
    portrait(card,991)
    local repair=cast.model("Frost",true,style)
    local held=repair.PrimaryPart
    repair.IcePod:Destroy()
    cast.pose(repair,CFrame.new(4,0,0),2)
    assert(repair.PrimaryPart==held and repair:FindFirstChild("IcePod") and repair:GetAttribute("Sculpted"),"repair missing pod")
    repair.IceBell:Destroy()
    cast.pose(repair,CFrame.new(5,0,0),3)
    assert(repair.PrimaryPart==held and repair:GetAttribute("Geometry")=="Basic" and repair.Mouth.Transparency<1 and repair.IcePod.Transparency<1 and repair.WinterSilver,"basic restore")
    cast.pose(repair,CFrame.new(),4.25)
    assert(repair.PrimaryPart==held and repair:GetAttribute("Sculpted") and repair.IceBell,"auto healing after repeat loss")
    display.modelMode=2
    cast.pose(repair,CFrame.new(),4.5)
    display.modelMode=1
    cast.pose(repair,CFrame.new(),5)
    assert(repair.PrimaryPart==held and repair:GetAttribute("Sculpted") and repair.IceBell,"automatic restore")
    repair:Destroy()
    print("FROST restoration PASS",style)
    local testRig=cast.model("Frost",true,style)
    local testUnit={snapshot={},image=true,phase=0,sim=0}
    for i=1,3 do
        local bearing=(i-1)*math.pi/2
        cast.pose(testRig,CFrame.Angles(0,bearing,0),0,testUnit,false)
        if i==1 then
            for _,poses in ipairs({skin.frostCheeks,skin.frostMouth}) do
                for _,pose in ipairs(poses) do
                    local p=testRig[pose[2]]
                    origin[p.Name]=p.CFrame:PointToObjectSpace(testUnit.iceHead:PointToWorldSpace(join))/p.Size
                end
            end
        end
        local front,other=testRig.GlacierEyes,testRig.GlacierEyeR
        assert(front.Transparency==0 and other.Transparency==0)
        local left,right=testUnit.iceHead:PointToObjectSpace(front.Position),testUnit.iceHead:PointToObjectSpace(other.Position)
        assert((front.Size-other.Size).Magnitude<.001,"unequal eye sizes")
        assert(left.Z>.69 and right.Z<-.69 and (left-right*Vector3.new(1,1,-1)).Magnitude<.001,"eye drift")
        assert(math.abs(left.Y-.54)<.09,"eye height")
        print("FROST EYES",i,left,right,front.Size)
        portrait(testRig,991+i*2)
    end
    testRig:Destroy()
    print("FROST face seats pass")
    local fx=require(storage.GardenFX)
    local boot=os.clock()
    fx.prepare("Frost")
    fx.prepare("FrostFive")
    fx.prepare("Dawn")
    fx.prepare("Night")
    assert(book.skinGrade("Frost",2).prism and card.WinterPlumes and card.WinterPinions and card.WinterMantle and card.WinterSilver and card.WinterPetals)
    repeat task.wait(.091) until fx.frostWarm()==60 or os.clock()-boot>24
    print("FROST optics",fx.frostWarm(),os.clock()-boot)
    assert(fx.frostWarm()==60,"Frost templates not warmed")
    assert(book.quality.Frost==4 and book.quality.Double==4)
    assert(C.plants.Double.price==150 and C.plants.Melon.price==200 and C.plants.Frost.price==150)
    for i=1,2 do
        local preview=fx.frostPreview(port,card,i==2,style,true)
        preview(0)
        preview(1.05)
        local folder=port:FindFirstChild("CrystalPreview")
        assert(folder and folder:FindFirstChild(i==2 and "CrownLance" or "RimeDart"))
        assert(folder:FindFirstChild("CometThread") and folder:FindFirstChild("HaloShard"))
        assert(folder:FindFirstChild("AuroraFold") and folder:FindFirstChild("PrismHeart"))
        local wings=0
        for _,part in ipairs(folder:GetChildren()) do
            if part.Name=="OrbitBlade" and part.Transparency<1 then wings=wings+1 end
        end
        assert(wings==(i==2 and 4 or 0),"deployed knives")
        preview(1.92)
        for _,part in ipairs(folder:GetChildren()) do
            if part.Name=="CrownLance" or part.Name=="RimeDart" then assert(part.Transparency==1,"lingering preview") end
        end
        folder:Destroy()
    end
    for i=1,2 do
        local preview=fx.frostPreview(port,card,i==2,style,false)
        preview(0)
        preview(1.05)
        local folder=port:FindFirstChild("CrystalPreview")
        assert(folder:FindFirstChild(i==2 and "IceHarpoon" or "RimePearl"))
        assert(not folder:FindFirstChild("HaloShard") and folder:FindFirstChild("RimeVane"))
        folder:Destroy()
    end
    print("FROST bag, prices and both attack previews pass")
    for mode=1,3 do
        local watch=mode==3
        display.sparse=mode==2
        display.reduce=mode==2
        local s=C.startDuel({"Frost",mode==2 and "Frost" or "Pea"},{0,math.pi})
        s.field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit}
        s.phase,s.generation,s.seat=watch and "observe" or "fight",mode,not watch and mode or nil
        s.looks={{tier=5,skin=2,form=style,effects=true},{tier=1,skin=1,effects=true}}
        local a,b=table.unpack(s.balls)
        a.x,a.y,b.x,b.y=51,80,174,80
        a.vx,a.vy,b.vx,b.vy=0,0,0,0
        a.nextShot,b.nextShot=.41,math.huge
        local flags={}
        local peak,beamPeak,tailSamples=0,0,0
        local crest,breakAt,settled,angleChange,prevPlume
        local wall=0
        local start
        math.randomseed(995)
        for frame=1,705 do
            if s.time>=3.01 and s.time<3.61 then a.vx,a.vy=44,0
            elseif s.time>=3.61 and s.time<4.41 then a.vx,a.vy=0,41
            else a.vx,a.vy=0,0 end
            if s.time>=7.45 and not a.swapped and a.echo and C.canSwap(a,s.time,b) then
                local target=C.swapTarget(a,s.time)
                local tx,ty=target.x,target.y
                assert(C.swap(s,1) and a.x==tx and a.y==ty)
                print("FROSTPAIR",target==a.mirror and "opposite" or "same",frame,mode)
                flags.tripleSwap=true
            end
            if C.canFrost(a) and s.time>=6.24 then assert(C.special(s,1,0)) end
            if mode==2 and a.frostUsed and not b.frostUsed then b.frostReady=true assert(C.special(s,2,0)) end
            if a.frostUsed and s.time>=11.4 then C.swap(s,1) end
            a.aim=math.atan2(b.y-a.y,b.x-a.x)
            C.step(s,1/60)
            if frame%2==0 or frame==1 then
                local clock=120+mode*15+s.time
                storage.CourtView:SetAttribute("TestNow",clock)
                storage.PlantEffects:SetAttribute("TestNow",clock)
                if watch then view.observe(s) else view.display(s) end
                local scene=view.capture(clock,watch)
                local unit=scene.actors[1]
                local pool=scene.seeds
                assert(unit.frostPort and unit.frostPort.X==unit.frostPort.X)
                local function seam(rig)
                    local d=(edge(rig,skin.frostCheeks)-edge(rig,skin.frostMouth)).Magnitude
                    assert(d<.0002,"collar separated "..d.." at "..frame)
                end
                seam(unit.model)
                assert(unit.frostStyle==style and unit.model:GetAttribute("FrostForm")==style)
                if unit.echoRig then
                    assert(unit.echoRig.frostStyle==style and unit.echoRig.model:GetAttribute("FrostForm")==style,"third colour")
                end
                if unit.reflection then
                    local expected=mode==1 and 3-style or style
                    assert(unit.reflection.frostStyle==expected and unit.reflection.model:GetAttribute("FrostForm")==expected,"first image")
                end
                if mode~=1 then
                    for _,event in ipairs(pool.events) do
                        if event.style then assert(event.style==style,"rival hit colour") end
                    end
                    for key,bin in pairs(pool.meshes) do
                        assert(bin.n==0 or not key:find(style==1 and "^Night" or "^Dawn"),"opposing colour leak "..key)
                    end
                end
                for index,body in ipairs(scene.actors) do
                    if body.model:FindFirstChild("IcePod") then
                        assert(body.model.IcePod.LocalTransparencyModifier==0,"caster changed")
                        assert(body.model.IcePrism8 and body.model.FrostLeafBackR and #body.iceCuts==8)
                        local function checkImage(rig)
                            if not rig then return end
                            local owner=s.seat==index
                            local function check(part,opacity)
                                assert(math.abs(part.LocalTransparencyModifier-(owner and opacity or 0))<.001,
                                    "ghost seat "..index.." "..part.Name.." "..part.LocalTransparencyModifier.." mode "..mode)
                            end
                            local model=rig.model
                            seam(model)
                            check(model.IcePod,.58)
                            check(model.IceBell,.58)
                            check(model.IceClosed,.58)
                            check(model.IceCheeks,.58)
                            check(model.IcePrism8,.5)
                            check(model.FrostLeafBackR,.58)
                            check(model.GlacierEyes,.32)
                            check(model.GlacierEyeR,.32)
                            check(model.IceLidR,.32)
                            assert((model.GlacierEyes.Transparency==0)~=(model.IceLids.Transparency==0))
                            assert(model.IcePrism8.Transparency==body.model.IcePrism8.Transparency)
                            flags[owner and "myGhost" or "opaque"]=true
                        end
                        checkImage(body.reflection)
                        checkImage(body.echoRig)
                    end
                end
                for name,rig in pairs(pool.refractions or {}) do
                    flags[name]=true
                    if mode~=1 then assert(rig.style==style,"projection colour leak") end
                end
                peak=math.max(peak,pool.n+pool.used)
                beamPeak=math.max(beamPeak,pool.flowN)
                if pool.n+pool.used>=pool.cap then wall=wall+1 print("FROST peak",frame,pool.cap,mode) end
                for _,v in pairs(pool.wakes or {}) do
                    if v.track then
                        tailSamples=math.max(tailSamples,#v.track)
                        assert(#v.track<=24 and v.mileage>=0 and v.track[#v.track].at==v.mileage)
                    end
                end
                local plume=unit.model.WinterPlumes.CFrame:ToObjectSpace(unit.model.WinterPinions.CFrame)
                if prevPlume and math.abs(plume.RightVector.Y-prevPlume)>.002 then angleChange=true end
                prevPlume=plume.RightVector.Y
                for _,entry in ipairs(pool.events) do
                    if entry.style and entry.e.fx=="MirrorAwake" then
                        assert(math.abs(entry.life-1.15)<.001)
                        local tick=clock-entry.at
                        if tick>.24 and tick<.416 then crest=true end
                        if tick>.55 and tick<.698 then assert(entry.breakPoint) breakAt=true end
                        if tick>1.02 then settled=true end
                    end
                end
                assert(pool.n+pool.used<=pool.cap,"pool overflow")
                -- During the overlap with a volley, no pane may drop either
                -- of its splinters and reappear in a subsequent frame.
                if mode==1 and frame>=408 and frame<=436 then
                    local visible=0
                    for _,bin in pairs(pool.meshes) do
                        for i=1,bin.n do
                            local piece=bin[i]
                            if piece.Name=="SilverSplinter" and piece.Transparency<.99 then
                                visible=visible+1
                            end
                        end
                    end
                    assert(visible==12,"lost seam fragments at "..frame..": "..visible)
                    if frame==436 then print("FROST 12 fragments continuous through volley") end
                end
                for key,bin in pairs(pool.meshes) do
                    for j=1,bin.n do
                        local part=bin[j]
                        assert(part.Size.X>0 and part.Position.Y==part.Position.Y,"bad optical surface")
                        if key:find("Cygnus") or key:find("FlightWing") then
                            assert(part.Transparency>=.438,"solid swan surface "..part.Name)
                        end
                        if part.Name=="MirrorSwan" and unit.reflection then
                            local dx=math.abs(part.Position.X-unit.reflection.now.X)
                            assert(dx>1.93,"swan inside the swap glyph "..dx)
                            assert(part.CFrame.Position.Y>unit.reflection.now.Y,"below mirror")
                        end
                        flags[part.Name]=true
                        flags["mesh"..key:gsub("^Night",""):gsub("^Dawn","")]=true
                    end
                end
                for k=1,pool.n do
                    local p=pool[k]
                    flags[p.Name]=true
                    assert(p.Size.X>0 and p.Position.Y==p.Position.Y)
                end
                for j=1,pool.flowN or 0 do
                    local strip=pool.streams[j][1]
                    assert(strip.Enabled)
                    flags[strip.Name]=true
                end
                if mode==1 then
                    if not s.result then
                        assert(pool.mistN>=11 and pool.mistN<=16,"missing local mist")
                        assert(pool.glowN<=24 and pool.flowN<=pool.flowMax)
                        for j=1,pool.mistN do
                            local entry=pool.fog[j]
                            local departing=j==1 and pool.mistSwap and s.time-pool.mistSwap<.282
                            local anchor=departing and pool.mistOld or unit.now
                            assert((entry.part.Position-anchor).Magnitude<5.4,"fog on image")
                        end
                        for j=pool.mistN+1,#pool.fog do
                            local image=pool.fog[j].image
                            assert(not image or not image.gui.Enabled,"stale haze")
                        end
                    end
                else assert(pool.mistN==0 and not flags.RimeMist and not flags.HaloShard and not flags.FanArc and not flags.FullChill and not flags.HaloSnow,"secret local effect leaked") end
                if mode==3 then assert(not flags.SelfCrest and not flags.SwapArrow and not flags.SelfMarker and not flags.SwapLanding) end
                if a.echo then
                    local second=unit.echoRig
                    assert(second and second.uid==a.echo.uid and second.uid~=unit.reflection.uid)
                    assert(second.model:FindFirstChild("FrostCalyx") and second.model.FrostLeaves.Size==unit.model.FrostLeaves.Size)
                    assert(second.fill.Size==unit.fill.Size and second.bar.Enabled==unit.bar.Enabled)
                    if s.seat~=1 then assert(second.arrow.Transparency==unit.arrow.Transparency) end
                    if mode==1 then
                        local target=C.swapTarget(a,s.time)
                        local marked=(target==a.echo and second or unit.reflection)
                        local count=0
                        for j=1,pool.n do
                            local dot=pool[j]
                            if dot.Name=="SwapArrow" then
                                count=count+1
                                assert((dot.Position-marked.now-Vector3.new(0,4.699,0)).Magnitude<1,"wrong swap arrow")
                            end
                        end
                        assert(count==6,"missing farthest hint")
                    end
                    flags.triple=true
                else assert(not unit.echoRig,"stale copy") end
                if a.mirror then
                    local m=unit.reflection
                    assert(m and m.bar.Enabled==unit.bar.Enabled and m.fill.Size==unit.fill.Size)
                    assert(m.model:FindFirstChild("FrostCalyx") and m.model.IceBell.Material==unit.model.IceBell.Material)
                    if s.seat~=1 then assert(m.arrow.Transparency==unit.arrow.Transparency) end
                    assert(unit.reflection and unit.reflection.model.Parent and unit.mirrorPoint)
                    flags.mirror=true
                    if a.mirror.free then flags.free=true end
                end
                if b.mirror then assert(scene.actors[2].reflection) end
                if a.swapped and a.swapped>9 then flags.swapped=true end
                local record=mode==1 and (frame<=108 or frame>=304 and frame<=510)
                start=start or CFrame.new(unit.now)
                local origin=frame<=166 and unit.model.PrimaryPart.CFrame or start
                if record then
                    print("FROSTROOT",frame,"Seat",origin:PointToObjectSpace(unit.now))
                    if pool.refractions and pool.refractions.FrostReflection1 then
                        for _,part in ipairs(pool.refractions.FrostReflection1.parts) do
                            if part:IsA("BasePart") and part.Transparency<1 then
                                print("FROSTPOSE",frame,"Film"..part.Name,part.Size,origin:ToObjectSpace(part.CFrame),part.Transparency+(1-part.Transparency)*part.LocalTransparencyModifier)
                            end
                        end
                    end
                    local enemy=scene.actors[2]
                    local heading,tilt,rise,slide=require(storage.ImpactFeedback).recoil(enemy,clock)
                    local flash=enemy.frostFlash and math.max(0,1-(clock-enemy.frostFlash)/enemy.flashDuration) or 0
                    if heading then
                        assert(tilt==tilt and math.abs(slide)<.29 and math.abs(rise)<.33)
                        flags[enemy.press.style]=true
                    end
                    print("FROSTPRESS",frame,heading or 0,tilt or 0,rise or 0,slide or 0,flash)
                    if unit.reflection then
                        print("FROSTROOT",frame,"Decoy",origin:PointToObjectSpace(unit.reflection.now))
                        for _,part in ipairs(unit.reflection.model:GetChildren()) do
                            if part:IsA("BasePart") and part.Transparency<1 then
                                print("FROSTPOSE",frame,"Twin"..part.Name,part.Size,origin:ToObjectSpace(part.CFrame),part.Transparency+(1-part.Transparency)*part.LocalTransparencyModifier)
                            end
                        end
                    end
                    if unit.echoRig then
                        print("FROSTROOT",frame,"Echo",origin:PointToObjectSpace(unit.echoRig.now))
                        for _,part in ipairs(unit.echoRig.model:GetChildren()) do
                            if part:IsA("BasePart") and part.Transparency<1 then
                                print("FROSTPOSE",frame,"Third"..part.Name,part.Size,origin:ToObjectSpace(part.CFrame),part.Transparency+(1-part.Transparency)*part.LocalTransparencyModifier)
                            end
                        end
                    end
                    for index=1,pool.mistN+pool.glowN do
                        local entry=index<=pool.mistN and pool.fog[index] or pool.glows[index-pool.mistN]
                        if entry.image then
                            local face=entry.image.face
                            local p=origin:PointToObjectSpace(entry.part.Position)
                            print("FROSTFOG",frame,entry.curl and index+100 or index,p,face.Size.X.Scale,face.Size.Y.Scale,face.Rotation,face.ImageColor3,face.ImageTransparency)
                        end
                    end
                    for j=1,pool.flowN or 0 do
                        local r=pool.streams[j]
                        local b=r[1]
                        local a=origin:ToObjectSpace(r[2].WorldCFrame)
                        local d=origin:ToObjectSpace(r[3].WorldCFrame)
                        print("FROSTARC",frame,b.Name,a.Position,a.Position+a.RightVector*b.CurveSize0,d.Position-d.RightVector*b.CurveSize1,d.Position,b.Width1,r.style,r.fade,r.palette or 0)
                    end
                    for key,bin in pairs(pool.meshes) do
                        for j=1,bin.n do
                            local part=bin[j]
                            print("FROSTSHOT",frame,key.."_"..part.Name,part.Size,origin:ToObjectSpace(part.CFrame),part.Color,part.Transparency)
                        end
                    end
                    for k=1,pool.n do
                        local part=pool[k]
                        if part.Transparency<.97 then
                            print("FROSTSHOT",frame,part.Shape.Name.."_"..part.Name,part.Size,origin:ToObjectSpace(part.CFrame),part.Color,part.Transparency)
                        end
                    end
                end
                if record then
                    local rig=unit.model
                    local function count(...)
                        local n=0
                        for _,name in ipairs({...}) do if rig[name].Transparency==0 then n=n+1 end end
                        return n
                    end
                    assert(count("IcePod","IceBreathe","IceBreath","IceRoundFace","IceFull","IceFill","IceCheeks")==1 and count("IceBell","IceSoft","IceGather","IcePurse","IceCurl","IceRound","IceDraw","IceTight","IceFold","IceSeal","IceClosed","IceOpen","IceBurst")==1,"face")
                    if rig.IceClosed.Transparency==0 then flags.closed=true end
                    assert((rig.GlacierEyes.Transparency==0)~=(rig.IceLids.Transparency==0),"blink")
                    assert(rig.GlacierEyeR.Transparency==rig.GlacierEyes.Transparency and rig.IceLidR.Transparency==rig.IceLids.Transparency,"lids out of sync")
                    local eyeL=rig.GlacierEyes.Transparency==0 and rig.GlacierEyes or rig.IceLids
                    local eyeR=rig.GlacierEyeR.Transparency==0 and rig.GlacierEyeR or rig.IceLidR
                    local left=unit.iceHead:PointToObjectSpace(eyeL.Position)
                    local right=unit.iceHead:PointToObjectSpace(eyeR.Position)
                    assert((eyeL.Size-eyeR.Size).Magnitude<.002 and (left-right*Vector3.new(1,1,-1)).Magnitude<.002,"animating eyes are not mirrored")
                    if frame==18 then assert(rig.IceCheeks.Transparency==0 and rig.IceLids.Transparency==0) end
                    if frame==26 then
                        assert(rig.IceOpen.Transparency==0 and rig.IcePod.Transparency==0 and rig.GlacierEyes.Transparency==0,"first pressure rise")
                    end
                    if frame==28 then assert(rig.IceBurst.Transparency==0,"delayed lip peak") end
                    for _,part in ipairs(unit.model:GetChildren()) do
                        if part:IsA("BasePart") and part.Transparency<1 then
                            print("FROSTPOSE",frame,part.Name,part.Size,origin:ToObjectSpace(part.CFrame),part.Transparency+(1-part.Transparency)*part.LocalTransparencyModifier)
                        end
                    end
                end
            end
            if frame%18==0 then task.wait() end
        end
        if mode==1 then
            print("FROST pool",mode,peak,beamPeak,wall,tailSamples)
            assert(wall==0,"depleted FX budget")
            assert(not (flags.IceBill or flags.SwanNeck or flags.SwanCrown),"heavy impact should follow the projectile axis")
            if style==2 then assert(flags.EclipseBlade,"missing night blade") end
            assert(crest and breakAt and settled and angleChange and tailSamples>=4,"missing progression")
            for _,key in ipairs({"SwanRosette","SwanFlightFeather","ExitFrost","RimeTick","FeatherCurl","WingSill","MirrorLake","LakeVein","EchoThread","SightGlint","QuillGleam","RimeChisel","PrismCaustic","BracedIce","ExitSplinter","HeartFlash","GlacialPulse","SwapFlake","SilverSplinter","RimeVein","RimeHook","RimeThroat","PearlReflection","MirrorSwan","WingReflection","SwanPinion","IcePinions","FrostReflection1","SpreadingCrack","CrackedPane","VaultEdge","PrismGlaze","SwapDown",style==2 and "BreakingFilament" or "AfterCurl"}) do assert(flags[key],"missing "..key) end
            for _,name in ipairs({"LockCurrent","LockFeather","RimeTiara","IcyEdge","RimeInfall","InwardNeedle","RadialFault","MoultingIce","HoarCrown","RimePinion","RimeEddy","SnowFilament","SwapImage"}) do
                assert(flags[name],"missing wing/ice "..name)
            end
            assert(cues.exchangeCut1 and cues.exchangeFoot1 and cues.iceInhale2 and cues.iceAftershock2,"missing new cue")
            assert(cues.mirrorSlice1 and cues.mirrorRise1 and cues.mirrorBass1 and cues.mirrorShatter1 and cues.mirrorSong1,"no fracture chime")
            local strike=cues.mirrorShatter1
            assert(strike==cues.mirrorBass1 and strike-cues.mirrorRise1>.29 and strike-cues.mirrorRise1<.39)
            assert(cues.mirrorSong1-strike>.161 and cues.mirrorSong1-strike<.259)
            for _,name in ipairs({"CarvedRidge","DyingRibbon","FeatherLight","VaporThread","FrozenBubble","PairedSeed",
                "ForwardFrost","ContactSpark","Hoarfrost","ChillFocus","CompressionHeart","SwapStar","ExchangeWing","SwapSeam","FootVein","FootSpire","SwapBevel","MirrorSpiral",
                "MirrorWing","MirrorShrapnel","RefractedDown","IceScissor","SixPoint","LeafFrost","GlassVein",
                style==2 and "AbyssIce" or "BloomRing",style==2 and "SapphireSeam" or "DewFeather","RimeVane","FrostBridge","CrossingIce","MirrorAim","RimeLock","PairedIce","FrostScale","SnowDown",style==2 and "NightCut" or "SilverFold",style==2 and "MidnightFracture" or "SilverBloom"}) do
                assert(flags[name],"missing costume detail "..name)
            end
        end
        for _,key in ipairs({"CrownSwan","CrossingSwan","IceFlight","SwapPane","SwapFlake","CompressionHeart"}) do
            assert(flags[key],"missing "..key.." in mode "..mode)
        end
        assert(flags.FootSpire,"symmetric ice missing")
        if mode~=1 then assert(not flags.SightGlint and not flags.LockCurrent and not flags.LockFeather and not flags.SwapLanding,"private aim exposed") end
        for _,name in ipairs({"RimeDart","CrownLance","FrostOrbit","CometThread","IceFracture","OrbitBlade","BrokenBlade","ExitRay","PressureFront","GlacierBed","RefractionArc","mirror","free","swapped","triple","tripleSwap","ChillCrystal","ChillSeed","ColdConvergence","HoarCrown","IceMirror"}) do
            assert(flags[name],"missing "..name.." in mode "..mode)
        end
        if mode==1 then
            for _,id in ipairs({"SilkFork","meshIceHeart","BladeEcho","LoadCrack","StrikeFault","FanPulse","FanArc","FanFleck","VaporFold","FullChill","HaloSnow","CrystalVapor","HaloWisp","PressureVeil","meshAuroraSail","meshPrismWing","BladeBreak","ColdEtch","RimeCrack","PrismCharge","RacingIce","ShedRime","StrikeShell","SwapImage","SelfCrest","RimeMist","HaloShard","IceComet","meshPolarJet","meshFacet","meshVane","PolarRibbon","CometChip","SplitTip","PiercedCore","SplitWake","meshIceFloe","meshIceMirror","meshFrostShard","meshFrostWake","meshFrostWave","VentIce","IceSurge","SwanRachis","PressedIce","FrostSeam","ShatterFront","BreakLance","meshRimeArc"}) do assert(flags[id],id) end
            assert(cues.iceWind1 and cues.icePress2 and cues.iceSleet2 and cues.iceExit2 and cues.iceSnap2 and cues.iceThud2 and cues.iceShiver2,"layered hit audio")
            assert(flags.frostTap and flags.frostBreak,"dual recoil")
            assert(not flags.RimeCrescent and not flags.RimeBackwash,"native crescent under the plumage")
            assert(flags.closed and flags.SwapArrow and flags.SelfMarker and flags.SwapLanding and flags.RefractionChip and flags.FrostContact)
            assert(flags.RimeThread and flags.FrozenMist and flags.CrystalEdge and flags.FrostFork,"fine paths")
            assert(flags.ColdExhale and flags.LipMist,"missing mouth breath")
        end
        if mode~=1 then assert(not flags.FrostContact and not flags.RefractionChip) end
        if watch then assert(not flags.SwapArrow) end
        if mode==1 then
            assert(not flags.GlacierGlass and not flags.QuartzBlade,"tier 1 projectile leaked")
            b.hp,s.result,s.showAt=0,1,workspace:GetServerTimeNow()
            a.mirror,a.echo,a.frostImages=nil,nil,2
            local t=146.81
            storage.CourtView:SetAttribute("TestNow",t)
            storage.PlantEffects:SetAttribute("TestNow",t)
            view.display(s)
            local ending={}
            recordEnd=true
            for i=0,60 do
                local scene=view.capture(t+i/30,false,i/30)
                local pool=scene.seeds
                assert(scene.show.frostImpact==1.1 and scene.show.winner==1 and scene.show.frostImages==2,"winner metadata")
                local origin=CFrame.new(scene.show.a)
                if i%10==0 then task.wait() end
                local frame=1200+2*i
                print("FROSTROOT",frame,"Seat",origin:PointToObjectSpace(scene.show.a))
                print("FROSTROOT",frame,"Target",origin:PointToObjectSpace(scene.show.b))
                local function recordRig(model,tag)
                    for _,part in ipairs(model:GetChildren()) do
                        if part:IsA("BasePart") and part.Transparency<1 then
                            print("FROSTPOSE",frame,tag..part.Name,part.Size,origin:ToObjectSpace(part.CFrame),part.Transparency+(1-part.Transparency)*part.LocalTransparencyModifier)
                        end
                    end
                end
                recordRig(scene.actors[1].model,"")
                for key,rig in pairs(pool.refractions or {}) do
                    assert(i/30<.891,"projection leaked")
                    assert(rig.model:GetAttribute("FrostForm")==(key=="FinalReflection1" and 3-style or style),"wrong projection")
                    ending[key]=true
                    recordRig(rig.model,key=="FinalReflection1" and "Twin" or "Third")
                end
                for j=1,pool.flowN or 0 do
                    local r=pool.streams[j]
                    local b=r[1]
                    local a=origin:ToObjectSpace(r[2].WorldCFrame)
                    local d=origin:ToObjectSpace(r[3].WorldCFrame)
                    print("FROSTARC",frame,b.Name,a.Position,a.Position+a.RightVector*b.CurveSize0,d.Position-d.RightVector*b.CurveSize1,d.Position,b.Width1,r.style,r.fade,r.palette or 0)
                    ending[b.Name]=true
                end
                for j=1,pool.glowN do
                    local e=pool.glows[j]
                    if e.image then
                        local image=e.image.face
                        print("FROSTFOG",frame,j,origin:PointToObjectSpace(e.part.Position),image.Size.X.Scale,image.Size.Y.Scale,image.Rotation,image.ImageColor3,image.ImageTransparency)
                    end
                end
                for key,bin in pairs(pool.meshes) do
                    for j=1,bin.n do
                        local part=bin[j]
                        if key:find("Cygnus") or key:find("FlightWing") then
                            assert(part.Transparency>=.438,"solid finisher "..part.Name)
                        end
                        print("FROSTSHOT",frame,key.."_"..part.Name,part.Size,origin:ToObjectSpace(part.CFrame),part.Color,part.Transparency)
                    end
                end
                for j=1,pool.n do
                    local part=pool[j]
                    if part.Transparency<.97 then
                        print("FROSTSHOT",frame,part.Shape.Name.."_"..part.Name,part.Size,origin:ToObjectSpace(part.CFrame),part.Color,part.Transparency)
                    end
                end
                for _,bin in pairs(pool.meshes) do
                    for j=1,bin.n do ending[bin[j].Name]=true end
                end
                for j=1,pool.n do ending[pool[j].Name]=true end
            end
            recordEnd=false
            assert(ending.GlacialVein and ending.FernBranch and ending.LakeCaustic and ending.ShardStreak,"winter finale surface")
            if style==2 then assert(ending.DuskDescent and ending.DuskGlissade,"night landing") end
            assert(ending.TwinLake and ending.SilverSplinter,"twin birth and split")
            assert(style==2 and ending.LakeFault and ending.EclipseScar or style==1 and ending.PetalFall and ending.PinionSeal,"form-specific climax")
            assert(ending.IceVault and ending.FinalBlade and ending.CrownSpear and ending.IceMirror and ending.FrozenCrater and ending.ChillCrystal,"finale")
            assert(ending.CodaFrost and (style==2 and ending.IceScissor or style==1 and ending.FrostLotus),"skin finale")
            for _,name in ipairs({"FinalReflection1","FinalReflection2","TwinCore","LastSwan","CodaPinion","GatherImage","SoulThread","CrackedPane"}) do
                assert(ending[name],"missing final "..name)
            end
            for n=0,1 do
                a.frostImages=n
                view.display(s)
                local scene=view.capture(t+2.1+n,false,.397)
                local rigs=scene.seeds.refractions
                assert(scene.show.frostImages==n and (rigs.FinalReflection1~=nil)==(n==1) and not rigs.FinalReflection2,"count mismatch")
                view.capture(t+2.19+n,false,1.75)
                assert(not next(rigs),"late projection")
            end
            print("FROST finale pass, solo, double and triple")
        end
        assert(not not flags.myGhost==(mode~=3) and not not flags.opaque==(mode~=1),"visibility mode")
        assert(card.IcePod.LocalTransparencyModifier==0,"portrait changed")
        print("FROST mode",mode,"pass",peak,b.hp,"beam peak and saturated frames",beamPeak,wall,"owner translucent",flags.myGhost,"public solid",flags.opaque)
        if not watch then view.display({phase="garden"}) end
    end
    for mode=1,2 do
        local s=C.startDuel({"Frost","Frost"},{0,math.pi})
        s.field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit}
        s.phase,s.generation,s.seat="fight",mode+3,1
        s.looks={{tier=mode==1 and 5 or 4,skin=2,form=style,skinEffects=false,effects=mode==2},{tier=5,skin=1,effects=true}}
        local a,b=table.unpack(s.balls)
        a.x,a.y,b.x,b.y=51,80,174,80
        a.nextShot,b.nextShot=.12,math.huge
        a.vx,a.vy,b.vx,b.vy=0,0,0,0
        a.series=mode==1 and 0 or 3
        local seen=false
        for frame=1,82 do
            C.step(s,1/60)
            local t=200+mode*5+s.time
            storage.CourtView:SetAttribute("TestNow",t)
            storage.PlantEffects:SetAttribute("TestNow",t)
            view.display(s)
            local scene=view.capture(t,false)
            local pool=scene.seeds
            assert(scene.actors[1].model.WinterSilver and not scene.actors[1].frostStyle)
            assert(not scene.actors[1].frostFive and scene.actors[2].frostFive and pool.mistN==0)
            for key,bin in pairs(pool.meshes) do
                if bin.n>0 then
                    assert(key~="RimeDart" and key~="CrownLance","wrong caster tier")
                    if key=="GlacierGlass" or key=="QuartzBlade" then seen=true end
                end
            end
            for _,event in ipairs(pool.events) do assert(not event.five,"wrong hit tier") end
        end
        assert(seen,"stock attack")
        view.display({phase="garden"})
    end
    -- Feed real duels through CourtView. Measure the last visible nose and
    -- the pinned entry/exit on short, tall and off-axis targets.
    for i,kind in ipairs({"Pea","Melon","Double","Nut","Husk","Torch","Frost"}) do
        for k=1,kind=="Nut" and 3 or 2 do
            local s=C.startDuel({"Frost",kind},{0,math.pi})
            s.field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit}
            s.phase,s.generation,s.seat="fight",10+i*3+k,1
            s.looks={{tier=5,skin=1,effects=true},{tier=1,skin=1,effects=true}}
            local a,b=table.unpack(s.balls)
            a.x,a.y,b.x,b.y=51,80,148,k==1 and 80 or 85
            a.nextShot,b.nextShot=.155,math.huge
            a.vx,a.vy,b.vx,b.vy=0,0,0,0
            a.series=k==1 and 0 or 3
            a.aim=0
            if k==3 then b.frontGuard,b.backGuard=0,0 end
            local nose,confirmed,late
            for frame=1,77 do
                C.step(s,1/60)
                local t=275+i*9+k*3+s.time
                storage.CourtView:SetAttribute("TestNow",t)
                storage.PlantEffects:SetAttribute("TestNow",t)
                view.display(s)
                local pool=view.capture(t,false).seeds
                for _,event in ipairs(pool.events) do
                    if event.entry then
                        local id=event.e.frostId
                        assert(id and event.e.frostOffset,"missing optical metadata")
                        assert(nose and math.abs(event.entry.Y-nose.Y)<.078,"height mismatch "..kind)
                        local error=(event.entry-nose).Magnitude
                        assert(error<.72,kind.." nose gap "..error)
                        assert(event.exit.X>event.entry.X and math.abs(event.exit.Z-event.entry.Z)<.01,"off-axis exit")
                        if k>=2 then
                            assert(math.abs(event.e.frostOffset)>1,"offset spike")
                            if kind=="Nut" and k==2 then
                                assert(event.e.blocked and not event.lance,"guard should interrupt shatter")
                            else
                                assert(event.lance,"unblocked strike "..kind)
                            end
                        end
                        local predicted=(event.entry-late).Magnitude
                        assert(predicted<.078,kind.." 48 ms forecast missed entry by "..predicted)
                        print("FROST contact",kind,k,event.entry.Y,error,predicted)
                        confirmed=true
                        break
                    end
                end
                if confirmed then break end
                local bin=pool.meshes[k==1 and "RimeDart" or "CrownLance"]
                if bin and bin.n>0 then
                    local p=bin[1]
                    nose=p.Position+p.CFrame.RightVector*(p.Size.X*.5)
                    view.capture(t+.048,false)
                    late=p.Position+p.CFrame.RightVector*(p.Size.X*.5)
                end
            end
            assert(confirmed,"no test impact "..kind.." "..k)
            view.display({phase="garden"})
            task.wait()
        end
    end
    return "PASS V188 swan skin forms, image colours, third, private/public effects, 60 frozen meshes, bag preview, off switch, aligned impacts (15 cases), private mantle, autonomous fins, jet, wake, recoil and split, tier five crystal effects, owner mist, tier switch, cost, preview, sealed cheek and lip, soft surface, breath, optical meshes, finale, rounded pod, calyx, delayed frost crystals, three bodies, farthest swap, owner-only cues, expiry, dual, sparse, spectator"
end
local ok,msg=xpcall(run,debug.traceback)
flush()
if not ok then msg="CLIENT ERROR "..tostring(msg) end
game.ReplicatedStorage.FrostResult:FireServer(msg)
]=]
local finished=false
local watch=game:GetService("LogService").MessageOut:Connect(function(message)
    if string.match(message,"^FROST SERVER ") then finished=true end
end)
local answer=test:ExecutePlayModeAsync({})
print("FROST TEST",answer)
if not answer then
    local limit=os.clock()+152
    repeat task.wait(.5) until finished or os.clock()>=limit
end
watch:Disconnect()
