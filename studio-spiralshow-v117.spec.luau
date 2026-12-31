-- Exercise the real first automatic showcase, including all five physical pins.
local svc=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent",game.ReplicatedStorage)
probe.Name="Preview117"
local reporter=Instance.new("Script")
reporter.Source=[=[
local svc=game:GetService("StudioTestService")
game.ReplicatedStorage.Preview117.OnServerEvent:Once(function(_,msg)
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
    local seen,maxN,peak={},0,0
    local begin=os.clock()
    while generation==first do
        run.Heartbeat:Wait()
        if pack then
            local d=pack.balls[1].drill
            if d then
                maxN=math.max(maxN,d.n)
                seen[d.phase]=true
            end
            for _,e in ipairs(pack.events or {}) do
                if e.fx=="DrillCrash" then
                    assert(e.amount==150 and e.level==5 and e.lethal,"bad showcase impact")
                    seen.impact=true
                end
            end
            local stage=workspace:FindFirstChild("DuelCourt_570")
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
    print("SHOW117",peak,maxN,seen.impact,seen.CoreWave,seen.DrillPlate,seen.DrillAir,seen.bakedPlate)
    assert(seen.Inflow and peak>=5 and maxN==5 and seen.impact and seen.DrillPlate and seen.CoreWave)
    return "PASS pull, setup shot, five chips, full lethal, two waves and rotation"
end
local ok,msg=pcall(inspectPreview)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
storage.Preview117:FireServer(msg)
]=]
local result=svc:ExecutePlayModeAsync({})
print("V117 PREVIEW",result)
if result==nil then task.wait(45) end
print("DONE")
