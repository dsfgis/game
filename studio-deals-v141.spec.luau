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
    local untilTime=os.clock()+14
    while os.clock()<untilTime and not (wear.ready and ace.kit(false).styles.blue.template) do task.wait(.04) end
    local cues={}
    audio.play=function(scene,id,now,gain,pitch,slot)
        if slot then cues[slot]=id end
        return play(scene,id,now,0,pitch,slot)
    end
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
            local label=id.." "..case
            local s=C.startDuel({"Double","Double"},{0,math.pi})
            s.field={id=99,x=0,y=70,z=0,scale=C.studsPerUnit}
            s.phase,s.seat,s.generation="fight",1,count
            s.looks={{skin=2,tier=rank,effects=case~=6},{skin=1,tier=5,effects=true}}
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
            for tick=1,82 do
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
                assert(u.aceKit==ace.kit(enabled) and not u.fifth and not u.doubleFive,"wrong actor "..label)
                assert(not fx.roundStyle(u,{doubleIndex=2,drone="ice",element="ice"}),"altered drone")
                assert(not scene.actors[2].aceKit and scene.actors[2].doubleFive,"other seat")
                for _,p in pairs(scene.shots) do
                    assert(p.fifth==u.aceKit.styles[id] and p.core and not p.element,"lost core "..label)
                    assert(p.core.Name=="FlyingAce" and p.core:IsA("MeshPart") and not p.core.CanQuery and not p.core.CanCollide,"plate")
                    assert(#p.orbit==(enabled and 2 or 1),"arcs "..label)
                    assert(#p.wake.ghosts==(enabled and (display.sparse and 5 or 10) or (display.sparse and 1 or 2)),"ghosts "..label)
                    assert(p.direction==1 or p.direction==-1,"spin")
                    if display.reduce then assert(p.orbit[1].star.Transparency==1 and p.wake.ghosts[1].Transparency==1,"reduce") end
                    found[p.direction]=true
                end
                for _,v in ipairs(scene.bursts) do
                    local q=v.ace
                    if q then
                        assert(q.kind==id and q.normal.X>.96 and not v.spray,"entry "..label)
                        if q.combo then
                            assert(boost and q.mark and q.mark.Name=="RisingAce","wrong reveal "..label)
                            assert(reveal==nil or q==reveal,"duplicate reveals")
                            assert(q.mark:GetAttribute("Suit")==id and q.heavy==enabled and q.mark:GetAttribute("Royal")==enabled,"wrong rank or suit")
                            assert(not q.mark.CanTouch and not q.mark.CanCollide and not q.mark.CanQuery)
                            reveal=q
                            if q.mark.Transparency<.97 then
                                highY=math.max(highY,q.mark.Position.Y)
                                lowY=math.min(lowY,q.mark.Position.Y)
                            end
                            assert((q.slash~=nil)==enabled,"secondary effect")
                            if q.heavy then burst=true assert(#q.slash==4,"secondary exit") end
                        else
                            imprint=true
                            assert(not q.mark and not q.slash and #q.star==2,"ordinary contact must not show a card "..label)
                        end
                    end
                end
                if scene.cardFades then
                    seenFade=true
                    for _,v in ipairs(scene.cardFades) do
                        assert((v.p.Name=="AceEcho" or v.p.Name=="AceAfterlight") and not v.p.CanTouch and not v.p.CanCollide and not v.p.CanQuery,"unsafe echo")
                    end
                end
                if tick==82 then
                    assert(not scene.root:FindFirstChild("RisingAce",true) and not scene.cardFades,"orphaned effects "..label)
                end
            end
            assert(s.shotId==2 and found[1] and found[-1] and b.hp<b.maxHP,"two throws "..label)
            assert((hits[1]==true)==(case~=10) and (hits[2]==true)==(case~=9),"targets "..label)
            assert(boost==(case<=8) and imprint and burst==(enabled and boost),"incorrect finisher "..label)
            assert((reveal~=nil)==boost and cues.aceDeal=="aceDeal" and cues.aceReturn=="aceDeal","reveal "..label)
            if case<=8 then
                assert(highY>74 and (display.reduce or highY-lowY>.64),"no rise "..label.." "..lowY.." "..highY)
                assert(seenFade==(enabled and not display.sparse and not display.reduce),"impression fade "..label)
                assert(cues.aceFirst=="aceCut" and cues.aceReveal==({plain="aceClub",flame="aceHeart",ice="aceDiamond",blue="aceSpade"})[id],"mixed voices "..label)
            else
                assert(not cues.aceReveal and (cues.aceFirst or cues.aceSecond)=="aceCut","unearned cue "..label)
            end
            seen+=2
            if burst then heavy+=1 end
            View.display({phase="garden"})
            assert(not workspace:FindFirstChild("DuelCourt_99"),"orphaned")
            task.wait()
        end
        print("DEAL141",id,count,seen,heavy)
    end
    assert(count==44 and seen==88 and heavy==12)
    return "PASS 44 pairs, 88 cards, 32 rising cards, 12 fifth exits, four suits, misses, reversed order, effects off, sparse, reduced, fade cleanup"
end
local ok,msg=xpcall(run,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(45) end
print("DONE")
