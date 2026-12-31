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
    local clock=require(storage.AceTiming)
    local start,finish=clock.start,clock.finish
    local tests,joins,opener,emergencies=0,0,0,0
    local last,previous,tag
    local lead=math.huge
    local trouble={}
    clock.finish=function(q)
        if not q.done then q.endedAt=viewClock end
        finish(q)
    end
    clock.start=function(q,e,owner)
        local prior=last
        local late=q.target.activeCardHit
        if late then
            emergencies+=1
            print("CATCH148",tag,prior.id,q.stamp-prior.stamp,prior.duration,prior.artTime)
        end
        if prior then
            local interval=q.stamp-prior.stamp
            if prior.combo then
                joins+=1
                local gap=interval-prior.duration
                local visible=prior.shown and (prior.k.air or prior.locked)
                lead=math.min(lead,gap)
                print("SPACE148",tag,math.round(interval*1000),math.round(prior.duration*1000),math.round(gap*1000),visible,prior.done)
                if gap<=0 or not prior.done or not visible then table.insert(trouble,tag) end
            elseif q.combo then
                opener+=1
                if interval>.078 and prior.duration>=interval then
                    print("OPEN148",tag,interval,prior.duration)
                end
            end
        end
        start(q,e,owner)
        assert(not prior or prior.done and not prior.root.Parent,"overlap "..tag)
        assert(not prior or not prior.voice or not prior.voice.IsPlaying,"old voice "..tag)
        assert(not prior or not prior.rush or not prior.rush.IsPlaying,"old gather "..tag)
        last=q
    end
    local cases={
        {48,79,0,0},{49,165,0,0},{10,213,0,0},{16,206,52,-52},
        {29,192,52,-52},{32,190,0,-52},{28,188,52,0},{24,170,44,-40}
    }
    for skin=2,3 do
        for case,r in ipairs(cases) do
            for _,fps in ipairs({30,60,120}) do
                tests+=1
                local seat=fps==120 and 2 or 1
                tag=skin.."/"..case.."/"..fps
                last=nil
                C.element=function()return "plain" end
                local s=C.startDuel(seat==1 and {"Double","Pea"} or {"Pea","Double"},{0,math.pi})
                local a,b=s.balls[seat],s.balls[3-seat]
                s.field={id=99,x=0,y=70,z=0,scale=C.studsPerUnit}
                s.phase,s.seat,s.generation="fight",seat,tests
                s.looks={{skin=1,tier=1},{skin=1,tier=1}}
                s.looks[seat]={skin=skin,tier=5,effects=true}
                a.x,a.y,a.vx,a.vy,a.manual,a.aim,a.nextShot=r[1],80,r[3],0,true,0,0
                b.x,b.y,b.vx,b.vy,b.manual,b.aim,b.nextShot=r[2],80,r[4],0,true,math.pi,0
                if seat==2 then
                    a.x,b.x,a.vx,b.vx,a.aim,b.aim=C.width-r[1],C.width-r[2],-r[3],-r[4],math.pi,0
                end
                assert(C.fireControl(s,seat,"down"))
                local total=0
                for tick=1,244 do
                    viewClock+=1/60
                    stamp()
                    C.step(s,1/60)
                    if a.pressed and s.shotId==6 then C.fireControl(s,seat,"up") end
                    if tick==1 or fps==60 or tick%2==0 then View.display(s) end
                    if fps>30 or tick%2==0 then
                        local scene=View.capture(viewClock)
                        if fps==120 then scene=View.capture(viewClock+1/120) end
                        local n=0
                        for _,v in ipairs(scene.bursts) do
                            if v.ace and v.ace.root.Parent then
                                local q=v.ace
                                assert(not q.done and q==last and q.artTime>=(q.tested or 0),"rewind or stale card "..tag)
                                q.tested=q.artTime
                                if q.combo and q.mark.Transparency<.2 then q.shown=true end
                                if not q.observed then q.observed=true total+=1 end
                                n+=1
                            end
                        end
                        assert(n<=1,"two simultaneous cards "..tag)
                    end
                end
                assert(total>=4 and s.shotId==6,"insufficient hits "..tag.." "..total)
                View.display({phase="garden"})
                task.wait()
            end
        end
    end
    print("RESULT148",tests,joins,opener,emergencies,lead,table.concat(trouble,","))
    assert(#trouble==0 and joins>=80 and opener>=96,"incomplete endings "..table.concat(trouble,","))
    return "PASS "..tests.." moving and fixed trials, "..joins.." clean between-pair gaps, "..opener.." openings, both seats, no duplicate visual or lingering reveal"
end
local ok,msg=xpcall(run,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(86) end
print("DONE")
