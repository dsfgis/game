-- Fire pea. The sight, replay and server all follow the same finite sweeps.
local Fire={}
local sin,cos,sqrt,abs,min,max=math.sin,math.cos,math.sqrt,math.abs,math.min,math.max
local eps=1e-8
local cfg={
    hold={0,1,2},pace={1,.65,.20},interval=.8,
    power={20,63,90},speed={185,215,250},radius={3.6,5,6.5},blast={8,14,22},
    shove={7,14,26},surge={.180,.260,.340},squash={.52,.74,.92},boost={.4,.65,1},kick={.08,.12,.16},rate={.9,.85,.8},span={.4,.7,1},
    shake={{.07,.09},{.11,.13,.15},{.16,.18,.2,.24}},
    preview={1,1,3},rings={14,20,26},slow=.5,graze=.30,pierce=1.25,
    salvo={delay=.3,gap=.2,damage=12,speed=225,radius=5,count=3},
}
function Fire.install(C,event,damage)
    local W,H=C.width,C.height
    C.firePea=cfg
    function C.flareLevel(t)
        return t+eps>=cfg.hold[3] and 3 or t+eps>=cfg.hold[2] and 2 or 1
    end
    -- Hermite knots use normalized charge progress. Slowing the draw should
    -- never make the shooter crawl before the last tier is actually reached.
    local brakes={{0,1,0},{1/6,.94,-.576},{1/3,.8,-.864},{.5,.65,-.876},
        {.75,.43,-.96},{11/12,.26,-.936},{1,.2,0}}
    function C.flarePace(age)
        if age<=0 then return 1 end
        age=age/cfg.hold[3]
        for i=2,#brakes do
            local a,b=brakes[i-1],brakes[i]
            if age<b[1] then
                local d=b[1]-a[1]
                local u=(age-a[1])/d
                return a[2]+(b[2]-a[2])*u*u*(3-2*u)+
                    d*u*(1-u)*((1-u)*a[3]-u*b[3])
            end
        end
        return cfg.pace[3]
    end
    function C.flareStats(stage,n,bean)
        if bean then return cfg.salvo.damage,cfg.salvo.speed,cfg.salvo.radius,0 end
        return cfg.power[stage]*(1+.2*n),cfg.speed[stage]*(1+.1*n),cfg.radius[stage]*(1+.1*n),cfg.blast[stage]+2*n
    end
    -- Share a closed-form speed curve between the moving-target sweep, sight
    -- ticks, bot and renderer. The two signed areas cancel on every leg.
    -- The first quarter crawls, then a smooth ramp into a short speed shelf.
    local function integral(x) return x*x*x*(1-.5*x) end
    function C.flareDistance(l,seconds)
        local t=max(0,min(seconds,l.d/l.speed))
        if not l.thrust then return min(l.d,l.speed*t),l.speed end
        local period=min(l.window or cfg.surge[3],l.d/l.speed)
        if period<=eps or t>=period then return min(l.d,l.speed*t),l.speed end
        local u=t/period
        local a=l.thrust
        local b=l.boost or (a<.6 and .4 or a<.8 and .65 or 1)
        local fall=.6*a/b-.42
        local area,w
        if u<.25 then area,w=-a*u,-a
        elseif u<.35 then
            local x=(u-.25)*10
            area=-a*u+.1*(a+b)*integral(x)
            w=-a+(a+b)*x*x*(3-2*x)
        elseif u<.51 then area,w=-.30*a+b*(u-.30),b
        elseif u<.51+fall then
            local x=1-(u-.51)/fall
            area,w=-fall*b*integral(x),b*x*x*(3-2*x)
        else area,w=0,0 end
        return l.speed*(t+period*area),l.speed*(1+w)
    end
    local function edge(x,dx,span,r)
        if abs(dx)<eps then return math.huge end
        return max(0,((dx>0 and span-r or r)-x)/dx)
    end
    function C.flarePath(x,y,a,stage,bean)
        local dx,dy=cos(a),sin(a)
        local path={}
        x,y=x+C.muzzle*dx,y+C.muzzle*dy
        for n=0,bean and 1 or stage do
            local power,speed,r,blast=C.flareStats(stage,n,bean)
            x,y=max(r,min(W-r,x)),max(r,min(H-r,y))
            local wx,wy=edge(x,dx,W,r),edge(y,dy,H,r)
            local d=min(wx,wy)
            path[n+1]={x=x,y=y,dx=dx,dy=dy,d=d,speed=speed,r=r,power=power,blast=blast}
            if n>0 and stage==3 and not bean then
                path[n+1].thrust=cfg.squash[n]
                path[n+1].boost=cfg.boost[n]
                path[n+1].window=min(cfg.surge[n],d/speed)
            end
            x,y=x+d*dx,y+d*dy
            if wx<=wy+eps then dx=-dx end
            if wy<=wx+eps then dy=-dy end
        end
        return path
    end
    local function blocked(b)
        return b.hp<=0 or b.drillHeld or b.sealUntil or b.stunUntil
    end
    local function clear(b)
        b.pressed,b.bufferUntil,b.fireSince,b.fireRelease,b.fireAim=nil,nil,nil,nil,nil
    end
    function C.canSun(b)
        return b and b.kind=="FirePea" and b.broughtBean~=false and not b.sunUsed and not b.butterUntil and not blocked(b)
    end
    function C.startSun(s,i,a)
        local b=s.balls[i]
        if s.result or not C.canSun(b) then return false end
        clear(b)
        if type(a)=="number" and abs(a)<=math.pi then b.aim=a end
        b.sunUsed,b.sunAt,b.sunIndex=true,s.time,1
        b.nextShot=s.time+cfg.salvo.delay+cfg.salvo.gap*(cfg.salvo.count-1)+cfg.interval
        return true
    end
    function C.flareControl(s,b,action)
        local t=s.time
        if action=="cancel" or action=="auto" or action=="manual" then
            clear(b)
            if action~="cancel" then b.manual=action=="manual" or nil end
        elseif blocked(b) or b.sunAt then return false
        elseif action=="down" then
            if not b.pressed and not b.fireRelease then
                b.pressed=true
                if t+eps>=b.nextShot then b.fireSince=t end
            end
        elseif action=="up" then
            if b.pressed and t+C.inputBuffer+eps>=b.nextShot then
                b.fireRelease,b.fireAim=C.flareLevel(t-(b.fireSince or t)),b.aim
            end
            b.pressed,b.fireSince=nil,nil
        else return false end
        return true
    end
    local function kick(b,k,dx,dy)
        b.fireKick={dx=-dx,dy=-dy,left=cfg.kick[k],stage=k}
    end
    local function spawn(s,i,b,k,ultimate)
        local a=b.fireAim or b.aim
        local path=C.flarePath(b.x,b.y,a,k,ultimate)
        local l=path[1]
        local e=event(s,"bloom",i,b.x,b.y,nil,l.dx,l.dy)
        e.fx,e.stage,e.solar="FirePea",k,ultimate
        local q={k="FirePea",owner=i,x=l.x,y=l.y,nx=l.dx,ny=l.dy,speed=l.speed,
            id=e.id,born=s.time,stage=k,solar=ultimate,path=path,leg=1,along=0}
        s.buds[#s.buds+1]=q
        b.series,b.firedAt,b.fireStage,b.attack=b.series+1,s.time,k,"FirePea"
        if not ultimate or b.sunIndex==cfg.salvo.count then kick(b,k,l.dx,l.dy) end
    end
    function Fire.attack(s,b,i,rate)
        local t=s.time
        if b.sunAt then
            if t+eps>=b.sunAt+cfg.salvo.delay+(b.sunIndex-1)*cfg.salvo.gap then
                spawn(s,i,b,3,true)
                b.sunIndex=b.sunIndex+1
                if b.sunIndex>cfg.salvo.count then
                    b.sunAt,b.sunIndex=nil,nil
                    b.nextShot=t+cfg.interval/rate
                end
            end
        elseif t+eps>=b.nextShot and (b.fireRelease or (not b.pressed and not b.manual)) then
            spawn(s,i,b,b.fireRelease or 1)
            clear(b)
            b.nextShot=t+cfg.interval/rate
        end
    end
    local function pressure(b,t,rate)
        local before=b.fireRate or 1
        -- Preserve work completed on the ordinary reload; never delay in-flight bursts.
        if b.nextShot>t and b.nextShot<math.huge and not b.sunAt then
            b.nextShot=t+(b.nextShot-t)*before/rate
        end
        b.fireRate=rate<1 and rate or nil
    end
    function Fire.status(s,b,dt)
        local t=s.time
        if b.fireEnd and t+eps>=b.fireEnd then pressure(b,b.fireEnd,1) b.fireEnd=nil end
        if b.kind~="FirePea" then return 1 end
        if blocked(b) then
            clear(b)
            if b.sunAt then b.sunAt=b.sunAt+dt end
        elseif b.pressed and t+eps>=b.nextShot and not b.fireSince then b.fireSince=t end
        return b.fireSince and C.flarePace(t-b.fireSince) or b.fireRelease and cfg.pace[b.fireRelease] or 1
    end
    function Fire.recoil(b,dt)
        local r=b.fireKick
        if not r then return end
        local f=min(r.left,dt)
        local duration=cfg.kick[r.stage]
        local u=1-r.left/duration
        local v=min(1,u+f/duration)
        -- Integrate the displacement, independent of substep size. 63% of
        -- a charged kick lands in 45 ms. Free motion along the shot axis
        -- blends back in after the strike. The tangent is never attenuated.
        local axis=b.vx*r.dx+b.vy*r.dy
        local w=min(1,max(0,((u+v)*.5-.40)/.60))
        local absorb=axis*f*(1-w*w*(3-2*w))
        local thrust=cfg.shove[r.stage]*((1-u)^3-(1-v)^3)*(b.sunRings and cfg.slow or 1)
        b.x,b.y=b.x+(thrust-absorb)*r.dx,b.y+(thrust-absorb)*r.dy
        r.left=r.left-f
        local x,y=b.x+b.vx*dt,b.y+b.vy*dt
        if x<C.radius or x>W-C.radius or y<C.radius or y>H-C.radius then
            b.fireRail,b.fireKick=r.stage,nil
        elseif r.left<=eps then b.fireKick=nil end
    end
    -- A recoil can enter the rail while normal velocity points away from it.
    -- Route the cosmetic contact separately from ordinary ball reflection.
    function Fire.rail(s,b,i,nx,ny)
        local kick=b.fireRail
        b.fireRail=nil
        local speed=math.abs(b.vx*nx+b.vy*ny)
        if not kick and speed<9 then return end
        local e=event(s,"emberSkid",i,b.x,b.y,nil,nx,ny)
        e.fx,e.stage,e.kickWall,e.force="FirePea",kick or 1,kick,min(1,speed/52)
    end
    local function cue(s,q,kind,x,y)
        local e=event(s,kind,q.owner,x,y,nil,q.nx,q.ny)
        e.fx,e.stage,e.solar,e.banks="FirePea",q.stage,q.solar,q.leg-1
        e.flareId=q.id
        return e
    end
    local function hit(s,q,z,mode,power,dx,dy,tx,ty)
        local k,t,n=q.stage,s.time,q.leg-1
        local e=event(s,"hit",3-q.owner,z.x,z.y,power,dx,dy,min(1,power/42))
        e.fx,e.stage,e.solar,e.banks,e.contact="FirePea",k,q.solar,n,mode
        e.direct=mode=="pierce" or mode=="body"
        -- Cosmetic entry point only. Damage, knockback, numbers and ring centres still use z.
        if e.direct then e.touchX,e.touchY=tx,ty end
        e.flareId=q.id
        if mode=="pierce" then e.struckRings=z.sunRings end
        e.duration=q.solar and .11 or mode=="graze" and .07 or mode=="wall" and .11 or cfg.shake[k][n+1]
        if q.solar then
            -- The mark belongs to the real fighter until combat cleanup, even across swaps.
            z.sunRings=min(3,(z.sunRings or 0)+1)
            e.rings=z.sunRings
        elseif e.direct then
            if not z.fireRate or z.fireRate>=cfg.rate[k] then
                pressure(z,t,cfg.rate[k])
                z.fireEnd=t+cfg.span[k]
            end
        end
        damage(s,z,C.roundHP(power),-dx,-dy,e)
        if e.lethal then
            local a=s.balls[q.owner]
            a.fireFinish={mode=mode,rings=z.sunRings or 0,banks=n,stage=k}
        end
    end
    -- Earliest time of contact between a moving disk and the body or an annular edge.
    local function contact(ox,oy,vx,vy,r,inner)
        local d=ox*ox+oy*oy
        local inside=inner and d<inner*inner
        if not inside and d<=r*r then return 0 end
        local a=vx*vx+vy*vy
        if a<1e-12 then return end
        local b=ox*vx+oy*vy
        local h=inside and inner or r
        local disc=b*b-a*(d-h*h)
        if disc<0 then return end
        local u=(-b+(inside and 1 or -1)*sqrt(disc))/a
        if u>=0 and u<=1+eps then return min(u,1) end
    end
    function Fire.travel(s,q,dt)
        local z=s.balls[3-q.owner]
        local dx,dy=z.x-(z.oldX or z.x),z.y-(z.oldY or z.y)
        if q.born==s.time then dx,dy=0,0 end
        local left=dt
        while left>eps do
            local l=q.path[q.leg]
            local age=q.legTime or q.along/l.speed
            local span=min(left,max(0,l.d/l.speed-age))
            -- Subdivide the nonlinear interval for moving targets and rings.
            if l.thrust and age<(l.window or cfg.surge[3]) then span=min(span,1/240) end
            local advance,instant=C.flareDistance(l,age+span)
            local step=max(0,advance-q.along)
            local px,py=step*l.dx,step*l.dy
            local ox,oy=q.x-z.x+dx*left/dt,q.y-z.y+dy*left/dt
            local vx,vy=px-dx*span/dt,py-dy*span/dt
            local body=contact(ox,oy,vx,vy,l.r+C.radius)
            if z.mirror then C.touchMirror(s,q,z,q.x,q.y,px*(body or 1),py*(body or 1),C.radius+l.r) end
            if not q.solar and z.sunRings and not q.graze then
                local first
                for ring=1,z.sunRings do
                    local r=cfg.rings[ring]
                    local u=contact(ox,oy,vx,vy,r+l.r,r-l.r)
                    if u and (not first or u<first) then first=u end
                end
                if first and first<=(body or 1)+eps then
                    q.graze,q.gx,q.gy=q.path[1].power*cfg.graze,l.dx,l.dy
                    cue(s,q,"wick",q.x+px*first,q.y+py*first)
                end
            end
            if body then
                -- Relative disk sweep at the exact substep. A starting overlap can be concentric.
                local rx,ry=ox+vx*body,oy+vy*body
                local d=sqrt(rx*rx+ry*ry)
                if d>eps then rx,ry=rx/d,ry/d else rx,ry=-l.dx,-l.dy end
                local lag=(left-span*body)/dt
                local tx,ty=z.x-dx*lag+rx*C.radius,z.y-dy*lag+ry*C.radius
                hit(s,q,z,q.graze and "pierce" or "body",l.power*(q.graze and cfg.pierce or 1),l.dx,l.dy,tx,ty)
                return true
            end
            q.along,q.legTime,q.speed=advance,age+span,instant
            q.x,q.y=l.x+l.dx*q.along,l.y+l.dy*q.along
            left=left-span
            -- Consume every substep before returning, even when still on this leg.
            if q.along+eps>=l.d then
                local nextLeg=q.path[q.leg+1]
                if not nextLeg then
                    local e=cue(s,q,"cinder",q.x,q.y)
                    e.blast=l.blast
                    if not q.solar then
                        local x,y=z.x-q.x,z.y-q.y
                        local d=sqrt(x*x+y*y)
                        if d<=l.blast+C.radius and .5*l.power>=(q.graze or 0) then
                            hit(s,q,z,"wall",l.power*.5,x/max(eps,d),y/max(eps,d))
                        elseif q.graze then hit(s,q,z,"graze",q.graze,q.gx,q.gy) end
                    end
                    return true
                end
                q.leg,q.along,q.legTime=q.leg+1,0,0
                q.nx,q.ny,q.speed=nextLeg.dx,nextLeg.dy,nextLeg.speed*(1-(nextLeg.thrust or 0))
                local spark=cue(s,q,"bank",q.x,q.y)
                spark.inX,spark.inY,spark.reach,spark.rad=l.dx,l.dy,min(l.d,l.speed*.126),l.r
                spark.outX,spark.outY=nextLeg.x,nextLeg.y
                -- Presentation only. A corner can shorten the next launch window.
                spark.window=nextLeg.window
                spark.legSpan=nextLeg.d/nextLeg.speed
                q.x,q.y=nextLeg.x,nextLeg.y
            end
        end
        return false
    end
    function Fire.finish(b)
        clear(b)
        b.fireRail=nil
        b.fireKick,b.sunAt,b.sunIndex,b.sunRings,b.fireRate,b.fireEnd=nil,nil,nil,nil,nil,nil
    end
end
return Fire
