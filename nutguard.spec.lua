math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local cfg=C.nut.aegis
local dt=1/60
local function close(x,y)
    assert(math.abs(x-y)<1e-5,tostring(x).." vs "..tostring(y))
end
local function match(kind)
    local s=C.new({"Nut",kind or "Pea"},{0,math.pi})
    local a,b=s.balls[1],s.balls[2]
    a.x,b.x=75,180
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    a.manual,b.manual=true,true
    return s,a,b
end
local function step(s,n)
    for i=1,n or 1 do C.step(s,dt) end
end
local function place(s,j,d)
    local a,b=s.balls[1],s.balls[2]
    local x,y= C.aegisOffset(a.aegis,j,s.time)
    local m=(d or 33)/math.sqrt(x*x+y*y)
    b.x,b.y=a.x+x*m,a.y+y*m
end
local function hit(s)
    local out
    for _,e in ipairs(s.events) do
        if e.aegis and e.t==s.time then assert(not out) out=e end
    end
    return out
end
local function shot(s,element)
    local a=s.balls[1]
    s.shotId=s.shotId+1
    s.shots[1]={x=a.x+12,y=a.y,vx=-C.shotSpeed,vy=0,owner=2,id=s.shotId,born=s.time,
        pair=element and {element=element},doubleIndex=element and 1}
    step(s)
end
do
    local s,a,b=match()
    a.orbs={}
    assert(C.canAegis(a) and not C.canAegis(b))
    assert(C.special(s,1,0) and not C.special(s,1,0))
    step(s,15)
    local _,_,_,ang=C.aegisOffset(a.aegis,1,s.time)
    b.x,b.y=a.x+29*math.cos(ang+math.pi/3),a.y+29*math.sin(ang+math.pi/3)
    step(s)
    assert(b.hp==300 and #a.orbs==0,"gap was hit")
    place(s,1,39.9)
    step(s)
    assert(not hit(s),"outside radius")
    place(s,1,38.8)
    step(s)
    assert(hit(s).element=="thunder" and not s.contact and b.stunUntil)
    local hp=b.hp
    place(s,2)
    step(s)
    assert(b.hp==hp and #a.orbs==0,"double hit or spent stock")
    step(s,43)
    place(s,1)
    step(s)
    assert(b.hp==hp,"per-orb lockout")
    place(s,3)
    step(s)
    assert(hit(s).element=="ice")
end
for j,id in ipairs(C.nut.elements) do
    local s,a,b=match()
    assert(C.special(s,1,0))
    step(s,15)
    place(s,j)
    step(s)
    local e=assert(hit(s))
    assert(e.element==id and e.amount==cfg.damage[id] and not s.contact)
    assert((b.stunUntil~=nil)==(id=="thunder"))
    assert((b.iceUntil~=nil)==(id=="ice"))
    if id=="ice" then close(b.iceRate,.6) end
    local x,y=b.x,b.y
    step(s,9)
    close(math.sqrt((b.x-x)^2+(b.y-y)^2),cfg.push[id])
    assert(not b.orbPush and #a.orbs==3 and not s.contact)
end
do
    local s,a,b=match()
    assert(C.special(s,1,0))
    a.orbs={"ice"}
    shot(s)
    close(a.hp,441)
    close(a.aegis.bonus,1.8)
    assert(#a.orbs==2 and a.blocks==1)
    step(s,12)
    place(s,2)
    step(s)
    local e=hit(s)
    close(e.amount,39.8)
    close(e.bonus,1.8)
    close(a.aegis.bonus,0)
    step(s,44)
    place(s,1)
    step(s)
    close(hit(s).bonus,0)
    for i=1,8 do shot(s) end
    close(a.aegis.bonus,16)
    step(s,36)
    place(s,3)
    step(s)
    close(hit(s).amount,42)
    assert(not C.special(s,1,0))
end
do
    local s,a,b=match("Double")
    a.vx=72
    shot(s,"ice")
    close(a.vx,54)
    assert(C.special(s,1,0))
    close(a.vx,72)
    shot(s,"ice")
    close(a.vx,72)
    a.vx=0
    step(s,480)
    a.vx=72
    assert(a.aegis and not a.iceUntil and C.deployDrones(s,2))
    b.drones.drops[1]={id=5,drone="ice",land=s.time,tx=a.x,ty=a.y,nx=-1,ny=0}
    step(s)
    assert(a.sealUntil and a.stunUntil and not a.iceUntil and not C.bowl(s,1,0))
    local x=a.x
    place(s,1)
    step(s,44)
    close(a.x,x)
    assert(b.hp==320)
    b.x=195
    step(s,17)
    assert(not a.sealUntil and not a.stunUntil)
    close(a.vx,72)
    assert(a.aegis)
    place(s,1)
    step(s)
    assert(hit(s).element=="thunder","did not resume after hard freeze")
end
do
    local s,a,b=match("Melon")
    a.vx=72
    s.puddles={{owner=2,x=a.x,y=a.y,untilTime=10}}
    step(s)
    close(a.vx,72*C.melon.rate)
    assert(C.special(s,1,0))
    step(s)
    close(a.vx,72)
    assert(not a.inJuice)
    a.vx=0
    local original=a.aegis
    step(s,418)
    assert(a.aegis==original and not a.inJuice)
    step(s,90)
    assert(a.aegis==original and not a.inJuice and not C.special(s,1,0))
    place(s,2)
    step(s)
    assert(hit(s).amount==38 and #a.orbs==3,"no post-7s damage or normal stock consumed")
end
-- A real 90-second clock, no shortcut to the final tick. Test both seats.
for seat=1,2 do
    local kinds={"Pea","Pea"}
    kinds[seat]="Nut"
    local s=C.startDuel(kinds,{0,math.pi})
    local a,b=s.balls[seat],s.balls[3-seat]
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    b.manual=true
    step(s,30)
    assert(C.special(s,seat,0))
    local active=a.aegis
    for tick=31,C.limit*60-1 do
        step(s)
        assert(not s.result and a.aegis==active and not C.canAegis(a))
    end
    assert(not C.special(s,seat,0))
    step(s)
    assert(s.timeout and s.result and not a.aegis and not C.special(s,seat,0))
    local nextDuel=C.startDuel(kinds,{0,math.pi})
    local fresh=nextDuel.balls[seat]
    assert(not fresh.aegis and not fresh.aegisUsed and C.canAegis(fresh))
    assert(C.special(nextDuel,seat,0) and fresh.aegis.bonus==0)
end
do
    local s,a,b=match()
    step(s,31)
    assert(C.special(s,1,0))
    step(s,5*60)
    shot(s)
    step(s,4*60)
    close(a.aegis.bonus,1.8)
    assert(not C.special(s,1,0))
    place(s,2)
    step(s)
    close(hit(s).amount,39.8)
    assert(a.aegis.bonus==0)
    b.x,b.y,b.orbPush=180,80,nil
    step(s,2*60)
    shot(s)
    assert(a.aegis.bonus>0)
    place(s,3)
    b.hp=1
    step(s)
    assert(s.result==1 and not a.aegis and not b.orbPush)
end
for _,early in ipairs({true,false}) do
    local s,a,b=match("Husk")
    if early then assert(C.special(s,1,0)) end
    assert(C.special(s,2,math.pi))
    if not early then
        assert(a.drillSlow and a.drawIn)
        step(s,4)
        assert(C.special(s,1,0))
    end
    assert(not a.drillSlow and not a.drawIn)
    local x=a.x
    step(s,20)
    close(a.x,x)
    step(s,38)
    assert(a.drillHeld and not C.bowl(s,1,0))
    step(s,205)
    assert(not a.drillHeld and a.hp<450 and a.aegis.bonus==16)
end
do
    local s,a,b=match("Nut")
    a.orbs,b.orbs={},{}
    b.x=99
    a.hp,b.hp=20,20
    assert(C.special(s,1,0) and C.special(s,2,0))
    step(s)
    assert(s.result=="simultaneous" and a.hp==0 and b.hp==0)
    assert(not a.aegis and not b.aegis and not a.orbPush and not b.orbPush)
end
do
    local s,a,b=match()
    a.stunUntil=1
    assert(not C.special(s,1,0))
    a.stunUntil,a.drillHeld=nil,true
    assert(not C.special(s,1,0))
    a.drillHeld,a.butterUntil=nil,2
    assert(C.special(s,1,0) and not a.butterUntil)
    assert(C.bowl(s,1,"auto"))
    close(a.vx,210)
    s.time=C.limit-.01
    step(s)
    assert(s.result and not a.aegis and not C.special(s,1,0))
end
do
    local s,a,b=match()
    b.x=a.x+34
    s.time=5
    dofile("src/GardenBot.luau")(C).act(s,1,3)
    assert(a.aegis and a.aegisUsed)
end
print("PASS full-duel Nut, both seats to timeout, re-entry, hard control recovery, real gaps, radius, independent cooldowns, knockback, stock, counter, controls, mirror KO, timeout and bot")
