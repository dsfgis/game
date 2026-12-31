math.atan2=math.atan2 or math.atan
math.randomseed(159)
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
local function land(s,ghost,kind)
    local z=s.balls[2]
    s.buds[#s.buds+1]={owner=1,k=kind or "Frost",born=s.time,x=z.x-5,y=z.y,nx=1,ny=0,
        speed=195,image=ghost,id=s.eventId+1}
    C.step(s,dt)
end
local s,a,b=stand()
assert(C.isPlayable("Frost") and a.hp==840 and C.plants.Frost.price==150)
assert(not C.special(s,1,0) and not C.swap(s,1))
land(s,true)
assert(not b.frost and b.hp==840 and not a.contacts)
b.nextShot=17
for j,dmg in ipairs({4,8,12,16,20,24,28,28}) do
    local hp,rate,due=b.hp,b.coldRate or 1,b.nextShot
    land(s,false)
    close(hp-b.hp,dmg)
    close((b.nextShot-s.time)*(b.coldRate or 1),(due-s.time)*rate)
    assert(b.frost==math.min(6,j-1))
    assert((C.canFrost(a) or false)==(j>=7))
end
step(s,1)
close(b.pace,.82)
close(b.coldRate,.88)
local original=b.thawAt
for j=1,5 do land(s,true) end
close(b.thawAt,original+.8)
assert(b.hp==700 and b.frost==6 and a.contacts==8)
step(s,185)
assert(b.frost==6)
step(s,1)
assert(b.frost==5)
land(s,true)
close(b.thawAt,original+1.6)
step(s,239)
assert(not b.frost and not b.coldRate and C.canFrost(a))
step(s,1)
close(b.pace,1)
assert(C.special(s,1,0) and a.mirror.free and not C.special(s,1,0))
print("PASS mark, additive damage, cap, cooldown rescaling, zero decoy damage, limited assist, permanent unlock")
s,a,b=stand()
land(s,false) step(s,143) land(s,false)
assert(b.frost==1 and b.hp==828)
s,a,b=stand("Nut")
assert(C.special(s,2,0))
for j=1,7 do land(s,false) end
step(s,1)
assert(b.frost==6 and b.hp<1260 and not b.coldRate and (b.pace or 1)==1)
local hp,blocks,front,orbs,bonus=b.hp,b.blocks,b.frontGuard,#b.orbs,b.aegis.bonus
land(s,true,"Spike")
assert(b.hp==hp and b.blocks==blocks and b.frontGuard==front and #b.orbs==orbs and b.aegis.bonus==bonus)
print("PASS direct hit priority at expiry, Nut immunity and guard accounting")
s,a,b=stand()
a.nextShot,a.series=0,3
step(s,8)
assert(a.pending=="Spike" and not s.ice.a)
step(s,53)
assert(not b.stunUntil and b.frost==0 and b.hp==836)
local zone=s.ice.a
assert(zone and zone.dx>165 and not a.mirror)
a.nextShot=math.huge
a.x,a.y,a.vx,a.vy=88,56,0,50
step(s,55)
local g=a.mirror
assert(g and not g.free and zone.spent)
close(g.x,a.x) close(g.y,160-a.y) close(g.vy,-50)
local due=s.time+1
a.nextShot=due
local n=a.series
for _,status in ipairs({"stunUntil","sealUntil","drillHeld","drawIn","wallRush"}) do
    a[status]=1 assert(not C.swap(s,1)) a[status]=nil
end
local gx,gy=g.x,g.y
assert(C.swap(s,1) and not C.swap(s,1))
close(a.x,gx) close(a.y,gy) close(a.vy,-50)
assert(a.nextShot==due and a.series==n)
a.nextShot=0 a.series=7
step(s,9)
assert(#s.buds==2 and not s.buds[1].image and s.buds[2].image)
local track=s.ice.a
assert(track~=zone and not track.spent and track.y==a.y and track.id==s.buds[1].id)
local old=a.swapAt
a.frostReady=true
assert(C.special(s,1,0) and a.mirror==g and g.free and not g.ends and a.swapAt==old)
assert(not C.swap(s,1))
a.nextShot=math.huge
a.x,a.y,a.vx,a.vy=92,track.y-25,0,50
step(s,37)
assert(track.spent)
close(a.swapAt,old-1)
a.vx,a.vy=0,0
step(s,420)
assert(g==a.mirror and g.free and not s.ice.a and not C.special(s,1,0))
assert(C.swap(s,1))
s.time=89.99 C.step(s,dt)
assert(s.result and not a.mirror and not a.frostReady and not b.frost and not next(s.ice))
print("PASS real fourth-shot path, crossing, reflection, control blocks, cooldown, single lane, ultimate promotion, free movement, refund, cleanup")
s,a,b=stand()
a.series,a.nextShot=3,0
a.aim=-.33
step(s,50)
assert(s.ice.a and not b.frost)
a.nextShot=math.huge
a.x,a.y,a.vx,a.vy=107,31,0,50
step(s,70)
assert(a.mirror)
local m=a.mirror
local z=s.ice.a
close((a.x+m.x-2*z.x)*z.ny,(a.y+m.y-2*z.y)*z.nx)
a.vx,a.vy=0,0
step(s,337)
assert(not a.mirror and not C.swap(s,1))
print("PASS miss still lays ice, diagonal symmetry and expiry")
local bot=dofile("src/GardenBot.luau")(C)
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
    assert(duel.result and not real.mirror)
    print("PASS matchup",id,duel.result,math.floor(duel.time*10+.5)/10,awake,swaps)
end
