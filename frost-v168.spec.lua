math.atan2=math.atan2 or math.atan
math.randomseed(161)
local C=dofile("src/Combat.luau")
local dt=1/60
local function stand(enemy)
    local s=C.startDuel({"Frost",enemy or "Pea"},{0,math.pi})
    local a,b=s.balls[1],s.balls[2]
    a.x,a.y,b.x,b.y=51,80,174,80
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    a.nextShot,b.nextShot=math.huge,math.huge
    return s,a,b
end
local function step(s,frames)
    for i=1,frames do C.step(s,dt) end
end
local function close(a,b) assert(math.abs(a-b)<.00001,tostring(a).." expected "..b) end
local function land(s,pair,ghost)
    local z=s.balls[2]
    s.buds[#s.buds+1]={owner=1,k="Frost",born=s.time,x=z.x-5,y=z.y,nx=1,ny=0,
        speed=195,image=ghost,id=s.eventId+1,volley=pair}
    C.step(s,dt)
end
local function send(s,pair,ghost)
    local z=s.balls[2]
    s.buds[#s.buds+1]={owner=1,k="Spike",born=s.time,x=z.x-5,y=z.y,nx=1,ny=0,
        speed=195,image=ghost,id=s.eventId+1,volley=pair}
end
assert(C.battleHP(C.plants.Frost.life)==728 and C.plants.Frost.interval==.8)
assert(C.frost.extra==1.8 and C.frost.fraction==.5 and C.frost.grace==2.5)
for _,first in ipairs({false,true}) do
    local s,a,b=stand()
    b.nextShot=17
    assert(not C.canFrost(a) and not C.swap(s,1))
    for j=0,7 do
        local n=math.min(6,j)
        local hp,rate,due=b.hp,b.coldRate or 1,b.nextShot
        local pair={}
        send(s,pair,first)
        send(s,pair,not first)
        send(s,pair,true)
        step(s,1)
        close(hp-b.hp,6)
        local at=s.time
        step(s,17)
        close(hp-b.hp,6)
        assert(not pair.level and #s.pendingFrost==3)
        b.x,b.y=124,67
        step(s,1)
        close(s.time-at,.3)
        close(hp-b.hp,6+n*3.6)
        assert(not s.pendingFrost and pair.level==n)
        close((b.nextShot-s.time)*(b.coldRate or 1),(due-s.time)*rate)
        assert(b.frost==n and (C.canFrost(a) or false)==(j>=6))
        local e=s.events[#s.events]
        assert(e.frost==n and e.x==124 and e.y==67 and (n==0 and e.fx=="ColdMark" or e.fx=="Chill"))
        close(e.t-at,.3)
    end
    close(b.pace,.88) close(b.coldRate,.94)
    close(b.thawAt-s.time,2.5)
    step(s,149)
    assert(b.frost==6)
    step(s,1)
    assert(b.frost==5)
    step(s,240)
    assert(not b.frost and not b.coldRate and C.canFrost(a))
    assert(C.special(s,1,0) and a.mirror.free and not C.special(s,1,0))
end
print("PASS 4+1+1 immediate, one stack per volley, 18 ticks to 10.8+5.4+5.4, tracking, decay after 2.5 seconds")
local s,a,b=stand()
land(s,{},true)
close(b.hp,839)
step(s,18)
local late={}
land(s,late,true)
land(s,{},false)
land(s,late,false)
close(b.hp,830)
step(s,16)
close(b.hp,829.1)
step(s,1)
close(b.hp,825.5)
step(s,1)
assert(b.hp==823.7 and b.frost==2)
for j=1,4 do land(s,{},true) step(s,18) end
assert(C.canFrost(a))
b.hp=6.4
land(s,{},true)
assert(b.hp==5.4 and not s.result)
step(s,18)
assert(s.result==1 and not s.pendingFrost)
s,a,b=stand()
b.hp=3
land(s,{},true)
land(s,{},false)
assert(s.result==1 and not s.pendingFrost)
print("PASS interleaved delays, mirror-only unlock and kill, purge on lethal direct hits")
s,a,b=stand()
a.nextShot,a.series,a.aim=0,3,math.pi/2
step(s,8)
assert(a.pending=="Spike" and not a.mirror)
step(s,1)
a.nextShot=math.huge
local g=a.mirror
local d=math.sqrt((a.x-g.x)^2+(a.y-g.y)^2)
assert(g and not g.free and not g.ax and d>=36-.001 and d<=58+.001)
assert(s.ice.a and s.ice.a2 and #s.buds==2 and s.buds[1].volley==s.buds[2].volley)
close(g.ends-s.time,1.6)
step(s,95)
assert(a.mirror==g and not b.frost and b.hp==840)
step(s,1)
assert(not a.mirror and not C.swap(s,1))
a.x,a.y,a.vx=30,90,50
step(s,57)
assert(not a.mirror)
print("PASS miss still spawns, independent motion, expiry at 1.6 seconds, crossing ice cannot summon")
s,a,b=stand()
a.nextShot,a.series=0,3
step(s,9)
g=a.mirror
for _,field in ipairs({"stunUntil","sealUntil","drillHeld","drawIn","wallRush"}) do
    a[field]=1 assert(not C.swap(s,1)) a[field]=nil
end
local x,y=g.x,g.y
local due=a.nextShot
assert(C.swap(s,1) and not C.swap(s,1))
close(a.x,x) close(a.y,y) close(a.swapAt-s.time,4.8) close(a.nextShot,due)
a.frostReady=true
local ends=g.ends
assert(C.special(s,1,0) and a.echo==g and g.ends==ends and a.mirror.free and not C.special(s,1,0))
g=a.mirror
close(a.swapAt-s.time,3.8)
step(s,227)
assert(not C.swap(s,1) and a.mirror==g and g.free)
step(s,1)
g.x,g.y=88,32
assert(C.swap(s,1))
close(a.swapAt-s.time,3.8)
a.nextShot=math.huge
step(s,380)
assert(a.mirror==g and a.frostUsed and not a.echo)
print("PASS swap gating, active cooldown conversion, independent permanent and temporary lifetimes")
for _,far in ipairs({"mirror","echo"}) do
    s,a,b=stand()
    a.frostReady=true
    assert(C.special(s,1,0))
    a.nextShot,a.series=0,3
    step(s,9)
    a.nextShot=math.huge
    assert(#s.buds==3 and a.mirror.free and a.echo.ends and not a.echo.free)
    assert(s.ice.a and s.ice.a2 and s.ice.a3)
    assert(s.buds[2].id~=s.buds[3].id and s.buds[1].volley==s.buds[3].volley)
    local other=far=="mirror" and a.echo or a.mirror
    local target=a[far]
    other.x,other.y=94,80
    target.x,target.y=174,80
    assert(C.swapTarget(a,s.time)==target and not C.canSwap(a,s.time,b))
    target.x,target.y=89,137
    assert(C.swapTarget(a,s.time)==target and C.swap(s,1))
    close(a.x,89) close(a.y,137) close(other.x,94) close(other.y,80)
    close(target.x,51) close(target.y,80)
    close(a.swapAt-s.time,3.8)
    local permanent=a.mirror
    step(s,96)
    assert(a.mirror==permanent and not a.echo)
end
print("PASS three trajectories, farthest by XY in either slot, no redirect on blocked, cooldown and expiry")
s,a,b=stand("Pea")
a.frostReady=true
assert(C.special(s,1,0))
g=a.mirror
g.x,g.y=112,51
b.x,b.y,b.aim=150,51,math.pi
assert(C.visibleTarget(b,a)==g and C.visibleTarget(b,a,51,80)==a)
local hp=a.hp
s.shots[1]={owner=2,id=301,x=g.x+9,y=g.y,born=s.time,vx=-200,vy=0}
step(s,1)
assert(a.hp==hp and g.hitAt and #s.shots==1)
s,a,b=stand("Nut")
assert(C.special(s,2,0))
for i=1,7 do land(s,{},false) step(s,18) end
step(s,1)
assert(b.frost==6 and not b.coldRate and (b.pace or 1)==1)
print("PASS visible lock-on, harmless decoy crossing, Nut soft control immunity")
local bot=dofile("src/GardenBot.luau")(C)
for level=1,5 do
    local duel,owner,foe=stand("Pea")
    owner.frostReady=true
    assert(C.special(duel,1,0))
    foe.aim=math.pi/2
    owner.mirror.x,owner.mirror.y,owner.mirror.vx,owner.mirror.vy=174,124,0,0
    bot.act(duel,2,level)
    assert(math.abs(foe.aim-math.pi/2)<.28,"bot bypassed visible decoy")
    if level>=2 then
        C.touchMirror(duel,{owner=2},owner,174,124,0,0,1)
        foe.think=0
        bot.act(duel,2,level)
        assert(math.cos(foe.aim)<-.95,"bot ignored false impact")
    end
end
print("PASS all five bot levels can be fooled and trained bots react to an empty hit")
for _,id in ipairs(C.order) do
    local duel=C.startDuel({"Frost",id},{.66,3.885})
    local real=duel.balls[1]
    local awake,swaps=false,0
    for j=1,5401 do
        bot.act(duel,1,4) bot.act(duel,2,4)
        C.step(duel,dt)
        if real.frostUsed then awake=true end
        if real.swapped==duel.time-dt then swaps=swaps+1 end
        for _,unit in ipairs(duel.balls) do
            local g1=unit.mirror
            if g1 and not g1.hidden then
                assert(g1.x>=C.radius and g1.x<=C.width-C.radius and g1.y>=C.radius and g1.y<=C.height-C.radius)
            end
            assert((unit.frost or 0)<=6)
        end
        if duel.result then break end
    end
    assert(duel.result and not real.mirror and not real.echo and not duel.pendingFrost)
    print("PASS matchup",id,duel.result,math.floor(duel.time*10+.5)/10,awake,swaps)
end
