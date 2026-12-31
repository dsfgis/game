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
    if not observer and scene.actors[1] then
        local cam=workspace.CurrentCamera
        if not scene.entry then scene.entry,scene.entered=cam.CFrame,t end
        if scene.actors[1].now then cameraFrame(cam) end
    end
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
    local garden=workspace:WaitForChild("Garden")
    local bounds=assert(garden:WaitForChild("DuelBounds",4),"no field")
    local field=C.field(99,bounds)
    local cam=workspace.CurrentCamera
    local duel=C.new({"Pea","Nut"},{0,math.pi})
    local a,b=table.unpack(duel.balls)
    a.x,a.y,a.vx,a.vy,a.aim=67,80,0,0,0
    b.x,b.y,b.vx,b.vy,b.manual=198,80,0,0,true
    local packet={field=field,phase="fight",seat=1,looks={{tier=5,effects=true,skin=2},{tier=1,skin=1,effects=false}},
        generation=1,balls=duel.balls,events=duel.events,shots=duel.shots}
    local function draw(tick)
        local now=100+tick/60
        for _,m in ipairs({storage.CourtView,storage.PlantEffects}) do m:SetAttribute("TestNow",now) end
        C.step(duel,1/60)
        packet.time=duel.time
        if tick%2==0 or tick==1 then View.display(packet) end
        return View.capture(now,false)
    end
    local effects=require(storage.PlantEffects)
    local five=require(storage.PeaFive)
    local scene
    for i=1,60 do
        scene=draw(i)
        if i%8==0 then task.wait() end
    end
    for row=1,2 do
        for j=1,4 do
            local d=row==1 and 1.152 or 1.87
            local shot=effects.seed(scene.root,d/five.scale,field.y,nil,nil,five)
            shot.spin=.81
            effects.trail(shot,{owner=1,vx=200,vy=0},1)
            for n=0,11 do
                local p=Vector3.new(field.x+(j-2.5)*6.27+1.30-(11-n)*.44444,field.y+2.53,field.z+(row==1 and -5.25 or 6))
                effects.spin(shot,cam,n/60,p)
            end
            local f=shot.flare
            -- Compare the previous offset, the mesh center, the game's
            -- attached surface and a plain sphere in the same illumination.
            if j==1 then
                f.gui.Adornee=shot.ink
                f.gui.StudsOffsetWorldSpace=cam.CFrame.ZVector*(d*.655)
            elseif j==2 then f.gui.Adornee=shot.ink
            elseif j==4 then f.gui.Enabled=false end
            local pos=f.gui.Adornee==shot.ink and shot.ink.Position+f.gui.StudsOffsetWorldSpace or f.anchor.WorldPosition
            print("RAYS131",row,j,cam:WorldToViewportPoint(shot.body.Position),cam:WorldToViewportPoint(pos))
        end
    end
    print("RAYS131 READY")
    task.wait(29)
    return "PASS staged illumination study"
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
