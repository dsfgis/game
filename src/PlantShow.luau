-- Client-only choreography. All positions are sampled from the synchronized
-- cue clock, never written into the snapshots, interpolation paths or simulation.
local Storage=game:GetService("ReplicatedStorage")
local Timing=require(Storage:WaitForChild("ShowTiming"))
local FX=require(Storage:WaitForChild("ShowEffects"))
local Display=require(Storage:WaitForChild("DisplaySettings"))
local Rules=require(Storage:WaitForChild("Combat"))
local Show={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local pi,cos,sin,abs=math.pi,math.cos,math.sin,math.abs
local max,min=math.max,math.min
local up=V(0,1,0)
local function clip(t) return max(0,min(1,t)) end
local function span(t,a,b) return clip((t-a)/(b-a)) end
local function ease(t,a,b)
    local u=span(t,a,b)
    return u*u*(3-2*u)
end
local function bump(t,at,len)
    local u=span(t,at,at+len)
    return 4*u*(1-u)
end
local function heading(a,b,weight)
    return a+math.atan2(sin(b-a),cos(b-a))*weight
end
local function pose(pos,yaw)
    return {pos=pos,yaw=yaw,tilt=0,spin=0,squash=0,mouth=0,flick=0}
end

function Show.sync(scene,v)
    if scene.show and scene.show.at==v.showAt and scene.show.winner==v.result then return end
    if scene.show then
        FX.clear(scene.show)
        scene.show=nil
        for _,u in ipairs(scene.actors) do u.showPose=nil end
    end
    if not v.showAt then return end
    local kind=Timing.winner(v)
    if v.result and not kind then return end
    local duration,impact,lake=Timing.finish(kind,v.looks and v.looks[v.result])
    scene.show={at=v.showAt,kind=kind,winner=v.result,impact=impact,lake=lake,
        duration=duration or Timing.intro(v.choices)}
end

local palette={FirePea="fire",Puff="spore",Husk="soil",Frost="ice",Loop="thunder",Leaf="leaf",Corn="thunder",Torch="fire",Boxer="leaf"}
local function entrance(s,scene,u,i)
    local t=s.t
    local origin=u.to
    local face=i==1 and 0 or pi
    local forward=V(i==1 and 1 or -1,0,0)
    local p=pose(origin,face)
    p.intro=t
    local gain=scene.seat==i and 1 or .68
    if palette[u.kind] then
        local id,key=u.kind,u.torchFive and "blue" or palette[u.kind]
        local hop=bump(t,.046,.59)
        local tilt=bump(t,.52,.32)
        local sweep=id=="Loop" or id=="Boxer"
        p.pos=origin+up*hop*(id=="Husk" and .73 or 2.22)-forward*(1-ease(t,0,.6))*(sweep and 5.8 or 2.45)
        p.yaw=face+(sweep and not Display.reduce and 2*pi*(1-ease(t,0,.68)) or 0)
        p.tilt=(id=="Husk" and .17 or .33)*hop-.216*tilt
        p.squash=.31*tilt
        p.mouth=.82*bump(t,.81,.37)
        FX.burst(s,.59,key,origin+up*.26,30,3.48,.42,true)
        FX.burst(s,.925,key,origin+up*2.01+forward,15,1.98,.35)
        FX.beat(s,scene,.613,id=="Husk" and .58 or .29,.17)
        FX.sound(s,.61,id=="Husk" and "clash" or "leaf",gain,.88)
        FX.sound(s,.90,id=="FirePea" and "sunStep" or "bud"..id,gain,1)
    elseif u.kind=="Melon" then
        local drop=ease(t,.04,.63)
        p.pos=origin-forward*3.5*(1-drop)+up*(.68*bump(t,.64,.34)+2.62*bump(t,.01,.64))
        p.spin=Display.reduce and 0 or -2*pi*drop
        p.squash=.27*bump(t,.58,.18)+.12*bump(t,.97,.19)
        p.tilt=.16*sin(t*17)*bump(t,.68,.79)
        FX.burst(s,.63,"leaf",origin+up*.27,26,2.66,.45,true)
        FX.sound(s,.155,"melonThrow",gain,1.08,"grow"..i)
        FX.sound(s,.625,"melonSmash",gain,.97,"root"..i)
        FX.beat(s,scene,.636,.21,.18)
    elseif u.kind=="Pea" then
        local spring=span(t,.12,.75)
        local flight=4*spring*(1-spring)
        local y=-3.56*(1-ease(t,.03,.28))+flight*4.4+1.01*bump(t,.88,.29)+.29*bump(t,1.21,.17)
        p.pos=origin+up*y
        p.spin=Display.reduce and 0 or -2*pi*ease(t,.22,.70)
        p.squash=.27*bump(t,.724,.18)+.12*bump(t,1.14,.10)-.098*bump(t,.12,.21)
        p.flick=.54*sin(24*t)*bump(t,.72,.72)
        p.mouth=.30*bump(t,1.18,.29)
        p.tilt=.20*bump(t,1.08,.35)
        FX.burst(s,0,"leaf",origin+up*.16,20,2.52,.48,true)
        FX.burst(s,.16,"pea",origin+up*.36,15,2.36,.48)
        FX.burst(s,.75,"pea",origin+up*.35,26,3.7,.47)
        FX.burst(s,.75,"leaf",origin+up*.12,17,3.95,.43,true)
        FX.sound(s,.065,"brushPea",gain,1.07)
        FX.sound(s,.176,"fire",gain,.78)
        FX.sound(s,.75,"hit",gain,.84)
        FX.sound(s,1.15,"leaf",gain,1.29)
        FX.sound(s,1.34,"peaTick",gain,1.45)
        FX.beat(s,scene,.75,.3,.12)
    elseif u.kind=="Nut" then
        local drop=span(t,.02,.54)
        p.pos=origin-forward*(2.62*(1-drop))+up*(6.7*(1-drop*drop)+.56*bump(t,.656,.25))
        p.spin=Display.reduce and 0 or 2*pi*(1-drop)
        p.squash=.255*bump(t,.52,.15)+.084*bump(t,.89,.16)
        p.yaw=face+(i==1 and 1 or -1)*.69*bump(t,.62,.96)
        p.tilt=.134*sin(t*17)*bump(t,.6,.76)
        local shade=1-drop
        for n,key in ipairs({"thunder","fire","ice"}) do
            local a=n*2*pi/3+t*9
            if shade>0 then
                local at=p.pos+up*1.6+V(cos(a),sin(a),sin(2*a))*(1.62+shade*.44)
                FX.orb(s,key,at,.5*min(1,shade*5),"FallingOrb")
            end
        end
        FX.burst(s,.54,"soil",origin+up*.22,31,4.28,.54)
        FX.burst(s,.54,"leaf",origin+up*.21,33,5.9,.45,true)
        FX.burst(s,.9,"soil",origin+up*.22,13,2.4,.36,true)
        FX.sound(s,.03,"roll",gain,.81)
        FX.sound(s,.54,"clash",gain*1.15,.72)
        FX.sound(s,.54,"wallNut",gain,.65)
        FX.sound(s,.76,"thunder",gain*.68,1.18)
        FX.sound(s,.87,"burn",gain*.77,1.22)
        FX.sound(s,.98,"freeze",gain*.68,1.23)
        FX.beat(s,scene,.54,.70,.25)
        FX.beat(s,scene,.91,.32,.13)
    else
        local enter=ease(t,.12,.68)
        p.pos=origin+up*(-3.75*(1-enter)+2.37*bump(t,.255,.52))
        p.yaw=face+(Display.reduce and 0 or 2*pi*(1-enter))
        p.squash=.18*bump(t,.75,.14)
        p.flick=-.72*(1-enter)+.4*bump(t,.47,.41)
        p.tilt=.16*bump(t,.71,.22)+.21*bump(t,1.01,.26)
        p.mouth=.39*bump(t,.67,.25)+.49*bump(t,1.02,.28)
        local r=4.8*(1-ease(t,0,.51))
        for n,key in ipairs({"ice","blue"}) do
            local side=n==1 and 1 or -1
            local at=origin+V(side*r,1.47+side*1.16*sin(t*9),side*r*.43*cos(10*t))
            if r>.04 then FX.orb(s,key,at,.92,"CrossingOrb") end
            FX.burst(s,.44,key,origin+up*1.82,21,3.7,.52)
            local pulse=n==1 and .8 or 1.15
            FX.burst(s,pulse,key,origin+forward*1.68+up*2.55,16,2.35,.37)
            FX.sound(s,pulse,n==1 and "freeze" or "blueBurn",gain,1.21)
            FX.beat(s,scene,pulse,n==1 and .36 or .5,.18)
        end
        FX.sound(s,.06,"brushDouble",gain,.76)
        FX.sound(s,.44,"wallDouble",gain,.93)
    end
    if Display.reduce then p.pos=origin+up*max(0,p.pos.Y-origin.Y)*.24 end
    return p
end

-- Bring a scattered pair into one readable plane while keeping their actual
-- left/right order. The exit intersects the real rectangle, even at corners.
local function stage(s,scene,w,l)
    local a,b=w.to,l.to
    local delta=b-a
    local axis=delta.Magnitude>.01 and delta.Unit or V(1,0,0)
    local f=scene.field
    local center=V(f.x,a.Y,f.z)
    local mid=center:Lerp((a+b)*.5,.32)
    s.axis=axis
    s.side=V(-axis.Z,0,axis.X)
    if s.side.Z<0 then s.side=-s.side end
    s.yaw=math.atan2(axis.Z,axis.X)
    s.startYaw,s.otherYaw=w.facing or w.angle,l.facing or l.angle
    s.a,s.b=mid-axis*4.95,mid+axis*4.95
    local function edge(x,dir,r)
        if abs(dir)<.00001 then return math.huge end
        return (r-(dir>0 and x or -x))/abs(dir)
    end
    local offset=s.b-center
    s.run=min(edge(offset.X,axis.X,Rules.width*f.scale*.5),edge(offset.Z,axis.Z,Rules.height*f.scale*.5))+6
end
local function peas(s,scene,w,l)
    local t=s.t
    s.peaSkin=scene.actors[s.winner].skin
    s.peaForm=scene.actors[s.winner].form
    s.peaFive=scene.actors[s.winner].candy or scene.actors[s.winner].fifth
    local charged=s.peaFive and "citron" or "thunder"
    local seed=s.peaFive and "citron" or "pea"
    if scene.finisher and scene.finisher.squad==Rules.peaSquad.count then
        -- Replay only a confirmed gold KO, on the normal Pea result clock.
        local impact=Timing.impact.Pea
        s.goldImpact=impact
        local lip=s.a+s.axis*1.58+up*2.64
        local target=s.b+up*2.17
        local gather=ease(t,.24,.96)*(1-ease(t,.96,1.12))
        local release=bump(t,1.03,.37)
        w.pos=w.pos-s.axis*(gather*.52+release*.82)
        w.tilt=.19*gather+.31*release
        w.mouth=.59*gather+.38*release
        w.squash=.118*gather+.14*release
        w.flick=-.56*gather
        l.tilt=-.19*ease(t,.91,1.58)
        for j=1,4 do
            local a=j*pi*.5+.55
            local start=s.a+s.side*(cos(a)*2.31)+s.axis*(sin(a)*2.83)+up*.87
            FX.flight(s,seed,start,lip,.22+j*.056,.93,.48,"RecallSpark")
        end
        FX.gather(s,charged,lip,span(t,.31,1.03),3.48)
        FX.orb(s,charged,lip,2.19*gather,"SolarCharge")
        FX.flight(s,charged,lip,target,1.04,impact,2.48,"SolarPea")
        FX.sound(s,.72,"melonLift",.76,.92)
        FX.sound(s,1.04,"fire",1.26,.61)
        FX.sound(s,impact,"hit",1.24,.66)
        FX.sound(s,impact,"clash",.94,.84)
        FX.beat(s,scene,1.04,.37,.155)
        FX.beat(s,scene,impact,.86,.32)
        FX.burst(s,impact,charged,target,58,5.7,.51)
        FX.burst(s,impact+.04,"leaf",target,37,4.9,.45)
        return
    end
    local rise=span(t,.075,.52)
    local height=4.55*(2*rise-rise*rise)
    local stagger=0
    local push=0
    for j,fire in ipairs(Timing.volley) do
        local hit=fire+.155
        local dt=t-hit
        local kick=bump(t,fire,.122)
        local contact=bump(t,hit,.108)
        local bob=bump(t,hit,.221)
        push=push+kick
        height=height+.23*ease(dt,0,.069)+.42*bob
        stagger=stagger+contact
        local destination=s.b+up*(6.02+.23*(j-1))
        FX.flight(s,seed,s.a+s.axis*1.39+up*3.02,destination,fire,hit,.82,"VolleyPea")
        FX.burst(s,hit,seed,destination,21,2.68,.27)
        FX.sound(s,fire,"fire",.70,1+j*.072)
        FX.sound(s,hit,"hit",.84,.95+j*.092)
        FX.beat(s,scene,hit,.29+.035*j,.077)
    end
    local charge=ease(t,1.14,1.51)*(1-ease(t,1.51,1.64))
    local launch=bump(t,1.49,.226)
    local kick=push*.33+launch
    w.pos=w.pos-s.axis*(kick*.54+charge*.65)
    w.tilt=.46*ease(t,.16,.51)+.17*kick+.16*charge
    w.flick=.31*push-.46*charge
    w.mouth=.15*push+.61*charge+.22*launch
    w.squash=.113*kick+.102*charge
    l.pos=l.pos+up*height
    l.spin=Display.reduce and 0 or 2*pi*ease(t,.115,.608)+.44*stagger
    l.squash=.2*stagger+.17*bump(t,.01,.13)
    FX.burst(s,.11,"leaf",l.pos+up*(1.5-height),24,3.8,.42)
    local lip=s.a+s.axis*.98+up*3.32
    FX.gather(s,seed,lip,span(t,1.12,1.495),3.8)
    FX.flight(s,seed,lip,s.b+up*7.23,1.49,1.64,2.76,"GiantPea")
    FX.sound(s,.105,"wallPea",1.12,.77)
    FX.sound(s,1.17,"brushPea",1.05,.58)
    FX.sound(s,1.343,"peaTick",1.26,.83)
    FX.sound(s,1.49,"fire",1.42,.6)
    FX.sound(s,1.64,"hit",1.32,.64)
    FX.sound(s,1.64,"clash",.96,.89)
    FX.beat(s,scene,.10,.49,.126)
    FX.beat(s,scene,1.64,.8,.30)
    FX.burst(s,1.64,seed,s.b+up*7.23,112,6.3,.57)
    FX.burst(s,1.64,"leaf",s.b+up*7.23,31,5.31,.51)
end

local function nut(s,scene,w,l)
    local t=s.t
    local load=ease(t,0,.83)
    local rush=span(t,.82,1.16)^2
    local stop=ease(t,1.28,1.84)
    local amount=load*(1-rush)
    w.pos=w.pos-s.axis*(1.56*amount)+s.axis*(7.51*rush+2.62*stop)
    w.squash=.186*amount+.18*bump(t,1.13,.18)+.097*bump(t,1.78,.19)
    w.spin=Display.reduce and 0 or -2*pi*(load+rush+.5*stop+.50*ease(t,1.48,1.89))
    w.tilt=.11*sin(t*22)*amount
    local center=w.pos+up*1.56
    local hit=s.b-s.axis*.6+up*1.59
    for j,key in ipairs({"thunder","fire","ice"}) do
        local phase=(j-1)*2*pi/3
        local a=phase+2*pi*load
        local d=3.2-1.75*load
        local orbit=center+(up*sin(a)+s.side*cos(a))*d
        local armor=center+s.axis*({0,-1.15,1.11})[j]+up*({1.32,.22,-.12})[j]
        local at=orbit:Lerp(armor,ease(t,.5,.82))
        if t<1.16 then
            FX.orb(s,key,at,(.3+.74*ease(t,.09,.35)),"Power_"..key)
            if t>=.82 then
                FX.gather(s,key,at,span(t,.82,1.16),2.14)
            end
        end
        local blast=hit+(s.side*cos(phase)+up*sin(phase))*.67
        FX.burst(s,1.16,key,blast,59,6.74,.68)
        FX.sound(s,1.16,key=="ice" and "freeze" or key=="fire" and "burn" or "thunder",.94,.81)
    end
    FX.burst(s,.78,"leaf",s.a-s.axis+up*.24,26,4.41,.46,true)
    FX.burst(s,.91,"soil",s.a+up*.14,28,4.32,.39,true)
    FX.burst(s,1.16,"leaf",s.b+up*.12,33,6.7,.54,true)
    FX.burst(s,1.74,"soil",s.b+up*.15,21,3.21,.4,true)
    FX.sound(s,.20,"thunder",.54,1.33)
    FX.sound(s,.44,"brushNut",1.28,.63)
    FX.sound(s,.65,"roll",1.1,.74)
    FX.sound(s,.88,"roll",1.16,1.31)
    FX.sound(s,1.16,"wallNut",1.23,.60)
    FX.sound(s,1.22,"clash",1.12,.72)
    FX.sound(s,1.76,"brushNut",1.2,.78)
    FX.beat(s,scene,.79,.38,.18)
    FX.beat(s,scene,1.16,1,.40)
    FX.beat(s,scene,1.76,.31,.15)
end

local function double(s,scene,w,l)
    local kit=scene.actors[s.winner].aceKit
    if kit then
        require(Storage:WaitForChild("AceFinale")).play(s,scene,w,l,kit)
        return
    end
    local t=s.t
    local lift=ease(t,.53,1.0)
    local load=ease(t,.57,1.14)*(1-ease(t,1.14,1.36))
    local recoil=bump(t,.24,.2)*.5+bump(t,1.15,.29)
    w.pos=w.pos-s.axis*(.64*load+.61*recoil)
    w.tilt=.21*lift+.11*recoil
    w.flick=-.46*load+.4*recoil
    w.mouth=.46*load+.24*recoil
    w.squash=.092*load+.14*recoil
    l.pos=l.pos+up*(1.96*lift)
    local from=s.a+s.axis*1.52+up*2.48
    local impact=s.b+up*3.68
    local cold=s.b+up*1.79
    FX.flight(s,"ice",from,cold,.24,.398,1.42,"IceShot")
    FX.burst(s,.398,"ice",cold,48,3.86,.51)
    if t>=.398 and t<1.36 then
        FX.freeze(s,l.pos,ease(t,.398,.634),ease(t,.94,1.36))
        FX.gather(s,"ice",l.pos+up*2,span(t,.42,1.18),3.95)
    end
    local mouth=from-s.axis*.41+up*.43
    FX.gather(s,"blue",mouth,span(t,.61,1.15),4.1)
    if t>.64 and t<1.15 then FX.orb(s,"blue",mouth,load*1.94,"BlueCharge") end
    FX.flight(s,"blue",mouth,impact,1.15,1.36,2.1,"BlueShot")
    FX.burst(s,1.36,"ice",impact,91,6.24,.69)
    for _,dir in ipairs({-1,1}) do
        FX.burst(s,1.36,"blue",impact+s.side*dir,49,6.51,.6)
    end
    FX.sound(s,.24,"fire",.91,1.21)
    FX.sound(s,.398,"freeze",.95,.74)
    FX.sound(s,.562,"freeze",.78,1.23)
    FX.sound(s,.759,"blueBurn",.87,.68)
    FX.sound(s,.994,"crack",.77,1.21)
    FX.sound(s,1.15,"fire",1.16,.70)
    FX.sound(s,1.36,"crack",1.14,.74)
    FX.sound(s,1.36,"blueBurn",1.21,.72)
    FX.sound(s,1.36,"wallDouble",1.12,.72)
    FX.sound(s,1.47,"freeze",.68,1.35)
    FX.beat(s,scene,.398,.43,.147)
    FX.beat(s,scene,1.36,.91,.35)
end

local function celebrate(s,p)
    local age=s.t-s.duration
    local t=age%3.7
    local weight=ease(age,-.36,.03)
    p.yaw=heading(p.yaw,math.atan2(s.side.Z,s.side.X),weight*(s.kind=="Torch" and .323 or .82))
    if s.kind=="Torch" then
        p.proud=weight
        p.tilt=p.tilt+weight*(.175+.059*sin(4.74*t))
        p.mouth=.17*bump(t,.12,.28)
    elseif palette[s.kind] then
        p.tilt=p.tilt+(.13+.115*sin(7*t))*weight
        p.mouth=.37*bump(t,.18,.43)
        if age>=0 and t<.84 then
            for i=1,4 do FX.orb(s,palette[s.kind],p.pos+up*(1.6+t*2.4)+s.axis*sin(t*5+i*1.57),.22*(1-t/.84),"Confetti") end
        end
    elseif s.kind=="Pea" then
        local hop=bump(t,.06,.33)+.58*bump(t,.43,.29)
        p.pos=p.pos+up*(Display.reduce and .17 or .82)*hop
        p.tilt=p.tilt+weight*(.17+.32*hop)
        p.flick=.49*hop
        if age>=0 and t<1 then
            local lead=V(cos(p.yaw),0,sin(p.yaw))
            for j=1,3 do
                local h=span(t,.12*j,.12*j+.54)
                if h>0 and h<1 then
                    local v=p.pos+lead*(1.38+h*1.65)+up*(2.92+1.61*bump(h,0,1))
                    FX.orb(s,"pea",v,.32*(1-h),"VictoryPea")
                end
            end
        end
    elseif s.kind=="Melon" then
        p.tilt=.128*sin(t*8)*weight
    elseif s.kind=="Nut" then
        p.yaw=p.yaw+(Display.reduce and 0 or 2*pi*ease(t,.04,.64))
        p.tilt=.19*sin(10*t)*bump(t,.56,.96)
    elseif s.aceStyle then
        p.tilt=p.tilt+.16*weight
        p.flick=.31*weight*bump(t,.098,.39)
    else
        p.tilt=p.tilt+.19*weight
        p.flick=.2*weight
        if age>=0 and t<1.31 then
            local head=p.pos+up*2.35
            for i=1,5 do
                local v=head-s.axis*(1+.62*sin(i*11))+up*(1.4*t+.69*cos(i+3*t))
                FX.orb(s,"blue",v,.21*(1-t/1.31),"VictoryFlame")
            end
        end
    end
end

local function melon(s,scene,w,l)
    require(Storage:WaitForChild("Melon")).finish(s,scene,w,l,FX)
end
-- The dragon meshes are drawn by GardenFX after the winner's animated
-- joints are resolved. This timeline drives only the two poses and local cues.
local function dragon(s,scene,w,l)
    local t,at=s.t,w.impact
    local crouch=ease(t,.14,.415)*(1-ease(t,.442,.676))
    local roar=ease(t,.434,.702)*(1-ease(t,.977,1.442))
    local dive=ease(t,1.55,at)
    local recoil=bump(t,at,.368)
    local k=Display.reduce and .49 or 1
    w.squash=.753*crouch+.31*recoil
    w.fan=ease(t,.18,.473)*(1-ease(t,at+.02,at+.493))
    w.tilt=k*(-.31*crouch+.635*roar+.19*ease(t,1.01,1.358)-.15*dive-.194*recoil)
    w.mouth=roar+.784*bump(t,1.78,.486)
    l.tilt=-k*(.194*ease(t,.775,1.462)+.254*recoil)
    s.dragonImpact=at
    s.dragonLift=ease(t,.436,1.161)*(1-ease(t,1.745,at+.209))
    FX.sound(s,.241,"riseTorch",1.03,.91)
    FX.sound(s,.538,"budTorch",.873,.727)
    FX.sound(s,.663,"roarTorch",.718,.811)
    FX.sound(s,.968,"brushNut",.86,.72)
    FX.sound(s,1.283,"brushPea",.749,.766)
    FX.sound(s,1.522,"diveTorch",1.036,1.122)
    FX.sound(s,at,"roarTorch",1.227,.873,"crash")
    FX.sound(s,at,"hit",.879,.667,"weight")
    FX.sound(s,at+.104,"burn",1.026,.793)
    FX.sound(s,at+.568,"brushPea",.416,.734,"snort")
    FX.beat(s,scene,.657,.356,.174)
    FX.beat(s,scene,1.53,.204,.121)
    FX.beat(s,scene,at,.996,.311)
    local blue=scene.actors[s.winner].torchFive
    local fire=blue and "blue" or "fire"
    FX.burst(s,.606,fire,s.a+up*1.534,blue and 16 or 23,3.522,.484)
    FX.burst(s,at,fire,s.b+up*1.67,blue and 29 or 47,blue and 5.79 or 6.436,blue and .46 or .63)
    FX.burst(s,at+(blue and .136 or .078),"soil",s.b+up*.241,blue and 15 or 23,4.271,.398,true)
end
-- The victory shot is independent of how the match ended. The muzzle
-- and the shell use the same show clock, even when the winner never cast E.
local function coconut(s,scene,w,l)
    local t,impact=s.t,w.impact
    local launch=impact-.45
    s.drillLaunch,s.drillImpact=launch,impact
    local brace=ease(t,.17,launch-.09)
    local recoil=bump(t,launch,.38)
    w.drillLoad=t<launch and span(t,launch-.51,launch) or 0
    w.drillAge=t<launch and 20 or t-launch
    w.squash=.19*bump(t,.24,.52)
    w.tilt=-.119*brace*(1-ease(t,launch,launch+.34))
    w.mouth=.68*recoil
    l.tilt=-(Display.reduce and .067 or .23)*ease(t,launch+.14,impact)
    FX.sound(s,launch-.24,"drillCore",.77,1.08)
    FX.sound(s,launch,"budHusk",1.08,.86)
    FX.sound(s,launch+.012,"drillGust",.94,1.14)
    FX.sound(s,impact,"drillBreach",1.06,.94)
    FX.sound(s,impact+.056,"popHusk",1.03,.78)
    FX.beat(s,scene,launch,.35,.157)
    FX.beat(s,scene,impact,.86,.282)
end
local function frost(s,scene,w,l)
    local t,at=s.t,w.impact
    s.frostImpact=at
    local fire=at-.672
    w.frostWind=fire-t
    w.tilt=-.086*bump(t,.07,fire)+.073*bump(t,fire,.262)
    w.mouth=bump(t,fire-.035,.197)
    l.tilt=-.144*ease(t,at-.379,at)
    FX.sound(s,fire,"budFrost",.94,.827)
    FX.sound(s,at-.246,"freeze",.88,.851)
    FX.sound(s,at,"crack",.973,.733)
    FX.sound(s,at+.027,"popFrost",.95,.773)
    FX.beat(s,scene,at,.772,.261)
end
local function solar(s,scene,w,l)
    local at=Timing.impact.FirePea
    local release=at-.426
    local target=s.b+up*2.21
    local victor=scene.actors[s.winner].snapshot
    local result=victor and victor.fireFinish or {}
    s.sunAt,s.sunMode=at,result
    FX.sound(s,.035,"sunRush",.337,.813,"finalBreathe")
    FX.sound(s,release-.157,"sunLatch",.354,.872,"finalLock")
    FX.sound(s,release,"sunFire3",.701,.93,"finalCast")
    FX.sound(s,at,"sunHit3",.726,.941,"finalBurn")
    FX.sound(s,at+.044,"sunPyre",.814,1,"finalPyre")
    if result.mode=="pierce" or (result.banks or 0)>1 then
        FX.sound(s,at,"sunBreach",.312,.97,"finalBreak")
    end
    if s.t<release then w.solarCharge=ease(s.t,.045,release) end
    w.tilt=-.14*bump(s.t,.084,release)+.22*bump(s.t,release,.265)
    w.mouth=bump(s.t,release-.04,.196)
    local elapsed=s.t-at
    l.tilt=-.198*bump(s.t,at,.286)
    l.pos=l.pos+s.axis*(.208*ease(elapsed,0,.109))
    l.ignite=ease(elapsed,.003,.107)*(1-ease(elapsed,.248,.347))
    l.fade=ease(elapsed,.192,.338)
    FX.burst(s,at+.409,"fire",target,10,2.66,.353)
    FX.beat(s,scene,at,.44,.124)
    FX.beat(s,scene,at+.381,.321,.207)
end
local choreography={FirePea=solar,Pea=peas,Nut=nut,Double=double,Melon=melon,Torch=dragon,Husk=coconut,Frost=frost}
local function finish(s,scene)
    local i=s.winner
    local a,b=scene.actors[i],scene.actors[3-i]
    if not s.axis then stage(s,scene,a,b) end
    local impact=s.impact or Timing.impact[s.kind]
    local t=s.t
    local approach=ease(t,0,s.kind=="Double" and .24 or .42)
    local w=pose(a.to:Lerp(s.a,approach),heading(s.startYaw,s.yaw,approach))
    local l=pose(b.to:Lerp(s.b,approach),heading(s.otherYaw,s.yaw+pi,approach))
    w.finale,w.impact=t,impact
    if s.lake then
        -- A lake never enters the shared ballistic exit or its early winner close-up.
        s.stage=s.stage or require(Storage:WaitForChild("WinterLake"))
        s.stage.sample(s,scene,w,l,FX,Display.reduce)
        a.showPose,b.showPose=w,l
        if t>s.duration-.22 then celebrate(s,w) end
        return
    end
    if not choreography[s.kind] then
        local key=palette[s.kind]
        local at=impact-.416
        local a,b=s.a+up*2,s.b+up*1.57
        local rush=s.kind=="Boxer"
        local lob=s.kind=="Leaf" or s.kind=="Corn"
        local charge=span(t,.08,at)
        local u=span(t,at,impact)
        w.tilt=-.26*bump(t,.15,at)+.21*bump(t,at,.37)
        w.mouth=1.07*bump(t,at-.08,.324)
        FX.gather(s,key,a,charge,2.57)
        if rush then
            w.pos=w.pos+(s.b-s.a-s.axis*2.15)*(ease(t,.4,.71)-ease(t,impact+.06,impact+.68))
            for j=1,5 do
                local when=impact-(5-j)*.124
                FX.burst(s,when,key,b+up*(j%2)*.39,14,2.8,.26)
                FX.sound(s,when,"budBoxer",.78,1.2-j*.056)
                FX.beat(s,scene,when,.22,.09)
            end
        elseif lob or s.kind=="Loop" then
            if u>0 and u<1 then
                local arc=sin(pi*u)
                FX.orb(s,key,a:Lerp(b,u)+(lob and up*4.5 or s.side*2.7)*arc,1.87,"Harvest")
            end
        else
            FX.flight(s,key,a,b,at,impact,1.68,"Overdrive")
            if s.kind=="Puff" then
                for j=1,4 do FX.flight(s,key,a+s.side*sin(j)*1.37,b,at+.052*j,impact,.97,"Burst") end
            end
        end
        FX.burst(s,impact,key,b,65,5.7,.561)
        FX.sound(s,at,"bud"..s.kind,.99,.84)
        FX.sound(s,impact,"pop"..s.kind,1.14,.76)
        FX.beat(s,scene,impact,.81,.295)
    else choreography[s.kind](s,scene,w,l) end
    local stop=s.kind=="Nut" and .12 or .09
    local flight=span(t,impact+stop,s.duration-.14)
    l.squash=l.squash+.262*ease(t,impact-.026,impact+.022)*(1-ease(t,impact+stop,impact+stop+.084))
    if s.kind=="FirePea" then
        flight=ease(t,impact+.441,s.duration-.034)
    elseif s.aceStyle then
        -- The loser dissolves in the shaft. Keep the lens on it through the afterglow.
        flight=span(t,impact+.12,s.duration-.06)
    else
        l.pos=l.pos+s.axis*(s.run*flight)+up*(flight*(8.1-5.3*flight))
        l.spin=l.spin+(Display.reduce and 0 or (s.kind=="Nut" and 5 or 4)*pi*flight)
        l.fade=ease(flight,.73,1)
    end
    local relax=ease(t,impact+stop,s.duration-.08)
    w.tilt=w.tilt*(1-relax)
    s.target=(w.pos+l.pos)*.5+up*1.88
    s.separation=(w.pos-l.pos).Magnitude
    if s.kind=="FirePea" then
        local focus=ease(t,impact-.53,impact+.14)*(1-ease(t,impact+.519,s.duration))
        s.target=(w.pos+s.b)*.5+up*(2.07+.826*focus)+s.axis*(1.39*focus)
        s.separation=max(s.separation,10.4+1.34*focus)
    elseif s.aceStyle then
        local focus=ease(t,.16,.73)*(1-ease(t,1.79,2.19))
        s.target=(w.pos+s.b)*.5+up*(2.23+(Display.reduce and .55 or 1.42)*focus)+s.axis*(1.71*focus)
        s.separation=11.45
    elseif s.drillLaunch then
        -- Keep the contact and all five plates framed as the loser flies out.
        s.target=(w.pos+s.b)*.5+up*1.76+s.axis*(1.06*ease(t,s.drillLaunch,impact))
        s.separation=10.13
    elseif s.dragonLift then
        local air=s.dragonLift
        s.target=(w.pos+s.b)*.5+up*(1.88+(Display.reduce and 2.017 or 4.52)*air)
            +s.axis*(1.261*ease(flight,0,.47)-1.063*air)
        s.separation=9.9+5.9*air
    elseif s.slamLift then
        -- Frame the extended arm above the pair and ease off the departing
        -- target. Do not chase it across the arena during the recovery.
        local exit=ease(flight,0,.55)
        s.target=(w.pos+s.b)*.5+up*(1.88+1.21*s.slamLift)+s.axis*(1.54*exit)
        s.separation=max(9.9,(w.pos-s.b).Magnitude+1.89*s.slamLift)
    end
    s.winnerPos=w.pos
    s.exit=flight
    s.celebrating=t>=s.duration
    if t>s.duration-.36 then celebrate(s,w) end
    a.showPose,b.showPose=w,l
end

function Show.sample(scene,now,result)
    local s=scene.show
    if not s or (s.winner and not result) then return false end
    local t=max(0,workspace:GetServerTimeNow()-s.at)
    FX.begin(s,scene,now,t)
    s.shakeX,s.shakeY,s.hitZoom=0,0,0
    if s.winner then finish(s,scene)
    else
        for i,u in ipairs(scene.actors) do u.showPose=entrance(s,scene,u,i) end
    end
    FX.done(s)
    return true
end

function Show.afterPose(u)
    local p=u.showPose
    if not p then return end
    if abs(p.spin)>.0001 then
        local cf=C(p.pos)*A(0,-p.yaw,0)
        local rotated=cf*C(0,1.52,0)*A(0,0,p.spin)*C(0,-1.52,0)
        u.model:PivotTo(rotated)
        if u.faceBits then
            local delta=rotated*cf:Inverse()
            for _,part in ipairs(u.faceBits) do part.CFrame=delta*part.CFrame end
        end
    end
    if p.crystal and u.light then
        u.light.Enabled=true
        u.light.FillColor=p.iceTint
        u.light.FillTransparency=1-p.crystal
        u.light.OutlineColor=p.edgeTint
        u.light.OutlineTransparency=1-p.crystal*.91
    end
    if p.ignite and p.ignite>0 and u.light then
        local heat=p.ignite
        u.light.Enabled=true
        u.light.FillColor=Color3.fromRGB(255,83+math.floor(105*heat),28)
        u.light.FillTransparency=1-heat*(Display.reduce and .21 or .576)
    end
    if p.fade and p.fade>0 then
        local fade=p.fade
        if not u.exitParts then
            u.exitParts={}
            for _,part in ipairs(u.root:GetDescendants()) do
                if part:IsA("BasePart") then u.exitParts[#u.exitParts+1]=part end
            end
        end
        for _,part in ipairs(u.exitParts) do part.LocalTransparencyModifier=fade end
        u.light.Enabled=fade<.42
        if fade>=1 then u.departed=true end
    end
end

-- Keep both plants visible throughout the wind-up on narrow screens.
-- Side views reveal altitude. The winning pose inherits the final framing.
function Show.camera(scene,center,distance,aspect,strength)
    local s=scene.show
    local direction=V(0,.726,.69).Unit
    if not s or not s.t then return center,distance,direction end
    local t=s.t
    if s.winner then
        local angle=ease(t,0,.45)
        local follow=ease(s.exit,.58,1)
        local focus=s.target:Lerp(s.winnerPos+up*2.01,follow)
        if s.goldImpact and not Display.reduce then
            local track=ease(t,1.05,s.goldImpact)*(1-ease(t,s.goldImpact+.09,s.duration))
            focus=focus:Lerp(s.b+up*2.17,.53*track)
        end
        local close=ease(t,s.duration-.52,s.duration+.1)
        local radius=min(16.6,s.separation*.5+3.35)
        local d=max(19,(radius/aspect)/.306+2)
        local final=max(13.6,(s.goldImpact and 4.19 or 3.37)/aspect/.31+2)
        local shoulder=(s.side+up*(s.kind=="Nut" and .36 or .52)).Unit
        if s.kind=="FirePea" then
            local lift=ease(t,.76,1.38)*(1-ease(t,1.82,s.duration))
            shoulder=(s.side+up*(.55-.24*lift)-s.axis*.12).Unit
            d=max(d,19.2+1.75*lift)
        elseif s.aceStyle then
            local ascend=ease(t,.24,1.09)*(1-ease(t,1.55,2.13))
            shoulder=(s.side+up*(.448-.212*ascend)+s.axis*(.246-.42*ascend)).Unit
            d=max(d,20.61+1.42*ascend,(radius+.9)/aspect/.306+2)
        elseif s.drillLaunch then
            local charge=ease(t,.34,s.drillLaunch)
            local track=charge*(1-ease(t,s.drillImpact,s.drillImpact+.46))
            shoulder=(s.side+up*(.45-.16*track)+s.axis*(.22+.16*track)).Unit
            d=max(d,(radius+1.36)/aspect/.306+2)
        elseif s.dragonLift then
            local air=s.dragonLift
            shoulder=(s.side+up*(.496-.264*air)+s.axis*(.172+.117*air)).Unit
            d=max(d,21.38+12.63*air)
            if Display.reduce then d,final=d*1.11,final*1.1 end
        elseif s.slamLift then
            local air=s.slamLift
            -- The fruit extends behind the thrower during the initial crouch.
            local clearance=1.86*(1-ease(t,.51,1.02))
            d=max(d,19+5.2*air,(radius+clearance)/aspect/.306+2)
            shoulder=(s.side+up*(.52-.24*air)+s.axis*(.195+.082*air)).Unit
        end
        if Display.reduce then
            shoulder=(s.side+up*.88).Unit
            -- A higher view looks across the entire rear basket. Keep more
            -- room through the swing and soften the final camera push.
            if s.slamLift then d,final=d*1.18,final*1.12 end
        end
        if s.lake then
            shoulder,d,focus,close=s.stage.camera(s,aspect,Display.reduce)
        end
        direction=direction:Lerp(shoulder,angle).Unit
        center=center:Lerp(focus,angle)
        distance=distance+(d-distance)*angle
        distance=distance+(final-distance)*close
    else
        local weigh=ease(t,0,.34)*(1-ease(t,s.duration-.38,s.duration))
        center=center+up*(1.31*weigh)
        distance=distance+(max(24,11.85/aspect/.303+2)-distance)*weigh
    end
    if not Display.reduce and strength>0 then
        local right=up:Cross(direction).Unit
        center=center+(right*s.shakeX+up*s.shakeY)*strength*min(1.23,distance*.049)
        distance=distance*(1-.116*s.hitZoom*strength)
    end
    return center,distance,direction
end
return Show
