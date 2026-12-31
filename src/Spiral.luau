-- One replicated state on the shooter. Only the server chooses chips, contact
-- time and the terminal wall. Both seats may have a shell in flight at once.
local Spiral={}
local min,max,abs,sqrt=math.min,math.max,math.abs,math.sqrt
local eps=1e-7
local cfg={charge=.5,lock=.1,center=12,clearance=36,slow=.65,rate=.7,flight=360,radius=14,recoil=16,
    minPush=2.8,limit=3.2,chipStride=20,cap=5,damage=110,bonus=8,growth=.08}
function Spiral.install(C,cue,hit,push,wall,packRinds,splash)
    C.spiral=cfg
    function C.spiralSeconds(deadline,t)
        return max(0,math.ceil((deadline-t)*10-1e-6)/10)
    end
    local W,H,r=C.width,C.height,C.radius
    local cx,cy=W/2,H/2
    local function route(z,x,y,t,duration)
        z.wallRush,z.pushEnd,z.smash=nil,nil,nil
        z.drawIn={x=z.x,y=z.y,tx=x,ty=y,at=t,duration=duration}
        return z.drawIn
    end
    local function gather(b,z,t)
        local span=cfg.charge-cfg.lock
        local dx,dy=z.x-b.x,z.y-b.y
        local angle=math.atan2(dy,dx)
        local back=z.drill
        if back and back.phase=="charge" and z.wind-t>cfg.lock+eps then
            -- Overlapping pulls share a midpoint. Each cannon stays on its
            -- own side, even if the second player cast a few frames later.
            local gap=cfg.clearance*.6
            local u,v=gap*math.cos(angle),gap*math.sin(angle)
            local remaining=max(.2,min(span,z.wind-t-cfg.lock))
            route(b,cx-u,cy-v,t,remaining)
            route(z,cx+u,cy+v,t,remaining)
            back.origin=back.origin or math.atan2(-dy,-dx)
            back.braced=t+remaining
            span=remaining
        else
            local before=(z.x-cx)^2+(z.y-cy)^2
            local mx,my=cx-b.x,cy-b.y
            local dist=sqrt(mx*mx+my*my)
            local x,y=cx,cy
            if dist<cfg.clearance then
                -- Leave room for a visible muzzle and a separate victim.
                local a=dist<cfg.center and angle or math.atan2(my,mx)
                x,y=b.x+cfg.clearance*math.cos(a),b.y+cfg.clearance*math.sin(a)
            end
            -- Never pull a plant farther out just to make room for a shot.
            if before<=max(cfg.center^2,(x-cx)^2+(y-cy)^2)+eps then
                z.wallRush,z.pushEnd,z.smash=nil,nil,nil
                return
            end
            local p=route(z,x,y,t,span)
            local vx,vy=x-z.x,y-z.y
            local k=min(1,max(0,-(dx*vx+dy*vy)/max(eps,vx*vx+vy*vy)))
            if (dx+vx*k)^2+(dy+vy*k)^2<23^2 then
                -- A straight path through the cannon would turn the aim
                -- inside out. Bend around the nearer side of the barrel.
                local ex,ey=x-b.x,y-b.y
                p.cx,p.cy,p.a=b.x,b.y,angle
                p.turn=math.atan2(dx*ey-dy*ex,dx*ex+dy*ey)
                p.r0,p.r1=sqrt(dx*dx+dy*dy),sqrt(ex*ex+ey*ey)
            end
        end
        b.drill.origin,b.drill.braced=angle,t+span
    end
    -- Both the server and the client wind ribbons sample this same path.
    function C.drawPosition(p,t)
        local f=max(0,min(1,(t-p.at)/p.duration))
        local u=f*f*(3-2*f)
        if not p.turn then return p.x+(p.tx-p.x)*u,p.y+(p.ty-p.y)*u end
        local a=p.a+p.turn*u
        local d=p.r0+(p.r1-p.r0)*u
        d=d+(25-d)*4*u*(1-u)
        local nx,ny=math.cos(a),math.sin(a)
        -- In a tight corner let the cannon yield just enough space to pass.
        -- Both centres stay on the court and never share the same disc.
        local gap=min(d,2*r+.02)
        local x=min(W-r-max(0,nx*gap),max(r-min(0,nx*gap),p.cx))
        local y=min(H-r-max(0,ny*gap),max(r-min(0,ny*gap),p.cy))
        return min(W-r,max(r,x+nx*d)),min(H-r,max(r,y+ny*d)),x,y
    end
    function Spiral.drawIn(s,b,i)
        local p=b.drawIn
        local x,y,ax,ay=C.drawPosition(p,s.time)
        b.x,b.y=x,y
        if ax then
            local cannon=s.balls[3-i]
            if not cannon.sealUntil and not cannon.drillHeld then cannon.x,cannon.y=ax,ay end
        end
        if s.time+eps>=p.at+p.duration then b.drawIn=nil end
        return true
    end
    function C.canSpiral(b)
        return b and b.broughtBean~=false and b.kind=="Husk" and b.hp>0 and not b.drillUsed and not b.drillHeld
            and not b.stunUntil and not b.butterUntil
    end
    function C.startSpiral(s,i,a)
        local b,z=s.balls[i],s.balls[3-i]
        if s.result or not C.canSpiral(b) or z.hp<=0 or type(a)~="number" or not (abs(a)<=math.pi) then return false end
        -- Return an unlaunched normal shot to the chamber. It can wind up
        -- again after the special. A shot already fired keeps its cooldown.
        if b.pending=="Husk" then b.nextShot=s.time end
        b.drillUsed,b.aim,b.lockAim=true,a,nil
        b.pending,b.wind="Drill",s.time+cfg.charge
        b.drill={phase="charge",started=s.time,n=0}
        if not z.aegis then
            z.drillSlow=s.time+cfg.slow
            gather(b,z,s.time)
        end
        cue(s,"gather",i,b.x,b.y,"Drill",math.cos(a),math.sin(a))
        return true
    end
    function Spiral.charge(s,b,i)
        local d=b.drill
        if d.phase~="charge" then return end
        if d.origin and not b.lockAim then
            local z=s.balls[3-i]
            local live=math.atan2(z.y-b.y,z.x-b.x)
            -- Follow the displaced target only while aimed at its original
            -- or current bearing. Turning away still permits an intentional miss.
            local aligned=max(math.cos(b.aim-d.origin),math.cos(b.aim-live))>=math.cos(math.rad(18))
            d.aim=aligned and live or nil
        end
        if b.wind-s.time<=cfg.lock+eps then b.lockAim=b.lockAim or d.aim or b.aim end
        if b.wind>s.time+eps then return end
        local a=b.lockAim or b.aim
        d.nx,d.ny=math.cos(a),math.sin(a)
        local offset=min(8,wall(b.x,d.nx,W),wall(b.y,d.ny,H))
        d.x,d.y=b.x+d.nx*offset,b.y+d.ny*offset
        d.phase,d.born="flight",s.time
        b.firedAt,b.attack=s.time,"Drill"
        b.wind,b.pending,b.lockAim=nil,nil,nil
        push(b,-d.nx,-d.ny,cfg.recoil,s.time)
        cue(s,"bloom",i,d.x,d.y,"Drill",d.nx,d.ny)
    end
    local function absorb(s,i,d)
        if d.n>=cfg.cap or not s.rinds then return end
        local best,j,k=math.huge
        for a,v in ipairs(s.rinds) do
            if v.owner==i then
                for b,p in ipairs(v.chips) do
                    if p.land<=s.time+eps then
                        local dist=(p.tx-d.x)^2+(p.ty-d.y)^2
                        if dist<best then best,j,k=dist,a,b end
                    end
                end
            end
        end
        if not j then return end
        local v=s.rinds[j]
        local p=table.remove(v.chips,k)
        v.mask=v.mask-p.bit
        if v.mask==0 then table.remove(s.rinds,j) end
        packRinds(s)
        d.n=d.n+1
        d.last=s.time
        local e=cue(s,"latch",i,p.tx,p.ty,"Drill",d.nx,d.ny)
        e.level,e.tx,e.ty=d.n,d.x,d.y
    end
    local function endRush(s,i,d,b)
        local x,y=d.tx,d.ty
        b.x,b.y=x,y
        local vx,vy=b.vx,b.vy
        if d.wx~=0 then vx=-d.wx*abs(vx) end
        if d.wy~=0 then vy=-d.wy*abs(vy) end
        b.vx,b.vy=vx,vy
        b.drillHeld=nil
        s.balls[i].drill=nil
        local e=hit(s,i,cfg.damage+d.n*cfg.bonus,"DrillCrash",d.nx,d.ny)
        e.level,e.direct,e.wx,e.wy=d.n,true,d.wx,d.wy
        e.ox,e.oy=d.ox,d.oy
        if not e.lethal then push(b,-d.nx,-d.ny,6,s.time) end
    end
    local function latch(s,i,d,b)
        -- Use the victim's centre and inset rails. A corner has two normals,
        -- but only one damage call, guard charge and end of control.
        local wx=wall(b.x-r,d.nx,W-2*r)
        local wy=wall(b.y-r,d.ny,H-2*r)
        local length=max(0,min(wx,wy))
        d.wx=wx<=wy+eps and (d.nx>0 and 1 or -1) or 0
        d.wy=wy<=wx+eps and (d.ny>0 and 1 or -1) or 0
        d.ox,d.oy=b.x,b.y
        d.tx=d.wx~=0 and (d.wx>0 and W-r or r) or b.x+d.nx*length
        d.ty=d.wy~=0 and (d.wy>0 and H-r or r) or b.y+d.ny*length
        d.hp=min(1,max(0,b.hp/(b.maxHP or C.plants[b.kind].life)))
        -- The clock starts on contact. Shorter paths use a slower speed so
        -- vertical, horizontal and diagonal hits all get a full push.
        d.duration=cfg.minPush+(cfg.limit-cfg.minPush)*(1-d.hp)
        -- Scale pickups with progress, preserving the old 20–40 unit
        -- spacing at mean speed without granting five plates on every hit.
        d.pullStep=cfg.chipStride*(1+d.hp)/max(eps,length)
        d.phase,d.at,d.pull="push",s.time,1
        d.x,d.y=b.x-d.nx*(r+cfg.radius),b.y-d.ny*(r+cfg.radius)
        b.wallRush,b.pushEnd,b.smash,b.bufferUntil,b.drawIn=nil,nil,nil,nil,nil
        b.drillHeld=d.at+d.duration
        cue(s,"catch",i,b.x,b.y,"Drill",d.nx,d.ny)
        absorb(s,i,d)
        if length<=eps then endRush(s,i,d,b) end
    end
    function Spiral.move(s,b,seat)
        local i=3-seat
        local d=s.balls[i].drill
        local elapsed=min(d.duration,s.time-d.at)
        -- Spend the final fifth accelerating without extending the control.
        local u=elapsed/d.duration
        local f=.78*u+.22*max(0,(u-.8)*5)^2
        b.x,b.y=d.ox+(d.tx-d.ox)*f,d.oy+(d.ty-d.oy)*f
        d.x,d.y=b.x-d.nx*(r+cfg.radius),b.y-d.ny*(r+cfg.radius)
        while d.n<cfg.cap and d.pull*d.pullStep<=u+eps do
            d.pull=d.pull+1
            absorb(s,i,d)
        end
        if elapsed+eps>=d.duration then endRush(s,i,d,b) end
        return true
    end
    function Spiral.fly(s,i,d,dt)
        local b=s.balls[3-i]
        local rail=min(wall(d.x,d.nx,W),wall(d.y,d.ny,H))
        local travel=min(rail,cfg.flight*dt)
        -- Relative sweep up to the rail only. A new launch uses the target's
        -- current pose rather than rewinding it through the previous frame.
        local bx,by=b.x,b.y
        if d.born<s.time then bx,by=b.oldX or b.x,b.oldY or b.y end
        local dx,dy=d.x-bx,d.y-by
        local portion=travel/(cfg.flight*dt)
        local vx,vy=d.nx*travel-(b.x-bx)*portion,d.ny*travel-(b.y-by)*portion
        local f=min(1,max(0,-(dx*vx+dy*vy)/max(eps,vx*vx+vy*vy)))
        if b.hp>0 and (dx+vx*f)^2+(dy+vy*f)^2<=(r+cfg.radius)^2
            and (b.x-d.x)*d.nx+(b.y-d.y)*d.ny>=-eps then
            latch(s,i,d,b)
            return
        end
        d.x,d.y=d.x+d.nx*travel,d.y+d.ny*travel
        if travel>=rail-eps then
            s.balls[i].drill=nil
            splash(s,{k="Husk",owner=i,nx=d.nx,ny=d.ny,x=d.x,y=d.y,id=s.eventId+1},b,
                sqrt((b.x-d.x)^2+(b.y-d.y)^2),true)
        end
    end
end
return Spiral
