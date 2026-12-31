-- Freeze three actual snapshots from a temporary client at gameplay scale.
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
task.delay(90,function() test:EndTest("TIMEOUT") end)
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
    local cam=workspace.CurrentCamera
    local viewed={}
    local function study(key,dx,dist,seconds)
        if viewed[key] then return end
        viewed[key]=true
        cam.CameraType=Enum.CameraType.Scriptable
        cam.FieldOfView=28
        local target=Vector3.new(dx,72.02,-.8)
        cam.CFrame=CFrame.lookAt(target+Vector3.new(0,dist*.81,dist*.59),target)
        cam.Focus=CFrame.new(target)
        print("STAGE137",key,dx)
        task.wait(seconds)
    end
    local form,rank=1,5
    for seq,mode in ipairs({"basic","ultimate"}) do
        if mode=="ultimate" then form=2 end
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
            for tick=1,(mode=="basic" and 60 or mode=="burst" and 101 or 164) do
                local now=100+tick/60
                storage.CourtView:SetAttribute("TestNow",now)
                storage.PlantEffects:SetAttribute("TestNow",now)
                C.step(s,1/60)
                packet.time=s.time
                View.display(packet)
                local scene=View.capture(now,false)
                local u=scene.actors[1]
                for _,shot in pairs(scene.shots) do
                    if shot.fifth and shot.fifth.candy then
                        local x=shot.body.Position.X
                        if mode=="basic" and x> -4 and x<-.25 then
                            study("flight",-6.6,17.6,12)
                        end
                        if shot.heart and x>-.9 and x<3 then
                            study("big",-.93,28,9)
                        end
                    end
                end
                for _,b in ipairs(scene.bursts) do
                    if b.flower and now-b.stamp>.103 and now-b.stamp<.162 then
                        assert(b.flower.candy and b.flower[1].Name=="CandyShard" and #b.flower.puddles==9,"missing broken pinwheel")
                        assert(b.flower[1].Transparency<1 and b.flower.puddles[1].Transparency<1,"invisible impact")
                        study("crack",b.center.X,24,9)
                    end
                end
                if tick%41==0 then task.wait() end
            end
            View.display({phase="garden"})
    end
    assert(viewed.flight and viewed.big and viewed.crack,"missed shot")
    return "PASS V137 live flight, finisher, five shards, syrup drops"
end
local ok,msg=xpcall(run,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(56) end
print("DONE")
