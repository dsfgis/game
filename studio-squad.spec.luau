-- Local Studio test only. Drive the real client draw and server simulation
-- from a shared clock, with four staged marker positions for a clear take.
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
    local display=require(storage.DisplaySettings)
    local service=game:GetService("RunService")
    service:UnbindFromRenderStep("GardenCourt")
    models.prepareCourt()
    local deadline=os.clock()+18
    while not (models.courtReady("Pea") and models.courtReady("Double")) and os.clock()<deadline do task.wait(.08) end
    assert(models.courtReady("Pea"),"models not prepared")
    local function dump(frame,scene)
        local rows={}
        local function flush()
            print("PEA100",frame,table.concat(rows,";"))
            table.clear(rows)
        end
        for _,p in ipairs(scene.root:GetDescendants()) do
            if p:IsA("BasePart") and p.Transparency<.99 and p.Name~="Heading" and p.Name~="Pointer"
                and p.Name~="AimGuide" and p.Name~="AimDot" and p.Position.Y>-.08 then
                local family=p:IsDescendantOf(scene.actors[2].root) and "Double" or "Pea"
                local name=p:IsA("MeshPart") and p.Name or "Oval"
                local size=p.Size
                local values={p.Transparency,size.X,size.Y,size.Z,p.CFrame:GetComponents()}
                for k,x in ipairs(values) do values[k]=string.format("%.6g",x) end
                rows[#rows+1]=family.." "..name.." "..p.Color:ToHex().." "..table.concat(values," ")
                if #rows>=7 then flush() end
            end
        end
        if #rows>0 then flush() end
    end
    for pass=1,2 do
        local observer=pass==2
        display.reduce,display.effects=observer,observer and 1 or 2
        display.apply()
        local s=C.new({"Pea","Double"},{0,math.pi})
        local a,b=table.unpack(s.balls)
        a.x,a.y,a.vx,a.vy,a.manual=41,108,13,-16,true
        b.x,b.y,b.vx,b.vy,b.manual=166,63,-13,14,true
        a.fired,a.hits,s.shotId=4,2,4
        a.sprouts={{id=1,x=34,y=33},{id=2,x=104,y=37},{id=3,x=193,y=52},{id=4,x=135,y=122}}
        local packet={field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit},phase="fight",
            generation=pass,balls=s.balls,events=s.events,shots=s.shots}
        if not observer then packet.seat=1 end
        local seen,stage={}
        for frame=0,90 do
            local now=100*pass+frame/30
            storage.CourtView:SetAttribute("TestNow",now)
            storage.PlantEffects:SetAttribute("TestNow",now)
            if frame>0 then C.step(s,1/60) C.step(s,1/60) end
            a.aim=math.atan2(b.y-a.y,b.x-a.x)
            if frame==12 then assert(C.special(s,1,a.aim) and not C.special(s,1,a.aim)) end
            packet.time=s.time
            if not observer or (frame>=21 and frame%3==0) then
                if observer then View.observe(packet) else View.display(packet) end
                workspace.CurrentCamera.CFrame=CFrame.lookAt(Vector3.new(0,23,22),Vector3.new(0,1,0))
                local scene=View.capture(now,observer)
                stage=scene.root
                local count,leaves=0,0
                for _,p in ipairs(stage:GetDescendants()) do
                    if p.Name=="SquadPea" then
                        count+=1
                        for _,part in ipairs(p:GetDescendants()) do
                            if part:IsA("BasePart") then
                                assert(part.Anchored and not part.CanCollide and not part.CanTouch and not part.CanQuery)
                            end
                        end
                    elseif p.Name=="SeedLeaf" then leaves+=1
                    elseif p.Name=="PeaHeart" then seen.gold=true
                    elseif p.Name=="GoldenRay" then seen.rays=true
                    elseif p.Name=="BeanSpark" then seen.sparks=true
                    elseif p.Name=="BeanPetal" then seen.flower=true end
                end
                if frame==21 then assert(count==4 and leaves==8,"seedling reconstruction") end
                if frame>=69 then assert(count==0 and leaves==0 and not stage:FindFirstChild("PeaSquad",true),"late seedlings") end
                if not observer then dump(frame,scene) end
            end
            if frame%12==0 then task.wait() end
        end
        assert(seen.gold and seen.flower,"missing gold shot or impact petals")
        assert((not not seen.rays)==(not observer) and (not not seen.sparks)==(not observer),"reduced effects mismatch")
        assert(b.hp==176 and a.fired==4 and a.hits==2 and a.squadUsed and not C.special(s,1,0),"damage or passive modified")
        if not observer then View.display({phase="garden"}) assert(not stage.Parent) end
        print("SQUADPASS",pass,observer and "observer" or "local")
    end
    return "PASS two waves, gold pea and bloom, 144 damage, no collision, late observer, reduced effects, cleanup"
end
local ok,msg=pcall(run)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(57) end
print("DONE")
