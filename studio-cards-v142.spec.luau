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
    local cards=require(storage.AceCards)
    local clothes=require(storage.AceWear)
    clothes.warm()
    local untilTime=os.clock()+12
    while not (clothes.ready and cards.kit(false).styles.blue.template and cards.kit(true).styles.blue.atlas) and os.clock()<untilTime do task.wait(.08) end
    assert(cards.kit(true).styles.blue.template and clothes.ready,"art not ready")
    local ids={"plain","flame","ice","blue"}
    local display=require(storage.DisplaySettings)
    display.apply()
    local v,cf=Vector3.new,CFrame.new
    local root=Instance.new("Folder",workspace)
    local camera=workspace.CurrentCamera
    local center=v(0,74,0)
    camera.CameraType=Enum.CameraType.Scriptable
    camera.FieldOfView=28
    camera.CFrame=CFrame.lookAt(center+v(0,11.25,25),center)
    camera.Focus=cf(center)
    local floor=Instance.new("Part",root)
    floor.Anchored=true
    floor.Material=Enum.Material.SmoothPlastic
    floor.Size=v(90,70,.15)
    floor.CFrame=camera.CFrame*cf(0,0,-35)
    floor.Color=Color3.fromRGB(53,85,94)
    local model=models.clone("Double",true,2)
    model.PrimaryPart=model.Root
    model.Parent=root
    model:ScaleTo(2.02)
    model:PivotTo(cf(-7.21,69.6,0)*CFrame.Angles(0,-.5,0))
    for _,name in ipairs({"SilkTop","CrystalGlass","VelvetTails","VelvetLeft","GiltLens","FobChain","BowTie","CrownLeaf"}) do
        assert(model:FindFirstChild(name),"missing "..name)
    end
    local all={}
    for i,id in ipairs(ids) do
        local k=cards.kit(false).styles[id]
        local template=k.template
        k.template=nil
        local dummy=Fx.seed(root,1,3,id,nil,k)
        Fx.trail(dummy,{owner=1,vx=C.shotSpeed,vy=0,doubleIndex=1},1)
        dummy.spin=1
        Fx.spin(dummy,camera,.1,center)
        assert(dummy.core:GetAttribute("AceFallback") and dummy.core:FindFirstChild("CardPrint"))
        for _,mark in ipairs(dummy.core:GetChildren()) do
            assert(not mark.CanQuery and (mark.Position-center).Magnitude<1,"fallback warp")
        end
        k.template=template
        Fx.spin(dummy,camera,.15,center)
        assert(dummy.core:IsA("MeshPart") and not dummy.core:FindFirstChild("CardPrint"),"fallback conversion")
        Fx.retire(dummy,os.clock())
        for n=1,2 do
            local kit=cards.kit(true).styles[id]
            local shot=Fx.seed(root,1.13,3,id,nil,kit)
            shot.spin=n*.79
            Fx.trail(shot,{owner=1,vx=C.shotSpeed,vy=0,doubleIndex=n},1)
            for j=0,23 do
                local pos=center+camera.CFrame.RightVector*(10.04-(n-1)*2.33-(23-j)*C.shotSpeed*C.studsPerUnit/90)+camera.CFrame.UpVector*((2.5-i)*3.11)
                Fx.spin(shot,camera,j/90+.071*(n-1),pos)
            end
            assert(shot.core and not shot.core.CanCollide and not shot.core:GetAttribute("AceFallback"))
            assert(#shot.orbit==2 and #shot.wake.ghosts==3 and shot.wake.ribbon.on and shot.bow[2].line.Enabled)
            all[#all+1]=shot
        end
    end
    print("ACE142 study")
    local ratio=model:GetScale()
    print("ACE142 width",model.SilkTop.Size.X/ratio,model.VelvetTails.Size.Z/ratio)
    assert(model.SilkTop.Size.X/ratio<2.37 and model.VelvetTails.Size.Z/ratio<1.34,"broad garment")
    task.wait(19)
    root:Destroy()
    return "PASS V142 split tails, four suits, two cards in each pair, textured wakes and three near echoes and tip arc, fallback marks and live mesh swap"
end
local ok,msg=xpcall(run,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(42) end
print("DONE")
