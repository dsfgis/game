-- One image and one shallow, non-interactive cover per court. Leave the authored
-- grass, foliage and paving usable on devices without editable image support.
local assets=game:GetService("AssetService")
local garden=workspace:WaitForChild("Garden")
local art=game:GetService("ReplicatedStorage"):WaitForChild("Meadow")
local width,height=896,640

local function makeCover()
    local palette=art:WaitForChild("Palette").Value
    local rgba={}
    for i=1,#palette,6 do
        local r=tonumber(palette:sub(i,i+1),16)
        local g=tonumber(palette:sub(i+2,i+3),16)
        local b=tonumber(palette:sub(i+4,i+5),16)
        rgba[42+(i-1)/6]=r+g*256+b*65536+0xff000000
    end
    local image=assert(assets:CreateEditableImage({Size=Vector2.new(width,height)}),"image budget")
    local strip=buffer.create(width*64*4)
    for band=0,height/64-1 do
        local raw=art:WaitForChild("Band"..band).Value
        assert(#raw==width*64,"incomplete meadow")
        for k=1,#raw do
            buffer.writeu32(strip,(k-1)*4,rgba[string.byte(raw,k)])
        end
        image:WritePixelsBuffer(Vector2.new(0,band*64),Vector2.new(width,64),strip)
        task.wait()
    end
    local cover=Instance.new("Part")
    cover.Name="MeadowCover"
    cover.Anchored,cover.CanCollide,cover.CanTouch,cover.CanQuery,cover.CastShadow=true,false,false,false,false
    cover.Material=Enum.Material.SmoothPlastic
    cover.Color=Color3.fromRGB(115,186,80)
    local decal=Instance.new("Decal")
    decal.Name="MownGrass"
    decal.Face=Enum.NormalId.Top
    decal.TextureContent=Content.fromObject(image)
    decal.Parent=cover
    return cover
end

local ok,template=pcall(makeCover)
if not ok then
    warn("PlantDuel: using the tiled lawn",template)
    -- The same cool underpainting on clients without image memory.
    local function fallback(part)
        if part.Name=="LawnCheck" or part.Name=="SwardPatch" then
            local c=part.Color
            part.Color=Color3.new(.84*c.R,.954*c.G,math.min(1,c.B+.035))
        end
    end
    garden.ChildAdded:Connect(fallback)
    for _,p in ipairs(garden:GetChildren()) do fallback(p) end
    return
end
local function register(part)
    if part.Name=="DuelBounds" and not part:FindFirstChild("MeadowCover") then
        local layer=template:Clone()
        layer.Size=Vector3.new(part.Size.X,.016,part.Size.Z)
        -- The authored lawn surface is .16 below the aim plane. Leave all
        -- markings, flowers and short grass above the printed ground.
        layer.CFrame=part.CFrame*CFrame.new(0,-.163,0)
        layer.Parent=part
    elseif part.Name=="SwardPatch" then
        part.LocalTransparencyModifier=1
    end
end
garden.ChildAdded:Connect(register)
for _,part in ipairs(garden:GetChildren()) do register(part) end
