-- Decorative motion is local. Cull distant details and never move collision geometry.
local RunService = game:GetService("RunService")
local Display=require(game:GetService("ReplicatedStorage"):WaitForChild("DisplaySettings"))
local garden = workspace:WaitForChild("Garden")
local horizon = workspace:WaitForChild("Horizon")
local house = workspace:WaitForChild("SpawnHouse")
local input=game:GetService("UserInputService")
local light=input.TouchEnabled and not input.KeyboardEnabled
local effects = {
    SunlitCrown=light and 74 or 154, GardenBee=light and 0 or 72,
    HedgeSprout=light and 0 or 55, IndoorLeaf=light and 24 or 60,
    Wing=light and 80 or 180, DriftingPollen=light and 0 or 64,
    Sail=800, SailSpine=800, Butterfly=light and 80 or 180, Ripple=200, PoolRipple=160, Spray=165, Ember=140, Curtain=70,
    VergeBlade=light and 22 or 58, SpringBlade=light and 34 or 68, AppleCrown=245, MorningPetal=62, EdgeBlade=58, DryLeaf=55, GrassBlade=105, CloudPuff=1250, StampPetal=165,
}
local items = {}
local function register(p)
    if effects[p.Name]==0 then p.LocalTransparencyModifier=1 return end
    if effects[p.Name] and p:IsA("BasePart") then
        local seed=p.Position.X*.25+p.Position.Z*(p.Name=="Ember" and .43 or .04)
        -- Keep the three lobes of a cloud together during its slow drift.
        if p.Name=="CloudPuff" then seed=p.Position.Z*.04 end
        local frame=p.CFrame
        local side
        if p.Name=="Wing" then
            side=frame.UpVector.Z>0 and 1 or -1
            frame=CFrame.new(frame.X,frame.Y,frame.Z-side*.336)
            seed=frame.X*.25+frame.Z*.04
        end
        local item={frame=frame,seed=seed,side=side}
        -- Cache the actual stem-to-centre transform, including a blade's lean.
        if p.Name=="HedgeSprout" or p.Name=="IndoorLeaf" then
            item.pivot=frame*CFrame.new(0,-p.Size.Y*.44,0)
        elseif p.Name=="VergeBlade" then
            item.pivot=CFrame.new(frame.Position-frame.RightVector*(p.Size.X*.42))
        elseif p.Name=="GrassBlade" or p.Name=="EdgeBlade" or p.Name=="SpringBlade" then
            local h=p.Name=="SpringBlade" and .16 or p.Size.Y*.43
            item.pivot=CFrame.new(frame.Position-Vector3.new(0,h,0))
        end
        if item.pivot then item.leaf=item.pivot:ToObjectSpace(frame) end
        items[p]=item
    elseif p.Name=="FountainColumn" then
        local water = Instance.new("Sound")
        water.SoundId="rbxasset://sounds/action_swim.mp3"
        water.Volume=.085
        water.PlaybackSpeed=.76
        water.Looped=true
        water.RollOffMaxDistance=57
        water.Parent=p
        water:Play()
    elseif p.Name=="ChimneyFlue" then
        local smoke = Instance.new("Smoke")
        smoke.Color=Color3.fromRGB(239,232,209)
        smoke.Opacity=.12
        smoke.RiseVelocity=4
        smoke.Size=4
        smoke.Parent=p
    end
end
for _,model in ipairs({garden,house,horizon}) do
    for _,p in ipairs(model:GetChildren()) do register(p) end
    model.ChildAdded:Connect(register)
    model.ChildRemoved:Connect(function(p) items[p]=nil end)
end
-- Allocate a striped abdomen and wings only the first time a visitor comes
-- near a bee. Parts are parented to the original so streaming reclaims them.
local function beeWings(body)
    local function piece(name,size,tint)
        local p=Instance.new("Part")
        p.Name,p.Size,p.Color=name,size,tint
        p.Anchored,p.CastShadow,p.CanCollide,p.CanQuery,p.CanTouch=true,false,false,false,false
        p.Material=Enum.Material.SmoothPlastic
        Instance.new("SpecialMesh",p).MeshType=Enum.MeshType.Sphere
        p.Parent=body
        return p
    end
    local wing=piece("WingL",Vector3.new(.18,.035,.21),Color3.fromRGB(198,235,228))
    local other=wing:Clone()
    other.Name,other.Parent="WingR",body
    return {piece("Band",Vector3.new(.08,.194,.2),Color3.fromRGB(83,55,39)),wing,other}
end
local elapsed, lastFrame = 0, 0
RunService.Heartbeat:Connect(function(dt)
    elapsed=elapsed+dt
    local cam=workspace.CurrentCamera
    if not cam or elapsed-lastFrame < (light and 1/18 or 1/30) then return end
    lastFrame=elapsed
    local pos=cam.CFrame.Position
    for part,v in pairs(items) do
        local name=part.Name
        local base=v.frame
        local hidden=(Display.sparse or Display.reduce) and (name=="DriftingPollen" or name=="MorningPetal" or name=="GardenBee")
        if not hidden and effects[name] and (base.Position-pos).Magnitude < effects[name] then
            local t=elapsed+v.seed
            if name=="GardenBee" then
                part.CFrame=base*CFrame.new(.66*math.sin(1.55*t),.23*math.sin(3*t)+.11*math.cos(9*t),.72*math.cos(.9*t))*CFrame.Angles(0,-t*.8,.32*math.cos(3*t))
                part.Transparency=.03
                v.bee=v.bee or beeWings(part)
                local flap=.55+.37*math.sin(t*28)
                v.bee[1].CFrame=part.CFrame
                v.bee[1].Transparency=0
                for side=-1,1,2 do
                    local wing=v.bee[side==-1 and 2 or 3]
                    wing.CFrame=part.CFrame*CFrame.new(0,.061,0)*CFrame.Angles(-flap*side,0,0)*CFrame.new(0,0,.093*side)
                    wing.Transparency=.34
                end
            elseif name=="SunlitCrown" then
                local wind=Display.reduce and 0 or math.sin(1.36*elapsed+base.X*.34+base.Z*.2)
                part.CFrame=base*CFrame.new(wind*.092,0,0)*CFrame.Angles(0,0,.034*wind)
            elseif name=="Sail" or name=="SailSpine" then
                part.CFrame=base*CFrame.Angles(0,0,elapsed*.52)
            elseif name=="Butterfly" or name=="Wing" then
                part.CFrame=base*CFrame.new(2.7*math.sin(.62*t),.74*math.sin(1.83*t),1.9*math.cos(.62*t))*CFrame.Angles(0,.62*t,.38*math.sin(10*t))
                if v.side then
                    part.CFrame=part.CFrame*CFrame.Angles(v.side*(.33+.63*math.sin(10*t)),0,0)*CFrame.new(0,0,.336*v.side)
                end
            elseif name=="DriftingPollen" then
                part.CFrame=base*CFrame.new(math.cos(t),.69*math.sin(t*1.55),.72*math.sin(t))
                part.Transparency=.80+.08*math.sin(t*.94)
            elseif v.pivot then
                -- Rotate about the root so both leaves bend together without detaching.
                local phase=elapsed*1.42+base.X*.34+base.Z*.20
                local wind=Display.reduce and 0 or .7*math.sin(phase)+.3*math.sin(phase*1.7+elapsed*.45)
                part.CFrame=v.pivot*CFrame.Angles(.045*wind,0,.12*wind)*v.leaf
            elseif name=="MorningPetal" then
                -- One short arc every few seconds. Fade before returning to the flower.
                local phase=((elapsed+v.seed*2.7)%8.4)/2.55
                if phase<1 then
                    local arc=math.sin(math.pi*phase)
                    part.CFrame=base*CFrame.new(.48*math.sin(phase*6.28),.88*arc-.59*phase,2.6*phase-1.3)
                        *CFrame.Angles(phase*5.4,phase*6.9,arc)
                    part.Transparency=1-.78*math.min(1,arc*2.3)
                elseif part.Transparency<1 then part.Transparency=1 end
            elseif name=="DryLeaf" then
                -- A brief gust, then settle back on the same margin.
                local gust=math.max(0,math.sin(.74*t))^10
                part.CFrame=base*CFrame.new(.44*gust,.29*gust,0)*CFrame.Angles(.54*gust,.86*gust,0)
            elseif name=="Spray" then
                part.Transparency=.21+.14*math.sin(t*6)
            elseif name=="Ember" then
                local speed=Display.reduce and 2 or 8
                part.CFrame=base*CFrame.new(0,.24*math.sin(speed*t),0)*CFrame.Angles(0,0,.14*math.sin(speed*.625*t))
            elseif name=="Curtain" then
                local half=part.Size.Y*.5
                part.CFrame=base*CFrame.new(0,half,0)*CFrame.Angles(.031*math.sin(1.3*t),0,0)*CFrame.new(0,-half,0)
            elseif name=="PoolRipple" then
                part.CFrame=base*CFrame.new(.18*math.sin(t),0,.43*math.cos(.78*t))
                part.Transparency=.32+.21*math.sin(1.7*t)
            elseif name=="Ripple" then
                part.CFrame=base*CFrame.new(.62*math.sin(t),0,0)
                part.Transparency=.4+.32*math.sin(1.5*t)
            elseif name=="CloudPuff" then
                part.CFrame=base*CFrame.new(30*math.sin(.018*elapsed),0,0)
            elseif name=="StampPetal" then
                part.Transparency=.13+.12*math.sin(3*elapsed)
            else
                part.CFrame=base*CFrame.Angles(0,0,(name=="AppleCrown" and .024 or .10)*math.sin(t*1.08))
            end
        elseif (name=="MorningPetal" or name=="DriftingPollen" or name=="GardenBee") and part.Transparency<1 then
            part.Transparency=1
            if v.bee then for _,p in ipairs(v.bee) do p.Transparency=1 end end
        end
    end
end)
