-- Local light shapes shared by the Ace shots, two-hit reveal and closing trick.
-- All ribbons are world geometry. The far half passes behind the plant.
local S=game:GetService("ReplicatedStorage")
local Art=require(S:WaitForChild("AceArt"))
local Flight=require(S:WaitForChild("CitronFlight"))
local Display=require(S:WaitForChild("DisplaySettings"))
local L={}
-- The pearl deck has near-white highlights. Trim its emitted light only,
-- leaving the printed ink, legibility of the hit area and world lighting alone.
function L.exposure(k)
    return k.air and .90 or 1
end
function L.power(k)
    return math.min(1,Display.peak)*L.exposure(k)
end
local V,C=Vector3.new,CFrame.new
local abs,exp,sin,cos,min,max=math.abs,math.exp,math.sin,math.cos,math.min,math.max
local starImage,starContent,shaftImage,shaftContent
local function bake()
    local n=144
    local img=assert(game:GetService("AssetService"):CreateEditableImage({Size=Vector2.new(n,n)}))
    local data=buffer.create(n*n*4)
    for j=0,n-1 do
        local y=abs(2*(j+.5)/n-1)
        for i=0,n-1 do
            local x=abs(2*(i+.5)/n-1)
            local r=x*x+y*y
            local wing=max(x,y)
            local axis=min(x,y)
            local needle=exp(-axis*(16+wing*110))*(1-wing)^.73
            local cusp=math.sqrt(x)+math.sqrt(y)
            local core=math.clamp((.84-cusp)*6,0,1)
            local flare=exp(-6.6*r)*.32+exp(-24*r)*.38
            local c=math.clamp(core+needle*1.5+flare,0,1)
            local p=4*(j*n+i)
            buffer.writeu32(data,p,16777215)
            buffer.writeu8(data,p+3,255*c+.5)
        end
    end
    img:WritePixelsBuffer(Vector2.zero,Vector2.new(n,n),data)
    starImage,starContent=img,Content.fromObject(img)
    -- A feathered vertical gradient with a narrow core, parallel glints and
    -- two flared ends. This avoids the hard elliptical edge of a neon sphere.
    local w,h=112,192
    local shaft=assert(game:GetService("AssetService"):CreateEditableImage({Size=Vector2.new(w,h)}))
    local pixels=buffer.create(w*h*4)
    for j=0,h-1 do
        local v=(j+.5)/h
        local edge=min(v,1-v)
        local skirt=exp(-15*edge)
        local fade=math.clamp(edge*34,0,1)
        for i=0,w-1 do
            local u=(i+.5)/w*2-1
            local x=abs(u)/(.83+.46*skirt)
            local core=.62*exp(-x*17)+.33*exp(-x*x*5.1)
            local wire=.22*exp(-abs(x-.215)*55)+.19*exp(-abs(x-.361)*82)
            local fiber=(.5+.5*cos(u*93+1.1*sin(v*8)))^6
            local a=(core+wire+(.11*fiber+.29*skirt)*exp(-3*x*x))*fade
            local p=(j*w+i)*4
            buffer.writeu32(pixels,p,16777215)
            buffer.writeu8(pixels,p+3,math.clamp(a,0,1)*255+.5)
        end
    end
    shaft:WritePixelsBuffer(Vector2.zero,Vector2.new(w,h),pixels)
    shaftImage,shaftContent=shaft,Content.fromObject(shaft)
end
task.defer(function()
    local ok,err=pcall(bake)
    if not ok then warn("Ace light using soft flare",err) end
end)
function L.star(parent,name,color)
    local anchor=Art.part(parent,name,V(.02,.02,.02),C(),color)
    anchor.Transparency=1
    local image=Flight.sprite(anchor,"Mist",name.."Light",1,color)
    if image and starImage then image.face.ImageContent=starContent end
    return {anchor=anchor,image=image}
end
function L.flash(star,pos,x,y,roll,alpha)
    if not star then return end
    if alpha>.002 then star.anchor.CFrame=C(pos) end
    Flight.glow(star.image,x,y,roll,alpha)
end
function L.shaft(parent,color)
    if not shaftImage then return end
    local q=L.star(parent,"SilkColumn",color)
    if not q.image then return end
    q.image.face.ImageContent=shaftContent
    return q
end

-- Four masks in one immutable atlas. The broad coloured sweep, its sharp
-- edge and the detached wisps have independent scale and decay. The last
-- mask cuts a four-point star out of the bright area, without a square edge.
local silkImage,silkContent
local W,H=352,144
local function silkAtlas()
    local image=assert(game:GetService("AssetService"):CreateEditableImage({Size=Vector2.new(W,H*4)}))
    local pixels=buffer.create(W*H*16)
    local function ink(index,a)
        buffer.writeu32(pixels,4*index,0xffffff+math.floor(math.clamp(a,0,1)*255+.5)*0x1000000)
    end
    for i=0,W-1 do
        local x=2*(i+.5)/W-1
        local u=abs(x)
        local tip=(1-u)^.45*min(1,(1-u)*15)
        local bias=x<0 and -1 or 1
        local wave=.26*sin(5.87*x)+.052*sin(12.2*x)
        local spread=.044+.196*sin(math.pi*u)^.72+.053*(1-u)
        local crest=wave+bias*spread*.58
        local breakaway=.49*sin(6.4*x-.13)+.16*x
        local glint=2.6*(exp(-abs(u-.655)*98)+.7*exp(-abs(u-.826)*126))
        for j=0,H-1 do
            local y=1-2*(j+.5)/H
            local tail=tip*min(1,(1-abs(y))*15)
            local v=(y-wave)/spread
            local shine=abs(y-crest)
            local loose=abs(y-breakaway)
            local mask=.24*exp(-1.22*v*v)+.51*exp(-.28*v*v)+.48*exp(-shine*12)
            local edge=1.44*exp(-shine*53)+.28*exp(-shine*11)
                +.86*exp(-abs(y-wave+.76*bias*spread)*63)
                +.74*exp(-abs(y+.142*sin(7.7*x))*87)
            local gleam=(.56*exp(-loose*24)+.21*exp(-loose*6.5)
                +.64*exp(-abs(y-breakaway+.13*cos(10*x))*58)
                +glint*exp(-loose*12)+.8*exp(-loose*97-abs(u-.655)*24))
            local point=math.sqrt(u)+math.sqrt(abs(y))
            local p=j*W+i
            ink(p,tail*mask)
            ink(p+W*H,tail*edge)
            ink(p+2*W*H,tail*gleam*min(1,u*5))
            ink(p+3*W*H,min(1,(1-max(u,abs(y)))*32)*((1.017-point)*16))
        end
    end
    image:WritePixelsBuffer(Vector2.zero,Vector2.new(W,H*4),pixels)
    silkImage,silkContent=image,Content.fromObject(image)
end
task.defer(function()
    local ok,err=pcall(silkAtlas)
    if not ok then warn("Ace silk using world arcs",err) end
end)

-- All layers are depth tested as one at the impact position. Give ink a
-- predictable stacking order even on clients sorting transparent parts.
function L.silk(parent,k,detail)
    if not silkImage then return end
    local anchor=Art.part(parent,"ImpactSilk",V(.02,.02,.02),C(),k.lime)
    anchor.Transparency=1
    local gui=Instance.new("BillboardGui")
    gui.Name,gui.Adornee,gui.Enabled="LightLayers",anchor,false
    gui.Size,gui.AlwaysOnTop,gui.LightInfluence=UDim2.fromScale(1,1),false,0
    gui.Parent=anchor
    local q={anchor=anchor,gui=gui,air=k.air}
    local function layer(name,index,tint,order)
        local face=Instance.new("ImageLabel")
        face.Name,face.ZIndex,face.BackgroundTransparency=name,order,1
        face.AnchorPoint,face.Position=Vector2.new(.5,.5),UDim2.fromScale(.5,.5)
        face.ImageColor3,face.ImageTransparency=tint,1
        face.ImageContent=silkContent
        face.ImageRectSize,face.ImageRectOffset=Vector2.new(W,H),Vector2.new(0,H*index)
        face.Parent=gui
        return face
    end
    local colour=k.air and k.trim:Lerp(k.lime,.53) or k.lime
    q.veil=layer("ColouredSweep",0,colour,1)
    q.edge=layer("FineEdge",1,k.light,3)
    if detail then
        q.after=layer("TrailingSilk",2,k.air and k.light:Lerp(k.trim,.42) or k.trim:Lerp(k.lime,.48),2)
        q.rim=layer("StarRim",3,k.air and colour or k.light,4)
        q.heart=layer("StarHeart",3,k.air and Color3.new(1,1,1) or Color3.fromRGB(18,8,33):Lerp(k.ink,.26),5)
    end
    return q
end
local function silkLayer(face,x,y,angle,alpha)
    face.ImageTransparency=1-math.clamp(alpha,0,1)
    face.Size=UDim2.fromScale(x,y)
    face.Rotation=-math.deg(angle)
end
function L.sweep(q,point,angle,size,t,gain)
    if not q then return end
    if t<0 or t>=1 or gain<=.002 then
        if q.gui.Enabled then q.gui.Enabled=false end
        return
    end
    q.gui.Enabled=true
    q.anchor.CFrame=C(point)
    local air=q.air
    local open=1-(1-min(1,t*1.86))^3
    local swell=sin(math.pi*min(1,t*1.28))
    local h=size*(air and .291 or .346)
    local w=size*(.246+.754*open)
    local slant=angle+(air and .25 or -.21)*(.57-open)
    local taper=1-min(1,t/.8)
    silkLayer(q.veil,w,h*(.39+.83*swell),slant,gain*taper*(air and .72 or 1))
    silkLayer(q.edge,w*1.053,h*(.41+.91*swell),slant,gain*(1-min(1,t/.66)^2))
    if q.after then
        local drift=1-(1-t)^2
        local residue=sin(math.pi*max(0,(t-.094)/.906))^.83
        silkLayer(q.after,size*(.306+.9*drift),h*(.8+.77*t),angle-.17+.32*drift,gain*residue)
        local punch=(1-min(1,t/.53)^2)^2
        local d=size*(.25+.156*sin(math.pi*min(1,t*3.33)))*(1-.8*t)
        local roll=angle*.16+(air and -.11 or .085)*(1-open)
        silkLayer(q.rim,d*.94,d*1.27,roll,gain*punch)
        silkLayer(q.heart,d*.735,d*1.09,roll,gain*min(1,punch*1.23))
    end
end

-- One cubic per quarter-turn or less, with a softer coloured stroke behind
-- the bright filament. Both strokes reuse the same end points and tangents.
local opacity={}
for i=0,40 do opacity[i]=NumberSequence.new(1-i/40) end
local function stroke(parent,a,b,c1,c2)
    local beam=Instance.new("Beam")
    beam.Name="Silk"
    beam.Attachment0,beam.Attachment1=a,b
    beam.Enabled,beam.FaceCamera=false,true
    beam.Color=ColorSequence.new(c1,c2)
    beam.LightInfluence,beam.LightEmission,beam.Segments=0,.56,9
    beam.Parent=parent
    return beam
end
function L.arc(parent,name,segments,outer,inner,soft)
    local p=Art.part(parent,name,V(.02,.02,.02),C(),inner)
    p.Transparency=1
    local q={part=p,n=segments,path={}}
    for i=0,segments do
        local a=Instance.new("Attachment")
        a.Name,a.Parent="Knot",p
        local row={knot=a,handle=0}
        if i>0 then
            local prev=q[i-1].knot
            row.line=stroke(p,prev,a,outer:Lerp(inner,(i-1)/segments),outer:Lerp(inner,i/segments))
            if soft then row.soft=stroke(p,prev,a,outer,outer) end
        end
        q[i]=row
    end
    return q
end
-- A thin highlight runs over the wider, tinted tube. Sampling its real
-- Bezier controls keeps the travelling glints on the ribbon at any radius.
function L.filament(q,colour)
    for i=1,q.n do
        local v=q[i]
        v.wire=stroke(q.part,q[i-1].knot,v.knot,colour,colour)
        v.wire.Name="SilkCore"
        v.wire.LightEmission=.91
    end
    q.phase=0
end
function L.sample(q,f)
    local at=math.clamp(f,0,1)*q.n
    local i=min(q.n,math.floor(at)+1)
    local a,b=q[i-1],q[i]
    local u=at-i+1
    local v=1-u
    local p,r=a.knot.Position,b.knot.Position
    local left=p+a.knot.Axis*a.handle
    local right=r-b.knot.Axis*b.handle
    return q.part.CFrame*(p*v^3+left*(3*v*v*u)+right*(3*u*u*v)+r*u^3)
end
local function band(b,w0,w1,h0,h1,a)
    local index=math.clamp(math.floor(40*a+.5),0,40)
    b.Enabled=index>0
    if index==0 then return end
    b.Width0,b.Width1=w0,w1
    b.CurveSize0,b.CurveSize1=h0,h1
    b.Transparency=opacity[index]
end
-- A swept path in world space, shared by orbiting comets and the final
-- spinning cards. Chord-limited handles keep the inside of a hairpin clean.
function L.trace(q,width,gain,phase,taper)
    local points,n=q.path,q.n
    if gain<.003 then
        if q.visible then
            for j=1,n do
                local row=q[j]
                row.line.Enabled=false
                if row.soft then row.soft.Enabled=false end
                if row.wire then row.wire.Enabled=false end
            end
        end
        q.visible=false
        return
    end
    q.visible=true
    local origin=points[n]
    q.part.CFrame=C(origin)
    local old,core=.003,.001
    for j=0,n do
        local p=points[j]
        local prev,nextPoint=points[j-1] or p,points[j+1] or p
        local reach=nextPoint-prev
        local d=reach.Magnitude
        local row=q[j]
        local cap=j==0 or j==n
        local limit=cap and d or min((p-prev).Magnitude,(p-nextPoint).Magnitude)*1.25
        row.knot.Position=p-origin
        row.knot.Axis=d>.00001 and reach/d or V(1,0,0)
        row.handle=min(limit,d*(cap and 1 or .5))/3
        if j>0 then
            local f=j/n
            local pulse=(.5+.5*cos(10.9*f-phase))^3
            local bulge=taper and max(.025,sin(math.pi*f)^.74) or f^.74*(1+.21*sin(math.pi*f))
            local w=width*bulge*(.84+.42*pulse)
            local a=gain*(taper and .86 or (.16+.84*f)^.77)
            local h0,h1=q[j-1].handle,row.handle
            band(row.line,old,w,h0,h1,a*(.76+.19*pulse))
            if row.soft then band(row.soft,old*2.76,w*2.76,h0,h1,a*(.15+.093*pulse)) end
            if row.wire then
                local light=w*(.178+.2*pulse)
                band(row.wire,core,light,h0,h1,a*(.78+.45*pulse))
                core=light
            end
            old=w
        end
    end
end
function L.wind(q,cf,r,angle,sweep,rise,width,gain,even,curl,phase,amplitude)
    q.part.CFrame=cf
    local n=q.n
    local length=max(.001,abs(sweep)*r)
    local travel=math.sqrt(length*length+rise*rise)
    local handle=4/3*math.tan(abs(sweep)/(4*n))*r*travel/length
    local w0=even and width or .003
    local tip
    local pulse0=0
    for i=0,n do
        local f=i/n
        local t=angle+(f-1)*sweep
        local x,z=cos(t),sin(t)
        local row=q[i]
        local radius=r+(curl or 0)*(1-f)^2
        local dr=-2*(curl or 0)*(1-f)
        local y,dy=rise*(f-1),rise
        if phase then
            -- Countertwist the narrow thread about the main stroke. Its
            -- end is pinned to the same luminous head at every frame.
            local a=phase+7.5*f
            local m=amplitude*(1-f*f)
            radius=radius+m*sin(a)
            dr=dr-2*f*amplitude*sin(a)+7.5*m*cos(a)
            y=y+m*cos(a)
            dy=dy-2*f*amplitude*cos(a)-7.5*m*sin(a)
        end
        tip=V(radius*x,y,radius*z)
        row.knot.Position=tip
        local tangent=V(-z*sweep*radius+dr*x,dy,x*sweep*radius+dr*z)
        local speed=tangent.Magnitude
        row.knot.Axis=speed>.0001 and tangent/speed or V(1,0,0)
        row.handle=(curl or phase) and speed/(3*n) or handle
        if i>0 then
            local w=width*(even and 1 or f^.8)
            local a=gain*(even and 1 or .15+.85*f)
            local h0,h1=q[i-1].handle,row.handle
            if row.wire then
                local pulse=(.5+.5*cos(8.6*f-q.phase))^3
                w=w*(.84+.41*pulse)
                local wire=w*(.21+.27*pulse)
                band(row.line,w0,w,h0,h1,a*(.71+.22*pulse))
                band(row.soft,w0*3.32,w*3.32,h0,h1,a*(.136+.077*pulse))
                band(row.wire,pulse0,wire,h0,h1,a*(.71+.41*pulse))
                pulse0=wire
            else
                band(row.line,w0,w,h0,h1,a)
                if row.soft then band(row.soft,w0*3.7,w*3.7,h0,h1,a*.24) end
            end
            w0=w
        end
    end
    return cf*tip
end
return L
