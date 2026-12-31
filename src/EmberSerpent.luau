-- Server-authoritative pursuit. Distance history, steering and contact
-- latches stay here. The final airborne pose uses one shared clock and mark.
local S={}
local pi,sin,cos,sqrt,atan,floor=math.pi,math.sin,math.cos,math.sqrt,math.atan2,math.floor
local abs,min,max=math.abs,math.min,math.max
local cfg={
    duration=15,entry=.8,links=11,spacing=14,head=13,body=8.5,tail=6.5,
    speed=80,step=16,ramp=.25,damage=7,gain=2,touchCD=1.25,clear=.25,
    gifts=3,rest=3,first=1,interval=2,total=5,air=.8,life=3.5,
    bite=13,core=10,radius=29,direct=12,splash=6,
    rise=.85,dive=.65,lead=.16,pass=.34,
    impact=14,impactGain=5,inner=9,outer=22,spread=2
}
local size=cfg.links*cfg.spacing+3
local function clamp(x,l,h) return min(h,max(l,x)) end
local function distance(x,y) return sqrt(x*x+y*y) end
local function wrap(a) return (a+pi)%(2*pi)-pi end
local function delta(x,y)
    local d=distance(x,y)
    if d<.00001 then return 1,0 end
    return x/d,y/d
end

-- Store samples at integral distances, so acceleration never stretches the tail.
local function record(d,r,travel)
    local path=d.path
    local x,y=path[1],path[2]
    local vx,vy=cos(d.angle),sin(d.angle)
    local start=r.odometer
    local finish=start+travel
    for k=floor(start)+1,floor(finish) do
        r.x[k%size]=x+(k-start)*vx
        r.y[k%size]=y+(k-start)*vy
    end
    path[1],path[2]=x+vx*travel,y+vy*travel
    local m=floor(finish)
    local f=finish-m
    for j=1,cfg.links do
        local z=m-j*cfg.spacing
        local a,b=z%size,(z+1)%size
        path[2*j+1]=r.x[a]+(r.x[b]-r.x[a])*f
        path[2*j+2]=r.y[a]+(r.y[b]-r.y[a])*f
    end
    r.odometer=finish
end

function S.install(C,event,hit,push,charge)
    local W,H=C.width,C.height
    C.serpent=cfg
    function C.canSerpent(b)
        return b and b.broughtBean~=false and b.kind=="Torch" and b.hp>0 and not b.stunUntil and not b.drillHeld and not b.butterUntil and not b.serpentUsed
    end
    function C.startSerpent(s,i)
        local b=s.balls[i]
        if s.result or not C.canSerpent(b) then return false end
        local edge=min(b.x,W-b.x,b.y,H-b.y)
        local x,y,dir
        if edge==b.x or edge==W-b.x then
            local side=edge==b.x and 1 or -1
            x,y=side==1 and 0 or W,clamp(b.y,32,H-32)
            dir=side==1 and 0 or pi
        else
            local side=edge==b.y and 1 or -1
            x,y=clamp(b.x,32,W-32),side==1 and 0 or H
            dir=side*pi/2
        end
        -- Enter facing the opponent, with a bounded angle to the inward
        -- normal so a moving enemy cannot lead the head along the wall.
        local enemy=C.visibleTarget(b,s.balls[3-i])
        dir=dir+clamp(wrap(atan(enemy.y-y,enemy.x-x)-dir),-.59,.59)
        local vx,vy=cos(dir),sin(dir)
        x,y=x-vx*cfg.entry*cfg.speed,y-vy*cfg.entry*cfg.speed
        local d={at=s.time,angle=dir,speed=cfg.speed,level=0,phase="seek",path={x,y},drops={},gifts=0,ready=s.time}
        local r={x={},y={},odometer=0,issued=0,loop=0}
        for k=0,size-1 do r.x[(-k)%size],r.y[(-k)%size]=x-k*vx,y-k*vy end
        record(d,r,0)
        s.serpents=s.serpents or {}
        s.serpents[i]=r
        b.serpent,b.serpentUsed=d,true
        event(s,"call",i,b.x,b.y,nil,vx,vy).fx="SerpentCall"
        return true
    end

    -- Each warning locks the two plants' current midpoint. The impact and
    -- pursuit use that same point, even if either plant moves during descent.
    local function drop(s,i,d,r,n,land)
        local a=s.balls[i]
        local b=C.visibleTarget(a,s.balls[3-i])
        local q={index=n,x=(a.x+b.x)*.5,y=(a.y+b.y)*.5,land=land}
        d.drops[#d.drops+1]=q
        r.issued=n
        local e=event(s,"warning",i,q.x,q.y)
        e.fx,e.index="PearlFall",n
    end

    local function falling(s,i,d,r)
        local n=r.issued+1
        local land=d.at+cfg.first+(n-1)*cfg.interval
        if n<=cfg.total and s.time+1e-7>=land-cfg.air then drop(s,i,d,r,n,land) end
        for j=#d.drops,1,-1 do
            local q=d.drops[j]
            if not q.down and s.time+1e-7>=q.land then
                q.down=true
                local t=s.balls[3-i]
                local x,y=t.x-q.x,t.y-q.y
                local dist=distance(x,y)
                local nx,ny=delta(x,y)
                local e=event(s,"crater",i,q.x,q.y,nil,nx,ny)
                e.fx,e.index="PearlBurst",q.index
                if t.hp>0 and dist<=cfg.radius then
                    e.direct=dist<=cfg.core
                    hit(s,i,e.direct and cfg.direct or cfg.splash,"PearlHit",nx,ny).direct=e.direct
                end
            end
            if s.time+1e-7>=q.land+cfg.life then
                if r.lock==q then r.lock=nil end
                table.remove(d.drops,j)
            end
        end
        if not r.lock then
            local best=math.huge
            for _,q in ipairs(d.drops) do
                local len=distance(q.x-d.path[1],q.y-d.path[2])
                if len<best then r.lock,best=q,len end
            end
        end
        d.target=r.lock and r.lock.index or nil
    end

    -- Choose the tangent around a left or right turning circle. Turning the
    -- other way when a pearl is inside the near circle prevents endless orbits.
    local function aim(d,r,target,radius)
        local x,y,a=d.path[1],d.path[2],d.angle
        local dx,dy=target.x-x,target.y-y
        local turn=wrap(atan(dy,dx)-a)
        local sign=turn>=0 and 1 or -1
        local cx,cy=-sin(a)*radius*sign,cos(a)*radius*sign
        if distance(dx-cx,dy-cy)<radius then sign=-sign end
        r.destination,r.sign=target,sign
    end
    -- Keep at least one turning circle inside the court. Take the safe arc
    -- before the snout reaches the edge, including in a two-wall corner.
    local function room(x,y,a,rad)
        local u,v=x-rad*sin(a),y+rad*cos(a)
        return min(u,W-u,v,H-v)-abs(rad)
    end
    -- Lead a moving target through a wall bounce, using visible velocity
    -- only. Once committed to a pass the dragon must clear the victim.
    local function predict(pos,v,t,span)
        local n=span-2*C.radius
        local u=(pos+v*t-C.radius)%(2*n)
        return C.radius+min(u,2*n-u)
    end
    local function pursue(d,r,b,t)
        if r.pass and t<r.resume then return r.pass end
        r.pass=nil
        local dx,dy=b.x-d.path[1],b.y-d.path[2]
        local gap=distance(dx,dy)
        local time=min(.34,gap/d.speed)*(d.level==cfg.total and 1 or .48)
        local mark=r.mark or {}
        mark.x,mark.y=predict(b.x,b.vx,time,W),predict(b.y,b.vy,time,H)
        r.mark=mark
        if gap<cfg.head+C.radius then
            r.pass={x=d.path[1]+cos(d.angle)*72,y=d.path[2]+sin(d.angle)*72}
            r.resume=t+cfg.pass
            return r.pass
        end
        return mark
    end
    local function move(s,i,d,r,dt)
        local t=s.time
        local x,y=d.path[1],d.path[2]
        local target=r.lock
        if d.swallowed then
            local u=clamp((t-d.swallowed)/cfg.ramp,0,1)
            d.speed=cfg.speed+cfg.step*(d.level-1+u*u*(3-2*u))
        end
        -- Before level five the next pearl always interrupts pursuit.
        if not target and d.level>=3 then
            target=pursue(d,r,C.visibleTarget(s.balls[i],s.balls[3-i],x,y),t)
        end
        if not target then
            if not r.patrol or t>=r.change or distance(x-r.patrol.x,y-r.patrol.y)<10 then
                r.loop=r.loop+1
                local twist=sin(r.loop*2.17+i*2.63+d.at)
                r.patrol={x=x>W/2 and 38+twist*11 or W-38+twist*11,
                    y=y>H/2 and 38-twist*14 or H-38-twist*14}
                r.change=t+2+twist*.48
            end
            target=r.patrol
        else r.patrol=nil end
        if t+1e-7>=d.at+cfg.entry then
            -- Steering follows distance. Faster flames can still round a
            -- corner without cutting across a pearl or leaving the court.
            local radius=22
            local limit=d.speed*dt/radius
            if r.destination~=target then aim(d,r,target,radius) end
            local diff=wrap(atan(target.y-y,target.x-x)-d.angle)
            if r.sign and abs(diff)>.06 and diff*r.sign<0 then diff=diff+r.sign*2*pi end
            if abs(diff)<=limit then r.sign=nil end
            local nextAngle=wrap(d.angle+clamp(diff,-limit,limit))
            local tx,ty=x+cos(nextAngle)*d.speed*dt,y+sin(nextAngle)*d.speed*dt
            local safety=max(room(tx,ty,nextAngle,radius),room(tx,ty,nextAngle,-radius))
            -- A near-wall pearl must not lure the dragon back outside
            -- during entry. First make room for at least one return arc.
            local margin=9
            if not r.entered then
                r.entered=max(room(x,y,d.angle,radius),room(x,y,d.angle,-radius))>=margin
            end
            if not r.entered then
                nextAngle,r.destination=d.angle,nil
            elseif safety<margin then
                local side=room(x,y,d.angle,radius)>room(x,y,d.angle,-radius) and 1 or -1
                nextAngle=wrap(d.angle+side*limit)
                r.destination=nil
            end
            d.angle=nextAngle
        end
        record(d,r,d.speed*dt)
    end
    local function eat(s,i,d,r)
        local q=r.lock
        if not q or not q.down or distance(d.path[1]-q.x,d.path[2]-q.y)>cfg.bite then return end
        for j,p in ipairs(d.drops) do if p==q then table.remove(d.drops,j) break end end
        r.lock,d.target=nil,nil
        d.level,d.swallowed=d.level+1,s.time
        if d.level==cfg.total then
            d.phase="hunt"
            r.pass,r.destination=nil,nil
        end
        local e=event(s,"eat",i,q.x,q.y,nil,cos(d.angle),sin(d.angle))
        e.fx,e.level,e.index="PearlBite",d.level,q.index
    end

    -- The collision shape is the union of all visible links. Test head first
    -- and apply a single shared cooldown even if the body folds over itself.
    local function contact(d,b)
        for k=0,cfg.links do
            local x,y=d.path[2*k+1],d.path[2*k+2]
            local radius=k==0 and cfg.head or k==cfg.links and cfg.tail or cfg.body
            if x>=0 and x<=W and y>=0 and y<=H and
                (x-b.x)^2+(y-b.y)^2<=(radius+C.radius)^2 then return k end
        end
    end
    local function touch(s,i,d,r)
        local a,b,t=s.balls[i],s.balls[3-i],s.time
        local part=contact(d,b)
        if part then
            if b.hp>0 and (not r.lastEnemy or t-r.lastEnemy>=cfg.clear-1e-7) and t+1e-7>=(r.nextHit or 0) then
                local power=cfg.damage+d.level*cfg.gain
                local nx,ny=cos(d.angle),sin(d.angle)
                if part>0 then nx,ny=delta(b.x-d.path[part*2+1],b.y-d.path[part*2+2]) end
                local e=hit(s,i,part==0 and power or power/2,"SerpentHit",nx,ny)
                e.direct,e.level=part==0,d.level
                if part==0 and b.hp>0 then push(b,nx,ny,5,t) end
                r.nextHit=t+cfg.touchCD
            end
            r.lastEnemy=t
        end
        local own=contact(d,a)
        if own then
            if not r.inside and a.hp>0 and b.hp>0 and d.gifts<cfg.gifts and t+1e-7>=d.ready then
                local tier=floor(d.level/2)
                local hp=a.maxHP or C.plants.Torch.life
                local prev=a.hp
                a.hp=min(hp,C.roundHP(a.hp+hp*(2+tier)*.005))
                local added=charge(s,i,a,8+tier*4,cos(a.aim),sin(a.aim))
                d.gifts,d.ready=d.gifts+1,t+cfg.rest
                d.giftAt,d.heal,d.energy=t,C.roundHP(a.hp-prev),added
                local e=event(s,"restore",i,a.x,a.y)
                e.fx,e.heal,e.heat="SerpentGift",d.heal,added
            end
            r.inside=true
        else r.inside=false end
        d.available=d.gifts<cfg.gifts and not r.inside and t+1e-7>=d.ready
    end

    -- No ground hurtbox or gift once airborne. Freeze the last pose as
    -- the launch point. A single telegraph fixes both the art and hit test.
    local function finish(s,i,b,d)
        local enemy=C.visibleTarget(b,s.balls[3-i],d.path[1],d.path[2])
        local left=d.at+cfg.duration-s.time
        if d.phase~="rise" and d.phase~="dive" then
            d.phase,d.available,d.target,d.drops="rise",false,nil,{}
            -- Coil above the opposite half, leaving room for a diagonal descent.
            d.ax,d.ay=W*(enemy.x>W/2 and .33 or .67),H*(enemy.y>H/2 and .49 or .68)
            local e=event(s,"rise",i,d.path[1],d.path[2],nil,cos(d.angle),sin(d.angle))
            e.fx,e.level="SerpentRise",d.level
        end
        if d.phase=="rise" and left<=cfg.dive+1e-7 then
            d.phase="dive"
            d.tx,d.ty=predict(enemy.x,enemy.vx,cfg.lead,W),predict(enemy.y,enemy.vy,cfg.lead,H)
            local e=event(s,"warning",i,d.tx,d.ty)
            e.fx,e.level="SerpentDive",d.level
        end
        if left>1e-7 then return end
        enemy=s.balls[3-i]
        local dx,dy=enemy.x-d.tx,enemy.y-d.ty
        local dist=distance(dx,dy)
        local nx,ny=delta(dx,dy)
        local e=event(s,"crater",i,d.tx,d.ty,nil,nx,ny)
        e.fx,e.level="SerpentCrash",d.level
        if enemy.hp>0 and dist<=cfg.outer+cfg.spread*d.level+1e-7 then
            local power=cfg.impact+cfg.impactGain*d.level
            local direct=dist<=cfg.inner+d.level+1e-7
            local strike=hit(s,i,direct and power or power*.5,"SerpentImpact",nx,ny)
            strike.direct,strike.level=direct,d.level
        end
        b.serpent,s.serpents[i]=nil,nil
    end
    function S.step(s,dt)
        for i,b in ipairs(s.balls) do
            local d,r=b.serpent,s.serpents[i]
            if d and s.time+1e-7>=d.at+cfg.duration-cfg.rise-cfg.dive then
                finish(s,i,b,d)
            elseif d then
                falling(s,i,d,r)
                move(s,i,d,r,dt)
                eat(s,i,d,r)
                touch(s,i,d,r)
            end
        end
        if not s.serpents[1] and not s.serpents[2] then s.serpents=nil end
    end
end
return S
