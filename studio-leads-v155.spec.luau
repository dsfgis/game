-- Local V155 Studio integration check using real skills, both seats and loadouts.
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
task.delay(148,function() test:EndTest("TIMEOUT") end)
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
game.StarterPlayer.StarterPlayerScripts.DuelClient.Source=[=[
local storage=game.ReplicatedStorage
local function run()
    local C=require(storage.Combat)
    local models=require(storage.PlantModels)
    local View=require(storage.CourtView)
    local service=game:GetService("RunService")
    service:UnbindFromRenderStep("GardenCourt")
    models.prepareCourt()
    local deadline=os.clock()+18
    while not (models.courtReady("Pea") and models.courtReady("Double")) and os.clock()<deadline do task.wait(.08) end
    assert(models.courtReady("Pea"),"models not prepared")
    local audio=require(storage.CourtAudio)
    local timing=require(storage.ShowTiming)
    local display=require(storage.DisplaySettings)
    local viewClock=101
    local total,activated,finished,frames=0,0,0,0
    local function stamp()
        storage.CourtView:SetAttribute("TestNow",viewClock)
        storage.PlantEffects:SetAttribute("TestNow",viewClock)
    end
    local play=audio.play
    -- Avoid mixing overlapping fast-forwarded matches in the test workspace.
    audio.play=function(scene,id,now,gain,pitch,slot,offset)
        return play(scene,id,now,0,pitch,slot,offset)
    end
    local ace=require(storage.AceCards)
    local twin=require(storage.DoubleFive)
    local wear=require(storage.AceWear)
    wear.warm()
    local fx=require(storage.PlantEffects)
    local untilTime=os.clock()+14
    while os.clock()<untilTime and not (wear.ready and ace.kit(false,3).styles.blue.template and ace.kit(false).styles.blue.template) do task.wait(.04) end
    assert(wear.ready,"outfits not built")
    -- Verify face and lip vertex colours, including compatibility with both rigs.
    local shape=require(storage.PlantShape)
    for _,court in ipairs({false,true}) do
        local normal=shape.build("Double",0,court)
        local green=shape.build("Double",0,court,true)
        local white=models.clone("Double",court,3)
        local king=models.clone("Double",court,2)
        local original=models.clone("Double",court,1)
        for _,name in ipairs({"Pod","Bell","CrownLeaf","Stalk"}) do
            assert(white[name]:GetAttribute("BrightGreen"),"no bright "..name.." court="..tostring(court))
            assert(not king[name]:GetAttribute("BrightGreen") and not original[name]:GetAttribute("BrightGreen"),"palette leak")
            local base,a=normal[name].points,green[name].points
            assert(#a==#base)
            local r,g=0,0
            for i,p in ipairs(a) do
                local b=base[i]
                assert(p[1]==b[1] and p[2]==b[2] and p[3]==b[3],"changed A silhouette")
                r+=math.floor(p[4]/65536)-math.floor(b[4]/65536)
                g+=math.floor(p[4]/256)%256-math.floor(b[4]/256)%256
            end
            print("GREEN155",name,court,#a,math.round(r/#a),math.round(g/#a))
            assert(r>0 and g>0,"green palette")
        end
        assert(white.SapphireTie and white.BlueKnot and king.BowTie and white.PearlCape)
        assert(white.Rosette.Color.R>king.Rosette.Color.R and king.Rosette.Color==original.Rosette.Color)
        white:Destroy() king:Destroy() original:Destroy()
    end
    local starts=require(storage.AceTiming)
    local old=starts.start
    local live=0
    starts.start=function(q,e,source)
        local prior=q.target.activeCardHit
        old(q,e,source)
        if e.drone then
            assert(not q.combo and q.target.activeCardHit==prior and not (prior and prior.done),"skill took combo")
            if prior and prior.combo then live+=1 end
        end
    end
    local light=require(storage.AceLight)
    local fullPower={}
    for _,rank in ipairs({2,3}) do
        local k=ace.kit(true,rank).styles.ice
        for _,flash in ipairs({1,2,3}) do
            display.flash=flash display.apply()
            local adjusted=light.power(k)
            local wanted=(rank==2 and 1 or .90)*math.min(1,display.peak)
            assert(math.abs(adjusted-wanted)<.001,"grade changed global flash preference")
        end
    end
    local n,near,missed,splash=0,0,0,0
    for _,skin in ipairs({3,2,1}) do
        for mode=1,(skin==1 and 6 or 9) do
            local seat=skin==3 and 1 or 2
            display.effects=mode==4 and 1 or 2
            display.reduce=mode==5
            display.apply()
            n+=1
            local s=C.startDuel(seat==1 and {"Double","Pea"} or {"Pea","Double"},{0,math.pi})
            local a,b=s.balls[seat],s.balls[3-seat]
            s.field={id=99,x=0,y=70,z=0,scale=C.studsPerUnit}
            s.phase,s.seat,s.generation="fight",seat,n
            s.looks={{skin=1,tier=1},{skin=1,tier=1}}
            local base=skin==1 or mode>=7
            local high=mode~=2 and mode~=3 and mode~=8
            local close=mode==6 or mode==9
            s.looks[seat]={skin=skin,tier=mode==2 and 1 or 5,effects=mode~=3 and mode~=8,skinEffects=mode<7}
            a.x,a.y,a.vx,a.vy,a.manual,a.aim,a.nextShot=49,80,0,0,true,0,0
            b.x,b.y,b.vx,b.vy,b.manual,b.aim,b.nextShot=close and 72 or 165,80,0,0,true,math.pi,0
            if seat==2 then a.x,b.x,a.aim,b.aim=C.width-a.x,C.width-b.x,math.pi,0 end
            local function render()
                stamp()
                View.display(s)
                return View.capture(viewClock)
            end
            local scene=render()
            local kit=scene.actors[seat].aceKit
            if base then
                local actor=scene.actors[seat]
                assert(not kit and actor.skin==skin and (actor.doubleFive~=nil)==high)
                if skin~=1 then
                    assert(actor.formal and actor.model:FindFirstChild(skin==2 and "CrimsonCape" or "PearlCape",true),"outfit lost")
                end
                assert(not fx.roundStyle(actor,{drone="flight"}))
                for _,id in ipairs({"plain","flame","ice","blue"}) do
                    assert(fx.roundStyle(actor,{doubleIndex=1,pair={element=id}})==(high and twin.styles[id] or nil))
                end
            else
                assert(kit and kit.high==(mode~=2 and mode~=3))
            end
            assert(C.deployDrones(s,seat))
            local seen={}
            if mode==1 or mode==7 then C.fireControl(s,seat,"down") C.fireControl(s,seat,"up") end
            local function verifyLead(p,drone)
                local element=drone=="ice" and "ice" or "blue"
                if high then
                    assert(p.fifth==twin.styles[element] and p.body.Name=="DoubleFive_"..element,"wrong stock lead")
                    assert(p.wake and not p.wake.mate and not p.wake.role and not p.cap and not p.stream,"paired or tier-one trail")
                    assert(p.diameter>2*C.shotRadius*C.studsPerUnit,"unscaled shot")
                else
                    assert(not p.fifth and p.element==element and p.stream,"stock tier one")
                end
                seen[drone]=true
            end
            for tick=1,202 do
                if tick==6 then assert(C.useDrone(s,seat,"flight")) end
                if tick==14 then assert(C.useDrone(s,seat,"ice")) end
                if tick==60 then assert(C.useDrone(s,seat,"blast")) end
                if tick==98 and mode==3 then b.y=98 end
                if tick==98 and mode==4 then b.y=130 end
                C.step(s,1/60)
                viewClock+=1/60
                scene=render()
                local actor=scene.actors[seat]
                local wing=actor.drones
                if kit then
                    assert(wing and wing.kit==kit)
                    for id,p in pairs(wing.pods) do
                        local k=kit.crest.style(kit,id)
                        assert(p.k==k and p.card:GetAttribute("Rank")==kit.rank and p.card:GetAttribute("PrintedSuit")==k.id)
                        assert(#p.ammo==2)
                    end
                    local rich=mode==1 or mode==6
                    if wing.opening then
                        local q=wing.opening
                        assert((q.deck~=nil)==rich)
                        if rich and tick==22 then
                            assert(#q.deck==5 and q.fringe[4].wire.Enabled)
                            local span=(q.deck[1].card.Position-q.deck[5].card.Position).Magnitude
                            assert(span>3.4 and q.deck[3].card.Transparency<.1,"fan not unfolded")
                            seen.fan=true
                        end
                        seen.open=true
                        if mode==1 then
                            assert(#wing.opening.gems==12 and wing.opening.root:FindFirstChild(kit.air and "SilverWing" or "Crown"))
                        end
                        if mode>=2 and mode<=4 then assert(not wing.opening.gems,"reduced detail") end
                    end
                    if wing.shield then
                        assert(wing.shield.k==kit.styles.plain and wing.shield.root:FindFirstChild("WingCard"))
                        local guard=wing.shield
                        assert((guard.feathers~=nil)==rich and #guard.hand==(rich and 6 or 2))
                        if rich and tick==38 then
                            assert(guard.feathers[1].arc[2].wire.Enabled)
                            assert((guard.hand[1].Position-guard.hand[2].Position).Magnitude>5,"narrow wings")
                            seen.wings=true
                        end
                        seen.shield=true
                    end
                    for _,p in pairs(wing.drops) do
                        local style=p.ice and kit.styles.ice or kit.styles.blue
                        assert(p.card:GetAttribute("PrintedSuit")==style.id and p.k==style,"air face")
                        assert(p.r==C.droneSkill[p.ice and "ice" or "blast"].radius*C.studsPerUnit)
                        assert(not p.root:FindFirstChild("LandingZone") and p.root.LowerSeal and p.root.DirectZone)
                        assert((p.gate~=nil)==rich)
                        if rich then
                            assert(#p.wakes==3 and #p.gems==12 and #p.gate.pieces==4)
                            assert(math.abs(p.gate.point.Y-p.to.Y-p.height)<.001,"gate off apex")
                            if p.gate.pieces[1].Transparency<.14 then
                                assert(p.gate.bands[1][3].wire.Enabled and p.card.Transparency==0)
                                seen["gate"..style.id]=true
                            end
                        end
                        seen["drop"..style.id]=true
                    end
                    for _,b in ipairs(scene.bridges or {}) do
                        if b.event.drone and b.shot.part.Name=="ShortFlight" then
                            local k=kit.crest.style(kit,b.event.drone)
                            assert(b.shot.fifth==k and b.shot.core:GetAttribute("Suit")==k.id,"short lead")
                            if not seen.short then near+=1 seen.short=true end
                        end
                    end
                    for _,v in ipairs(scene.bursts) do
                        if v.ace and not v.ace.source then
                            assert(not v.spray and not v.elementFX and not v.ace.combo,"stock overlap")
                            seen["hit"..v.ace.kind]=true
                        end
                    end
                    local prison=scene.actors[3-seat].prison
                    if prison then
                        assert(prison.k==kit.styles.ice and prison.root.DiamondLock and not prison.root:FindFirstChild("IceCore"))
                        if not prison.thaw then assert(prison.timer.Enabled and prison.label.Text:find("❄"),"lost freeze clock") end
                        seen.sealed=true
                    end
                    for _,v in ipairs(scene.strikes or {}) do
                        assert(v.k==kit.crest.style(kit,v.id) and v.mark and v.mark.Parent,"ground print")
                        if v.burst then
                            assert(v.burst.root.LowerSeal and v.burst.root.UpperSeal)
                            local a=v.burst
                            local age=viewClock-v.at
                            if not rich then
                                assert(not a.ice and not a.second and not a.palms,"detail on reduced kit")
                            elseif v.id=="ice" then
                                assert(#a.ice==6 and #a.hand==6 and not a.palms)
                                if age<.014 and mode==1 then
                                    fullPower[skin]=1-a.flash.image.face.ImageTransparency
                                    print("POWER155",skin,fullPower[skin])
                                end
                                if age>.24 and age<.267 then
                                    for _,arm in ipairs(a.ice) do
                                        assert(arm.gem.Size.Y>.63 and arm.gem.Transparency<.42,"no spire")
                                        assert(arm.left.Transparency<.27 and arm.right.Transparency<.27)
                                    end
                                    seen.spire=true
                                end
                            else
                                assert(a.second and #a.palms==4 and not a.ice and #a.hand==8)
                                local dist=(a.hand[1].Position-v.center)*Vector3.new(1,0,1)
                                if age>.104 and age<.142 then
                                    assert(dist.Magnitude<.29*v.r and a.ink.Transparency<.32,"no compression")
                                    seen.pull=true
                                elseif age>.309 and age<.338 then
                                    for _,arc in ipairs(a.palms) do assert(arc[3].wire.Enabled,"blade absent") end
                                    assert(a.second[5].line.Enabled and dist.Magnitude>.68*v.r,"no discharge")
                                    seen.cut=true
                                end
                            end
                            if rich then
                                for i,arc in ipairs(a.wakes) do
                                    assert((arc.path[arc.n]-a.hand[i].Position).Magnitude<.001,"detached wake")
                                end
                            end
                            if v.combo then seen.combo=true assert(v.burst.breaker) end
                            if v.miss then seen.miss=true end
                            if not v.miss and not v.direct then seen.splash=true end
                            seen[v.id]=true
                        end
                    end
                else
                    assert(wing and not wing.kit and not wing.root:FindFirstChild("OrbitCard",true))
                    for _,b in ipairs(scene.bridges or {}) do
                        if b.event.drone and b.shot.part.Name=="ShortFlight" then
                            verifyLead(b.shot,b.event.drone)
                            seen.short=true
                        end
                    end
                    for _,burst in ipairs(scene.bursts) do assert(not burst.ace,"card hit with outfit FX disabled") end
                    for _,shot in ipairs(s.shots) do
                        if shot.drone then
                            local p=scene.shots[shot.id]
                            verifyLead(p,shot.drone)
                            if high and p.wake.count>2 and not display.reduce then
                                if p.wake.ribbon.on then seen.wake=true end
                            end
                        elseif shot.doubleIndex then
                            assert(scene.shots[shot.id].fifth==twin.styles[shot.pair.element],"stock pair lost tier")
                            seen.pair=true
                        end
                    end
                end
            end
            assert(seen.ice and seen.blast,"both commands")
            if base then
                if close then assert(seen.short,"no same tick shot") end
                if mode==1 or mode==7 then assert(seen.wake and seen.pair,"no simultaneous wake/pair") end
                print("LEADS155",skin,mode,game:GetService("HttpService"):JSONEncode(seen))
            end
            if kit then
                print("CREST155",skin,mode,game:GetService("HttpService"):JSONEncode(seen))
                assert(seen.shield and seen.dropice and seen.dropblue and seen.sealed and seen.hitice and seen.hitblue,"missing chain")
                if mode==1 or mode==6 then
                    assert(seen.fan and seen.wings and seen.gateice and seen.gateblue and seen.spire and seen.pull and seen.cut,"incomplete sequence")
                end
                if mode==6 then assert(seen.short) end
                if mode==3 then assert(seen.splash) splash+=1
                elseif mode==4 then assert(seen.miss) missed+=1
                else assert(seen.combo) end
            end
            for i=1,8 do
                for j=1,45 do C.step(s,1/60) end
                viewClock+=.75
                scene=render()
            end
            assert(not scene.actors[3-seat].prison and not scene.actors[seat].drones.shield)
            assert(#scene.strikes==0 and not scene.root:FindFirstChild("StrikeSeal",true),"orphan effects")
            View.display({phase="garden"})
            task.wait()
        end
    end
    display.effects,display.reduce=2,false
    display.apply()
    for skin=2,3 do
        for _,id in ipairs({"ice","blast"}) do
            local s=C.startDuel({"Double","Pea"},{0,math.pi})
            s.field={id=99,x=0,y=70,z=0,scale=C.studsPerUnit}
            s.phase,s.seat,s.generation="fight",1,110+skin*10+(id=="ice" and 1 or 2)
            s.looks={{skin=skin,tier=5,effects=true},{skin=1,tier=1}}
            local a,b=s.balls[1],s.balls[2]
            a.x,a.y,a.vx,a.vy,a.manual,a.aim,a.nextShot=49,80,0,0,true,0,0
            b.x,b.y,b.vx,b.vy,b.manual,b.aim,b.nextShot=165,80,0,0,true,math.pi,0
            b.hp=C.droneSkill[id].lead+1
            assert(C.deployDrones(s,1))
            assert(C.useDrone(s,1,id))
            local scene
            for _=1,160 do
                viewClock+=1/60
                stamp()
                C.step(s,1/60)
                if s.result then s.phase="result" s.showAt=workspace:GetServerTimeNow()+.02 end
                View.display(s)
                scene=View.capture(viewClock)
                if s.result then break end
            end
            assert(s.result==1 and scene.show,"no skill KO")
            for j=1,24 do
                viewClock+=1/30
                stamp()
                scene.show.at=workspace:GetServerTimeNow()-j/30
                View.capture(viewClock)
            end
            local expected=id=="ice" and "ice" or "blue"
            local trick=assert(scene.root:FindFirstChild("AceFinale",true),"no ending")
            print("SEALKO155",skin,id,trick:GetAttribute("Suit"))
            assert(trick:GetAttribute("Suit")==expected,"lost KO suit")
            View.display({phase="garden"})
        end
    end
    assert(math.abs(fullPower[3]/fullPower[2]-.9)<.002,"wrong glow reduction")
    print("COVER155",live,near,splash,missed)
    assert(live>=2 and near==2 and splash==2 and missed==2,"coverage")
    return "PASS V155 "..n.." skill trials, 10% pearl peak reduction, five-card spread, six wing cards, two gates, six crystals and four blades, green models and original silhouettes, base, K and A, both seats, initial and fifth tier, effects off, sparse, reduced, melee flights, ice seal and blast, splash and miss, combo isolation, cleanup and four skill KOs"
end
local ok,msg=xpcall(run,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(65) end
