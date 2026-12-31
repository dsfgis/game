-- Exercise the live V125 demonstration and its hand-off to the full ultimate.
local svc=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent",game.ReplicatedStorage)
probe.Name="Preview125"
local reporter=Instance.new("Script")
reporter.Source=[=[
local svc=game:GetService("StudioTestService")
game.ReplicatedStorage.Preview125.OnServerEvent:Once(function(_,msg)
    print("PREVIEW SERVER",msg)
    svc:EndTest(msg)
end)
task.delay(65,function() svc:EndTest("TIMEOUT") end)
]=]
reporter.Parent=game.ServerScriptService
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[=[
row.Interactable=false
local function inspectPreview()
    assert(take=="Husk" and pushDemo and choices[2]=="Nut","wrong first duel")
    local first=generation
    local seen={}
    local directX,crashX,started,ended
    while generation==first do
        run.Heartbeat:Wait()
        if pack and phase=="fight" and generation==first then
            local a,b=pack.balls[1],pack.balls[2]
            if b.aegis then seen.guard=true end
            for _,e in ipairs(pack.events) do
                if e.fx=="Husk" and e.direct then
                    assert(b.aegis and e.amount==45 and e.blocked,"direct not blocked")
                    directX,started=e.x,e.t
                elseif e.fx=="Crush" then
                    assert(e.amount==8.5 and b.aegis and b.aegis.bonus==20,"bad crush")
                    crashX,ended=e.x,e.t
                end
            end
            if b.wallRush then
                assert(b.aegis and not b.drillHeld)
                seen.travel=true
            end
            local stage=workspace:FindFirstChild("DuelCourt_570")
            if stage and b.aegis then
                if stage:FindFirstChild("RushLeaf",true) then seen.rushFX=true end
                if stage:FindFirstChild("WallDust",true) then seen.dust=true end
                if ended and b.aegis and stage:FindFirstChild("Orb_ice",true) and title.Text:find("反击",1,true) then seen.after=true end
            end
        end
    end
    print("PUSH125",directX,crashX,started,ended,seen.guard,seen.travel,seen.rushFX,seen.dust,seen.after)
    assert(directX and crashX and crashX-directX>110 and math.abs(crashX-rules.width+rules.radius)<.01)
    assert(ended>started and ended-started<.2)
    assert(seen.rushFX and seen.dust and seen.guard and seen.travel and seen.after)
    assert(take=="Husk" and not pushDemo and choices[2]~="Nut","second demonstration missing")
    local full=false
    while generation==first+1 and not full do
        run.Heartbeat:Wait()
        if pack and phase=="result" then
            for _,e in ipairs(pack.events) do
                if e.fx=="DrillCrash" and e.lethal and e.level==5 and e.amount==150 then full=true end
            end
        end
    end
    assert(full,"original full chain missing")
    return "PASS protected Nut moved to wall on direct coconut, guarded crush, maintained orbits, bonus, original 5-layer drill"
end
local ok,msg=pcall(inspectPreview)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
storage.Preview125:FireServer(msg)
]=]
local result=svc:ExecutePlayModeAsync({})
print("V125 PREVIEW",result)
if result==nil then task.wait(68) end
print("DONE")
