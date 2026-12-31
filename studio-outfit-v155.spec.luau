-- Exercise both cosmetic switches, their four combinations, and tier one.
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
task.delay(115,function() test:EndTest("TIMEOUT") end)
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
    local original=require(storage.PeaFive)
    local candy=require(storage.CandyPea)
    local cueCount=0
    local play=audio.play
    audio.play=function(scene,id,now,vol,pitch,slot,offset)
        if id:sub(1,5)=="candy" then cueCount+=1 end
        return play(scene,id,now,0,pitch,slot,offset)
    end
    local seq=0
    for form=1,3 do
        for _,mode in ipairs({"basic","burst","ultimate"}) do
            for _,wardrobe in ipairs({true,false}) do
                for _,rank in ipairs({1,5,0}) do
                    seq+=1
                    cueCount=0
                    local rendered,seeds=0,0
                    local sugar=false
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
                        looks={{skin=3,form=form,tier=rank==0 and 5 or rank,effects=rank~=0,skinEffects=wardrobe},{skin=1,tier=1,effects=true}},
                        generation=seq,balls=s.balls,events=s.events,shots=s.shots}
                    for tick=1,(mode=="basic" and 60 or mode=="burst" and 101 or 164) do
                        local now=100+4*seq+tick/60
                        storage.CourtView:SetAttribute("TestNow",now)
                        storage.PlantEffects:SetAttribute("TestNow",now)
                        C.step(s,1/60)
                        packet.time=s.time
                        View.display(packet)
                        local scene=View.capture(now,false)
                        local u=scene.actors[1]
                        local kit=candy.kit(form,rank==5)
                        assert(u.skin==3 and u.form==form and u.candyWear==kit,"worn form")
                        assert(u.candy==(wardrobe and kit or nil),"outfit flag")
                        assert(u.fifth==(rank==5 and (wardrobe and kit or original) or nil),"tier flag")
                        assert(u.model:FindFirstChild("Pastry",true),"missing pastry")
                        assert(u.body:GetAttribute("SugarPaint")=="Pod"..form,"missing body texture")
                        if not wardrobe then assert(not u.confection,"lingering outfit glow") end
                        if u.squad then
                            for _,p in pairs(u.squad.plants) do
                                if p.model then
                                    assert(p.skin==u.skin and p.form==form and p.model:FindFirstChild("Pastry",true),"seedling outfit")
                                    seeds+=1
                                end
                            end
                            if u.squad.sugar then sugar=true end
                        end
                        for _,shot in pairs(scene.shots) do
                            local expected=u.candy or u.fifth
                            assert(shot.fifth==expected,"wrong bullet "..mode)
                            if not wardrobe then assert(not shot.sherbet,"stale trail") end
                            rendered+=1
                        end
                        if tick%48==0 then task.wait() end
                    end
                    print("OUTFIT155",form,mode,rank,wardrobe,rendered,seeds,sugar,cueCount)
                    assert(rendered>0 and (cueCount>0)==wardrobe,"effect or sound mismatch")
                    if mode=="ultimate" then assert(seeds>0 and sugar==wardrobe,"ultimate mismatch") end
                    View.display({phase="garden"})
                end
            end
        end
    end
    return "PASS V155 "..seq.." trials, 3 forms, stock and candy attacks, rank and costume switches, seedlings, basic, burst and ultimate"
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
