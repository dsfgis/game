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
    -- Six poses on the same camera plane, with no game-state mutation.
    local kit=cards.kit(true)
    local cardTest=require(storage.AceImpact)
    for i,age in ipairs({.031,.097,.198,.321,.39,.601}) do
        local ref=center+camera.CFrame.RightVector*((i-3.5)*5.9)+camera.CFrame.UpVector*(i<4 and 3.43 or -4.46)
        if i<=3 then ref+=camera.CFrame.RightVector*((i-2)*4.82+9.1)
        else ref+=camera.CFrame.RightVector*((i-5)*4.82-9.1) end
        ref-=v(0,1.67,0)
        local m=models.clone("Pea",true,1)
        m.PrimaryPart=m.Root
        m.Parent=root
        m:PivotTo(cf(ref)*CFrame.Angles(0,-2.69,0))
        local id=({"blue","flame","plain","ice","flame","blue"})[i]
        local q=cardTest.new(root,{doubleIndex=i==1 and 1 or 2,boosted=i>1,nx=1,ny=0},ref+v(-1.01,2.46,0),kit.styles[id],{kind="Pea",now=ref},0)
        assert(q.draw(q,age))
        assert(q.combo==(i~=1))
        if i>=2 and i<=4 then
            assert(q.comets[1].orb.Transparency<.45 and q.mark.Transparency==1)
        end
        -- At 390ms the burst is white-hot. The face has just begun its fade-in.
        if i==5 then assert(q.splash.image.on and math.abs(q.mark.Transparency-.9457)<.002) end
        if i==6 then assert(q.mark.Transparency<.4 and q.mark.Position.Y>ref.Y+6) end
        for _,p in ipairs(q.root:GetDescendants()) do
            if p:IsA("BasePart") then assert(not p.CanTouch and not p.CanQuery and not p.CanCollide) end
        end
    end
    camera.CFrame=CFrame.lookAt(center+v(0,16.86,37.5),center)
    print("TABLE142 poses")
    task.wait(22)
    root:Destroy()
    return "PASS direct contact, opposite light pair, curl, star and rising face at six sampled times"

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
