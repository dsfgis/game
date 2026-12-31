-- Fifth-tier card choreography. All time values come from the owning cast
-- or landing. Effects are children of that cast and never schedule callbacks.
local S=game:GetService("ReplicatedStorage")
local Art=require(S:WaitForChild("AceArt"))
local Light=require(S:WaitForChild("AceLight"))
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi=math.sin,math.cos,math.pi
local up=V(0,1,0)
local Cast={}
local function ease(t,a,b)
    local x=math.clamp((t-a)/(b-a),0,1)
    return x*x*(3-2*x)
end
local function pulse(t,a,b,c,d)
    return ease(t,a,b)*(1-ease(t,c,d))
end
local function ribbon(root,name,n,k)
    local arc=Light.arc(root,name,n,k.back:Lerp(k.lime,.66),k.trim,true)
    Light.filament(arc,k.light)
    return arc
end

-- A brief fan of printed cards above the hat opens from the centre out.
-- Only the three live pods have charge markers and stay on the field.
function Cast.deck(q,kit)
    q.deck={}
    for i,id in ipairs({"flame","blue","plain","ice","flame"}) do
        local style=kit.styles[id]
        q.deck[i]={k=style,card=style.flight.makeCard(style,q.root,"DealFan"),
            edge=Art.beam(q.root,"FanEdge",style.trim)}
    end
    q.fringe=ribbon(q.root,"FanRibbon",6,q.k)
end
function Cast.deal(q,center,cam,t,lum)
    local k=q.k
    local open=ease(t,.054,.333)
    local lift=ease(t,.31,.69)
    local fan=C(center+up*(3.67+1.41*open+.34*lift))*cam.Rotation
    for i,v in ipairs(q.deck) do
        local j=i-3
        local d=math.abs(j)
        local delay=.037*d
        local spread=ease(t,.059+delay,.291+delay)
        local exit=ease(t,.406+.025*(2-d),k.air and .758 or .716)
        local glow=pulse(t,.043+delay,.186+delay,.422,.718)
        local reach=j*(.942*spread+.42*exit)
        local h=1.12-.14*j*j*spread+(k.air and 1.63 or -1.89)*exit
        local flip=(1-spread)*pi*.51+exit*pi*.59
        local cf=fan*C(reach,h,-.24*d-.18)*A(0,flip*(j<0 and -1 or 1),-j*(.313*spread+.27*exit))
        local size=(.33+1.13*spread)*(1-.59*exit)
        v.k.flight.setCard(v.card,cf,size,1-glow*(.99-.073*d))
        Art.line(v.edge,cf*V(-.37*size,.54*size,.036),cf*V(.37*size,.54*size,.036),
            .049,lum*glow)
    end
    local arc=q.fringe
    for j=0,arc.n do
        local x=2*j/arc.n-1
        arc.path[j]=fan*V(x*(.3+2.54*open),1.99-1.01*x*x+.21*lift,-.71)
    end
    arc.phase=t*17
    Light.trace(arc,.112,lum*pulse(t,.11,.32,.418,.692),arc.phase,true)
end

-- A swept edge links the six cards into two articulated wings. Let the
-- outermost feathers lag their hinges and recoil on a shield contact.
function Cast.wings(g,k)
    g.feathers={}
    for i=1,2 do
        g.feathers[i]={arc=ribbon(g.root,"WingEdge",5,k),tip=Light.star(g.root,"WingTip",k.trim)}
    end
end
function Cast.wingPose(cf,k,side,j,slide,clock,hit)
    local flutter=sin(clock*(k.air and 6.23 or 4.83)-j*.68)
    local flap=flutter*(k.air and .21 or .17)+.47*hit
    local width=(2.81-.431*j+.15*flutter+.31*hit)*slide
    local y=(.88-.6*j+flap+.28*(1-slide))*slide
    local pose=cf*C(side*width,y,-.69-.071*j)*A(.05*j,.28*side,-side*(.82+.37*j-.65*flap))
    return pose,(1.58-.213*j)*(.44+.56*slide)
end
function Cast.wingEdge(g,cf,side,slide,t,hit,lum)
    local k=g.k
    local q=g.feathers[side==1 and 1 or 2]
    local arc=q.arc
    local pose,size=Cast.wingPose(cf,k,side,0,slide,t,hit)
    local tip=pose*V(.29*size*side,.54*size,.016)
    local root=cf*V(.89*side,-.34,-1.18)
    for j=0,arc.n do
        local f=j/arc.n
        arc.path[j]=root:Lerp(tip,f)+cf.UpVector*(sin(f*pi)*(.73+.24*sin(t*4+f*3)))
    end
    arc.phase=11*t
    Light.trace(arc,.107+.068*hit,lum*slide,arc.phase,true)
    Light.flash(q.tip,tip,1.07+.73*hit,1.43+hit,side*.47,lum*slide*(.51+.32*cos(6*t)+.34*hit))
end

-- Anchor the gate at the real apex. The frame is tipped toward the camera
-- so it remains a legible ellipse even for a shot travelling across screen.
function Cast.gate(g,point,at)
    local k=g.k
    local q={point=point,at=at,bands={},pieces={}}
    g.gate=q
    for i=1,2 do q.bands[i]=ribbon(g.root,"SkyGate",4,k) end
    for i=1,4 do
        local p=Art.effect(g.root,k)
        p.Name="GateSuit"
        q.pieces[i]=p
    end
    q.glint=Light.star(g.root,"GateSpark",k.trim)
end
function Cast.pass(g,cam,t,lum)
    local q,k=g.gate,g.k
    local phase=t-q.at
    local open=ease(phase,-.31,-.017)
    local close=ease(phase,.032,.403)
    local flash=pulse(phase,-.168,-.014,.012,.19)
    local travel=(k.air and -1 or 1)*(open+1.84*close)
    local r=.21+1.81*open+.69*close
    local opacity=pulse(phase,-.31,-.076,.028,.393)
    local localDir=cam:VectorToObjectSpace(g.dir)
    local yaw=math.atan2(localDir.Y,localDir.X)
    local frame=C(q.point)*cam.Rotation*A(0,0,yaw)*A(1.18,0,.65)
    for i,arc in ipairs(q.bands) do
        local sign=i==1 and 1 or -1
        arc.phase=t*18
        Light.wind(arc,frame,r*(i==1 and 1 or .79),sign*travel,sign*pi*1.95,
            .012,.091+.066*flash,lum*opacity*(i==1 and .87 or .61),false)
    end
    for i,p in ipairs(q.pieces) do
        local angle=pi*.5*i+travel
        local point=frame*V(r*cos(angle),0,r*sin(angle))
        p.CFrame=C(point)*cam.Rotation*A(0,close*1.89,.31*sin(angle))
        p.Size=V(.396,.46,.058)*(.17+.83*open)
        p.Transparency=1-opacity*.94
    end
    Light.flash(q.glint,q.point-cam.ZVector*.34,1.86,5.9,yaw,lum*flash*.78)
end

-- History is evaluated on the same analytic curve as the flying card.
-- Unlike a circular approximation, these wakes follow a contraction,
-- acceleration and an upward or downward release even on a slow frame.
local function blade(k,frost,seed,i,t,radius)
    local hand=k.air and 1 or -1
    local off=.012*(i%3)
    local open=ease(t,off,.185+off)
    local loose=ease(t,.259+off,.77+.027*(i%3))
    local a,r,h,bank
    if frost then
        -- Lock onto six vertices, hold for an instant, then shear away.
        a=seed-hand*(1-open)*.73+hand*loose*1.71
        r=radius*(.19+.63*open+.34*loose)
        h=.21+open*(1.52+.18*(i%2))+.48*sin(pi*loose)
        bank=.23*(1-open)+hand*loose*1.72
    else
        -- Cut in, pass across the hub and accelerate out in two waves.
        local wind=ease(t,0,.121)
        local exit=ease(t,.085+.017*(i%2),.497+.051*(i%2))
        local spin=.87*wind+2.04*(1-(1-exit)^2)+.61*loose
        a=seed+hand*spin
        r=radius*(.79-.58*wind+1.11*exit+.18*loose)
        h=.56+.63*wind+1.92*sin(2.69*exit)+.29*sin(seed*3)*exit
        bank=hand*(.49+1.84*wind+2.49*exit+2.73*loose)
    end
    h+=(k.air and (frost and 2.28 or 2.82) or -1.38)*loose
    return V(r*cos(a),h,-r*sin(a)),bank,loose
end
function Cast.cut(a,k,i,base,cam,t,radius,alpha,lum)
    local frost=k.id=="ice"
    local seed=i*2*pi/#a.hand
    local offset,tilt,leave=blade(k,frost,seed,i,t,radius)
    local pos=base*offset
    local spin=k.air and .89*sin(t*11+i) or .31*sin(seed)+leave*pi
    local cf=C(pos)*cam.Rotation*A(0,spin,tilt)
    local size=(.51+.91*ease(t,0,.143))*(1-.54*leave)*(a.wakes[i] and 1 or .81)
    local opacity=alpha*(1-leave)
    k.flight.setCard(a.hand[i],cf,size,1-opacity)
    local arc=a.wakes[i]
    if not arc then return end
    for j=0,arc.n do
        local f=1-j/arc.n
        local p=blade(k,frost,seed,i,math.max(0,t-f*(frost and .141 or .116)),radius)
        arc.path[j]=base*p
    end
    local speed=math.min(1,(pos-arc.path[0]).Magnitude/1.46)
    local intensity=lum*(1-leave)
    arc.phase=21*t+i
    Light.trace(arc,(frost and .148 or .213)*(1-.65*leave),intensity*speed,arc.phase)
    Light.flash(a.stars[i],cf*V(.33*size,.5*size,.04),1.31,1.89,tilt,intensity*(.4+.56*speed))
end

-- Use the authored diamond mesh as a cut crystal. The six spines are
-- etched on the floor and the bevelled facets rise from their tips.
function Cast.breakout(a,k,combo)
    if k.id=="ice" then
        a.ice={}
        for i=1,6 do
            local p=Art.fragment(a.root,k)
            p.Name="FrostSpire"
            a.ice[i]={gem=p,
                left=Art.beam(a.root,"FrostBranch",k.trim),
                right=Art.beam(a.root,"FrostBranch",k.trim),
                spine=Art.beam(a.root,"ColdEdge",Color3.fromRGB(118,207,247))}
        end
    else
        a.palms={}
        for i=1,4 do
            -- Opposed curves alternate depth. The edge cuts behind the
            -- plant, then rolls toward the camera as the cards scatter.
            a.palms[i]=ribbon(a.root,"SpadeSlash",5,k)
        end
        a.second=Light.arc(a.root,"BlastEcho",6,k.back,k.trim,true)
        a.ink=Art.effect(a.root,k)
        a.ink.Name="SpadeSeal"
        a.split=combo and .125 or .101
    end
end
local function frost(a,k,base,cam,t,r,lum)
    local reach=.26+.87*ease(t,0,.181)
    local fade=1-ease(t,.305,.792)
    for i,arm in ipairs(a.ice) do
        local seed=i*pi/3
        local frame=base*A(0,seed,0)
        local delay=.023*(i%3)
        local grow=ease(t,.022+delay,.192+delay)
        local shatter=ease(t,.294+delay,.668+delay)
        local z=frame.RightVector:Dot(cam.ZVector)
        local h=(2.38+.64*cos(i*pi)-.98*z)*grow*(1-.63*shatter)
        local start=frame*V(r*(.22+.48*shatter),.053,0)
        local foot=frame*V(r*reach,.06,0)
        local joint=frame*V(r*reach*.68,.054,0)
        local split=frame*V(r*reach*.91,.054,.192*r*grow)
        local glow=lum*fade
        Art.line(a.cuts[i],start,foot,.083,glow)
        Art.line(arm.left,joint,split,.058,glow*grow)
        Art.line(arm.right,joint,split-frame.ZVector*(.384*r*grow),.058,glow*grow)
        -- The front facets are shorter so the freeze countdown is legible.
        local pivot=frame*V(r*(.91+.45*shatter),.09+shatter*(k.air and 1.57 or .5),0)
        local tip=pivot+up*h+frame.RightVector*h*(.34+.81*shatter)
        local face=C(pivot:Lerp(tip,.5))*cam.Rotation
        local axis=cam:VectorToObjectSpace(tip-pivot)
        local tilt=math.atan2(-axis.X,axis.Y)
        arm.gem.CFrame=face*A(0,seed*.27+shatter*pi,tilt)
        arm.gem.Size=V(.55+.38*grow,math.max(.04,(tip-pivot).Magnitude),.318)
        arm.gem.Transparency=1-glow*.88*grow*(1-shatter)
        Art.line(arm.spine,pivot,tip,.097,glow*grow*(1-shatter))
    end
end
local function blast(a,k,center,base,cam,t,r,lum)
    local spin=k.air and -1 or 1
    local release=ease(t,a.split,.53)
    local kick=pulse(t,.032,.115,.158,.384)
    local face=C(center+up*(1.42+.64*release)+cam.ZVector*1.52)*cam.Rotation
    -- An ink-dark spade is held briefly against the bright launch column.
    -- Its scale shrinks on compression, then rebounds once on the second beat.
    local size=(1.79-.69*ease(t,0,a.split)+1.42*ease(t,a.split,.213))*(1-.38*release)
    a.ink.CFrame=face*A(0,.45*spin*(1-kick),.17*spin*(1-kick))
    a.ink.Size=V(.93,1.11,.048)*size
    a.ink.Transparency=1-kick*lum
    local after=ease(t,a.split,.616)
    Light.wind(a.second,base,.44+1.09*r*(1-(1-after)^2),-spin*2*after,2*pi,0,
        .054+.079*(1-after),lum*pulse(t,a.split,a.split+.078,.242,.651),true)
    for i,arc in ipairs(a.palms) do
        local sign=i%2==0 and 1 or -1
        local off=i>2 and .072 or 0
        local u=ease(t,a.split+off,.593+off)
        local run=1-(1-u)^3
        local gain=pulse(t,a.split+off,.202+off,.284+off,.6+off)
        local start=pi*.5*i+spin*(.31+1.39*run)
        for j=0,arc.n do
            local f=j/arc.n
            local theta=start+spin*(f-.5)*(1.19+.77*run)
            local radius=r*(.19+run*(.76+.37*f)+.22*sin(pi*f))
            local height=.27+run*(.71+(sign>0 and 1.61 or 2.25)*sin(pi*f)+f*1.48)
            arc.path[j]=base*V(radius*cos(theta),height,radius*sin(theta))
        end
        arc.phase=22*t+pi*i
        Light.trace(arc,(k.air and .21 or .29)*(1-.73*u),lum*gain,arc.phase,true)
    end
end
function Cast.ground(a,k,base,cam,t,r,lum)
    if a.ice then frost(a,k,base,cam,t,r,lum)
    elseif a.second then blast(a,k,base.Position,base,cam,t,r,lum) end
end
return Cast
