-- Cosmetic pieces are parented to the seed or impact that owns their lifetime.
local Display=require(game:GetService("ReplicatedStorage"):WaitForChild("DisplaySettings"))
local Elements={}
local vec,rgb,move,turn=Vector3.new,Color3.fromRGB,CFrame.new,CFrame.Angles
local neon=Enum.Material.Neon
local sin,cos=math.sin,math.cos
Elements.palette={
    ice={body=rgb(125,217,245),shade=rgb(30,148,232),rim=rgb(90,205,244),hot=rgb(162,226,239),
        cue="freeze",punch=.044,span=.072},
    flame={body=rgb(184,62,32),shade=rgb(89,30,22),rim=rgb(247,104,43),hot=rgb(250,167,72),
        cue="burn",punch=.067,span=.094},
    blue={body=rgb(44,67,158),shade=rgb(19,24,76),rim=rgb(47,118,255),hot=rgb(106,192,243),
        cue="blueBurn",punch=.089,span=.119},
}

local function chip(parent,color)
    local p=Instance.new("WedgePart")
    p.Name="IceShard"
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Material=Enum.Material.SmoothPlastic
    p.Color=color
    p.Transparency=1
    p.Parent=parent
    return p
end

function Elements.attach(shot,element,sphere)
    local c=Elements.palette[element]
    if not c then return end
    shot.element=element
    shot.body.Color,shot.cap.Color,shot.crown.Color=c.body,c.shade,c.body:Lerp(c.hot,.35)
    shot.glint.Color,shot.spark.Color=c.hot,c.hot
    local ice=element=="ice"
    local function glow(name,color)
        local p=sphere(shot.part,name,vec(.1,.1,.1),color)
        p.Material=name=="Aura" and neon or Enum.Material.SmoothPlastic
        p.Transparency=1
        return p
    end
    shot.halo=glow("Aura",c.rim)
    shot.stream=glow(ice and "ColdMist" or "FlameCore",c.hot)
    shot.bits={}
    for i=1,Display.count(ice and 3 or 5) do
        local color=i%2==1 and c.rim or c.hot
        shot.bits[i]=ice and chip(shot.part,color) or glow("FlameTongue",color)
    end
end

-- Local +Z is behind the pea. A short crystalline wake distinguishes ice
-- from blue fire, whose white centre trails into flickering cobalt tongues.
function Elements.fly(s,path,t)
    local d=s.diameter
    local ice=s.element=="ice"
    local rise=math.min(1,t/.052)
    local opacity=rise*Display.trail
    local phase=t*(Display.reduce and 8 or 23)+s.spin
    local size=d*((ice and 1.1 or 1.28)+.045*sin(phase))
    s.halo.Size=vec(size,size,size)
    s.halo.CFrame=path
    s.halo.Transparency=1-Display.trail*(ice and .26 or .42)
    local width=(ice and .49 or .84)*d
    s.stream.Size=vec(width,width,.12+d*rise*(ice and 1.17 or 1.69))
    s.stream.CFrame=path*move(0,0,d*(.36+.33*rise))
    s.stream.Transparency=1-opacity*(ice and .44 or .83)
    for i,p in ipairs(s.bits) do
        local a=i*2.4+phase*.19
        local k=(t*(ice and 6.8 or 9.1)+i*.37)%1
        local r=(.27+.14*k)*d
        if ice then
            p.Size=vec(.09,.16,.24)*d
            p.CFrame=path*move(r*cos(a),r*sin(a),d*(.34+1.24*k))*turn(.23*sin(a),.19*cos(a),a)
            p.Transparency=1-opacity*(1-k*k)
        else
            local length=d*(.82+.38*sin(phase+i))*(1-.38*k)
            local w=d*(.42-.30*k)
            p.Size=vec(w,w,length)
            p.CFrame=path*move(r*cos(a),r*sin(a)+.22*k*k,d*(.41+1.32*k))*turn(-.32*k,.14*cos(a),a)
            p.Transparency=1-opacity*(.91-.82*k*k)
        end
    end
end

function Elements.burst(root,center,e,sphere)
    local c=Elements.palette[e.element]
    local ice=e.element=="ice"
    local folder=Instance.new("Folder")
    folder.Name=ice and "FrostBreak" or e.element=="blue" and "BlueFlare" or "FireBloom"
    folder.Parent=root
    local function spark(name,color)
        local p=sphere(folder,name,vec(.1,.1,.1),color)
        p.Transparency=1
        return p
    end
    local direction=vec(e.nx or 1,0,e.ny or 0)
    local side=vec(-direction.Z,0,direction.X)
    local fx={folder=folder,center=center,ice=ice,outer=e.element=="flame" and rgb(219,72,42),scale=e.boosted and 1.22 or 1,
        bits={},duration=ice and .32 or e.element=="blue" and .314 or .257}
    for i=1,Display.count(ice and 5 or 6) do
        local a=i*2.4+e.id
        local hot=i%3==1
        local color=hot and c.hot or c.rim
        local part=ice and chip(folder,color) or spark(i<3 and "Flare" or "Ember",color)
        local speed=ice and 8.6 or i<5 and 3.1 or 6.1
        if e.element=="blue" and i>=5 then speed=speed*1.21 end
        local velocity=(side*cos(a)+vec(0,sin(a),0)-direction*(.24+.57*cos(2*a)))*speed
        if not ice then velocity=velocity+vec(0,4.2,0) end
        fx.bits[i]={part=part,v=velocity,color=color,angle=a,life=fx.duration*(.68+.32*(i%4)/3)}
    end
    if e.thawed then
        fx.steam={}
        for i=1,Display.count(3) do fx.steam[i]=spark("Steam",rgb(224,242,255)) end
    end
    return fx
end

function Elements.draw(fx,age,peak)
    local t=age/fx.duration
    if t>=1 then
        fx.folder:Destroy()
        return false
    end
    local ice=fx.ice
    for i,bit in ipairs(fx.bits) do
        local u=math.min(1,age/bit.life)
        local p=bit.part
        local pos=fx.center+bit.v*(age*(1-.32*u)*fx.scale)
        if ice then
            pos=pos-vec(0,18*age*age,0)
            p.Size=vec(.21,.28,.35)*((1-.67*u)*fx.scale)
            p.CFrame=CFrame.lookAt(pos,pos+bit.v)*turn(3*u,0,bit.angle+2*u)
        else
            local w=i<3 and .39 or .18
            if fx.outer then
                p.Color=bit.color:Lerp(fx.outer,u*.85)
            elseif i>=5 then
                p.Color=bit.color:Lerp(rgb(163,219,247),.16*peak*(1-u)^3)
            end
            pos=pos+vec(.14*sin(14*age+bit.angle),6*age*age,0)
            p.Size=vec(w,w*(i<3 and 1.29 or 1.13),w)*((1-.82*u)*fx.scale)
            p.CFrame=move(pos)*turn(.22*sin(bit.angle),0,.48*cos(bit.angle+u))
        end
        p.Transparency=1-(ice and .89 or Display.trail)*(1-u^2)
    end
    for i,p in ipairs(fx.steam or {}) do
        p.Size=vec(1,.79,1)*(.35+1.09*t)
        p.CFrame=move(fx.center+vec((i-2)*(.41+t),t*(1.5+i*.21),0))
        p.Transparency=.55+.45*t
    end
    return true
end
return Elements
