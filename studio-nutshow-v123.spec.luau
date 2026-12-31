-- Verify all three real hits and geometry on the automatic preview.
local svc=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent",game.ReplicatedStorage)
probe.Name="Preview123"
local reporter=Instance.new("Script")
reporter.Source=[=[
local svc=game:GetService("StudioTestService")
game.ReplicatedStorage.Preview123.OnServerEvent:Once(function(_,msg)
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
    assert(take=="Nut","wrong first plant")
    local first=generation
    local seen,trail,geometry,bonus={},false,false,false
    while generation==first do
        run.Heartbeat:Wait()
        if pack and phase~="intro" then
            for _,e in ipairs(pack.events or {}) do
                if e.aegis then
                    seen[e.element]=true
                    bonus=bonus or e.bonus>0
                end
            end
            local stage=workspace:FindFirstChild("DuelCourt_570")
            local g=pack.balls[1].aegis
            if stage and g and pack.time>g.at+.45 then
                local count=0
                for _,id in ipairs(rules.nut.elements) do
                    local o=stage:FindFirstChild("Orb_"..id,true)
                    if o and o:FindFirstChild("Core") and o.Core.Size.X>2 and o.Core.Transparency<.5 then
                        count+=1
                        if o:FindFirstChild("OrbTrail") then trail=true end
                    end
                end
                if count==3 then geometry=true end
            end
            if phase=="result" then
                assert(pack.result==1 and pack.balls[2].hp==0 and not g,"bad preview result")
                seen.result=true
            end
        end
    end
    print("SHOW123",geometry,trail,seen.thunder,seen.ice,seen.flame,bonus,seen.result)
    assert(geometry and trail and seen.thunder and seen.ice and seen.flame and bonus and seen.result,"missing guard stages")
    return "PASS Nut preview, three enlarged cores, trails, charge, shock, ice, flame, KO, next preview"
end
local ok,msg=pcall(inspectPreview)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
storage.Preview123:FireServer(msg)
]=]
local result=svc:ExecutePlayModeAsync({})
print("V123 PREVIEW",result)
if result==nil then task.wait(45) end
print("DONE")
