-- Check all Double tier, effect and element branches in the temporary test play session.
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
    audio.play=function(scene,id,now,gain,pitch,slot)
        return play(scene,id,now,0,pitch,slot)
    end
    local ace=require(storage.AceCards)
    local wear=require(storage.AceWear)
    wear.warm()
    local fx=require(storage.PlantEffects)
    local ids={"plain","flame","ice","blue"}
    local count,seen,heavy=0,0,0
    local Light=require(storage.AceLight)
    local ribbonCount=0
    local untilTime=os.clock()+14
    while os.clock()<untilTime and not (wear.ready and ace.kit(false,3).styles.blue.template and ace.kit(false).styles.blue.template) do task.wait(.04) end
    local cues={}
    audio.play=function(scene,id,now,gain,pitch,slot)
        if slot then cues[slot]=id end
        return play(scene,id,now,0,pitch,slot)
    end
    for skin=2,3 do
    local rankName=skin==2 and "K" or "A"
    for _,id in ipairs(ids) do
        C.element=function() return id end
        for case=1,11 do
            local rank=math.min(case,5)
            local enabled=rank==5 and case~=6
            display.effects=case==7 and 1 or 2
            display.reduce=case==8
            display.apply()
            count+=1
            table.clear(cues)
            local label=rankName.." "..id.." "..case
            local s=C.startDuel({"Double","Double"},{0,math.pi})
            s.field={id=99,x=0,y=70,z=0,scale=C.studsPerUnit}
            s.phase,s.seat,s.generation="fight",1,count
            s.looks={{skin=skin,tier=rank,effects=case~=6},{skin=1,tier=5,effects=true}}
            local a,b=table.unpack(s.balls)
            a.x,a.y,a.vx,a.vy,a.manual=42,74,0,0,true
            b.x,b.y,b.vx,b.vy,b.manual=158,74,0,0,true
            a.aim,b.aim=0,math.pi
            a.nextShot,b.nextShot=0,0
            assert(C.fireControl(s,1,"down") and C.fireControl(s,1,"up"))
            local moved,boost,burst,imprint=false,false,false,false
            local found,hits={},{}
            local seenFade=false
            local reveal,highY,lowY=nil,-math.huge,math.huge
            local angles,rotation,merged=0,0,false
            local lastAngle
            local silkSeen,wireSeen,tailSeen=false,false,false
            for tick=1,174 do
                viewClock+=1/60
                stamp()
                C.step(s,1/60)
                -- Test-only paths. Deflect one shot or let the second card arrive first.
                if case>=9 and #s.shots==2 and not moved then
                    moved=true
                    for _,p in pairs(s.shots) do
                        if case==11 then p.x=p.doubleIndex==1 and 24 or 118
                        elseif p.doubleIndex==(case==9 and 2 or 1) then p.vx,p.vy=0,200 end
                    end
                end
                for _,e in pairs(s.events) do
                    if e.kind=="hit" and e.doubleIndex then
                        hits[e.doubleIndex]=true
                        boost=boost or e.boosted==true
                    end
                end
                View.display(s)
                local scene=View.capture(viewClock,false)
                local u=scene.actors[1]
                assert(#s.shots<=2 and s.shotId<=2,"split")
                assert(u.aceKit==ace.kit(enabled,skin) and not u.fifth and not u.doubleFive,"wrong actor "..label)
                assert(not fx.roundStyle(u,{doubleIndex=2,drone="ice",element="ice"}),"altered drone")
                assert(not scene.actors[2].aceKit and scene.actors[2].doubleFive,"other seat")
                for _,p in pairs(scene.shots) do
                    assert(p.fifth==u.aceKit.styles[id] and p.core and not p.element,"lost core "..label)
                    assert(p.core.Name=="FlyingAce" and p.core:IsA("MeshPart") and not p.core.CanQuery and not p.core.CanCollide,"plate")
                    assert(p.core:GetAttribute("Rank")==rankName and p.core:GetAttribute("PrintedSuit")==id,"wrong face "..label)
                    if skin==3 and id=="blue" then assert(p.core:GetAttribute("PipInk")==Color3.fromHex("171522"),"A spade ink") end
                    assert(#p.orbit==(enabled and 2 or 1),"arcs "..label)
                    assert(#p.wake.ghosts==(enabled and (display.sparse and 2 or 3) or (display.sparse and 1 or 2)),"ghosts "..label)
                    assert(p.direction==1 or p.direction==-1,"spin")
                    if display.reduce then assert(p.orbit[1].star.Transparency==1 and p.wake.ghosts[1].Transparency==1,"reduce") end
                    found[p.direction]=true
                end
                for _,v in ipairs(scene.bursts) do
                    local q=v.ace
                    if q then
                        assert(q.kind==id and q.normal.X>.96 and not v.spray,"entry "..label)
                        local when=viewClock-v.stamp
                        local fxOn=not display.reduce and not display.sparse
                        assert((q.silk~=nil)==fxOn,"light level "..label)
                        if q.silk and when>.035 and when<.055 then
                            local silk=q.silk
                            assert(not silk.gui.AlwaysOnTop and silk.gui.Enabled and silk.veil.ImageTransparency<.8 and silk.edge.ImageTransparency<.6,"no hit light")
                            assert((silk.heart~=nil)==enabled and (silk.after~=nil)==enabled,"tier leak "..label)
                            if enabled then
                                assert(silk.heart.ImageTransparency<.3 and silk.rim.ZIndex<silk.heart.ZIndex)
                                local ink=silk.heart.ImageColor3
                                assert(skin==2 and ink.R<.24 or skin==3 and ink.G>.97,"wrong star")
                            end
                            silkSeen=true
                        end
                        if q.combo then
                            assert(boost and q.mark and q.mark.Name==(skin==2 and "KingCard" or "RisingAce"),"wrong reveal "..label)
                            assert(reveal==nil or q==reveal,"duplicate reveals")
                            assert(q.mark:GetAttribute("Suit")==id and q.heavy==enabled and q.mark:GetAttribute("Royal")==enabled,"wrong rank or suit")
                            assert(not q.mark.CanTouch and not q.mark.CanCollide and not q.mark.CanQuery)
                            assert(math.abs(q.mark.Size.X/q.mark.Size.Y-.752/1.108)<.002 and q.mark:GetAttribute("Rank")==rankName, "wrong stamp "..label)
                            assert(q.meet==(display.reduce and 0 or skin==2 and .93 or .71), "tempo "..label)
                            reveal=q
                            if q.mark.Transparency<.97 then
                                highY=math.max(highY,q.mark.Position.Y)
                                lowY=math.min(lowY,q.mark.Position.Y)
                            end
                            assert((q.slash~=nil)==enabled,"secondary effect")
                            if q.heavy then burst=true assert(#q.slash==4,"secondary exit") end
                            local age=viewClock-v.stamp
                            if age<q.meet then
                                assert(q.mark.Transparency==1 and not q.released and not cues.aceReveal,"premature launch")
                            end
                            if not display.reduce and age>.015 and age<(skin==2 and .63 or .49) then
                                local axis=q.ring[4].knot.Position
                                local theta=math.atan2(axis.Z,axis.X)
                                if lastAngle then
                                    rotation+=math.atan2(math.sin(theta-lastAngle),math.cos(theta-lastAngle))
                                end
                                lastAngle=theta
                                angles+=1
                            end
                            if not display.reduce and age>.084 and age<.197 then
                                assert(q.ring and q.ring[4].line.Enabled,"ring missing "..label)
                                assert(q.counter and q.counter[4].line.Enabled)
                                assert(q.ring[4].knot.Position.Unit:Dot(q.counter[4].knot.Position.Unit)<-.99 and math.abs(q.ring[4].knot.Position.Magnitude-q.counter[4].knot.Position.Magnitude)>.1,"not opposite")
                                if enabled and not display.sparse then
                                    local arc=q.comets[1].arc
                                    assert(arc[4].wire.Enabled and arc[4].wire.Width1<arc[4].line.Width1 and arc[4].soft.Width1>arc[4].line.Width1,"band profile")
                                    local mark=(1/3+age*(skin==3 and 2.53 or 2.03)+.13)%1
                                    if mark>.1 and mark<.9 then
                                        assert((q.comets[1].beads[1].anchor.Position-Light.sample(arc,mark)).Magnitude<.001,"moving glint left spline")
                                        wireSeen=true
                                    end
                                    assert(q.comets[2].thread[4].line.Enabled and q.comets[1].wisp[4].line.Enabled and #q.comets[1].beads==3 and (#q.echo==2 and (skin==2 or #q.sky==7)),"missing secondary arc")
                                end
                            end
                            if not display.reduce and age>=q.meet and age<q.meet+.045 then
                                assert((q.comets[1].orb.Position-q.comets[2].orb.Position).Magnitude<.01,"missed center")
                                assert(q.burstAt and q.coreFlash.image.on and cues.aceReveal,"missing burst or accent")
                                merged=true
                            end
                            if enabled and fxOn then
                                local f=(age-q.meet)/(skin==3 and .291 or .342)
                                if f>.002 and f<.06 then
                                    assert(q.silk.gui.Enabled and q.silk.heart.ImageTransparency<.2 and q.comets[1].wisp[5].line.Enabled,"merge timing")
                                elseif f>.81 and f<.91 then
                                    assert(q.silk.gui.Enabled and q.silk.edge.ImageTransparency>.99 and q.silk.after.ImageTransparency<.88,"no trailing silk")
                                    tailSeen=true
                                elseif f>1.04 then
                                    assert(not q.silk.gui.Enabled,"stale afterglow")
                                end
                            end
                            if skin==2 and not display.reduce then
                                local t=age-q.meet
                                assert(q.mark:IsA("MeshPart") and not q.mark:GetAttribute("AceFallback"),"missing K print")
                                if t>.225 and t<.63 then
                                    local camera=workspace.CurrentCamera.CFrame
                                    local axis=Vector3.new(.752,-1.108,0).Unit
                                    local dir=q.mark.CFrame:VectorToWorldSpace(axis)
                                    assert(dir:Dot(camera:VectorToWorldSpace(axis))>.99999,"hinge drift")
                                    for _,s in ipairs({-1,1}) do
                                        local corner=Vector3.new(.376*s,-.554*s,0)*2.05
                                        if not enabled then corner*=1.62/2.05 end
                                        local at=q.mark.CFrame*corner
                                        if t<.599 then
                                            assert((at-q.mark.Position-camera:VectorToWorldSpace(corner)).Magnitude<.00015,"corner moved")
                                        end
                                    end
                                    if t>.413 and t<.44 then assert(q.mark.CFrame.ZVector:Dot(camera.ZVector)<-.93,"back missing") end
                                elseif t>.732 and t<.788 then
                                    assert(q.seal[4].Transparency<.25 and q.mark.Transparency<.05 and cues.aceLock=="aceCut","no lock")
                                end
                            end
                            if age>q.meet+(skin==2 and 1.018 or .46) then assert(q.mark.Transparency>.99,"lingering marker "..label.." "..age) end
                            if age>.55 then assert(not v.gui.Enabled,"lingering damage") end
                        else
                            imprint=true
                            assert(q.flash and not q.ring and not q.mark and not q.slash and #q.star==2,"ordinary contact must not show a card "..label)
                        end
                    end
                end
                if scene.cardFades then
                    seenFade=true
                    for _,v in ipairs(scene.cardFades) do
                        assert((v.p.Name=="AceEcho" or v.p.Name=="AceAfterlight") and not v.p.CanTouch and not v.p.CanCollide and not v.p.CanQuery,"unsafe echo")
                    end
                end
                if tick==174 then
                    assert(not scene.root:FindFirstChild("ImpactSilk",true),"lingering ribbon")
                    assert(not scene.root:FindFirstChild("RisingAce",true) and not scene.root:FindFirstChild("KingCard",true) and not scene.cardFades,"orphaned effects "..label)
                end
            end
            assert(s.shotId==2 and found[1] and found[-1] and b.hp<b.maxHP,"two throws "..label)
            assert((hits[1]==true)==(case~=10) and (hits[2]==true)==(case~=9),"targets "..label)
            assert(boost==(case<=8) and imprint and burst==(enabled and boost),"incorrect finisher "..label)
            assert((reveal~=nil)==boost and cues.aceDeal=="aceDeal" and cues.aceReturn=="aceDeal","reveal "..label)
            if case<=8 then
                if not display.reduce then
                    assert(merged and angles>9 and math.abs(rotation)>5 and math.abs(rotation)<=math.pi*2.01,"rotation "..rotation)
                end
                assert(highY>74 and (display.reduce or skin==2 and highY-lowY<.55 or skin==3 and highY-lowY>(enabled and 6.3 or 4.1)),"no rise "..label.." "..lowY.." "..highY)
                assert(seenFade==(enabled and not display.sparse and not display.reduce),"impression fade "..label)
                assert(cues.aceFirst=="aceCut" and cues.aceReveal==({plain="aceClub",flame="aceHeart",ice="aceDiamond",blue="aceSpade"})[id],"mixed voices "..label)
            else
                assert(not cues.aceReveal and (cues.aceFirst or cues.aceSecond)=="aceCut","unearned cue "..label)
            end
            assert(silkSeen==(not display.reduce and not display.sparse),"no direct light "..label)
            if enabled and boost and not display.reduce and not display.sparse then
                assert(wireSeen and tailSeen,"no orbit or trail "..label)
                ribbonCount+=1
            end
            seen+=2
            if burst then heavy+=1 end
            View.display({phase="garden"})
            assert(not workspace:FindFirstChild("DuelCourt_99"),"orphaned")
            task.wait()
        end
        print("DEAL144",rankName,id,count,seen,heavy)
    end
    end
    assert(count==88 and seen==176 and heavy==24)
    assert(ribbonCount==8)
    return "PASS 8 layered confluences, curve samples, dark K and light A centers, delayed wisps, opposing lights, one rotation, merge, burst before release, lift and fade, 88 pairs, 176 cards, 32 rectangular K cards, top-left hinge + lock accent, 32 rising cards, 24 fifth exits, four suits, misses, reversed order, effects off, sparse, reduced, cleanup"
end
local ok,msg=xpcall(run,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(62) end
print("DONE")
