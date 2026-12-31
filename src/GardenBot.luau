-- Decisions use only visible positions, motion and the bot's own cooldowns.
return function(C)
local B={}
local reaction={.65,.45,.30,.18,.12}
local spread={14,10,6,3,1.5}
local cos,sin,pi,atan=math.cos,math.sin,math.pi,math.atan2
local function limit(a) return (a+pi)%(pi*2)-pi end
-- Remember a visible impact location for a short time. A hit with no
-- loss suggests the other silhouette. Re-identify by position, never by
-- tracking a reference to the real fighter through a swap.
local function observe(s,i,b,z,l)
    if not z.mirror or (b.kind=="FirePea" and z.sunRings) then b.sight=nil return z end
    if l<2 then b.sight=nil return C.visibleTarget(b,z) end
    local guess=b.sight
    for _,e in ipairs(s.events) do
        if e.id>(b.sawEvent or 0) and e.seat==3-i then
            if e.fx=="MirrorSwap" or e.fx=="MirrorRise" or e.fx=="MirrorAwake" then
                guess=nil
            elseif e.fx=="PrismTouch" or (e.kind=="hit" and not e.dot and (e.amount or 0)>0) then
                guess={x=e.x,y=e.y,untilTime=e.t+.39*l,avoid=e.fx=="PrismTouch"}
            end
        end
    end
    b.sawEvent=s.eventId
    if not guess or s.time>=guess.untilTime then b.sight=nil return C.visibleTarget(b,z) end
    local dt=s.time-(guess.at or s.time)
    local p=C.visibleTarget(b,z,guess.x+(guess.vx or 0)*dt,guess.y+(guess.vy or 0)*dt)
    if guess.avoid then p=C.visibleTarget(b,z,nil,nil,p) end
    guess.avoid,guess.at,guess.x,guess.y,guess.vx,guess.vy=nil,s.time,p.x,p.y,p.vx,p.vy
    b.sight=guess
    return p
end
function B.act(s,i,l)
    local t=s.time
    local b,enemy=s.balls[i],s.balls[3-i]
    local p=C.plants[b.kind]
    if t<(b.think or 0) or s.result then return end
    b.think=t+reaction[l]
    if b.stunUntil or b.drillHeld then return end
    local a=observe(s,i,b,enemy,l)
    local x,y=a.x-b.x,a.y-b.y
    local d=math.sqrt(x*x+y*y)
    local travel=p.travel or C.shotSpeed
    local eta=travel>0 and math.min(.9,d/travel) or 0
    local kind=b.kind
    if kind=="Husk" then
        if not b.wind and C.canSpiral(b) and t>=6 and (t>=15 or enemy.hp<=C.spiral.damage or b.hp<=120 or
            (t>=9 and d<121 and s.rinds and #s.rinds>0)) then
            C.special(s,i,b.aim)
        end
        if b.pending=="Drill" and a.drawIn then
            x,y=a.drawIn.tx-b.x,a.drawIn.ty-b.y
            if b.drawIn then x,y=a.drawIn.tx-b.drawIn.tx,a.drawIn.ty-b.drawIn.ty end
            eta=0
        elseif b.pending=="Drill" then
            local left=math.max(0,b.wind-t)
            x,y=x-b.vx*left,y-b.vy*left
            eta=left+math.max(0,d-C.spiral.radius-C.radius-8)/C.spiral.flight
            if not a.pace then eta=eta*C.spiral.rate end
        else eta=eta+math.max(0,(b.wind or t+.35)-t) end
    end
    if kind=="Boxer" then
        eta=.12
        x,y=x-b.vx*.08,y-b.vy*.08
    end
    if kind=="Torch" then
        if b.pending=="Wyrm" then
            local rise=math.min(.25,math.max(0,b.wind-t))
            x,y=x-b.vx*rise,y-b.vy*rise
            eta=rise+math.max(0,d-22)/C.dragon.flight
        else
            eta=math.max(0,d-C.dragon.start)/C.dragon.speed
        end
    end
    if kind=="Loop" and not b.loop and l>=4 and math.random()<.24 then
        if a.y<C.height/2 then y=-a.y-b.y else y=2*C.height-a.y-b.y end
    end
    local lead=eta*({0,.47,.75,.92,1})[l]
    local error=math.rad(spread[l])*(2*math.random()-1)
    local direct=atan(a.y-b.y,a.x-b.x)
    if C.swapAimLeft(b,t)==0 then b.aim=limit(atan(y+a.vy*lead,x+a.vx*lead)+error) end
    if kind=="Pea" and C.canSquad(b) then C.special(s,i,b.aim) end
    if kind=="Melon" and t>=8-l*.8 and C.canRain(b) then C.special(s,i,b.aim) end
    if kind=="Torch" and t>=10-l and C.canSerpent(b) then C.special(s,i,b.aim) end
    if p.ground then
        local k=l==1 and .08 or l==2 and .15 or kind=="Leaf" and .37 or kind=="Corn" and .245 or .31
        local bias=spread[l]*(l<4 and 2 or 1)
        C.melonAim(s,i,math.max(0,math.min(C.width,a.x+k*a.vx+bias*(math.random()*2-1))),
            math.max(0,math.min(C.height,a.y+k*a.vy+bias*(math.random()*2-1))),true)
    end
    local danger=false
    for _,q in ipairs(s.shots) do
        if q.owner~=i and (q.x-b.x)^2+(q.y-b.y)^2<57^2 and (b.x-q.x)*q.vx+(b.y-q.y)*q.vy>0 then danger=true break end
    end
    for _,q in ipairs(s.buds or {}) do
        if q.owner~=i and (q.x-b.x)^2+(q.y-b.y)^2<55^2 then danger=true break end
    end
    if kind=="FirePea" then
        if t>=6-l*.45 and C.canSun(b) then C.special(s,i,b.aim) return end
        -- Hold during reload just like a player. If we wait for a later
        -- think tick, auto-fire can spend the shot before the press arrives.
        if not b.sunAt then
            local hold=C.firePea.hold
            local desired=d<45 and 0 or (d<102 or l<=2) and hold[2] or hold[3]
            if not b.pressed then C.fireControl(s,i,"down") end
            if b.fireSince and t-b.fireSince+1e-8>=desired then C.fireControl(s,i,"up") end
        end
        return
    end
    if kind=="Frost" then
        if C.canFrost(b) then C.special(s,i,b.aim) end
        if C.canSwap(b,t,enemy) and (danger or d<38 or (b.mirror.ends and b.mirror.ends<t+.55)) then
            C.swap(s,i)
        end
    end
    if kind=="Double" and t>=3 and t>=(b.droneAt or 0) then
        local ammo=b.drones
        if not ammo then
            if C.special(s,i,b.aim) then b.droneAt=t+.5 end
        else
            local choice
            if C.canDrone(b,"flight",t) and (danger or d<48 or ammo.ice+ammo.blast==0) then
                choice="flight"
            elseif C.canDrone(b,"ice",t) and ammo.ice>=ammo.blast then
                choice="ice"
            elseif C.canDrone(b,"blast",t) and (not a.iceUntil or a.iceUntil-t<.65) then
                choice="blast"
            end
            if choice and C.useDrone(s,i,choice) then b.droneAt=t+1.8-.16*l end
        end
    end
    if kind=="Nut" then
        b.aim=limit(direct+error+(b.frontGuard<b.backGuard and pi or 0))
        if t>=3 and C.canAegis(b) and (d<42 or b.iceUntil or b.inJuice or
            (b.charges>0 and t>(b.rush or .4) and d<130)) then C.special(s,i,0) end
        if d>32 and b.charges>0 and t>(b.rush or .4) then
            if C.bowl(s,i,limit(direct+error)) then b.rush=t+1.6 end
        end
        return
    end
    if kind=="Loop" and b.loop and t-b.loop>.15 then
        for _,q in ipairs(s.buds) do
            if q.owner==i and q.k=="Loop" and not q.back and
                (danger or (q.struck and q.banks>0) or (l>=3 and q.struck and t-b.loop>.34)) then C.special(s,i,0) end
        end
    end
    if kind=="Husk" and l>=4 and t>.5 and not b.manual then C.fireControl(s,i,"manual") end
    if kind=="Husk" and b.manual then
        local free=not C.canTurn(enemy,t) or d<95 or t>b.nextShot+.48 or a.x<24 or a.x>C.width-24
        C.fireControl(s,i,free and "down" or "up")
    end
    if t<(b.steerAt or .5) or not C.canTurn(b,t) then return end
    local target
    local pursuit=math.min(.43,d/(kind=="Boxer" and 227 or 158))
    local intercept=atan(a.y-b.y+a.vy*pursuit,a.x-b.x+a.vx*pursuit)
    if kind=="Boxer" then
        if d>27 and t>=b.nextShot-.4 then target=intercept+error end
    elseif kind=="Torch" or kind=="Puff" then
        if d>54 then target=intercept+error elseif d<27 and not b.strikeAt then target=atan(a.vy,a.vx)+error end
        local dragon=b.serpent
        if l>=3 and dragon and dragon.available and (b.hp<(b.maxHP or p.life)*.96 or b.heat>=80) then
            local best=68
            for j=1,#dragon.path-2,2 do
                local px,py=dragon.path[j]-b.x,dragon.path[j+1]-b.y
                local gap=math.sqrt(px*px+py*py)
                if gap<best and gap>12 then best,target=gap,atan(py,px)+error end
            end
        end
    elseif danger and l>=3 then target=direct+(math.random()<.5 and 1.55 or -1.55)
    elseif d<45 then target=direct+pi+error
    elseif d>153 then target=direct+error
    elseif l>2 then target=direct+(math.random()<.5 and 1.3 or -1.3) end
    if target and (l>1 or math.random()<.35) and C.turn(s,i,limit(target)) then
        b.steerAt=t+({3.1,2.4,1.6,1.1,.85})[l]
    end
end
return B
end
