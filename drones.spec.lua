math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local Bot=dofile("src/GardenBot.luau")(C)
local function duel(kind)
    local s=C.new({"Double",kind or "Pea"},{0,math.pi})
    local a,b=table.unpack(s.balls)
    a.x,a.y,a.manual,a.vx,a.vy=37,80,true,0,0
    b.x,b.y,b.manual,b.vx,b.vy=155,80,true,0,0
    return s,a,b
end
local function step(s,n)
    for _=1,n do C.step(s,1/60) end
end
local function near(a,b) assert(math.abs(a-b)<1e-5,tostring(a).." differs from "..tostring(b)) end
local function event(s,k,id)
    for i=#s.events,1,-1 do
        local e=s.events[i]
        if e.kind==k and (not id or e.drone==id) then return e end
    end
end
local s,a,b=duel()
assert(not C.useDrone(s,1,"ice") and not C.deployDrones(s,2))
a.stunUntil=2
assert(not C.special(s,1,0))
a.stunUntil=nil
assert(C.special(s,1,0) and not C.special(s,1,0))
assert(a.drones.ice==2 and a.drones.blast==2 and a.drones.flight==2 and not b.drones)
a.butterUntil=1
assert(not C.useDrone(s,1,"ice"))
a.butterUntil=nil
for _,k in ipairs({"other","started","drops","flightUntil",1,{},false}) do assert(not C.useDrone(s,1,k)) end
assert(not C.useDrone(s,2,"flight") and not C.useDrone(s,3,"flight"))
assert(#s.shots==0 and s.eventId==1)
print("PASS only a live Double can deploy once, server rejects invalid seats, controls and ammo types")

-- Both players can spend all three kinds at once. Their next-use clocks
-- start at acceptance and are never advanced by a denied click or a hit.
for _,seat in ipairs({1,2}) do
    s,a,b=duel("Double")
    local player,other=s.balls[seat],s.balls[3-seat]
    step(s,19)
    assert(C.special(s,seat,0) and C.special(s,3-seat,0))
    local fired=s.time
    for _,id in ipairs({"flight","ice","blast"}) do
        assert(C.useDrone(s,seat,id) and C.canDrone(other,id,s.time))
        assert(not C.useDrone(s,seat,id) and player.drones[id]==1)
    end
    step(s,180)
    assert(not player.drones.flightUntil and not C.canDrone(player,"flight",s.time))
    for n,id in ipairs({"ice","blast","flight"}) do
        local expected=fired+3+n
        step(s,59)
        local shots,events=s.shotId,s.eventId
        near(player.drones.readyAt[id],expected)
        assert(not C.useDrone(s,seat,id) and player.drones[id]==1)
        assert(s.shotId==shots and s.eventId==events)
        step(s,1)
        near(s.time,expected)
        assert(C.useDrone(s,seat,id) and player.drones[id]==0)
    end
    step(s,361)
    for _,id in ipairs({"flight","ice","blast"}) do assert(not C.useDrone(s,seat,id)) end
end
print("PASS independent 4/5/6 s cooldowns, exact ready frame, no shared lock, both seats, no refills")

for _,id in ipairs({"ice","blast"}) do
    for _,off in ipairs({0,11,15,19,22,25,28}) do
        s,a,b=duel()
        local cfg=C.droneSkill[id]
        local hp=b.hp
        a.aim=math.pi
        assert(C.special(s,1,0) and C.useDrone(s,1,id) and not C.useDrone(s,1,id))
        assert(a.aim==math.pi and #s.shots==1 and s.shots[1].vx>0)
        assert(s.shots[1].element==(id=="ice" and "ice" or "blue"))
        assert(a.drones[id]==1 and not a.pendingPair and not a.lastElement and a.nextShot==1.05)
        for _=1,60 do if #a.drones.drops==0 then step(s,1) end end
        local q=assert(a.drones.drops[1])
        assert(q.id==s.shotId and q.drone==id and #s.shots==0)
        near(q.tx,b.x) near(q.ty,b.y) near(q.land-q.born,cfg.air)
        local x,y=C.droneOrigin(a,id,s.time)
        near(q.x,x) near(q.y,y)
        near(b.hp,hp-cfg.lead)
        assert((b.iceUntil~=nil)==(id=="ice") and not b.sealUntil)
        local old=b.iceUntil
        b.x=b.x+off
        step(s,math.ceil(cfg.air*60)-1)
        assert(#a.drones.drops==1 and b.hp==hp-cfg.lead and q.tx==155)
        step(s,1)
        local land=assert(event(s,"landing",id))
        assert(land.drop==q.id and land.missed==(off>cfg.radius) and #a.drones.drops==0)
        local amount=off<=11 and cfg.direct or off<=cfg.radius and cfg.splash or 0
        assert((b.sealUntil~=nil)==(id=="ice" and off<=11))
        if amount>0 then
            local hit=assert(event(s,"hit",id))
            assert(hit.drop==q.id and hit.direct==(off<=11) and hit.amount==amount)
            if old then assert(b.iceUntil>old) end
        end
        step(s,50)
        near(b.hp,hp-cfg.lead-amount)
    end
end
print("PASS trigger, distinct sky origins, fixed target, no midair damage, direct/splash/miss boundaries, one impact")

local function drop(s,owner,id,offset)
    local launcher,victim=s.balls[owner],s.balls[3-owner]
    s.shotId=s.shotId+1
    table.insert(launcher.drones.drops,{drone=id,id=s.shotId,land=s.time+1/60,
        nx=1,ny=0,tx=victim.x+(offset or 0),ty=victim.y})
    step(s,1)
end
local function pairHit(s,element)
    local v=s.balls[2]
    s.shotId=s.shotId+1
    table.insert(s.shots,{id=s.shotId,owner=1,pair={element=element},doubleIndex=1,
        x=v.x,y=v.y,vx=200,vy=0})
    step(s,1)
    return assert(event(s,"hit"))
end
s,a,b=duel("Double")
assert(C.special(s,1,0) and C.special(s,2,0))
b.vx,b.vy=-40,12
drop(s,1,"ice")
local x,y,ends,hp,clock=b.x,b.y,b.sealUntil,b.hp,b.nextShot
near(ends,s.time+1)
assert(not C.turn(s,2,"reverse") and not C.useDrone(s,2,"flight") and b.drones.flight==2)
assert(not C.fireControl(s,2,"down") and C.fireControl(s,2,"up"))
for _,element in ipairs({"blue","flame"}) do
    local hit=pairHit(s,element)
    assert(hit.iceFire and not hit.thawed and b.iceUntil and b.sealUntil==ends)
end
drop(s,1,"blast")
assert(event(s,"hit").iceFire and event(s,"landing").iceFire and b.hp<hp-36)
-- Pinned positions are immune to separation even at full speed.
a.x,a.y,a.vx=x-2*C.radius,y,52
step(s,1)
assert(a.vx<0 and b.x==x and b.y==y)
step(s,55)
near(s.time,ends-1/60)
assert(b.sealUntil==ends and b.x==x and b.y==y and b.vx==0 and b.vy==0)
step(s,1)
near(s.time,ends)
near(b.nextShot,clock+1)
assert(not b.stunUntil and not b.sealUntil and b.iceUntil and b.x==x and b.y==y)
near(b.vx,-30) near(b.vy,9)
assert(C.useDrone(s,2,"flight"))
assert(pairHit(s,"blue").thawed and not b.iceUntil)
near(b.vx,-54) near(b.vy,16.2)
print("PASS 60 frozen ticks, unbreakable by fire, blue or heavy shells, collision pin, aim/shot lock and exact clock recovery")

s,a,b=duel()
assert(C.special(s,1,0))
pairHit(s,"ice")
assert(not b.sealUntil and b.iceUntil)
b.vx=25
drop(s,1,"ice")
step(s,24)
drop(s,1,"ice")
near(b.sealUntil,s.time+1)
b.manual,b.nextShot=nil,s.time
step(s,59)
assert(b.sealUntil and #s.shots==0)
step(s,1)
assert(not b.sealUntil and b.vx==25 and #s.shots==1)
drop(s,1,"ice")
b.hp=0
step(s,1)
assert(s.result and not b.sealUntil and not b.stunUntil)
s,a,b=duel("Nut")
assert(C.special(s,1,0))
drop(s,1,"ice")
assert(not C.bowl(s,2,0) and not C.special(s,2,0))
s,a,b=duel("Melon")
assert(C.special(s,1,0))
drop(s,1,"ice")
assert(not C.melonAim(s,2,30,30,true) and not b.targetX)
for _,kind in ipairs({"Torch","Boxer","Puff"}) do
    s,a,b=duel(kind)
    b.vx=40
    assert(C.canTurn(b,s.time) and C.special(s,1,0))
    drop(s,1,"ice")
    assert(not C.turn(s,2,"reverse") and b.turnCharges==2)
    step(s,60)
    assert(C.turn(s,2,"reverse") and b.turnCharges==1)
end
s,a,b=duel("Double")
assert(C.special(s,2,0))
a.vx=52
a.stunUntil=1.6
step(s,1)
drop(s,2,"ice")
step(s,60)
assert(not a.sealUntil and a.stunUntil==1.6 and a.vx==0)
step(s,34)
assert(not a.stunUntil and a.vx==39)
print("PASS ordinary ice stays soft, consecutive direct hits refresh only, auto-fire resumes, KO clears, bowling and ground input blocked")

s,a,b=duel()
C.special(s,1,0)
assert(C.useDrone(s,1,"ice"))
b.y=128
step(s,70)
assert(b.hp==300 and a.drones.ice==1 and a.drones.iceAir==0 and #a.drones.drops==0)
assert(not C.useDrone(s,1,"ice"))
step(s,170)
assert(C.useDrone(s,1,"ice") and C.useDrone(s,1,"blast"))
step(s,40)
assert(#a.drones.drops==2 and not b.iceUntil and event(s,"hit","blast").thawed)
assert(not C.useDrone(s,1,"blast"))
step(s,260)
assert(not C.useDrone(s,1,"ice") and C.useDrone(s,1,"blast"))
step(s,120)
assert(not C.useDrone(s,1,"blast") and not C.special(s,1,0))
assert(b.hp==300-28-56*2 and #a.drones.drops==0)
print("PASS missed triggers spend one use without follow-up, simultaneous triggers, blue thaw, two of each type")

s,a,b=duel()
a.manual,a.nextShot=false,0
step(s,1)
local pair,nextShot,second=a.pendingPair,a.nextShot,a.second
assert(pair and second)
C.special(s,1,0)
assert(C.useDrone(s,1,"blast"))
assert(a.pendingPair==pair and a.second==second and a.nextShot==nextShot)
step(s,8)
assert(s.shots[1].pair==pair and s.shots[3].pair==pair and s.shots[3].doubleIndex==2 and not s.shots[2].pair)
print("PASS casting between ordinary peas preserves pair, element, aim and both attack clocks")

s,a,b=duel("Double")
assert(C.special(s,1,0) and C.special(s,2,0))
a.vx=52
assert(C.useDrone(s,1,"flight") and not C.useDrone(s,1,"flight"))
near(a.vx,70.2)
assert(C.useDrone(s,2,"ice"))
step(s,28)
assert(a.iceUntil and a.hp==312.5 and not b.iceUntil)
near(a.vx,52*1.35*.75)
step(s,151)
near(math.abs(a.vx),52*1.35*.75)
step(s,1)
near(math.abs(a.vx),52*.75)
assert(not C.useDrone(s,1,"flight") and not a.drones.flightUntil)
step(s,180)
assert(C.useDrone(s,1,"flight"))
step(s,1)
a.stunUntil=s.time+4
step(s,180)
near(math.abs(a.stunVX),52)
near(a.vx,0)
step(s,61)
near(math.abs(a.vx),52)
assert(not C.useDrone(s,1,"flight") and not a.drones.flightUntil)
print("PASS immediate +35% speed, 25% damage reduction, no stacking, expiry through chill, stun and wall bounces")

s,a,b=duel()
C.special(s,1,0)
b.vy=52
b.y=148
assert(C.useDrone(s,1,"blast"))
step(s,120)
assert(b.hp==244,"moving target prediction near a wall")
s,a,b=duel()
C.special(s,1,0)
C.useDrone(s,1,"blast")
step(s,35)
assert(#a.drones.drops==1)
b.hp=0
step(s,1)
assert(s.result==1 and not a.drones and not C.special(s,1,0) and not C.useDrone(s,1,"flight"))
s=C.startDuel({"Pea","Double"},{0,math.pi},{200,170})
assert(C.special(s,2,0) and s.balls[2].drones.blast==2)
print("PASS tracking a bank, cancelling on KO, new match and second seat")

s,a,b=duel()
for _=1,900 do Bot.act(s,1,4) step(s,1) end
assert(a.drones and a.drones.blast==0 and a.drones.ice==0 and a.drones.flight<2)
print("PASS practice opponent can deploy, choose and exhaust attacks")
