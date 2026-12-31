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
        speed=230,image=ghost,id=s.eventId+1,volley=pair}
end
assert(C.battleHP(C.plants.Frost.life)==714 and C.plants.Frost.interval==.8)
assert(C.frost.mirror==1.3 and C.plants.Frost.info:find("1.3",1,true))
assert(C.frost.base==4.4 and C.plants.Frost.damage==4.4 and C.frost.copyBase==1.1)
assert(C.frost.spike==4.8 and C.frost.copySpike==1.2)
assert(C.frost.extra==1.6 and C.frost.fraction==.5 and C.frost.grace==2 and C.frost.decay==.6)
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
        close(hp-b.hp,7.2)
        local at=s.time
        step(s,17)
        close(hp-b.hp,7.2)
        assert(not pair.level and #s.pendingFrost==3)
        b.x,b.y=124,67
        step(s,1)
        close(s.time-at,.3)
        close(hp-b.hp,7.2+n*3.2)
        assert(not s.pendingFrost and pair.level==n)
        close((b.nextShot-s.time)*(b.coldRate or 1),(due-s.time)*rate)
        assert(b.frost==n and (C.canFrost(a) or false)==(j>=6))
        local e=s.events[#s.events]
        assert(e.frost==n and e.x==124 and e.y==67 and (n==0 and e.fx=="ColdMark" or e.fx=="Chill"))
        close(e.t-at,.3)
    end
    close(b.pace,.88) close(b.coldRate,.94)
    close(b.thawAt-s.time,2)
    step(s,119)
    for n=6,1,-1 do
        assert(b.frost==n)
        step(s,1)
        if n>1 then
            assert(b.frost==n-1)
            close(b.coldRate,1-.01*(n-1))
            step(s,35)
        end
    end
    assert(not b.frost and not b.coldRate and C.canFrost(a))
    assert(C.special(s,1,0) and a.mirror.free and not C.special(s,1,0))
end
print("PASS spike 4.8+1.2+1.2, one stack per volley, 18 ticks to 9.6+4.8+4.8, 120/36 tick decay")
local s,a,b=stand()
land(s,{},true)
close(b.hp,838.9)
step(s,18)
local late={}
land(s,late,true)
land(s,{},false)
land(s,late,false)
close(b.hp,829)
step(s,16)
close(b.hp,828.2)
step(s,1)
close(b.hp,825)
step(s,1)
assert(b.hp==823.4 and b.frost==2)
for j=1,4 do land(s,{},true) step(s,18) end
assert(C.canFrost(a))
b.hp=5.9
land(s,{},true)
assert(b.hp==4.8 and not s.result)
step(s,18)
assert(s.result==1 and not s.pendingFrost)
s,a,b=stand()
b.hp=3
land(s,{},true)
land(s,{},false)
assert(s.result==1 and not s.pendingFrost)
print("PASS interleaved delays, mirror-only unlock and kill, purge on lethal direct hits")
-- Test actual launch, flight and collision against a decoy and a real target.
local function spike(s,a,angle)
    a.nextShot,a.series,a.aim=0,3,angle or 0
    step(s,8)
    assert(a.pending=="Spike")
    step(s,1)
    a.nextShot=math.huge
    assert(s.ice.a and s.buds[1].k=="Spike")
end
s,a,b=stand("Frost")
b.frostReady=true
assert(C.special(s,2,0))
b.mirror.x,b.mirror.y,b.mirror.vx,b.mirror.vy=51,111,50,0
spike(s,a,math.pi/2)
assert(not a.mirror and #s.buds==1 and not s.ice.a2)
step(s,26)
assert(b.mirror.hitAt and not a.mirrorSeq and not a.mirror and not b.frost)
assert(#s.buds==0 and s.ice.a and b.hp==714 and not C.swap(s,1))
a.x,a.y,a.vx=30,90,50
step(s,57)
assert(not a.mirrorSeq and not a.mirror)
print("PASS a missed spike crosses a decoy and lays ice, no mirror or swap on flight, miss, or walking over ice")
s,a,b=stand()
spike(s,a)
step(s,25)
assert(b.hp==840 and not a.mirror and not s.pendingFrost)
step(s,1)
local g=a.mirror
assert(g and not g.free and not g.ax and not b.frost)
close(b.hp,835.2)
local d=math.sqrt((a.x-g.x)^2+(a.y-g.y)^2)
assert(d>=36-.001 and d<=58+.001)
assert(g.born==s.time and s.ice.a and not s.ice.a2 and #s.buds==1 and s.buds[1].struck)
close(g.ends-s.time,1.3)
step(s,77)
assert(a.mirror==g and b.frost==0 and b.hp==835.2)
step(s,1)
assert(not a.mirror and not C.swap(s,1))
print("PASS spawn at actual spike impact, 78 ticks after contact to expiry, no retroactive shot")
s,a,b=stand()
a.frostReady=true
assert(C.special(s,1,0))
local permanent=a.mirror
spike(s,a,math.pi/2)
step(s,60)
assert(a.mirror==permanent and not a.echo and not b.frost and b.hp==840)
print("PASS post-ultimate miss keeps the permanent mirror only")
-- A spike in flight may hit after the ultimate was activated.
s,a,b=stand()
spike(s,a)
a.frostReady=true
assert(C.special(s,1,0))
permanent=a.mirror
step(s,26)
assert(a.mirror==permanent and a.echo and not a.echo.free and not s.ice.a3)
print("PASS use the slot available at contact if E happens during spike travel")
-- Either spike may hit first. Its twin must not extend the lifetime or grant a second stack.
for _,copyFirst in ipairs({true,false}) do
    s,a,b=stand()
    a.frostReady=true
    assert(C.special(s,1,0))
    permanent=a.mirror
    permanent.x,permanent.y,permanent.vx,permanent.vy=copyFirst and 110 or 14,80,50,0
    permanent.seek=5
    spike(s,a)
    local volley=s.buds[1].volley
    assert(not a.echo and volley and s.buds[2].volley==volley)
    for j=1,50 do
        if a.echo then break end
        step(s,1)
    end
    local temp=a.echo
    assert(temp and volley.summoned and a.mirror==permanent)
    local ends=temp.ends
    close(b.hp,840-(copyFirst and 1.2 or 4.8))
    assert((s.pendingFrost[1].image or false)==copyFirst)
    step(s,55)
    assert(a.echo==temp and temp.ends==ends and a.mirrorSeq==2 and a.mirror==permanent)
    assert(b.hp==834 and b.frost==0)
end
print("PASS either permanent or primary spike can trigger, twin hit cannot refresh or duplicate")
s,a,b=stand()
b.hp=4.8
spike(s,a)
step(s,26)
assert(s.result==1 and not a.mirrorSeq and not s.pendingFrost)
print("PASS lethal direct spike needs no temporary unit")
s,a,b=stand()
spike(s,a)
step(s,26)
g=a.mirror
for _,field in ipairs({"stunUntil","sealUntil","drillHeld","drawIn","wallRush"}) do
    a[field]=1 assert(not C.swap(s,1)) a[field]=nil
end
local x,y=g.x,g.y
a.nextShot=s.time+.25
local due=a.nextShot
assert(C.swap(s,1) and not C.swap(s,1))
close(a.x,x) close(a.y,y) close(a.swapAt-s.time,4.8) close(a.nextShot,due)
a.nextShot=math.huge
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
    assert(#s.buds==2 and a.mirror.free and not a.echo)
    assert(s.ice.a and not s.ice.a2 and s.ice.a3)
    assert(s.buds[2].id~=s.buds[1].id and s.buds[1].volley==s.buds[2].volley)
    while not a.echo and s.time<1 do step(s,1) end
    assert(a.echo and a.echo.ends and not a.echo.free)
    -- The next regular volley can contain all three shooters.
    a.nextShot=s.time
    step(s,1)
    a.nextShot=math.huge
    local count=0
    for _,p in ipairs(s.buds) do if p.k=="Frost" then count=count+1 end end
    assert(count==3)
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
    step(s,76)
    assert(a.echo and a.mirror==permanent)
    step(s,1)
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
-- A closer target means the 78-tick window starts earlier. It need not
-- cover two follow-up attacks. A distant hit can still grant the second.
for _,distance in ipairs({45,120}) do
    local trial,user,foe=stand()
    user.x,foe.x,user.nextShot=54,54+distance,.8
    for i=1,288 do
        step(trial,1)
        if i==240 or i==288 then
            local follow=false
            for _,q in ipairs(trial.buds) do
                if q.image and q.k=="Frost" and q.born==trial.time then follow=true end
            end
            -- A point-blank shot has already left the projectile list by the
            -- end of this tick. Its direct impact is in the event queue.
            for _,e in ipairs(trial.events) do
                if e.t==trial.time and e.kind=="hit" and e.fx=="Frost" and e.frostCopy then follow=true end
            end
            local expected=i==240 or distance==120
            assert((user.mirror~=nil)==expected and follow==expected,"temporary shot window")
        end
    end
end
print("PASS temporary follow-ups depend on actual spike contact time")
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
