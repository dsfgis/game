-- Pure pose and effects clocks. Local +X faces the target. All distances are visual studs.
local Coconut={}
local sin,cos,pi,min,max,abs=math.sin,math.cos,math.pi,math.min,math.max,math.abs
local function clip(x) return max(0,min(1,x)) end
local function ease(x)
    x=clip(x)
    return x*x*(3-2*x)
end
local function pulse(t,start,peak,stop)
    return ease((t-start)/(peak-start))*(1-ease((t-peak)/(stop-peak)))
end
-- Gain multipliers for the existing recordings. Only a confirmed hit gets
-- the full impact impulse. The display settings still scale the final view.
Coconut.release={gain=1.48,other=1.14,strength=.182,remote=.12,duration=.147}
Coconut.impact={gain=1.62,other=1.32,strength=.52,duration=.239}
Coconut.crush={strength=.39,duration=.16}
function Coconut.wave(t)
    if t<0 or t>=1 then return 0 end
    -- One hard push, a smaller return, then a damped aftershock.
    return 1.15*sin(3.82*pi*t)*(1-t)^1.83
end
function Coconut.impactStrength(amount,direct)
    return direct and Coconut.impact.strength or amount>=30 and .19 or .14
end
-- One camera envelope per volley. The previous value can only add weight
-- to a following hit, never add another simultaneous camera track.
Coconut.shard={life=.29,span=.118,cap=.19}
function Coconut.streak(previous,now,e)
    local chained=previous and now-previous.at<=.21 and not previous.guard and not e.face
    local count=chained and previous.count+1 or 1
    local banks=min(2,e.banks or 0)
    local base=e.pinned and .134 or .104+.012*banks
    local kick=min(Coconut.shard.cap,base+.032*(count-1))
    if chained then kick=max(previous.kick,kick) end
    return {at=now,count=count,guard=e.face,total=(chained and previous.total or 0)+(e.amount or 0),
        kick=kick*(e.blocked and .68 or 1),pitch=1+.078*min(4,count-1)}
end
function Coconut.pin(age,reduce)
    if reduce or age>=.15 then return 0,0 end
    local t=clip(age/.15)
    return .143*sin(5*pi*t)*(1-t)^2,.135*(1-ease(t/.32))
end
-- A loaded shell points upward. The mouth drops level, the wheel leaves the
-- grass for roughly seven frames at 24 fps, then the assembly rocks to a stop.
function Coconut.motion(t,age,load,left,shot,idle,hit,side,reduce,cue)
    local recoil=pulse(age,0,.057,.39)
    local jump=clip((age-.018)/.294)
    local hop=4*jump*(1-jump)
    local land=pulse(age,.281,.353,.491)
    local bounce=pulse(age,.376,.508,.682)
    local lift=pulse(age,.003,.093,.266)
    -- The eyes close and the fuse leaves with the projectile. The downward
    -- follow-through starts during the jump, so there is no return to idle
    -- between release and recovery. Use the actual remaining cooldown to wake.
    local resting=shot and ease((left-.35)/.34) or 0
    local spent=resting*ease(age/.347)
    local closing=shot and ease((left-.481)/.18) or 0
    local wake=shot and pulse(-left,-.65,-.246,-.043) or 0
    local breathe=reduce and 0 or sin(5.48*age-.583)
    local low=ease(load/.72)*(1-ease((load-.742)/.258))
    local snap=ease((load-.803)/.197)
    local brace=load>0 and ease(load*3.8) or 1-ease(age/.157)
    local fire=cue.mouth or 0
    local power=reduce and .30 or 1
    local p={}
    p.dip=.206*low-.079*snap
    p.travel=power*(-.598*recoil+.113*bounce-.073*low)
    p.rise=power*(.739*hop+.111*bounce-.067*low-.046*land)
    p.axle=power*(.291*lift-.132*land-.058*bounce-.064*low)
    p.x=p.travel-.117*hit+power*(-.242*recoil-.162*fire-.107*low+.101*snap)
    p.y=1.53+p.rise+.044*idle-.376*(cue.squash or 0)-.081*hit-.092*spent
        +power*(-p.dip-.089*land+.093*lift+.054*bounce+.064*wake)
    p.tilt=.426+.052*idle-.211*hit+(cue.tilt or 0)-.569*spent-.245*brace
        +power*(.228*lift-.138*land+.129*bounce+.078*fire+.111*wake+.031*spent*breathe)
    p.roll=-.085*side
    p.turn=-.136*side*(1-.97*max(brace,load,lift))
    p.curl=power*(-.232*low+.524*pulse(age,.021,.137,.43)-.16*bounce+.174*wake)+.036*idle
    p.brow=.032*idle-.113*load-.131*recoil+.054*hit-.117*spent+.045*wake
    p.shut=max(.971*ease((load-.759)/.211),.99*closing)
    p.dim=spent*(.419-.073*breathe)
    p.fuse=.048*idle+power*(.181*low-.107*snap+.167*recoil-.076*land+.233*wake)
    p.spark=1+.112*sin(23*t)+.078*sin(41*t)+load*(.48+.21*sin(6*load+11*load^2))+.394*wake
    if reduce then p.spark=1 end
    p.fused=not shot or left<=.417
    p.lit=not shot or left<=.228
    return p
end
function Coconut.frames(p,base,C,A)
    local part={}
    local head=base*C(p.x,p.y,0)*A(p.roll,p.turn,p.tilt)
    local axle=base*C(p.travel,p.rise,0)*C(-.714,.585,0)*A(0,0,p.axle)*C(.714,-.585,0)
    part.head,part.foot=head,axle
    part.eyes=head
    part.brow=head*C(0,p.brow,0)
    part.skirt=axle*C(-.714,1.091,0)*A(0,0,p.curl)*C(.714,-1.091,0)
    part.fuse=head*C(-.593,1.01,0)*A(0,0,p.fuse)*C(.593,-1.01,0)
    part.spark=part.fuse
    return part
end
-- Local +X follows the incoming chip. Broken shell kicks back towards the
-- entry side and the softer droplets fan out around both sides of the cheek.
local function shatter(t,seed,sparse,reduce,put,contact)
    local u=t/Coconut.shard.life
    if u<0 or u>=1 then return end
    local pin=contact and contact.pinned
    local banks=contact and contact.banks or 0
    local weight=(pin and 1.14 or 1+.052*banks)*(reduce and .68 or 1)
    local f=1-(1-u)^3
    local fade=ease((u-.44)/.56)
    if not reduce and not sparse and t<.084 and not (contact and contact.dim) then
        local r=(.43+.34*ease(t/.05))*weight
        put("Aura",-.12,.05,0,.39*r,r,r,0,0,0,.38+.62*ease(t/.084))
    end
    for j=1,(sparse and 4 or 9) do
        local shell=j%3==1
        local side=j%2==0 and 1 or -1
        local a=seed*.89+2.4*j
        local rise=(.46+.23*(j%5))*(pin and 1.21 or 1)
        local h=rise*(1-(1-u*1.86)^2)-u*u*(pin and .45 or .81)
        local forward=shell and -(.28+1.31*f) or .12+(.24+.77*cos(a))*f
        local spread=side*(.21+f*(.84+.19*(j%5)))
        local r=(shell and .48 or .37)*(1-.53*u)*(.95+.14*sin(a))*weight
        put(shell and "Pith" or "CoconutMilk",forward*weight,h*weight,spread*weight,
            r*(shell and 1.36 or 1.52),r,r,a+u*6*weight,-side*1.19,
            shell and a+u*11*weight or .91-1.93*u,.03+.97*fade)
    end
end
-- Draw an ordered list of local mesh placements so the renderer and the review
-- movie share all timing. Each effect is anchored at an authoritative event.
function Coconut.effects(stage,t,seed,sparse,reduce,put,contact)
    local power=reduce and .54 or 1
    if stage=="shatter" then return shatter(t,seed,sparse,reduce,put,contact) end
    if stage=="flight" then
        local grow=.86+.14*ease(t/.058)
        local beat=reduce and 1 or 1+.106*sin(t*58)
        local spin=reduce and 0 or t*16
        put("SunShell",0,0,0,grow,grow,grow,spin,0,0,0)
        put("WickLight",-1.681*grow,.166*grow*cos(spin),.166*grow*sin(spin),beat*.284,beat*.284,beat*.284,-.51,0,spin*.38,0)
        put("Aura",.111,0,0,grow*1.105,grow*1.105,grow*1.105,0,0,0,reduce and .96 or .876)
        if not sparse and not reduce then
            for sign=-1,1,2 do
                put("SlipCurl",.03,0,0,grow,grow,grow,sign*pi/2+.25*sin(t*13),0,0,.53)
            end
            for j=1,3 do
                local u=(t*6+j*.36)%1
                local a=seed+j*2.4+spin*.65
                local d=.46+.48*u
                put("Pith",-1.26-1.28*u,d*sin(a),d*cos(a),.16,.12,.126,a,0,a*2,.24+.74*u)
            end
        end
        return
    end
    if stage=="bloom" then
        -- One pressure ring peels away from the launch point. It changes from
        -- honey to ash and fades where the shot began, even if the actor turns.
        local a=clip(t/.391)
        if a>=1 then return end
        local r=.602+.66*ease(t/.146)+.21*a
        local grey=ease((t-.044)/.075)
        put("Pressure",.03+.597*a,.024+.243*a,0,r*.75,r,r,t*.328,0,.269,
            min(1,.072+.218*grey+.71*ease((t-.102)/.278)+(reduce and .26 or 0)),grey)
        if t<.089 then
            local b=1-ease(t/.089)
            put("Aura",.053,0,0,.37,.95,.95,0,0,0,1-b*.47*power)
        end
        if not sparse then
            for j=1,5 do
                local z=j*2.4
                local m=.104+.23*a
                put("Mist",.35+.55*a,r*.67*cos(z)+.325*a,r*.67*sin(z),m,m*1.48,m,
                    z,0,0,.68+.32*a)
            end
        end
        return
    end
    if stage=="scatter" then
        local u=t/.394
        if u>=0 and u<1 then
            local n=sparse and 5 or 12
            local f=1-(1-u)^2
            for j=1,n do
                local milk=j%3~=0
                local a=seed*1.79+j*2.4
                local reach=(.81+2.32*f)*(.8+.099*(j%4))*power
                local h=(.79+.35*(j%4))*4*u*(1-u)-1.13*u*u
                local r=.44*(1-.69*u)*(.83+.126*(j%3))*power
                put(milk and "CoconutMilk" or "Pith",cos(a)*reach,h*power,sin(a)*reach,
                    r*(milk and 1.44 or 1),r,r,j+u*7*power,-a,milk and .83-1.82*u or u*12*power,
                    .06+.94*ease((u-.57)/.43))
            end
        end
    end
    if stage~="scatter" or t>=.521 then return end
    -- The short flash precedes the steam. Never create a second burst for the
    -- associated damage event, which may have a different position and seat.
    if t<.145 then
        local r=(1.119+1.081*ease(t/.062))*(1-.34*ease((t-.092)/.053))*power
        put("BurstStar",0,.023,0,r,r,r,-.805,0,.37+seed*.684,
            min(1,.04+.957*ease((t-.075)/.07)+(reduce and .28 or 0)))
        put("Aura",0,.04,0,r*.708,r*.708,r*.708,0,0,0,.47+.53*ease(t/.14))
    end
    -- The persistent shell pieces follow the simulation in GardenFX.
    if t>.065 then
        local u=clip((t-.065)/.397)
        for j=1,(sparse and 3 or 7) do
            local a=j*2.4+seed
            local r=(.291+.159*(j%3))*(.65+.824*ease(u*3))*power
            local f=.29+.69*u
            put("Mist",cos(a)*f,.593*u+sin(a)*f,-.61*f*sin(a),r*1.17,r,r,0,a,0,
                1-.49*pulse(u,0,.216,1))
        end
    end
end
return Coconut
