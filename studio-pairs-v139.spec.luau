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
        while not (twin.styles[id].template and twin.styles[id].atlas) and os.clock()<deadline do task.wait(.06) end
        assert(twin.styles[id].template and twin.styles[id].atlas,id)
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
    look(28)
    local floor=Instance.new("Part",root)
    floor.Anchored=true
    floor.Material=Enum.Material.SmoothPlastic
    floor.Size=v(85,.5,70)
    floor.Position=v(0,71.20,0)
    floor.Color=Color3.fromRGB(126,139,87)
    local all={}
    for i,id in ipairs(ids) do
        local z=(i-2.5)*3.32
        local kit=twin.styles[id]
        local xAt={-4.70,-8.26,8.16,6.40}
        local court={root=root,field={scale=C.studsPerUnit},shots={}}
        for n,x in ipairs(xAt) do
            local shot=Fx.seed(root,2*C.peaRadius()*C.studsPerUnit,71.45,id,nil,kit)
            shot.spin=n*.79
            shot.court=court
            court.shots[n]=shot
            Fx.trail(shot,{owner=1,born=math.floor((n-1)/2)+C.double.gap*((n-1)%2),vx=C.shotSpeed,vy=0,doubleIndex=1+(n-1)%2},1)
            shot.goal=v(x,74,z)
            all[#all+1]=shot
        end
    end
    for j=0,28 do
        for _,p in ipairs(all) do
            p.display=p.goal-v((28-j)*C.shotSpeed*C.studsPerUnit/90,0,0)
            p.displayTime=j/90
        end
        for _,p in ipairs(all) do
            Fx.spin(p,camera,j/90+(p.wake.role==1 and C.double.gap or 0),p.display)
        end
    end
    for _,p in ipairs(all) do
        assert(p.core and not p.core.CanCollide and p.wake.blend>.95,"unpaired cores")
        assert(p.wake.mate and p.wake.ribbon.on and p.wake.ribbon.ready and p.aura.on,"inactive paired art")
        if p.fifth.flame then
            local r=p.reflection
            assert(r and r.on and r.gui.Adornee==p.tip and r.gui:IsDescendantOf(workspace),"missing wake lighting")
        end
    end
    print("PAIRS139 study")
    task.wait(26)
    look(44)
    print("PAIRS139 far")
    task.wait(7)
    -- Exercise the rendered rail path and both damage-free fading anchors.
    for i,id in ipairs(ids) do
        local p=all[(i-1)*4+1]
        local mate=p.wake.mate
        local court=p.court
        local now=28/90+C.double.gap
        local speed=C.shotSpeed*C.studsPerUnit
        local a=(v(-.6,0,.8)).Unit
        local hit=p.display+v(.14,0,0)
        p.rails={{point=hit,axis=a}}
        p.firstTurn,p.lastTurn=1,1
        local finish=hit+a*(speed/60-.14)
        local shown=Fx.flight(p,p.display,finish,1)
        p.display,p.displayTime=shown,now+1/60
        Fx.spin(p,camera,p.displayTime,shown)
        assert(p.crossed==1 and p.wake.lastCorner==1 and #court.twinFades==1,"rail anchor")
        local fading=court.twinFades[1].anchor
        assert(not fading.CanCollide and not fading.CanQuery and not fading.CanTouch and fading.Transparency==1)
        local incoming=fading.Position
        local frames={}
        for tick=2,12 do
            local t=now+tick/60
            p.displayTime,p.display=t,finish+a*((tick-1)*speed/60)
            Fx.spin(p,camera,t,p.display)
            if court.fadeTwin then court.fadeTwin(court,t) end
            if tick==3 then assert(fading.Position==incoming,"moving ghost") end
            frames[p.wake.ribbon.frame]=true
        end
        assert(not court.twinFades and not fading.Parent,"rail remnant")
        assert(p.wake.blend<.03,"join after separation")
        assert((p.display-p.tail.Position):Dot(a)>0 and p.wake.ribbon.on,"backwards trail")
        local count=0
        for _ in pairs(frames) do count+=1 end
        assert(count>=2,"static texture")
        local ended=p.displayTime
        Fx.retire(p,ended)
        assert(not p.part.Parent and not mate.wake.mate and #court.twinFades==1,"release")
        court.fadeTwin(court,ended+.05)
        assert(court.twinFades[1].face.ImageTransparency>.57)
        court.fadeTwin(court,ended+.12)
        assert(not court.twinFades and not root:FindFirstChild("FadingTwinWake"),"retained anchor")
        print("BANK139",id,"turned, separated, animated and cleared")
    end
    root:Destroy()
    return "PASS V139 paired flight, four elements, normal and overlapping tails, 4 banks, separation and fade"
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
