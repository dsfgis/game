-- Draw the server's shell and pinned-chip events in the shared per-court
-- garden pool. No local targeting, damage or changes to the physical rails.
return function(C,Audio,Display,Coconut,point,mesh,dot,orb)
local FX={}
local F,A,V,rgb=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromRGB
local sin,cos,pi,min,max,clip=math.sin,math.cos,math.pi,math.min,math.max,math.clamp
local bark,rim,milk,foam=rgb(104,43,21),rgb(220,124,50),rgb(255,240,188),rgb(231,255,249)
local soil,clay,straw=rgb(67,40,23),rgb(155,89,43),rgb(215,166,96)
local cfg=C.spiral
local function yaw(x,y) return A(0,-math.atan2(y,x),0) end
local function ease(t) return 1-(1-clip(t,0,1))^3 end
local function beam(s,name,p,q,width,color,alpha)
    local len=(q-p).Magnitude
    if len<.01 then return end
    dot(s,name,F((p+q)*.5,q),V(width,width,len+.018),color,alpha,true)
end
local function flare(s,cf,r,alpha)
    if not mesh(s.seeds,"Pressure",cf,V(.58*r,r,r),alpha) then
        for j=1,8 do
            local a=j*pi*.25
            dot(s,"DrillPressure",cf*A(a,0,0)*F(0,r,0),V(.11,.09,r*.7),foam,alpha)
        end
    end
end
local function plate(s,cf,r,alpha)
    if not mesh(s.seeds,"DrillPlate",cf,V(r,r,r),alpha) then
        local f=cf*F(.14*r,.91*r,.12*r)*A(.81,.26,-.18)
        dot(s,"DrillPlate",f,V(2.27,.49,.7)*r,bark,alpha)
        dot(s,"DrillEdge",f*F(.21*r,.16*r,0),V(1.98,.23,.37)*r,milk,alpha)
    end
end
local hot,ember=rgb(255,183,60),rgb(255,79,23)
local function trail(s,cf,spin,r,level,boost)
    if Display.reduce or Display.trail<=0 then return end
    for j=1,(s.seeds.light and 1 or 2) do
        local outer=j==2
        local f=cf*A(spin*(outer and .49 or 1)+j*pi,0,0)
        local alpha=1-(outer and .44+.043*level or .68)*Display.trail
        local width=outer and 1.03+.044*level or .87
        local length=(outer and .94+.084*level or .80)+.51*boost
        if not mesh(s.seeds,outer and "SpiralWind" or "DrillAir",f,V(length,width,width)*r,alpha) then
            local p
            for k=0,8 do
                local u=k/8
                local t=(f*A(-u*6.88,0,0)*F((.6-3.6*u)*r*length,0,r*width*(.89+.25*sin(pi*u)))).Position
                if p then beam(s,"DrillAir",p,t,.117*(1-.69*u),foam,alpha) end
                p=t
            end
        end
    end
end
local function furrow(s,x,y,tx,ty,r,alpha)
    if Display.trail==0 then return end
    local p=point(s,x,y,-.064)
    local dx,dy=tx-x,ty-y
    local length=math.sqrt(dx*dx+dy*dy)*s.field.scale
    if length<.18 then return end
    local base=F(p)*yaw(dx,dy)
    local fade=1-(1-alpha)*Display.trail
    for side=-1,1,2 do
        local slot=base*F(length*.5,0,side*.58*r)
        local cf=side>0 and slot or slot*A(0,pi,0)
        if not mesh(s.seeds,"DrillSoil",cf,V(length,.89,.39*r),fade) then
            dot(s,"Plough",slot,V(length,.054,.34*r),soil,fade)
            dot(s,"PloughBank",slot*F(0,.023,side*.22*r),V(length,.12,.174*r),clay,fade)
        end
        local n=min(s.seeds.light and 3 or 10,math.floor(length/1.34))
        for j=1,n do
            local q=j*3.74+side*1.2
            local f=base*F(j*1.34-.38+.34*sin(q),.091,side*r*(.81+.3*sin(q*2)))*A(0,q,.31)
            dot(s,"PloughStone",f,V(.52,.29,.31)*(.72+.41*sin(q)),j%3==0 and straw or clay,fade,true)
            if not s.seeds.light and j%2==1 then
                dot(s,"TornSod",f*F(.12,.086,.18)*A(.76,q,.38),V(.56,.095,.21),rgb(98,140,46),fade)
            end
        end
    end
end
local function travelTime(d,at)
    -- Leave time for the final plate to click shut before a nearby wall.
    return clip((d.at+d.duration-at)*.46,.025,.214)
end
local function spinAt(d,t)
    if Display.reduce then return .3 end
    local age=d.at and max(0,t-d.at) or 0
    local u=d.duration and clip(age/max(.001,d.duration),0,1) or 0
    return (t-d.born)*19+age*(9+11*(1-(d.hp or 1))+5.7*u)+2.9*max(0,(u-.8)*5)^2
end
local function shellPose(s,z,d,t)
    local push=d.phase=="push"
    local elapsed=push and max(0,t-d.at) or 0
    local u=push and clip(elapsed/max(.001,d.duration),0,1) or 0
    local since=push and d.last and t-d.last-travelTime(d,d.last) or 1
    local growth=Display.reduce and 1 or ease((since+.03)/.11)
    local r=1.87*(1+cfg.growth*(d.n-1+growth))
    if push and not Display.reduce then
        local pulse=clip(since/.14,0,1)
        r=r*(1+(d.n==cfg.cap and .124 or .078)*sin(pi*pulse)-.075*sin(pi*clip((u-.73)/.27,0,1)))
    end
    local base
    local rot=yaw(d.nx,d.ny)
    if push and z.now then
        -- Follow the interpolated victim even on a 10 Hz observer connection.
        base=F(z.now.X,s.field.y+.93*r,z.now.Z)*rot*F(-r-.84,0,0)
    else
        local extra=clip(t-s.seeds.v.time,0,.025)*cfg.flight
        base=F(point(s,d.x+extra*d.nx,d.y+extra*d.ny,.95*r))*rot
    end
    return base,r,u,since
end
local sea=rgb(85,220,205)
local function suction(s,p,actor,t)
    local u=clip((t-p.at)/p.duration,0,1)
    local pivot=point(s,p.tx,p.ty,.045)
    local short=s.seeds.light or Display.reduce
    local turn=Display.reduce and 0 or u*5.4
    local span=(3.46-1.76*u*u)*(.64+.36*ease(u*4))
    -- Three tapered sweeps fold in on the destination. The long wake
    -- follows the path already travelled, including any bend past the gun.
    for j=1,3 do
        local previous
        local steps=short and 4 or 7
        for k=0,steps do
            local f=k/steps
            local a=j*2*pi/3+turn+1.64*f
            local r=span*(1.22-.94*f)
            local pos=pivot+V(r*cos(a),.37*(1-f)^2,r*sin(a))
            if previous then
                beam(s,"Inflow",previous,pos,.08+.19*sin(f*pi),k<=steps/2 and sea or foam,.09+.5*(1-f)^2)
            end
            previous=pos
        end
    end
    if Display.reduce or Display.trail<=0 then return end
    local pos=actor.now
    local tx,ty=C.drawPosition(p,t+.025)
    local x,y=C.drawPosition(p,t-.025)
    local heading=yaw(tx-x,ty-y)
    local power=sin(u*pi)
    -- The tight end of the helix is at midfield. Continue over the
    -- displaced plant as the last sliver of wind closes around its feet.
    local delta=pivot-pos
    local length=math.sqrt(delta.X^2+delta.Z^2)
    if length>1.5 and not p.turn then
        local stretch=length/3.78
        local cf=F(pivot+V(0,1.28,0))*yaw(delta.X,delta.Z)*F(-.69*stretch,0,0)
        for j=1,(short and 1 or 2) do
            local fade=(.45+.19*power)*min(1,(length-1.5)*.48)
            mesh(s.seeds,"DrillAir",cf*A(turn*1.74+j*pi,0,0),V(stretch,1.06,1.38),1-fade*Display.trail)
        end
    end
    for j=1,(short and 2 or 4) do
        local previous
        local steps=short and 4 or 7
        for k=0,steps do
            local f=k/steps
            local px,py=C.drawPosition(p,t-.19*f)
            local a=j*pi*.5+turn*1.5-2.16*f
            local base=k==0 and V(pos.X,s.field.y,pos.Z) or point(s,px,py,0)
            local v=(F(base)*heading*F(.42-.62*f,1.24+.93*cos(a),sin(a)*(1.62-.85*f))).Position
            if previous then
                local alpha=1-(1-f*.79)*(.23+power*.76)*Display.trail
                beam(s,"SuctionWake",previous,v,.068+.21*(1-f),j%2==0 and foam or sea,alpha)
            end
            previous=v
        end
    end
    for j=1,(short and 4 or 11) do
        local f=(u*1.61+.618*j)%1
        local a=turn+j*2.4+1.6*f
        local cf=F(pivot)*A(0,a,0)*F(span*(1.74-1.48*f),.09+1.65*f*f,0)*A(j,u*8,.52)
        dot(s,"Inrush",cf,V(.45,.12,.22)*(1-.55*f),j%3==0 and straw or milk,.2+.65*f,true)
    end
end
local function socket(s,cf,r,n,spin,since,boost,t)
    if Display.reduce then return end
    local short=s.seeds.light
    local full=n==cfg.cap
    local tip=cf*F(.89*r,0,0)
    local cycle=(t*2.9)%1
    if n>0 and since>=0 and since<.17 then
        local k=since/.17
        local joint=cf*A(spin+2*pi*(n-1)/cfg.cap-.84,0,0)*F(0,0,r*.93)
        orb(s,"SnapGlint",joint.Position,(full and 1.34 or .84)*(1-k),milk,.05+.92*k)
        flare(s,cf*F(.2*r,0,0),r*(.78+ease(k)*(full and 1.02 or .58)),.23+.76*k)
        for j=1,(short and 3 or full and 12 or 7) do
            local a=j*2.4
            local pos=joint*F(-1.37*k,.91*k*cos(a),1.68*k*sin(a))*A(a,.48,1.21)
            dot(s,"LockSpark",pos,V(.39,.081,.10)*(1-k*.69),j%2==0 and milk or hot,.05+.92*k)
        end
    end
    -- Expanding air at the contact patch, with trailing wood flecks.
    if not short then
        mesh(s.seeds,"Pressure",tip*F(-.64*cycle,0,0),V(.44,.62+cycle*.68,.62+cycle*.68)*r,.52+.47*cycle)
    end
    for j=1,(short and 4 or 9) do
        local k=(t*3.29+j*.618)%1
        local a=j*2.4+.17*spin
        local f=tip*A(a,0,0)*F(-k*(1.44+boost),(.37+.72*k)*r,0)*A(0,0,-.72)
        dot(s,"AirShear",f,V(.59+.54*boost,.075,.12)*(1-.42*k),foam,.18+.80*k)
        if n>=3 and j%2==0 then
            local spark=f*F(-.52*k,.34*k,0)*A(0,k,.29)
            dot(s,"CoreSpark",spark,V(.57+.36*boost,.112,.112),j%4==0 and hot or ember,k*k,true)
        end
    end
    if Display.trail<=0 then return end
    for j=1,(short and 1 or 3) do
        local f=cf*A(spin*.76+j*2.094,0,0)*F((j-2)*.26*r,0,0)
        local last
        for k=0,(short and 3 or 5) do
            local p=(f*A(-.29*k,0,0)*F(-.048*k,0,r*(1.02+.013*k))).Position
            if last then
                beam(s,"RindEcho",last,p,.16-.018*k,j==1 and rim or full and hot or milk,
                    1-(.78-.115*k)*Display.trail)
            end
            last=p
        end
    end
end
local function precrack(s,d,t)
    local left=d.at+d.duration-t
    if left>.127 or Display.reduce then return end
    local w=clip(1-left/.127,0,1)
    local at=point(s,d.tx+C.radius*d.wx,d.ty+C.radius*d.wy,.035)
    local f=F(at)*yaw(d.wx,d.wy)
    for sign=-1,1,2 do
        local p=at
        for j=1,4 do
            local q=(f*F(-(.29+.21*(j%2))*w,.13*j*w,sign*j*.68*w)).Position
            beam(s,"WallStress",p,q,.19-.024*j,j==1 and hot or soil,.16)
            p=q
        end
    end
end
-- The same core, slotted armour and opposing wind ribbons are used in
-- both the live attack and the victory shot. Only the pose comes from the show.
local function projectile(s,cf,spin,r,n,opening,boost)
    local f=cf*A(spin,0,0)
    local size=r*(1-.039*n)
    if not mesh(s.seeds,"SunShell",f,V(size,size,size),0) then
        orb(s,"DrillNut",f.Position,size*2,rim,0)
        for j=1,3 do
            orb(s,"DrillPit",(f*A(j*pi*2/3,0,0)*F(-.67*size,.73*size,0)).Position,.46,bark,0)
        end
    end
    local p=cf.Position
    dot(s,"DrillShade",F(p.X,s.field.y-.049,p.Z),V(r*1.92,.044,r*1.83),soil,.56)
    for j=1,n do
        local a=2*pi*(j-1)/cfg.cap
        local seat=f*A(a,0,0)*F(-opening*.22*r,opening*.24*r,opening*.26*r)
        plate(s,seat,r*.91,0)
        if n>=3 then
            if not mesh(s.seeds,"SpiralVein",seat,V(.93,.94,.94)*r,.12*(cfg.cap-n)) then
                dot(s,"HeatLine",seat*A(-1,0,0)*F(0,0,.94*r)*A(0,0,.4),V(1.15,.095,.12)*r,hot,.18)
            end
        end
    end
    if n>=3 then
        local core=f*F(.63*r,0,0)
        dot(s,"SpiralCore",core,V(1.38,.76,.76)*r,n==cfg.cap and milk or hot,.03)
        if n==cfg.cap then
            dot(s,"CoreIgnition",core,V(1.09,1.04,1.04)*r*(1+.43*opening),ember,.42)
            for j=1,5 do
                dot(s,"DrillTooth",core*A(j*2*pi/5,0,0)*F(.26*r,.29*r,0)*A(0,.37,-.51),
                    V(1.11,.156,.22)*r,foam,.09)
            end
        end
    end
    trail(s,cf,spin*.72,r,n,boost)
end

-- A presentation-only shot in the winner's local +X direction. Do not
-- fabricate a live drill, consume a pin or fire another damage event.
function FX.finale(s,show,muzzle)
    local t,launch,impact=show.t,show.drillLaunch,show.drillImpact
    if t<launch-.51 or t>=impact+.47 then return end
    local rot=A(0,-show.yaw,0)
    local origin=F(show.a)*rot*F(1.88,1.77,0)
    local start=muzzle or origin
    if t<launch then
        local load=clip(1-(launch-t)/.51,0,1)
        orb(s,"DrillFuse",start.Position,.26+.81*load,milk,.27)
        if not Display.reduce and Display.trail>0 then
            for j=1,s.seeds.light and 4 or 9 do
                local k=(load*1.76+j*.618)%1
                local f=start*A(j*2.4+3*load,0,0)*F(.13+1.48*(1-k),.33+1.22*(1-k),0)
                dot(s,"WindIn",f*A(0,0,-.62),V(.82,.089,.128),foam,1-.84*load*sin(pi*k))
            end
        end
        return
    end
    local cap=cfg.cap
    local dt=t-impact
    local u=clip((t-launch)/(impact-launch),0,1)
    local extend=ease(u/.36)
    local lock=clip(u/.31,0,1)
    local r=.51+1.01*extend
    local spin=Display.reduce and .3 or u*(8.1+4.9*u)
    local contact=F(show.b)*rot*F(-2.39,1.75,0)
    if dt<.06 then
        local drive=u*(1.23-.23*u)
        local at=origin.Position:Lerp(contact.Position,drive)
        local press=clip(dt/.06,0,1)
        local cf=F(at)*rot*F(.36*press,.12*sin(pi*u),0)
        local open=Display.reduce and 0 or .84*sin(pi*lock)
        local size=r*(1-.12*press)
        projectile(s,cf,spin,size,cap,open,.27+.64*u)
        if u>.24 and dt<0 then socket(s,cf,size,cap,spin,1,u,t) end
        if dt<0 then return end
    end
    -- Split from the actual impact pose, with the rind travelling back
    -- towards the shooter while the defeated plant continues forwards.
    if not Display.reduce then
        for wave=1,2 do
            local q=(dt-(wave-1)*.103)/.314
            if q>=0 and q<1 then
                local f=contact*F(1.92-.54*wave*q,0,0)
                flare(s,f,.79+(wave==1 and 2.78 or 3.56)*ease(q),.18+.82*q)
            end
        end
        local p=clip((dt-.06)/.399,0,1)
        if p>0 and p<1 then
            for j=1,cap do
                local a=spin+2*pi*(j-1)/cap
                local v=ease(p)
                local turn=a+1.33*v
                local pos=contact*F(.36-2.63*v,1.55*4*p*(1-p)-.83*p,0)*A(turn,0,0)
                    *F(0,.97*v,2.69*v)*A(1.95*v,.79*v,-1.71*v)
                if pos.Position.Y>s.field.y then
                    plate(s,pos,1.22*(1-.74*v),p*p)
                end
            end
        end
    end
end

local function live(s,actors,i,b,d,t)
    local short=s.seeds.light
    local me,z=actors[i],actors[3-i]
    if d.phase=="charge" then
        if not me.now then return end
        local ang=b.lockAim or d.aim or b.aim
        local level=clip(1-(b.wind-t)/cfg.charge,0,1)
        local muzzle=F(me.now)*A(0,-ang,0)*F(1.88,1.49,0)
        orb(s,"DrillFuse",muzzle.Position,.36+level*.84,milk,.18)
        if d.origin and b.lockAim and z.now and not Display.reduce and Display.trail>0 then
            local f=clip(1-(b.wind-t)/cfg.lock,0,1)
            local column=F(z.now.X,s.field.y+.37,z.now.Z)*A(0,0,-pi*.5)*A(3*f,0,0)
            local radius=2.26-.99*f
            mesh(s.seeds,"DrillAir",column,V(.43,radius,radius),1-.77*(1-f*f)*Display.trail)
        end
        for j=1,(short and 5 or 11) do
            local f=Display.reduce and .5 or (t*2.7+j*.43)%1
            local cf=muzzle*A(j*2.4+level*2,0,0)*F(.36+1.87*(1-f),1.58*(1-f),0)*A(0,.32,-.71)
            dot(s,"WindIn",cf,V(.91,.084,.113),foam,.12+.72*f)
        end
        return
    end
    local cf,r,u,since=shellPose(s,z,d,t)
    local held=d.phase=="push"
    local spin=spinAt(d,t)
    local boost=clip((u-.8)*5,0,1)
    local n=since<0 and not Display.reduce and d.n-1 or d.n
    if held then
        precrack(s,d,t)
        local x,y=d.ox,d.oy
        if z.now then x,y=C.fromWorld(s.field,z.now.X,z.now.Z) end
        furrow(s,d.ox,d.oy,x,y,r*.69,0)
    end
    local opening=0
    if n==cfg.cap and not Display.reduce then
        local span=min(.155,max(.045,(d.duration+d.at-d.last)*.46))
        opening=sin(pi*clip(since/span,0,1))
    end
    projectile(s,cf,spin,r,n,opening,boost)
    if held then
        socket(s,cf,r,n,spin,since,boost,t)
        if u>.79 and not Display.reduce then flare(s,cf*F(-r,0,0),r*(1.39-.64*(u-.79)),.39) end
        if not Display.reduce then
            for j=1,(short and 6 or 16+math.floor(boost*8)) do
                local k=(t*3.55+boost^2*.76+j*.382)%1
                local side=j%2==1 and 1 or -1
                local g=cf*F(r-(3.48+boost*1.96)*k,.16-.93*r+(4.37+boost*3.2)*k*(1-k),side*(.73*r+1.05*k))*A(k*7,side*k*5,.47)
                dot(s,"PloughSpray",g,V(.51,.29,.31)*(1-.55*k),j%3==1 and soil or clay,.08+.8*k,true)
            end
        end
        -- Highlight just the likeliest next pin, using the projected
        -- contact point. Only a server latch is allowed to move a chip.
        local due=d.pull*d.pullStep
        local lead=(due-u)*d.duration
        local nextPin,best=nil,math.huge
        if d.n<cfg.cap and due<=1.00001 and lead>=0 and lead<.16 then
            local k=.78*due+.22*max(0,(due-.8)*5)^2
            local x=d.ox+(d.tx-d.ox)*k-d.nx*(C.radius+cfg.radius)
            local y=d.oy+(d.ty-d.oy)*k-d.ny*(C.radius+cfg.radius)
            for _,part in pairs(s.seeds.rinds or {}) do
                local q=part.path
                local dist=(q.tx-x)^2+(q.ty-y)^2
                if q.owner==i and q.land<=t and dist<best then best,nextPin=dist,part end
            end
        end
        local j=0
        for _,part in pairs(s.seeds.rinds or {}) do
            local q=part.path
            if q.owner==i and q.land<=t and (part==nextPin or j<(short and 4 or 10)) and d.n<cfg.cap then
                j=j+1
                local primed=part==nextPin
                local rattle=Display.reduce and 0 or (primed and .221 or .049)*sin(t*48+q.id)
                if part.fixed and rattle~=0 then
                    s.seeds.resonating=true
                    part.rest=part.rest or part.shell.CFrame
                    part.shell.CFrame=part.rest*A(0,rattle*.63,rattle)
                    if part.band then
                        part.bandRest=part.bandRest or part.band.CFrame
                        part.band.CFrame=part.bandRest*A(0,rattle*.63,rattle)
                    end
                end
                local mark=point(s,q.tx,q.ty,.27+rattle)
                orb(s,"Resonance",mark,primed and .69 or .30,primed and hot or milk,.16)
                if primed and not Display.reduce then
                    for bit=1,5 do
                        local a=bit*2.4
                        local h=(1-lead/.16)*(.49+.14*bit)
                        local drift=F(mark)*A(0,a,0)*F(.55,h,0)*A(a,t*8,.5)
                        dot(s,"ChipRattle",drift,V(.22,.12,.13),bit%2==1 and hot or clay,.09,true)
                    end
                end
                dot(s,"RindFault",F(mark-V(0,.29,0))*A(0,q.id,0),V(1.15,.049,.114),soil,.24,true)
            end
        end
    end
end
function FX.draw(s,now,t)
    local v=s.seeds.v
    if v.result then return end
    s.drillHush=nil
    if s.seat and (s.drillVoices or v.balls[1].drill or v.balls[2].drill) then
        for i=1,2 do Audio.spiralDrive(s,i,v.balls[i].drill,t,now) end
    end
    if s.seeds.resonating then
        s.seeds.resonating=nil
        for _,part in pairs(s.seeds.rinds or {}) do
            if part.rest then
                part.shell.CFrame,part.rest=part.rest,nil
                if part.bandRest then part.band.CFrame,part.bandRest=part.bandRest,nil end
            end
        end
    end
    for i,b in ipairs(v.balls) do
        if b.drill then live(s,s.actors,i,b,b.drill,t) end
        if b.drawIn and s.actors[i].now then
            suction(s,b.drawIn,s.actors[i],t)
        elseif b.drillSlow and not b.drillHeld and s.actors[i].now then
            local p=s.actors[i].now
            for j=1,6 do
                local f=Display.reduce and .4 or (t*2.56+j*.29)%1
                local cf=F(p)*A(0,j*pi/3,0)*F(1.62,2.75-f*2.55,0)*A(0,0,.21)
                dot(s,"PressWind",cf,V(.091,.83,.16),foam,.22+.63*f)
            end
        end
    end
end
local function vibration(u)
    return sin(u*42*pi+4*u*u)*(.25+.25*u+.48*max(0,(u-.8)*5))*min(1,12*u,25*(1-u))
end
function FX.event(s,e,now,audible,shake,queue)
    local crash=e.fx=="DrillCrash"
    local load=e.kind=="gather"
    local launch=e.kind=="bloom"
    local snap=e.kind=="latch"
    local item=queue(s,e,now,crash and 5 or load and .51 or launch and .34 or snap and .43 or .22)
    local v=s.seeds.v
    local d=v.balls and v.balls[e.seat].drill
    if snap then
        item.travel=d and d.phase=="push" and travelTime(d,e.t) or 0
        item.at=now-min(item.travel,max(0,v.time-e.t))
    end
    if launch then s.actors[e.seat].fire=now end
    if e.kind=="catch" then s.actors[3-e.seat].shellReaction={at=now,angle=math.atan2(e.ny,e.nx)} end
    if not audible then return end
    if crash then
        s.drillPulse,s.drillHush=nil,nil
        Audio.spiralDrive(s,3-e.seat,nil)
        shake(s,now,e.nx,e.ny,e.blocked and .38 or .51+.026*e.level,.29,Coconut.wave,"crushPulse")
        Audio.play(s,"drillBreach",now,e.blocked and .84 or 1.23,.98-.02*e.level,"breach"..e.seat)
        Audio.play(s,"popHusk",now,1.21,.74,"drillEnd")
        item.layers={{at=.043,id="clash",gain=.82,pitch=.68,slot="drillMass"},
            {at=.094,id="crack",gain=.96,pitch=.87,slot="drillCrack"},
            {at=.175,id="melonPop",gain=.83,pitch=.76,slot="drillJuice"}}
        if e.level==cfg.cap then
            item.layers[4]={at=.236,id="wallNut",gain=1.06,pitch=.73,slot="drillFinal"}
            item.kick=shake
        end
    elseif load then
        Audio.play(s,"roll",now,.51,.72,"drillWind")
        Audio.play(s,"drillGust",now,.95,.87,"intake"..e.seat)
        item.layers={{at=.04,id="melonLift",gain=.45,pitch=.88,slot="drillIn"},
            {at=.29,id="brushNut",gain=.67,pitch=1.17,slot="drillWind"}}
    elseif launch then
        shake(s,now,-e.nx,-e.ny,.29,.16,Coconut.wave)
        Audio.play(s,"budHusk",now,1.57,.81,"drillLaunch")
        item.layers={{at=.046,id="melonLift",gain=1.04,pitch=.69,slot="drillGust"}}
    elseif snap then
        local delay=item.travel
        local left=delay-(now-item.at)
        local n=e.level
        local full=n==cfg.cap
        if left>.05 then
            Audio.play(s,"drillZip",now,.94+.12*n,clip(.21/left,.98,1.84),"zip"..e.seat)
        end
        local lock=max(0,delay-.025)
        item.layers={{at=lock,id="drillSnap",gain=.58+.061*n,pitch=1.07-.083*n,slot="plate"..e.seat},
            {at=delay+.006,id="wallNut",gain=.51+.10*n,pitch=.87-.052*n,slot="rim"..e.seat}}
        if n>=3 and left>.10 then
            item.layers[3]={at=lock+.046,id="crack",gain=.47,pitch=1.32,slot="double"..e.seat}
        end
        if full then
            Audio.play(s,"drillCore",now,.92,clip(.24/max(.01,left),1.08,1.84),"ignite"..e.seat)
        end
        if delay>0 then
            shake(s,now+left,e.nx,e.ny,full and .188 or .046+.014*n,full and .16 or .105,Coconut.wave,"shardPulse")
        end
    else
        shake(s,now,e.nx,e.ny,.34,.17,Coconut.wave)
        Audio.play(s,"wallNut",now,1.03,.68,"drillCatch")
        if d and d.phase=="push" then
            shake(s,now,e.nx,e.ny,.067,d.duration,vibration,"drillPulse")
        end
    end
end
local function grab(s,item,t)
    local e=item.e
    local d=s.seeds.v.balls and s.seeds.v.balls[e.seat].drill
    if not d or d.phase~="push" or t>=item.travel or Display.reduce then return end
    local start=point(s,e.x,e.y,.165)
    local goal,r=shellPose(s,s.actors[3-e.seat],d,e.t+t)
    local angle=spinAt(d,e.t+item.travel)+(e.level-1)*2*pi/cfg.cap-.84
    -- Intercept the rotating socket, then turn through a quarter circle
    -- and settle on the same face that receives the locking flash.
    local function orbit(f)
        local a=angle-(1-f)*pi*.5
        return (goal*A(a,0,0)*F(-.77*r*(1-f),0,r*(1.36-.43*f))).Position
    end
    local gate=orbit(0)
    local function curve(f)
        if f>=.64 then return orbit((f-.64)/.36) end
        local k=f/.64
        local side=e.level%2==0 and 1.71 or -1.71
        return start:Lerp(gate,k*(.57+.43*k))+V(-e.ny*side,2.68,e.nx*side)*(4*k*(1-k))
    end
    local u=t/item.travel
    local tip=curve(u)
    local cf=F(tip)*yaw(e.nx,e.ny)*A(u*7.14,0,.59)
    local own=e.seat==(s.seat or 1)
    if not mesh(s.seeds,own and "RindChip" or "RindChipHot",cf,V(1.29,1.29,1.29),0) then
        dot(s,"PullChip",cf,V(1.29,.42,.64),bark,0,true)
    end
    local p=tip
    orb(s,"ChipGlow",tip,.52,hot,.16)
    if u<.57 then
        for j=1,(s.seeds.light and 3 or 6) do
            local g=F(start)*A(0,j*2.4,0)*F(u*2.2,2.36*u*(1-u),0)*A(j,u*5,.51)
            dot(s,"PinSplinter",g,V(.27,.123,.15),j%2==0 and clay or straw,u*1.6,true)
        end
    end
    if Display.trail<=0 then return end
    for j=1,(s.seeds.light and 4 or 8) do
        local q=curve(max(0,u-j*.045))
        beam(s,"PullArc",p,q,.245-j*.026,j<=2 and milk or j<=5 and hot or ember,
            1-(1-j*.115)*Display.trail)
        p=q
    end
end
-- Crater and branching seam on the struck edge. Two faces at a corner.
local function wallScar(s,base,age,fade,r)
    local f=base*F(-.14,.49,0)
    local spread=.67+.33*ease(age/.16)
    dot(s,"CrushDent",f,V(.195,1.03,2.06)*r*spread,soil,fade)
    for j=-1,1,2 do
        for k=0,1 do
            local x=(k==0 and .13 or -.26)
            local from=(f*F(-.09,x,j*.32*r)).Position
            for n=1,3 do
                local to=(f*F(-.101,x+.17*sin(n*4+j),j*r*(.38+.38*n)*spread)).Position
                beam(s,"RailCrack",from,to,.09*(1-.21*n),soil,fade)
                from=to
            end
        end
        dot(s,"RunningMilk",f*F(-.154,.24-min(.51,age*.32),j*.53*r),V(.11,.23+min(.56,age),.165),milk,fade)
    end
end
-- The shock splits at the contact patch. Each branch follows a real rail,
-- including corner hits where the two outgoing runs are perpendicular.
local function splitRail(s,base,age,r,full,offset,length)
    if age<0 or age>.58 or Display.reduce then return end
    local light=s.seeds.light
    local u=clip(age/.52,0,1)
    local energy=(full and 1 or .78)*r
    local tint=full and rgb(136,243,232) or hot
    for sign=-1,1,2 do
        local room=(sign>0 and length-offset or offset)*s.field.scale
        if room>.42 then
            local reach=min(room-.14,5.84*energy)
            local head=reach*(1-(1-u)^2.4)
            local tail=head*u*u
            local len=head-tail
            if len>.04 then
                local cf=base*F(-.11,.41,sign*(head+tail)*.5)
                dot(s,"RailRip",cf,V(.33,.49*(1-u)+.06,len),tint,.22+.78*u*u)
                dot(s,"RailGlint",cf*F(-.16,.157,0),V(.14,.152,len),foam,.06+.94*u)
                local p=base*F(-.12,.49,sign*head)
                dot(s,"RailCrest",p*A(sign*.7,0,0),V(.42,.93,.3)*energy,milk,u*u)
            end
            -- Two staggered sprays peel back into the court, away from the victim.
            for j=1,light and 1 or 3 do
                local q=clip((age-.035*j)/(.31+.053*j),0,1)
                if q>0 and q<1 then
                    local z=sign*reach*(.21+.115*j+.32*q)
                    local h=.46+q*(1-q)*(6.4+1.85*j)*energy
                    local head=base*F(-(.32+q*(.72+j*.55))*energy,h,z)
                    local angle=math.atan2((6.4+1.85*j)*(1-2*q),.72+j*.55)
                    dot(s,"MilkJet",head*A(0,.33*sign,-angle),V(1.56-.75*q,.28,.29)*energy,milk,.08+.92*q*q)
                    if not light then
                        dot(s,"RimSplinter",head*F(.28,-.48,-sign*.36)*A(4*q,j,q*6),
                            V(.48,.238,.26)*energy,j==2 and bark or straw,q*q,true)
                    end
                end
            end
        end
    end
end
local function wreck(s,e,age)
    local light=s.seeds.light
    local full=e.level==cfg.cap
    local r=1+cfg.growth*e.level
    local fade=clip(age-4,0,1)
    local pivot=F(point(s,e.x,e.y,-.047))*yaw(e.nx,e.ny)
    local at=point(s,e.x+C.radius*e.wx,e.y+C.radius*e.wy,-.055)
    local impact=F(at)*yaw(e.wx,e.wy)
    local x,y=e.x+C.radius*e.wx,e.y+C.radius*e.wy
    if e.wx~=0 then
        local plane=F(at)*yaw(e.wx,0)
        wallScar(s,plane,age,fade,r)
        splitRail(s,plane,age,r,full,e.wx>0 and y or C.height-y,C.height)
    end
    if e.wy~=0 then
        local plane=F(at)*yaw(0,e.wy)
        wallScar(s,plane,age,fade,r)
        splitRail(s,plane,age,r,full,e.wy>0 and C.width-x or x,C.width)
    end
    furrow(s,e.ox,e.oy,e.x,e.y,r*1.26,fade)
    local depth=e.wx*e.wy~=0 and 1.34 or 1.09
    local spread=e.wx*e.wy~=0 and 1.37 or 2.89
    local bias=math.atan2(e.ny*e.wx-e.nx*e.wy,e.nx*e.wx+e.ny*e.wy)
    local size=r*ease(age/.17)
    if size>.01 then
        dot(s,"MilkPool",impact*F(-depth,.009,0),V(2.31,.079,2.56)*size,milk,.09+.91*fade)
        for j=1,(light and 5 or 8) do
            local a=(j*.618%1-.5)*spread
            local base=impact*A(0,a,0)
            local length=(2.19+(j*7%5)*.57)*size
            local p=(base*F(-.6,.012,0)).Position
            for k=1,3 do
                local q=(base*F(-length*(.12+.29*k),.018,.48*sin(j*4+k*4))).Position
                beam(s,"ImpactFault",p,q,.17-k*.036,soil,fade)
                if k==2 and not light then
                    local fork=(base*F(-length*.83,.015,1.08*sin(j*4+k*4))).Position
                    beam(s,"FaultBranch",q,fork,.072,soil,fade)
                end
                p=q
            end
            local cf=base*F(-length,.104,.14)*A(.15,j,.23)
            if not mesh(s.seeds,"Pith",cf,V(.68,.94,.67)*(.84+.32*sin(2*j)),fade) then
                dot(s,"ShatteredRind",cf,V(.57,.257,.312),j%2==0 and bark or clay,fade,true)
            end
            dot(s,"MilkStain",base*F(-length*.72,.016,.268),V(.38,.066,.26)*r,milk,.15+.85*fade)
        end
    end
    if age>.82 then return end
    -- A local slow finish only stretches the casing opening. All server
    -- deadlines, HP and other moving projectiles keep their actual clocks.
    local t=e.lethal and not Display.reduce and max(age*.56,age-.095) or age
    local open=clip((t-.039)/.274,0,1)
    local peel=1-(1-open)^2
    if t<.26 and not Display.reduce then
        local flash=t/.26
        local axis=pivot*F(-.72,1.43,0)
        local size=r*(.85+1.32*ease(flash))
        dot(s,"BreachFlash",axis,V(.8,1.53,1.75)*size,milk,.16+.84*flash)
        for j=1,(light and 5 or 12) do
            local a=(j*.618%1-.5)*spread
            local f=impact*A(0,a,0)*F(-size*(.58+.13*(j%5)),.28+(.38+j%4)*sin(pi*flash),0)
            dot(s,"BreachRay",f*A(0,0,-.27*(j%4)),V(1.3,.15,.17)*size*(1-flash*.61),
                j%2==0 and hot or milk,.12+.88*flash*flash)
        end
    end
    if open<1 then
        local core=pivot*F(-1.94+1.77*ease(open),1.48,0)
        local radius=1.43*r
        local n=light and min(e.level,3) or e.level
        for j=1,n do
            local a=(j-1)*pi*2/n
            local out=Display.reduce and open or peel
            local angle=a+(Display.reduce and 0 or .93*out)
            local cf=core*A(angle,0,0)*F(-1.22*out,2.57*out,0)*A(-1.66*out,0,out*1.28)
            plate(s,cf,radius*(1-.57*out),open^2)
        end
        dot(s,"BreachCore",core,V(2.46,1.95,1.95)*r*(1-.74*peel),full and foam or milk,peel*peel)
    end
    for wave=1,(full and 2 or 1) do
        local u=(t-(wave==1 and .018 or .17))/.32
        if u>=0 and u<1 then
            local d=(.61+(wave==1 and 4.06 or 5.44)*ease(u))*r
            local n=light and 9 or 17
            for j=1,n do
                local a=((j-.5)/n-.5)*spread
                local cf=impact*A(0,a,0)*F(-d,.16+.33*sin(u*pi),0)
                dot(s,wave==1 and "BreachWave" or "CoreWave",cf,V(.14,.202,d*spread/n*1.27),
                    wave==1 and milk or foam,.15+.84*u*u)
            end
        end
    end
    if Display.reduce then return end
    local u=clip((t-.028)/.65,0,1)
    if u<=0 or u>=1 then return end
    for j=1,(light and 9 or 24) do
        local phi=(j*.618%1-.5)*spread
        local a=phi-.24*bias*cos(phi)
        local z=(2.17+4.66*(j*.831%1))*ease(u)*r
        local h=.28+(3.6+10.1*(j*.71%1))*u*(1-u)
        local cf=impact*A(0,a,0)*F(-z,h,0)*A(u*j,2*j,4*u)
        local white=j%3==0
        local v=white and V(.74,.183,.28) or V(.39,.348,.371)
        dot(s,white and "MilkSpray" or "WallDebris",cf,v*(1-.52*u),white and milk or j%2==0 and bark or straw,u*u,not white)
        if j%4==0 then
            orb(s,"ImpactDust",cf.Position-V(0,.04,0),1.84*ease(u),straw,.5+.5*u)
        end
    end
end
function FX.effect(s,item,age)
    local e=item.e
    if e.fx=="DrillCrash" then return wreck(s,e,age) end
    if e.kind=="latch" then return grab(s,item,age) end
    if e.kind=="gather" or Display.reduce then return end
    local launch=e.kind=="bloom"
    local base=F(point(s,e.x,e.y,1.56))*yaw(e.nx,e.ny)
    local t=age/item.life
    flare(s,base*F(launch and 1.38+2.11*t or -.47,0,0),.81+2.19*ease(t),.16+.84*t)
    if launch and not s.seeds.light then
        flare(s,base*F(.86,0,0),.67+1.72*ease(t),.43+.56*t)
    end
end
return FX
end
