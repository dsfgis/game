-- Studio CLI only. Check actual parts from the four installed effect modules.
local test=game:GetService("StudioTestService")
local store=game.ReplicatedStorage
local probe=Instance.new("RemoteEvent",store)
probe.Name="UltCheck"
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.UltCheck.OnServerEvent:Once(function(_,msg)
    print("V115 SERVER",msg)
    test:EndTest(msg)
end)
task.delay(70,function() test:EndTest("TIMEOUT") end)
]=]
for _,m in ipairs({store.CourtView,store.PlantEffects,store.MelonRig}) do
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
    local display=require(storage.DisplaySettings)
    game:GetService("RunService"):UnbindFromRenderStep("GardenCourt")
    require(storage.Melon)
    models.prepareCourt()
    local castRig=require(storage.GardenCast)
    local deadline=os.clock()+20
    while not (castRig.ready("Torch") and models.courtReady("Pea")) and os.clock()<deadline do task.wait(.08) end
    local gen=0
    for _,id in ipairs({"Torch","Double","Melon","Pea"}) do
        for pass=1,4 do
            gen+=1
            local observer=pass==4
            local own=pass==1 or pass==2
            display.reduce,display.effects=pass==2,pass==2 and 1 or 2
            display.apply()
            local s=C.startDuel({id,"Pea"},{0,math.pi})
            local a,b=table.unpack(s.balls)
            a.x,a.y,b.x,b.y=51,68,151,94
            a.vx,a.vy,b.vx,b.vy=0,0,0,0
            a.manual,b.manual=true,true
            if id=="Double" then
                -- Move the shield across a genuine incoming shot.
                a.vx,b.manual,b.nextShot=7,false,.58
            end
            if id=="Pea" then
                a.fired,a.hits,s.shotId=4,2,4
                a.sprouts={{id=1,x=34,y=33},{id=2,x=104,y=37},{id=3,x=193,y=52},{id=4,x=135,y=122}}
            end
            local packet={field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit},phase="fight",
                generation=gen,balls=s.balls,events=s.events,shots=s.shots,
                melons=s.melons,puddles=s.puddles,buds=s.buds,ice=s.ice}
            if not observer then packet.seat=own and 1 or 2 end
            local seen={}
            local function check(ok,key) assert(ok,id.." pass "..pass.." "..key) end
            local stage
            for tick=0,(id=="Melon" and 288 or 200),4 do
                local now=gen*100+tick/60
                for _,m in ipairs({storage.CourtView,storage.PlantEffects,storage.MelonRig}) do m:SetAttribute("TestNow",now) end
                if tick>0 then for j=1,4 do C.step(s,1/60) end end
                a.aim=math.atan2(b.y-a.y,b.x-a.x)
                if id=="Double" then
                    b.aim=math.atan2(a.y-b.y,a.x-b.x)
                    for _,e in ipairs(s.events) do
                        if e.shielded and e.seat==1 then seen.protected=true end
                    end
                end
                if tick==12 then check(C.special(s,1,a.aim),"cast") end
                if id=="Double" then
                    if tick==16 then check(C.useDrone(s,1,"flight"),"flight") end
                    if tick==24 then check(C.useDrone(s,1,"ice"),"ice") end
                    if tick==92 then check(C.useDrone(s,1,"blast"),"blast") end
                end
                packet.time,packet.fireTrails=s.time,s.fireTrails
                if observer then View.observe(packet) else View.display(packet) end
                local scene=View.capture(now,observer)
                stage=scene.root
                for _,p in ipairs(stage:GetDescendants()) do
                    if p:IsA("BasePart") and p.Transparency<.99 then
                        local k=p.Name
                        seen[k]=true
                        if id=="Torch" then
                            check(k~="Lock" and k~="Chase","fireball lock")
                            if k=="PearlWarning" or k=="PearlDanger" then
                                check(not own and p.Color.R>p.Color.G*2,"red danger only")
                            end
                            if k=="Corona" then check(p.Color.G>p.Color.R,"recovery ring only") end
                        elseif id=="Melon" then
                            check(not (k:match("^KingGold") or k:match("^KingInner") or k:match("^Point%d") or k:match("^Downdraft")),k)
                            if k:match("^FallRing") then
                                check(not own and p.Color.R>p.Color.G*2,"red rain only")
                                seen.red=true
                            end
                        elseif id=="Pea" then
                            check(k~="PeaCharge" and k~="SquadClover",k)
                        elseif id=="Double" and k:match("^WingTrail") then
                            seen.tip=true
                        end
                    end
                end
                if id=="Double" and scene.actors[1].drones then
                    for _,drop in pairs(scene.actors[1].drones.drops) do
                        local p=drop.parts
                        if p.Shell then
                            check(p.Shadow,"shell shadow")
                            for _,key in ipairs({"LandingZone","Warning1","Lock1","Pointer1"}) do
                                check((p[key]~=nil)==drop.ice,key)
                            end
                            seen[drop.ice and "frost" or "explosive"]=true
                        end
                    end
                end
                if tick%48==0 then task.wait() end
            end
            if id=="Torch" then
                check(seen.BurningTail and seen.Detonation and seen.CinderPit,"flames and crater")
                check((seen.PearlWarning==true)==not own,"target visibility")
            elseif id=="Double" then
                check(seen.frost and seen.explosive and seen.Shock1,"ice, blast and shock")
                if pass==1 then
                    check(seen.Takeoff1 and seen.tip,"wing ribbons and launch")
                    check(seen.protected,"incoming shot missed")
                    check(seen.GuardRipple1,"no ripple on shielded hit")
                    check(seen.FlameBlade1 and seen.Wake1_1,"jet flare and paired trails")
                elseif pass==2 then
                    check(not seen.tip and not seen.GuardRipple1 and not seen.FlameBlade1,"reduced layers")
                end
            elseif id=="Pea" then
                check(seen.SquadFocus and seen.PeaHeart,"charge and final shot")
                if pass==1 then check(seen.GatherRibbon and seen.SolarHull and seen.SeedFan,"gold layers") end
                check(not stage:FindFirstChild("SquadCharge",true),"charge cleanup")
            else
                check(seen.CometShade and seen.Comet and seen.Crack1,"shadow, rain and cracks")
                if pass==1 then check(seen.PulpSheet1 and seen.RindTrail1_1,"pulp and ribbon") end
                check((seen.red==true)==not own,"rain visibility")
            end
            if not observer then View.display({phase="garden"}) check(not stage.Parent,"scene cleanup") end
            print("V115CHECK",id,pass)
        end
    end
    return "PASS four ultimates, player, reduced, opponent, spectator and impacts"
end
local ok,msg=pcall(run)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("UltCheck",msg)
storage.UltCheck:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("V115 RESULT",result)
if result==nil then task.wait(72) end
print("DONE")
