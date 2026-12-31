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
    local twin=require(storage.DoubleFive)
    local fx=require(storage.PlantEffects)
    local ids={"plain","flame","ice","blue"}
    local count,seen,impacts=0,0,0
    for _,id in ipairs(ids) do
        local untilTime=os.clock()+12
        while not (twin.styles[id].template and twin.styles[id].atlas) and os.clock()<untilTime do task.wait(.05) end
        assert(twin.styles[id].template and twin.styles[id].atlas,"missing shell or atlas "..id)
        assert(twin.styles[id].atlas.width==128,"unexpected compact atlas "..id)
    end
    for _,id in ipairs(ids) do
        -- Force only the existing element draw in this temporary test instance.
        C.element=function() return id end
        for case=1,8 do
            local rank=math.min(case,5)
            local enabled=rank==5 and case~=6
            display.effects=case==7 and 1 or 2
            display.reduce=case==8
            display.apply()
            count+=1
            local s=C.startDuel({"Double","Double"},{0,math.pi})
            s.field={id=99,x=0,y=70,z=0,scale=C.studsPerUnit}
            s.phase,s.seat,s.generation="fight",1,count
            s.looks={{skin=1,tier=rank,effects=case~=6},{skin=1,tier=1,effects=true}}
            local a,b=table.unpack(s.balls)
            a.x,a.y,a.vx,a.vy,a.manual=42,74,0,0,true
            b.x,b.y,b.vx,b.vy,b.manual=158,74,0,0,true
            a.aim,b.aim=0,math.pi
            a.nextShot,b.nextShot=0,0
            assert(C.fireControl(s,1,"down") and C.fireControl(s,1,"up"))
            local first,second=false,false
            local linked,tail,afterglow=false,false,false
            for tick=1,59 do
                viewClock+=1/60
                stamp()
                C.step(s,1/60)
                View.display(s)
                local scene=View.capture(viewClock,false)
                assert(#s.shots<=2 and s.shotId<=2,"split")
                local u=scene.actors[1]
                assert((u.doubleFive~=nil)==enabled and not u.fifth and not u.candy,"wrong actor")
                assert(not fx.roundStyle(u,{drone="ice",element="ice"}),"altered drone")
                assert(not fx.roundStyle(scene.actors[2],{doubleIndex=1,element=id}),"other seat")
                for _,p in pairs(scene.shots) do
                    if enabled then
                        assert(p.fifth==twin.styles[id] and p.core and not p.element,"lost core "..id)
                        assert(p.wake and p.wake.count>0 and not p.core.CanCollide and not p.core.CanQuery,"trail")
                        assert(p.core.Name=="DoubleCore_"..id,"wrong model")
                        if display.reduce then
                            assert(not p.aura.gui.Enabled and not p.wake.ribbon.on,"reduced")
                        else
                            tail=tail or p.wake.ribbon.on
                            linked=linked or (p.wake.blend>.66 and p.wake.mate~=nil)
                        end
                    else
                        assert(not p.fifth and not p.core and (p.element or "plain")==id,"stock changed")
                    end
                end
                if scene.twinFades then
                    afterglow=true
                    for _,f in ipairs(scene.twinFades) do
                        assert(not f.anchor.CanCollide and not f.anchor.CanTouch and not f.anchor.CanQuery)
                    end
                end
                if tick==59 then assert(not scene.twinFades,"orphaned fade") end
                for _,p in pairs(s.shots) do
                    first=first or p.doubleIndex==1
                    second=second or p.doubleIndex==2
                    assert(p.pair.element==id and math.abs(math.sqrt(p.vx^2+p.vy^2)-C.shotSpeed)<.1)
                end
                if tick==15 and enabled then
                    local shown=0
                    for _,p in pairs(scene.shots) do if p.core then shown+=1 end end
                    assert(shown==2,"pair not drawn")
                    seen+=shown
                end
            end
            assert(s.shotId==2 and first and second and #s.shots==0 and b.hp<b.maxHP,"expected exactly two shots and damage")
            assert(tail==(enabled and not display.reduce),"tail visibility "..id.." "..case)
            assert(linked==(enabled and not display.reduce),"pair merging "..id.." "..case)
            assert(afterglow==(enabled and not display.reduce and not display.sparse),"afterglow "..id.." "..case)
            impacts+=1
            View.display({phase="garden"})
            assert(not workspace:FindFirstChild("DuelCourt_99"),"orphaned")
            task.wait()
        end
        print("VOLLEY139",id,count,seen)
    end
    assert(count==32 and seen==24 and impacts==32)
    local paint=require(storage.DoublePaint)
    for _,id in ipairs(ids) do
        local kit=table.clone(twin.styles[id])
        kit.atlas=nil
        paint.bake(kit,true)
        assert(kit.atlas.image.Size==Vector2.new(128,140),"compact mask packing")
        for n=0,7 do
            local pixel=kit.atlas.image:ReadPixelsBuffer(Vector2.new((n%2)*64+43,math.floor(n/2)*28+14),Vector2.new(1,1))
            assert(buffer.readu8(pixel,3)>12,"blank compact frame "..id.." "..n)
        end
        kit.atlas.image:Destroy()
    end
    print("ATLAS139 4 full, 4 compact, 32 compact frames checked")
    return "PASS 32 volleys, 64 original shots, 4 elements, ranks 1-5, off, sparse, reduced and no splits"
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
