-- Execute the visual route directly in an edit-mode copy. No client or network.
local store=game.ReplicatedStorage
local test=game:GetService("StudioTestService")
local scripts=game.StarterPlayer.StarterPlayerScripts
for _,o in ipairs(game:GetDescendants()) do
    if o:IsA("LuaSourceContainer") and (o:IsDescendantOf(store) or o:IsDescendantOf(scripts) or o:IsDescendantOf(game.ServerScriptService)) then
        local ok,err=loadstring(o.Source)
        assert(ok,o.Name.." "..tostring(err))
    end
end
print("SOLAR compiled")
for _,m in ipairs({store.CourtView,store.PlantEffects}) do
    m.Source=m.Source:gsub("os%.clock%(%)","(script:GetAttribute('TestNow') or os.clock())")
end
store.CourtView.Source=store.CourtView.Source:gsub("return View%s*$",[=[
function View.capture(t,watch)
    local scene=watch and assert(spectators[99],"missing spectator") or active
    draw(scene,t)
    scene.testShake=shakeOffset(scene,t)
    return scene
end
return View
]=])
store.PlantShow.Source=store.PlantShow.Source:gsub("workspace:GetServerTimeNow%(%)","(script:GetAttribute('ShowClock') or workspace:GetServerTimeNow())")
local function run()
    local storage=game.ReplicatedStorage
    local C=require(storage.Combat)
    local book=require(storage.PlantBook)
    local view=require(storage.CourtView)
    require(storage.PlantModels).prepareCourt()
    local cast=require(storage.GardenCast)
    local gui=require(storage.GardenUI)
    local display=require(storage.DisplaySettings)
    local sounds={}
    local engulfCalls=0
    local stamp
    local audio=require(storage.CourtAudio)
    local takes={"sunDraw","sunLatch","sunFire1","sunFire2","sunFire3","sunRush","sunFlight","sunBank1","sunBank2","sunBank3","sunHit1","sunHit2","sunHit3","sunBreach","sunSalvo","sunSeal","sunSeal2","sunSeal3","sunPierce","sunSpring1","sunSpring2","sunSpring3","sunStep","sunHold","sunPyre","sunGraze","sunGuard","sunBrake"}
    audio.flight=function(_,id,tick,gain,pitch)
        if stamp then
            sounds.sunFlight=true
            print("SUNWIND",stamp,id,gain,pitch)
        end
    end
    audio.play=function(_,id,t,gain,pitch,slot,offset,winter,event)
        if event then id,gain=audio.solarTake(id,event,gain,true) end
        if id=="sunPyre" then engulfCalls=engulfCalls+1 end
        sounds[slot or id]=true
        sounds[id]=true
        if stamp and slot and (slot:sub(1,5)=="solar" or slot=="heavy" or slot=="hit") then
            print("SUNCUE",stamp,id,gain or 1,pitch or 1,slot,offset or 0)
        end
    end
    -- The fixed comparison path contains only successful hits. Probe the two
    -- mutually exclusive alternatives separately, outside the timed capture.
    do
        local trace={}
        local sink={play=function(_,id,_,_,_,_,_,_,event) trace[#trace+1]=event and audio.solarTake(id,event) or id end}
        local probe=require(storage.FirePeaFX)(C,sink,display,function() return Vector3.zero end,function()end)
        local room={actors={{},{}},seat=1,seeds={events={}}}
        for _,v in ipairs({"graze","guard","pierce"}) do
            local e={kind="hit",stage=3,seat=2,fx="FirePea",id=2,flareId=2,banks=3,duration=.17,nx=1,ny=0,x=0,y=0,
                direct=v~="graze",blocked=v=="guard",contact=v=="guard" and "body" or v}
            probe.event(room,e,1,true,function()end,function()return {} end)
        end
        local result=table.concat(trace,",")
        assert(result=="sunGraze,sunGuard,sunHit3,sunPierce",result)
        print("SOLAR separate contact routes",result)
        table.clear(trace)
        for count=0,3 do
            local e={kind="hit",stage=3,seat=2,fx="FirePea",id=66+count,flareId=11+count,banks=count,
                duration=.18,nx=1,ny=0,x=0,y=0,direct=true,contact="body",touchX=0,touchY=0}
            probe.event(room,e,2+count,true,function()end,function()return {} end)
            assert(table.concat(trace,",")=="sunHit3,sunBreach","dry full-charge hit missing pressure wave")
            local kick=room.actors[2].solarJolt
            assert(kick and kick.gain>.64 and kick.duration>.2,"missing victim response")
            table.clear(trace)
        end
        print("SOLAR PASS unmarked body 0, 1, 2 and 3 banks")
    end
    game:GetService("RunService"):UnbindFromRenderStep("GardenCourt")
    assert(C.isPlayable("FirePea") and book.quality.FirePea==4 and book.quality.Frost==5 and book.skinGrade("Frost",2).prism)
    local panel=Instance.new("Frame")
    local port,card=gui.portrait(panel,"FirePea",true,1)
    local deadline=os.clock()+38
    repeat task.wait(.12) until cast.ready("FirePea") or os.clock()>deadline
    local loaded,fine=cast.ready("FirePea")
    print("SOLAR Geometry",loaded,fine,card:GetAttribute("Geometry"))
    assert(loaded and card:FindFirstChild("Hearth6"),"No crown")
    local function batch(frame,unit,pool,base,face)
        local lines={}
        local function add(...)
            local data={}
            for i=1,select("#",...) do data[i]=tostring(select(i,...)) end
            lines[#lines+1]=table.concat(data," ")
            if #lines>9 then print(table.concat(lines,"\n")) table.clear(lines) end
        end
        for _,p in ipairs(frame>=2000 and unit:GetDescendants() or unit:GetChildren()) do
            if p:IsA("MeshPart") and p.Transparency<1 then
                add("SUNPOSE",frame,p.Name,p.Size,base:ToObjectSpace(p.CFrame),p.Transparency)
                if p.Name:match("^SolarIce") then add("SUNDYE",frame,p.Name,p.Color.R,p.Color.G,p.Color.B) end
            elseif frame>=2000 and p:IsA("Part") and p.Transparency<1 then
                local mesh=p:FindFirstChildOfClass("SpecialMesh")
                add("SUNSHOT",frame,p.Shape.Name.."_"..p.Name,mesh and p.Size*mesh.Scale or p.Size,base:ToObjectSpace(p.CFrame),p.Color,p.Transparency)
            end
        end
        for _,p in ipairs(face or {}) do
            if p.Transparency<1 then
                add("SUNSHOT",frame,"Ball_"..p.Name,p.Size,base:ToObjectSpace(p.CFrame),p.Color,p.Transparency)
            end
        end
        if pool then
            for i=1,pool.n do
                local p=pool[i]
                if p.Transparency<1 then
                    add("SUNSHOT",frame,p.Shape.Name.."_"..p.Name,p.Size,base:ToObjectSpace(p.CFrame),p.Color,p.Transparency)
                end
            end
        end
        for _,q in ipairs(pool and pool.sunLines or {}) do
            local b=q.beam
            if b.Enabled then
                local a,z=base:PointToObjectSpace(q.p.WorldPosition),base:PointToObjectSpace(q.z.WorldPosition)
                local c1,c2=a+base:VectorToObjectSpace(q.p.WorldAxis)*b.CurveSize0,
                    z-base:VectorToObjectSpace(q.z.WorldAxis)*b.CurveSize1
                local tint=b.Color.Keypoints
                if #tint==4 then
                    add("SUNBEAM",frame,b.Name,a,c1,c2,z,b.Width0,b.Width1,tint[1].Value,tint[4].Value,b.Transparency.Keypoints[2].Value,tint[2].Value,tint[3].Value)
                else
                    add("SUNBEAM",frame,b.Name,a,c1,c2,z,b.Width0,b.Width1,tint[1].Value,tint[2].Value,b.Transparency.Keypoints[2].Value)
                end
            end
        end
        if #lines>0 then print(table.concat(lines,"\n")) end
    end
    local shapes={IcePod=true,SolarIcePod=true,SolarIceBreathe=true,SolarIceBreath=true,SolarIceRoundFace=true,
        SolarIceFull=true,SolarIceFill=true,SolarIceCheeks=true}
    local minNeck,maxNeck,neckCount=math.huge,0,0
    local function checkFace(unit,label)
        local stem=unit:FindFirstChild("SolarMintStem")
        if stem and unit:GetAttribute("Sculpted") then
            local d=stem.Size.Y
            minNeck,maxNeck=math.min(minNeck,d),math.max(maxNeck,d)
            neckCount+=1
            assert(d>1.429 and d<2.024, "Calxy displaced at "..tostring(label).." "..d)
        end
        local faces=0
        for _,part in ipairs(unit:GetChildren()) do
            if shapes[part.Name] and part.Transparency<.99 and part.LocalTransparencyModifier<.99 then
                assert(part.Size.X>.1 and part.Size.Y>.1 and part.Size.Z>.1,"invalid head transform")
                faces=faces+1
            end
        end
        assert(faces==1,"expected one head, got "..faces.." at "..label)
    end
    local function checkCharge(card,tag)
        local u={snapshot={vx=0,vy=0,fireSince=0,fireStage=3},light={},phase=2}
        for j=0,102 do
            u.sim=j/30
            if j>=91 then u.snapshot.fireSince=nil u.fire=7+91/30 end
            cast.pose(card,CFrame.new(),7+u.sim,u)
            checkFace(card,tag..j)
            if tag=="full" and j>=math.ceil(30*C.firePea.hold[3]) and j<91 then
                assert(card.SolarIceCheeks.Transparency<.01,"full cheek lost at "..j)
                assert(card.SolarGlacierEyes.Transparency<.1 and card.SolarGlacierEyeR.Transparency<.1,"eyes shut before release")
            end
        end
        print("SOLAR 103 poses through 3 second hold and release",tag)
    end
    for _,i in ipairs({0,1,2,3,4}) do
        local t=2+i*.51
        local u={snapshot={vx=0,vy=0,fireSince=(i>0 and i<4) and 0 or nil,fireStage=3},sim=({0,.4,1.3,2.02,2.13})[i+1],
            fire=i==4 and t-.105 or nil,light={},phase=2}
        cast.pose(card,CFrame.new(),t,u)
        checkFace(card,"card"..i)
        batch(i,card,nil,CFrame.new())
        print("SOLAR Crown",i,card.Hearth1.Size)
    end
    if fine then
        assert(card:FindFirstChild("SolarIcePod") and not card:FindFirstChild("IcePrism1"))
        checkCharge(card,"full")
        display.modelMode=2
        cast.pose(card,CFrame.new(),4)
        assert(card:FindFirstChild("Hearth1") and not card:GetAttribute("Sculpted"))
        checkCharge(card,"basic")
        display.modelMode=1
        cast.pose(card,CFrame.new(),5)
        assert(card:GetAttribute("Sculpted"))
        print("SOLAR fallback passed")
    end
    for mode=1,3 do
        local watch=mode==3
        view.display({phase="garden"})
        display.sparse=mode==2
        display.reduce=mode==2
        local s=C.startDuel({"FirePea","Pea"},{0,math.pi})
        s.field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit}
        s.phase,s.generation,s.seat=watch and "observe" or "fight",mode,not watch and mode or nil
        s.looks={{tier=1,skin=1,effects=true},{tier=1,skin=1,effects=true}}
        local a,b=table.unpack(s.balls)
        a.x,a.y,b.x,b.y=47,134,171,80
        a.vx,a.vy,b.vx,b.vy=0,-C.speed,0,0
        a.nextShot,b.nextShot=.41,math.huge
        C.fireControl(s,1,"manual")
        local seen,peak,maxR={},0,0
        local beamPeak=0
        local kicks={solarShotPulse=0,solarRailPulse=0,solarHitPulse=0}
        for frame=0,731 do
            local dx=b.x-a.x
            if frame>=79 and frame<=149 then a.aim=math.atan2(10-b.y-a.y,dx)
            elseif frame>=198 and frame<=325 then a.aim=math.atan2(2*(C.height-14.3)+b.y-a.y,dx)
            elseif frame>=471 then a.aim=math.atan2(4*C.height-C.firePea.radius[3]*6.9-a.y-b.y,dx)
            else a.aim=math.atan2(b.y-a.y,dx) end
            if frame==29 or frame==84 or frame==200 or frame==474 then C.fireControl(s,1,"down") end
            if frame==32 or frame==148 or frame==324 or frame==598 then C.fireControl(s,1,"up") end
            if frame==378 then assert(C.special(s,1,a.aim)) end
            C.step(s,1/60)
            if frame%2==0 then
                stamp=mode==1 and frame or nil
                local clock=120+mode*15+s.time
                storage.CourtView:SetAttribute("TestNow",clock)
                storage.PlantEffects:SetAttribute("TestNow",clock)
                if watch then view.observe(s) else view.display(s) end
                local scene=view.capture(clock,watch)
                local unit,pool=scene.actors[1],scene.seeds
                checkFace(unit.model,mode.."_"..frame)
                assert(unit.solarPort and unit.solarPort.X==unit.solarPort.X,"port")
                peak=math.max(peak,pool.n)
                local enabled=0
                for _,q in ipairs(pool.sunLines or {}) do
                    if q.beam.Enabled then
                        enabled=enabled+1
                        seen[q.beam.Name]=true
                        assert(q.beam.Width0>0 and q.beam.Width1>0)
                    end
                end
                beamPeak=math.max(beamPeak,enabled)
                assert(enabled<=(pool.light and 16 or 46))
                if unit.solarWall then seen.wall=true end
                maxR=math.max(maxR,b.sunRings or 0)
                for j=1,pool.n do
                    local p=pool[j]
                    if p.Transparency<1 then seen[p.Name]=true end
                end
                if mode==1 then
                    local base=CFrame.new(unit.now)
                    batch(1000+frame,unit.model,pool,base)
                    batch(2000+frame,scene.actors[2].model,nil,base,scene.actors[2].faceBits)
                    local victim=scene.actors[2]
                    if victim.solarContact and victim.light and clock-victim.solarContact>=0 and clock-victim.solarContact<.071 then
                        local tint=victim.light.FillColor
                        print("SUNTINT",1000+frame,tint.R,tint.G,tint.B,1-victim.light.FillTransparency)
                        if tint.R>tint.G and victim.light.FillTransparency<.66 then seen.SolarContact=true end
                    end
                    local kick=scene.testShake or Vector3.zero
                    assert(kick.Magnitude<=.52001,"camera cap")
                    print("SUNSHAKE",1000+frame,kick.X,kick.Z)
                    for key in pairs(kicks) do
                        if scene[key] then kicks[key]=kicks[key]+1 end
                    end
                    print("SUNROOT",1000+frame,base:PointToObjectSpace(scene.actors[2].now),b.hp)
                elseif mode==2 or watch then
                    assert(not scene.testShake,"spectator or reduced camera")
                end
                if frame%60==0 then task.wait() end
            end
        end
        if mode<=2 then
            -- Post-match exercise on test snapshots only. Use normal choreography
            -- and capture the disappearing actor and the court effects together.
            stamp=nil
            view.display({phase="garden"})
            local final=C.startDuel({"FirePea","Pea"},{0,math.pi})
            final.field=s.field
            final.phase,final.generation,final.seat="fight",83+mode,1
            final.looks=s.looks
            final.balls[1].x,final.balls[1].y=50,80
            final.balls[2].x,final.balls[2].y=150,80
            local clock=165+mode*3
            storage.CourtView:SetAttribute("TestNow",clock)
            storage.PlantEffects:SetAttribute("TestNow",clock)
            view.display(final)
            local scene=view.capture(clock,false)
            final.balls[1].fireFinish={mode=mode==1 and "pierce" or "direct",rings=3,banks=3}
            final.balls[2].hp=0
            final.phase,final.showAt,final.result="result",100,1
            storage.PlantShow:SetAttribute("ShowClock",100)
            view.display(final)
            local found={}
            for frame=0,65 do
                local t=frame/30
                local now=clock+t
                storage.CourtView:SetAttribute("TestNow",now)
                storage.PlantEffects:SetAttribute("TestNow",now)
                storage.PlantShow:SetAttribute("ShowClock",100+t)
                for _,actor in ipairs(scene.actors) do actor.confirmed=actor.hp end
                scene=view.capture(now,false)
                local show,pool=scene.show,scene.seeds
                assert(show and show.b and show.sunAt,"finale timeline "..frame)
                local a,b=scene.actors[1],scene.actors[2]
                local n=0
                for _,q in ipairs(pool.sunLines or {}) do
                    if q.beam.Enabled then found[q.beam.Name]=true n=n+1 end
                end
                assert(n<=(pool.light and 16 or 46))
                for j=1,pool.n do found[pool[j].Name]=true end
                if frame==43 then assert(b.showPose.fade<.01,"premature fade") end
                if frame==48 then assert(b.showPose.fade>.99,"body survives collapse") end
                if frame==51 then assert(b.showPose.fade>.99,"late fade") end
                if mode==1 then
                    local base=CFrame.new(show.b)
                    print("PYRE",frame,t,b.showPose.fade,show.axis,n)
                    batch(4000+frame,b.model,pool,base,b.faceBits)
                    batch(5000+frame,a.model,nil,base,a.faceBits)
                    if b.light.Enabled and b.showPose.ignite>0 then
                        local c=b.light.FillColor
                        print("SUNTINT",3000+frame,c.R,c.G,c.B,1-b.light.FillTransparency)
                    end
                    local visible=0
                    for _,p in ipairs(show.emberTongues or {}) do
                        if p.Transparency<.998 then
                            visible+=1
                            print("SUNPOSE",6000+frame,p.Name,p.Size,base:ToObjectSpace(p.CFrame),p.Transparency)
                        end
                    end
                    if frame==49 then assert(visible==6,"missing 3D fire "..visible) end
                    if frame>=60 then assert(visible==0,"late pyre") end
                end
            end
            for _,name in ipairs({"FlameHem","FlameBelly","PyreCoals","ImpactSliver","ScorchedEarth","CharShard"}) do
                assert(found[name],"finale "..mode.." missing "..name)
            end
            assert(sounds.sunPyre and engulfCalls==mode,"finisher audio count "..engulfCalls)
            print("SOLAR engulf",mode,"66 frames, held victim, fade and ash")
            storage.PlantShow:SetAttribute("ShowClock",nil)
        end
        print("SOLAR view",mode,peak,maxR,b.hp,seen.FireGuide,seen.SunRibbon,beamPeak)
        assert(math.abs(b.hp-402.4)<.001 and a.contacts==7,"inconsistent playback")
        for _,name in ipairs({"SunRibbon","BankTrace","BankWave","RailCompression","FirePierce","RingCollapse","wall","KickJet","BrakeSpark","RailScorch","WallChar","SealChar","ImpactChar","BurnFleck","HotCrack","KilnSeed","EmberSpear","BlastTongue","JetThrough","SunRim","EntryCore","SolarRay","BankStar","SeedPlume"}) do
            assert(seen[name],"mode "..mode.." missing "..name)
        end
        if mode==1 then
            for key,count in pairs(kicks) do
                assert(count>0,"missing "..key)
                print("SOLAR camera",key,count)
            end
            for _,name in ipairs({"PierceChar","CinderSpit","HotRim","LockPeel","DeepStrike","FlareWing","ShellFlint","ToeTrace","ArcSeed","BraidFire","CoilPlume","SunHook","SealPull","CometEdge","CrownWash","CrownHeat","GoldStream","LavaCleft","WhiteEmber","WallPeel","WallVent","RailMelt","BreachHeat","PressureFire","SearingGust","SolarContact","BlastFront","WickFold","FreedAsh","WallPress","ScuffedGrass","WickStream","HotSlip","SolarMantle","MoltenWake","HuskHeat","FlowThread","GoldWing","Furnace","ShockBow","ImpactWake","PlumeFlow","PlumeTear","DetachedEmber","EmberCrescent","FlashCurl","EmberIntake","RollingShell","BurnFleck","SlipCone","FusionBlaze","FusionSpark","PressureArc","HotPool","FlashRim","ShockFin","WakeShard","ImpactSliver","LastRail","CharShard"}) do assert(seen[name],name) end
            for _,name in ipairs({"solarFire","solarJet","solarIntake","solarReady","solarPing","solarImpact","heavy","sunBrake",table.unpack(takes,1,#takes-3)}) do assert(sounds[name],"no cue "..name) end
        end
        assert((seen.FireGuide==true)==(mode==1),"private aim")
        assert(seen.FirePrediction==seen.FireGuide and seen.SolarBoundary3 and seen.FireFlash and seen.SunRibbon and maxR==3)
    end
    assert(neckCount>=366,"stem samples unavailable")
    print("SOLAR neck samples",neckCount,"range",minNeck,maxNeck)
    print("SOLAR one visible head for portrait, fallback and 1098 gameplay samples")
    stamp=nil
    for i,origin in ipairs({C.radius+.24, C.width-C.radius-.24}) do
        view.display({phase="garden"})
        display.sparse=false
        display.reduce=false
        local s=C.startDuel({"FirePea","Pea"},{0,math.pi})
        s.field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit}
        s.phase,s.generation,s.seat="fight",10+i,1
        s.looks={{tier=1,skin=1,effects=true},{tier=1,skin=1,effects=true}}
        local a,b=table.unpack(s.balls)
        a.x,a.y,b.x,b.y=origin,80,143,25
        a.vx,a.vy,b.vx,b.vy=0,0,0,0
        a.nextShot,b.nextShot=0,math.huge
        C.fireControl(s,1,"manual")
        a.aim=0
        C.fireControl(s,1,"down")
        local fired,wall=false,false
        for frame=1,145 do
            if frame==124 then C.fireControl(s,1,"up") end
            C.step(s,1/60)
            if frame>=122 then
                local clock=221+3*i+s.time
                storage.CourtView:SetAttribute("TestNow",clock)
                storage.PlantEffects:SetAttribute("TestNow",clock)
                view.display(s)
                local pool=view.capture(clock,false).seeds
                for _,q in ipairs(pool.sunLines or {}) do
                    if q.beam.Enabled then
                        assert(q.beam.Width0>0 and q.beam.Width1>0)
                        if q.beam.Name=="EmberSpear" then fired=true end
                    end
                end
                for _,e in ipairs(s.events) do
                    if e.kind==(i==1 and "emberSkid" or "bank") then wall=true end
                end
            end
        end
        assert(fired and wall,"rail case "..i.." "..tostring(fired).." "..tostring(wall))
        print("SOLAR edge",i,"OK")
    end
    -- Drive the new movement checks through the real scene render code. The
    -- test has no published remotes and uses its own local synthetic duel.
    for pass=1,4 do
        local kind=pass%2==1 and "Nut" or "FirePea"
        view.display({phase="garden"})
        display.sparse=pass>2
        display.reduce=pass>2
        local s=C.startDuel({"FirePea",kind},{0,math.pi},nil,{true,true})
        s.field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit}
        s.phase,s.generation,s.seat="fight",pass+21,1
        s.looks={{tier=1,skin=1,effects=true},{tier=1,skin=1,effects=true}}
        local a,b=table.unpack(s.balls)
        a.x,a.y,b.x,b.y=50,80,170,80
        a.vx,a.vy,b.vx,b.vy=0,0,0,0
        a.nextShot,b.nextShot=0,math.huge
        assert(C.fireControl(s,1,"manual") and C.special(s,1,0))
        for i=1,90 do C.step(s,1/60) end
        assert(b.sunRings==3)
        if kind=="Nut" then assert(C.bowl(s,2,math.pi*.5))
        else
            b.nextShot=0
            assert(C.fireControl(s,2,"manual") and C.fireControl(s,2,"down"))
            for i=1,123 do C.step(s,1/60) end
            assert(C.fireControl(s,2,"up"))
        end
        local checked=0
        for frame=1,58 do
            C.step(s,1/60)
            local now=240+pass*5+s.time
            storage.CourtView:SetAttribute("TestNow",now)
            storage.PlantEffects:SetAttribute("TestNow",now)
            view.display(s)
            local pool=view.capture(now,false).seeds
            local trails=0
            for i=1,pool.n do
                if pool[i].Name=="SolarDrag" and pool[i].Transparency<1 then trails=trails+1 end
            end
            if b.rollUntil or b.fireKick then
                assert(trails==2,kind.." drag lost "..trails.." @"..frame)
                checked=checked+1
            else assert(trails==0,"stale movement") end
        end
        assert(checked>0)
        print("SOLAR marked",kind,pass,checked)
    end
    print("SOLAR renders passed")
    return "PASS models, shots, three rings, local prediction, spectator, reduced effects"
end
local ok,result=xpcall(run,debug.traceback)
if ok then print("SOLAR TEST",result) else print("SOLAR TEST ERROR",result) end
