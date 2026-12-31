-- Local Studio test only. Drive the real client draw and server simulation
-- at common render frequencies, independent of the 30 Hz network cadence.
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
store.PlantShow.Source=store.PlantShow.Source:gsub("workspace:GetServerTimeNow%(%)","(script:GetAttribute('TestNow') or workspace:GetServerTimeNow())")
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
    local overlay=Instance.new("Frame")
    local reward=Instance.new("TextLabel",overlay)
    local readout=require(storage.DuelHud).squad(overlay,reward)
    local service=game:GetService("RunService")
    service:UnbindFromRenderStep("GardenCourt")
    models.prepareCourt()
    local deadline=os.clock()+18
    while not (models.courtReady("Pea") and models.courtReady("Double")) and os.clock()<deadline do task.wait(.08) end
    assert(models.courtReady("Pea"),"models not prepared")
    for k,hz in ipairs({30,60,120,60,60,60}) do
        local seat=k==3 and 2 or 1
        local tap=k==4
        local held=k==5
        local reduce=k==6
        local moving=k==2 or k==3
        local auto=not (tap or held)
        display.reduce=reduce
        display.effects=2
        display.apply()
        local duel=C.new(seat==1 and {"Pea","Nut"} or {"Nut","Pea"},{0,math.pi})
        local a,b=duel.balls[seat],duel.balls[3-seat]
        local dir=seat==1 and 1 or -1
        a.x,a.y,a.vx,a.vy,a.aim=seat==1 and 36 or 202,80,moving and -dir*10 or 0,0,seat==1 and 0 or math.pi
        b.x,b.y,b.vx,b.vy,b.manual=seat==1 and 202 or 36,80,0,0,true
        if not auto then assert(C.fireControl(duel,seat,"manual")) end
        if held then assert(C.fireControl(duel,seat,"down")) end
        local looks={{tier=1,skin=1,effects=false},{tier=1,skin=1,effects=false}}
        looks[seat]={tier=5,effects=true,skin=k==1 and 1 or 2}
        local packet={field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit},phase="fight",
            looks=looks,generation=k,seat=seat,balls=duel.balls,events=duel.events,shots=duel.shots}
        local prev
        local timing,exitError,count,pressure,intake,kick=nil,0,0,0,0,0
        local first=tap and 122 or 96
        local worst=1000
        for step=1,168 do
            local now=200+3*k+step/120
            for _,m in ipairs({storage.CourtView,storage.PlantEffects}) do m:SetAttribute("TestNow",now) end
            if step==122 and tap then
                assert(not duel.shots[1] and a.fired==0,"manual shot before click")
                assert(C.fireControl(duel,seat,"down") and C.fireControl(duel,seat,"up"))
            end
            if step%2==0 then C.step(duel,1/60) end
            if duel.shots[1] and not timing then timing=step end
            if step%4==0 then
                packet.time=duel.time
                View.display(packet)
            end
            if step%(120/hz)==0 and step>=4 then
                local scene=View.capture(now,false)
                local u=scene.actors[seat]
                local head=u.model.PrimaryPart.CFrame:PointToObjectSpace(u.body.Position)
                if step<first then
                    pressure=math.max(pressure,u.flush or 0)
                    intake=math.max(intake,u.expressionInput.intake or 0)
                end
                local shot=scene.shots[1]
                if shot and step-first<24 then
                    count+=1
                    if count==1 then
                        local mouth=(u.muzzle.CFrame*CFrame.new(u.muzzle.Size.X*.47,0,0)).Position
                        exitError=(shot.display-mouth).Magnitude
                    else
                        worst=math.min(worst,(shot.display.X-prev)*dir)
                    end
                    prev=shot.display.X
                    kick=math.max(kick,-head.X)
                end
            end
            if step%24==0 then task.wait() end
        end
        print("LOCAL130",k,hz,seat,timing,count,exitError,worst,pressure,intake,kick)
        assert(timing==first,"combat schedule modified")
        assert(count>=3 and exitError<.08 and worst>0,"muzzle or flight")
        if reduce or tap then
            assert(intake==0 and pressure==0,"unsolicited intake")
        else
            assert(pressure>10 and intake>.91 and kick>.34,"missing force")
        end
        assert(a.fired==1,"duplicate shot")
    end
    return "PASS local 30/60/120 Hz, 30 Hz snapshots, both seats, moving, auto/hold/click, reduced motion"
end
local ok,msg=pcall(run)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(36) end
print("DONE")
