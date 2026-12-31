-- Show the same production mesh, fog, pinwheel and frosting at multiple scales in a temporary Studio client.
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
task.delay(94,function() test:EndTest("TIMEOUT") end)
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
    local Fx=require(storage.PlantEffects)
    local Candy=require(storage.CandyPea)
    local display=require(storage.DisplaySettings)
    display.apply()
    local v,cf=Vector3.new,CFrame.new
    local root=Instance.new("Folder",workspace)
    local camera=workspace.CurrentCamera
    local center=v(0,74,0)
    local function look(dist)
        camera.CameraType=Enum.CameraType.Scriptable
        camera.FieldOfView=29
        camera.CFrame=CFrame.lookAt(center+v(2,dist*.823,dist*.574),center)
        camera.Focus=cf(center)
    end
    look(30.6)
    local floor=Instance.new("Part",root)
    floor.Anchored=true
    floor.Material=Enum.Material.SmoothPlastic
    floor.Size=v(85,.5,70)
    floor.Position=v(0,71.20,0)
    floor.Color=Color3.fromRGB(56,141,117)
    local all={}
    for form=1,3 do
        local z=(form-2)*5.13
        local candy=Candy.model(form)
        candy.Parent=root
        candy.PrimaryPart=candy.Root
        candy:PivotTo(cf(-7.86,71.47,z)*CFrame.Angles(0,-.12,0))
        for i,x in ipairs({-4.49,-.94,2.18,7.52}) do
            local index=i==4 and C.peaSquad.count or nil
            local kit=Candy.kit(form,i~=1)
            local shot=Fx.seed(root,2*C.peaRadius(index)*C.studsPerUnit,71.45,nil,index,kit)
            shot.spin=form*1.17
            Fx.trail(shot,{owner=1,squad=index,vx=C.shotSpeed,vy=0,burst=i==3 and 2 or nil},1)
            for j=0,24 do
                local pos=v(x-(24-j)*C.shotSpeed*C.studsPerUnit/90,74,z)
                Fx.spin(shot,camera,j/90+.116*form,pos)
            end
            all[#all+1]=shot
            if i>1 then
                assert(shot.pattern and shot.coat and shot.sherbet and shot.flare)
                assert(shot.sherbet.ghosts[1].print.gui.Enabled)
                assert(shot.innerBloom.gui.Enabled and shot.flare.gui.Enabled)
                assert(shot.pattern.CanCollide==false)
                if i==4 then assert(math.abs(shot.diameter-kit.finishDiameter)<.001) end
            end
        end
    end
    print("SWEETS137 study")
    task.wait(10)
    look(48)
    print("SWEETS137 distance")
    task.wait(5)
    for i=1,150 do
        local t=i/60
        for j,shot in ipairs(all) do
            local x=({-4.49,-.94,2.18,7.52})[(j-1)%4+1]
            local form=math.ceil(j/4)
            local a=t+.116*form+24/90
            local delta=math.max(0,1-t)
            Fx.spin(shot,camera,a,v(x-6*delta,74,(form-2)*5.13))
        end
        service.RenderStepped:Wait()
    end
    -- A ricochet should leave the existing haze on the incoming path.
    -- Check both sides of a rail corner in the same display frame.
    local rail=v(0,74,0)
    local incoming=v(1,0,1).Unit
    local reflected=v(-1,0,1).Unit
    for mode=1,3 do
        display.effects=mode==2 and 1 or 2
        display.reduce=mode==3
        display.apply()
        for form=1,3 do
            local shot=Fx.seed(root,2*C.peaRadius()*C.studsPerUnit,71.45,nil,nil,Candy.kit(form,true))
            shot.spin=.43
            Fx.trail(shot,{owner=1,vx=incoming.X*C.shotSpeed,vy=incoming.Z*C.shotSpeed},1)
            assert((shot.sherbet~=nil)==(mode==1),"detail level")
            local speed=C.shotSpeed*C.studsPerUnit
            local last
            for idx=1,11 do
                last=rail-incoming*speed*(11.48-idx)/60
                Fx.spin(shot,camera,idx/60,last)
            end
            shot.rails={{point=rail,axis=reflected}}
            shot.firstTurn,shot.lastTurn=1,1
            local target=rail+reflected*speed*.52/60
            local arrived=Fx.flight(shot,last,target,1)
            Fx.spin(shot,camera,12/60,arrived)
            assert(shot.crossed==1 and (arrived-target).Magnitude<.001 and shot.sparkAt,"rail")
            for _,bit in ipairs(shot.wake.puffs) do
                local at=bit.p.Position-rail
                assert(at.X<.001 and math.abs(math.abs(at.Z)+at.X)<.001,"wake skipped bank")
            end
            if mode==3 then assert(not shot.innerBloom.gui.Enabled,"reduced flash") end
        end
    end
    print("SWEETS137 PASS 9 bank tests")
    root:Destroy()
    return "PASS V137 preview three forms, two tiers, burst, pinwheel and trails"
end
local ok,msg=xpcall(run,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(50) end
print("DONE")
