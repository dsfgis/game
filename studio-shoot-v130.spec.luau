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
    local poses,seen={},{}
    local duel=C.new({"Pea","Nut"},{0,math.pi})
    local a,b=table.unpack(duel.balls)
    a.x,a.y,a.vx,a.vy,a.aim=36,80,0,0,0
    b.x,b.y,b.vx,b.vy,b.manual=202,80,0,0,true
    local packet={field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit},phase="fight",
        looks={{tier=5,effects=true,skin=2},{tier=1,skin=1,effects=false}},generation=1,
        balls=duel.balls,events=duel.events,shots=duel.shots}
    local ids,nextId={},0
    local function note(frame,root,p)
        if not p:IsA("BasePart") or p.Transparency>.97 or p.LocalTransparencyModifier>.95 then return end
        if not ids[p] then nextId+=1 ids[p]=nextId end
        local size=p.Size
        local mesh=p:FindFirstChildOfClass("SpecialMesh")
        if mesh then size=size*mesh.Scale end
        local cf=root:ToObjectSpace(p.CFrame)
        local nums={size.X,size.Y,size.Z,cf:GetComponents()}
        for i,v in ipairs(nums) do nums[i]=math.round(v*100000)/100000 end
        print("PART130",frame,ids[p],p.Name,p.ClassName,p.Color:ToHex(),table.concat(nums,","))
    end
    for tick=1,135 do
        local now=100+tick/60
        for _,m in ipairs({storage.CourtView,storage.PlantEffects}) do m:SetAttribute("TestNow",now) end
        C.step(duel,1/60)
        packet.time=duel.time
        View.observe(packet)
        workspace.CurrentCamera.CFrame=CFrame.lookAt(Vector3.new(6,3,15),Vector3.new(0,2,0))
        local scene=View.capture(now,true)
        local u=scene.actors[1]
        local root=u.model.PrimaryPart.CFrame
        if tick>=24 then
            local muzzle=assert(u.muzzle)
            local exit=root:ToObjectSpace(muzzle.CFrame*CFrame.new(muzzle.Size.X*.47,0,0)).Position
            local head=root:ToObjectSpace(u.body.CFrame).Position
            local shot=scene.shots[tick>=96 and 2 or 1]
            local point=shot and root:PointToObjectSpace(shot.display)
            local k=tick-48
            print("POSE130",k,head.X,head.Y,exit.X,exit.Y,muzzle.Size.Y,u.flush or 0,point and point.X or -10,point and point.Y or -10)
            poses[k]={x=head.X,y=head.Y,lip=exit.X,wide=muzzle.Size.Y,flush=u.flush}
            poses[k].lid=u.face.blink
            if point and k%48<=12 and k%48~=0 then
                assert(point.X>poses[k-1].px+.17,"pea stalled after departure")
            end
            poses[k].px=point and point.X or -10
            if (k==0 or k==48) and point then
                print("EXIT130",k,(point-exit).Magnitude)
                assert((point-exit).Magnitude<.07,"launch not on lip")
                seen[k]=true
            end
            for _,p in ipairs(u.model:GetDescendants()) do note(k,root,p) end
            for _,p in ipairs(u.faceBits or {}) do note(k,root,p) end
        end
        if tick%6==0 then task.wait() end
    end
    assert(seen[0] and seen[48],"two shots")
    for _,i in ipairs({0,48}) do
        assert(poses[i-5].wide<poses[i].wide*.65 and poses[i-5].flush>10,"intake")
        assert(poses[i-5].lid>.83 and poses[i].lid<.08,"squint not timed to snap")
        assert(poses[i-1].flush>=10 and poses[i].flush>=10,"pressure lost before release")
        assert(poses[i].lip-poses[i-5].lip>.86,"thrust")
        assert(poses[i].x-poses[i+6].x>.46,"recoil")
        assert(poses[i+16].flush==0 and poses[i+16].x>poses[i+6].x+.13,"recover")
    end
    return "PASS 2 launches, warm intake, vent, muzzle, recoil, recovery"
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
