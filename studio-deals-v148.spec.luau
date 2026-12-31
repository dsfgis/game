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
local function sampleBlade(q,t,skin,slot,frame,Light)
    local s=q.strike
    local cf=workspace.CurrentCamera.CFrame
    local http=game:GetService("HttpService")
    local function write(name,a)
        print("BLADE148",skin,slot,frame,name,http:JSONEncode(a))
    end
    local function scale(x) return math.round(x*1000) end
    local function point(p)
        local v=cf:VectorToObjectSpace(p-s.center)
        return {scale(v.X),scale(v.Y),scale(v.Z)}
    end
    local function arc(a,id)
        if not a.visible then return end
        local coords={}
        for i=0,25 do coords[i+1]=point(Light.sample(a,i/25)) end
        write(id.."Points",coords)
        for _,pass in ipairs({"line","soft","wire"}) do
            local values={}
            for j=1,a.n do
                local row=a[j][pass]
                if row then
                    local c=row.Color.Keypoints
                    values[j]={scale(row.Width0),scale(row.Width1),row.Enabled and scale(1-row.Transparency.Keypoints[1].Value) or 0,
                        c[1].Value:ToHex(),c[2].Value:ToHex()}
                end
            end
            if #values>0 then write(id..pass,values) end
        end
    end
    write("clock",{age=t,id=q.kind,combo=q.combo})
    arc(s.jet,"jet")
    for j,v in ipairs(s.wings) do arc(v,"edge"..j) end
    if q.comets then
        for j,c in ipairs(q.comets) do
            arc(c.arc,"head"..j)
            write("orb"..j,{point(c.orb.Position),c.orb.Color:ToHex(),c.orb.Size.X,1-c.orb.Transparency})
        end
    end
    local i=0
    local function beam(p)
        if p.Transparency>=.99 then return end
        i+=1
        local h=p.CFrame.LookVector*p.Size.Z*.5
        local col=p.Color:ToHex()
        write("ray"..i.."Points",{point(p.Position-h),point(p.Position+h)})
        write("ray"..i.."line",{{scale(p.Size.X),scale(p.Size.X),scale(1-p.Transparency),col,col}})
    end
    local function ribbon(v) beam(v.edge) beam(v.trim) beam(v.thread) end
    ribbon(s.scar)
    if s.cross then ribbon(s.cross) end
    for _,p in ipairs(s.rays) do beam(p) end
    local j=0
    local function star(f)
        if f and f.image and f.image.on then
            j+=1
            write("spark"..j,{point(f.anchor.Position),f.image.face.ImageColor3:ToHex(),1-f.image.face.ImageTransparency})
        end
    end
    star(q.flash) star(s.tip) star(s.join) star(s.last) star(s.endStar)
    for _,p in ipairs(s.pins) do star(p) end
    for i,g in ipairs(s.chips) do
        local p=g.p
        write("chip"..i,{point(p.Position),g.badge,p.Size.X,p.Size.Y,point(p.Position+p.CFrame.UpVector),1-p.Transparency})
    end
    for i,p in ipairs(s.crystals or {}) do
        write("crystal"..i,{point(p.Position),false,p.Size.X,p.Size.Y,point(p.Position+p.CFrame.UpVector),1-p.Transparency})
    end
    local z=q.silk
    if z.gui.Enabled then
        write("offset",point(z.anchor.Position))
        for layer,v in ipairs({z.veil,z.after,z.edge,z.rim,z.heart}) do
            local col=v.ImageColor3
            write("silk"..layer,{v.ImageRectOffset.Y,v.Size.X.Scale,v.Size.Y.Scale,math.rad(v.Rotation),1-v.ImageTransparency,col.R,col.G,col.B})
        end
    end
end
local function run()
    local checkedCuts,checkedX=0,0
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
    local wear=require(storage.AceWear)
    wear.warm()
    local fx=require(storage.PlantEffects)
    local ids={"plain","flame","ice","blue"}
    local count,seen,heavy=0,0,0
    local Light=require(storage.AceLight)
    local ribbonCount=0
    local sweeps=0
    local untilTime=os.clock()+14
    while os.clock()<untilTime and not (wear.ready and ace.kit(false,3).styles.blue.template and ace.kit(false).styles.blue.template) do task.wait(.04) end
    local cues={}
    audio.play=function(scene,id,now,gain,pitch,slot,offset)
        if slot then cues[slot]=id end
        return play(scene,id,now,0,pitch,slot,offset)
    end
    for skin=2,3 do
    local rankName=skin==2 and "K" or "A"
    for slot,id in ipairs(ids) do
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
            local historyOK,cutOK,echoOK=false,false,false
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
                assert(fx.roundStyle(u,{drone="ice",element="ice"})==u.aceKit.styles.ice,"ice lead suit")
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
                local active=scene.actors[2].activeCardHit
                local steps=active and math.max(2,math.ceil(active.length/(.011*60*active.duration))) or 1
                for sub=0,steps-1 do
                local drawn=viewClock+sub/(60*steps)
                if sub>0 then View.capture(drawn,false) end
                for _,v in ipairs(scene.bursts) do
                    local q=v.ace
                    if q then
                        assert(q.kind==id and q.normal.X>.96 and not v.spray,"entry "..label)
                        local when=q.artTime
                        if not q.combo and count==1 and when<.14 then print("OPENFRAME148",when,q.realAge,q.duration,steps) end
                        local fxOn=not display.reduce and not display.sparse
                        assert((q.silk~=nil)==fxOn,"light level "..label)
                        local cut=q.strike
                        if cut and not cut.checked and not display.reduce and when>.061 and when<.079 then
                            cut.checked=true
                            assert(cut.root.Parent and cut.scar.trim.Size.Z>2.6,"short edge "..label)
                            assert((cut.angle>0)==cut.second and math.abs(cut.angle)>.4,"wrong diagonal "..label)
                            assert(cut.scar.thread.Transparency<.49,"dull edge "..label)
                            assert(#cut.chips==(display.sparse and 2 or enabled and (id=="blue" and 8 or 6) or 3),"wrong scatter "..label)
                            assert((#cut.wings==2)==(enabled and fxOn),"wrong edge profile "..label)
                            assert((cut.crystals~=nil)==(enabled and fxOn and id=="ice"))
                            assert((cut.endStar~=nil)==(enabled and fxOn and id=="blue"))
                            assert((cut.jet~=nil)==fxOn,"missing outgoing edge")
                            if cut.jet then
                                local d=cut.jet.path[cut.jet.n]-cut.jet.path[0]
                                assert(d.X>2 and cut.jet[3].line.Enabled and cut.jet[3].wire.Enabled and cut.jet[3].soft.Enabled,"no through edge")
                            end
                            assert(cut.sounded and cues.aceSlip=="aceDeal" and cues.aceSplinter==({plain="aceClub",flame="aceHeart",ice="aceDiamond",blue="aceSpade"})[id],"no element cue "..label)
                            assert(q.target.cardNick and q.target.cardNick.sign==cut.sign,"missing recoil "..label)
                            assert((cut.cross~=nil)==q.combo,"false X "..label)
                            if q.combo then
                                assert(cut.cross.trim.Transparency<.14 and cut.join.image.on,"lost X "..label)
                                assert((cut.scar.trim.Position-cut.cross.trim.Position).Magnitude<.04,"two centres")
                                assert(math.abs(cut.scar.trim.CFrame.LookVector:Dot(cut.cross.trim.CFrame.LookVector))<.45,"parallel paths")
                                checkedX+=1
                            end
                            checkedCuts+=1
                        end
                        if when<.023 and cut and cut.print then
                            assert(cut.print.CanCollide==false and cut.print.Size.Y>1.06*cut.scale,"bad edge print")
                        end
                        if cut and when<.022 and q.combo and not display.reduce then
                            assert((q.comets[1].orb.Position-q.comets[2].orb.Position).Magnitude<.01,"lights did not start together")
                        end
                        if cut and when>=.207 and not display.reduce and not q.combo and not cut.claimed then
                            if when<.236 then assert(cut.scar.thread.Transparency<.943,"no residual") end
                            if when>.294 then assert(cut.scar.thread.Transparency>.96,"late slash") end
                        end
                        if when>.31 and q.combo then assert(not cut and not q.root:FindFirstChild("CardSlice"),"orphaned contact") end
                        if case==9 and when>=.10-1e-5 and when<.11665 then sampleBlade(q,when,skin,slot,0,Light) end
                        if case==5 and q.combo and (id=="plain" and skin==2 or id=="flame" and skin==3) then
                            for frame,t in ipairs({.03333,.06666,.09999,.16666}) do
                                if when>=t and when<t+.01665 then sampleBlade(q,when,skin,slot,frame,Light) end
                            end
                        end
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
                            assert(q.meet==(display.reduce and 0 or skin==2 and .56 or .5), "tempo "..label)
                            if not display.reduce then
                                assert(math.abs(q.duration-(skin==2 and .78 or .70))<.001,"untrimmed duration "..label.." "..q.duration)
                            end
                            reveal=q
                            if q.mark.Transparency<.97 then
                                highY=math.max(highY,q.mark.Position.Y)
                                lowY=math.min(lowY,q.mark.Position.Y)
                            end
                            if q.heavy then burst=true end
                            local age=q.artTime
                            if case==5 and ((skin==2 and id=="plain") or (skin==3 and id=="flame")) then
                                local samples={skin==2 and .194 or .173,q.meet-.093,q.meet+.064,q.meet+.161}
                                local http=game:GetService("HttpService")
                                for n,when in ipairs(samples) do
                                    if age>=when and age<when+1/60 then
                                        local cam=workspace.CurrentCamera.CFrame
                                        local center=q.burstAt or q.target.now+Vector3.new(0,1.85,0)
                                        local function pixel(x) return math.round(x*1000) end
                                        local function project(p)
                                            local v=cam:VectorToObjectSpace(p-center)
                                            return {pixel(v.X),pixel(v.Y),pixel(v.Z)}
                                        end
                                        local function write(name,record)
                                            print("SWEEP148",skin,n,name,http:JSONEncode(record))
                                        end
                                        write("clock",{age=age,elapsed=age-q.meet,spin=q.spin})
                                        local function trail(arc,name)
                                            if not arc[arc.n].line.Enabled then return end
                                            local positions={}
                                            for i=0,32 do positions[i+1]=project(Light.sample(arc,i/32)) end
                                            write(name.."Points",positions)
                                            for _,type in ipairs({"soft","line","wire"}) do
                                                local bands={}
                                                for i=1,arc.n do
                                                    local beam=arc[i][type]
                                                    if beam then
                                                        local colors=beam.Color.Keypoints
                                                        bands[i]={pixel(beam.Width0),pixel(beam.Width1),beam.Enabled and pixel(1-beam.Transparency.Keypoints[1].Value) or 0,
                                                            colors[1].Value:ToHex(),colors[2].Value:ToHex()}
                                                    end
                                                end
                                                if #bands>0 then write(name..type,bands) end
                                            end
                                        end
                                        for i,c in ipairs(q.comets) do
                                            trail(c.arc,"head"..i)
                                            trail(c.wisp,"loose"..i)
                                            trail(c.thread,"thread"..i)
                                            trail(q.wings[i],"cut"..i)
                                            write("orb"..i,{project(c.orb.Position),c.orb.Color:ToHex(),c.orb.Size.X,1-c.orb.Transparency})
                                            for j,g in ipairs(c.beads) do
                                                if g.image.on then write("spark"..i..j,{project(g.anchor.Position),g.image.face.ImageColor3:ToHex(),1-g.image.face.ImageTransparency}) end
                                            end
                                        end
                                        trail(q.shock,"ring")
                                        trail(q.afterRing,"echo")
                                    end
                                end
                            end
                            if age<q.meet then
                                assert(q.mark.Transparency==1 and not q.released and not cues.aceReveal,"premature launch")
                            end
                            if not display.reduce and age>.015 and age<(skin==2 and .404 or .364) then
                                local axis=workspace.CurrentCamera.CFrame:VectorToObjectSpace(q.comets[1].orb.Position-q.comets[2].orb.Position)
                                local theta=math.atan2(axis.Y,axis.X)
                                if lastAngle then
                                    rotation+=math.atan2(math.sin(theta-lastAngle),math.cos(theta-lastAngle))
                                end
                                lastAngle=theta
                                angles+=1
                            end
                            if not display.reduce and age>.084 and age<.197 then
                                assert(q.ring and q.ring[4].line.Enabled,"ring missing "..label)
                                assert(q.counter and q.counter[4].line.Enabled)
                                local center=scene.actors[2].now+Vector3.new(0,1.85,0)+workspace.CurrentCamera.CFrame.ZVector*.19
                                local left,right=q.comets[1].orb.Position-center,q.comets[2].orb.Position-center
                                assert(left.Unit:Dot(right.Unit)<-.72 and math.abs(left.Magnitude-right.Magnitude)>.17,"not opposite")
                                assert((q.ring.path[q.ring.n]-q.comets[1].orb.Position).Magnitude<.001,"trail tip detached")
                                if enabled and not display.sparse then
                                    local arc=q.comets[1].arc
                                    assert(arc[4].wire.Enabled and arc[4].wire.Width1<arc[4].line.Width1 and arc[4].soft.Width1>arc[4].line.Width1,"band profile")
                                    local mark=(1/3+age*(skin==3 and 2.76 or 2.41)+.13)%1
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
                                local elapsed=age-q.meet
                                local f=elapsed/(skin==3 and .291 or .342)
                                if age>.226 and age<.258 then
                                    local c=q.comets[1]
                                    local t=age-(skin==3 and .151 or .179)
                                    local dist=math.huge
                                    for _,v in ipairs(c.memory) do
                                        if math.abs(v.t-t)<.012 then dist=math.min(dist,(c.arc.path[0]-v.p).Magnitude) end
                                    end
                                    assert(dist<.53 and (c.arc.path[0]-c.orb.Position).Magnitude>2.15,"history too short")
                                    historyOK=true
                                end
                                if elapsed>.043 and elapsed<.054 then assert(not q.shock[3].line.Enabled or elapsed>.052,"early shock") end
                                if elapsed>.068 and elapsed<.1 then
                                    assert(q.wings[1][3].wire.Enabled and q.wings[2][4].line.Enabled and q.shock[3].line.Enabled and q.target.acePulse,"no crescents")
                                    cutOK=true
                                elseif elapsed>.14 and elapsed<.19 then
                                    assert(q.afterRing[2].line.Enabled and q.shards[1].Transparency<.59,"no aftershock")
                                    echoOK=true
                                end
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
                                if t>.098 and t<.412 then
                                    local camera=workspace.CurrentCamera.CFrame
                                    local axis=Vector3.new(.752,-1.108,0).Unit
                                    local dir=q.mark.CFrame:VectorToWorldSpace(axis)
                                    assert(dir:Dot(camera:VectorToWorldSpace(axis))>.99999,"hinge drift")
                                    for _,s in ipairs({-1,1}) do
                                        local corner=Vector3.new(.376*s,-.554*s,0)*2.05
                                        if not enabled then corner*=1.62/2.05 end
                                        local at=q.mark.CFrame*corner
                                        if t<.391 then
                                            assert((at-q.mark.Position-camera:VectorToWorldSpace(corner)).Magnitude<.00015,"corner moved")
                                        end
                                    end
                                    if t>.246 and t<.264 then assert(q.mark.CFrame.ZVector:Dot(camera.ZVector)<-.93,"back missing") end
                                elseif t>.481 and t<.496 then
                                    assert(q.seal[4].Transparency<.25 and q.mark.Transparency<.05 and cues.aceLock=="aceCut","no lock")
                                end
                            end
                            if age>q.meet+(display.reduce and .446 or skin==2 and .617 or .351) then assert(q.mark.Transparency>.99,"lingering marker "..label.." "..age) end
                            if drawn-v.stamp>.55 then assert(not v.gui.Enabled,"lingering damage") end
                        else
                            imprint=true
                            assert(q.flash and not q.ring and not q.mark and not (q.strike and q.strike.cross) and #q.star==2,"ordinary contact must not show a card "..label)
                        end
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
                assert(wireSeen and tailSeen and historyOK and cutOK and echoOK and cues.aceGather=="aceDeal","no orbit, crescent or trail "..label)
                sweeps+=1
                ribbonCount+=1
            end
            seen+=2
            if burst then heavy+=1 end
            View.display({phase="garden"})
            assert(not workspace:FindFirstChild("DuelCourt_99"),"orphaned")
            task.wait()
        end
        print("DEAL148",rankName,id,count,seen,heavy)
    end
    end
    -- Replay individual incoming directions against a moving centre without
    -- entering a new battle. Never trigger reveal sounds or a spectator rumble.
    local variants=0
    local cf=workspace.CurrentCamera.CFrame
    local stage=Instance.new("Folder",workspace)
    local spot=cf.Position+cf.LookVector*14
    local victim={now=spot,kind="Pea"}
    display.reduce,display.effects=false,2
    display.apply()
    table.clear(cues)
    for skin=2,3 do
        local kit=ace.kit(true,skin)
        for _,fps in ipairs({24,60,120}) do
            for i=1,8 do
                local dx,dy=math.cos(i*math.pi/4),math.sin(i*math.pi/4)
                local dir=Vector3.new(dx,0,dy)
                local projected=dir-cf.ZVector*dir:Dot(cf.ZVector)
                local e={doubleIndex=(i%2)+1,nx=dx,ny=dy}
                local q=kit.hit.new(stage,e,spot-dir,kit.styles[ids[1+i%4]],victim,viewClock,{bursts={}},false)
                local seen=false
                for frame=0,math.ceil(fps*.33) do
                    local t=frame/fps
                    victim.now=spot+cf.RightVector*t*4
                    if not q.draw(q,t) then break end
                    if t>.063 and t<.11 then
                        local v=q.strike
                        assert((v.center-(victim.now+Vector3.new(0,1.85,0)+cf.ZVector*1.69)).Magnitude<.001,"detached mark")
                        local edge=v.jet.path[v.jet.n]-v.jet.path[0]
                        assert(edge.Unit:Dot(projected.Unit)>.999,"through line reversed")
                        assert(not q.combo and not v.cross and not q.mark and not v.sounded,"false confirmation")
                        seen=true
                    end
                end
                assert(seen and not q.root.Parent,"sampling or cleanup")
                variants+=1
            end
        end
    end
    assert(variants==48 and not next(cues) and #stage:GetChildren()==0,"spectator leak")
    stage:Destroy()
    assert(count==88 and seen==176 and heavy==24)
    assert(ribbonCount==8 and sweeps==8)
    print("STRIKES148",checkedCuts,checkedX)
    assert(checkedCuts==144 and checkedX==56,"edge counts")
    return "PASS 48 moving contacts, eight bearings at 24/60/120 Hz, silent observers, 144 timed single edges, 56 active crossings, 8 timed crescents, world-space history, delayed waves, .78 s K and .70 s A, 8 layered confluences, curve samples, dark K and light A centers, delayed wisps, opposing lights, one rotation, merge, burst before release, lift and fade, 88 pairs, 176 cards, 32 rectangular K cards, top-left hinge + lock accent, 32 rising cards, 24 fifth exits, four suits, misses, reversed order, effects off, sparse, reduced, cleanup"
end
local ok,msg=xpcall(run,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(90) end
print("DONE")
