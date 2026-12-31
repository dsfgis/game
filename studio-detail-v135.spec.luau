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
task.delay(85,function() test:EndTest("TIMEOUT") end)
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
    while audio.pending() and os.clock()<deadline do task.wait() end
    local total=0
    for _,v in ipairs(game:GetService("SoundService"):GetChildren()) do
        if v.Name:sub(1,9)=="Template_" then
            total+=1
            local id=v.Name:sub(10)
            assert(v.IsLoaded and v.TimeLength>.005 and audio.source(id)=="本地",id.." audio fallback")
            local scene={root=workspace}
            local voice=assert(audio.play(scene,id,os.clock(),0,1),"could not play "..id)
            assert(voice.IsPlaying,id.." not started")
            voice:Destroy()
        end
    end
    print("BANK135",total)
    assert(total==44,"audio count "..total)
    while (audio.source("hit")=="加载中" or audio.source("peaFive")=="加载中" or audio.source("fire")=="加载中") and os.clock()<deadline do task.wait() end
    assert(audio.source("hit")=="本地" and audio.source("peaFive")=="本地","bank unavailable")
    local candy=require(storage.CandyPea)
    for _,name in ipairs({"candyFire","candyHit","candyBig"}) do
        while audio.source(name)=="加载中" and os.clock()<deadline do task.wait() end
        assert(audio.source(name)=="本地","sound not loaded "..name)
    end
    local play=audio.play
    local shots,wet,final,big
    audio.play=function(scene,id,now,vol,pitch,slot)
        local a=play(scene,id,now,vol,pitch,slot)
        if a and id:sub(1,5)=="candy" then
            assert(a.SoundId=="rbxasset://sounds/PlantDuelV134/"..id..".wav")
            if id=="candyHit" then
                wet+=1
                if slot=="goldHit" then final=true end
            else
                assert(a.PlaybackSpeed==1)
                shots+=1
                if id=="candyBig" then big+=1 end
            end
        end
        return a
    end
    -- Optional close-up of the actual live court actors, isolated above the garden.
    local seq=0
    local platform=Instance.new("Part")
    platform.TopSurface=Enum.SurfaceType.Smooth
    platform.Anchored=true
    platform.Size=Vector3.new(70,1,60)
    platform.Position=Vector3.new(0,69.5,0)
    platform.Color=Color3.fromRGB(80,143,72)
    platform.Parent=workspace
    local camera=workspace.CurrentCamera
    local function focus()
        camera.CameraType=Enum.CameraType.Scriptable
        camera.FieldOfView=33
        local target=Vector3.new(-5.66,71.966,-.83)
        camera.CFrame=CFrame.lookAt(target+Vector3.new(2.5,6.128,11.8),target)
        camera.Focus=CFrame.new(target)
    end
    local shown=0
    for form=1,3 do
    for _,mode in ipairs({"basic","burst","ultimate"}) do
        local crown,swirl,wheel,pearl,seen,windup
        for _,rank in ipairs({1,5,0}) do
            shots,wet,final,big=0,0,false,0
            crown,swirl,wheel,pearl,seen,windup=false,false,false,false,false,false
            seq+=1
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
            local packet={field={id=99,x=0,y=70,z=0,scale=C.studsPerUnit},phase="fight",seat=1,
                looks={{skin=3,form=form,tier=rank==0 and 5 or rank,effects=rank~=0},{skin=1,tier=1,effects=true}},
                generation=seq,balls=s.balls,events=s.events,shots=s.shots}
            focus()
            for tick=1,(mode=="basic" and 60 or mode=="burst" and 101 or 164) do
                local now=100+tick/60
                storage.CourtView:SetAttribute("TestNow",now)
                storage.PlantEffects:SetAttribute("TestNow",now)
                C.step(s,1/60)
                packet.time=s.time
                View.display(packet)
                local scene=View.capture(now,false)
                local u=scene.actors[1]
                assert(u.candy and u.form==form and u.candy.powered==(rank==5),"bad loadout")
                assert(u.model:FindFirstChild("Pastry",true),"no pastry")
                if tick==1 then
                    assert(u.confection and u.confection.glow,"no body glow")
                    assert(u.body:GetAttribute("SugarPaint")=="Pod"..form,"no body texture")
                    local whip=0
                    for _,obj in ipairs(u.model:GetDescendants()) do
                        if obj:GetAttribute("Sculpt")=="Whip" then whip+=1 end
                    end
                    assert(whip>=9,"whipped cream "..whip)
                end
                assert((u.flush or 0)==0,"candy blush changed form colour")
                if u.squad and u.squad.fx and u.squad.fx:FindFirstChild("Peppermint",true) then windup=true end
                if u.fieldHelmet then
                    crown=u.fieldHelmet.root.Name=="CakeCrown"
                end
                for _,shot in pairs(scene.shots) do
                    if shot.fifth and shot.fifth.candy then
                        seen=true
                        if shot.heart then
                            if form==1 and rank==5 then
                                shown+=1
                                if shown==10 then print("SUITE135 WHEEL") task.wait(12) end
                            end
                            wheel=shot.pattern and shot.pattern.Name=="Peppermint"
                        elseif shot.fifth.powered then
                            if mode=="basic" and form==1 and rank==5 and tick==13 then print("SUITE135 BASIC") task.wait(9) end
                            swirl=shot.pattern and shot.pattern.Name=="SugarCurl"
                            assert(shot.sherbet and shot.flare and shot.innerBloom,"glow/trail")
                            if mode=="basic" then assert(shot.sherbet.strands,"missing candy helix") end
                        else
                            pearl=shot.body.Name=="SugarPearl" and not shot.pattern
                        end
                    end
                end
                if tick%25==0 then task.wait() end
            end
            local n=mode=="basic" and 1 or mode=="burst" and 5 or 9
            print("CANDY135",form,mode,rank,shots,wet,final,big,crown,swirl,wheel,pearl,seen)
            assert(shots==n and wet>0,mode.." cue count "..shots.."/"..wet)
            if mode=="ultimate" then assert(final and big==1 and wheel and crown and windup,"ultimate visuals or audio") end
            if mode=="basic" then assert(seen and (rank==5 and swirl or rank~=5 and pearl),"bad tier effect") end
            View.display({phase="garden"})
        end
    end
    end
    return "PASS V135 27 runs, three forms, rank 1, rank 5 and FX off, basic, burst and ultimate"
end
local ok,msg=xpcall(run,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(59) end
print("DONE")
