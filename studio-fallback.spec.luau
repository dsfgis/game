-- Studio in-memory test only. The saved places are untouched.
local test=game:GetService("StudioTestService")
local event=Instance.new("RemoteEvent")
event.Name="FallbackReport"
event.Parent=game.ReplicatedStorage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.FallbackReport.OnServerEvent:Once(function(_,report)
    print("FALLBACK SERVER",report)
    test:EndTest(report)
end)
task.delay(65,function() test:EndTest("TIMEOUT") end)

]=]
local m=game.ReplicatedStorage.PlantModels
local patched,n=m.Source:gsub("local status,content=assets:CreateDataModelContentAsync%([^\n]+", "local status,content=nil,nil")
assert(n==1)
m.Source=patched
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
    local cast=require(Storage.GardenCast)
    local features={Torch="DragonFin",Husk="CutShell"}
    for id,feature in pairs(features) do
        waitFor(function()return cast.ready(id) end,id)
        local _,ok=cast.ready(id)
        assert(not ok,id.." unexpected bake")
        local model=plants.clone(id,true)
        assert(model.PrimaryPart and not model:GetAttribute("Sculpted"))
        local part=assert(model:FindFirstChild(feature))
        local first=part.Position
        cast.pose(model,CFrame.new(12,3,2),3.51)
        assert((part.Position-first).Magnitude>9 and part.Transparency<1)
        model:Destroy()
        assert(root.GardenDeck:FindFirstChild("Seed_"..id))
    end
    -- A device with no mesh budget must still see the shape of the finisher.
    local fx=require(Storage.GardenFX)
    local F=CFrame.new
    local stage={root=Instance.new("Folder"),seat=1,actors={{torchHead=F(0,2.35,0),torchFins=F(0,2.35,0)}},
        show={a=Vector3.zero,b=Vector3.new(9.9,0,0),kind="Torch",winner=1,yaw=0,dragonImpact=1.98}}
    fx.sync(stage,{choices={"Torch","Husk"}})
    task.wait(.14)
    for _,sample in ipairs({{1.236,"SunDrake"},{2.031,"FireCrown"},{2.742,"WarmAsh"},{3.24}}) do
        stage.show.t=sample[1]
        fx.draw(stage,os.clock(),true)
        local visible={}
        for _,p in ipairs(stage.seeds.root:GetChildren()) do
            if p.Transparency<1 then
                assert(p:IsA("Part") and p.Anchored and not p.CanCollide and not p.CanQuery)
                visible[p.Name]=true
            end
        end
        if sample[2] then assert(visible[sample[2]],sample[2]) else assert(not next(visible),"stale fallback") end
        if sample[2]=="SunDrake" then assert(visible.DrakeJaw and visible.SolarWingR and visible.SolarWingL and visible.DrakeScale) end
    end
    print("BASIC DRAGON PASS")
    -- A newly observing client can reconstruct both sets of pinned hazards
    -- from one packet, even with no editable meshes or spare effect slots.
    stage.actors[2]={}
    stage.field=state.field
    stage.received=os.clock()
    local s=Rules.new({"Husk","Husk"},{0,math.pi})
    for i,b in ipairs(s.balls) do
        b.vx,b.vy=0,0
        s.buds[i]={id=i,owner=i,x=i==1 and Rules.width or 0,y=80,
            nx=i==1 and 1 or -1,ny=0,speed=235,born=0,k="Husk"}
    end
    Rules.step(s,1/60)
    stage.seat=nil
    fx.sync(stage,{balls=s.balls,ice={},time=4,rindWire=s.rindWire})
    fx.draw(stage,os.clock(),false)
    local counts={0,0}
    for _,item in pairs(stage.seeds.rinds) do
        local p=item.path
        assert(item.fixed and item.shell:IsA("WedgePart") and not item.shell.CanCollide)
        assert(math.abs(item.shell.Size.Z-2*Rules.rind.radius*stage.field.scale)<.001,"wedge length")
        assert(item.band.Shape==Enum.PartType.Cylinder and math.abs(item.band.Size.Z-.61)<.01,"band geometry")
        assert(item.band.Color==(p.owner==1 and Color3.fromRGB(74,221,204) or Color3.fromRGB(255,108,61)))
        counts[p.owner]+=1
    end
    assert(counts[1]==5 and counts[2]==5 and #stage.seeds.moving==0)
    fx.sync(stage,{balls=s.balls,time=4,rindWire=s.rindWire,result=1})
    assert(not stage.seeds.root:FindFirstChild("RindMark") and not stage.seeds.root:FindFirstChild("RindChip"))
    print("FALLBACK CHIPS PASS",counts[1],counts[2])
    stage.root:Destroy()
    emit("team",{quick=true,player="Husk",bot="Torch",level=2})
    waitFor(function()return state.phase=="launch" end,"launch")
    emit("launch",0)
    -- Wait through the full coconut cycle, including its .35 second wind-up.
    waitFor(function()return state.phase=="fight" and state.time>Rules.plants.Husk.interval+.8 end,"fallback attack")
    assert(state.balls[1].series>=1 and state.balls[2].series>=1)
    emit("leave")
    waitFor(function()return state.phase=="garden" end,"cleanup")
    return "PASS two active fallback plants, poses, Husk versus Torch and cleanup"
end
local ok,report=pcall(runCheck)
report=ok and report or "CLIENT ERROR "..tostring(report)
print("FallbackCheck",report)
Storage.FallbackReport:FireServer(report)
]=]
local result=test:ExecutePlayModeAsync({audio=true})
print("FALLBACK RESULT",result)
if result==nil then task.wait(67) end
print("DONE")
