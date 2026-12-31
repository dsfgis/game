-- Compare the fired sounds from identical combat timelines with different tiers.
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
task.delay(55,function() test:EndTest("TIMEOUT") end)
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
    while (audio.source("hit")=="加载中" or audio.source("peaFive")=="加载中" or audio.source("fire")=="加载中") and os.clock()<deadline do task.wait() end
    assert(audio.source("hit")=="本地" and audio.source("peaFive")=="本地","bank unavailable")
    local play=audio.play
    local observed,shots,wet,final
    local impacts={hit=true,goldHit=true,splashBody=true,splashTail=true,bank=true,perfect=true,squadCrack=true,squadChime=true}
    audio.play=function(scene,id,now,vol,pitch,slot)
        local a=play(scene,id,now,vol,pitch,slot)
        if a then
            if impacts[slot] then
                table.insert(observed,string.format("%s %s %.6f %.6f",slot,a.SoundId,a.Volume,a.PlaybackSpeed))
                if id=="hit" then
                    assert(a.SoundId=="rbxasset://sounds/PlantDuelV41/hit.wav")
                    wet+=1
                    if slot=="goldHit" then final=true end
                end
            end
            if id=="peaFive" then shots+=1 end
        end
        return a
    end
    local seq=0
    for _,mode in ipairs({"basic","burst","ultimate"}) do
        local reference
        local maxFlush
        for _,rank in ipairs({1,5,0}) do
            observed,shots,wet,final={},0,0,false
            seq+=1
            maxFlush=0
            local s=C.new({"Pea","Pea"},{0,math.pi})
            local a,b=table.unpack(s.balls)
            a.x,a.y,a.vx,a.vy,a.manual=42,74,0,0,true
            b.x,b.y,b.vx,b.vy,b.manual=158,74,0,0,true
            a.aim,b.aim=0,math.pi
            a.nextShot,b.nextShot=0,0
            if mode=="burst" then a.hits,a.fired=5,8
            elseif mode=="ultimate" then
                a.fired,a.hits,s.shotId=4,2,4
                a.sprouts={{id=1,x=34,y=33},{id=2,x=104,y=37},{id=3,x=193,y=52},{id=4,x=135,y=122}}
                assert(C.special(s,1,0))
            else assert(C.fireControl(s,1,"down") and C.fireControl(s,1,"up")) end
            local packet={field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit},phase="fight",seat=1,
                looks={{skin=1,tier=rank==0 and 5 or rank,effects=rank~=0},{skin=1,tier=1,effects=true}},
                generation=seq,balls=s.balls,events=s.events,shots=s.shots}
            for tick=1,(mode=="basic" and 60 or mode=="burst" and 101 or 164) do
                local now=100+tick/60
                storage.CourtView:SetAttribute("TestNow",now)
                storage.PlantEffects:SetAttribute("TestNow",now)
                C.step(s,1/60)
                packet.time=s.time
                View.display(packet)
                local scene=View.capture(now,false)
                maxFlush=math.max(maxFlush,scene.actors[1].flush or 0)
                if tick%25==0 then task.wait() end
            end
            local n=mode=="basic" and 1 or mode=="burst" and 5 or 9
            print("PAIR134",mode,rank,shots,wet,#observed,final,observed[1])
            assert(shots==(rank==5 and n or 0) and wet>0,mode.." cue count")
            if mode=="ultimate" then assert(final,"no final impact") end
            assert(rank==5 or maxFlush==0,"unexpected low-tier flush")
            if rank==5 and mode=="basic" then assert(maxFlush>0,"lost standard fifth flush") end
            print("FLUSH134",rank,mode,maxFlush)
            local signature=table.concat(observed,"|")
            if not reference then reference=signature else assert(reference==signature,mode.." impact audio changed") end
            View.display({phase="garden"})
        end
    end
    return "PASS V134 matching tier 1, tier 5 and FX off impacts, volumes, pitches, normal, burst and ultimate"
end
local ok,msg=xpcall(run,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(36) end
print("DONE")
