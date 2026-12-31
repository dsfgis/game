-- World coordinates are in arena units. Prototype tuning lives here.
local Combat = {}
local Garden
if script then Garden=require(script.Parent:WaitForChild("Harvest")) else Garden=dofile("src/Harvest.luau") end
Combat.width, Combat.height = 224, 160
Combat.radius, Combat.speed = 8.25, 52
Combat.meleeSpeed, Combat.shotRadius = 72, 3.6
Combat.muzzle, Combat.limit = 12.2, 90
Combat.visualScale = 1.04
Combat.studsPerUnit = 2/15
Combat.shotSpeed = 200
Combat.turnCapacity,Combat.turnCooldown,Combat.turnGap=2,3.5,.25
Combat.inputBuffer=.15
Combat.peaBurst = {
    shots = 10, hits = 5, count = 5, damage = 8, maxBounces = 3,
    gap = 8/60, halfAngle = math.rad(45), muzzleGap = 6/60,
}
local burst = Combat.peaBurst
Combat.peaSquad = {
    seeds = 4, damage = 8, waveDamage = 12, finishDamage = 64, maxBounces = 3,
    rise = .4, gap = .1, waveGap = .2, finishGap = .25,
    smallRadius = 2.6, waveRadius = 3.6, goldRadius = 7.8, smallMuzzle = 6.1,
}
local squad=Combat.peaSquad
squad.count=2*squad.seeds+1
-- One firing order shared by authoritative projectiles and the four client rigs.
function Combat.squadSlot(index)
    if not index or index==squad.count then return nil end
    return index<=squad.seeds and index or squad.count-index
end
function Combat.peaRadius(index)
    if not index then return Combat.shotRadius end
    if index==squad.count then return squad.goldRadius end
    return index>squad.seeds and squad.waveRadius or squad.smallRadius
end
function Combat.canSquad(b)
    return b and b.broughtBean~=false and b.kind=="Pea" and b.hp>0 and not b.stunUntil and not b.butterUntil
        and not b.drillHeld and not b.squadUsed and not b.nextSquad and b.sprouts and #b.sprouts==squad.seeds
end
Combat.double = {
    gap=8/60, followDamage=11.2,
    assistCone=math.rad(22), assistFirst=math.rad(3), assistFirstGain=.35,
    assistSecondCone=math.rad(32), assistSecond=math.rad(12), assistSecondGain=.8,
    blueChance=10, iceChance=15, fireChance=15,
    fireScale=2, blueScale=2.5,
    chillSeconds=2.4, moveRate=.75, attackRate=.80,
}
local twin=Combat.double
Combat.droneSkill={
    ammo=2, duration=3, speed=1.35, reduction=.25,
    cooldown={flight=6,ice=4,blast=5},
    ice={lead=10, direct=18, splash=8, radius=19, air=.58, seal=1},
    blast={lead=20, direct=36, splash=16, radius=25, air=.72},
    center=11,
    height=3.45, orbit=20, rotation=1.05,
}
local drones=Combat.droneSkill
local dronePhase={flight=0,ice=2*math.pi/3,blast=4*math.pi/3}

-- The client renders the same orbit used to launch each server projectile.
function Combat.droneOrigin(b,id,t)
    local a=dronePhase[id]+(t-b.drones.started)*drones.rotation
    local edge=5.6
    return math.max(edge,math.min(Combat.width-edge,b.x+drones.orbit*math.cos(a))),
        math.max(edge,math.min(Combat.height-edge,b.y+drones.orbit*math.sin(a)))
end
function Combat.canDeploy(b)
    return b and b.broughtBean~=false and b.kind=="Double" and b.hp>0 and not b.stunUntil and not b.butterUntil and not b.drillHeld and not b.drones
end
function Combat.canDrone(b,id,t)
    local d=b and b.drones
    return d and dronePhase[id]~=nil and b.kind=="Double" and b.hp>0 and not b.stunUntil and not b.butterUntil
        and not b.drillHeld and d[id]>0 and t+1e-8>=(d.readyAt[id] or 0)
end
Combat.nut = {
    reach=3.5, rollReach=26, charges=2, cooldown=8, rollTime=.9, rollSpeed=210,
    guard=25, guardLoss=10, rewardThreshold=15, goal=6, refundSeconds=3, orbCap=3,
    elements={"thunder","flame","ice"},
    orbDamage={thunder=25,flame=30,ice=20}, stunSeconds=2,
}
local nut=Combat.nut
local aegis={orbit=23,radius=8,omega=3.55,opening=.16,lock=.75,rearm=1.65,
    ratio=.2,cap=16,shock=.45,iceRate=.6,pushTime=.15,
    damage={thunder=30,flame=38,ice=26},push={thunder=13,flame=21,ice=11}}
nut.aegis=aegis

-- One clock and one curve for the authoritative sweep and both clients.
function Combat.aegisOffset(g,index,time)
    local t=math.max(0,time-g.at)
    local f=1-(1-math.min(1,t/aegis.opening))^3
    local a=g.angle+aegis.omega*t+(index-1)*2*math.pi/3
    local r=aegis.orbit*(.71+.29*f)
    return math.cos(a)*r,math.sin(a)*r,aegis.radius*(.35+.65*f),a
end
function Combat.canAegis(b)
    return b and b.broughtBean~=false and b.kind=="Nut" and b.hp>0 and not b.aegisUsed
        and not b.stunUntil and not b.sealUntil and not b.drillHeld
end

-- One mutually exclusive server roll for both peas.
function Combat.element(roll)
    if roll<=twin.blueChance then return "blue" end
    if roll<=twin.blueChance+twin.iceChance then return "ice" end
    if roll<=twin.blueChance+twin.iceChance+twin.fireChance then return "flame" end
    return "plain"
end

-- Keep tenths through damage, HUD and timeout comparisons.
function Combat.roundHP(x)
    return math.floor(x*10+.5)/10
end
function Combat.points(x)
    return (string.format("%.1f",x):gsub("%.0$",""))
end
-- Only a repeated trip on the same axis needs a small, predictable nudge.
local escapeAngle=math.rad(3)

-- The ivory sidelines are the exact simulation boundary, even on elevated plots.
function Combat.field(id, bounds)
    local p, size = bounds.Position, bounds.Size
    local scale = size.X/Combat.width
    assert(math.abs(size.Z-Combat.height*scale)<.01, "Court aspect mismatch")
    return {id=id, x=p.X, y=p.Y, z=p.Z, scale=scale}
end
function Combat.toWorld(field,x,y)
    return field.x+(x-Combat.width/2)*field.scale, field.z+(y-Combat.height/2)*field.scale
end
function Combat.fromWorld(field,x,z)
    return (x-field.x)/field.scale+Combat.width/2, (z-field.z)/field.scale+Combat.height/2
end

function Combat.startPosition(seat)
    local inset = Combat.width * 5 / 24
    return seat == 1 and inset or Combat.width - inset, Combat.height / 2
end
-- Include 40% of the target radius in edge hits. The preview reads the same radii.
local edge=Combat.radius*.4
Combat.melon={wind=.46,needed=3,sliceChance=25,gap=7/60,lastGap=9/60,grace=.10,puddle=24,duration=3,rate=.65,
    whole={core=15,radius=32+edge,direct=36,splash=18,descent=.93,body=5},
    slice={core=13,radius=22+edge,direct=13,splash=6,descent=.90,body=4},
    giant={core=20,radius=42+edge,direct=30,splash=15,descent=.95,body=8}}
-- Fixed flight windows in 60 Hz ticks. Only the upcoming drop is aimed.
-- The two heavy impacts finish at tick 165. The king appears 18 ticks later.
Combat.melon.rain={
    {first=10,air=44,gap=10,spread={-8,8,0},core=9,radius=17,direct=8,splash=4,puddle=10,duration=1.8},
    {first=47,air=43,gap=8,spread={-10,9,0,-9,10},core=11,radius=20,direct=10,splash=5,puddle=12,duration=2.1},
    {first=96,air=48,gap=21,spread={-11,11},core=13,radius=25,direct=18,splash=9,puddle=16,duration=2.6},
    {first=183,air=54,gap=0,spread={0},core=18,radius=34,direct=50,splash=25,puddle=24,duration=3},
}
Combat.plants = {
    Melon = { name = "西瓜投手", life = 360, interval = 1.5, damage = Combat.melon.whole.direct },
    Pea = { name = "豌豆射手", life = 300, interval = 0.8, damage = 12 },
    Nut = { name = "坚果墙", life = 450, damage = 20 },
    Double = { name = "双发射手", life = 320, interval = 1.05, damage = 8 },
}

-- Only close-range fighters can actively redirect their movement mid-bout.
-- Nut uses its own roll. Ranged plants still aim and choose when to fire.
function Combat.hasTurn(kind)
    return kind=="Torch" or kind=="Puff" or kind=="Boxer"
end

-- Base rules also drive the scripted, fixed-HP showcase and isolated skill tests.
function Combat.new(choices, headings)
    local state = { time = 0, shotId = 0, eventId=0, events={}, lastContact=0, balls = {}, shots = {}, contact = false, entries = 0, meleeHits = 0 }
    for i = 1, 2 do
        local plant = Combat.plants[choices[i]]
        local angle = headings[i]
        local speed = plant.speed or choices[i]=="Nut" and Combat.meleeSpeed or choices[i]=="Melon" and Combat.speed*.9 or Combat.speed
        local x, y = Combat.startPosition(i)
        state.balls[i] = {
            kind = choices[i], hp = plant.life, x = x, y = y,
            vx = math.cos(angle) * speed, vy = math.sin(angle) * speed,
            aim = angle, nextShot = plant.interval or math.huge,
        }
        if Combat.hasTurn(choices[i]) then state.balls[i].turnCharges=Combat.turnCapacity end
        if plant.custom then
            local b=state.balls[i]
            b.series,b.heat,b.focus,b.banks=0,0,0,0
            state.buds,state.ice={},{}
        end
        if choices[i]=="Melon" then
            state.melons,state.puddles,state.linger,state.chains={},{},{},{}
            state.balls[i].rounds,state.balls[i].rainUsed=0,false
            state.balls[i].load=math.random(100)<=Combat.melon.sliceChance and "slice" or "whole"
        elseif choices[i]=="Pea" then
            local b=state.balls[i]
            b.fired,b.hits,b.cycle=0,0,0
            b.sprouts,b.squadUsed={},false
        elseif choices[i]=="Nut" then
            local b=state.balls[i]
            b.charges,b.blocks=nut.charges,0
            b.frontGuard,b.backGuard=nut.guard,nut.guard
            b.orbs={}
            for i,id in ipairs(nut.elements) do b.orbs[i]=id end
        end
    end
    return state
end

-- A plant has one battle HP value, independent of its opponent. Catalog units
-- remain the collision mass and the league's internal unit for carried life.
function Combat.battleHP(catalogHP)
    return Combat.roundHP(catalogHP*2.8)
end

-- PvP, practice and paid deployments all enter here.
function Combat.startDuel(choices,headings,opening,beans)
    local state=Combat.new(choices,headings)
    for seat,b in ipairs(state.balls) do
        -- A loadout snapshot, never a remaining charge count. Legacy callers carry a bean.
        b.broughtBean=not (beans and beans[seat]==false)
        local life=Combat.plants[b.kind].life
        local bonus=b.kind=="Frost" and Combat.frostProfile(b).maxHP
        b.maxHP=bonus or Combat.battleHP(life)
        -- The league stores carried life in original catalog units, also used for collisions.
        if opening and bonus then
            b.hp=Combat.roundHP(opening[seat]/life*b.maxHP)
        else
            b.hp=opening and Combat.battleHP(opening[seat]) or b.maxHP
        end
        b.initialHP=b.hp
    end
    return state
end

-- Short sequenced history bridges physics ticks, 30 Hz players and 10 Hz observers.
local function event(state,kind,seat,x,y,amount,nx,ny,force,shotId)
    state.eventId=state.eventId+1
    local queue=state.events
    queue[#queue+1]={id=state.eventId,t=state.time,kind=kind,seat=seat,x=x,y=y,amount=amount,nx=nx,ny=ny,force=force,shotId=shotId}
    return queue[#queue]
end

-- Turning rotates the current velocity, including any active slow. Aiming,
-- firing clocks and the loaded projectile are independent of movement.
local function rechargeTurn(b,now)
    while b.turnReadyAt and now+1e-8>=b.turnReadyAt do
        b.turnCharges=math.min(Combat.turnCapacity,b.turnCharges+1)
        b.turnReadyAt=b.turnCharges<Combat.turnCapacity and b.turnReadyAt+(b.kind=='Boxer' and 5 or Combat.turnCooldown) or nil
    end
end
function Combat.canTurn(b,now)
    return b and Combat.hasTurn(b.kind) and b.turnCharges~=nil and b.hp>0 and not b.stunUntil
        and not b.drillHeld and not b.butterUntil and not b.dashEnd and now+1e-8>=(b.turnLock or 0)
        and (b.turnCharges>0 or now+1e-8>=(b.turnReadyAt or math.huge))
        and b.vx*b.vx+b.vy*b.vy>1e-8
end
function Combat.turn(state,seat,angle)
    local b=state.balls[seat]
    if state.result or not Combat.canTurn(b,state.time) then return false end
    if angle=="reverse" then angle=math.atan2(-b.vy,-b.vx) end
    if type(angle)~="number" or not (math.abs(angle)<=math.pi) then return false end
    local dx,dy=math.cos(angle),math.sin(angle)
    local speed=math.sqrt(b.vx*b.vx+b.vy*b.vy)
    if b.kind=="Boxer" then
        speed=speed*240/65
        b.dashEnd=state.time+.2
    elseif b.vx*dx+b.vy*dy>=speed*(1-1e-8) then return false end
    b.vx,b.vy=speed*dx,speed*dy
    rechargeTurn(b,state.time)
    b.axisWall=nil
    b.turnCharges=b.turnCharges-1
    b.turnLock=state.time+(b.kind=='Boxer' and .35 or Combat.turnGap)
    b.turnReadyAt=b.turnReadyAt or state.time+(b.kind=='Boxer' and 5 or Combat.turnCooldown)
    event(state,"turn",seat,b.x,b.y,nil,dx,dy)
    return true
end

local function reflect(position, velocity, limit)
    local radius = Combat.radius
    -- Mirror the remaining fraction of the tick as well as the velocity.
    if position < radius then return 2*radius-position, math.abs(velocity) end
    if position > limit-radius then return 2*(limit-radius)-position, -math.abs(velocity) end
    return position, velocity
end

local function breakLoop(b,hitX)
    local axis=hitX and "x" or "y"
    local normal,tangent=b.vx,b.vy
    if not hitX then normal,tangent=tangent,normal end
    if math.abs(tangent)>.01*math.abs(normal) then b.axisWall=nil return end
    if b.axisWall~=axis then b.axisWall=axis return end
    b.axisWall=nil
    local speed=math.sqrt(normal^2+tangent^2)
    local center=hitX and Combat.height*.5-b.y or Combat.width*.5-b.x
    normal=(normal<0 and -1 or 1)*speed*math.cos(escapeAngle)
    tangent=(center<0 and -1 or 1)*speed*math.sin(escapeAngle)
    if hitX then b.vx,b.vy=normal,tangent else b.vx,b.vy=tangent,normal end
end

-- One click buys at most one normal attack. Pair, burst and slice continuations
-- keep their own clocks. Never borrow time from the server firing interval.
function Combat.fireControl(state,i,action)
    local b=state.balls[i]
    if not b or not Combat.plants[b.kind].interval or b.hp<=0 or state.result then return false end
    if b.kind=="FirePea" then return Combat.flareControl(state,b,action) end
    if action=="manual" or action=="auto" then
        b.manual=action=="manual" or nil
        b.pressed,b.bufferUntil=nil,nil
        b.nextShot=math.max(b.nextShot,state.time)
    elseif action=="cancel" then
        b.pressed,b.bufferUntil=nil,nil
    elseif action=="down" and b.manual then
        if b.sealUntil or b.drillHeld then return false end
        if not b.pressed and not b.stunUntil then b.bufferUntil=state.time+Combat.inputBuffer end
        b.pressed=true
    elseif action=="up" then
        b.pressed=nil
    else
        return false
    end
    return true
end
function Combat.wantsShot(b,t)
    return not b.manual or b.pressed or (b.bufferUntil or -1)+1e-8>=t
end

local function refill(b,now)
    if b.reloadAt and now+1e-8>=b.reloadAt then
        b.charges=b.charges+1
        b.reloadAt=b.charges<nut.charges and b.reloadAt+nut.cooldown or nil
    end
end

-- Travel of the center, including the time left on an existing chill.
-- Predict walls only; the opponent can still interrupt the projected line.
function Combat.bowlPath(x,y,angle,iceLeft,iceRate,sunLeft)
    local r=Combat.radius
    x=math.max(r,math.min(Combat.width-r,x))
    y=math.max(r,math.min(Combat.height-r,y))
    local dx,dy=math.cos(angle),math.sin(angle)
    local chilled=math.max(0,math.min(nut.rollTime,iceLeft or 0))
    local remaining=nut.rollSpeed*(nut.rollTime-chilled*(1-(iceRate or twin.moveRate)))
    if sunLeft and sunLeft>0 then
        local span=math.min(nut.rollTime,sunLeft)
        remaining=remaining-nut.rollSpeed*(1-Combat.firePea.slow)*(span-math.min(span,chilled)*(1-(iceRate or twin.moveRate)))
    end
    local path={{x=x,y=y}}
    local function gap(p,d,limit)
        if math.abs(d)<1e-9 then return math.huge end
        return math.max(0,((d>0 and limit-r or r)-p)/d)
    end
    while remaining>1e-7 do
        local tx,ty=gap(x,dx,Combat.width),gap(y,dy,Combat.height)
        local length=math.min(tx,ty,remaining)
        x,y=x+dx*length,y+dy*length
        remaining=remaining-length
        if length>1e-7 then
            path[#path+1]={x=x,y=y,wall=remaining>1e-7}
        end
        -- One turn at an exact corner, including launches against a rail.
        if tx<=ty+1e-7 then dx=-dx end
        if ty<=tx+1e-7 then dy=-dy end
    end
    return path
end

-- Direction is sampled once. Turning the shell during a roll only changes
-- which side takes a hit. Neither a wall nor another plant cancels the roll.
function Combat.bowl(state,seat,angle)
    if state.result then return false end
    local b=state.balls[seat]
    if not b or b.kind~="Nut" or b.hp<=0 or b.stunUntil or b.drillHeld or b.butterUntil or b.rollUntil or b.charges<1 then return false end
    -- Resolve lock-on here at release, never from a stale cursor or shell facing.
    if angle=="auto" then
        local target=Combat.visibleTarget(b,state.balls[3-seat])
        if not target or target.hp<=0 then return false end
        angle=math.atan2(target.y-b.y,target.x-b.x)
    end
    if type(angle)~="number" or not (math.abs(angle)<=math.pi) then return false end
    b.charges=b.charges-1
    b.reloadAt=b.reloadAt or state.time+nut.cooldown
    b.axisWall=nil
    b.rollUntil=state.time+nut.rollTime
    b.banked=nil
    local speed=nut.rollSpeed*(b.pace or 1)*(b.iceUntil and (b.iceRate or twin.moveRate) or 1)*(b.inJuice and Combat.melon.rate or 1)
    b.vx,b.vy=math.cos(angle)*speed,math.sin(angle)*speed
    event(state,"bowl",seat,b.x,b.y,nil,math.cos(angle),math.sin(angle))
    return true
end

-- Face membership is measured towards the source of the hit. Only an
-- hit on the other side breaks the streak. Turning alone changes no guard.
local function damage(state,b,base,x,y,e)
    if b.drones and b.drones.flightUntil and state.time<b.drones.flightUntil then
        base=Combat.roundHP(base*(1-drones.reduction))
        e.shielded=true
    end
    if b.parry and b.parryEnd>state.time and not e.dot then
        base=Combat.roundHP(base*(1-b.parry))
        e.caught,b.parry,b.parryEnd=true,nil,nil
    end
    if b.kind=="Nut" and not e.dot then
        local face=math.cos(b.aim)*x+math.sin(b.aim)*y>=-1e-7 and "front" or "back"
        local front=face=="front"
        local reduction=front and b.frontGuard or b.backGuard
        e.face,e.guard,e.blocked=face,reduction,reduction>0
        local remaining=math.max(0,reduction-nut.guardLoss)
        b.frontGuard=front and remaining or nut.guard
        b.backGuard=front and nut.guard or remaining
        base=Combat.roundHP(base*(100-reduction)/100)
        -- Use the incoming percentage, before wear. Minor guards still reduce damage.
        if reduction>nut.rewardThreshold then
            -- Full storage discards this award without drawing or banking an element.
            if #b.orbs<nut.orbCap then
                e.orbGain=nut.elements[math.random(#nut.elements)]
                b.orbs[#b.orbs+1]=e.orbGain
            else
                e.orbFull=true
            end
            b.blocks=b.blocks+1
            if b.blocks>=nut.goal then
                b.blocks=0
                if b.reloadAt then
                    local due=math.max(state.time,b.reloadAt-nut.refundSeconds)
                    if due<b.reloadAt then e.refund=b.reloadAt-due end
                    b.reloadAt=due
                    refill(b,state.time)
                end
            end
        end
    end
    local credit=state.balls[3-e.seat]
    credit.dealt=(credit.dealt or 0)+math.min(base,b.hp)
    credit.maxHit=math.max(credit.maxHit or 0,base)
    if not e.dot then credit.contacts=(credit.contacts or 0)+1 end
    e.amount=base
    e.lethal=b.hp>0 and base>=b.hp or nil
    local before=b.hp
    b.hp=math.max(0,Combat.roundHP(b.hp-base))
    if b.aegis and b.hp<before then
        local g=b.aegis
        g.lost=math.min(aegis.cap/aegis.ratio,Combat.roundHP(g.lost+before-b.hp))
        g.bonus=Combat.roundHP(g.lost*aegis.ratio)
    end
end

-- Scale the unfinished portion of a cooldown, including a pending second
-- pea. Thawing preserves the work already done instead of restarting it.
local function attackRate(b)
    return b.iceUntil and twin.attackRate or 1
end
local function scaleVelocity(b,factor)
    b.vx,b.vy=b.vx*factor,b.vy*factor
    if b.stunVX then b.stunVX,b.stunVY=b.stunVX*factor,b.stunVY*factor end
end
local function chill(b,now,freeze,rate)
    if freeze and b.aegis then return end
    local wasCold=b.iceUntil~=nil
    local previous=b.iceRate or (wasCold and twin.moveRate or 1)
    b.iceUntil=freeze and now+twin.chillSeconds or nil
    b.iceRate=freeze and math.min(previous,rate or twin.moveRate) or nil
    local factor=(b.iceRate or 1)/previous
    if factor~=1 then scaleVelocity(b,factor) end
    if wasCold==freeze then return end
    local scale=freeze and 1/twin.attackRate or twin.attackRate
    for _,key in ipairs({"nextShot","second","nextBurst","nextSquad"}) do
        local due=b[key]
        if due and due>now and due<math.huge then b[key]=now+(due-now)*scale end
    end
end

-- Store the outgoing direction after contact resolution, including mutual shocks.
local function stopForShock(b,dt)
    if not b.stunVX then
        b.stunVX,b.stunVY=b.vx,b.vy
        b.vx,b.vy=0,0
    end
    b.nextShot=b.nextShot+dt
    if b.sliceAt then b.sliceAt=b.sliceAt+dt end
    if b.second then b.second=b.second+dt end
    if b.nextBurst then b.nextBurst=b.nextBurst+dt end
    if b.nextSquad then b.nextSquad=b.nextSquad+dt end
end

-- A direct ice landing pins the body immediately, after this tick's movement.
-- Reuse the firing lock, but keep an independent deadline for the ice shell.
local function seal(b,now)
    b.sealUntil=now+drones.ice.seal
    b.stunUntil=math.max(b.stunUntil or 0,b.sealUntil)
    b.bufferUntil=nil
    stopForShock(b,0)
end

-- Reserve both rolls before either guard earns a ball from this collision.
local function spendOrb(attacker)
    local pool=attacker.orbs
    if #pool>0 then return table.remove(pool,math.random(#pool)) end
end

local function ram(state,attacker,seat,x,y,element)
    local target=state.balls[seat]
    local e=event(state,"shell",seat,target.x+x*Combat.radius,target.y+y*Combat.radius,nil,-x,-y)
    e.bowling=attacker.rollUntil~=nil
    e.banked=e.bowling and attacker.banked or nil
    attacker.banked=nil
    e.element=element
    local base=nut.orbDamage[element] or Combat.plants.Nut.damage
    damage(state,target,base,x,y,e)
    if element=="thunder" then
        target.stunUntil=state.time+nut.stunSeconds
    elseif element=="ice" then
        chill(target,state.time,true)
    elseif element=="flame" and target.iceUntil and not target.sealUntil then
        e.thawed=true
        chill(target,state.time,false)
    end
    state.entries,state.meleeHits=state.entries+1,state.meleeHits+1
end

-- The mass-weighted impulse determines the outgoing direction. Each plant
-- keeps its own incoming speed, including any temporary speed modifier.
local function redirect(ball,amount,nx,ny)
    local vx,vy=ball.vx,ball.vy
    local speed=math.sqrt(vx*vx+vy*vy)
    local x,y=vx+amount*nx,vy+amount*ny
    local length=math.sqrt(x*x+y*y)
    if length<1e-8 then
        ball.vx,ball.vy=nx*speed,ny*speed
    else
        local scale=speed/length
        ball.vx,ball.vy=x*scale,y*scale
    end
end

-- If a faster plant catches a slower one from behind, normalization may
-- leave both heading into the same contact. Send the follower along the
-- tangent instead of repeatedly hitting the leader or pinning it to a wall.
local function passAlongside(ball,nx,ny)
    local tx,ty=-ny,nx
    local side=ball.vx*tx+ball.vy*ty
    if math.abs(side)<1e-7 then
        side=(Combat.width/2-ball.x)*tx+(Combat.height/2-ball.y)*ty
    end
    local speed=math.sqrt(ball.vx^2+ball.vy^2)*(side<0 and -1 or 1)
    ball.vx,ball.vy=tx*speed,ty*speed
end

local function collide(state)
    local a, b = state.balls[1], state.balls[2]
    if a.drillHeld or b.drillHeld then state.contact=false return end
    local dx, dy = b.x-a.x, b.y-a.y
    local distance = math.sqrt(dx*dx + dy*dy)
    -- Only the rolling attacker gains reach. Walls and peas use the usual radius.
    local ordinary=2*Combat.radius+nut.reach
    local hasNut=a.kind=="Nut" or b.kind=="Nut"
    local rolling=(a.rollUntil~=nil and not a.stunUntil) or (b.rollUntil~=nil and not b.stunUntil)
    local reach=rolling and nut.rollReach or hasNut and ordinary or 2*Combat.radius
    if distance > reach then
        state.contact = false
        return
    end
    local nx, ny = 1, 0
    if distance > 0 then nx, ny = dx/distance, dy/distance end
    local entering=not state.contact
    if entering then
        state.lastContact=state.time
        -- One physical contact, even when both shells deal damage or neither player does.
        local closing=math.max(0,(a.vx-b.vx)*nx+(a.vy-b.vy)*ny)
        local force=math.min(1,closing/118)
        local contact=event(state,"contact",0,(a.x+b.x)/2,(a.y+b.y)/2,nil,nx,ny,force)
        contact.reach=reach
        if hasNut then
            local hitA=a.kind=="Nut" and not a.aegis and not a.stunUntil and (a.rollUntil~=nil or distance<=ordinary)
            local hitB=b.kind=="Nut" and not b.aegis and not b.stunUntil and (b.rollUntil~=nil or distance<=ordinary)
            contact.bowling=rolling
            contact.front=(hitA and math.cos(a.aim)*nx+math.sin(a.aim)*ny>=.5)
                or (hitB and math.cos(b.aim)*nx+math.sin(b.aim)*ny<=-.5)
            local orbA=hitA and spendOrb(a)
            local orbB=hitB and spendOrb(b)
            if hitA then ram(state,a,2,-nx,-ny,orbA) end
            if hitB then ram(state,b,1,nx,ny,orbB) end
            contact.lethal=(a.hp==0 or b.hp==0) or nil
        end
    end
    state.contact = true
    if a.sealUntil or b.sealUntil then
        -- Resolve the full overlap on the moving side, like a fixed bumper.
        if a.sealUntil and b.sealUntil then return end
        local free=a.sealUntil and b or a
        if free==a then nx,ny=-nx,-ny end
        free.x,free.y=free.x+(reach-distance)*nx,free.y+(reach-distance)*ny
        local toward=free.vx*nx+free.vy*ny
        if toward<0 then redirect(free,-2*toward,nx,ny) end
        free.axisWall=nil
        return
    end
    local overlap = (reach-distance)/2
    a.x, a.y = a.x-overlap*nx, a.y-overlap*ny
    b.x, b.y = b.x+overlap*nx, b.y+overlap*ny
    local approach = (a.vx-b.vx)*nx + (a.vy-b.vy)*ny
    -- A wall can mirror one of two equal-speed bodies into the other.
    -- Separate only the trailing body on a second co-moving contact.
    if not entering and (a.vx-b.vx)^2+(a.vy-b.vy)^2<1e-8 then
        local tail=(a.vx*nx+a.vy*ny)>0 and a or b
        local speed=math.sqrt(tail.vx^2+tail.vy^2)
        if speed>1e-6 then
            local side=(Combat.width*.5-tail.x)*(-ny)+(Combat.height*.5-tail.y)*nx
            local k=speed*(side<0 and -.09 or .09)
            redirect(tail,k,-ny,nx)
        end
        return
    end
    if approach <= 0 then return end
    local ma, mb = Combat.plants[a.kind].life, Combat.plants[b.kind].life
    local impulse = 2*approach/(ma+mb)
    redirect(a,impulse*mb,-nx,-ny)
    redirect(b,impulse*ma,nx,ny)
    local va,vb=a.vx*nx+a.vy*ny,b.vx*nx+b.vy*ny
    if va>=vb then
        passAlongside(va>0 and a or b,nx,ny)
    end
    a.axisWall,b.axisWall=nil,nil
end

-- Distance (or time for a velocity) until the edge of a pea touches a rail.
local function toRail(pos,delta,limit,radius)
    if math.abs(delta)<1e-8 then return math.huge end
    local edge=delta>0 and limit-radius or radius
    return math.max(0,(edge-pos)/delta)
end

local function project(x,limit)
    local span=limit-2*Combat.radius
    local n=(x-Combat.radius)%(2*span)
    return Combat.radius+math.min(n,2*span-n)
end
local function intercept(b,target,distance,muzzle,speed)
    local x,y
    for _=1,2 do
        local t=math.min(.9,math.max(0,distance-(muzzle or Combat.muzzle))/(speed or Combat.shotSpeed))
        x=project(target.x+target.vx*t,Combat.width)-b.x
        y=project(target.y+target.vy*t,Combat.height)-b.y
        distance=math.sqrt(x*x+y*y)
    end
    return x,y,distance
end
-- Release-only correction. Use the visible target and the actual muzzle and flight speed.
function Combat.assistShot(b,target,dx,dy,cone,cap,gain,muzzle,speed)
    local x,y=target.x-b.x,target.y-b.y
    local distance=math.sqrt(x*x+y*y)
    if distance<1e-6 or x*dx+y*dy<distance*math.cos(cone) then return dx,dy end
    local px,py=intercept(b,target,distance,muzzle,speed)
    local dot=dx*px+dy*py
    if dot<=0 then return dx,dy end
    local errorAngle=math.atan((dx*py-dy*px)/dot)
    local turn=math.max(-cap,math.min(cap,errorAngle*gain))
    local c,s=math.cos(turn),math.sin(turn)
    return dx*c-dy*s,dy*c+dx*s
end

-- Reacquire at the second release, even on plain pairs. Never steer a flying pea.
local function doubleAim(b,target,dx,dy,index)
    local second=index==2
    return Combat.assistShot(b,target,dx,dy,second and twin.assistSecondCone or twin.assistCone,
        second and twin.assistSecond or twin.assistFirst,second and twin.assistSecondGain or twin.assistFirstGain)
end

function Combat.deployDrones(state,i)
    local b=state.balls[i]
    if state.result or not Combat.canDeploy(b) then return false end
    b.drones={started=state.time,flight=drones.ammo,ice=drones.ammo,blast=drones.ammo,iceAir=0,blastAir=0,drops={},readyAt={}}
    event(state,"deploy",i,b.x,b.y)
    return true
end

-- The first hit locks an independent airstrike. Neither release consumes
-- the ordinary pair or changes its element roll.
local function droneShot(state,i,id)
    local b=state.balls[i]
    local enemy=Combat.visibleTarget(b,state.balls[3-i])
    local d=math.sqrt((enemy.x-b.x)^2+(enemy.y-b.y)^2)
    local x,y,distance=intercept(b,enemy,d)
    local dx,dy=1,0
    if distance>1e-6 then dx,dy=x/distance,y/distance end
    state.shotId=state.shotId+1
    local reach=math.min(distance,Combat.muzzle,toRail(b.x,dx,Combat.width,Combat.shotRadius),
        toRail(b.y,dy,Combat.height,Combat.shotRadius))
    local s={id=state.shotId,owner=i,born=state.time,drone=id,element=id=="ice" and "ice" or "blue",
        x=b.x+dx*reach,y=b.y+dy*reach,vx=dx*Combat.shotSpeed,vy=dy*Combat.shotSpeed}
    table.insert(state.shots,s)
    local fire=event(state,"fire",i,s.x,s.y,nil,dx,dy,nil,s.id)
    fire.drone,fire.element=id,s.element
end
function Combat.useDrone(state,i,id)
    local b=state.balls[i]
    if state.result or not Combat.canDrone(b,id,state.time) then return false end
    local d=b.drones
    d[id]=d[id]-1
    -- Charge on acceptance, including a missed lead. The flight buff expires
    -- independently, so its speed and guard never last through the cooldown.
    d.readyAt[id]=state.time+drones.cooldown[id]
    if id=="flight" then
        d.flightUntil=state.time+drones.duration
        scaleVelocity(b,drones.speed)
        local x,y=Combat.droneOrigin(b,id,state.time)
        event(state,"flight",i,x,y)
    else
        d[id.."Air"]=d[id.."Air"]+1
        droneShot(state,i,id)
    end
    return true
end

local function shoot(state,i,index,helper)
    local b=state.balls[i]
    local small=Combat.squadSlot(helper)
    local origin=small and b.squadSeeds[small] or b
    local dx,dy=math.cos(b.aim),math.sin(b.aim)
    local reach=small and squad.smallMuzzle or Combat.muzzle
    local s={id=state.shotId+1,owner=i,born=state.time,burst=index,squad=helper}
    if index or helper then
        -- Two volleys can interleave, including two launches on the same tick.
        local key=helper and "squadId" or "volleyId"
        if (helper or index)==1 then b[key]=s.id end
        s.volleyId=b[key]
        -- Acquire once at release. Neither the pointer nor a flying pea turns.
        local other=Combat.visibleTarget(b,state.balls[3-i])
        local x,y=other.x-origin.x,other.y-origin.y
        local length=math.sqrt(x*x+y*y)
        if length>0 and (small or x*dx+y*dy>=length*math.cos(burst.halfAngle)-1e-8) then
            local px,py,d=intercept(origin,other,length,reach)
            -- Only the parent has a pointer. Preserve a correctly led finishing shot.
            if d>0 and (small or px*dx+py*dy<0 or math.abs(dx*py-dy*px)>Combat.radius*.55) then
                dx,dy=px/d,py/d
            end
        end
        local r=Combat.peaRadius(helper)
        reach=math.min(reach,toRail(origin.x,dx,Combat.width,r),toRail(origin.y,dy,Combat.height,r))
    elseif b.kind=="Pea" then
        s.cycle=b.cycle
        b.fired,b.lastNormal=b.fired+1,state.time
        if not b.squadUsed then
            if #b.sprouts>=squad.seeds then table.remove(b.sprouts,1) end
            table.insert(b.sprouts,{id=s.id,x=b.x,y=b.y})
        end
    elseif b.kind=="Double" then
        -- The two projectiles share a tiny round record. Older rounds can
        -- still be airborne when the next one starts.
        if b.pendingPair then
            s.pair,s.doubleIndex=b.pendingPair,2
            b.pendingPair=nil
        else
            s.pair,s.doubleIndex={element=Combat.element(math.random(100))},1
            b.pendingPair=s.pair
            b.lastElement=s.pair.element
        end
        if s.doubleIndex==2 or s.pair.element~="plain" then
            dx,dy=doubleAim(b,Combat.visibleTarget(b,state.balls[3-i]),dx,dy,s.doubleIndex)
        end
    end
    s.x,s.y=origin.x+dx*reach,origin.y+dy*reach
    s.vx,s.vy=dx*Combat.shotSpeed,dy*Combat.shotSpeed
    state.shotId=s.id
    table.insert(state.shots,s)
    local fire=event(state,"fire",i,s.x,s.y,nil,dx,dy,nil,s.id)
    fire.volleyId,fire.squad=s.volleyId,helper
    fire.burst,fire.doubleIndex,fire.element=index,s.doubleIndex,s.pair and s.pair.element
end

-- Sweep relative to the target over exactly this fraction of the tick.
local function segment(state,s,enemy,first,last,dt)
    local dx,dy=s.vx*dt*(last-first),s.vy*dt*(last-first)
    if enemy.mirror then Combat.touchMirror(state,s,enemy,s.x,s.y,dx,dy,Combat.radius+Combat.peaRadius(s.squad)) end
    local mx,my=0,0
    if s.born~=state.time then mx,my=enemy.x-enemy.oldX,enemy.y-enemy.oldY end
    local ox,oy=s.x-enemy.x+mx*(1-first),s.y-enemy.y+my*(1-first)
    local vx,vy=dx-mx*(last-first),dy-my*(last-first)
    local len=vx*vx+vy*vy
    local t=len>0 and math.max(0,math.min(1,-(ox*vx+oy*vy)/len)) or 0
    if (ox+t*vx)^2+(oy+t*vy)^2 <= (Combat.radius+Combat.peaRadius(s.squad))^2 then
        local owner=state.balls[s.owner]
        local amount=s.burst and burst.damage or Combat.plants[owner.kind].damage
        if s.squad then
            amount=s.squad==squad.count and squad.finishDamage
                or s.squad>squad.seeds and squad.waveDamage or squad.damage
        end
        local element,boosted,thawed
        if s.drone then
            element,amount=s.element,drones[s.drone].lead
            state.replies=state.replies or {}
            table.insert(state.replies,s)
        elseif s.pair then
            element=s.pair.element
            if s.doubleIndex==1 then
                s.pair.firstHit=true
            elseif s.pair.firstHit then
                boosted,amount=true,twin.followDamage
            end
        end
        if element=="ice" then
            chill(enemy,state.time,true)
        elseif element=="blue" or element=="flame" then
            thawed=enemy.iceUntil~=nil and not enemy.sealUntil
            if thawed then chill(enemy,state.time,false) end
            if s.pair then amount=Combat.roundHP(amount*(element=="blue" and twin.blueScale or twin.fireScale)) end
        end
        if owner.kind=="Pea" and not s.burst and not s.squad and s.cycle==owner.cycle then
            owner.hits=owner.hits+1
        end
        local hit=event(state,"hit",3-s.owner,s.x+dx*t,s.y+dy*t,amount,s.vx/Combat.shotSpeed,s.vy/Combat.shotSpeed,.28,s.id)
        damage(state,enemy,amount,-s.vx,-s.vy,hit)
        hit.burst,hit.squad,hit.turns,hit.volleyId=s.burst,s.squad,s.turns,s.volleyId
        hit.element,hit.doubleIndex,hit.boosted,hit.thawed=element,s.doubleIndex,boosted,thawed
        hit.drone=s.drone
        if enemy.sealUntil and (element=="blue" or element=="flame") then hit.iceFire=true end
        return true
    end
    s.x,s.y=s.x+dx,s.y+dy
    return false
end

local function advanceShot(state,s,enemy,dt)
    if not s.burst and s.squad~=squad.count then
        return segment(state,s,enemy,0,1,dt) or s.x<0 or s.y<0 or s.x>Combat.width or s.y>Combat.height
    end
    local r=Combat.peaRadius(s.squad)
    local maxBounces=s.squad and squad.maxBounces or burst.maxBounces
    local first=0
    while first<1 do
        local tx,ty=toRail(s.x,s.vx,Combat.width,r),toRail(s.y,s.vy,Combat.height,r)
        local last=first+math.min(tx,ty)/dt
        if segment(state,s,enemy,first,math.min(1,last),dt) then return true end
        if last>1 then return false end
        s.turns=s.turns or {}
        if #s.turns>=maxBounces then return true end
        -- A corner reverses both axes but uses only one bounce.
        if tx<=ty+1e-8 then s.vx=-s.vx end
        if ty<=tx+1e-8 then s.vy=-s.vy end
        -- Snapshots can span multiple turns near a corner. Keep the entire
        -- (bounded) path for the flight and its final impact event.
        s.turns[#s.turns+1]={x=s.x,y=s.y,nx=s.vx/Combat.shotSpeed,ny=s.vy/Combat.shotSpeed}
        first=last
    end
    return false
end

-- Evaluate once after all regular shots and hits, even if both thresholds
-- were reached on this tick. A late hit from a spent cycle still deals damage.
local function checkBurst(state,i,b)
    if b.kind~="Pea" or b.stunUntil or b.drillHeld then return end
    if not b.nextBurst and (b.fired>=burst.shots or b.hits>=burst.hits) then
        b.fired,b.hits,b.cycle=0,0,b.cycle+1
        b.nextBurst=math.max(state.time,(b.lastNormal or -math.huge)+burst.muzzleGap)
        b.burstIndex=1
        b.nextShot=math.max(b.nextShot,b.nextBurst+burst.count*burst.gap/attackRate(b))
    end
    if b.nextBurst and state.time+1e-8>=b.nextBurst then
        shoot(state,i,b.burstIndex)
        if b.burstIndex==burst.count then
            b.nextBurst,b.burstIndex=nil,nil
        else
            b.nextBurst,b.burstIndex=b.nextBurst+burst.gap/attackRate(b),b.burstIndex+1
        end
    end
end

-- Spend the one use on acceptance, before the windup. Only a new duel
-- supplies a fresh use, including when a league winner carries HP forward.
function Combat.summon(state,i)
    local b=state.balls[i]
    if state.result or not Combat.canSquad(b) then return false end
    b.squadUsed=true
    b.squadSeeds,b.sprouts=b.sprouts,{}
    b.nextSquad,b.squadIndex=state.time+squad.rise/attackRate(b),1
    return true
end
local function checkSquad(state,i,b)
    if not b.nextSquad or b.stunUntil or b.drillHeld or state.time+1e-8<b.nextSquad then return end
    local index=b.squadIndex
    shoot(state,i,nil,index)
    if index==squad.count then
        b.nextSquad,b.squadIndex,b.squadSeeds,b.squadId=nil,nil,nil,nil
    else
        local gap=index==squad.seeds and squad.waveGap or index==squad.count-1 and squad.finishGap or squad.gap
        b.nextSquad,b.squadIndex=b.nextSquad+gap/attackRate(b),index+1
    end
end

local function bound(state,b,i)
    local vx,vy=b.vx,b.vy
    local rail=b.kind=="FirePea" and (b.fireRail or b.x<Combat.radius or b.x>Combat.width-Combat.radius
        or b.y<Combat.radius or b.y>Combat.height-Combat.radius)
    if rail then
        local nx=b.x<Combat.radius and 1 or b.x>Combat.width-Combat.radius and -1 or 0
        local ny=b.y<Combat.radius and 1 or b.y>Combat.height-Combat.radius and -1 or 0
        local d=math.sqrt(nx*nx+ny*ny)
        if d>0 then Garden.fireRail(state,b,i,nx/d,ny/d) else b.fireRail=nil end
    end
    b.x,b.vx=reflect(b.x,b.vx,Combat.width)
    b.y,b.vy=reflect(b.y,b.vy,Combat.height)
    if b.vx~=vx or b.vy~=vy then
        local dx,dy=b.vx-vx,b.vy-vy
        local mag=math.sqrt(dx*dx+dy*dy)
        -- The renderer needs the exact wall normal and mirrored endpoint
        -- for this tick. Vary only the outgoing velocity, never the cue.
        event(state,"bounce",i,b.x,b.y,nil,dx/mag,dy/mag,math.min(1,mag/156))
        if b.rollUntil then b.banked=true end
        if b.dashEnd then
            b.vx,b.vy=b.vx*65/240,b.vy*65/240
            b.dashEnd=nil
        end
        if not b.rollUntil then breakLoop(b,dx~=0) end
    end
end

-- A puddle is authoritative court state. Its timer and center travel to late
-- spectators too. Scale velocities only on the boundary, never every tick.
local melon=Combat.melon
local function wet(b,inside)
    if b.aegis then inside=false end
    if (b.inJuice==true)==inside then return end
    local k=inside and melon.rate or 1/melon.rate
    b.vx,b.vy=b.vx*k,b.vy*k
    if b.stunVX then b.stunVX,b.stunVY=b.stunVX*k,b.stunVY*k end
    b.inJuice=inside or nil
end
local function aimPoint(x,limit) return math.max(0,math.min(x,limit)) end
local function prepare(b)
    b.load=b.rounds>=melon.needed and "giant" or math.random(100)<=melon.sliceChance and "slice" or "whole"
end
-- Store positions in court coordinates. Never reconstruct an aim point from
-- the thrower's old bearing after the thrower has moved or bounced.
function Combat.melonAim(state,i,x,y,held)
    local b=state.balls[i]
    if state.result or not b or not Combat.plants[b.kind].ground or b.hp<=0
        or type(x)~="number" or type(y)~="number" or (held~=nil and type(held)~="boolean")
        or not (x>=0 and x<=Combat.width and y>=0 and y<=Combat.height) then return false end
    if b.sealUntil or b.drillHeld then
        if held==false then
            Combat.fireControl(state,i,"up")
            b.holding=nil
        end
        return false
    end
    local enemy=Combat.visibleTarget(b,state.balls[3-i],x,y)
    if held~=nil then Combat.fireControl(state,i,held and "down" or "up") end
    b.lockedThrow=(not held and (x-enemy.x)^2+(y-enemy.y)^2<=12^2) or nil
    b.targetX,b.targetY,b.holding=x,y,held or nil
    b.aim=math.atan2(y-b.y,x-b.x)
    return true
end
function Combat.melonAuto(b)
    b.targetX,b.targetY,b.holding,b.lockedThrow=nil,nil,nil,nil
end
-- Server and local reticle share the same timing and motion prediction.
local function anticipate(enemy,dt)
    return project(enemy.x+enemy.vx*dt,Combat.width),project(enemy.y+enemy.vy*dt,Combat.height)
end
function Combat.canRain(b)
    return b and b.broughtBean~=false and b.kind=="Melon" and b.hp>0 and not b.stunUntil and not b.drillHeld and not b.butterUntil and not b.rainUsed
end
function Combat.startRain(state,i)
    local b=state.balls[i]
    if state.result or not Combat.canRain(b) then return false end
    b.rainUsed=true
    b.rain={at=state.time,wave=1,next=1,launched=0,landed=0}
    event(state,"rain",i,b.x,b.y)
    return true
end
local function rainTick(state,i,b)
    local r,enemy=b.rain,Combat.visibleTarget(b,state.balls[3-i])
    while r.wave<=#melon.rain do
        local cfg=melon.rain[r.wave]
        local born=r.at+(cfg.first+cfg.gap*(r.next-1))/60
        if state.time+1e-8<born then break end
        local land=born+cfg.air/60
        local x,y=anticipate(enemy,land-state.time)
        local angle=math.atan2(enemy.vy,enemy.vx)
        local side=cfg.spread[r.next]
        x=aimPoint(x-math.sin(angle)*side,Combat.width)
        y=aimPoint(y+math.cos(angle)*side,Combat.height)
        local n=r.launched+1
        local yaw=math.atan2(y-b.y,x-b.x)
        state.shotId=state.shotId+1
        table.insert(state.melons,{id=state.shotId,owner=i,fruit="rain",wave=r.wave,index=n,
            born=born,land=land,tx=x,ty=y,nx=math.cos(yaw),ny=math.sin(yaw)})
        r.launched,r.next=n,r.next+1
        if r.next>#cfg.spread then r.wave,r.next=r.wave+1,1 end
    end
end
local function lerp(a,b,k) return a+(b-a)*k end
function Combat.melonPoint(b,enemy,big,localSpot)
    local x,y=b.targetX,b.targetY
    if localSpot then x,y=localSpot.x,localSpot.y end
    enemy=Combat.visibleTarget(b,enemy,x,y)
    local cut=not big and b.load=="slice"
    local dx,dy=(x or enemy.x)-b.x,(y or enemy.y)-b.y
    local distance=math.min(1,math.sqrt(dx*dx+dy*dy)/230)
    local air=big and .65+.10*distance or cut and .20+.12*distance or .28+.14*distance
    local eta=air+(cut and melon.gap or 0)
    local px,py=anticipate(enemy,eta*(big and .985 or .96))
    if not x or (not localSpot and b.lockedThrow) then return px,py,air,1 end
    -- Blend towards the predicted impact, never add lead twice. Deliberate
    -- ground shots outside the capture radius remain at their exact location.
    local error2=(x-enemy.x)^2+(y-enemy.y)^2
    local reach=big and 38 or 26
    local k=math.min(1,math.max(0,(reach-math.sqrt(error2))/(reach-6)))
    k=k*k*(3-2*k)*(big and .94 or .80)
    return lerp(x,px,k),lerp(y,py,k),air,k
end
function Combat.melonPlan(b,enemy,localSpot)
    enemy=Combat.visibleTarget(b,enemy,localSpot and localSpot.x or b.targetX,localSpot and localSpot.y or b.targetY)
    local x,y,air,k=Combat.melonPoint(b,enemy,b.load=="giant",localSpot)
    if b.load~="slice" then return {{x=x,y=y}},air,k end
    local speed=math.sqrt(enemy.vx^2+enemy.vy^2)
    local moving=k*math.min(1,speed/22)
    local yaw=math.atan2(y-b.y,x-b.x)
    local forwardX,forwardY=math.cos(yaw),math.sin(yaw)
    local sideX,sideY=-forwardY,forwardX
    local nx,ny=enemy.vx/math.max(1,speed),enemy.vy/math.max(1,speed)
    -- Stationary and free-aim throws fan across the crosshair. On a moving
    -- target, straddle the predicted track at the three different land times.
    local function flank(sign,dt)
        local tx,ty=anticipate(enemy,dt)
        local fx=x+sign*sideX*10-forwardX*3
        local fy=y+sign*sideY*10-forwardY*3
        return {x=aimPoint(lerp(fx,tx-ny*4,moving),Combat.width),
            y=aimPoint(lerp(fy,ty+nx*4,moving),Combat.height)}
    end
    return {flank(-1,air*.72),{x=x,y=y},flank(1,air+melon.gap+melon.lastGap)},air,k
end

-- Shared by the falling fruit and the server's late descent contact check.
function Combat.melonTravel(kind,t)
    return kind=="giant" and t*t*(3-2*t) or t
end
local function toss(state,i,b,id,index,point,flight)
    state.shotId=state.shotId+1
    local a=math.atan2(point.y-b.y,point.x-b.x)
    local s={id=state.shotId,owner=i,fruit=id,index=index,born=state.time,land=state.time+flight,
        x=b.x,y=b.y,tx=point.x,ty=point.y,nx=math.cos(a),ny=math.sin(a),series=b.sliceSeries}
    table.insert(state.melons,s)
    local e=event(state,"toss",i,b.x,b.y,nil,s.nx,s.ny)
    e.fruit,e.index=id,index
    b.thrownAt,b.thrown,b.tossIndex=state.time,id,index
end
local function melonTick(state,i,b)
    local t=state.time
    local enemy=state.balls[3-i]
    if b.targetX then
        local x,y=Combat.melonPoint(b,enemy,b.load=="giant")
        b.aim=math.atan2(y-b.y,x-b.x)
    end
    if b.lowerAt and t>=b.lowerAt+.28 then b.lowerAt,b.raiseAt=nil,nil end
    local ready=Combat.wantsShot(b,t)
    if ready and b.rounds>=melon.needed and not b.sliceAt and not b.raiseAt and b.nextShot-t<=melon.wind then
        b.raiseAt=t
        b.nextShot=math.max(b.nextShot,t+melon.wind)
        event(state,"sprout",i,b.x,b.y)
    end
    if (ready or (b.raiseAt and not b.lowerAt)) and t+1e-8>=b.nextShot and not b.sliceAt then
        b.bufferUntil=nil
        local plan,flight=Combat.melonPlan(b,enemy)
        if not b.holding then Combat.melonAuto(b) end
        b.nextShot=t+Combat.plants.Melon.interval/(attackRate(b)*(b.coldRate or 1)*(b.fireRate or 1))
        if b.load=="slice" then
            b.sliceAt,b.sliceIndex,b.sliceAir=t,1,flight
            b.slicePlan,b.sliceSeries=plan,state.shotId+1
        else
            toss(state,i,b,b.load,1,plan[1],flight)
            if b.load=="giant" then b.rounds,b.lowerAt=0,t+.15 end
            prepare(b)
        end
    end
    if b.sliceAt and t+1e-8>=b.sliceAt then
        local n=b.sliceIndex
        toss(state,i,b,"slice",n,b.slicePlan[n],b.sliceAir)
        if n==3 then
            -- Count completed volleys, including misses. The next attack
            -- replaces its normal roll with exactly one giant.
            b.rounds=math.min(melon.needed,b.rounds+1)
            b.sliceAt,b.sliceIndex,b.sliceAir,b.slicePlan,b.sliceSeries=nil,nil,nil,nil,nil
            prepare(b)
        else
            b.sliceIndex,b.sliceAt=n+1,b.sliceAt+(n==1 and melon.gap or melon.lastGap)
        end
    end
end
local function fruitHit(state,s,target,direct)
    local cfg=s.wave and melon.rain[s.wave] or melon[s.fruit]
    local amount=direct and cfg.direct or cfg.splash
    local hit=event(state,"hit",3-s.owner,target.x,target.y,amount,s.nx,s.ny,s.fruit=="giant" and 1 or .55)
    hit.fruit,hit.index,hit.direct,hit.drop=s.fruit,s.index,direct,s.id
    hit.wave=s.wave
    damage(state,target,amount,-s.nx,-s.ny,hit)
    if s.fruit=="slice" then
        local previous=state.chains[s.owner]
        local linked=previous and previous.series==s.series and previous.index+1==s.index
        hit.chain=linked and previous.count+1 or 1
        hit.total=Combat.roundHP((linked and previous.total or 0)+hit.amount)
        state.chains[s.owner]={series=s.series,index=s.index,count=hit.chain,total=hit.total}
    end
end
local function separation(target,x,y)
    return (x-target.x)^2+(y-target.y)^2
end
-- Like the giant melon, the shell has a fixed destination and landing time.
-- The arc is cosmetic. Only the final ground circle resolves damage.
local function loft(state,lead)
    local i,id=lead.owner,lead.drone
    local b,enemy=state.balls[i],state.balls[3-i]
    local x,y=Combat.droneOrigin(b,id,state.time)
    local air=drones[id].air
    local tx,ty=anticipate(enemy,air)
    local a=math.atan2(ty-y,tx-x)
    local q={id=lead.id,drone=id,born=state.time,land=state.time+air,
        x=x,y=y,tx=tx,ty=ty,nx=math.cos(a),ny=math.sin(a)}
    table.insert(b.drones.drops,q)
    local e=event(state,"loft",i,x,y,nil,q.nx,q.ny)
    e.drone,e.drop=id,q.id
end

local function landDrones(state,i,b)
    local queue=b.drones.drops
    local target=state.balls[3-i]
    local j=1
    while j<=#queue do
        local q=queue[j]
        if state.time+1e-8<q.land then
            j=j+1
        else
            table.remove(queue,j)
            local cfg=drones[q.drone]
            local dist2=separation(target,q.tx,q.ty)
            local e=event(state,"landing",i,q.tx,q.ty,nil,q.nx,q.ny)
            e.drone,e.drop,e.missed=q.drone,q.id,dist2>cfg.radius^2
            e.direct=dist2<=drones.center^2
            if not e.missed then
                local amount=e.direct and cfg.direct or cfg.splash
                local hit=event(state,"hit",3-i,target.x,target.y,amount,q.nx,q.ny,e.direct and .94 or .56)
                hit.drone,hit.drop,hit.direct=q.drone,q.id,e.direct
                if q.drone=="ice" then
                    hit.element="ice"
                    chill(target,state.time,true)
                    if e.direct then seal(target,state.time) end
                elseif target.sealUntil then
                    e.iceFire,hit.iceFire=true,true
                end
                damage(state,target,amount,-q.nx,-q.ny,hit)
            end
        end
    end
end

local function juiceTick(state)
    local t=state.time
    for i,b in ipairs(state.balls) do
        if b.rain and b.hp>0 then rainTick(state,i,b) end
    end
    -- Only a missed landing can still splash. The fruit is already shattered
    -- and absent from snapshots. Resolve once or discard after six ticks.
    for j=#state.linger,1,-1 do
        local s=state.linger[j]
        local target=state.balls[3-s.owner]
        if t>s.untilTime+1e-8 then
            table.remove(state.linger,j)
        elseif separation(target,s.tx,s.ty)<=melon[s.fruit].radius^2+1e-8 then
            fruitHit(state,s,target,false)
            table.remove(state.linger,j)
        end
    end
    local j=1
    while j<=#state.melons do
        local s=state.melons[j]
        local cfg=s.wave and melon.rain[s.wave] or melon[s.fruit]
        local target=state.balls[3-s.owner]
        local landed=t+1e-8>=s.land
        local x,y=s.tx,s.ty
        if not landed and not s.wave then
            local f=(t-s.born)/(s.land-s.born)
            if f>=cfg.descent then
                local a=Combat.melonTravel(s.fruit,f)
                x,y=lerp(s.x,s.tx,a),lerp(s.y,s.ty,a)
                landed=separation(target,x,y)<=(Combat.radius+cfg.body)^2
            end
        end
        if not landed then j=j+1 else
            table.remove(state.melons,j)
            if target.mirror then Combat.touchMirror(state,s,target,x,y,0,0,cfg.radius) end
            local d=separation(target,x,y)
            local e=event(state,"splat",s.owner,x,y,nil,s.nx,s.ny)
            e.fruit,e.index,e.drop,e.wave=s.fruit,s.index,s.id,s.wave
            e.outcome=d<=cfg.core^2+1e-8 and "direct" or d<=cfg.radius^2+1e-8 and "splash" or "miss"
            if s.wave then
                local b=state.balls[s.owner]
                b.rain.landed=b.rain.landed+1
                if b.rain.wave>#melon.rain and b.rain.landed==b.rain.launched then b.rain=nil end
                table.insert(state.puddles,{id=s.id,owner=s.owner,x=x,y=y,at=t,wave=s.wave,untilTime=t+cfg.duration})
            elseif s.fruit=="giant" then
                table.insert(state.puddles,{id=s.id,owner=s.owner,x=x,y=y,at=t,untilTime=t+melon.duration})
            end
            if e.outcome~="miss" then
                fruitHit(state,s,target,e.outcome=="direct")
                if s.fruit=="slice" then e.chain=state.chains[s.owner].count end
            elseif not s.wave then
                s.untilTime=t+melon.grace
                table.insert(state.linger,s)
            end
        end
    end
    local active={}
    for k=#state.puddles,1,-1 do
        local pool=state.puddles[k]
        local i=3-pool.owner
        local victim=state.balls[i]
        if t+1e-8>=pool.untilTime then
            table.remove(state.puddles,k)
        elseif separation(victim,pool.x,pool.y)<=(pool.wave and melon.rain[pool.wave].puddle or melon.puddle)^2 then
            active[i]=true
        end
    end
    for i=1,2 do wet(state.balls[i],active[i]==true) end
end

function Combat.startAegis(state,i)
    local b,z=state.balls[i],state.balls[3-i]
    if state.result or not Combat.canAegis(b) or not z or z.hp<=0 then return false end
    -- Shed existing slows in the same tick, before a queued roll samples speed.
    if b.iceUntil then chill(b,state.time,false) end
    wet(b,false)
    if b.pace and b.pace~=1 then scaleVelocity(b,1/b.pace) b.pace=1 end
    b.butterUntil,b.snowUntil,b.frostStep,b.drillSlow=nil,nil,nil,nil
    b.coldRate=nil
    -- A direct coconut already carrying the shell to the wall survives activation.
    b.drawIn,b.pushEnd,b.smash,b.orbPush=nil,nil,nil,nil
    b.aegisUsed=true
    -- This stance belongs to the current duel. Result cleanup is its only expiry.
    b.aegis={at=state.time,angle=math.atan2(z.y-b.y,z.x-b.x),
        lost=0,bonus=0,ready=0,charges={0,0,0}}
    event(state,"aegis",i,b.x,b.y)
    return true
end

-- Sweep each moving sphere against the moving opponent. Empty sectors are safe.
local function guardTouch(state,i,dt)
    local b,z=state.balls[i],state.balls[3-i]
    local g=b.aegis
    if not g or b.hp<=0 or z.hp<=0 or b.stunUntil or b.drillHeld or z.drillHeld
        or state.time+1e-8<g.ready then return end
    local best,index,px,py
    for j=1,3 do
        if state.time+1e-8>=g.charges[j] then
            local x0,y0=Combat.aegisOffset(g,j,state.time-dt)
            local x1,y1,r=Combat.aegisOffset(g,j,state.time)
            local x,y=b.oldX+x0-z.oldX,b.oldY+y0-z.oldY
            local dx,dy=b.x+x1-z.x-x,b.y+y1-z.y-y
            local len=dx*dx+dy*dy
            local f=len>0 and math.max(0,math.min(1,-(x*dx+y*dy)/len)) or 0
            local d=(x+dx*f)^2+(y+dy*f)^2
            if d<=(Combat.radius+r)^2 and (not best or d<best) then
                best,index,px,py=d,j,x+dx*f,y+dy*f
            end
        end
    end
    if not index then return end
    local id=nut.elements[index]
    local bonus=g.bonus
    g.bonus,g.lost,g.ready,g.charges[index]=0,0,state.time+aegis.lock,state.time+aegis.rearm
    local dx,dy=z.x-b.x,z.y-b.y
    local len=math.sqrt(dx*dx+dy*dy)
    local nx,ny=1,0
    if len>1e-7 then nx,ny=dx/len,dy/len end
    local d=math.sqrt(best)
    if d<1e-7 then px,py=-nx,-ny else px,py=px/d,py/d end
    return {i=i,id=id,bonus=bonus,nx=nx,ny=ny,x=px,y=py}
end

local function guardStrike(state,h)
    if not h then return end
    local i,id=h.i,h.id
    local b,z=state.balls[i],state.balls[3-i]
    local e=event(state,"shell",3-i,z.x+h.x*Combat.radius,z.y+h.y*Combat.radius,nil,h.nx,h.ny,1)
    e.element,e.aegis,e.bonus,e.bowling=id,true,h.bonus,b.rollUntil~=nil
    damage(state,z,aegis.damage[id]+h.bonus,h.x,h.y,e)
    if id=="thunder" then
        z.stunUntil=math.max(z.stunUntil or 0,state.time+aegis.shock)
    elseif id=="ice" then
        chill(z,state.time,true,aegis.iceRate)
    elseif z.iceUntil and not z.sealUntil then
        e.thawed=true
        chill(z,state.time,false)
    end
    if not z.aegis and not z.sealUntil and not z.wallRush and not z.drawIn then
        local k=aegis.push[id]
        z.orbPush={x=h.nx*k,y=h.ny*k,at=state.time}
    end
    state.entries,state.meleeHits=state.entries+1,state.meleeHits+1
end

-- An impulse moves the body even during a shock, without altering its base speed.
local function guardPush(b,t,dt)
    local p=b.orbPush
    if not p then return end
    if b.drillHeld or b.sealUntil or b.drawIn or b.wallRush then b.orbPush=nil return end
    local u=math.max(0,1-(t-p.at)/aegis.pushTime)
    local prev=math.min(1,math.max(0,1-(t-dt-p.at)/aegis.pushTime))
    local k=prev^2-u^2
    local r=Combat.radius
    b.x=math.min(Combat.width-r,math.max(r,b.x+p.x*k))
    b.y=math.min(Combat.height-r,math.max(r,b.y+p.y*k))
    if u<=1e-7 then b.orbPush=nil end
end

function Combat.step(state,dt)
    if state.result then return end
    state.time=state.time+dt
    while state.events[1] and state.time-state.events[1].t>.32 do table.remove(state.events,1) end
    local a,b=state.balls[1],state.balls[2]
    -- Break parallel shell trajectories without changing the players' facing.
    if a.kind=="Nut" and b.kind=="Nut" and not a.rollUntil and not b.rollUntil and not a.stunUntil and not b.stunUntil and state.time-state.lastContact>=8 then
        local dx,dy=b.x-a.x,b.y-a.y
        local k=Combat.meleeSpeed/math.max(.001,math.sqrt(dx*dx+dy*dy))
        a.vx,a.vy,b.vx,b.vy=dx*k,dy*k,-dx*k,-dy*k
        state.lastContact=state.time
        event(state,"charge",0,Combat.width/2,Combat.height/2)
    end
    for i,ball in ipairs(state.balls) do
        if ball.turnReadyAt then rechargeTurn(ball,state.time) end
        if ball.bufferUntil and state.time>ball.bufferUntil+1e-8 then ball.bufferUntil=nil end
        if state.buds then Garden.status(state,ball,i,dt) end
        ball.oldX,ball.oldY=ball.x,ball.y
        if ball.orbPush then guardPush(ball,state.time,dt) end
        local moved=ball.sealUntil or (state.buds and Garden.motion(state,ball,i,dt))
        if not moved then
            local travel=(ball.sunRings and (ball.rollUntil or ball.dashEnd)) and dt*Combat.firePea.slow or dt
            ball.x,ball.y=ball.x+ball.vx*travel,ball.y+ball.vy*travel
        end
        bound(state,ball,i)
        if ball.sealUntil and state.time+1e-8>=ball.sealUntil then
            ball.sealUntil=nil
            -- The last interval was frozen too. A longer shock pauses it below.
            if state.time+1e-8>=ball.stunUntil then stopForShock(ball,dt) end
        end
        if ball.stunUntil and state.time+1e-8>=ball.stunUntil then
            ball.vx,ball.vy=ball.stunVX,ball.stunVY
            ball.stunVX,ball.stunVY,ball.stunUntil=nil,nil,nil
        end
        if ball.iceUntil and state.time+1e-8>=ball.iceUntil then chill(ball,state.time,false) end
        if ball.drones and ball.drones.flightUntil and state.time+1e-8>=ball.drones.flightUntil then
            ball.drones.flightUntil=nil
            scaleVelocity(ball,1/drones.speed)
        end
    end
    if a.aegis or b.aegis then
        -- Reserve both hits before either shock or damage can affect its mirror.
        local one,two=guardTouch(state,1,dt),guardTouch(state,2,dt)
        guardStrike(state,one)
        guardStrike(state,two)
    end
    collide(state)
    for i,ball in ipairs(state.balls) do
        bound(state,ball,i)
        if ball.kind=="Frost" then Garden.mirror(state,ball,i,dt) end
        if ball.kind=="Nut" then
            refill(ball,state.time)
            if ball.rollUntil and state.time+1e-8>=ball.rollUntil then
                local scale=Combat.meleeSpeed/nut.rollSpeed
                ball.vx,ball.vy=ball.vx*scale,ball.vy*scale
                if ball.stunVX then ball.stunVX,ball.stunVY=ball.stunVX*scale,ball.stunVY*scale end
                ball.rollUntil,ball.banked=nil,nil
            end
        end
        if ball.drillHeld then
            -- Keep the normal cooldown ticking. Space out a suspended volley
            -- instead of dumping the whole backlog the frame control returns.
            if ball.second then ball.second=ball.second+dt end
            if ball.sliceAt then ball.sliceAt=ball.sliceAt+dt end
            if ball.nextBurst then ball.nextBurst=ball.nextBurst+dt end
            if ball.nextSquad then ball.nextSquad=ball.nextSquad+dt end
        elseif ball.stunUntil then
            stopForShock(ball,dt)
        elseif ball.hp<=0 and state.balls[3-i].drillUsed then
            -- A terminal wall hit during movement cannot start another volley.
            ball.pressed,ball.bufferUntil=nil,nil
        elseif ball.kind=="Melon" then
            melonTick(state,i,ball)
        elseif ball.series then Garden.attack(state,ball,i,attackRate(ball)*(ball.coldRate or 1)*(ball.fireRate or 1))
        else
            if ball.second and state.time+1e-8>=ball.second then shoot(state,i) ball.second=nil end
            if state.time+1e-8>=ball.nextShot and Combat.wantsShot(ball,state.time) then
                shoot(state,i)
                ball.bufferUntil=nil
                ball.nextShot=state.time+Combat.plants[ball.kind].interval/(attackRate(ball)*(ball.coldRate or 1)*(ball.fireRate or 1))
                if ball.kind=="Double" then ball.second=state.time+twin.gap/attackRate(ball) end
            end
        end
    end
    -- Resolve simultaneous contacts in launch order. The first hit can
    -- therefore empower its own second pea even in a single physics tick.
    local j=1
    while j<=#state.shots do
        local s=state.shots[j]
        if advanceShot(state,s,state.balls[3-s.owner],dt) then
            if s.drone then
                local d,key=state.balls[s.owner].drones,s.drone.."Air"
                d[key]=d[key]-1
            end
            table.remove(state.shots,j)
        else
            j=j+1
        end
    end
    if state.buds then Garden.fly(state,dt) end
    if state.melons then juiceTick(state) end
    if a.drones then landDrones(state,1,a) end
    if b.drones then landDrones(state,2,b) end
    if a.hp>0 and b.hp>0 and state.time+1e-7<Combat.limit then
        checkBurst(state,1,a)
        checkBurst(state,2,b)
        checkSquad(state,1,a)
        checkSquad(state,2,b)
        -- A confirmed hit commits one free reply, after simultaneous damage.
        if state.replies then
            for _,s in ipairs(state.replies) do loft(state,s) end
            state.replies=nil
        end
    end
    if a.hp==0 and b.hp==0 then state.result="simultaneous"
    elseif a.hp==0 then state.result=2
    elseif b.hp==0 then state.result=1
    elseif state.time+1e-7>=Combat.limit then
        local diff=math.floor(10*a.hp+.5)*(b.maxHP or Combat.plants[b.kind].life)
            -math.floor(10*b.hp+.5)*(a.maxHP or Combat.plants[a.kind].life)
        state.timeout=true
        state.result=diff==0 and "draw" or (diff>0 and 1 or 2)
    end
    if state.result then
        if a.kind=="FirePea" or b.kind=="FirePea" then
            for j=#state.buds,1,-1 do
                if state.buds[j].k=="FirePea" then table.remove(state.buds,j) end
            end
            Garden.finishFire(a)
            Garden.finishFire(b)
        end
        if a.kind=="Frost" or b.kind=="Frost" then
            state.ice,state.pendingFrost={},nil
            for j=#state.buds,1,-1 do
                if state.balls[state.buds[j].owner].kind=="Frost" then table.remove(state.buds,j) end
            end
            -- Only the count survives for the local victory tableau. Never
            -- retain the image tables, positions or any extra combat actors.
            local victor=state.balls[state.result]
            if victor and victor.kind=="Frost" then
                victor.frostImages=victor.echo and 2 or victor.mirror and 1 or 0
            end
            for _,ball in ipairs(state.balls) do
                ball.mirror,ball.echo,ball.frost,ball.coldRate,ball.thawAt=nil,nil,nil,nil,nil
                ball.swapUid,ball.mirrorSeq=nil,nil
                ball.swapAt,ball.frostReady,ball.frostUsed,ball.frostStep=nil,nil,nil,nil
            end
        end
        state.serpents=nil
        state.fireTrails=nil
        state.replies=nil
        for _,ball in ipairs(state.balls) do
            ball.serpent=nil
            ball.aegis,ball.orbPush,ball.wallRush=nil,nil,nil
            ball.drill,ball.drillHeld,ball.drillSlow,ball.drawIn=nil,nil,nil,nil
            if ball.pending=="Drill" then ball.pending,ball.wind,ball.lockAim=nil,nil,nil end
            if ball.sealUntil then
                if ball.stunUntil==ball.sealUntil then
                    ball.vx,ball.vy=ball.stunVX,ball.stunVY
                    ball.stunVX,ball.stunVY,ball.stunUntil=nil,nil,nil
                end
                ball.sealUntil=nil
            end
            if ball.drones then
                if ball.drones.flightUntil then scaleVelocity(ball,1/drones.speed) end
                ball.drones=nil
            end
            if ball.kind=="Pea" then
                ball.sprouts,ball.nextSquad,ball.squadIndex,ball.squadSeeds,ball.squadId={},nil,nil,nil,nil
            end
        end
    end
    if state.result and state.melons then
        state.melons,state.puddles,state.linger,state.chains={},{},{},{}
        for _,ball in ipairs(state.balls) do
            wet(ball,false)
            if ball.kind=="Melon" then
                ball.rounds,ball.sliceAt,ball.sliceIndex,ball.slicePlan,ball.sliceSeries,ball.sliceAir=0,nil,nil,nil,nil,nil
                ball.rain=nil
                Combat.melonAuto(ball)
            end
        end
    end
end

Garden.install(Combat,event,damage)
return Combat
