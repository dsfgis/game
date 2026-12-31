-- All distances are visual studs. No Instances, animation tracks, or wall-clock state.
-- The Studio renderer and offline review both inject their frame constructors.
return function(C,A)
local D={}
local sin,cos,pi,max,min,abs=math.sin,math.cos,math.pi,math.max,math.min,math.abs
local function clip(t) return min(1,max(0,t)) end
local function ease(t)
    local x=clip(t)
    return x*x*(3-2*x)
end
function D.impulse(t)
    if t<0 or t>=1 then return 0 end
    return 1.14*sin(3.36*pi*t)*(1-t)^1.63
end

-- Anticipation only consumes time already left on the attack timer. A manual
-- tap can always open immediately, even when the client had no warning.
function D.prepare(left)
    if not left or left>.148 or left<-.05 then return 0 end
    return ease((.148-left)/.126)*(1-ease(-left/.05))
end
local function pulse(t,start,peak,stop)
    return ease((t-start)/(peak-start))*(1-ease((t-peak)/(stop-peak)))
end
function D.pose(base,t,age,casting,rise,heat,side,idle,hit,reduce,cue,lead,confirmed)
    local force=reduce and .31 or 1
    local prep=not rise and D.prepare(lead) or 0
    local inhale=max(prep,casting and (1-ease(age/.049)) or 0)
    local surge=casting and pulse(age,0,.076,.259) or 0
    local settle=casting and pulse(age,.141,.248,.422) or 0
    local follow=casting and pulse(age,.048,.143,.379) or 0
    local breath=casting and (.46+.54*ease(age/.052))*(1-ease((age-.164)/.211)) or 0
    local beat=confirmed and 1-ease(confirmed/.18) or 0
    local recoil=not casting and pulse(age,0,.072,.349) or 0
    local crouch=rise and pulse(rise,0,.137,.289) or 0
    local howl=rise and ease((rise-.138)/.16)*(1-ease((rise-.662)/.198)) or 0
    local brace=rise and pulse(rise,.236,.374,.58) or 0
    local mouth=max(cue.mouth or 0,breath*(1-crouch),howl,.41*recoil,.16*prep)
    local fan=max(cue.fan or 0,howl,heat>=80 and .76 or heat>=40 and .41 or 0)
    local lift=.058*idle+force*(.178*howl-.271*crouch-.196*brace-.131*inhale+.124*surge+.074*settle-.187*recoil-.109*hit)
    local nod=.031*idle+force*(.83*howl-.279*crouch-.147*surge+.153*inhale+.086*settle-.215*recoil-.187*hit)
    local h=base*C(force*(.414*surge-.272*inhale-.136*settle-.355*howl-.155*hit-.38*recoil),2.35+lift-.376*(cue.squash or 0),0)
        *A(-.049*side,-.138*side*(1-mouth),.052+nod+(cue.tilt or 0))
    local jaw=h*C(.126,-.144,0)*A(0,0,.016*idle-(.479+.13*surge*force)*mouth)*C(-.126,.144,0)
    local frames={foot=base*C(0,.027*idle,0),head=h,jaw=jaw,horns=h,
        fins=h*C(-.81,0,0)*A(0,0,-force*(.245*fan+.056*idle+.274*follow-.136*inhale+.15*beat))*C(.81,0,0),
        brow=h*C(.009,.019*idle-.069*mouth-.084*prep+.043*hit+.088*(cue.proud or 0),0)*A(.133*(cue.proud or 0),0,-.036*mouth-.054*prep),
        eyes=h*C(.002,-.028*mouth+.033*hit,0),
        flame=h*C(.156*mouth,-.157*mouth,0)}
    return frames,mouth>.09 or heat>=80,.54+.45*mouth+force*(.074*sin(t*21)+.16*surge+.09*beat)
end

-- Sparks follow the actual mouth and frill joints, even in profile or during a turn.
function D.charge(h,fins,t,heat,sparse,reduce,emit,confirmed)
    if heat<20 then return end
    local speed=reduce and .42 or 1
    local primed=heat>=80
    -- Each confirmed charge lights both edges of the frill, then settles
    -- into the persistent heat state. A miss or a burn tick never plays it.
    if confirmed and confirmed>=0 and confirmed<.218 then
        local v=confirmed/.218
        local glow=(.43+.053*heat/20)*(1-.7*v)
        for side=-1,1,2 do
            local m=fins*C(-1.26-.29*v,.14+.43*v,side*(.915+.20*v))
            emit("FlameCurl",m*A(0,.38*side,-.58),glow,glow,glow,v*v)
        end
    end
    for j=1,sparse and 1 or 3 do
        local v=(t*2.63*speed+j*.341)%1
        local r=(primed and .104 or .078)*(1-.49*v)
        emit("FireMote",h*C(1.644+.464*v,-.213+.357*v*v,(j-2)*.225+.106*sin(j+8*v)),r,r,r,v*v)
    end
    if heat<40 then return end
    for j=-1,1,2 do
        local f=.48+.071*sin(t*18*speed+j)
        emit("GoldTongue",fins*C(-1.35,-.04,j*1.026)*A(.2*j,0,-.52),primed and f*1.73 or .382,f,.34,.086)
        if heat>=60 then
            emit("FireMote",h*C(-.94,1.42,j*.823),.107,.134,.089,.108)
        end
    end
    if not primed then return end
    emit("GoldTongue",h*C(1.73,-.296,0)*A(0,pi,-.24),.459+.081*sin(14*t*speed),.411,.479,.01)
    for j=1,sparse and 2 or 6 do
        local a=t*speed*3.49+j*2.4
        local r=.062+.038*(1+sin(a*1.65))
        emit("FireMote",h*C(1.56*cos(a)-.21,.32+.7*sin(a*1.7),1.37*sin(a)),r,r*1.3,r,.129)
    end
end

-- The leading rim is the only damage boundary. The plume behind it is pulled
-- from the launch position, then separates and thins out when the jaw closes.
function D.front(cf,age,span,left,sparse,reduce,emit,length,lips,spent,detail,pool)
    local t=age*(reduce and 8 or 24)
    local fade=max(spent and .52 or 0,.95*ease((.083-left)/.083))
    local size=.56+.44*ease(age/.085)
    local trail=1-.75*ease((age-.223)/.263)
    local dist=max(.14,length or age*23.2)
    local tip=cf
    if lips and age<.263 then
        local gap=cf:PointToObjectSpace(lips)
        local pull=(1-ease((age-.137)/.126))*(1-ease((abs(gap.Z)-1.73)/2.18))
        local x=dist+pull*(-gap.X-dist)
        local y,z=gap.Y*pull,gap.Z*pull
        local yaw=math.atan2(z,max(.1,x))
        local flat=math.sqrt(x*x+z*z)
        dist=math.sqrt(flat*flat+y*y)
        tip=cf*A(0,yaw,-math.atan2(y,flat))
    end
    local len=max(.23,dist*trail)
    local h=size*(1+.088*sin(t)+.074*cos(1.55*t))
    emit("SolarCrest",cf,detail and min(1.36,len*.61) or .82,.866*h,span,detail and .122+.878*fade or .167+.82*fade)
    emit("BreathStream",tip,len,.617*h,(detail and .77 or .89)*span,(detail and .34+.66*fade or .318+.68*fade))
    emit("FlameHeart",tip*C(-.042*len,.183*h,0)*A(.107*sin(t),0,0),
        len*.963,(detail and .84 or 1.07)*h,(detail and .61 or .83)*span,detail and .12+.88*fade or .029+.97*fade)
    if detail then
        detail.breath(emit,tip,len,span,h,t,fade,sparse,reduce)
        if pool then detail.spray(pool,tip,len,h,span,fade) end
    end
    -- Stagger alternating lobes across the front. Keep the damaging edge in
    -- the original shot frame even when the caster turns away.
    local count=detail and (sparse and 1 or 2) or (sparse and 2 or 3)
    for i=-count,count do
        local z=i/count
        local big=i%2==0
        local phase=t*.89+i*2.23
        local thick=(big and 1.41 or .84)+.263*sin(phase*1.32)
        local long=min(len*.68,(big and 2.11 or 1.46)+.417*cos(phase))
        local m
        if detail then
            -- The foot of each flame follows the throat while its tip rolls
            -- out of the wave. Let the dim base show between the bright tips.
            local reach=.76-.18*z*z+.081*cos(phase+.25)
            local inset=.056+.384*z*z+.123*(1+sin(phase))
            long=min(len*reach,2.77+.57*cos(phase)+.29*sin(i*3.17))
            thick=(.95+.251*cos(phase)+.133*sin(i*4.1))*(big and 1.14 or .934)
            local depth=span*(.84*z+.023*sin(phase))
            local pull=-math.atan2(depth*.76,max(.1,long))
            m=cf*C(-min(inset,len*.18),.118+.125*cos(phase),depth)
                *A(.241*sin(phase)-.23*z,pull,-.035+.131*cos(phase*.84))
        else
            local inset=.149+.32*z*z+.33*(1+sin(phase))
            m=cf*C(-min(inset,len*.295),.042+.156*cos(phase),(.859*z+.04*sin(phase))*span)
                *A(.261*sin(phase)+.318*z,-.471*z,-.27+.368*cos(t*.87+i))
        end
        emit("FlameCurl",m,long,thick*size,(big and .443 or .361)*span*(detail and .919 or 1),
            detail and .089+.911*fade or fade)
        if big and not sparse then
            if detail then
                emit("Ribbon",m*C(.036,.221*thick,0),long*.95,.91*size,.41*span,.084+.916*fade)
            else
                emit("GoldTongue",m*C(-.294*long,.237*thick,0),.592*long,.31*size,.161*span,.14+.86*fade)
            end
        end
        local u=(age*4.18+i*.416)%1
        local r=(.157-.113*u)*(detail and .61 or 1)
        emit("FireMote",m*C(-min(len,.38+2.41*u),.274+1.393*u+.186*sin(i),.423*cos(phase)),r*(detail and 2.74 or 1.39),r,r,max(fade,u*u))
        if not sparse then
            local v=(u+.487)%1
            local c=m*C(-min(len,.17+3.54*v),.44+1.09*v,.879*sin(phase*.64))*A(0,phase,3*v)
            emit("CinderLeaf",c,.187,.118,.196,max(fade,v*v))
        end
    end
    if not sparse and len>.34 then
        for j=1,6 do
            local u=(age*(reduce and 1.29 or 3.76)+j*.372)%1
            local side=j%2==0 and 1 or -1
            local r=sin(pi*u)
            local m=tip*C(-len*(1-u),.13+.216*r,side*span*u*(.687+.133*cos(t*.6+j)))
                *A(.521*side+.234*sin(j+t),-.381*side,-.46*r)
            if detail then
                emit("Ribbon",m,min(len*u,1.94),.73+.45*r,(.22+.27*u)*span,max(fade,1-r*.87))
            else
                emit("FlameCurl",m,min(1.164,len*.285),.48+.374*r,(.128+.158*u)*span,max(fade,1-r*.91))
            end
        end
    end
end

-- Fold at the shoulder, open the jaw on the downstroke and propagate a
-- travelling wave from the chest to the tail. Nothing here moves a hitbox.
local function drake(m,t,size,open,drive,roar,fade,sparse,reduce,emit,reveal)
    local force=reduce and .24 or 1
    local beat=sin(t*15.4)
    local growth=reveal or 1
    local function put(name,f,x,y,z,alpha)
        emit(name,f,x*size,y*size,z*size,fade+(1-fade)*(alpha or 0))
    end
    local head=m*C(-.236*size,0,0)
    put("SunDrake",head,1.15,1.106,1.134)
    local hinge=m*C(.11*size,-.28*size,0)*A(0,0,-.035-.291*roar-.059*beat*force)
    put("DrakeJaw",hinge*C(-.31*size,.28*size,0),1.14,1.087,1.125)
    local flap=.16+(.73-.536*drive)*beat*force+.861*(1-open)
    for sign=-1,1,2 do
        local arm=m*C(-.587*size,-.214*size,.361*sign*size)
            *A(.12*sign,-.15*sign,.107*beat*force+.623*drive-.618*(1-open))
        put(sign==1 and "DrakeClawR" or "DrakeClawL",arm,1,1,1,1-ease(growth*2.12))
        local cheek=m*C(.106*size,.12*size,.782*sign*size)*A(sign*.424,.097*sign,-.32)
        put("FlameCurl",cheek,1.38+.16*beat*force,.94,.65,.067)
        if not sparse then
            local puff=(t*3.7+.42*sign)%1
            put("FireMote",m*C((1.482+.393*puff)*size,(.22+.309*puff)*size,
                sign*(.375+.085*puff)*size),.12,.084,.08,puff)
        end
        local wing=m*C(-.489*size,.175*size,.332*sign*size)
            *A(-sign*flap,-sign*(1.24-1.19*open+.52*drive),.071*beat*force)
        local sx,sz=1+.06*open,.53+.45*open-.18*drive
        put(sign==1 and "SolarWingR" or "SolarWingL",wing,sx,1,sz,.105+.07*drive)
        local tip=wing*C(-2.17*sx*size,.967*size,sign*3.42*sz*size)
        put("FlameHeart",tip*A(sign*flap,sign*(.51*drive+.04),-.104),1.13+1.66*drive,.39,.293,.17+.17*(1-drive))
        if not sparse then
            -- Fire peels away from the moving wing joint, not the arena axes.
            local flick=.72+.12*sin(t*19+sign)*force
            put("FlameCurl",wing*C(-.817*size,.31*size,sign*(.88+.57*open)*size)
                *A(0,sign*.28,-.17),flick,.66,.56,.115)
            put("FlameCurl",wing*C(-1.79*size,.28*size,sign*(1.64+.74*open)*size)
                *A(.43*sign,-.24*sign,-.17),1.28*flick,.772,.53,.07)
        end
    end
    local flame=.32+.036*beat+.464*roar
    put("GoldTongue",m*C(1.496*size,-(.254+.12*roar)*size,0)*A(0,pi,.262),flame,.33+.26*roar,.41+.185*roar,.021)
    put("GoldTongue",m*C(-.69*size,-.42*size,0)*A(0,0,.126),1.13,.469,.69,.053)
    local spine=m*C(-1.103*size,.064*size,0)
    local joints=sparse and 5 or 8
    for j=1,joints do
        local k=(j-1)/joints
        local r=(1.064-.774*k)*(1-.056*sin(pi*(.13+.87*k)))
        local phase=t*9-k*6.73
        local show=ease((growth*1.22-k)/.284)
        if show<=0 then return end
        spine=spine*A(0,force*.134*cos(phase),.025+force*.138*sin(phase))
        local stride=(.61-.273*k)*8.54/joints
        put("DrakeScale",spine,stride/.539,r,r,1-show)
        if j%2==0 then
            put("FlameCurl",spine*C(-.065*size,.424*size*r,0)*A(0,0,-.39),.96*r,.603*r,.469*r,1-.942*show)
        end
        spine=spine*C(-stride*size,0,0)
    end
    local tip=1-ease((growth-.83)/.17)
    put("FlameHeart",spine*A(0,.18*sin(t*8)*force,-.167),2.24+.213*beat*force,.91,.76,tip)
    put("GoldTongue",spine,1.42+.196*beat*force,.476,.43,max(tip,.065))
    for side=-1,1,2 do
        local fork=spine*C(.31*size,0,side*.17*size)*A(.21*side,.412*side,-.04+.16*beat*force)
        put("FlameCurl",fork,1.46+side*.17+.19*beat*force,.726,.51,max(tip,.055))
    end
    for j=1,sparse and 3 or 6 do
        local v=(t*2.87+j*.38197)%1
        local a=j*2.4+t*3
        local r=.124*(1-v*.68)
        local p=spine*C(-1.77*v,.024+sin(a)*v*.837,cos(a)*v*.987)
        put("FireMote",p,r*1.61,r,r,max(tip,v*.807))
    end
end

-- Attract sparks, twist them into a rising pair of flames, then reveal the dragon.
local function spiral(cf,t,progress,fade,height,width,sparse,reduce,emit)
    local n=sparse and 8 or 18
    local rate=reduce and 3 or 9
    for j=1,n do
        local f=(j-.5)/n
        local u=(f*progress)^.928
        local a=u*6.76-rate*t+(j%2)*pi
        local r=width*(1.51-.84*f+.13*sin(t*rate+f*pi))
        local root=cf*C(r*cos(a),.245+height*u,r*sin(a))*A(0,-a,-1.18)
        local hot=j%3~=0 and progress>.28
        local k=width*(hot and .509 or .142)*(.76+.29*f)
        emit(hot and "GoldTongue" or "FireMote",root,k*(1.213+.25*f),k,k,fade)
    end
end

-- Sparks lose horizontal speed as they peel off the wings. The foot of the
-- arc ignites at ground level, independently of the damaging trail.
local function wake(cf,age,t,y,move,sparse,emit,detail)
    local n=sparse and 5 or 14
    for j=1,n do
        local life=.286+.034*(j%4)
        local u=(age/life+.61803*j)%1
        local phase=t*5+j*2.4
        local side=j%2==0 and -1 or 1
        local back=min(age*24.67,1.14+life*u*22.4)
        local z=side*(.58+.417*(j%4)+.619*u*move+.267*sin(phase))
        local h=y*(1-u*u)+(.74+.38*cos(phase))*4*u*(1-u)*move
        local p=cf*C(-back,h+.063,z)*A(phase,0,.17+u*1.29)
        local k=(.102+.024*(j%4))*(1-.414*u)
        local fade=max(1-ease(age/.071),1-ease(u/.114))
        if j%4==0 then
            emit("CinderLeaf",p,k*1.67,k,k,fade)
        else
            emit("FireMote",p,k*1.89,k,k,fade)
        end
        if u>.846 and not sparse then
            local hot=sin(pi*(u-.846)/.154)
            emit("FlameCurl",cf*C(-back,.111,z),.388,.507,.357,max(fade,1-.856*hot))
        end
    end
    if not sparse then
        for j=1,3 do
            local v=(age*2.34+j*.312)%1
            local r=.411+.58*v
            local drift=cf*C(-min(24.67*age,4.22+4.91*v),y+.42+.83*v,.613*cos(t*4+j*2))
            if detail then
                emit("Ribbon",drift*A(.36*j,.073,-.12),1.59*r,r*.436,r*.341,1-.638*sin(pi*v)*ease(age/.22))
            else
                emit("DrakeSmoke",drift,r*1.39,r,r,1-.288*sin(pi*v)*ease(age/.22))
            end
        end
    end
end

-- The first 0.86 s use the attacker's frame. Hand off at exactly the
-- projectile spawn point. The head emerges first, followed by the tail.
function D.fly(cf,age,duration,sparse,reduce,emit,remaining,contact,lips,detail,passed,pool)
    local time=duration+age
    local lifting=age<0
    local move=reduce and .26 or 1
    if lifting then
        local progress=ease((time-.137)/.406)
        spiral(cf,time,progress,1-pulse(time,0,.216,.749),5.02,1,sparse,reduce,emit)
        if time>.146 and time<.662 then
            local v=ease((time-.146)/.267)
            local source=lips and cf*C(cf:PointToObjectSpace(lips)) or cf*C(1.066,3.04,0)
            local flame=source*A(0,0,1.343)*C(.19+2.35*v,0,0)
            local fade=ease((time-.43)/.232)
            emit("FlameHeart",flame,.217+2.39*v,1.21,1.81,fade)
            emit("BreathStream",flame,.217+2.39*v,.83,1.15,.23+.77*fade)
        end
        if time<=.299 then return end
    end
    local rise=ease((time-.299)/.254)
    local reveal=ease((time-.299)/.34)
    local dive=max(ease((age+.076)/.275),contact or 0)
    local open=ease((time-.494)/.184)
    local beat=sin((age+.076)*15.4)
    local brace=remaining and 1-ease(remaining/.074) or 0
    local size=(.472+.817*rise)*(1+.129*dive)*(1-.143*brace)
    local x=lifting and 1.067+.53*sin(pi*rise) or -1.416*brace
    -- The body clears the victim while the nose keeps following the shot.
    local clear=passed and ease((passed-.04)/.175) or 0
    local y=3.318+(1.683+.732*move)*rise-(2.535+.732*move)*dive+.163*beat*move-.359*brace
        +.47*clear*(1-brace)*move
    local pitch=1.137*(1-rise)+.222*(1-dive)-.575*sin(pi*dive)-.063*dive
    local m=cf*C(x,y,0)*A(.086*beat*move,.21*sin(rise*pi)*move,pitch+.061*move*beat)
    local shade=1-ease((time-.299)/.085)
    if detail then
        -- A hit only closes the wings briefly. The server keeps this shot
        -- alive up to the wall, including when the wing grazes the target.
        local fold=max(.14*dive,(contact or 0)*(1-clear),brace*.75)
        local scale=(.472+.817*rise)*(1+.034*dive)*(1-.104*brace)*.924
        detail.drake(m*C(.146*scale,0,0),age+.076,scale,open,fold,.39+.61*(1-dive),shade,sparse,reduce,emit,reveal,nil,pool,passed)
        if passed and passed<.206 then detail.pierce(emit,m,passed,reduce) end
    else
        drake(m,age+.076,size,open,dive,.39+.61*(1-dive),shade,sparse,reduce,emit,reveal)
    end
    if age>0 then
        wake(cf,age,time,y,move,sparse,emit,detail)
        if age<.218 then
            -- Expand back from the lip of the shot while the head accelerates away.
            local f=age/.218
            local root=cf*C(-age*24.67,1.71,0)
            for side=-1,1,2 do
                local m=root*C(-1.65*f,.411*f,side*(.56+2.63*f*move))*A(.32*side,side*.76,-.28)
                emit("FlameCurl",m,1.66-f,.73,.62,f*f)
                emit("GoldTongue",m,1.241-f,.36,.391,f)
            end
        end
    end
end

-- Cool each piece by the time the dragon actually passed it. Separate the
-- hot and cold intervals so a fading scorch never promises extra damage.
function D.trail(cf,z,now,scale,rules,sparse,reduce,emit)
    local t=now-z.born
    local front=clip(t*rules.flight/max(.001,z.length))*z.length
    local cool=max(0,min(front,(t-rules.hot)*rules.flight))
    local start=max(0,(t-rules.ash)*rules.flight)
    local width=rules.trailWidth*scale
    local speed=reduce and 3.7 or 10
    local function strip(a,b,hot)
        if b-a<.075 then return end
        -- Clip only the leading and cooling edges. The embers in between
        -- are anchored to the launch point even as the strip changes length.
        local step=(sparse and 4.57 or 2.35)/scale
        for i=math.floor(a/step)+1,math.ceil(b/step) do
            local lo,hi=max(a,(i-1)*step),min(b,i*step)
            local spacing=max(.001,hi-lo)
            local x=(lo+hi)*.5
            local age=max(0,t-x/rules.flight)
            local phase=(z.id or 0)+i*2.39996
            local root=cf*C(x*scale,.006*(i%2),0)
            local fade=ease((age-rules.hot)/(rules.ash-rules.hot))
            local w=width*(1.023+.057*sin(phase))
            local len=spacing*scale
            local flip=i%2==0 and pi or 0
            emit("ScorchBed",root*A(0,flip+.042*cos(phase),0),len*1.119,1,w,.099+.901*fade)
            if hot then
                local dim=ease((age-rules.hot+.5)/.5)
                local beat=sin(t*speed+phase)
                local glow=root*C(0,.034,.047*w*sin(phase))*A(0,flip+.144*sin(phase),0)
                emit("ScorchCoal",glow,len*(1+.127*cos(phase)),1,w*(.87+.18*beat),.145+.855*dim)
                local r=(.848+.164*beat+.102*cos(phase))*(1-.574*dim)*ease(spacing/step*2.3)
                local p=root*C(.09,.153,.154*w*sin(phase))*A(0,phase,-.39+.21*beat)
                emit("FlameCurl",p,r,1.28*r,r,.064+.936*dim)
                if not sparse then
                    local v=(t*(reduce and .82 or 2.17)+phase)%1
                    local k=.102*(1-.653*v)*r
                    emit("FireMote",root*C(.181*len*cos(phase),.22+.917*v,-.284*w*sin(phase)),k,k*1.65,k,max(dim,v*v))
                    if i%2==0 then
                        emit("GoldTongue",root*C(-.192*len,.117,.273*w*cos(phase))*A(0,.236,-1.26),.524*r,.41*r,.343*r,.18+.82*dim)
                    end
                end
            elseif i%3==1 and not sparse then
                local v=(t*.771+phase)%1
                local r=.23+.28*v
                emit("DrakeSmoke",root*C(.141,.277+.973*v,.151),r,r*1.28,r,1-.279*sin(pi*v)*(1-fade))
            end
        end
    end
    strip(cool,front,true)
    strip(start,cool,false)
end

-- Local +X points back into the arena. The impact expands into the court,
-- then leaves a non-damaging patch across the turf and the flat stone rim.
function D.wall(cf,t,radius,life,sparse,reduce,emit,detail)
    if t<0 or t>=life then return end
    local fade=ease((t-.73)/(life-.73))
    local size=radius*(.32+.68*ease(t/.209))
    emit("ScorchBed",cf*C(.352*size,.032,0),.876*size,1,1.38*size,.162+.838*fade)
    emit("ScorchBed",cf*C(.053,.049,0),.54,1,1.2*size,.251+.749*fade)
    if t>=.8 then return end
    local move=reduce and .67 or 1
    local spread=ease((t-.025)/.283)
    local u=clip(t/.525)
    local center=cf*C(.32,1.427,0)
    if t<.39 then
        -- Two low jets race along the wall as the spine breaks into cinders.
        local f=t/.39
        for side=-1,1,2 do
            local jet=center*C(.246+f*.28,-.35*f,side*radius*(.16+.98*(1-(1-f)^3))*move)*A(0,-side*pi*.5,.05)
            emit("FlameHeart",jet,1.43+1.8*f,1.19-.8*f,.732,f*f)
            emit("FlameCurl",jet,1.38-.65*f,1.613-1.07*f,1.014,.14+.86*f)
        end
        if not sparse then
            for j=1,6 do
                local k=clip((t-.027*j)/.214)
                if k>0 and k<1 then
                    local shard=cf*C(.49+.84*j,2.13+.39*sin(j)+1.82*k*move,k*sin(j*2.1)*1.95)*A(k*4,j,k*5)
                    emit("CinderLeaf",shard,.84-.56*k,.67,.53,k*k)
                end
            end
        end
    end
    if detail and t<.276 then
        detail.wall(emit,center,t,radius,sparse,move)
    elseif t<.276 then
        local f=.512+1.645*ease((t-.033)/.103)
        emit("FireMote",center,f*move,f*move,f*move,ease((t-.102)/.174))
        emit("FlameHeart",center*C(f,.107,0),f*1.46,f*1.64,f*1.61,ease(t/.276))
    end
    if u<1 then
        local n=sparse and 4 or 8
        for j=0,n do
            local a=(j/n-.5)*2.718
            local d=radius*(.15+.78*spread)*(.874+.097*cos(2.41*j))*move
            local p=cf*C(d*cos(a),.318+sin(pi*u)*(.59+.528*sin(4*j)),d*sin(a))
                *A(.2*sin(j),-a,.88-.664*u)
            local r=(1.532+.419*cos(j*2.41))*(1-.76*u)*move
            emit("FlameCurl",p,r*1.315,r*1.424,r*1.019,ease((u-.394)/.606))
            if not sparse then
                emit("GoldTongue",p*C(-.426,.38,0),r*.754,r*.612,r*.591,ease(u))
            end
        end
    end
    local v=clip(t/.8)
    for j=1,sparse and 6 or 15 do
        local a=1.394*sin(j*7.436)
        local d=radius*(.47+.721*(j%4)/3)*(1-(1-v)^3)
        local h=.264+1.13*(1-v)+4*v*(1-v)*(1.21+.57*(j%4))*move
        local p=cf*C(d*cos(a),h,d*sin(a))*A(5*v+j,a,7*v)
        local r=(.191+.031*(j%3))*(1-.747*v)
        emit(j%3==0 and "CinderLeaf" or "FireMote",p,r*1.24,r,r,ease((v-.442)/.558))
    end
    for j=1,sparse and 2 or 5 do
        local r=(.362+.827*v)*move
        local p=cf*C(.471+r,.625+j*.27+v*1.71,1.34*cos(j*2.37))
        emit("DrakeSmoke",p,r,r,r,1-.506*pulse(t,.201,.463,.8))
    end
end

-- The last burn tick can share a packet with the removal of the condition.
-- Pulse off that tick, and finish with two soft puffs even on a moving target.
function D.burn(cf,t,sparse,reduce,emit,age,spent,short)
    local pulse=age and 1-ease(age/.192) or 0
    local fade=spent and ease((spent-.082)/.219) or 0
    local n=sparse and 3 or 6
    for j=1,n do
        local v=(t*(reduce and .96 or 1.91)+.61*j)%1
        local a=j*2.39996
        local top=j%3==0
        local radius=top and 1.041 or 1.206
        local y=(top and (short and 1.09 or 1.718) or .29)+.251*v
        local m=cf*C(radius*cos(a),y,radius*sin(a))*A(0,-a,-1.37+.152*sin(a+t*5))
        local h=(.319+.192*v)*(1+pulse*(reduce and .19 or .61))
        emit("GoldTongue",m,h,.347+.162*pulse,.412,max(fade,.22+.598*v*v))
        local k=.093-.053*v
        emit("FireMote",m*C(-.57-.542*v,.19*v,0),k,k,k,max(fade,v*v))
    end
    if spent then
        for j=-1,1,2 do
            local v=clip((spent-.08)/.35)
            local r=.131+.166*v
            emit("WarmAsh",cf*C(j*(1.03+.25*v),.816+1.42*v,j*.64),r,r,r,.49+.51*v)
        end
    end
end

-- The brief core stays on the near cheek. Two banks of flame then wrap
-- around the outside, leaving the centre free for the expression and HP.
local function flareHit(cf,u,sparse,reduce,emit)
    local move=reduce and .62 or 1
    local out=1-(1-u)^3
    local fade=ease((u-.21)/.79)
    if u<.41 then
        local r=(.76+.43*sin(u*pi/.41))*move
        emit("FlameHeart",cf*C(-1.162,.061,0)*A(0,0,-.46),.943*r,1.42*r,2.18*r,.037+.963*ease(u/.41))
    end
    for side=-1,1,2 do
        local m=cf*C(-1.32+.65*out*move,.048+1.34*u*move,side*(.59+1.338*out*move))
            *A(side*.519,-side*(1.33-.648*out),.318-.395*u)
        local scale=(1-.586*u)*move
        emit("FlameCurl",m,1.43*scale,1.37*scale,1.25*scale,.042+.958*fade)
        if not sparse then
            emit("FlameCurl",m*C(-.35,.572*scale,0)*A(0,0,.46),
                .921*scale,1.12*scale,.81*scale,.116+.884*fade)
        end
    end
    for j=1,sparse and 4 or 10 do
        local side=j%2==0 and -1 or 1
        local f=cf*C(-1.17+out*(.17+1.28*cos(j*2.4))*move,
            (1.06+.413*(j%4))*move*4*u*(1-u)-.81*u*u,
            side*(.334+out*move*(1.09+.312*(j%5))))*A(j+5*u,-side*.95,u*3)
        local r=(.283+.053*(j%3))*(1-.78*u)*move
        emit(j%3==0 and "CinderLeaf" or "FireMote",f,r,r*.674,r*.61,fade)
    end
end
D.flareLife=.319
-- Split the jet to either side of the target. Only a centre hit raises a
-- full pressure skirt. The short, low grazing shower leaves the face readable.
function D.hit(cf,age,big,sparse,reduce,emit,direct,finale,detail)
    local core=big and direct~=false
    local lifetime=finale and .715 or core and .5 or big and .338 or D.flareLife
    if age>=lifetime or age<0 then return end
    local u=clip(age/lifetime)
    if not big then return flareHit(cf,u,sparse,reduce,emit) end
    local r=(finale and 5.54 or core and 3.824 or 2.416)*(reduce and .74 or 1)
    local spread=1-(1-u)^3
    local count=finale and 29 or core and 18 or 13
    if detail then
        count=finale and 17 or core and 12 or 8
        r=r*(finale and .91 or .88)
    end
    if sparse then count=math.ceil(count*.51) end
    local alpha=ease((u-.369)/.631)
    if core then
        local scale=r*(.216+spread*.856)
        emit("FireCrown",cf*C(0,-1.593,0)*A(0,u*.311,0),scale,(detail and (finale and 1.16 or .69) or (finale and 1.75 or .98))*(1-u*.771),scale,.064+.936*u^1.6)
        -- The blue projectile already carries its core through the target.
        if not finale and not detail and age<.26 then
            local v=clip((age-.04)/.22)
            local lead=1-(1-v)^3
            local shock=cf*C(-.324+lead*(reduce and 1.86 or 4.22),.28,0)
            emit("FlameHeart",shock,.99+2.3*lead,1.82-1.3*v,1.74-1.27*v,v*v)
            for sign=-1,1,2 do
                local m=shock*C(-.43,.25,sign*(.48+lead*1.53))*A(0,-.413*sign,.074)
                emit("FlameCurl",m*A(0,pi,0),1.23+.67*lead,1.1-v,.71,.08+.92*v)
                emit("GoldTongue",m,1.68-.85*v,.49,.443,v*v)
            end
        end
    end
    if not finale and not sparse then
        for side=-1,1,2 do
            local m=cf*C(-.91+1.2*spread,.148+.96*u,side*((detail and 1.23 or .63)+1.18*spread))
                *A(.41*side,-side*.63,-.77*u)
            local l=(core and 1.69 or .96)*(1-.65*u)*(detail and .64 or 1)
            emit("FlameCurl",m,1.4*l,l,l,ease(u/.75))
        end
    end
    for j=1,sparse and 4 or detail and 5 or 8 do
        local a=j*2.39996
        local h=(core and 1.594 or .922)*(1-.68*u)*(detail and .698 or 1)
        local d=r*((detail and .242 or .164)+.516*spread)
        local m=cf*A(0,a,0)*C(d,-.52*h+.48*u,0)*A(.262*sin(j*14),pi,-.41-.571*u-.271*sin(j*7))
        local width=h*(detail and .66 or 1)
        emit("GoldTongue",m,h*(finale and 1.417 or 1.173),width,width,.051+.949*u^1.43)
    end
    for i=1,count do
        local a=i*2.39996
        local d=r*(.359+.181*(i%5))*spread
        local f=cf*C(d*cos(a),(.283+i%3*.138)*r*4*u*(1-u)-1.146*u*u,d*sin(a))*A(a+5*u,-a,.366+u*4.341)
        local k=(finale and .476 or core and .361 or .218)*(1-u*.77)
        emit(i%4==0 and "CinderLeaf" or "FireMote",f,k,k*.586,k*.577,alpha)
    end
end

-- The staged pair is 9.9 studs apart. Follow a coiling rise with a readable
-- crest, then drive the jaw down to the target at the shared impact cue.
function D.finale(origin,target,h,fins,t,impact,sparse,reduce,emit,detail,pool)
    local age=t-impact
    if t<.23 then return end
    if age<.21 then
        local charge=clip((t-.23)/.229)
        D.charge(h,fins,t,charge*100,sparse,reduce,emit)
    end
    if t<1.24 then
        spiral(origin,t,ease((t-.328)/.558),1-ease((t-.23)/.169)*(1-ease((t-.761)/.479)),5.951,1.571,sparse,reduce,emit)
    end
    local exit=detail and .158 or .191
    if t>.619 and age<exit then
        local rise=ease((t-.619)/.635)
        local dive=clip((t-1.524)/(impact-1.524))^2.08
        local lift=reduce and .631 or 1
        local coil=sin(pi*rise)*lift
        local theta=rise*2*pi
        local x=.43+3.64*rise+3.91*dive+1.54*coil*cos(theta)
        local y=2.94+5.629*lift*rise-(1.01+5.629*lift)*dive
        local pitch=.883*(1-rise)-.162*rise-.536*ease((t-1.37)/.54)
        local m=origin*C(x,y,1.83*coil*sin(theta))*A(-.392*coil,.918*coil*cos(theta),pitch)
        local size=(.431+2.335*ease((t-.619)/.581))*(1-.244*dive)
        local fade=max(1-ease((t-.619)/.126),ease(age/exit))
        local spread=ease((t-.855)/.409)
        local roar=.59+.39*ease((t-1.227)/.232)
        if detail then
            -- Pull the wings in before the dive. Keep the nose on the
            -- original impact point as the shorter, slimmer head descends.
            local fold=ease((t-1.45)/(impact-1.565))
            local press=ease((age+.006)/.152)
            m=m*C(.514*dive+1.94*press,-.379*press,0)
            detail.drake(m,t-.279,.75*size,spread,fold,roar,1-ease((t-.619)/.126),
                sparse,reduce,emit,1,age,pool)
        else
            drake(m,t-.279,size,spread,dive,roar,fade,sparse,reduce,emit)
        end
    end
    D.hit(target*C(0,1.68,0),age,true,sparse,reduce,emit,true,true,detail)
    if age>.521 and age<1.163 then
        for sign=-1,1,2 do
            for j=0,sparse and 0 or 2 do
                local u=clip((age-.521-.071*j)/.489)
                if u>0 and u<1 then
                    local r=.14+.238*u
                    local m=h*C(1.616+.971*u,.358+1.088*u*u,sign*(.455+.668*u))
                    emit("WarmAsh",m,r,r*.944,r,.24+.76*u)
                end
            end
        end
    end
end
return D
end
