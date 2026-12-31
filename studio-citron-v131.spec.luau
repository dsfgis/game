-- Local Studio test only. Drive the real client draw and server simulation
-- at common render frequencies, independent of the 30 Hz network cadence.
local test=game:GetService("StudioTestService")
local store=game.ReplicatedStorage
-- Separate module instance for a client with no editable texture memory.
local fallback=store.CitronFlight:Clone()
fallback.Name="BillboardFallback"
fallback.Source=fallback.Source:gsub("local function paint%(kind,n%)","local function paint(kind,n) if kind then error('budget') end")
fallback.Parent=store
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
    local scene
    local sx,sy,minHeight,maxHeight,charge,after,kick=0,0,5,0,0,0,0
    local position
    for i=1,88 do
        scene=draw(i)
        local u=scene.actors[1]
        local key=scene.shots[1]
        local m=u.muzzleFX
        local k=i-48
        local h=u.muzzle.Size.Y
        local left=cam:WorldToViewportPoint(u.body.Position)
        if k==-5 then assert(u.face.blink>.85,"no blink") end
        if k<0 then
            minHeight=math.min(minHeight,h)
            if m then charge=math.max(charge,1-m.seed.Transparency) end
        end
        if k==0 then
            assert(u.face.blink<.15 and m and m.seed.Transparency==1,"inside to live")
            assert(m.lamp.Enabled and m.lamp.Brightness>.9,"flash")
            assert(key and key.display and key.flare and key.flare.gui.Enabled,"energy gradient")
            local lip=u.muzzle
            local gap=(key.display-(lip.CFrame*CFrame.new(lip.Size.X*.47,0,0)).Position).Magnitude
            assert(gap<.002,"lip departure")
            sx=key.body.Size.X/key.diameter
            print("FIRE131",gap,sx,u.capParts[1].part.Name,m.lamp.Brightness)
        elseif k==1 then
            sy=key.body.Size.X/key.diameter
            assert(sy>1.16 and sx<1,"eject")
            assert(m.ring and m.ring.gui.Enabled,"air")
        elseif k==4 then
            assert(m.lamp.Enabled,"afterglow")
            after=m.lamp.Brightness
        elseif k==12 then
            assert(not m.lamp.Enabled and m.lip.Transparency==1 and not m.ring.gui.Enabled,"light expired")
            local p=cam:WorldToViewportPoint(key.body.Position)
            assert(key.flare.gui.Adornee==key.flare.anchor,"loose gradient")
            local seat=cam:WorldToViewportPoint(key.flare.anchor.WorldPosition)
            local gap=Vector2.new(seat.X-p.X,seat.Y-p.Y).Magnitude
            print("CENTER131",gap)
            assert(gap < cam.ViewportSize.Y*.005,"gradient displaced")
            print("SCREEN131",cam.ViewportSize,left,p,key.body.Size,key.wake.count)
            assert(key.wake.count>3 and key.pool and key.pool.image.Transparency<1,"motion layers")
            assert(key.tail.Position.X<key.body.Position.X and key.tip.Position.X<key.tail.Position.X,"rearward wake")
            local length=(key.tip.Position-key.body.Position).Magnitude
            assert(length<1.88*key.diameter,"too long")
        end
        if k>=0 and k<19 then
            maxHeight=math.max(maxHeight,h)
            if position then assert(key.display.X>position,"reverse") end
            position=key.display.X
            local root=u.model.PrimaryPart.CFrame
            kick=math.max(kick,-root:PointToObjectSpace(u.body.Position).X)
        end
        if i%8==0 then task.wait() end
    end
    print("IMPULSE131",minHeight,maxHeight,charge,after,kick)
    assert(maxHeight>2*minHeight and charge>.69 and kick>.51,"prep/recoil")
    View.display({phase="leave"})
    assert(scene.root.Parent==nil,"court leak")
    -- Bounce a real effect across a perpendicular wall at z=0. At the
    -- first reflected tick its older samples must still lie on the inbound leg.
    local effects=require(storage.PlantEffects)
    local five=require(storage.PeaFive)
    local function ricochet(sparse,reduce)
        display.effects,display.reduce=sparse and 1 or 2,reduce
        display.apply()
        local root=Instance.new("Folder")
        root.Parent=workspace
        local d=2*C.shotRadius*field.scale*five.scale
        local shot=effects.seed(root,d/five.scale,0,nil,nil,five)
        local axis=Vector3.new(.8,0,-.6)
        shot.spin=.7
        effects.trail(shot,{owner=1,vx=.8*C.shotSpeed,vy=-.6*C.shotSpeed},1)
        local p=Vector3.new(0,2.53,0)
        for j=0,10 do
            effects.spin(shot,cam,j/60,p-axis*((10-j)/60*C.shotSpeed*field.scale))
        end
        local turn={x=112,y=80,nx=.8,ny=.6}
        effects.rail(shot,{turns={turn}},{x=0,y=0,z=0,scale=field.scale})
        local out=Vector3.new(.8,0,.6)
        local at=effects.flight(shot,p-axis*.12,p+out*.32,1)
        effects.spin(shot,cam,11/60,at)
        assert(shot.goldRank==1 and shot.axis.Z>0,"bank")
        local squash=shot.body.Size.X/d
        for _,entry in ipairs(shot.wake.puffs) do
            assert(entry.p.Position.Z>=-.0001,"trail crossed rail")
        end
        local tailZ=shot.tip.Position.Z
        effects.spin(shot,cam,13/60,p+out*1.21)
        local rebound=shot.body.Size.X/d
        effects.spin(shot,cam,18/60,p+out*3.42)
        local normal=shot.body.Size.X/d
        print("BOUNCE131",sparse,reduce,tailZ,squash,rebound,normal)
        if reduce then
            assert(math.abs(squash-1)<.001 and math.abs(rebound-1)<.001 and not shot.wisps,"reduced")
        else
            assert(tailZ>0 and squash<.91 and rebound>1.10 and normal<1.06,"wall deformation")
        end
        if sparse then assert(not shot.pool and not shot.wisps and #shot.wake.puffs==2,"sparse") end
        local carried=shot.body.CFrame.Position
        for j=1,7 do effects.spin(shot,cam,(18+j)/60,carried) end
        for _,a in ipairs(shot.wake.puffs) do
            assert(a.p.Transparency>.99 and (not a.glow or not a.glow.gui.Enabled),"stationary trail")
        end
        root:Destroy()
    end
    ricochet(false,false)
    ricochet(true,false)
    ricochet(false,true)
    display.reduce=false
    display.effects=2
    display.flash=1
    display.apply()
    local root=Instance.new("Folder",workspace)
    local skin=table.clone(five)
    skin.flight=require(storage.BillboardFallback)
    local fallback=effects.seed(root,.96,0,nil,nil,skin)
    fallback.fifth=skin
    fallback.spin=.1
    effects.trail(fallback,{owner=1,vx=C.shotSpeed,vy=0},1)
    assert(not fallback.flare,"editable image fallback")
    for j=1,12 do effects.spin(fallback,cam,j/60,Vector3.new(j*.4,2.53,0)) end
    assert(fallback.halo.Transparency<1 and fallback.tail.Transparency<1,"lost fallback")
    root:Destroy()
    print("PLAIN131",true)
    return "PASS V131 optics, launch, real court camera, warmup, wake, recoil, reflection, stationary, reduced, sparse and cleanup"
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
