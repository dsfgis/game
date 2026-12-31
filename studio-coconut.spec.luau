-- Studio in-memory test only. The saved places are untouched.
local test=game:GetService("StudioTestService")
local event=Instance.new("RemoteEvent")
event.Name="CoconutReport"
event.Parent=game.ReplicatedStorage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.CoconutReport.OnServerEvent:Once(function(_,report)
    print("COCONUT SERVER",report)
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
                local which=p.strength>.4 and "Impact" or "Release"
                local peak=which.."Peak"
                script:SetAttribute(peak, math.max(script:GetAttribute(peak) or 0,Vector2.new(x-wx-sx,z-wz-sz).Magnitude*Effects.feedback.camera))
                script:SetAttribute(which,p.strength)
            end
            if active.crushPulse and wx~=0 then
                script:SetAttribute("Crush",active.crushPulse.strength)
                local wall=Vector2.new(wx,wz).Magnitude*Effects.feedback.camera
                script:SetAttribute("WallPeak",math.max(script:GetAttribute("WallPeak") or 0,wall))
                if p and p.strength==.52 then script:SetAttribute("Overlap",true) end
            end
            if active.shardPulse and sx~=0 then
                script:SetAttribute("ShardPeak",math.max(script:GetAttribute("ShardPeak") or 0,math.abs(sx)*Effects.feedback.camera))
            end
            assert(active.shake.Magnitude<=.521*Effects.feedback.camera,"unbounded shake")
]=])
assert(count==1)
viewModule.Source=observed
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[=[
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
    waitFor(function() return cast.ready("Husk") and audio.source("budHusk")=="本地" and audio.source("popHusk")=="本地" end,"audio and templates")
    local model=plants.clone("Husk",true)
    assert(model:GetAttribute("Sculpted") and model.PalmSkirt:IsA("MeshPart"))
    local actor={snapshot={},sim=2,footprint={},light={}}
    local origin=CFrame.new(4,2,5)
    local function pose(t)
        cast.pose(model,origin,t,actor)
        assert(model.PrimaryPart.CFrame:FuzzyEq(origin,.0001),"pivot moved")
    end
    pose(3)
    local baseline=model.CoconutWheel.Position.Y
    local ready=model.CutShell.CFrame.RightVector.Y
    local white=model.CoconutEyes.Size.Y
    assert(model.Ember.Transparency==0 and ready>.28)
    actor.snapshot.wind=2.02
    pose(3.1)
    assert(model.CutShell.CFrame.RightVector.Y<ready and model.CoconutEyes.Size.Y<white*.28,"brace")
    actor.fire=4
    actor.snapshot={nextShot=4.45}
    pose(4)
    assert(model.CoconutEyes.Size.Y<white*.16 and model.Ember.Transparency==1,"first frame")
    pose(4.14)
    local jump=model.CoconutWheel.Position.Y-baseline
    assert(jump>.39 and model.CoconutWheel.Position.X<3.19 and model.Ember.Transparency==1,"recoil")
    assert(model.CoconutEyes.Size.Y<white*.18,"squint")
    pose(4.348)
    assert(model.CutShell.CFrame.RightVector.Y<-.09 and model.CoconutEyes.Size.Y<white*.16,"uninterrupted recovery")
    pose(5.3)
    assert(math.abs(model.CoconutWheel.Position.Y-baseline)<.022 and model.CutShell.Color.R<.74 and model.CutShell.CFrame.RightVector.Y<0.09,"cooldown")
    actor.sim=4.10
    pose(6.1)
    assert(model.BraidedFuse.Transparency==0 and model.Ember.Transparency==1 and model.CoconutEyes.Size.Y>white*.9,"wick before spark")
    actor.sim=4.46
    pose(6.5)
    assert(model.CutShell.Color.R>.97 and model.Ember.Transparency==0 and model.CoconutEyes.Size.Y>white*.96,"rearmed")
    model:Destroy()
    local generation=state.generation+100
    local field=state.field
    local function render(v)
        v.field,v.seat,v.generation=field,1,generation
        View.display(v)
        Run.RenderStepped:Wait()
    end
    local kinds={"Husk","Pea"}
    render({phase="intro",choices=kinds,showAt=workspace:GetServerTimeNow()-.51})
    local scene=workspace["DuelCourt_"..field.id]
    -- Entrance at t=.90 deliberately previews the plant voice. Count only
    -- after switching to launch and allowing that presentation to finish.
    task.wait(.69)
    render({phase="launch",choices=kinds})
    local shotCount,popCount,wallCount,seen=0,0,0,{}
    local shotVolume,popVolume=0,0
    local heard={}
    local connection=scene.DescendantAdded:Connect(function(p)
        if p:IsA("Sound") then heard[p.Name]=(heard[p.Name] or 0)+1 end
        if p.Name=="Cue_budHusk" then shotCount+=1 shotVolume=p.Volume end
        if p.Name=="Cue_popHusk" then popCount+=1 popVolume=p.Volume end
        if p.Name=="Cue_clash" then wallCount+=1 end
    end)
    local b=Rules.new(kinds,{0,math.pi})
    local a,z=b.balls[1],b.balls[2]
    -- Keep this straight lane clear of the returning chips so both damage
    -- sources can be checked independently of the network hazard test.
    a.x,z.x,a.nextShot,z.nextShot=35,159,.05,math.huge
    a.y,z.y,a.vx,a.vy,z.vx,z.vy=80,80,0,0,0,0
    local full=z.hp
    local direct,crush,oldest=0,0,0
    for frame=1,100 do
        Rules.step(b,1/60) Rules.step(b,1/60)
        if a.firedAt then a.nextShot=math.huge end
        for _,e in ipairs(b.events) do
            if e.id>oldest and e.kind=="hit" and e.seat==2 then
                if e.fx=="Husk" and e.direct then direct+=e.amount end
                if e.fx=="Crush" then crush+=e.amount end
            end
        end
        oldest=b.eventId
        render({phase="fight",balls=b.balls,buds=b.buds,rindWire=b.rindWire,ice=b.ice,shots={},events=b.events,time=b.time})
        for _,p in ipairs(scene.GardenSkills:GetChildren()) do
            if p:IsA("BasePart") and p.Transparency<.995 then
                seen[p.Name]=(seen[p.Name] or 0)+1
                assert(p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch)
                if p.Name=="SunShell" or p.Name=="RindChip" or p.Name=="Pressure" then
                    assert(p:IsA("MeshPart") and p:GetAttribute("BakedSurface"),"mesh fallback "..p.Name)
                end
            end
        end
    end
    connection:Disconnect()
    print("COCONUT CUES",shotCount,popCount,"DAMAGE",full-z.hp,"WHEEL HOP",jump)
    for _,k in ipairs({"SunShell","WickLight","Pressure","BurstStar","RindChip","Mist","Pith","SlipCurl",
        "CoconutMilk","WallDust","WallFleck","TurfKick","RindEcho","RindTip","RindFleck","PinDust","RushLeaf"}) do
        print("SAMPLE",k,seen[k])
        assert(seen[k] and seen[k]>0,"unseen "..k)
    end
    local cv=Storage.CourtView
    print("MIX",shotVolume,popVolume,"SHAKE",cv:GetAttribute("Release"),cv:GetAttribute("Impact"),cv:GetAttribute("ReleasePeak"),cv:GetAttribute("ImpactPeak"))
    assert(math.abs(shotVolume-1.3024)<.001 and math.abs(popVolume-1.4256)<.001,"cue gains")
    assert(cv:GetAttribute("Release")==.182 and cv:GetAttribute("Impact")==.52,"shake gains")
    assert(cv:GetAttribute("ReleasePeak")>.01 and cv:GetAttribute("ImpactPeak")>.01,"actual camera")
    assert(direct==60 and crush==10 and full-z.hp==70,"60 direct plus 10 wall damage")
    print("WALL CONTACT",z.x,direct,crush,wallCount,cv:GetAttribute("WallPeak"),cv:GetAttribute("Overlap"))
    assert(z.x==Rules.width-Rules.radius and not z.wallRush,"wall motion")
    assert(cv:GetAttribute("Crush")==.39 and cv:GetAttribute("WallPeak")>.01 and wallCount==1,"wall feedback")
    assert(cv:GetAttribute("Overlap"),"lost second kick near the wall")
    for _,id in ipairs({"roll","melonLift","crack","melonPop","wallNut"}) do
        assert(heard["Cue_"..id],"missing layer "..id)
    end
    assert(shotCount==1 and popCount==1,"duplicate or absent cue")
    task.wait(.57)
    local pinned=0
    for _,p in ipairs(scene.GardenSkills:GetChildren()) do
        if p.Name=="RindChip" then
            assert(p.Transparency<.1)
            pinned+=1
        elseif p:IsA("BasePart") and p.Name~="RindMark" then assert(p.Transparency==1,"stale "..p.Name) end
    end
    assert(pinned==5,"expired wall chips")
    render({phase="fight",balls=b.balls,buds={},ice={},shots={},events={},time=b.time,rindWire=""})
    assert(not scene.GardenSkills:FindFirstChild("RindChip") and not scene.GardenSkills:FindFirstChild("RindMark"),"stale wall chips")
    -- Replay two hits from different legs in one snapshot. The floating caption
    -- accumulates confirmed amounts without changing either HP transaction.
    local pair={}
    for j=1,2 do
        pair[j]={kind="hit",id=b.eventId+j,t=b.time+.033,seat=2,x=z.x,y=z.y,nx=1,ny=0,
            fx="Shard",amount=8,banks=j-1,pinned=false,force=8/34}
    end
    z.hp-=16
    render({phase="fight",balls=b.balls,buds={},ice={},shots={},events=pair,time=b.time+.033,rindWire=""})
    Run.RenderStepped:Wait()
    Run.RenderStepped:Wait()
    local labels=0
    for _,p in ipairs(scene:GetDescendants()) do
        if p.Name=="ShardDamage" and p.Parent.Enabled then
            assert(p.Text=="碎片 ×2  −16","wrong total "..p.Text)
            labels+=1
        end
    end
    assert(labels==1 and (cv:GetAttribute("ShardPeak") or 0)>.005,"combined shard feedback")
    print("SHARD DISPLAY PASS",labels,cv:GetAttribute("ShardPeak"))
    emit("leave")
    waitFor(function()return state.phase=="garden" end,"leave")
    return "PASS recovery, camera overlap, layered cues, 60 direct + 10 wall, shards, pin, cleanup and merged hits"
end
local ok,report=pcall(runCheck)
report=ok and report or "CLIENT ERROR "..tostring(report)
print("CoconutCheck",report)
Storage.CoconutReport:FireServer(report)
]=]
local result=test:ExecutePlayModeAsync({audio=true})
print("COCONUT RESULT",result)
if result==nil then task.wait(67) end
print("DONE")
