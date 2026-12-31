-- Capture the original V152 staged finisher at the V153 checkpoints.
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
task.delay(100,function() test:EndTest("TIMEOUT") end)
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
store.GardenFX.Source=store.GardenFX.Source:gsub("return G%s*$","function G.probe(name) return templates[name] end\nreturn G")
game.StarterPlayer.StarterPlayerScripts.DuelClient.Source=[=[
local storage=game.ReplicatedStorage
local function run()
    local C=require(storage.Combat)
    local models=require(storage.PlantModels)
    local View=require(storage.CourtView)
    local service=game:GetService("RunService")
    service:UnbindFromRenderStep("GardenCourt")
    local cast=require(storage.GardenCast)
    local fx=require(storage.GardenFX)
    local hud=require(storage.DuelHud)
    local display=require(storage.DisplaySettings)
    local timing=require(storage.ShowTiming)
    local audio=require(storage.CourtAudio)
    audio.play=function() end
    local clock=101
    local function stamp()
        storage.CourtView:SetAttribute("TestNow",clock)
        storage.PlantEffects:SetAttribute("TestNow",clock)
    end
    local function render(s,observer)
        stamp()
        if observer then View.observe(s) else View.display(s) end
        return View.capture(clock,observer)
    end
    models.prepareCourt()
    fx.prepare("AzureTorch")
    local timeout=os.clock()+39
    local samples={}
    repeat task.wait(.12) until cast.ready("Torch") or os.clock()>timeout
    for _,id in ipairs({"Torch","AzureTorch"}) do fx.prepare(id) end
    for _,name in ipairs({"BreathStream","SerpentBlaze","AzureRibbon","AzureSerpentRim","AzureSerpentWave","AzureSerpentBasin","AzureSerpentFault","AzureSerpentPearl"}) do
        repeat task.wait(.1) until fx.probe(name) or os.clock()>timeout
        assert(fx.probe(name),"missing template "..name)
    end
    local ready,baked=cast.ready("Torch")
    assert(ready and baked,"no rig")
    local function dump(frame,scene,tag)
        for _,q in ipairs(scene.seeds.curves or {}) do
            if not q.visible then continue end
            local row={}
            for j=0,q.n do
                local knot=q[j].knot
                local p=knot.WorldPosition
                local normal=knot.WorldAxis*q[j].handle
                local rec=q[math.max(j,1)]
                local line,wire=rec.line,rec.wire
                row[#row+1]=string.format("%.5f %.5f %.5f %.5f %.5f %.5f %.5f %.5f %.5f %.5f",p.X,p.Y,p.Z,normal.X,normal.Y,normal.Z,
                    j==0 and line.Width0 or line.Width1,j==0 and wire.Width0 or wire.Width1,line.Transparency.Keypoints[1].Value,wire.Transparency.Keypoints[1].Value)
            end
            print("FLOW153",frame,table.concat(row,";"))
        end
        local rows={}
        local function flush()
            print(tag or "FIRE153",frame,table.concat(rows,";"))
            table.clear(rows)
        end
        for _,p in ipairs(scene.root:GetDescendants()) do
            if p:IsA("BasePart") and p.Transparency<.99 and p.Name~="Heading" and p.Name~="Pointer"
                and p.Name~="AimGuide" and p.Name~="AimDot" and p.Position.Y>-.08 then
                local family=p:IsDescendantOf(scene.actors[2].root) and scene.actors[2].kind or "Torch"
                local name=p:IsA("MeshPart") and p.Name or "Oval"
                local profile=p:GetAttribute("Profile")
                if profile then family,name="Turf",profile end
                if family=="Torch" and p:IsA("MeshPart") then
                    name=p:GetAttribute("StormShape") or p:GetAttribute("CourtFinish") or name
                    if name:match("^RindShard") then name="Shard" end
                    if name=="Spring" then name="Coil" end
                end
                local size=p.Size
                local values={math.max(p.Transparency,p.LocalTransparencyModifier or 0),size.X,size.Y,size.Z,p.CFrame:GetComponents()}
                for k,x in ipairs(values) do values[k]=string.format("%.6g",x) end
                rows[#rows+1]=family.." "..name.." "..p.Color:ToHex().." "..table.concat(values," ")
                if #rows>=7 then flush() end
            end
        end
        if #rows>0 then flush() end
    end


    local function sample(frame,scene)
        if samples[frame] then return end
        samples[frame]=true
        dump(frame,scene)
    end
    local function shown(pool,name)
        return pool.meshes[name] and pool.meshes[name].n or 0
    end
    local function new(plants,gen)
        local s=C.new(plants,{0,math.pi})
        s.field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit}
        s.phase,s.generation,s.seat="fight",gen,1
        s.looks={{tier=5,skin=1,effects=true},{tier=1,skin=1,effects=true}}
        return s
    end
    do
        local s=new({"Torch","Pea"},13)
        s.phase,s.result,s.showAt="result",1,workspace:GetServerTimeNow()
        s.balls[1].hp,s.balls[2].hp=38,0
        local scene=render(s)
        assert(scene.show and scene.show.kind=="Torch","missing victory")
        for j=1,70 do
            clock+=1/30
            stamp()
            scene.show.at=workspace:GetServerTimeNow()-j/30
            View.capture(clock,false)
            if j==40 or j==56 or j==60 or j==64 or j==68 then
                sample(3000+j,scene)
                local head=shown(scene.seeds,"AzureSunDrake")
                print("SHOW153",j,head,scene.show.t)
                assert(head==(j<65 and 1 or 0),"staged dragon exit")
            end
        end
        View.display({phase="garden"})
    end
    return "PASS original finish poses"
end
local ok,msg=xpcall(run,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(39) end
print("DONE")
