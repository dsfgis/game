-- Inspect the four main projectile pairs in the Studio client at two camera distances.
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
    local twin=require(storage.DoubleFive)
    local ids={"plain","flame","ice","blue"}
    for _,id in ipairs(ids) do
        local deadline=os.clock()+8
        while not twin.styles[id].template and os.clock()<deadline do task.wait(.06) end
        assert(twin.styles[id].template,id)
    end
    local display=require(storage.DisplaySettings)
    display.apply()
    local v,cf=Vector3.new,CFrame.new
    local root=Instance.new("Folder",workspace)
    local camera=workspace.CurrentCamera
    local center=v(0,74,0)
    local function look(dist)
        camera.CameraType=Enum.CameraType.Scriptable
        camera.FieldOfView=28
        camera.CFrame=CFrame.lookAt(center+v(0,dist*.884,dist*.468),center)
        camera.Focus=cf(center)
    end
    look(26)
    local floor=Instance.new("Part",root)
    floor.Anchored=true
    floor.Material=Enum.Material.SmoothPlastic
    floor.Size=v(85,.5,70)
    floor.Position=v(0,71.20,0)
    floor.Color=Color3.fromRGB(183,164,105)
    local all={}
    for i,id in ipairs(ids) do
        local z=(i-2.5)*3.32
        local kit=twin.styles[id]
        for n,x in ipairs({-7.32,-3.76,5.99,7.75}) do
            local shot=Fx.seed(root,2*C.peaRadius()*C.studsPerUnit,71.45,id,nil,kit)
            shot.spin=n*.79
            Fx.trail(shot,{owner=1,vx=C.shotSpeed,vy=0,doubleIndex=1+(n-1)%2},1)
            for j=0,22 do
                local pos=v(x-(22-j)*C.shotSpeed*C.studsPerUnit/90,74,z)
                Fx.spin(shot,camera,j/90+.12*((n-1)%2),pos)
            end
            assert(shot.core and not shot.core.CanCollide)
            all[#all+1]=shot
        end
    end
    print("PAIRS138 study")
    task.wait(21)
    look(44)
    print("PAIRS138 far")
    task.wait(7)
    root:Destroy()
    return "PASS V138 paired flight, four elements, normal and overlapping tails"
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
