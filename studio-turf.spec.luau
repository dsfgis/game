-- Runs only in an unsaved local play test.
local service=game:GetService("StudioTestService")
local evt=Instance.new("RemoteEvent",game.ReplicatedStorage)
evt.Name="TurfReport"
local report=Instance.new("Script")
report.Source=[=[
local t=game:GetService("StudioTestService")
game.ReplicatedStorage.TurfReport.OnServerEvent:Once(function(_,message)
    print("TurfCheck",message)
    t:EndTest(message)
end)
task.delay(45,function() t:EndTest("TIMEOUT") end)
]=]
report.Parent=game.ServerScriptService
local probe=Instance.new("LocalScript")
probe.Source=[=[
local storage=game:GetService("ReplicatedStorage")
local function inspect()
    local surface=require(storage:WaitForChild("CourtSurface"))
    local display=require(storage.DisplaySettings)
    local combat=require(storage.Combat)
    local garden=workspace:WaitForChild("Garden")
    local start=os.clock()
    local courts={}
    repeat
        task.wait(.15)
        table.clear(courts)
        for _,p in ipairs(garden:GetChildren()) do
            if p.Name=="DuelBounds" and p:FindFirstChild("MeadowCover") then table.insert(courts,p) end
        end
    until #courts==10 or os.clock()>start+18
    assert(#courts==10,"court count "..#courts)
    local models=require(storage.PlantModels)
    local card=models.clone("Melon",false)
    local battle=models.clone("Melon",true)
    for _,side in ipairs({"-1","1"}) do
        local a,b=card["Pupil"..side],battle["Pupil"..side]
        assert(math.abs(a.Size.X-.146)<.0001 and math.abs(a.Size.Z-.282)<.0001,"card eye changed")
        assert(math.abs(b.Size.X-.156)<.0001 and math.abs(b.Size.Z-.367)<.0001,"court eye missing")
    end
    card:Destroy()
    battle:Destroy()
    print("PICKER90 PASS melon eye size and both sides")
    display.sparse,display.reduce=false,false
    for i,bounds in ipairs(courts) do
        local f=combat.field(i,bounds)
        local root=Instance.new("Folder",workspace)
        local s={actors={},field=f,root=root}
        surface.draw(s,0)
        assert(not s.tufts,"spectator grass")
        s.seat=1
        local time=1
        local function tick()
            time+=.05
            surface.draw(s,time)
        end
        for _=1,100 do
            tick()
            if s.tufts and #s.tufts==36 then break end
            if not s.tufts then task.wait(.075) end
        end
        assert(s.tufts and #s.tufts==36,"missing local leaf surface")
        local blades=s.tufts.root:GetChildren()
        assert(#blades==108,"unbounded leaf count")
        for _,p in ipairs(blades) do
            assert(p.Anchored and not p.CanTouch and not p.CanCollide and not p.CanQuery and not p.CastShadow,"interactive grass")
            assert(math.abs(p.Position.X-f.x)<bounds.Size.X/2 and math.abs(p.Position.Z-f.z)<bounds.Size.Z/2,"edge crossing")
            assert(math.abs(p.Position.Y-f.y)<.49,"height")
            if i==1 then
                local localFrame=CFrame.new(-f.x,-f.y,-f.z)*p.CFrame
                local values={p.Size.X,p.Size.Y,p.Size.Z,localFrame:GetComponents()}
                for k,v in ipairs(values) do values[k]=string.format("%.6g",v) end
                print("TURFBLADE",p.Color:ToHex(),table.concat(values," "))
            end
        end
        local patch=s.tufts[31]
        local leaf=patch.blades[2].part
        local old=leaf.CFrame
        for _=1,7 do tick() end
        assert(old~=leaf.CFrame,"wind")
        s.actors[1]={now=Vector3.new(patch.x,f.y,patch.z)}
        tick()
        assert(patch.load>.97 and math.abs(leaf.CFrame.LookVector.Y)<.38,"movement did not press grass")
        s.actors[1]=nil
        for _=1,19 do tick() end
        assert(patch.load<.01,"grass did not recover")
        local x=(patch.x-f.x)/f.scale+combat.width/2
        local z=(patch.z-f.z)/f.scale+combat.height/2
        surface.hit(s,{kind="finish",x=x,y=z},time,0,0,true)
        tick()
        assert(patch.load>.43,"missing impact ripple")
        display.reduce=true
        tick()
        local rest=leaf.CFrame
        tick()
        assert(patch.load==0 and rest==leaf.CFrame,"reduced motion")
        display.sparse=true
        tick()
        assert(not s.tufts and leaf.Parent==nil,"sparse cleanup")
        display.sparse,display.reduce=false,false
        for _=1,10 do tick() end
        assert(#s.tufts.root:GetChildren()==108,"restored count")
        local child=s.tufts[1].blades[1].part
        root:Destroy()
        assert(not child.Parent,"lifetime")
        print("TURF90",i,f.x,f.y,f.z,#blades)
        task.wait()
    end
    return "PASS 10 courts, 108 leaves each, bounded growth, wind, pressure, impact, recovery, reduced motion, sparse, restore and teardown"
end
local ok,result=pcall(inspect)
storage:WaitForChild("TurfReport"):FireServer(ok and result or "ERROR "..tostring(result))
]=]
probe.Parent=game.StarterPlayer.StarterPlayerScripts
local result=service:ExecutePlayModeAsync({})
if result==nil then task.wait(45) end
print("DONE")
