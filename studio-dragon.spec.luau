-- Studio in-memory test only. The saved places are untouched.
local test=game:GetService("StudioTestService")
local event=Instance.new("RemoteEvent")
event.Name="DragonReport"
event.Parent=game.ReplicatedStorage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.DragonReport.OnServerEvent:Once(function(_,report)
    print("DRAGON SERVER",report)
    test:EndTest(report)
end)
task.delay(65,function() test:EndTest("TIMEOUT") end)

]=]

-- Observe the live camera after user settings have been applied, without
-- replacing its physical displacement in the local test.
local viewModule=game.ReplicatedStorage.CourtView
local observed,count=viewModule.Source:gsub("center=center%+active.shake",[=[
            center=center+active.shake
            local p=active.punch
            if p and p.wave then
                local which=p.strength>.4 and "Impact" or p.strength>.30 and "Blast"
                    or p.strength==.137 and "Lift" or p.strength<.211 and "Breath" or "Release"
                local peak=which.."Peak"
                if which=="Blast" then script:SetAttribute("BlastAt",p.at) end
                script:SetAttribute(peak, math.max(script:GetAttribute(peak) or 0,active.shake.Magnitude))
                script:SetAttribute(which,p.strength)
            end
]=])
assert(count==1)
viewModule.Source=observed
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
local isolated,n=client.Source:gsub("local function redraw%(v%)", [[
local dragonTest=false
local function redraw(v)
    if dragonTest then return end
]])
assert(n==1)
client.Source=isolated.."\n"..[=[
local function runCheck()
    local function waitFor(ok,label)
        local start=os.clock()
        repeat
            Run.RenderStepped:Wait()
            if ok() then return end
        until os.clock()-start>10
        error(label.." "..tostring(state.phase))
    end
    waitFor(function() return state.phase=="choose" end,"practice shortcut")
    assert(state.practice and state.seat==1)
    local audio=require(Storage.CourtAudio)
    local cast=require(Storage.GardenCast)
    local plants=require(Storage.PlantModels)
    local expected={budTorch=5,popTorch=5,riseTorch=1,diveTorch=1,roarTorch=2}
    for id in pairs(expected) do
        waitFor(function() return audio.source(id)=="本地" end,id)
    end
    waitFor(function() return cast.ready("Torch") end,"plant not ready")
    local model=plants.clone("Torch",true)
    assert(model:GetAttribute("Sculpted") and model.Mandible:IsA("MeshPart"))
    local actor={snapshot={attack="Flare",heat=0},sim=2,footprint={},light={}}
    cast.pose(model,CFrame.new(),1,actor,false)
    local closed=model.Mandible.CFrame.RightVector.Y
    local coldFin,coldEye,coldHorn=model.FlaringFrill.Color,model.DragonEye.Color,model.GildedHorns.Color
    actor.snapshot.heat=40
    cast.pose(model,CFrame.new(),1,actor,false)
    assert(model.FlaringFrill.Color~=coldFin and model.GildedHorns.Color==coldHorn)
    actor.snapshot.heat=60
    cast.pose(model,CFrame.new(),1,actor,false)
    assert(model.GildedHorns.Color~=coldHorn and model.DragonEye.Color~=coldEye and model.Breath.Transparency==1)
    actor.snapshot.heat=80
    cast.pose(model,CFrame.new(),1,actor,false)
    assert(model.Breath.Transparency==0)
    actor.snapshot.heat=0
    actor.fire=1
    cast.pose(model,CFrame.new(),1.1,actor,false)
    local opened=model.Mandible.CFrame.RightVector.Y
    assert(opened<closed-.3 and model.Breath.Transparency==0,"jaw")
    actor.snapshot.pending,actor.snapshot.wind,actor.snapshot.heat="Wyrm",2.43,100
    cast.pose(model,CFrame.new(),2.5,actor,false)
    assert(model.DragonFin.CFrame.RightVector.Y>.34,"summon")
    model:Destroy()
    dragonTest=true
    local generation=state.generation+100
    local field=state.field
    local function render(v)
        v.field,v.seat,v.generation=field,1,generation
        View.display(v)
        Run.RenderStepped:Wait()
    end
    local kinds={"Torch","Pea"}
    render({phase="intro",choices=kinds,showAt=workspace:GetServerTimeNow()-.51})
    local scene=workspace["DuelCourt_"..field.id]
    -- Entrance at t=.90 deliberately previews the plant voice. Count only
    -- after switching to launch and allowing that presentation to finish.
    task.wait(.69)
    render({phase="launch",choices=kinds})
    local counts,seen={},{}
    local peak,upper,lower=0,-1e9,1e9
    local connection=scene.DescendantAdded:Connect(function(p)
        local id=p.Name:match("^Cue_(%w+Torch)$")
        if id then counts[id]=(counts[id] or 0)+1 end
    end)
    local s=Rules.new(kinds,{0,math.pi})
    local a,z=s.balls[1],s.balls[2]
    assert(a.vx==56 and a.vy==0 and Rules.dragon.reach==96 and Rules.plants.Torch.damage==14
        and Rules.plants.Torch.interval==.86 and Rules.dragon.speed==160,"Torch stats")
    a.x,z.x,a.nextShot,z.nextShot=54,150,.12,math.huge
    a.y,z.y,a.vx,a.vy,z.vx,z.vy=80,80,0,0,0,0
    local hits={Flare=0,Ember=0,Wyrm=0,Scorch=0}
    local power={Flare=14,Ember=3,Wyrm=110,Scorch=3}
    local counted={}
    for frame=1,301 do
        Rules.step(s,1/60) Rules.step(s,1/60)
        for _,e in ipairs(s.events) do
            if e.kind=="hit" and power[e.fx] and not counted[e.id] then
                assert(e.amount==power[e.fx],"wrong "..e.fx.." damage")
                hits[e.fx]+=1
                counted[e.id]=true
            end
        end
        if a.series==5 and not a.manual then Rules.fireControl(s,1,"manual") end
        render({phase="fight",balls=s.balls,buds=s.buds,ice=s.ice,fireTrails=s.fireTrails,shots={},events=s.events,time=s.time})
        local used=0
        for _,p in ipairs(scene.GardenSkills:GetChildren()) do
            if p:IsA("BasePart") and p.Transparency<.995 then
                used+=1
                seen[p.Name]=(seen[p.Name] or 0)+1
                assert(p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch)
                assert(p:IsA("MeshPart") and p:GetAttribute("BakedSurface"),"mesh fallback "..p.Name)
                if p.Name=="SolarWingR" and a.pending then
                    upper=math.max(upper,p.CFrame.UpVector.Z)
                    lower=math.min(lower,p.CFrame.UpVector.Z)
                end
            end
        end
        peak=math.max(peak,used)
    end
    connection:Disconnect()
    print("DRAGON STATE",z.hp,a.heat,a.series,peak,"JAW",closed,opened,"FLAP",lower,upper)
    for name,n in pairs(expected) do
        print("DRAGON SOUND",name,counts[name])
        assert(counts[name]==n,"wrong cue count "..name)
    end
    for _,k in ipairs({"SunDrake","SolarWingL","SolarWingR","GoldTongue","SolarCrest","FireMote","BreathStream","DrakeJaw","DrakeScale","FireCrown","CinderLeaf","WarmAsh","FlameHeart","FlameCurl","DrakeClawL","DrakeClawR","ScorchBed","ScorchCoal","DrakeSmoke"}) do
        print("DRAGON MESH",k,seen[k])
        assert(seen[k] and seen[k]>0,"unseen "..k)
    end
    assert(upper-lower>.75 and peak<222,"wing strokes or pool")
    assert(hits.Flare==5 and hits.Ember==6 and hits.Wyrm==1 and hits.Scorch==4,"hit counts")
    assert(a.heat==0 and z.hp==90 and not z.burn and not a.wind and #s.buds==0 and not s.fireTrails,"wrong total")
    local cv=Storage.CourtView
    print("DRAGON SHAKE",cv:GetAttribute("Release"),cv:GetAttribute("Impact"),cv:GetAttribute("ReleasePeak"),cv:GetAttribute("ImpactPeak"))
    assert(cv:GetAttribute("Release")==.217 and cv:GetAttribute("Impact")==.489,"camera")
    assert(cv:GetAttribute("ReleasePeak")>.002 and cv:GetAttribute("ImpactPeak")>.002,"no live shake")
    assert((cv:GetAttribute("BreathPeak") or 0)>.003,"missing breath impact")
    assert((cv:GetAttribute("BlastPeak") or 0)>.003,"missing wall explosion")
    -- Two simulation frames are fed per render. The wall mark is a client
    -- effect with a real-time lifetime of 3.5 s from the explosion.
    local blastAt=assert(cv:GetAttribute("BlastAt"))
    task.wait(math.max(.53,blastAt+Rules.dragon.ash+.12-os.clock()))
    print("DRAGON CLEAR",os.clock()-blastAt)
    for _,p in ipairs(scene.GardenSkills:GetChildren()) do
        if p:IsA("BasePart") then assert(p.Transparency==1,"stale "..p.Name) end
    end
    dragonTest=false
    emit("leave")
    waitFor(function()return state.phase=="garden" end,"leave")
    return "PASS five 14-point waves, speed 160, 6 burn ticks, 110 direct, 4 trail ticks, 19 meshes, wall, shake, cleanup"
end
local ok,report=pcall(runCheck)
report=ok and report or "CLIENT ERROR "..tostring(report)
print("DragonCheck",report)
Storage.DragonReport:FireServer(report)
]=]
local result=test:ExecutePlayModeAsync({audio=true})
print("DRAGON RESULT",result)
if result==nil then task.wait(67) end
print("DONE")
