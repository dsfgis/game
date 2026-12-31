-- Studio local test. Only this test process has a fixed rendering clock.
local test=game:GetService("StudioTestService")
local store=game.ReplicatedStorage
local probe=Instance.new("RemoteEvent",store)
probe.Name="AegisResult"
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.AegisResult.OnServerEvent:Once(function(_,msg)
    print("RENDER SERVER",msg)
    test:EndTest(msg)
end)
task.delay(46,function() test:EndTest("TIMEOUT") end)
]=]
for _,m in ipairs({store.CourtView,store.PlantEffects}) do
    m.Source=m.Source:gsub("os%.clock%(%)","(script:GetAttribute('TestNow') or os.clock())")
end
store.PlantShow.Source=store.PlantShow.Source:gsub("workspace:GetServerTimeNow%(%)","script:GetAttribute('ServerClock')")
store.CourtAudio.Source=store.CourtAudio.Source:gsub("s:Play%(%)",[=[
    if now>=100 and now<108 then print("CUE123",math.floor((now-100)*30+.5),s.Name,s.PlaybackSpeed,s.Volume) end
    s:Play()]=])
store.CourtView.Source=store.CourtView.Source:gsub("return View%s*$",[=[
function View.capture(t,observer)
    local scene=observer and spectators[99] or active
    draw(scene,t)
    if not observer then
        local cam=workspace.CurrentCamera
        if not scene.entry then scene.entry,scene.entered=cam.CFrame,t-1 end
        local test={ViewportSize=Vector2.new(1280,720)}
        cameraFrame(test)
        cam.CFrame,cam.Focus=test.CFrame,test.Focus
        scene.captureCamera=test
    else scene.shake=shakeOffset(scene,t) end
    return scene
end
return View
]=])
game.StarterPlayer.StarterPlayerScripts.DuelClient.Source=[=[
local store=game.ReplicatedStorage
local function dump(k,scene)
    local cc=scene.captureCamera
    local p=cc.Focus.Position
    local offset=cc.CFrame.Position-p
    print("CAM123",k,p.X,p.Y,p.Z,offset.Magnitude,offset.Unit.X,offset.Unit.Y,offset.Unit.Z)
    local rows={}
    local function flush()
        if #rows>0 then print("COLD123",k,table.concat(rows,";")) table.clear(rows) end
    end
    for _,obj in ipairs(scene.root:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Transparency<.99 and obj.Name~="Heading" and obj.Name~="Pointer"
            and obj.Name~="AimGuide" and obj.Name~="AimDot" and obj.Position.Y>-.09 then
            local family=obj:IsDescendantOf(scene.actors[2].root) and "Pea" or "Nut"
            local name=obj:IsA("MeshPart") and obj.Name or "Oval"
            if name=="PeaSkin" then family="Pea" end
            local profile=obj:GetAttribute("Profile")
            if profile then family,name="Turf",profile end
            local size=obj.Size
            local values={math.max(obj.Transparency,obj.LocalTransparencyModifier or 0),size.X,size.Y,size.Z,obj.CFrame:GetComponents()}
            for j,x in ipairs(values) do values[j]=string.format("%.6g",x) end
            rows[#rows+1]=family.." "..name.." "..obj.Color:ToHex().." "..table.concat(values," ")
            if #rows>=7 then flush() end
        end
    end
    flush()
end
local function run()
    local C=require(store.Combat)
    local models=require(store.PlantModels)
    local View=require(store.CourtView)
    local display=require(store.DisplaySettings)
    game:GetService("RunService"):UnbindFromRenderStep("GardenCourt")
    models.prepareCourt()
    local deadline=os.clock()+16
    while not (models.courtReady("Nut") and models.courtReady("Pea")) and os.clock()<deadline do task.wait(.08) end
    task.wait(.7)
    for pass=1,3 do
        local observer=pass==3
        display.reduce,display.effects=pass==2,pass==2 and 1 or 2
        display.apply()
        View.configure(1,0)
        local s=C.new({"Nut","Pea"},{0,math.pi})
        local a,b=table.unpack(s.balls)
        a.x,b.x,b.hp,b.nextShot=49,113,115,.92
        a.vx,a.vy,b.vx,b.vy=0,0,C.speed,0
        local packet={field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit},phase="fight",
            generation=pass,balls=s.balls,events=s.events,shots=s.shots}
        if not observer then packet.seat=pass==2 and 2 or 1 end
        local seen,peak,count,armed={},{},0,0
        local scene
        for k=0,173 do
            local now=100*pass+k/30
            store.CourtView:SetAttribute("TestNow",now)
            store.PlantEffects:SetAttribute("TestNow",now)
            store.PlantShow:SetAttribute("ServerClock",now)
            if k>0 then
                for tick=k*2-1,k*2 do
                    if tick==35 then assert(C.special(s,1,0)) end
                    if tick==106 or tick==245 then assert(C.bowl(s,1,"auto")) end
                    b.aim=math.atan2(a.y-b.y,a.x-b.x)
                    C.step(s,1/60)
                end
            end
            if not observer or k%3==0 then
                packet.time=s.time
                if s.result then
                    packet.result,packet.phase=s.result,"result"
                    packet.showAt=packet.showAt or now+.18
                end
                if observer then View.observe(packet) else View.display(packet) end
                scene=View.capture(now,observer)
                for _,e in ipairs(s.events) do
                    if e.aegis and not seen[e.id] then
                        seen[e.id],seen[e.element]=true,true
                        count+=1
                        print("BLOW123",pass,k,e.element,e.bonus,e.amount,e.lethal)
                    end
                end
                if a.aegis and k>25 and k<135 then
                    for j,id in ipairs(C.nut.elements) do
                        local o=assert(scene.actors[1].orbit[id])
                        local core=assert(o.root:FindFirstChild("Core"))
                        local dx,dz,r=C.aegisOffset(a.aegis,j,scene.actors[1].orbitTime)
                        local center=scene.actors[1].now+Vector3.new(dx*C.studsPerUnit,0,dz*C.studsPerUnit)
                        assert(math.abs(center.X-core.Position.X)<.04 and math.abs(center.Z-core.Position.Z)<.04,"orbit position")
                        assert(math.abs(core.Size.X-r*C.studsPerUnit*2)<.002,"orbit radius")
                        armed+=1
                    end
                end
                if observer then assert(not scene.root:FindFirstChildWhichIsA("Sound",true),"audible spectator") end
                if pass==1 then dump(k,scene) end
            end
            if k%9==0 then task.wait() end
        end
        print("PASS123",pass,count,armed)
        assert(armed>90 and count==3 and seen.thunder and seen.ice and seen.flame and s.result==1)
        if not observer then View.display({phase="garden"}) assert(not scene.root.Parent) end
    end
    return "PASS Nut trajectory and size, full and reduced FX, silent observer, three real element hits, cleanup"
end
local ok,msg=pcall(run)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("GuardShot",msg)
store.AegisResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("V123 RESULT",result)
if result==nil then task.wait(49) end
print("DONE")
