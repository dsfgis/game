-- One permanent and one temporary shooter can coexist under a single combat seat.
local Frost={}
local abs,min,max,sqrt,sin,cos=math.abs,math.min,math.max,math.sqrt,math.sin,math.cos
local pi,epsilon=math.pi,1e-7
local function dir(x,y)
    local len=sqrt(x*x+y*y)
    if len<epsilon then return 1,0 end
    return x/len,y/len
end
local function dist(a,b) return (a.x-b.x)^2+(a.y-b.y)^2 end

local function held(b)
    return b.stunUntil or b.sealUntil or b.butterUntil or b.drillHeld or b.drawIn or b.wallRush
end

function Frost.install(C,event,base)
    local W,H,R=C.width,C.height,C.radius
    local rules={max=6,base=base,spike=4.8,delay=.3,extra=1.6,grace=2,decay=.6,fraction=.5,
        slow=.02,penalty=.01,trackRate=.88,width=16,duration=4,
        mirror=1.3,swap=4.8,freeSwap=3.8,swapAim=1,speed=50}
    rules.copyBase,rules.copySpike=rules.base*.25,rules.spike*.25
    C.frost=rules
    -- Only the choice made at launch selects this profile. Two opposing Frost
    -- plants (and simultaneous courts) may use different stats in the same tick.
    local noBean={maxHP=756,base=5.4,spike=6.5,copyBase=1.5,copySpike=2,
        grace=2.5,mirror=1.8,slow=.03,penalty=.015,trackRate=.82,
        assistCone=math.rad(22),assistCap=math.rad(3.5),assistGain=.55}
    for key,value in pairs(rules) do
        if noBean[key]==nil then noBean[key]=value end
    end
    function C.frostProfile(owner)
        if owner and owner.kind=="Frost" and owner.broughtBean==false then return noBean end
        return rules
    end
    local function inside(x,y)
        return x>=R and x<=W-R and y>=R and y<=H-R
    end
    local function room(x,y,z)
        return inside(x,y) and (x-z.x)^2+(y-z.y)^2>=(2*R+.1)^2
    end
    local function signal(s,i,name,x,y)
        local e=event(s,"mirror",i,x,y)
        e.fx=name
        return e
    end
    -- Only the ordinary attack clock slows. An already begun burst or
    -- special keeps its own timing, including Double's second shot.
    local function setCold(b,n,now,profile)
        local old=b.coldRate or 1
        local new=(not b.aegis and n and n>0) and (1-n*profile.penalty) or 1
        if new~=old and b.nextShot and b.nextShot>now and b.nextShot<math.huge then
            b.nextShot=now+(b.nextShot-now)*old/new
        end
        b.coldRate=new~=1 and new or nil
        b.frost=n
    end
    function Frost.decay(s)
        for i,b in ipairs(s.balls) do
            while b.thawAt and s.time+epsilon>=b.thawAt do
                local profile=C.frostProfile(s.balls[3-i])
                local n=b.frost
                if n>1 then
                    setCold(b,n-1,s.time,profile)
                    b.thawAt=b.thawAt+profile.decay
                else
                    setCold(b,nil,s.time,profile)
                    b.thawAt=nil
                end
            end
        end
    end
    local function settle(s,q,z,hit)
        local owner=s.balls[q.owner]
        local profile=C.frostProfile(owner)
        local volley=q.volley
        local n=volley and volley.level
        local full=false
        if n==nil then
            n=min(rules.max,(z.frost or -1)+1)
            full=n==rules.max and z.frost~=rules.max
            setCold(z,n,s.time,profile)
            z.thawAt=s.time+profile.grace
            if full and owner.broughtBean~=false then owner.frostReady=true end
            if volley then volley.level=n end
        end
        local amount=n*profile.extra*(q.image and profile.fraction or 1)
        if q.guard then amount=C.roundHP(amount*(100-q.guard)/100) end
        if amount>0 then
            local e=hit(s,q.owner,amount,"Chill",q.nx,q.ny,true)
            e.frost,e.full,e.frostCopy=n,full or nil,q.image
            e.frostTrio=q.frostTrio
            e.firstMirror,e.together=q.firstMirror,q.together
        else
            local e=signal(s,3-q.owner,"ColdMark",z.x,z.y)
            e.frost,e.firstMirror,e.together=n,q.firstMirror,q.together
            e.frostTrio=q.frostTrio
        end
    end
    function Frost.resolve(s,hit)
        local queue=s.pendingFrost
        if not queue then return end
        while queue[1] and queue[1].due<=s.time+epsilon do
            local q=table.remove(queue,1)
            local z=s.balls[3-q.owner]
            if z.hp>0 then settle(s,q,z,hit) end
        end
        if not queue[1] then s.pendingFrost=nil end
    end
    -- Shared by automated aim, hints and bots. Score only observable geometry.
    -- A ground reticle selects the closer candidate. A locked ground shot
    -- retains its world-space anchor instead of following an identity swap.
    function C.visibleTarget(b,z,x,y,exclude)
        local g=z and z.mirror
        -- A real target marked by the enemy's solar ring is visibly distinct.
        -- This only affects target selection. Manual aim and shots in flight stay put.
        if not g or (b and b.kind=="FirePea" and z.kind=="Frost" and z.sunRings) then return z end
        local function score(p)
            if x and y then return (x-p.x)^2+(y-p.y)^2 end
            local dx,dy=p.x-b.x,p.y-b.y
            local d=sqrt(dx*dx+dy*dy)
            local dot=(dx*cos(b.aim or 0)+dy*sin(b.aim or 0))/max(d,.001)
            return d+36*(1-dot)
        end
        local p=z~=exclude and z or g
        local function better(candidate)
            if candidate and candidate~=exclude then
                local a,c=score(p),score(candidate)
                if c<a or c==a and (candidate.x<p.x or candidate.x==p.x and candidate.y<p.y) then p=candidate end
            end
        end
        better(g)
        better(z.echo)
        return p
    end
    -- Each silhouette can react once to a crossing projectile.
    local function glance(s,q,g,key,x,y,dx,dy,r)
        if not g or q[key]==g.uid then return end
        local ox,oy=x-g.x,y-g.y
        local len=dx*dx+dy*dy
        local f=len>0 and max(0,min(1,-(ox*dx+oy*dy)/len)) or 0
        if (ox+f*dx)^2+(oy+f*dy)^2<=r*r then
            q[key]=g.uid
            g.hitAt=s.time
            signal(s,3-q.owner,"PrismTouch",g.x,g.y)
        end
    end
    function C.touchMirror(s,q,z,x,y,dx,dy,r)
        glance(s,q,z.mirror,"glanced",x,y,dx,dy,r)
        glance(s,q,z.echo,"glancedEcho",x,y,dx,dy,r)
    end
    local function steer(g,b,z,t)
        local dx,dy=dir(b.x-z.x,b.y-z.y)
        local sign=g.side
        local tx,ty=z.x-dy*sign*55-dx*16,z.y+dx*sign*55-dy*16
        tx,ty=max(R,min(W-R,tx)),max(R,min(H-R,ty))
        if dist(g,b)<28^2 then tx,ty=2*g.x-b.x,2*g.y-b.y end
        local ux,uy=dir(tx-g.x,ty-g.y)
        g.vx,g.vy=ux*rules.speed,uy*rules.speed
        g.seek=t+1.35
        if (g.x-tx)^2+(g.y-ty)^2<25^2 then g.side=-g.side end
    end
    local function axis(x,v,limit,dt)
        x=x+v*dt
        if x<R then return 2*R-x,abs(v) end
        if x>limit-R then return 2*(limit-R)-x,-abs(v) end
        return x,v
    end
    local function create(s,b,z)
        local heading=math.random()*2*pi
        for j=1,32 do
            local a=heading+j*pi/16
            local r=math.random(36,58)
            local x,y=b.x+r*cos(a),b.y+r*sin(a)
            if room(x,y,z) and (not z.mirror or room(x,y,z.mirror)) and (not z.echo or room(x,y,z.echo))
                and (not b.mirror or (x-b.mirror.x)^2+(y-b.mirror.y)^2>=31^2) then
                b.mirrorSeq=(b.mirrorSeq or 0)+1
                local side=sin(a)>0 and 1 or -1
                if b.mirror then side=-b.mirror.side end
                local g={x=x,y=y,uid=b.mirrorSeq,born=s.time,side=side,aim=b.aim,hp=b.hp,kind=b.kind,pace=b.pace,iceUntil=b.iceUntil}
                steer(g,b,C.visibleTarget(b,z),s.time)
                return g
            end
        end
    end
    local function pairCue(s,i,name,b,g)
        local e=signal(s,i,name,g.x,g.y)
        e.ox,e.oy=b.x,b.y
        local host=s.balls[i]
        e.firstMirror=(name=="MirrorSwap" and b==host.mirror or g==host.mirror) or nil
    end
    -- Only a confirmed hit on the opposing fighter reaches this path.
    -- The first spike to connect wins, even when the permanent copy fired it.
    local function summonOnHit(s,q,z)
        local b=s.balls[q.owner]
        local slot=b.frostUsed and "echo" or "mirror"
        if b.hp<=0 or b[slot] or (q.volley and q.volley.summoned) then return end
        local g=create(s,b,z)
        if not g then return end
        if q.volley then q.volley.summoned=true end
        g.ends=s.time+C.frostProfile(b).mirror
        b[slot]=g
        pairCue(s,q.owner,"MirrorRise",b,g)
    end
    -- A strike consumes at most one guard. The delayed cold follows the
    -- victim's seat even if either fighter teleports between the two ticks.
    function Frost.hit(s,q,z,hit)
        local profile=C.frostProfile(s.balls[q.owner])
        local spike=q.k=="Spike"
        local amount=spike and profile.spike or profile.base
        if q.image then amount=spike and profile.copySpike or profile.copyBase end
        local e=hit(s,q.owner,amount,q.k,q.nx,q.ny)
        e.frostCopy,e.firstMirror=q.image,q.firstMirror
        -- One paired accent per volley. No change to damage or chill stacks.
        if q.volley then
            -- Record actual contacts in this volley only. Missing one reflection
            -- cannot turn a pair into a triad. This metadata never affects damage.
            local v=q.volley
            local source=not q.image and "body" or q.firstMirror and "primary" or "secondary"
            if not v[source] then
                v[source]=true
                v.firstAt=v.firstAt or s.time
                if v.body and v.primary and v.secondary and s.time-v.firstAt<=.117 then
                    e.frostTrio=true
                end
            end
            local key=q.image and "imageHit" or "bodyHit"
            q.volley[key]=true
            if q.volley.bodyHit and q.volley.imageHit and not q.volley.accent then
                e.together,q.volley.accent=true,true
            end
        end
        -- Keep the signed distance from the target axis for the renderer.
        -- Do not change the lane, projectile or delayed cold calculation.
        if q.x and q.y and z.x and z.y and q.nx and q.ny then
            e.frostOffset=(q.y-z.y)*q.nx-(q.x-z.x)*q.ny
            e.frostId=q.id
            -- Cosmetic swap reply follows a shot actually launched after Q.
            e.frostBorn=q.born
        end
        if e.lethal or z.hp<=0 then return end
        if spike then summonOnHit(s,q,z) end
        local queue=s.pendingFrost or {}
        s.pendingFrost=queue
        queue[#queue+1]={due=s.time+rules.delay,owner=q.owner,nx=q.nx,ny=q.ny,
            image=q.image,volley=q.volley,guard=e.guard,firstMirror=q.firstMirror,together=e.together,frostTrio=e.frostTrio}
    end
    -- One simulation clock drives the shot, its images and the owner's HUD.
    -- The temporary mirror may expire before the second is over. Starting
    -- the ultimate can shorten the cooldown but must not restart this timer.
    function C.swapAimLeft(b,t)
        if not b or b.kind~="Frost" or not b.swapped or not b.swapAt or b.hp<=0 then return 0 end
        local left=b.swapped+rules.swapAim-t
        return left>epsilon and left<=rules.swapAim+epsilon and left or 0
    end
    local function face(u,target)
        local dx,dy=target.x-u.x,target.y-u.y
        if dx*dx+dy*dy>epsilon then u.aim=math.atan2(dy,dx) end
    end
    local function track(s,b,z)
        if C.swapAimLeft(b,s.time)==0 or held(b) or z.hp<=0 then return end
        -- Use the same public choice as other targeted attacks. An enemy
        -- image is a valid target even when the real plant has just swapped.
        local target=C.visibleTarget(b,z)
        face(b,target)
        if b.mirror then face(b.mirror,target) end
        if b.echo then face(b.echo,target) end
    end
    local function ray(b,z,g)
        local d=max(1,sqrt(dist(C.visibleTarget(b,z),b)))
        return dir(b.x+cos(b.aim)*d-g.x,b.y+sin(b.aim)*d-g.y)
    end
    local function lay(s,b,q)
        local k=q.owner==1 and "a" or "b"
        q.lane=q.image and k..(b.free and "3" or "2") or k
        s.ice[q.lane]={owner=q.owner,x=b.x,y=b.y,dx=q.x-b.x,dy=q.y-b.y,
            nx=q.nx,ny=q.ny,ends=s.time+rules.duration,id=q.id,firstMirror=q.firstMirror}
    end
    local function fireImage(s,q,b,z,g)
        local nx,ny
        if C.swapAimLeft(b,s.time)>0 and g.aim then
            -- The step already resolved a shared target after both moves.
            nx,ny=cos(g.aim),sin(g.aim)
        else
            nx,ny=ray(b,z,g)
            g.aim=math.atan2(ny,nx)
        end
        local other={owner=q.owner,k=q.k,image=true,origin=g.uid,born=s.time,firstMirror=g==b.mirror or nil,
            x=min(W,max(0,g.x+nx*8)),y=min(H,max(0,g.y+ny*8)),
            nx=nx,ny=ny,speed=q.speed,id=-2*q.id-(g.free and 1 or 0),volley=q.volley}
        if q.k=="Spike" then lay(s,g,other) end
        s.buds[#s.buds+1]=other
    end
    function Frost.launch(s,q,b)
        local z=s.balls[3-q.owner]
        -- Misses still lay ice. Only shooters already present can join this volley.
        if q.k=="Spike" then lay(s,b,q) end
        if not b.mirror then return end
        q.volley={}
        fireImage(s,q,b,z,b.mirror)
        if b.echo then fireImage(s,q,b,z,b.echo) end
    end
    local function advance(s,b,i,dt,slot,other)
        local g,z=b[slot],s.balls[3-i]
        if not g then return end
        if g.ends and s.time+epsilon>=g.ends then
            signal(s,i,"MirrorFade",g.x,g.y).firstMirror=slot=="mirror" or nil
            b[slot]=nil
            return
        end
        if other and dist(g,other)<26^2 and (g.x-other.x)*g.vx+(g.y-other.y)*g.vy<0 then
            local ux,uy=dir(g.x-other.x,g.y-other.y)
            g.vx,g.vy,g.seek=ux*rules.speed,uy*rules.speed,s.time+.47
        elseif s.time>=g.seek or (dist(g,b)<28^2 and (g.x-b.x)*g.vx+(g.y-b.y)*g.vy<0) then
            steer(g,b,C.visibleTarget(b,z),s.time)
        end
        local speed=sqrt(b.vx*b.vx+b.vy*b.vy)
        if held(b) then speed=0 elseif speed<epsilon then speed=rules.speed*(b.pace or 1) end
        if speed>epsilon then
            local ux,uy=dir(g.vx,g.vy)
            g.vx,g.vy=ux*speed,uy*speed
            g.x,g.vx=axis(g.x,g.vx,W,dt)
            g.y,g.vy=axis(g.y,g.vy,H,dt)
        end
        if C.swapAimLeft(b,s.time)==0 then
            local nx,ny=ray(b,z,g)
            g.aim=math.atan2(ny,nx)
        end
        g.hp,g.kind,g.pace,g.iceUntil=b.hp,b.kind,b.pace,b.iceUntil
    end
    function Frost.move(s,b,i,dt)
        advance(s,b,i,dt,"mirror",b.echo)
        if b.echo then advance(s,b,i,dt,"echo",b.mirror) end
        track(s,b,s.balls[3-i])
    end
    function C.canFrost(b)
        return b and b.broughtBean~=false and b.kind=="Frost" and b.hp>0 and not held(b) and b.frostReady and not b.frostUsed
    end
    function C.startFrost(s,i)
        local b,z=s.balls[i],s.balls[3-i]
        if s.result or not C.canFrost(b) or z.hp<=0 then return false end
        local g=create(s,b,z)
        if not g then return false end
        g.free,g.awake=true,s.time
        -- The existing temporary shooter keeps its own expiry and identity.
        b.echo,b.mirror,b.frostUsed=b.mirror,g,true
        if b.swapped then b.swapAt=b.swapped+rules.freeSwap end
        pairCue(s,i,"MirrorAwake",b,g)
        return true
    end
    -- One rule for the private HUD, keyboard, touch, bots and authority.
    -- Equal distances keep the primary mirror. Never fall back to a closer
    -- one if the marked destination becomes obstructed.
    function C.swapTarget(b,t)
        if not b then return end
        local g,h=b.mirror,b.echo
        if g and g.ends and g.ends<=t+epsilon then g=nil end
        if h and h.ends and h.ends<=t+epsilon then h=nil end
        if h and (not g or dist(b,h)>dist(b,g)) then return h end
        return g
    end
    function C.canSwap(b,t,z)
        local g=C.swapTarget(b,t)
        return g and b.kind=="Frost" and b.hp>0 and not held(b)
            and (b.swapAt or 0)<=t+epsilon and dist(b,g)>=(2*R)^2
            and z and z.hp>0 and room(g.x,g.y,z)
    end
    function C.swap(s,i)
        local b,z=s.balls[i],s.balls[3-i]
        if s.result or not C.canSwap(b,s.time,z) then return false end
        local g=C.swapTarget(b,s.time)
        local dx,dy=dir(b.vx,b.vy)
        local ux,uy=dir(g.vx,g.vy)
        local speed=sqrt(b.vx*b.vx+b.vy*b.vy)
        b.x,b.y,g.x,g.y=g.x,g.y,b.x,b.y
        b.vx,b.vy,g.vx,g.vy=ux*speed,uy*speed,dx*rules.speed,dy*rules.speed
        g.seek=s.time+1.35
        b.oldX,b.oldY,b.swapped=b.x,b.y,s.time
        b.swapAt=s.time+(b.frostUsed and rules.freeSwap or rules.swap)
        b.swapUid=g.uid
        track(s,b,z)
        pairCue(s,i,"MirrorSwap",g,b)
        return true
    end
end
return Frost
