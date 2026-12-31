-- Studio task only. Set deterministic starting positions and one real lethal
-- contact per match in the transient test server. Never saved with the place.
local svc=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent")
probe.Name="ShowProbe"
probe.Parent=game.ReplicatedStorage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
local probe=Storage.ShowProbe
local create=Combat.startDuel
Combat.startDuel=function(choices,headings)
    local s=create(choices,headings)
    local a,b=s.balls[1],s.balls[2]
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    a.x,b.x,a.nextShot,b.nextShot=69,155,.45,math.huge
    a.y,b.y,b.hp=80,80,145
    return s
end
probe.OnServerEvent:Connect(function(p,key,data)
    if key=="seat" and not membership[p] and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
        outdoors[p]=true
        local c=courts[1]
        p.Character:PivotTo(CFrame.new(c.pad.Position+Vector3.new(0,4,0)))
        join(c,p,true)
    elseif key=="finish" then
        print("SHOW SERVER",data)
        test:EndTest(data)
    end
end)
task.delay(33,function() test:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[=[
local probe=Storage:WaitForChild("ShowProbe")
local api=require(Storage.GardenFX)
local audio=require(Storage.CourtAudio)
local draw=api.draw
local phases={}
local cues={}
local play=audio.play
audio.play=function(s,id,now,gain,pitch,slot)
    local p=play(s,id,now,gain,pitch,slot)
    if p and slot then cues[slot]=(cues[slot] or 0)+1 end
    return p
end
api.draw=function(s,now,presenting)
    draw(s,now,presenting)
    if not s.seat then return end
    local winner=s.actors[1]
    local b=winner.snapshot
    if s.phase=="fight" and b then
        phases[b.heat]=true
        if b.pending=="Wyrm" then phases.rise=true end
        if s.seeds.v.fireTrails and s.seeds.v.fireTrails[1] then phases.path=true end
        for _,p in ipairs(s.seeds.root:GetChildren()) do
            if p.Transparency<.6 then phases[p.Name]=true end
        end
    elseif s.phase=="result" and s.show and s.show.kind=="Torch" then
        local t=s.show.t
        if not t then return end
        for _,p in ipairs(s.seeds.root:GetChildren()) do
            if p.Transparency<.8 then
                if p.Name=="SunDrake" and t>1.1 and t<1.7 and p.Size.X>7 then phases.flight=true end
                if p.Name=="FireCrown" and t>=1.98 then phases.crown=true end
                if p.Name=="WarmAsh" and t>2.5 then phases.smoke=true end
            end
        end
        if t>3.2 and s.show.celebrating and s.actors[2].departed and s.seeds.used==0 then phases.cheer=true end
    end
end
local function waitFor(check,reason,seconds)
    local start=os.clock()
    repeat
        Run.RenderStepped:Wait()
        if check() then return end
    until os.clock()-start>(seconds or 6)
    error(reason.." phase "..tostring(state.phase))
end
local function phase(id) waitFor(function() return state.phase==id end,id) end
local function run()
    phase("house")
    task.wait(2)
    for j=1,12 do
        probe:FireServer("seat")
        task.wait(.3)
        if state.phase=="choose" then break end
    end
    phase("choose")
    assert(root:FindFirstChild("GardenDeck") and root.GardenDeck:FindFirstChild("Seed_Torch"),"missing card")
    emit("choose","Torch")
    phase("intro")
    phase("launch")
    emit("launch",0)
    phase("fight")
    local stage=workspace:WaitForChild("DuelCourt_"..state.field.id,2)
    waitFor(function()return state.phase=="result" end,"knockout",10)
    assert(state.result==1 and state.balls[1].series==5 and state.balls[2].hp==0,"result")
    assert(phases.rise and phases.BreathStream and phases.SunDrake and phases.path and phases.ScorchBed,"combat")
    for _,heat in ipairs({0,20,40,60,80,100}) do assert(phases[heat],"missing heat "..heat) end
    waitFor(function()return actions.Visible and phases.cheer end,"victory")
    assert(phases.flight and phases.crown and phases.smoke,"incomplete dragonfall")
    for _,id in ipairs({"budTorch","popTorch","riseTorch","diveTorch","roarTorch","brushPea","brushNut","hit","burn"}) do
        assert(audio.source(id)=="本地","missing local "..id)
    end
    assert(cues.show_weight==1 and cues.show_crash==1 and cues.show_snort==1,"audio duplication or loss")
    emit("again")
    phase("choose")
    assert(not stage.Parent,"rematch leak")
    return "PASS five breaths, replicated charge, flight, lethal impact, timed celebration, local clips and rematch"
end
local ok,res=pcall(run)
local message=ok and res or "CLIENT ERROR "..tostring(res)
print("DragonMatchCheck",message)
probe:FireServer("finish",message)
]=]
print("DragonMatchCheck START")
local result=svc:ExecutePlayModeAsync({audio=true})
print("DragonMatchCheck RESULT",result)
if result==nil then task.wait(33) end
print("DONE")
