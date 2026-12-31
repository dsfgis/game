-- Loaded only by the local Studio test runner. Pin the training positions so
-- this exercises real input, snapshots, contact and release on every run.
local test=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent",game.ReplicatedStorage)
probe.Name="SpiralCheck"
local server=game.ServerScriptService.Duel
local source,n=server.Source:gsub("Combat%.step%(b,1/60%)",[=[
if b.time==0 then
    local a,z=table.unpack(b.balls)
    a.x,a.y,z.x,z.y=40,80,215.75,80
    a.vx,a.vy,z.vx,z.vy=0,0,0,0
end
Combat.step(b,1/60)
]=])
assert(n==1)
server.Source=source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.SpiralCheck.OnServerEvent:Once(function(_,msg)
    print("SPIRAL MATCH SERVER",msg)
    test:EndTest(msg)
end)
task.delay(46,function() test:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source:gsub("league%.sync%(v%)",[=[
if v.phase=="fight" then
    v.season={stage="battle",round=2,game=3,sides={{sun=215,life=3,wins=2},{sun=90,life=1,wins=0}}}
end
league.sync(v)
]=])
client.Source=client.Source.."\n"..[=[
local function check()
    local function waitFor(f)
        local start=os.clock()
        while not f() do
            if os.clock()-start>11 then error("timeout "..state.phase) end
            Run.Heartbeat:Wait()
        end
    end
    waitFor(function() return state.phase=="choose" end)
    emit("choose","Husk")
    waitFor(function() return state.phase=="launch" end)
    emit("launch",{heading=0,manual=true})
    waitFor(function() return state.phase=="fight" and spiralPanel.button.Visible end)
    local stage=assert(workspace:FindFirstChild("DuelCourt_"..state.field.id))
    task.wait(.54)
    beginInput({KeyCode=Enum.KeyCode.E,UserInputType=Enum.UserInputType.Keyboard},false)
    waitFor(function() return state.balls[2].drillHeld~=nil end)
    task.wait(1.16)
    local cam=workspace.CurrentCamera
    local inset=game:GetService("GuiService"):GetGuiInset()
    local f=state.field
    local base=CFrame.new(f.x,f.y,f.z)
    local focus=base:PointToObjectSpace(cam.Focus.Position)
    local dir=(cam.CFrame.Position-cam.Focus.Position).Unit
    local size=cam.ViewportSize
    assert(state.balls[1].drill and root.GardenScore.Visible and spiralPanel.button.Visible)
    print("LENS121",size.X,size.Y,focus.X,focus.Y,focus.Z,(cam.CFrame.Position-cam.Focus.Position).Magnitude,dir.X,dir.Y,dir.Z)
    local function capture(node)
        if node:IsA("GuiObject") then
            if not node.Visible then return end
            local p=node.AbsolutePosition+inset
            local d=node.AbsoluteSize
            local c=node:FindFirstChildOfClass("UICorner")
            local stroke=node:FindFirstChildOfClass("UIStroke")
            local cap=node:FindFirstChildOfClass("UITextSizeConstraint")
            local pad=node:FindFirstChildOfClass("UIPadding")
            local txt=node:IsA("TextLabel") or node:IsA("TextButton")
            local radius=c and c.CornerRadius.Scale*math.min(d.X,d.Y)+c.CornerRadius.Offset or 0
            if node.BackgroundTransparency<1 or txt and node.Text~="" or node:IsA("ViewportFrame") then
                local props={node.Name,p.X,p.Y,d.X,d.Y,node.BackgroundColor3:ToHex(),node.BackgroundTransparency,
                    radius,node.AbsoluteRotation,stroke and stroke.Color:ToHex() or "-",stroke and stroke.Thickness or 0,
                    txt and node.TextColor3:ToHex() or "-",cap and cap.MaxTextSize or 22,txt and node.TextXAlignment.Name or "-",
                    pad and pad.PaddingLeft.Scale or 0,pad and pad.PaddingRight.Scale or 0,txt and node.Text or ""}
                print("WIDGET121|"..table.concat(props,"|"))
            end
        end
        for _,child in ipairs(node:GetChildren()) do
            if child:IsA("GuiObject") then capture(child) end
        end
    end
    capture(gui)
    local seat=stage:FindFirstChild("Seat2")
    for _,obj in ipairs(stage:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Transparency<.99 and obj.Position.Y>f.y-.12 then
            local family=obj:IsDescendantOf(seat) and state.balls[2].kind or "Husk"
            local name=obj:IsA("MeshPart") and obj.Name or "Oval"
            local profile=obj:GetAttribute("Profile")
            if profile then family,name="Turf",profile end
            local b=obj.Size
            local values={obj.Transparency,b.X,b.Y,b.Z,base:ToObjectSpace(obj.CFrame):GetComponents()}
            print("SCENE121",family,name,obj.Color:ToHex(),table.concat(values," "))
        end
    end
    return "PASS exported camera, individual widgets and scene"
end
local ok,msg=pcall(check)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("LayoutCapture",msg)
Storage.SpiralCheck:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("V121 MATCH RESULT",result)
if result==nil then task.wait(48) end
print("DONE")
