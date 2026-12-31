-- Studio in-memory test only. The saved places are untouched.
local test=game:GetService("StudioTestService")
local event=Instance.new("RemoteEvent")
event.Name="CastReport"
event.Parent=game.ReplicatedStorage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.CastReport.OnServerEvent:Once(function(_,report)
    print("CAST SERVER",report)
    test:EndTest(report)
end)
task.delay(65,function() test:EndTest("TIMEOUT") end)

]=]

local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
-- Only the in-memory playback drives View.display during the synthetic
-- sequences. A late network picker snapshot must not tear down that stage.
local isolated,n=client.Source:gsub("local function redraw%(v%)", [[
local castPreviewActive=false
local function redraw(v)
    if castPreviewActive then return end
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
    local signature={Torch="DragonFin",Husk="CutShell"}
    local cast=require(Storage.GardenCast)
    for id,part in pairs(signature) do
        waitFor(function()return cast.ready(id) end,"mesh build "..id)
        local _,ok=cast.ready(id)
        assert(ok,"mesh unavailable "..id)
        local preview=root.GardenDeck["Seed_"..id]["View_"..id][id]
        assert(preview:GetAttribute("Sculpted") and preview[part]:IsA("MeshPart"),"picker "..id)
        local eye=preview:FindFirstChild("PitcherEyes") or preview:FindFirstChild("SparringEyes") or preview:FindFirstChild("DragonEye")
            or preview:FindFirstChild("PetalEyes") or preview:FindFirstChild("CoconutEyes") or preview:FindFirstChild("GlacierEyes") or preview:FindFirstChild("SporeEyes")
        assert(eye and eye.Transparency==0)
        cast.pose(preview,CFrame.new(),0)
        local open=eye.Size.Y
        local h=({Puff=1.04,Husk=1.53,Frost=2.32,Boxer=1.48,Loop=1.48,Torch=2.35,Corn=1.38,Leaf=1.14})[id]
        cast.pose(preview,CFrame.new(),3.75-h)
        assert(eye.Size.Y<open*.18 and eye.Transparency==0,"blink "..id)
        cast.pose(preview,CFrame.new(),0)
        assert(math.abs(open-eye.Size.Y)<.0005,"recover "..id)
        -- Check both profiles in the court. A corrective turn must leave the true pivot intact.
        local actor={snapshot={},light={},footprint={}}
        for _,yaw in ipairs({0,math.pi}) do
            actor.facing=yaw
            local rootFrame=CFrame.new(0,0,0)*CFrame.Angles(0,-yaw,0)
            cast.pose(preview,rootFrame,0,actor)
            assert(preview.PrimaryPart.CFrame:FuzzyEq(rootFrame,.0001),"root drift "..id)
            local face=eye.CFrame.RightVector
            assert(face.Z>0 and face:Dot(rootFrame.RightVector)>.53,"face away "..id)
            actor.fire=-.071
            cast.pose(preview,rootFrame,0,actor)
            assert(eye.CFrame.RightVector.Z<face.Z+.05,"strike "..id)
            actor.fire=nil
        end
        cast.pose(preview,CFrame.new(),0)
    end
    castPreviewActive=true
    local generation=state.generation+100
    local field=state.field
    local function render(v)
        v.field,v.seat,v.generation=field,1,generation
        View.display(v)
        Run.RenderStepped:Wait()
    end
    local total=0
    for _,id in ipairs(Rules.order) do
        if signature[id] then
            generation+=1
            local kinds={id,"Pea"}
            local t=workspace:GetServerTimeNow()
            render({phase="intro",choices=kinds,showAt=t-.613})
            local scene=workspace["DuelCourt_"..field.id]
            local model=scene.Seat1[id]
            assert(model:GetAttribute("Sculpted") and model:FindFirstChild(signature[id]) and model[signature[id]]:IsA("MeshPart"),"model feature "..id)
            local size=model:GetExtentsSize()
            assert(size.X>1 and size.Y>1 and size.Z>1 and size.Magnitude<11,"dimensions "..id.." "..tostring(size))
            for _,p in ipairs(model:GetChildren()) do
                if p:IsA("BasePart") then
                    assert(p.Anchored and not p.CanCollide and not p.CanQuery)
                    if p~=model.PrimaryPart then
                        assert(p:IsA("MeshPart") and p:GetAttribute("BakedSurface"),"editable data retained "..p.Name)
                    end
                    total+=1
                end
            end
            render({phase="launch",choices=kinds})
            local b=Rules.new(kinds,{0,math.pi})
            local a,z=b.balls[1],b.balls[2]
            a.vx,a.vy,z.vx,z.vy=0,0,0,0
            a.x,z.x,a.nextShot,z.nextShot=68,id=="Boxer" and 94 or 125,.05,math.huge
            if id=="Torch" then a.heat=80 elseif id=="Corn" or id=="Frost" then a.series=3 elseif id=="Leaf" then a.series=2 end
            local seen=false
            for frame=1,47 do
                Rules.step(b,1/60) Rules.step(b,1/60)
                render({phase="fight",balls=b.balls,buds=b.buds,ice=b.ice,shots={},events=b.events,time=b.time})
                if #scene.GardenSkills:GetChildren()>0 then seen=true end
                assert(#scene.GardenSkills:GetChildren()<=222)
            end
            assert(seen and z.hp<300,"skill missing "..id)
            z.hp=0
            local start=workspace:GetServerTimeNow()
            for _,x in ipairs({.2,.71,1,Timing.impact[id]+.03,Timing.duration[id]-.12,Timing.duration[id]+.13}) do
                render({phase="result",result=1,showAt=start-x,balls=b.balls,buds={},ice={},shots={},events={},time=b.time})
            end
            assert(audio.source("bud"..id)=="本地" and audio.source("pop"..id)=="本地","cue "..id)
            print("PLANT",id,model:GetExtentsSize(),#model:GetChildren())
        end
    end
    waitFor(function()return plants.courtReady("Double") and plants.worn("leaf") and plants.worn(4) end,"old meshes")
    castPreviewActive=false
    emit("leave")
    waitFor(function()return state.phase=="garden" end,"leave")
    return "PASS 2 active sculpted rigs, card swaps, blinks, "..total.." parts, 4 local cast sounds, hit, bounded particles, intro and finish"
end
local ok,report=pcall(runCheck)
report=ok and report or "CLIENT ERROR "..tostring(report)
print("CastCheck",report)
Storage.CastReport:FireServer(report)
]=]
local result=test:ExecutePlayModeAsync({audio=true})
print("CAST RESULT",result)
if result==nil then task.wait(67) end
print("DONE")
