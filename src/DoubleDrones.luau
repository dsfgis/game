-- Cosmetic replicas only. The server supplies the orbit clock, launch point,
-- target, impact time and result. A late observer can join during descent.
local storage=game:GetService("ReplicatedStorage")
local Combat=require(storage:WaitForChild("Combat"))
local Audio=require(storage:WaitForChild("CourtAudio"))
local Display=require(storage:WaitForChild("DisplaySettings"))
local skill=Combat.droneSkill
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,pi=math.sin,math.cos,math.pi
local up=V(0,1,0)
local white,ink,alloy=rgb(255,253,209),rgb(22,55,63),rgb(57,96,100)
local color={flight=rgb(79,244,164),ice=rgb(75,202,255),blast=rgb(255,122,38)}
local light={flight=rgb(215,255,114),ice=rgb(208,254,255),blast=rgb(255,221,72)}
local blue=rgb(74,131,255)
local ids={"flight","ice","blast"}
local Drones={}

local function clip(x) return math.min(1,math.max(0,x)) end
local function group(parent,name,sphere)
    local root=Instance.new("Folder")
    root.Name,root.Parent=name,parent
    return {root=root,sphere=sphere,parts={}}
end
local function part(g,key,cf,size,tint,opacity,glow)
    local p=g.parts[key]
    if not p then
        p=g.sphere(g.root,key,size,tint)
        g.parts[key]=p
    end
    p.CFrame,p.Size,p.Color=cf,size,tint
    p.Transparency=1-clip(opacity or 1)
    if glow then p.Material=Display.peak>=.9 and Enum.Material.Neon or Enum.Material.SmoothPlastic end
end
local function point(field,x,y,h)
    local wx,wz=Combat.toWorld(field,x,y)
    return V(wx,field.y+h,wz)
end
local function ring(g,name,center,r,n,w,tint,alpha,yaw)
    for i=1,n do
        local cf=C(center)*A(0,2*pi*i/n+(yaw or 0),0)*C(0,0,r)
        part(g,name..i,cf,V(5.65*r/n,.056,w),tint,alpha)
    end
end
local function streak(g,key,a,b,w,tint,alpha)
    local diff=b-a
    local cf=C((a+b)*.5)*A(0,-math.atan2(diff.Z,diff.X),0)*A(0,0,math.atan2(diff.Y,math.sqrt(diff.X^2+diff.Z^2)))
    part(g,key,cf,V(math.max(.02,diff.Magnitude+w*.55),w,w),tint,alpha,true)
end

-- Three small shoulder cannons. The two lamps on the hull show charges.
local function pod(g,id,pos,yaw,t,ammo,k)
    local kick=Display.reduce and 0 or clip(1-(t-(g.shot or -1))/.24)
    local lift=Display.reduce and 0 or .12*sin(t*4+yaw)
    local base=C(pos+up*(lift-.23*sin(pi*kick)))*A(0,yaw,0)
    local tint,lit=color[id],light[id]
    local function put(name,cf,x,y,z,c,alpha,glow)
        part(g,name,base*cf,V(x,y,z)*k,c,alpha,glow)
    end
    put("Hull",C(),1.02,.84,1.01,ink)
    put("Shell",C(0,.09,0),1.08,.68,1.06,tint)
    put("Nozzle",C(0,.39,0),.84,.35,.84,alloy)
    put("Crown",C(0,.52,0),.89,.22,.89,lit)
    put("Bore",C(0,.60,0),.60,.12,.60,ink)
    put("Charge",C(0,.66,0),.37,.14,.37,white,.92,true)
    put("Exhaust",C(0,-.49,0),.30,.54,.30,lit,Display.reduce and .18 or .66,true)
    for i=-1,1,2 do
        put("Fin"..i,C(.49*i,.05,0)*A(0,0,.46*i),.53,.17,.36,tint)
        put("Lamp"..i,C(.15*i,.02,.491),.17,.19,.10,ammo>=(i==-1 and 1 or 2) and white or ink)
    end
    if g.shot then
        local w=.36+.75*kick
        put("Muzzle",C(0,.94,0),w,w*1.7,w,lit,kick*Display.peak,true)
    end
end

-- Sample both tips on the simulation clock, not once per rendered frame.
local function flightTrail(g,frame,t,age,hit)
    local points=g.track or {}
    g.track=points
    if Display.reduce or Display.sparse then
        if g.rich then
            for name,p in pairs(g.parts) do
                if name:match("^WingTrail") or name:match("^GuardRipple") or name:match("^Takeoff") or name:match("^Jet") then p.Transparency=1 end
            end
        end
        g.rich=false
        table.clear(points)
        return
    end
    g.rich=true
    if not points[1] or t-points[1].t>=.027 then
        table.insert(points,1,{t=t,cf=frame})
        points[7]=nil
    end
    for side=-1,1,2 do
        local tip=C(-2.36,.34,side*1.92)
        local start=(frame*tip).Position
        for j,sample in ipairs(points) do
            local tail=(sample.cf*tip).Position
            local f=clip(1-(t-sample.t)/.19)
            local opacity=(tail-start).Magnitude>.028 and f*Display.trail or 0
            streak(g,"WingTrail"..side.."_"..j,start,tail,.052+.174*f,j<=2 and light.flight or color.flight,opacity)
            start=tail
        end
    end
    if age<.36 or g.parts.Takeoff1 then
        local k=clip(age/.36)
        for j=1,7 do
            local p=frame*A(0,pi+(j-4)*.32,0)*C(1.28+3.23*k,.24*sin(j*3)-.8,0)
            part(g,"Takeoff"..j,p,V(.4+1.38*(1-k),.12,.18),light.flight,(1-k*k)*Display.trail,true)
        end
    end
    if g.angle then
        local normal=C(frame.Position)*A(0,-g.angle,0)
        for j=1,8 do
            local face=normal*A(j*pi*.25,0,0)*A(0,0,.13+.66*(1-hit))
            part(g,"GuardRipple"..j,face*C(2.24,0,0),V(.098,.117,.28+.81*(1-hit)),light.flight,hit*Display.trail,true)
        end
    end
end

local function shield(g,unit,center,t,age)
    local angle=math.atan2(unit.vy or 0,unit.vx or 0)
    local frame=C(center)*A(0,-angle,0)
    local hit=Display.reduce and 0 or clip(1-(t-(g.hit or -1))/.21)
    flightTrail(g,frame,t,age,hit)
    part(g,"Barrier",frame,V(4.6,4.18,4.6),color.flight,.18+.27*hit*Display.peak)
    ring(g,"Guard",center-up*1.22,2.16,12,.18,color.flight,.87,Display.reduce and 0 or -t*2)
    for side=-1,1,2 do
        for j=1,3 do
            local k=j*.24
            local cf=frame*C(-.86-k*1.77,.46-k*.2,side*(2.41-k*1.27))*A(0,.62*side,-.16)
            part(g,"Wing"..side.."_"..j,cf,V(3.16-k*1.85,.24,.41),j==1 and light.flight or color.flight,.96)
        end
        if not Display.reduce then
            local len=2.38+.55*sin(t*12+side)
            part(g,"Jet"..side,frame*C(-2.3-len*.5,0,side*1.42),V(len,.14,.17),light.flight,Display.trail,true)
        end
    end
    if not Display.reduce and age<.32 then
        local k=clip(age/.32)
        local p=g.from:Lerp(center,k)+up*(4*k*(1-k)*3.45)
        part(g,"FlightPod",C(p),V(.78,.93,.78),light.flight,1-k^5,true)
        streak(g,"BoostTrail",p,p+up*(1.4*k),.28,color.flight,Display.trail)
    elseif g.parts.FlightPod then
        g.parts.FlightPod.Transparency,g.parts.BoostTrail.Transparency=1,1
    end
end

-- Track the nose, with an early apex above the launcher. Both legs share
-- a horizontal velocity at the top. During the dive forward speed increases
-- right up to impact. The terminal slope is in world space, not screen space.
local pitch={ice=math.rad(52),blast=math.rad(45)}
local apex,rate=.40,.48
local function prepareArc(g,q)
    g.dir=V(q.nx,0,q.ny)
    g.yaw=math.atan2(q.ny,q.nx)
    g.distance=(g.to-g.from).Magnitude
    -- A close target needs room behind the muzzle to turn into the dive.
    g.run=math.max(4.5,.77*g.distance)
    g.height=math.min(g.ice and 9.75 or 10.85,6.85+g.distance*.235)
    g.slope=g.run*math.tan(pitch[q.drone])/g.height
    g.arcStart=skill.height+(g.ice and 1.93 or 1.55)
end
local function position(g,k)
    k=clip(k)
    local remaining,h
    if k<apex then
        local u=k/apex
        local v=1-u
        local tangent=g.run*rate*apex/(3*(1-apex))
        remaining=g.distance*v*v*(1+2*u)+g.run*u*u*(1+2*v)+3*v*u*u*tangent
        h=g.height-(g.height-g.arcStart)*v*v
    else
        local u=(k-apex)/(1-apex)
        local travel=rate*u+(1-rate)*u^2.6
        remaining=g.run*(1-travel)
        -- This monotonic curve also works for short lobs and corner shots.
        local q=travel*travel
        h=g.height*(1-q)/(1-q+2*q/g.slope)
    end
    return g.to-g.dir*remaining+up*h
end

-- Local +X follows the velocity. Two bevels give each crystal a sharp tip.
local function crystal(g,key,frame,length,width,tint,alpha,shade)
    local base=frame*C(length*.5,0,0)*A(0,-pi*.5,0)
    for side=1,2 do
        local name=side==1 and key or key.."Facet"
        local p=g.parts[name]
        if not p then
            p=Instance.new("WedgePart")
            p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
            p.Name,p.Material,p.Parent=name,Enum.Material.SmoothPlastic,g.root
            g.parts[name]=p
        end
        p.Size=V(.72*width,.5*width,math.max(.02,length))
        p.CFrame=base*A(0,0,(side-1)*pi)*C(0,.25*width,0)
        p.Color=side==1 and tint or shade or blue
        p.Transparency=1-clip(alpha)
    end
end
-- The timer is taken from the authoritative snapshot. Joining mid-freeze
-- or refreshing the seal never starts a separate one-second animation.
function Drones.freeze(unit,scene,b,time,sphere)
    local g=unit.prison
    if not b or scene.phase~="fight" then
        if g then g.root:Destroy() unit.prison=nil end
        return
    end
    if not b.sealUntil then
        if g and not g.thaw then
            g.thaw,g.origin=scene.received,unit.now
            g.timer.Enabled=false
            if scene.seat then Audio.play(scene,"crack",scene.received,.49,1.52,"thaw") end
        end
        return
    end
    if g and g.thaw then g.root:Destroy() g=nil end
    if not g then
        g=group(unit.root,"AbsoluteFreeze",sphere)
        unit.prison=g
        g.caster=scene.actors and (scene.actors[1]==unit and scene.actors[2] or scene.actors[1])
        local badge=Instance.new("BillboardGui")
        badge.Name,badge.Size="FreezeClock",UDim2.fromOffset(76,21)
        badge.Adornee,badge.StudsOffsetWorldSpace=unit.model.PrimaryPart,V(0,4.08,0)
        badge.SizeOffset=Vector2.new(0,1)
        badge.MaxDistance,badge.AlwaysOnTop,badge.Parent=175,true,g.root
        local label=Instance.new("TextLabel")
        label.Size,label.BackgroundTransparency=UDim2.fromScale(1,1),1
        label.Font,label.TextSize=Enum.Font.GothamBold,17
        label.TextColor3,label.TextStrokeColor3,label.TextStrokeTransparency=light.ice,rgb(10,58,103),.05
        label.Parent=badge
        g.timer,g.label=badge,label
    end
    if b.sealUntil~=g.deadline then g.split=nil end
    g.deadline,g.left,g.sample=b.sealUntil,b.sealUntil-time,scene.received
end

function Drones.fracture(unit,scene,now)
    local g=unit.prison
    if g and not g.thaw and not g.split then
        g.split=now
        if scene.seat then Audio.play(scene,"crack",now,.62,1.12,"outerIce") end
    end
end

local function iceShell(unit,g,now)
    local thaw=g.thaw and clip((now-g.thaw)/.32) or 0
    if thaw>=1 or (g.thaw and Display.reduce) then
        g.root:Destroy()
        unit.prison=nil
        return
    end
    local left=math.max(0,g.left-math.max(0,now-g.sample))
    local n=math.max(1,math.ceil(left*10-1e-5))
    if n~=g.tenth then g.label.Text=string.format("❄ %.1f",n*.1) g.tenth=n end
    local frame=C(g.origin or unit.now)
    local rise=Display.reduce and 1 or .24+.76*clip((skill.ice.seal-left)/.115)
    local split=g.split and clip((now-g.split)/.31) or 0
    local kit=g.caster and g.caster.aceKit
    if kit then
        kit.crest.freeze(g,kit,frame.Position,left,thaw,split)
        return
    end
    local brittle=clip(1-left/.30)
    local alpha=1-thaw
    local skin=g.split and .17 or .22
    part(g,"IceCore",frame*C(0,1.85*rise,0),V(3.87,3.89*rise,3.87),color.ice,skin*alpha)
    for j=1,6 do
        local axis=frame*A(0,pi*j/3-.21,0)
        local z=j%2==0 and 1 or -1
        local arc=4*thaw*(1-thaw)
        local base=axis*C(1.53+1.86*thaw,.08+arc*(.48+.14*z),0)
        local f=base*A(0,0,1.58+.19*z-1.65*thaw)
        -- Lower the front plates so the eye and hit expression stay visible.
        local offset=.019*(j%3)
        local grow=Display.reduce and 1 or clip((skill.ice.seal-left-offset)/.119)
        local h=(.14+.86*grow)*((j==4 or j==5) and 2.04 or 3.42+.39*z)*(1-.52*thaw)
        crystal(g,"Plate"..j,f,h,1.26,j%2==0 and light.ice or color.ice,(g.split and .23 or .41)*alpha)
        part(g,"IceRim"..j,base*C(0,.065,0),V(.49,.27,1.81),light.ice,.8*alpha)
        if not Display.sparse and not Display.reduce then
            local u=g.thaw and thaw or split
            local facet=axis*C(1.76+u*1.69,(.31+.11*z)*rise+4*u*(1-u)*1.47,0)*A(.25,0,1.15-3.65*u)
            crystal(g,"Scale"..j,facet,(1.42+.4*z)*rise,.54,color.ice,.86*(1-u))
        end
        if g.split or g.parts["Temper"..j] then
            local hot=g.split and (1-split)*alpha or 0
            part(g,"Temper"..j,f*C(.37*h,.17,.061*z)*A(0,.29*z,0),V(h*.81,.12,.115),light.blast,hot,true)
        end
        if brittle>0 or g.split or g.thaw then
            local density=math.max(brittle,g.split and .54 or 0)
            local k=clip(density*1.8)*alpha
            local p=f*C(h*.41,.12,0)
            part(g,"Fissure"..j,p*A(0,-.39*z,0),V(.92,.064,.067),light.ice,k)
            part(g,"Fork"..j,p*C(.66,0,.036*z)*A(0,.62*z,0),V(.66,.067,.069),light.ice,k*clip(2*density-.55))
        end
    end
end

local function shell(g,q,t,scene,now)
    local k=clip((t-q.born)/(q.land-q.born))
    local ice=g.ice
    local tint,lit=color[q.drone],light[q.drone]
    local nose=position(g,k)
    local delta=position(g,k+.001)-position(g,k-.001)
    local heading=math.atan2(delta.Y,delta.X*q.nx+delta.Z*q.ny)
    local spin=Display.reduce and 0 or k*7
    local course=C(nose)*A(0,-g.yaw,0)*A(0,0,heading)
    local cf=course*C(ice and -1.46 or -.96,0,0)*A(spin,0,0)
    local dive=clip((k-apex)/(1-apex))
    local jet=Display.reduce and 0 or clip((dive-.09)*7)
    if not g.ignited and dive>=.1 then
        g.ignited=true
        if scene.seat and k<.78 then
            Audio.play(scene,"melonThrow",now,ice and .52 or .76,ice and 1.36 or .72,"dive"..q.drone)
        end
    end
    if g.kit then
        g.kit.crest.shell(g,q,k,nose,course,position,apex)
        return
    end
    if ice then
        part(g,"LandingZone",C(g.to),V(2*g.r,.028,2*g.r),tint,.14+.14*k)
        ring(g,"Warning",g.to+up*.04,g.r,Display.sparse and 10 or 16,.165,tint,.98)
        ring(g,"Lock",g.to+up*.07,g.inner,8,.122,lit,.86,spin*.42)
        for j=1,4 do
            local v=C(g.to+up*.09)*A(0,pi*j/2,0)*C(0,0,g.r+.58-.58*dive)
            part(g,"Pointer"..j,v,V(.17,.09,.62),lit,.98)
        end
    end
    local shadow=V(nose.X,g.to.Y,nose.Z)
    local w=1.07+1.22*dive*dive
    part(g,"Shadow",C(shadow),V(w,.028,w),ink,.18+.32*dive)
    if not Display.reduce and not Display.sparse and k>.81 then
        local u=clip((k-.81)/.19)
        local axis=C(g.to)*A(0,-g.yaw,0)
        part(g,"AirPressure",course*C(-.50,0,0),V(.28,2.52,2.52),lit,.38*u*Display.trail)
        for j=1,6 do
            local f=axis*A(0,j*pi/3,0)*C(g.r*(.52+.45*u),.06+.44*u,0)
            part(g,"Grass"..j,f*A(0,.45,1.3-1.12*u),V(.55,.09,.13),rgb(155,199,61),.92*u)
        end
    end
    if ice then
        part(g,"Shell",cf,V(1.94,1.25,1.25),tint)
        crystal(g,"IceTip",cf*C(-.28,0,0),1.86,1.33,lit,1)
        for j=1,4 do
            local f=cf*A(j*pi*.5,0,0)*C(-1.22,.68,0)*A(0,-.04,-.44)
            crystal(g,"IceFin"..j,f,1.46,.50,j%2==0 and lit or tint,1)
        end
        part(g,"FrostCore",cf*C(-.46,0,0),V(.8,1.28,1.28),lit,.87,true)
    else
        part(g,"Shell",cf,V(2.04,1.82,1.82),ink)
        part(g,"Belt",cf*C(-.09,0,0),V(.31,1.91,1.91),tint)
        part(g,"Warhead",cf*C(.64,0,0),V(.74,1.55,1.55),tint)
        part(g,"Fuse",cf*C(.86,0,0),V(.29,.86,.86),lit,1,true)
        for j=1,6 do
            local f=cf*A(j*pi/3,0,0)
            part(g,"Bolt"..j,f*C(-.09,.94,0),V(.24,.19,.22),lit,1,true)
            if j%2==0 then part(g,"Fin"..j,f*C(-.83,.59,0)*A(0,0,-.4),V(.95,.32,.18),alloy) end
        end
        part(g,"Nozzle",cf*C(-.93,0,0),V(.48,1.18,1.18),alloy)
        local length=.45+jet*(1.1+dive*.84)
        part(g,"Afterburner",cf*C(-1-length*.5,0,0),V(length,.83,.83),blue,.95*jet,true)
        part(g,"JetCore",cf*C(-1.21,0,0),V(1.43,.59,.59),white,.95*jet,true)
    end
    if not Display.reduce then
        local n=Display.sparse and 4 or 9
        local head=position(g,k)
        for j=1,n do
            local tail=position(g,k-.28*j/n)
            local fraction=1-(j-1)/n
            local hue=j<=2 and lit or (ice and tint or jet>.4 and blue or tint)
            streak(g,"Trail"..j,head,tail,(.7+.34*dive)*fraction,hue,k>.025 and fraction*Display.trail or 0)
            head=tail
        end
        if not Display.sparse then
            for j=1,5 do
                local f=cf*A(j*2.4,0,0)*C(-1.18-j*.39,.72+j*.105,0)
                part(g,"Slip"..j,f,V(.68+.23*j,.08,.08),j%2==1 and lit or tint,jet*Display.trail,true)
            end
            -- Paired trails follow the same arc as the warhead.
            for side=-1,1,2 do
                local previous
                for j=0,6 do
                    local f=j/6
                    local width=(ice and .59 or .69)*(.95-.66*f)
                    local yaw=ice and .41 or 6.1*f+spin
                    local offset=V(-q.ny*cos(yaw),sin(yaw),q.nx*cos(yaw))*(side*width)
                    local p=position(g,k-.039-f*(ice and .3 or .224))+offset
                    if previous then
                        streak(g,"Wake"..side.."_"..j,previous,p,(ice and .135 or .21)*(1-.76*f),
                            ice and lit or j<=2 and lit or tint,jet*(1-.72*f)*Display.trail)
                    end
                    previous=p
                end
            end
            local puff=clip(1-math.abs(dive-.19)*7)
            part(g,"Ignition",cf*C(-1.15,0,0),V(.24,2.65,2.65),ice and lit or blue,puff*.6*Display.peak,true)
        end
    end
end

-- Build the footprint just once. The broad colour patch, thin fissures
-- and hot edges cool on separate clocks, after the burst has been removed.
local function footprint(g)
    local ice=g.id=="ice"
    local m=group(g.root,ice and "FrostPrint" or "ScorchPrint",g.sphere)
    g.mark=m
    m.layers={}
    local scale=g.miss and .48 or g.direct and 1 or .78
    local base,r=g.base,g.r
    local dark,coal=rgb(81,42,32),rgb(42,34,42)
    local function stamp(key,cf,x,z,tint,opacity,life,height)
        part(m,key,cf,V(x,height or .035,z),tint,0)
        m.layers[#m.layers+1]={p=m.parts[key],opacity=opacity*scale,life=life or g.life}
    end
    if ice then
        stamp("Glaze",base,1.74*r,1.62*r,rgb(64,181,244),.56,4)
        stamp("Frost",base*C(0,.025,0),1.49*r,1.48*r,rgb(162,239,255),.55,3.85)
        for j=1,6 do
            local f=base*A(0,pi*j/3+.27,0)
            local l=r*(1.05+.1*sin(j*4))
            if not g.sparse then
                stamp("Edge"..j,f*C(.63*r,.014,0),.77*r,(.55+.2*sin(5*j))*r,color.ice,.49,4)
                stamp("Groove"..j,f*C(.53*l,.045,0),l,.18,rgb(35,117,202),.81)
            end
            stamp("IceCrack"..j,f*C(.55*l,.065,0),l,.09,light.ice,.98)
            for side=-1,1,2 do
                local tip=f*C(.60*l,.067,0)*A(0,side*.77,0)*C(.165*l,0,0)
                stamp("Barb"..j.."_"..side,tip,.36*l,.085,light.ice,.94)
            end
        end
    else
        -- Local +X is the direction of travel. Parallel tracks end in
        -- an oval pit. Split the rim and add a hotter seam on its inner lip.
        stamp("Burn",base,1.68*r,1.38*r,dark,.56)
        stamp("Coal",base*C(.04*r,.021,0),1.41*r,1.13*r,coal,.88)
        stamp("Core",base*C(.05*r,.043,0),1.11*r,.80*r,rgb(148,52,31),.66,3)
        for j=-1,1 do
            local f=base*C(-.77*r,.035,.163*r*j)*A(0,.08*j,0)
            stamp("Furrow"..j,f,r*(j==0 and 1.36 or .97),j==0 and .55 or .29,coal,.84)
            stamp("HotTrail"..j,f*C(0,.043,.09),r*.87,.09,color.blast,.93,2.6)
        end
        local count=g.sparse and 6 or 9
        for j=1,count do
            local f=base*A(0,j*2*pi/count+.11*sin(3*j),0)
            local h=.54+.083*sin(1.72*j)
            local bend=.58*sin(2.1*j)
            local length=r*(.38+.15*cos(j*4))
            local seam=f*C(h*r,.065,0)
            local vein=seam*A(0,bend,0)
            stamp("Split"..j,vein*C(length*.39,0,0),length*1.21,.15,coal,.94)
            stamp("Lava"..j,vein*C(length*.21,.026,0),length,.084,light.blast,.97,3)
            if g.combo then
                local shard=vein*C(length*.83,.038,.09)*A(0,.52,0)
                stamp("Quench"..j,shard,.37*r,.154,j%2==0 and light.ice or color.ice,.98,2.13)
            end
            local path=seam*A(0,-.43*bend,0)*C(-.26*r,.02,0)
            stamp("Vein"..j,path,r*.55,.12+(j%3)*.039,rgb(244,84,23),.96,2.55+.42*sin(j*3.1))
            if not g.sparse then
                stamp("Lip"..j,seam*C(-.04*r,.024,0),.19,.31*r,rgb(255,111,29),.84,2.85)
                local angle=bend>0 and -.65 or .65
                local twig=vein*C(length*.76,.002,0)*A(0,angle,0)*C(.12*r,0,0)
                stamp("Branch"..j,twig,.28*r,.086,dark,.84)
                stamp("Rubble"..j,seam*C(.11*r,-.025,.16*r)*A(0,.4*j,0),
                    .42+.16*sin(j),.24+.09*cos(j*3),j%2==0 and rgb(100,62,40) or rgb(62,47,41),.96,5.5,.22)
                stamp("Seam"..j,path*C(.18,.02,.03),.23*r,.061,light.blast,.99,2.25+.32*cos(j))
            end
        end
    end
end

local function residue(g,age)
    local m=g.mark
    -- Animate only the short-lived vapour and cinders. Static marks do
    -- not need per-frame transforms while the units and camera move.
    local melt=g.melt and clip((age-g.melt)/.48) or 0
    if m.last and age-m.last<1/24 then return end
    m.last=age
    local strength=(g.reduce and 1 or clip(age/.115))*(1-melt)
    for _,layer in ipairs(m.layers) do
        local k=strength*clip((layer.life-age)/1.35)
        if g.id=="ice" and not g.reduce and age<.26 then
            local name=layer.p.Name
            if name:match("^Barb") then k=k*clip((age-.093)/.15)
            elseif name:match("^IceCrack") then k=k*clip((age-.029)/.097) end
        end
        if layer.k~=k then
            layer.p.Transparency=1-k*layer.opacity
            layer.k=k
        end
    end
    if g.reduce or g.sparse or m.done then return end
    if age>2.5 or melt>=1 then
        m.done=true
        if m.drift then m.drift.root:Destroy() m.drift=nil end
        return
    end
    local ice=g.id=="ice"
    local w=ice and 2 or 1.8
    local drift=m.drift or group(g.root,"Afterglow",g.sphere)
    m.drift=drift
    local fade=(g.miss and .5 or 1)*strength
    for j=1,5 do
        local f=g.base*A(0,j*2.4,0)
        local k=clip((age-.03*j)/(w-.03*j))
        local size=.58+k*1.18
        local puff=f*C(g.r*(.34+.38*k),.10+k*(ice and .91 or 2.09),0)+g.dir*(k*.83)
        part(drift,"Mist"..j,puff,V(1.4*size,size*.74,size),ice and light.ice or rgb(78,70,66),
            .36*fade*(1-k)*clip(k*7))
        if ice then
            local cf=f*C(.87*g.r,.03,0)*A(0,0,1.18+.24*sin(j))
            crystal(drift,"Rime"..j,cf,.5+.25*sin(8*j),.32,color.ice,fade*clip((1.5-age)*2))
        else
            local u=(age*.91+.21*j)%1
            local p=f*C(g.r*(.23+.49*u),.18+1.62*u,0)*A(0,0,1.16+.27*j)
            part(drift,"Cinder"..j,p,V(.36,.12,.16),j%2==0 and blue or rgb(95,208,255),
                fade*sin(pi*u)*clip(2.5-age),true)
        end
    end
end

-- The chipped ice and soil travel downstream. Damage stays radial.
local function explosion(g,age)
    local ice=g.id=="ice"
    local k=clip(age/(ice and .52 or .62))
    local tint,lit=color[g.id],light[g.id]
    local power=g.miss and .34 or g.direct and 1 or .68
    local a=power*(1-k*k)
    local center=g.center
    local forward=g.base
    local r=g.r*(1-(1-clip(k*2.6))^3)
    local ground=C(center)
    if k>=1 then
        if not g.settled then
            for key,p in pairs(g.parts) do p:Destroy() g.parts[key]=nil end
            g.settled=true
        end
        return
    end
    ring(g,"Shock",center+up*.055,math.max(.1,Display.reduce and g.r or r),g.count*2,.23,tint,a)
    if not Display.reduce then
        local impact=forward*A(0,0,-pitch[g.id])
        local d=(ice and 1.91 or 2.39)*power
        local flash=clip(1-age/.128)*Display.peak*power
        part(g,"Flash",impact*C(-.84,0,0),V(d*1.65,d,d),lit,flash*.84,true)
        part(g,"Contact",impact*C(-2.35,0,0),V(5.8,.62,.62),ice and tint or blue,clip(1-age/.09)*Display.trail,true)
        part(g,"Wave",ground,V(.1+2*r,.07,.1+2*r),tint,.27*a)
        if not ice and not Display.sparse then
            local echo=clip((age-.075)/.31)
            ring(g,"Echo",center+up*.1,math.max(.03,g.r*(1-(1-echo)^2)),14,.155,lit,
                echo>0 and power*(1-echo) or 0)
            local after=clip((age-.163)/.41)
            ring(g,"Aftershock",center+up*.17,math.max(.04,g.r*1.19*(1-(1-after)^2)),12,.13,
                g.steam and light.ice or color.blast,after>0 and .81*power*(1-after) or 0)
        end
    end
    for j=1,g.count do
        local spread=2*(j-1)/(g.count-1)-1
        local fan=forward*A(0,spread*1.24,0)
        local h=(j%2==0 and 1 or .66)*power
        local f=ground*A(0,j*2*pi/g.count+.27,0)
        if ice then
            local delay=.12*math.abs(spread)
            local u=clip((age-delay)/(.52-delay))
            local lift=clip(u*4.8)
            local length=.08+(1-(1-lift)^3)*(.54+2.68*h)*(1-u^5)
            local root=fan*C(g.r*(.18+.26*math.abs(spread)),.035,0)
            local spike=root*A(0,0,.72+.42*math.abs(spread)+.09*sin(j*3.7))*A(.42,0,0)
            crystal(g,"Shard"..j,spike,length,.36+.36*h,j%2==0 and lit or tint,a*clip(u*12))
            if not Display.sparse then
                part(g,"Frost"..j,f*C(0,.15,r*.76),V(1.42,.75,1.22),lit,a*.42*sin(k*pi))
            end
        else
            local ramp=clip((age-.033)/.22)
            local lift=math.max(0,sin(pi*k))^.72
            local cloud=f*C(0,.16+h*lift*.87,r*.69)+g.dir*(lift*.55)
            local size=.34+(1-ramp*.32)*(.97+lift*h)*clip(k*8)
            part(g,"Ember"..j,cloud,V(size*1.3,size*.81,size),j%2==0 and tint or lit,a*clip(1.36-k*1.9))
            if not Display.reduce then
                -- Angular lobes peel off the rim while the centre stays low.
                local u=clip((age-.019*(j%3))/.36)
                local hot=clip(u*9)*(1-u*u)
                local ray=f*A(0,-pi*.5,0)*C(.19+r*.31,.12,0)*A(0,.16*sin(4*j),.21+.27*(j%4)+u*.31)
                local len=.04+(1.71+1.27*h+.81*sin(j*3.73))*hot
                crystal(g,"FlameBlade"..j,ray,len,.31+h*.64,tint,a*hot,rgb(193,49,23))
                if not Display.sparse then
                    crystal(g,"FireCore"..j,ray*C(.06,.081,0),len*.84,.22+h*.47,lit,a*hot,white)
                end
            end
            if not Display.sparse then
                local smoke=cloud*C(0,k*2.17,.35)+g.dir*(k*.93)
                part(g,"Smoke"..j,smoke,V(size*1.31,size*.9,size),rgb(80,54,53),a*ramp*.52)
                local flare=fan*C(r*.77,.56+lift*h,0)*A(0,0,.55+.45*math.abs(spread))
                part(g,"Flare"..j,flare,V(.2+lift*h*4.1,.32,.27),lit,a*clip(1.34-k*2.1),true)
                if g.steam then
                    local mist=f*C(0,.25+lift+1.25*k,.89*r)
                    part(g,"Steam"..j,mist,V(1.23,1.55,1.14),light.ice,.45*a*clip(k*6))
                    if g.combo and not Display.reduce then
                        local u=clip((age-.031)/(.42+.013*j))
                        local arc=f*C(0,.27+4*u*(1-u)*(2.4+.86*sin(j)),g.r*(.17+.98*u))
                        crystal(g,"IceChip"..j,arc*A(j,0,5.8*u),1.14,.47,light.ice,a*clip(9*u))
                        part(g,"JetSteam"..j,arc*C(0,-.55,0),V(.47,1.68,.58),light.ice,a*.41*sin(pi*u))
                    end
                end
            end
        end
        if not Display.reduce then
            -- Equal upward and downward acceleration. Fragments touch down
            -- at different times and retain forward velocity until they fade.
            local u=clip(age/(.32+.15*h))
            local arc=fan*C(g.r*(.17+u*(.91+.35*h)),.12+4*u*(1-u)*(1.12+2.16*h),0)
            local spark=arc*A(0,0,1.2-2.1*u)
            part(g,"Spark"..j,spark,V(.56+.62*h,.11,.13),lit,power*(1-u*u)*Display.trail,true)
            if not Display.sparse then
                local chip=arc*C(-.12,.24,0)*A(j+u*9,0,u*7)
                part(g,"Chip"..j,chip,V(.42,.21,.27),ice and tint or (j%3==0 and rgb(122,167,52) or rgb(125,78,43)),
                    power*(1-u^4))
            end
        end
    end
end

-- Camera displacement is measured in studs. The negative swing briefly
-- reverses the screen impulse, then the last lobe settles to zero.
local function frostKick(t)
    return cos(3.15*pi*t-.75)*(1-t)^1.65
end
local function blastKick(t)
    local primary=cos(4.45*pi*t-.89)*(1-t)^1.56
    local echo=clip((t-.43)/.57)
    return primary+.27*sin(2.8*pi*echo)*(1-echo)
end

function Drones.sync(unit,scene,b,time,sphere)
    local d=b and b.drones
    local g=unit.drones
    if not d or scene.phase~="fight" then
        if g then g.root:Destroy() unit.drones=nil end
        return
    end
    if g and g.kit~=unit.aceKit then g.root:Destroy() g=nil end
    if not g then
        g=group(unit.root,"DroneWing",sphere)
        g.kit=unit.aceKit
        g.field,g.pods,g.drops=scene.field,{},{}
        unit.drones=g
    end
    g.sim,g.received,g.data=time,scene.received,d
    for _,id in ipairs(ids) do
        local active=d[id]>0 or (d[id.."Air"] or 0)>0
        local p=g.pods[id]
        if active and not p then
            p=group(g.root,"Pod_"..id,sphere)
            g.pods[id]=p
        end
        if p then
            if active then p.retire=nil else p.retire=p.retire or time+.24 end
        end
    end
    if d.flightUntil and not g.shield then
        g.shield=group(g.root,"FlightShield",sphere)
        local x,y=Combat.droneOrigin(b,"flight",time)
        g.shield.from=point(scene.field,x,y,skill.height)
    elseif not d.flightUntil and g.shield then
        g.shield.root:Destroy()
        g.shield=nil
    end
    local active={}
    for _,q in ipairs(d.drops) do
        active[q.id]=true
        if not g.drops[q.id] then
            local drop=group(g.root,"Airstrike_"..q.drone,sphere)
            drop.from=point(scene.field,q.x,q.y,.075)
            drop.to=point(scene.field,q.tx,q.ty,.075)
            drop.ice=q.drone=="ice"
            drop.kit=g.kit
            drop.r=skill[q.drone].radius*scene.field.scale
            drop.inner=skill.center*scene.field.scale
            prepareArc(drop,q)
            g.drops[q.id]=drop
        end
    end
    for id,drop in pairs(g.drops) do
        if not active[id] then drop.root:Destroy() g.drops[id]=nil end
    end
end

function Drones.event(scene,unit,e,now,localGame,pulse,sphere)
    local g=unit.drones
    local gain=scene.seat==e.seat and 1 or .67
    if e.kind=="deploy" then
        if localGame and unit.aceKit then
            Audio.play(scene,"aceDeal",now,.91*gain,unit.aceKit.air and 1.16 or .88,"openHand")
            Audio.play(scene,"aceClub",now,.42*gain,unit.aceKit.air and 1.23 or .94,"openSeal")
        elseif localGame then
            Audio.play(scene,"leaf",now,.71*gain,1.22,"deploy")
            Audio.play(scene,"peaTick",now,.59*gain,1.53,"arm")
        end
    elseif e.kind=="loft" or e.kind=="flight" then
        local id=e.drone or "flight"
        if g and g.pods[id] then g.pods[id].shot=e.t end
        if id=="flight" and g and g.shield then g.shield.from=point(scene.field,e.x,e.y,skill.height) end
        if localGame then
            Audio.play(scene,"melonLift",now,.86*gain,id=="blast" and .83 or 1.25,"launch"..id)
            if unit.aceKit then
                Audio.play(scene,id=="flight" and "aceClub" or "aceDeal",now,.67*gain,id=="blast" and .79 or 1.19,"pod"..id)
            elseif id~="flight" then Audio.play(scene,"fire",now,.57*gain,id=="ice" and 1.32 or .78,"pod"..id) end
        end
    elseif e.kind=="landing" then
        local fx=group(scene.root,"Strike_"..e.drone,sphere)
        fx.id,fx.miss,fx.direct,fx.at=e.drone,e.missed,e.direct,now
        fx.combo=e.drone=="blast" and e.iceFire and not e.missed
        fx.r,fx.center=skill[e.drone].radius*scene.field.scale,point(scene.field,e.x,e.y,.085)
        fx.dir=V(e.nx,0,e.ny)
        fx.base=C(fx.center)*A(0,-math.atan2(e.ny,e.nx),0)
        fx.count=Display.reduce and 5 or Display.count(9)
        fx.life=e.drone=="ice" and 5 or 6
        fx.reduce,fx.sparse=Display.reduce,Display.sparse or Display.reduce
        fx.kit=unit.aceKit
        if not fx.kit then footprint(fx) end
        scene.strikes=scene.strikes or {}
        if e.drone=="blast" then
            fx.steam=e.iceFire
            for _,old in ipairs(scene.strikes) do
                if old.id=="ice" and not old.melt and now-old.at<old.life
                    and (old.center-fx.center).Magnitude<old.r+fx.r then
                    old.melt=now-old.at
                    fx.steam=true
                end
            end
        end
        table.insert(scene.strikes,fx)
        if localGame then
            local ice=e.drone=="ice"
            fx.echo=Audio.droneImpact(scene,e,now)
            if fx.kit and not e.missed then
                Audio.play(scene,ice and "aceDiamond" or "aceSpade",now,(e.direct and .66 or .39)*gain,
                    fx.kit.air and 1.12 or .89,"seal"..e.drone)
            end
            if fx.combo then
                local power=e.direct and 1 or .58
                fx.layers={{at=.035,id="crack",pitch=1.28,gain=.97*power,slot="hotIce"},
                    {at=.135,id="freeze",pitch=1.41,gain=.44*power,slot="quench"}}
            end
            if not e.missed then
                pulse(scene,now,e.nx,e.ny,(ice and .42 or .52)*(e.direct and 1 or .47),
                    ice and .18 or .32,ice and frostKick or blastKick,ice and "icePulse" or "blastPulse")
            end
        end
    end
end

local function drawUnit(scene,unit,g,time,now)
    local d,field=g.data,g.field
    local t=math.max(d.started,time or g.sim)
    local x,y=Combat.fromWorld(field,unit.now.X,unit.now.Z)
    local actor={x=x,y=y,drones=d}
    local open=Display.reduce and 1 or 1-(1-clip((t-d.started)/.29))^3
    if g.kit then
        g.kit.crest.deploy(g,point(field,x,y,.084),t-d.started)
    end
    for index,id in ipairs(ids) do
        local p=g.pods[id]
        if p then
            if p.retire and t>=p.retire then
                p.root:Destroy()
                g.pods[id]=nil
            else
                local px,py=Combat.droneOrigin(actor,id,t)
                local endScale=p.retire and clip((p.retire-t)/.16) or 1
                local pos=(unit.now+up*2.32):Lerp(point(field,px,py,skill.height),open)
                local scale=math.max(.1,(.24+.76*open)*endScale)
                if g.kit then g.kit.crest.pod(p,g.kit,id,pos,t,d[id],scale)
                else pod(p,id,pos,index*2.1+t*.44,t,d[id],scale) end
            end
        end
    end
    if g.shield then
        local age=t-d.flightUntil+skill.duration
        if g.kit then g.kit.crest.shield(g.shield,g.kit,unit,unit.now+up*1.70,t,age)
        else shield(g.shield,unit,unit.now+up*1.70,t,age) end
    end
    -- Drops have a known landing time. Use the melon clock here instead of
    -- the delayed actor interpolation, especially on 10 Hz observer packets.
    local airTime=g.sim+math.min(.12,math.max(0,now-g.received))
    for _,q in ipairs(d.drops) do shell(g.drops[q.id],q,airTime,scene,now) end
end

function Drones.draw(scene,now,time)
    for _,unit in ipairs(scene.actors or {}) do
        if unit.drones then drawUnit(scene,unit,unit.drones,time,now) end
        if unit.prison then iceShell(unit,unit.prison,now) end
        if unit.reflection and unit.reflection.prison then iceShell(unit.reflection,unit.reflection.prison,now) end
        if unit.echoRig and unit.echoRig.prison then iceShell(unit.echoRig,unit.echoRig.prison,now) end
    end
    if not scene.strikes then return end
    for j=#scene.strikes,1,-1 do
        local g=scene.strikes[j]
        local age=now-g.at
        if age>=g.life or (g.melt and age>=g.melt+.48) or (scene.result and age>=.63) then
            g.root:Destroy()
            table.remove(scene.strikes,j)
        else
            local ice=g.id=="ice"
            if g.echo and age>=(ice and .045 or .078) then
                if age<.22 then
                    Audio.play(scene,ice and "crack" or "wallNut",now,.78*g.echo,ice and 1.26 or .69,"floor"..g.id)
                end
                g.echo=nil
            end
            if g.layers then Audio.drawLayers(scene,g.layers,now,age) end
            if g.kit then
                g.kit.crest.impact(g,age)
            else
                if not g.settled then explosion(g,age) end
                residue(g,age)
            end
        end
    end
end
return Drones
