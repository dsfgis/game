-- Inspect the four main projectile pairs in the Studio client at two camera distances.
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
task.delay(138,function() test:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=[=[
local callbacks={}
local function wire(b,fn)
    callbacks[b]=fn
    -- The test invokes the real handlers below. A click delivered to the
    -- Studio preview during a timed interval must not restart that interval.
    b.Activated:Connect(function() print("ROOM156 manual input",b.Name) end)
end
]=]..client.Source:gsub("(%w+)%.Activated:Connect%(","wire(%1,").."\n"..[=[
local function testRoom()
    local function press(b)
        assert(callbacks[b],"no action "..b.Name)()
    end
    assert(phase=="intro" and take=="Torch" and azure and torchTier.Visible and not auto)
    press(torchTier)
    assert(not azure and looks[1].tier==1 and torchTier.Text=="切到五阶")
    press(showcase)
    assert(phase=="cards" and not torchTier.Visible)
    press(showcase)
    press(torchTier)
    assert(azure and take=="Torch" and looks[1].tier==5)
    local time=os.clock()
    local seen={}
    local hits={}
    local result
    local last=0
    local victory=false
    local function check()
        local d=workspace:FindFirstChild("DuelCourt_"..field.id)
        if not d then return end
        local folder=d:FindFirstChild("GardenSkills",true)
        if folder then
            for _,p in ipairs(folder:GetChildren()) do
                if p:IsA("BasePart") and p.Transparency<.98 then
                    if p.Name:match("^Azure") then seen[p.Name]=true end
                    assert(not (p.Name=="FlameHeart" or p.Name=="FlameCurl" or p.Name=="SerpentBlaze"),"warm fallback "..p.Name)
                    if phase=="result" and p.Name=="AzureSunDrake" then victory=true end
                end
            end
        end
    end
    while os.clock()-time<33 and phase~="victory" do
        run.Heartbeat:Wait()
        if phase~="fight" and phase~="result" then continue end
        if not result then
            for _,e in ipairs(pack.events) do
                if e.id>last then
                    last=e.id
                    if e.fx then hits[e.fx]=true end
                end
            end
            result=pack.result
        end
        check()
    end
    print("GA156",phase,result,victory,pack.time,pack.balls[2].hp)
    for _,k in ipairs({"Flare","Ember","Wyrm","DragonBurst","SerpentCall","PearlBite","SerpentCrash"}) do print("GACUE156",k,hits[k]) end
    local missing={}
    for _,k in ipairs({"AzureDrakeAntlers","AzureDrakeVeilL","AzureDrakeWhiskerR","AzureDrakeWick","AzureBreathStream","AzureSunDrake","AzureFlameSpine","AzureSerpentBlaze","AzureSerpentPearl","AzureSerpentRim","AzureSerpentWave","AzureCrescent"}) do
        if not seen[k] then table.insert(missing,k) end
    end
    assert(#missing==0,"missing blue gallery art "..table.concat(missing,","))
    assert(hits.Flare and hits.PearlBite and hits.SerpentCrash and phase=="victory" and result==1 and victory,"incomplete gallery")
    return "PASS tier 1 and tier 5 gallery switching, blue fire, ultimate, crater and final dragon"

end
local ok,msg=xpcall(testRoom,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("ROOM156",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(61) end
print("DONE")
