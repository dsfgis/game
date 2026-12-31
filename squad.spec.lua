math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local cfg=C.peaSquad
local function near(a,b) return math.abs(a-b)<1e-5 end
local function step(s,n)
    for _=1,n do C.step(s,1/60) end
end
local function setup()
    local s=C.new({"Pea","Double"},{math.pi,0})
    local a,b=s.balls[1],s.balls[2]
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    b.x,b.y,b.nextShot=153,74,math.huge
    a.manual=true
    return s,a,b
end
local function tap(s)
    assert(C.fireControl(s,1,"down") and C.fireControl(s,1,"up"))
    step(s,1)
end
assert(C.plants.Pea.price==75 and C.plants.Pea.damage==12 and C.plants.Pea.interval==.8)
assert(cfg.damage==8 and cfg.waveDamage==12 and cfg.finishDamage==64 and cfg.count==9 and not cfg.cooldown)
assert(C.peaBurst.damage==8 and C.peaBurst.shots==10 and C.peaBurst.hits==5)
assert(C.peaRadius()==3.6 and C.peaRadius(1)==2.6 and C.peaRadius(5)==3.6 and C.peaRadius(9)==7.8)
local s,a,b=setup()
-- Miss ten manual shots without creating a single targetable companion.
for n=1,10 do
    if n<=4 then assert(not C.special(s,1,0) and not a.squadUsed,"not enough seeds") end
    a.x,a.y=18+9*n,15+11*n
    step(s,47)
    tap(s)
    assert(#a.sprouts==math.min(n,4) and #s.balls==2)
    for i,p in ipairs(a.sprouts) do
        local id=n-#a.sprouts+i
        assert(p.id==id and p.x==18+9*id and p.y==15+11*id)
    end
end
assert(a.burstIndex==1 and a.fired==0 and a.hits==0 and a.cycle==1)
-- Let the original automatic burst finish, then use the four unspent sprouts.
-- Send its shots vertically along the empty side of the court.
a.aim=math.pi/2
step(s,225)
assert(not a.nextBurst and s.shotId==15 and #a.sprouts==4 and b.hp==320)
local start=s.time
local shots,hitCount,damage={},0,0
local last=s.eventId
a.x,a.y,a.aim=34,74,0
assert(C.special(s,1,0) and not C.special(s,1,0) and not C.summon(s,2) and not C.canSquad(b))
assert(#a.squadSeeds==4 and #a.sprouts==0 and a.squadUsed)
for frame=1,120 do
    step(s,1)
    for _,e in ipairs(s.events) do
        if e.id>last then
            last=e.id
            if e.kind=="fire" then
                local i=e.squad
                assert(not e.burst and i==#shots+1 and e.volleyId==16 and near(e.t-start,({.4,.5,.6,.7,.9,1,1.1,1.2,1.45})[i]))
                local x,y,r=a.x,a.y,C.muzzle
                local slot=({1,2,3,4,4,3,2,1})[i]
                if slot then x,y,r=18+9*(6+slot),15+11*(6+slot),cfg.smallMuzzle end
                assert(near(e.x-x,e.nx*r) and near(e.y-y,e.ny*r),"incorrect firing origin")
                assert(near((b.x-x)*e.ny,(b.y-y)*e.nx),"stationary target")
                shots[i]=e
            elseif e.kind=="hit" then
                assert(e.volleyId==16 and e.amount==(e.squad==9 and 64 or e.squad>4 and 12 or 8))
                hitCount,damage=hitCount+1,damage+e.amount
            end
        end
    end
end
assert(#shots==9 and hitCount==9 and damage==144 and b.hp==176 and #a.sprouts==0)
assert(a.fired==0 and a.hits==0 and not a.nextBurst and not a.nextSquad and a.cycle==1 and #s.shots==0)
tap(s)
assert(a.fired==1 and #a.sprouts==0 and s.shotId==25)
for i=1,4 do step(s,47) tap(s) end
step(s,130)
assert(a.cycle==2 and s.shotId==34 and #a.sprouts==0 and a.squadUsed and not C.special(s,1,0))
while s.time<80 do step(s,60) assert(not C.special(s,1,0)) end
assert(not s.result and a.squadUsed and #a.sprouts==0)
for i=1,4 do a.sprouts[i]={id=i,x=55,y=74} end
assert(not C.special(s,1,0) and not C.summon(s,1) and not C.canSquad(a))
print("PASS fixed positions, 1-2-3-4 then 4-3-2-1, 4x8+4x12+64, no recast after 80s, passive recharges")

for _,opening in ipairs({false,{103,91}}) do
    s=C.startDuel({"Pea","Pea"},{0,math.pi},opening)
    for i,pea in ipairs(s.balls) do
        assert(not pea.squadUsed and #pea.sprouts==0 and not C.special(s,i,0))
        for k=1,4 do pea.sprouts[k]={id=k,x=50,y=60+k*5} end
        for _,status in ipairs({"stunUntil","butterUntil"}) do
            pea[status]=1
            assert(not C.special(s,i,0) and not C.canSquad(pea) and not pea.squadUsed)
            pea[status]=nil
        end
        assert(C.special(s,i,0) and pea.squadUsed and not C.special(s,i,0))
    end
    assert(s.balls[1].nextSquad and s.balls[2].nextSquad)
end
print("PASS independent seats, failed inputs cost nothing, fresh use in both full and carried-HP duels")

s,a,b=setup()
for i=1,4 do a.sprouts[i]={id=i,x=205,y=64+i*4} end
s.shotId,b.vy=4,52
assert(C.special(s,1,0))
step(s,24)
local p=s.shots[1]
assert(p.squad==1 and p.vx<0 and p.vy>0,"shoot from behind, lead moving target")
local dx,dy=p.vx,p.vy
b.vy=-52
step(s,6)
assert(s.shots[2].vy<dy and p.vx==dx and p.vy==dy)
b.x,b.y,b.vy=45,144,0
-- Pause later launches while the two existing shots pass through the rail.
a.stunUntil=s.time+2
step(s,86)
assert(not p.turns and b.hp==320 and #s.shots==0,"small peas may not reflect")
print("PASS opposite side, moving target, independent release, no homing, no small ricochets")

s,a,b=setup()
for i=1,4 do a.sprouts[i]={id=i,x=153,y=74} end
assert(C.special(s,1,0))
step(s,24)
assert(#s.shots==1 and b.hp==320)
step(s,1)
assert(b.hp==312 and #s.shots==0,"point blank helper hit")
a.stunUntil=s.time+.35
local pending=a.nextSquad
step(s,20)
assert(a.squadIndex==2 and near(a.nextSquad-pending,20/60))
step(s,6)
assert(a.squadIndex==3)
b.hp=0
step(s,1)
assert(s.result==1 and #a.sprouts==0 and not a.nextSquad and not a.squadSeeds and not C.special(s,1,0))
print("PASS close release, stun pauses outstanding shots, result during summon clears the formation")

s,a,b=setup()
for i=1,4 do a.sprouts[i]={id=i,x=30+i*15,y=74} end
s.shotId,a.aim,a.y,a.hits,a.fired=4,0,74,5,8
step(s,1)
assert(a.burstIndex==2 and a.volleyId==5)
local oldNext,oldBurst=a.nextShot,a.nextBurst
assert(C.special(s,1,0) and oldNext==a.nextShot and oldBurst==a.nextBurst)
local ids,counts,totals,lastEvent={},{},{},0
local feedback=dofile("src/ImpactFeedback.luau")
local scene={seat=1}
for frame=1,120 do
    step(s,1)
    for _,e in ipairs(s.events) do
        if e.id>lastEvent then
            lastEvent=e.id
            local tag=e.squad and "squad" or "burst"
            if e.kind=="fire" then
                assert((not e.squad)~=(not e.burst))
                ids[tag]=ids[tag] or e.shotId
                assert(e.volleyId==ids[tag])
            elseif e.kind=="hit" then
                assert(e.volleyId==ids[tag])
                counts[tag]=(counts[tag] or 0)+1
                assert(feedback.reward(scene,e,s.time)==counts[tag])
                totals[tag]=(totals[tag] or 0)+e.amount
            end
        end
    end
end
assert(ids.squad~=ids.burst and counts.squad==9 and counts.burst==5)
assert(totals.squad==144 and totals.burst==40 and b.hp==136 and a.hits==0 and a.fired==0)
assert(scene.reward.text=="9 连击" and scene.reward.accent and scene.reward.perfect and scene.reward.squad==9)
local u={kind="Double"}
feedback.hit(u,{kind="hit",squad=9,nx=1,ny=0},1,5,true)
assert(near(u.press.release,1.06) and feedback.sample(u,1)==feedback.sample(u,1.059))
assert(feedback.sample(u,1.09)<u.press.power)
print("PASS overlapping volleys keep independent deadlines, IDs, combo counts and 144 + 40 damage")

s,a,b=setup()
for i=1,4 do a.sprouts[i]={id=i,x=40+i*12,y=74} end
a.x,a.y,a.fired,a.hits,a.nextShot=10,30,7,2,.05
assert(C.special(s,1,0))
step(s,2) tap(s)
assert(#a.squadSeeds==4 and #a.sprouts==0 and a.fired==8 and a.hits==2 and near(a.nextShot,.85))
step(s,84)
local gold=s.shots[#s.shots]
assert(gold.squad==9 and not gold.burst and gold.vx<0 and #a.sprouts==0)
step(s,150)
assert(#gold.turns==3 and near(gold.turns[1].x,cfg.goldRadius))
step(s,55)
assert(#s.shots==0 and b.hp==240 and a.hits==2 and not a.nextBurst)
print("PASS normal fire uninterrupted, no charge theft, no leftover sprouts, gold pea alone reflects three times")
