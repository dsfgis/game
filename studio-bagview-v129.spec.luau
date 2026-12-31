-- Capture only the preview's GUI geometry, colours and local plant models.
local test=game:GetService("StudioTestService")
local remote=Instance.new("RemoteEvent",game.ReplicatedStorage)
remote.Name="GuiCaptured"
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[=[
Storage.GuiCaptured.OnServerEvent:Once(function(p,n)
    game:GetService("StudioTestService"):EndTest("PASS captured widgets "..n)
end)
task.delay(45,function() game:GetService("StudioTestService"):EndTest("TIMEOUT") end)
]=]
local source=game.ReplicatedStorage.PlantBag
source.Source="local clicks={}\n"..source.Source
source.Source=source.Source:gsub("f%.Activated:Connect%(fn%)","clicks[f]=fn f.Activated:Connect(fn)")
source.Source=source.Source:gsub("local ui={}","local ui={click=function(f) assert(clicks[f],f:GetFullName())() end}")
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[=[
local book=gui.Parent.PlantInventory.Curtain.Book
book.Parent.Size=UDim2.fromOffset(1156,704)
repeat
    task.wait(.1)
    if not bag.isOpen() and gui.Parent.PlantInventory.OpenBag.Visible then
        bag.input({KeyCode=Enum.KeyCode.B},false)
    end
until book:FindFirstChild("Binding")
local models=require(Storage.PlantModels)
local untilReady=os.clock()+10
repeat task.wait(.25) until models.worn("leaf") or os.clock()>untilReady
task.wait(1.25)
bag.input({KeyCode=Enum.KeyCode.B},false)
bag.input({KeyCode=Enum.KeyCode.B},false)
task.wait(.7)
local scale=book.UIScale.Scale
local origin=book.AbsolutePosition
local count=0
local function capture(n)
    if not n.Visible then return end
    local p,d=(n.AbsolutePosition-origin)/scale,n.AbsoluteSize/scale
    local stroke=n:FindFirstChildOfClass("UIStroke")
    local radius=n:FindFirstChildOfClass("UICorner")
    -- CASE126 is the shared layout format. Fields 18 and 19 record actual engine text bounds.
    local txt=n:IsA("TextLabel")
    local view=n:IsA("ViewportFrame")
    local gradient=n:FindFirstChildOfClass("UIGradient")
    local stops={}
    if gradient then for _,k in ipairs(gradient.Color.Keypoints) do table.insert(stops,k.Value:ToHex()) end end
    if n.BackgroundTransparency<1 or txt or view then
        count=count+1
        print("CASE126|"..table.concat({n.Name,p.X,p.Y,d.X,d.Y,n.BackgroundColor3:ToHex(),
            n.BackgroundTransparency,radius and radius.CornerRadius.Offset or 0,n.AbsoluteRotation,
            stroke and stroke.Color:ToHex() or "-",stroke and stroke.Thickness or 0,
            txt and n.TextColor3:ToHex() or "-",txt and n.TextSize or 22,txt and n.TextXAlignment.Name or "-",
            table.concat(stops,","),gradient and gradient.Rotation or 0,txt and n.ContentText or "",txt and n.TextBounds.X/scale or 0,txt and n.TextBounds.Y/scale or 0},"|"))
        if txt and n.Text~="" and not n.TextFits then print("CASE126 CHECK TEXT",n:GetFullName(),n.Text) end
    end
    if view then
        local cam=n.CurrentCamera
        print("LENS126 "..cam.FieldOfView.." "..table.concat({cam.CFrame:GetComponents()}," "))
        for _,o in ipairs(n:GetDescendants()) do
            if o:IsA("BasePart") and o.Transparency<.97 then
                local s=o.Size
                print("PART126 "..table.concat({o:IsA("Part") and not o:FindFirstChildOfClass("SpecialMesh") and o.Shape==Enum.PartType.Block and o.Parent.Name=="FieldHelmet" and "Block" or o.ClassName,o.Name,o.Color:ToHex(),o.Transparency,s.X,s.Y,s.Z,o.CFrame:GetComponents()}," "))
            end
        end
    end
    for _,child in ipairs(n:GetChildren()) do
        if child:IsA("GuiObject") then capture(child) end
    end
end
local content=book.Binding.Detail.Content
local function mode()
    bag.click(content.Greenhouse.Tag.PreviewMode.Press)
    task.wait(.2)
end
local function view() return content.Greenhouse.Plant.View_Pea end
local function checkCap()
    assert(view():FindFirstChild("CapBadge",true))
    local leaf=assert(view():FindFirstChild("CrownLeaf",true))
    assert(leaf.Transparency==0 and leaf.CFrame.X<-.7)
end
checkCap()
local function sizeCheck(d)
    local ball=assert(view():FindFirstChild("CitronPea",true))
    local core=assert(view():FindFirstChild("LimeCore",true))
    local halo=assert(view():FindFirstChild("LimeHalo",true))
    assert(ball.Material~=Enum.Material.Neon and math.abs(ball.Size.X-d*1.2)<.001)
    assert(core.Size.X/ball.Size.X<.4 and halo.Transparency>.8)
    print("BALL129",ball.ClassName,ball.Size.X,core.Size.X,halo.Transparency)
end
sizeCheck(.62)
print("BEGIN129 CAP")
capture(book)
print("CASE126 END",count)
mode()
assert(view():FindFirstChild("SteelDome",true) and view():FindFirstChild("WhiteStar",true))
assert(view():FindFirstChild("CapBadge",true).Transparency==1)
sizeCheck(1.02)
print("BEGIN129 HELMET")
capture(book)
print("CASE126 END",count)
mode()
checkCap()
bag.click(content.Controls.Effects.Toggle)
assert(not view():FindFirstChild("LimeCore",true))
checkCap()
bag.click(content.Controls.Effects.Toggle)
bag.click(content.Rank4.Pick)
assert(not view():FindFirstChild("LimeCore",true) and not content.Greenhouse.Tag:FindFirstChild("PreviewMode"))
bag.click(content.Rank5.Pick)
bag.click(content.Skin1.Press)
assert(not view():FindFirstChild("CapBadge",true) and view():FindFirstChild("LimeCore",true))
mode()
assert(view():FindFirstChild("WhiteStar",true))
print("PREVIEW129 PASS cap crest, temporary helmet, fifth rank, on/off, original skin")
task.wait(.5)
Storage.GuiCaptured:FireServer(count)
]=]
local result=test:ExecutePlayModeAsync({})
print("GUI RESULT",result)
if result==nil then task.wait(31) end
print("DONE")
