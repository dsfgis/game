-- Scripted desktop comparison for V41 and later. Not a human comfort test.
local svc=game:GetService("StudioTestService")
local event=Instance.new("RemoteEvent",game.ReplicatedStorage)
event.Name="DesktopComparison"
local report=Instance.new("Script")
report.Source=[=[
local svc=game:GetService("StudioTestService")
game.ReplicatedStorage.DesktopComparison.OnServerEvent:Once(function(_,msg)
    print("COMPARESERVER",msg)
    svc:EndTest(msg)
end)
task.delay(36,function() svc:EndTest("TIMEOUT") end)
]=]
report.Parent=game.ServerScriptService
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
local source,n=client.Source:gsub("channel%.OnClientEvent:Connect%(redraw%)","local liveView=channel.OnClientEvent:Connect(redraw)")
assert(n==1)
client.Source=source.."\n"..[=[
local function comparison()
    task.wait(3)
    liveView:Disconnect()
    local softer=Storage:FindFirstChild("Meadow") and Storage.Meadow.Palette.Value:sub(1,6)=="3e7d2f"
    local version=Storage:FindFirstChild("PlantFace") and 58 or Storage:FindFirstChild("PlantShow") and 57 or Rules.nut and Rules.nut.orbCap and 56 or Rules.nut and Rules.nut.elements and 55 or softer and 53 or Storage:FindFirstChild("SprayShapes") and 52 or Storage:FindFirstChild("Meadow") and 51 or Storage:FindFirstChild("JuiceEffects") and (require(Storage.CourtSurface).rebound and 50 or 49) or Storage:FindFirstChild("CourtSurface") and 48 or game:GetService("Lighting"):FindFirstChild("Spring") and 47 or Storage:FindFirstChild("DisplaySettings") and 46 or Storage:FindFirstChild("PlantWear") and 45 or game:GetService("Lighting"):FindFirstChild("MorningSky") and 44 or workspace.Garden:FindFirstChild("BoardPin") and 43 or Storage:FindFirstChild("ImpactFeedback") and 42 or 41
    local f={x=0,y=4,z=-96,id=501,scale=Rules.studsPerUnit}
    for _,p in ipairs(workspace.Garden:GetChildren()) do
        if p.Name=="DuelBounds" and math.abs(p.Position.X)<.01 and math.abs(p.Position.Z+96)<.01 then
            f=Rules.field(501,p)
            break
        end
    end
    local counts={}
    if version>=42 then
        local fx=require(Storage.ImpactFeedback)
        assert(fx.camera==.5 and fx.vibration==0,"default feedback")
        adjustFeedback(0,0)
        assert(fx.camera==0)
        adjustFeedback(1,1)
        assert(fx.vibration==.5 or (fx.vibration==0 and haptic.Text=="振动不可用"))
        print("MOTORCHECK",haptic.Text)
        adjustFeedback(1,0)
    end
    for index,kinds in ipairs({{"Pea","Nut"},{"Double","Pea"},{"Nut","Nut"}}) do
        math.randomseed(4200+index)
        local sim=Rules.new(kinds,{0,math.pi})
        local a,b=sim.balls[1],sim.balls[2]
        a.x,b.x,a.vx,b.vx,a.vy,b.vy=53,148,0,0,0,0
        if index==1 then a.hits=5 a.aim=math.pi
        elseif index==2 then b.nextShot=math.huge
        else a.blocks=(Rules.nut and Rules.nut.goal or 5)-1 end
        local function show()
            redraw({generation=4100+index,field=f,phase="fight",seat=1,
                balls=sim.balls,events=sim.events,shots=sim.shots,time=sim.time,locked=false})
        end
        show()
        task.wait(.55)
        local stage=assert(workspace:FindFirstChild("DuelCourt_501"))
        local frames,elapsed,peak,observed=0,0,0,false
        if version>=42 then
            assert(options.Visible and shake.Visible and haptic.Visible)
            assert(not reward.Visible and not View.reward(),"reward leaked into rematch")
        end
        local dtList={}
        while elapsed<3.4 do
            local dt=Run.RenderStepped:Wait()
            frames+=1
            elapsed+=dt
            dtList[frames]=dt
            local tick=math.floor(sim.time*60+.5)
            while tick+1<=math.floor(elapsed*60) do
                tick+=1
                if tick==80 then a.aim=0 end
                if index==3 and tick==10 then assert(Rules.bowl(sim,1,math.pi)) end
                Rules.step(sim,1/60)
                if tick%2==0 then show() end
            end
            if frames%6==0 then peak=math.max(peak,#stage:GetDescendants()) end
            if version>=42 then
                local r=View.reward()
                if r and r.text:find("反弹") then
                    observed=true
                    if reward.Visible then
                        assert(reward.AbsolutePosition.Y>=life[1].plaque.AbsolutePosition.Y+life[1].plaque.AbsoluteSize.Y,"reward covers HP")
                        assert(reward.AbsolutePosition.X>=charge.AbsolutePosition.X+charge.AbsoluteSize.X,"reward covers progress")
                    end
                end
            end
        end
        table.sort(dtList)
        assert(b.hp<Rules.plants[b.kind].life,"no damage")
        if index~=2 and version>=42 then assert(observed,"bank not seen "..index) end
        local label=version==56 and Rules.nut.goal==6 and "56.1" or tostring(version)
        local row=string.format("V%s %s/%s %.1f fps p95 %.1f ms peak %d hp %.1f bank %s",label,kinds[1],kinds[2],
            frames/elapsed,dtList[math.ceil(.95*frames)]*1000,peak,b.hp,tostring(observed))
        print("DESKTOP",row)
        table.insert(counts,row)
        redraw({phase="garden"})
        assert(not stage.Parent)
    end
    return "PASS "..table.concat(counts," | ")
end
local ok,result=pcall(comparison)
Storage.DesktopComparison:FireServer(ok and result or "ERROR "..tostring(result))
]=]
local result=svc:ExecutePlayModeAsync({})
print("COMPARE START",result)
-- Some Studio builds return before the test server reports its result.
if result==nil then task.wait(33) end
print("DONE")
