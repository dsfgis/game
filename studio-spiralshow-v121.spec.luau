-- Exercise the real first automatic showcase, including all five physical pins.
local svc=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent",game.ReplicatedStorage)
probe.Name="Preview121"
local reporter=Instance.new("Script")
reporter.Source=[=[
local svc=game:GetService("StudioTestService")
game.ReplicatedStorage.Preview121.OnServerEvent:Once(function(_,msg)
    print("PREVIEW SERVER",msg)
    svc:EndTest(msg)
end)
task.delay(43,function() svc:EndTest("TIMEOUT") end)
]=]
reporter.Parent=game.ServerScriptService
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[=[
row.Interactable=false
local function inspectPreview()
    assert(take=="Husk","wrong first plant")
    local first=generation
    local attached={}
    local tracked
    local seen,maxN,peak={},0,0
    local begin=os.clock()
    local latch
    while generation==first do
        run.Heartbeat:Wait()
        if pack then
            local d=pack.balls[1].drill
            if d then
                maxN=math.max(maxN,d.n)
                if d.phase=='push' then latch=d.at end
                seen[d.phase]=true
            end
            for _,e in ipairs(pack.events or {}) do
                if e.fx=="DrillCrash" then
                    assert(e.amount==150 and e.level==5 and e.lethal,"bad showcase impact")
                    if not seen.impact then
                        local elapsed=e.t-latch
                        print("SHOWTIME121",elapsed)
                        assert(elapsed>3.1 and elapsed<=3.2+1e-6)
                    end
                    seen.impact=true
                end
            end
            local stage=workspace:FindFirstChild("DuelCourt_570")
            if stage and not tracked then
                tracked=stage.ChildAdded:Connect(function(o)
                    if o:IsA("Sound") and o.Name:find("Cue_drill",1,true)==1 then
                        attached[o.Name]=(attached[o.Name] or 0)+1
                    end
                end)
            end
            local root=stage and stage:FindFirstChild("GardenSkills")
            if root then
                local pins=0
                for _,v in ipairs(root:GetChildren()) do
                    if v:IsA("BasePart") and v.Transparency<.99 then
                        seen[v.Name]=true
                        if v.Name=="RindChip" then pins+=1 end
                        if v.Name=="DrillPlate" and v:IsA("MeshPart") then seen.bakedPlate=true end
                    end
                end
                peak=math.max(peak,pins)
            end
        end
        if os.clock()-begin>18 then error("stuck in "..phase) end
    end
    if tracked then tracked:Disconnect() end
    for key,n in pairs({Rotor=1,Grind=1,Wind=1,Gust=2,Zip=5,Snap=5,Core=1,Breach=1}) do
        print("TAKE121",key,attached["Cue_drill"..key])
        assert(attached["Cue_drill"..key]==n,"missing or duplicate: "..key)
    end
    print("SHOW121",peak,maxN,seen.impact,seen.CoreWave,seen.DrillPlate,seen.DrillAir,seen.bakedPlate)
    assert(seen.Inflow and peak>=5 and maxN==5 and seen.impact and seen.DrillPlate and seen.CoreWave)
    return "PASS wind and two gusts, timed push, pull, setup shot, five chips, full lethal, two waves and rotation"
end
local ok,msg=pcall(inspectPreview)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
storage.Preview121:FireServer(msg)
]=]
local result=svc:ExecutePlayModeAsync({})
print("V121 PREVIEW",result)
if result==nil then task.wait(45) end
print("DONE")
