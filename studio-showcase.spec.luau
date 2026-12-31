-- Only the launch test copy is instrumented. The demo in the saved place
-- simply loops and accepts the plant and playback controls.
local svc=game:GetService("StudioTestService")
local event=Instance.new("RemoteEvent",game.ReplicatedStorage)
event.Name="HasScreened"
local report=Instance.new("Script")
report.Source=[=[
local svc=game:GetService("StudioTestService")
game.ReplicatedStorage.HasScreened.OnServerEvent:Once(function(_,msg)
    print("PREVIEW SERVER",msg)
    svc:EndTest(msg)
end)
task.delay(119,function() svc:EndTest("TIMEOUT") end)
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
        until os.clock()-a>14
        error(reason..' while '..phase..' on '..take..' age '..tostring(workspace:GetServerTimeNow()-start))
    end
    local last
    run.Heartbeat:Connect(function()
        if phase~=last then
            print("PHASE",take,phase,os.clock(),workspace:GetServerTimeNow()-start)
            last=phase
        end
    end)
    local old
    assert(#kinds==6 and #rules.order==6 and #buttons==6)
    for _,id in ipairs({"Puff","Frost","Leaf","Loop","Boxer","Corn"}) do assert(not row:FindFirstChild(id)) end
    for index,kind in ipairs(kinds) do
        waitFor(function()return selected==index and phase=="intro" end,"intro "..kind)
        assert(rules.isPlayable(choices[1]) and rules.isPlayable(choices[2]))
        if old then assert(not old.Parent,"previous stage survived") end
        local stage=workspace:WaitForChild(stageName,2)
        waitFor(function()return stage:FindFirstChild("PlantEntrance") end,"entry visual "..kind)
        assert(title.Text:find(titles[index],1,true))
        if kind=="Husk" then
            waitFor(function() return phase=="fight" and pack and pack.time>1.48 end,"first release")
            local m=stage.Seat1.Husk
            assert(pack.balls[2].hp==50 and m.Ember.Transparency==1,"showcase must show first recovery")
            assert(m.CutShell.CFrame.RightVector.Y<.07 and m.CoconutEyes.Size.Y<.17,"tilt and eyes")
            waitFor(function() return pack.time>3.076 end,"rearm window")
            assert(m.Ember.Transparency==0 and m.CoconutEyes.Size.Y>.5,"wake before next shot")
            print("RECOVERY PASS",pack.time,pack.balls[2].hp)
        end
        if kind=="Torch" then
            waitFor(function()return phase=="fight" and pack and pack.balls[1].pending=="Wyrm" end,"fifth breath")
            assert(pack.balls[2].x-pack.balls[1].x==92,"Torch demonstration range")
            assert(pack.balls[1].heat==100 and pack.balls[1].series==5 and pack.balls[2].burn)
            waitFor(function()
                local m=stage.GardenSkills:FindFirstChild("SunDrake")
                return m and m.Transparency<.5
            end,"winged drake")
            print("DRAGON SHOW PASS",pack.time,pack.balls[2].hp)
        end
        waitFor(function()return stage:FindFirstChild("Finale_"..kind) end,"no staged finale "..kind)
        if kind=="Melon" then
            assert(title.Text:find("飞天旋转扣杀"),"wrong finish name")
            waitFor(function() return stage:FindFirstChild("SpinSpray",true) end,"missing aerial spin")
            waitFor(function() return stage:FindFirstChild("DunkBurst",true) end,"missing melon smash")
            assert(stage:FindFirstChild("FlyingRind1",true) and not stage:FindFirstChild("WatermelonJuice",true))
            print("DUNK SHOW PASS",pack.time,pack.balls[2].hp)
        end
        if kind=="Torch" then
            local function visibleDragons()
                local n=0
                for _,part in ipairs(stage.GardenSkills:GetChildren()) do
                    if part.Name=="SunDrake" and part.Transparency<.99 then n+=1 end
                end
                return n
            end
            waitFor(function()return visibleDragons()==1 end,"missing finishing flyby")
            waitFor(function()return visibleDragons()==0 end,"dragon cleanup")
            print("FINISHING DIVE PASS",pack.time)
            assert(title.Text:find("烈焰龙陨",1,true),"wrong dragon title")
            waitFor(function() return visibleDragons()==1 end,"missing new dragon")
            local drake=stage.GardenSkills.SunDrake
            waitFor(function() return drake.Size.X>7 and drake.Transparency<.1 end,"full size dragon")
            assert(not stage:FindFirstChild("Overdrive",true))
            local function lit(name)
                for _,part in ipairs(stage.GardenSkills:GetChildren()) do
                    if part.Name==name and part.Transparency<.95 then return true end
                end
            end
            waitFor(function() return lit("FireCrown") end,"no shockwave")
            waitFor(function() return lit("WarmAsh") and visibleDragons()==0 end,"no nose smoke")
            print("DRAGON FALL PASS",pack.time,pack.balls[2].hp)
        end
        assert(not stage:FindFirstChild("PlantEntrance"))
        assert(title.Text:find(moves[index],1,true))
        local audio=false
        waitFor(function()
            local root=stage:FindFirstChild("Finale_"..kind)
            if root then
                for _,child in ipairs(root:GetChildren()) do
                    if child:IsA("Sound") and child.Name:match("^ShowCue_") then audio=true end
                end
            end
            return phase=="victory"
        end,"no victory "..kind)
        assert(audio and title.Text:find("胜利"),"preview audio or caption")
        assert(workspace.CurrentCamera.CameraType==Enum.CameraType.Scriptable,"camera lost")
        print("SCREENED",kind,stage.Name,level)
        old=stage
    end
    waitFor(function() return selected==1 and phase=="intro" and not old.Parent end,"auto restart")
    local current=workspace:FindFirstChild(stageName)
    callbacks[3]()
    assert(not current.Parent and selected==3 and take=="Nut","manual jump")
    level=0
    configure()
    assert(shake.Text:find("关",1,true))
    return "PASS six available plants, entrances, melon combat, finales, sound, victory, auto loop, manual change, stage cleanup and camera"
end
local ok,result=pcall(check)
local label=ok and result or "CLIENT ERROR "..tostring(result)
print("ScreeningCheck",label)
storage.HasScreened:FireServer(label)
]=]
local result=svc:ExecutePlayModeAsync({audio=true})
print("SCREEN RESULT",result)
if result==nil then task.wait(121) end
print("DONE")
