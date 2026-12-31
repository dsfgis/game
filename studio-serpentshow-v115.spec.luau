-- Only the launch test copy is instrumented. The demo in the saved place
-- simply loops and accepts the plant and playback controls.
local svc=game:GetService("StudioTestService")
local rig=game.ReplicatedStorage.MelonRig
rig.Source=rig.Source:gsub("return Rig%s*$",[=[
function Rig.preflight()
    local base=0
    for _,name in ipairs({"Rind","Striped","Crescent","Basket","Coil","Shard"}) do
        if baked[name] then base+=1 end
    end
    local shapes=require(S:WaitForChild("RainShapes"))
    local rain=0
    for _,name in ipairs(shapes.names) do if Rig.stormReady(name) then rain+=1 end end
    return base,rain,#shapes.names
end
return Rig
]=])
-- Trace any unavailable cosmetic mesh by name in this isolated Studio session.
local models=game.ReplicatedStorage.PlantModels
models.Source=models.Source:gsub('local mesh=assert%(assets:CreateEditableMesh%(%),"mesh budget"%)',[=[
    local mesh=assets:CreateEditableMesh()
    if not mesh then print("SKIPPED115",name) end
    assert(mesh,"mesh budget")
]=])
local event=Instance.new("RemoteEvent",game.ReplicatedStorage)
event.Name="HasScreened"
local report=Instance.new("Script")
report.Source=[=[
local svc=game:GetService("StudioTestService")
game.ReplicatedStorage.HasScreened.OnServerEvent:Once(function(_,msg)
    print("PREVIEW SERVER",msg)
    svc:EndTest(msg)
end)
task.delay(44,function() svc:EndTest("TIMEOUT") end)
]=]
report.Parent=game.ServerScriptService
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
-- Keep real desktop clicks from switching plants in the middle of the automated pass.
-- Store the actual button callbacks so the manual selection route is still exercised.
local captured,bindings=client.Source:gsub("b%.Activated:Connect%(function%(%) enter%(j%) end%)","callbacks[j]=function() enter(j) end")
assert(bindings==1)
client.Source="local callbacks={}\n"..captured.."\n"..[=[
row.Interactable=false
local function check()
    local stageName="DuelCourt_570"
    local function waitFor(fn,reason)
        local a=os.clock()
        repeat
            run.RenderStepped:Wait()
            if fn() then return end
        until os.clock()-a>18
        error(reason..' while '..phase..' on '..take..' age '..tostring(workspace:GetServerTimeNow()-start))
    end
    assert(take=="Torch" and kinds[selected]==take,"start on Torch")
    waitFor(function() return phase=="fight" and pack and pack.balls[1].serpent end,"fight")
    local d=pack.balls[1].serpent
    local root=workspace:WaitForChild(stageName)
    waitFor(function() return d.level>=1 and root:FindFirstChild("SerpentPlume",true) end,"body")
    waitFor(function() return d.level==5 and root:FindFirstChild("SunDrake",true) end,"two dragons")
    print("SHOW115",d.level,d.gifts,pack.time,pack.balls[2].hp)
    assert(d.phase=="hunt")
    waitFor(function() return d.phase=="rise" end,"takeoff")
    waitFor(function() return d.phase=="dive" and d.tx end,"attack lock")
    waitFor(function() return root:FindFirstChild("DragonCrater",true) end,"landing")
    print("SLAM115",d.tx,d.ty,pack.balls[2].hp,pack.time)
    waitFor(function() return root:FindFirstChild("DragonPulse",true) and root:FindFirstChild("PitHeart",true) end,"round fire pit")
    waitFor(function() return phase=="result" and root:FindFirstChild("Finale_Torch") end,"finisher")
    assert(not pack.balls[1].serpent and pack.balls[2].hp==0 and pack.time>=15)
    assert(d.gifts==2)
    waitFor(function() return phase=="victory" end,"victory")
    waitFor(function() return take=="Melon" and phase=="intro" end,"advance to Melon")
    local base,rain,total=require(storage.MelonRig).preflight()
    print("SURFACES115",base,rain,total)
    assert(base==6 and rain==total,"missing melon meshes before intro")
    callbacks[table.find(kinds,"Torch")]()
    assert(take=="Torch" and phase=="intro")
    return "PASS Torch preview, five pearls, two heals, regular Wyrm, pursuit, slam, normal KO, finale, next plant and replay"
end
local ok,msg=pcall(check)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("Preview115",msg)
storage.HasScreened:FireServer(msg)
]=]
local result=svc:ExecutePlayModeAsync({})
print("SCREEN RESULT",result)
if result==nil then task.wait(46) end
print("DONE")
