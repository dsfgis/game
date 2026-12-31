-- Client-only light and afterimages for a rank-five pea. World-space pixels
-- share small, locally generated textures. Nothing is uploaded.
local storage=game:GetService("ReplicatedStorage")
local Display=require(storage:WaitForChild("DisplaySettings"))
local Combat=require(storage:WaitForChild("Combat"))
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local min,max,sqrt,sin,cos,abs,pi=math.min,math.max,math.sqrt,math.sin,math.cos,math.abs,math.pi
local FX={}
local lemon,cream,lime=rgb(255,246,74),rgb(255,253,217),rgb(199,251,41)
local function clamp(x) return min(1,max(0,x)) end
local function ease(x)
    x=clamp(x)
    return x*x*(3-2*x)
end
local function peak(x) return min(1,Display.peak)*x end
local function between(a,b,x) return a+(b-a)*x end

-- Separate the luminous surface from the scene's lighting and bloom. The
-- camera-facing layer is occluded by the court, plants and the muzzle.
local maps={}
local function paint(kind,n)
    local img=assert(game:GetService("AssetService"):CreateEditableImage({Size=Vector2.new(n,n)}))
    local pixels=buffer.create(n*n*4)
    for j=0,n-1 do
        local y=(j+.5)*2/n-1
        for i=0,n-1 do
            local x=(i+.5)*2/n-1
            local r=sqrt(x*x+y*y)
            local red,green,blue,alpha=255,255,255,0
            if kind=="Sun" then
                local k=sqrt((x+.057)^2+(y+.026)^2)
                local white=1-ease((k-.067)/.258)
                local gold=1-ease((r-.28)/.253)
                red=between(191,255,gold)
                green=243+10*white
                blue=32+31*gold+148*white
                alpha=.52*(1-ease((r-.31)/.226))+.35*(1-ease((r-.33)/.67))+.13*white
            elseif kind=="FrostVapor" then
                -- Curled, torn edges for cold air. Each patch is moved
                -- independently around the feet, muzzle and crystal fan.
                local bend=.159*sin(3.26*x+.28)+.091*sin(6.95*x+1.8)
                local width=.617-.126*x+.128*sin(5.8*x-.632)
                local z=(y-bend)/width
                local radius=sqrt(x*x+z*z)
                local density=.714+.134*sin(x*11.71+z*3.49)+.091*cos(z*8.43-x*6.3)
                local edge=abs(z+.252+.163*cos(4.13*x))
                local thread=(1-ease(edge/.176))^1.39*(1-ease(abs(x)))
                alpha=.89*density*(1-ease(radius))^.839+.373*thread
                red,green=211+44*(1-ease(edge)),237+18*thread
            elseif kind=="FruitVeil" then
                -- A tinted, soft rim behind the opaque shell. The palest
                -- part is at the edge, so it does not wash out the spiral.
                alpha=(.27+.73*ease((r-.27)/.205))*(1-ease((r-.43)/.57))^1.75
            elseif kind=="SugarRim" then
                alpha=ease((r-.54)/.14)*(1-ease((r-.702)/.283))^2
            elseif kind=="SwirlPrint" or kind=="MintPrint" then
                local phase=math.atan2(y,x)
                local ring=kind=="MintPrint" and 5*(phase+.72*r) or phase+11.4*r
                local ribbon=ease((cos(ring)+.47)/1.18)
                alpha=(.11+.62*ribbon+.23*ease((r-.74)*6))*(1-ease((r-.79)*4.8))
            elseif kind=="Ring" then
                alpha=(1-ease(abs(r-.77)/.177))*(.7+.29*cos(2.3*x+1.7*y))
            else
                alpha=(1-ease(r))^1.48
            end
            local offset=(j*n+i)*4
            buffer.writeu8(pixels,offset,red+.5)
            buffer.writeu8(pixels,offset+1,green+.5)
            buffer.writeu8(pixels,offset+2,blue+.5)
            buffer.writeu8(pixels,offset+3,255*clamp(alpha)+.5)
        end
    end
    img:WritePixelsBuffer(Vector2.zero,Vector2.new(n,n),pixels)
    maps[kind]={image=img,content=Content.fromObject(img)}
end
-- Keep the vertex-coloured mesh and translucent hardware fallback on clients
-- that cannot allocate an EditableImage. Never bake during a volley.
for _,k in ipairs({"Sun","Mist","Ring","FruitVeil","SugarRim","SwirlPrint","MintPrint"}) do
    if not pcall(paint,k,k=="Mist" and 64 or 96) then break end
end
local mistPrepared=false
function FX.prepareFrost()
    if mistPrepared then return end
    mistPrepared=true
    if not pcall(paint,"FrostVapor",112) then maps.FrostVapor=maps.Mist end
end
local function sprite(anchor,kind,name,d,color)
    local map=maps[kind]
    if not map then return end
    local gui=Instance.new("BillboardGui")
    gui.Name,gui.AlwaysOnTop,gui.LightInfluence,gui.Enabled=name,false,0,false
    gui.Adornee,gui.Size=anchor,UDim2.fromScale(d,d)
    local face=Instance.new("ImageLabel")
    face.Name,face.BackgroundTransparency,face.BorderSizePixel="Light",1,0
    face.Position,face.AnchorPoint=UDim2.fromScale(.5,.5),Vector2.new(.5,.5)
    face.Size,face.ImageColor3=UDim2.fromScale(1,1),color or rgb(255,255,255)
    face.ImageContent=map.content
    face.Parent,gui.Parent=gui,anchor
    return {gui=gui,face=face,base=d}
end
local function show(s,x,y,angle,weight)
    if not s then return end
    local on=weight>.002
    if s.on~=on then s.gui.Enabled=on s.on=on end
    if not on then return end
    s.face.ImageTransparency=1-clamp(weight)
    s.face.Rotation=-math.deg(angle)
    s.face.Size=UDim2.fromScale(x/s.base,y/s.base)
end
local function planePose(cam,axis)
    local v=cam:VectorToObjectSpace(axis)
    return math.atan2(v.Y,v.X),sqrt(v.X*v.X+v.Y*v.Y)
end
local function shade(shot,sphere,name,color)
    local p=sphere(shot.part,name,V(.1,.1,.1),color)
    p.Transparency=1
    return p
end
local function pool(shot,d)
    local p=Instance.new("Part")
    p.Name,p.Anchored,p.Transparency="CitronBounce",true,1
    p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
    p.Size=V(2.24*d,.012,1.88*d)
    p.Parent=shot.part
    local tex=Instance.new("Decal")
    tex.Name,tex.Face,tex.Color3="LightPool",Enum.NormalId.Top,lemon
    tex.TextureContent,tex.Transparency=maps.Mist.content,1
    tex.Parent=p
    return {root=p,image=tex}
end
function FX.bloom(root,anchor,tint)
    local glow=sprite(anchor,"Mist","FruitBloom",5,tint)
    local foot
    if maps.Mist and not Display.sparse then
        foot=pool({part=root},1.91)
        foot.image.Color3=tint
    end
    return glow,foot
end
FX.glow=show
FX.sprite=sprite
function FX.track(shot,s,sphere)
    local tint=shot.fifth.candy and shot.fifth
    local lemon,lime,cream=tint and tint.lime or lemon,tint and tint.edge or lime,tint and tint.white or cream
    local d=shot.diameter
    shot.rapid=s.burst~=nil and s.burst~=false
    shot.helper=s.squad and s.squad<Combat.peaSquad.count
    shot.tail.Color,shot.tip.Color=lemon,lime
    shot.tail.Transparency,shot.tip.Transparency=1,1
    if tint then
        if tint.powered or shot.heart then
            shot.flare=sprite(shot.ink,"FruitVeil","SugarGlow",d*2.24,tint.mist)
            shot.innerBloom=sprite(shot.ink,"SugarRim","SugarSheen",d*1.54,tint.glow)
            tint.fx.wake(shot)
        end
    else shot.flare=sprite(shot.ink,"Sun","LemonGradient",d*2.7) end
    if shot.flare then
        -- Seat the gradient on the camera-facing side of the curved shell.
        local anchor=Instance.new("Attachment")
        anchor.Name,anchor.Parent="GradientSeat",shot.ink
        shot.flare.anchor=anchor
        shot.flare.gui.Adornee=anchor
    end
    if maps.Mist and not Display.sparse and not shot.helper and (not tint or tint.powered or shot.heart) then
        shot.pool=pool(shot,d)
        shot.pool.image.Color3=lemon
    end
    local w={samples={},count=0,puffs={}}
    shot.wake=w
    -- Keep a short fixed buffer, even at high render rates. No parts or
    -- textures get created as the projectile travels or changes direction.
    for j=1,24 do w.samples[j]={} end
    local fruit=tint and (tint.powered or shot.heart)
    local n=Display.sparse and 2 or shot.helper and 3 or fruit and 4 or 5
    for j=1,n do
        local p=j==1 and shot.tail or j==n and shot.tip or shade(shot,sphere,"TrailMist",lemon)
        local color=cream:Lerp(lemon,(j-1)/(n-1)*.83)
        if fruit then color=tint.glow:Lerp(tint.lime,(j-1)/(n-1)*.78) end
        p.Color=color
        w.puffs[j]={p=p,glow=sprite(p,"Mist","WakeLight",2*d,color)}
    end
    if not tint and not Display.reduce and not Display.sparse then
        shot.wisps={}
        for j=1,2 do
            shot.wisps[j]=shade(shot,sphere,"Slipstream",j==1 and cream or lemon)
        end
        if not shot.helper then shot.hairline=shade(shot,sphere,"Gust",lime) end
    end
end
local function history(w,t,pos)
    local s=w.samples
    if w.count>0 and (t<s[1].t or t-s[1].t>.115) then w.count=0 end
    if w.count==0 or t>w.last+.003 then
        w.last=t
        w.count=min(#s,w.count+1)
        local spare=s[w.count]
        for j=w.count,2,-1 do s[j]=s[j-1] end
        s[1]=spare
    end
    s[1].t,s[1].p=t,pos
end
-- Insert the real rail point between render samples. The old trail is left
-- on the incoming side, and only the new tail points down the reflected path.
local function record(shot,t,pos)
    local w=shot.wake
    local old=w.samples[1]
    if shot.corner and shot.sparkAt==t and w.count>0 and t>old.t then
        local before=(shot.corner-old.p).Magnitude
        local after=(pos-shot.corner).Magnitude
        history(w,old.t+(t-old.t)*before/max(.001,before+after),shot.corner)
    end
    history(w,t,pos)
end
local function sample(w,t)
    local s=w.samples
    if t>=s[1].t then return s[1].p end
    for j=2,w.count do
        local p,q=s[j-1],s[j]
        if q.t<=t then return q.p:Lerp(p.p,clamp((t-q.t)/max(.0001,p.t-q.t))) end
    end
    return s[w.count].p
end
-- Reuse the rail-aware samples for Double's independent elemental artwork.
FX.record=record
FX.sample=sample
local function wisp(w,p,t,cam,d,j,life,force,seed)
    local q=t*(j==2 and 21 or 28)+seed+j*2.7
    local k=.5+.5*sin(q)
    local dist=(j==1 and .74 or j==2 and .94 or .59)*life
    local a=sample(w,t-dist*(.52+.17*k))
    local b=sample(w,t-dist*(.98+.15*cos(q)))
    local v=b-a
    local len=v.Magnitude
    local side=cam.ZVector:Cross(v)
    if force<.01 or len<.07*d or side.Magnitude<.001 then p.Transparency=1 return end
    local h=(j==1 and 1 or -1)*d*((j==3 and .17 or .39)+.044*sin(q*.59))
    local opacity=j==3 and .16*max(0,cos(q))^5 or (.26+.41*k)
    local pos=(a+b)*.5+side.Unit*h
    p.CFrame=CFrame.lookAt(pos,pos+v)
    p.Size=V(.047*d,.045*d,len*(1.09+.14*k))
    p.Transparency=1-force*opacity
end
-- An ultimate's two coils follow different sides of the same curved track.
-- Sample the segment tangent locally so the helix cannot whip through a wall.
function FX.coil(shot,t,f,a,r)
    local w=shot.wake
    local age=min(t-w.samples[w.count].t,shot.heart and .088 or .06)
    local at=t-age*(.16+.84*f)
    local center=sample(w,at)
    local dir=sample(w,at+.006)-sample(w,at-.006)
    if dir.Magnitude<.0001 then return center end
    local frame=CFrame.lookAt(center,center+dir)
    return frame:PointToWorldSpace(V(r*cos(a),r*sin(a),0))
end
function FX.trail(shot,cam,t,pos)
    local w,d=shot.wake,shot.diameter
    if not w then return end
    record(shot,t,pos)
    local compact=shot.rapid or shot.helper
    local available=t-w.samples[w.count].t
    local life=min(available,shot.heart and .070 or compact and .044 or .064)
    if shot.fifth.candy then
        if not shot.heart and not shot.fifth.powered then life=min(life,.024)
        else
            -- Measure from the back of the sphere. Include its half radius
            -- in the sampling window. The last sample is nearly transparent.
            local speed=Combat.shotSpeed*Combat.studsPerUnit
            local span=shot.heart and 1.73 or compact and 1.16 or 1.368
            life=min(available,d*span/speed,.205)
        end
    end
    local force=Display.trail*ease(life/.039)*(compact and .79 or 1)
    local motion=Display.reduce and 0 or force
    if shot.fifth.candy then
        if shot.rapid or shot.helper then motion=motion*.68 end
        shot.fifth.fx.trail(shot,cam.Rotation,t,life,sample,motion)
    end
    local candy=shot.fifth.candy and (shot.fifth.powered or shot.heart)
    local n=#w.puffs
    for j,a in ipairs(w.puffs) do
        local f=(j-.5)/n
        local p=sample(w,t-life*f)
        local dir=sample(w,t-life*max(0,f-.54/n))-sample(w,t-life*min(1,f+.54/n))
        local len=dir.Magnitude
        local yaw,across=0,0
        if len>.0001 then yaw,across=planePose(cam,dir/len) end
        local width=d*(1.15-.72*f)*(shot.heart and 1.22 or 1)
        if candy then width=d*(1.24-.51*f-.46*f*f) end
        local long=width+min(.66*d,len*1.45)*across
        local amount=motion*(1-f*.64)*clamp(len/max(.001,d*.074))
        if candy then amount=amount*(1.22-.83*f)*(shot.heart and .74 or 1) end
        if Display.reduce then amount=j==1 and .10*clamp(len/(.16*d)) or 0 end
        local part=a.p
        part.CFrame=len>.0001 and CFrame.lookAt(p,p+dir) or C(p)
        part.Size=V(width*.63,width*.63,.57*long)
        part.Transparency=1-clamp(amount*(a.glow and (candy and .09 or .17) or .57))
        show(a.glow,long*(candy and 1.22 or 1.39),width*(candy and 1.29 or 1.05),yaw,amount*(candy and 1.43 or 1.20))
    end
    if shot.wisps then
        for j,p in ipairs(shot.wisps) do
            wisp(w,p,t,cam,d,j,life,Display.sparse and 0 or motion,shot.spin)
        end
        if shot.hairline then wisp(w,shot.hairline,t,cam,d,3,life,Display.sparse and 0 or motion,shot.spin) end
    end
    if shot.pool then
        local pool=shot.pool
        -- A broad wash behind the darker contact patch, not a point light
        -- per projectile. Never brighten the whole arena on a burst.
        pool.root.CFrame=C(pos.X,shot.ground+.018,pos.Z)
        local weight=shot.heart and .34 or compact and .12 or .24
        if candy then weight=weight*.70 end
        pool.image.Transparency=1-(Display.sparse and 0 or peak(weight)*ease(t/.05))
    end
end

-- Scale every visible shell in the same local frame, including glints. A
-- late snapshot never gets an artificial squeeze in the middle of flight.
function FX.body(shot,cam,t,pos)
    local d=shot.diameter
    local yaw,view=planePose(cam,shot.axis)
    local age=shot.sparkAt and t-shot.sparkAt or math.huge
    local eject=not shot.late and (shot.crossed or 0)==0
    local load=eject and 1-ease(t/.032) or 0
    local throw=eject and ease(t/.018)*(1-ease((t-.024)/.05)) or 0
    local hit=1-ease(age/.036)
    local spring=ease(age/.025)*(1-ease((age-.041)/.045))
    local x=1+view*(.036+.214*throw-.183*load-.234*hit+.138*spring)
    local y=1-.10*throw-.197*load+.167*hit-.058*spring
    if Display.reduce then x,y,yaw=1,1,0 end
    local sx,sy=d*x,d*y
    shot.body.Size=V(sx,sy,sy)
    local cf=C(pos)*cam.Rotation*A(0,0,yaw)
    shot.body.CFrame=cf
    shot.ink.Size=V(1.029*sx,1.029*sy,.074*sy)
    shot.ink.CFrame=cf*C(0,0,-.105*sy)
    if shot.flare then
        shot.flare.anchor.Position=V(0,0,(shot.fifth.candy and -.1 or .66)*sy)
        local weight=.68+peak(.135+.08*throw+.063*hit)
        if shot.fifth.candy then
            local k=(shot.rapid or shot.helper) and .60 or shot.heart and .81 or 1
            local r=d*(x+2*y)/3
            local pulse=Display.reduce and 0 or .018*sin(12*t)+.106*throw+.063*hit
            local outer=(2.071+pulse)*r
            show(shot.flare,outer,outer,0,peak(.51+.18*throw+.13*hit)*k)
            show(shot.innerBloom,1.428*r,1.428*r,0,peak(.634+.137*throw+.18*hit)*k)
        else show(shot.flare,1.99*sx,1.99*sy,yaw,weight) end
    end
    shot.fifth.spin(shot,cf,d,t,x,y)
end

-- One rig per actor. The loaded pellet stays inside the hollow lip until
-- hand-off to the tracked shot. A muzzle pulse survives a point-blank hit.
local function makeMuzzle(u,sphere)
    local lemon,cream=u.candy and u.candy.lime or lemon,u.candy and u.candy.white or cream
    local root=Instance.new("Folder")
    root.Name,root.Parent="CitronMuzzle",u.root
    local m={root=root,chips={}}
    local function piece(name,color)
        local p=sphere(root,name,V(.05,.05,.05),color)
        p.Transparency=1
        return p
    end
    m.seed=piece("PeaInThroat",lemon)
    m.shine=sprite(m.seed,u.candy and "Mist" or "Sun","ChamberLight",2,u.candy and lemon or nil)
    m.lip=piece("LipGlow",cream)
    m.hot=sprite(m.lip,"Mist","ExitLight",2.5,lemon)
    m.lamp=Instance.new("PointLight")
    m.lamp.Name,m.lamp.Color,m.lamp.Shadows="MuzzleBounce",u.candy and lemon or rgb(255,241,105),false
    m.lamp.Enabled,m.lamp.Parent=false,m.lip
    if not Display.sparse then
        m.air=piece("AirAnchor",cream)
        m.ring=sprite(m.air,"Ring","PressureWave",3.2,u.candy and u.candy.glow or rgb(251,255,205))
        m.cheek=piece("CheekAnchor",cream)
        if not u.candy then m.warm=sprite(m.cheek,"Mist","CheekPressure",2.66,rgb(255,102,45)) end
        for j=1,4 do m.chips[j]=piece("LemonFleck",j%2==1 and cream or lemon) end
    end
    return m
end
function FX.clear(u)
    if u.muzzleFX then u.muzzleFX.root:Destroy() u.muzzleFX=nil end
end
function FX.muzzle(u,now,sphere)
    local lip=u.muzzle
    if not u.fifth or not lip or u.departed or u.showPose or u.finished or u.life<=0 or
        u.shotBlocked or u.chilled or Display.reduce or Display.peak<=0 then
        FX.clear(u)
        return
    end
    local rig=u.rig.stroke
    if not rig then return end
    local age=u.fire and now-u.fire or math.huge
    local t=age/(u.goldShot and .223 or u.rapidShot and .105 or .158)
    local press=u.flush and u.flush/16 or 0
    -- Squad.focus already renders its own orb until the final shot.
    local charge=not u.summoning and rig.fill or 0
    local idle=charge<=0 and t>=1 and press==0
    if idle and (not u.muzzleFX or u.muzzleFX.idle) then return end
    local m=u.muzzleFX or makeMuzzle(u,sphere)
    u.muzzleFX,m.idle=m,idle
    local light=peak(1)
    local cam=workspace.CurrentCamera.CFrame
    local exit=lip.CFrame*C(lip.Size.X*.47,0,0)
    local radius=min(lip.Size.Y,lip.Size.Z)
    local size=min(2*Combat.shotRadius*Combat.studsPerUnit*u.fifth.scale,radius*.67)
    if charge>0 then
        local d=size*(.14+.72*charge)
        m.seed.CFrame=exit*C((-.29+.222*charge)*lip.Size.X,0,0)
        m.seed.Size=V(d*.82,d,d)
        m.seed.Transparency=1-charge*.94
        if u.candy then m.seed.Color=u.candy.lime:Lerp(u.candy.glow,charge*.48) end
        show(m.shine,1.54*d,1.54*d,0,light*charge*.94)
    else
        m.seed.Transparency=1
        show(m.shine,0,0,0,0)
    end
    local power=u.goldShot and 1.38 or u.rapidShot and .69 or 1
    local kick=(1-ease(t/.82))*power
    local heat=light*max(charge*.64,kick)
    local yaw=planePose(cam,exit.RightVector)
    m.lip.CFrame=exit*C(-.062,0,0)
    m.lip.Size=V(.151,.60*radius,.60*radius)
    m.lip.Transparency=1-.35*heat
    m.lamp.Range=u.goldShot and 3.95 or 3.08
    m.lamp.Brightness=1.32*heat
    m.lamp.Enabled=heat>.035 and not Display.sparse
    show(m.hot,radius*.86,radius*1.31,yaw,.71*heat)
    if m.warm and u.body then
        -- Pin the warm tint to the lower side of the cheek. The head,
        -- leaf, cap and throat keep their own highlights.
        local h=u.body.CFrame
        local n=h:VectorToObjectSpace(cam.ZVector)
        local cheek=V(n.X*.46+.046,n.Y*.46-.061,n.Z*.51)*u.body.Size
        m.cheek.CFrame=h*C(cheek)
        show(m.warm,1.82,1.36,yaw,.68*press*min(1,abs(n.Z)*1.8)*light)
    end
    if m.air then
        if t<1 and m.stamp~=u.fire then
            m.stamp,m.origin=u.fire,exit
        end
        if t<1 and m.origin and not Display.sparse then
            local at=m.origin
            local axis=at.RightVector
            local r=1-(1-t)^2
            m.air.CFrame=at*C(.11+.91*r,0,0)
            local a=planePose(cam,axis)
            local diameter=(.63+1.34*r)*power
            -- A light oval of air for ordinary shots. The large shot has
            -- an authored pair of pressure rings and needs no third one.
            show(m.ring,diameter*.54,diameter,a,u.goldShot and 0 or .34*light*ease(t/.15)*(1-t))
            for j,p in ipairs(m.chips) do
                local angle=j*2.399+.5
                local spread=(.31+.55*r)*power
                p.CFrame=at*C(.05+r*(.84+.24*(j%3)),spread*cos(angle),spread*sin(angle))*A(0,-.41*sin(angle),.41*cos(angle))
                p.Size=V((.24-.18*t)*power,.066,.055)
                p.Transparency=1-(u.rapidShot and j>2 and 0 or .68*light*sin(pi*t)^.6)
            end
        else
            show(m.ring,0,0,0,0)
            for _,p in ipairs(m.chips) do p.Transparency=1 end
        end
    end
end
return FX
