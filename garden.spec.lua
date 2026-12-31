math.atan2=math.atan2 or math.atan
math.randomseed(7413)
local C=dofile("src/Combat.luau")
local AI=dofile("src/GardenBot.luau")(C)
local L=dofile("src/SunLeague.luau")(C)
local function stand(id,d)
    local s=C.new({id,"Pea"},{0,math.pi})
    local a,z=s.balls[1],s.balls[2]
    a.vx,a.vy,z.vx,z.vy=0,0,0,0
    a.x,z.x,a.nextShot,z.nextShot=61,61+(d or 43),.05,math.huge
    return s,a,z
end
local function step(s,n)
    for _=1,n do C.step(s,1/60) end
end
local s,a,z=stand("Puff")
step(s,79)
assert(z.hp==282 and a.swift and not z.spores)
s,a,z=stand("Corn")
a.series=3
step(s,31)
assert(z.hp==285 and z.butterUntil and not C.canTurn(z,s.time))
step(s,28)
assert(not z.butterUntil)
s,a,z=stand("Leaf")
a.series=2
step(s,30)
assert(z.hp==275 and z.pushEnd)
s,a,z=stand("Leaf",80)
assert(C.melonAim(s,1,108,z.y,true))
step(s,51)
assert(z.hp==290,"rolling leaf")
s,a,z=stand("Frost")
a.series=3
step(s,11)
assert(s.ice.a and not a.mirror and #s.buds==1 and z.hp==300)
step(s,11)
-- The temporary shooter appears on contact and cannot join its own summoning shot.
assert(z.frost==nil and z.hp==295.2 and s.ice.a.dx>40)
assert(a.mirror and not s.ice.a2 and s.pendingFrost and #s.pendingFrost==1)
assert(s.pendingFrost[1].due>s.time and not s.pendingFrost[1].image)
step(s,27)
assert(z.frost==0 and z.hp==295.2 and not s.pendingFrost)
assert(not z.stunUntil and z.pace==C.frost.trackRate)
s,a,z=stand("Loop",54)
step(s,7)
assert(not C.special(s,1,0))
step(s,13)
assert(C.special(s,1,0))
step(s,15)
assert(z.hp==279 and a.parry==.1 and not a.loop,"return pass")
z.nextShot=s.time
step(s,12)
assert(math.abs(a.hp-289.2)<.05 and not a.parry)
s,a,z=stand("Loop",50)
a.aim=math.pi
step(s,56)
assert(z.hp==284 and a.banks==1,"bank bonus")
s,a,z=stand("Boxer",28)
step(s,30)
assert(z.hp==250 and z.pushEnd and a.focus==1,"five punches")
s,a,z=stand("Boxer",28)
a.focus=2
step(s,30)
assert(z.hp==240 and a.focus==0)
s=C.new({"Boxer","Loop"},{0,math.pi})
assert(C.special(s,1,.75))
assert(s.balls[1].turnCharges==1 and s.balls[1].turnReadyAt==5)
step(s,14)
assert(not s.balls[1].dashEnd)
s,a,z=stand("Torch",54)
a.heat=80
step(s,29)
assert(z.hp==286 and a.heat==100 and z.burn and a.pending=="Wyrm")
s.ice.a={x=88,y=80,dx=23,dy=0,ends=4,owner=2}
step(s,70)
assert(z.hp==170 and s.fireTrails[1].hits==1 and not s.ice.a and a.heat==0)
s,a,z=stand("Husk")
step(s,21)
assert(a.lockAim==0 and a.wind)
a.aim=math.pi
step(s,16)
assert(z.hp==300-C.plants.Husk.damage and a.x<61 and z.wallRush,"locked shot")
step(s,2)
assert(z.hp==230 and not z.wallRush and z.x==C.width-C.radius,"wall impact after long knockback")
s,a,z=stand("Husk",149)
step(s,80)
assert(z.hp==300-C.plants.Husk.damage-10,"crush, overlapping fragments must clear first")
s,a,z=stand("Husk",146)
step(s,80)
assert(z.hp==300-C.plants.Husk.damage-10-C.rind.damage,"crush with a separate flying chip")
s,a,z=stand("Husk",150)
step(s,80)
-- At 640 units/s just one piece reaches this moving target. The other
-- clears it on the next tick. At 154 both still connect simultaneously.
assert(z.hp==300-C.plants.Husk.damage-10-C.rind.damage and a.contacts==3,"delayed chip must miss")
s,a,z=stand("Husk",154)
step(s,58)
local paired=0
for _,e in ipairs(s.events) do
    if e.fx=="Shard" and e.t==s.time then paired=paired+1 end
end
assert(paired==2,"two simultaneous flight contacts")
step(s,22)
assert(z.hp==300-C.plants.Husk.damage-10-2*C.rind.damage and a.contacts==4,"two different chips on the same tick")
print("PASS all eight skills, recall, parry, wind, stun, burning, melting, rollers, punch focus and wall crush")
for _,preset in ipairs(L.presets) do assert(L.valid(preset)) end
for _=1,200 do assert(L.valid(L.fill())) end
assert(not L.valid({"Pea","Double","Corn","Husk","Frost"}))
assert(not L.valid({"Leaf","Corn","Frost","Boxer","Torch"}))
assert(not L.valid({}))
local function ready()
    local m=L.new()
    for i=1,2 do assert(L.team(m,i,L.presets[1])) end
    return m
end
local function shop(m)
    if m.stage=="draft" then
        for i=1,2 do if not m.locked[i] then assert(L.auto(m,i,3)) end end
    end
    assert(m.stage=="shop")
end
local function game(m,w,hp,one,two,carry)
    shop(m)
    assert(L.buy(m,1,one or "Pea",carry))
    assert(not L.buy(m,1,"Pea",false))
    assert(L.buy(m,2,two or "Pea",false))
    local battle={balls={{kind=m.orders[1].id,hp=w==1 and hp or 0},{kind=m.orders[2].id,hp=w==2 and hp or 0}},result=w}
    assert(L.settle(m,battle))
    assert(not L.settle(m,battle))
end
local m=ready()
assert(not L.pick(m,1,{m.offers[1][1],m.offers[1][1]}))
local v=L.view(m,1)
assert(not v.sides[2].pool and not v.sides[2].roster)
shop(m)
assert(not L.buy(m,1,"Pea",true))
assert(not L.buy(m,1,"Bogus",false))
game(m,1,232,"Pea","Pea")
assert(m.sides[1].sun==350 and m.sides[1].carry.hp==232 and m.sides[2].sun==375)
assert(L.advance(m))
game(m,1,31,"Pea","Pea",true)
assert(m.start[1]==232 and m.sides[1].sun==425 and m.sides[1].carry.hp==150)
assert(m.sides[2].sun==450 and m.sides[2].bonus==50)
assert(L.advance(m))
game(m,2,26,"Pea","Pea",true)
assert(m.start[1]==150 and m.sides[1].sun==450 and m.sides[1].over==75)
assert(L.advance(m))
game(m,2,32)
assert(L.advance(m))
game(m,1,51)
assert(m.won==1 and m.sides[2].life==2 and m.sides[1].life==3 and not m.champion)
assert(L.advance(m) and m.round==2 and m.game==1)
game(m,"draw")
local before=m.sides[1].sun
assert(m.tie and m.sides[1].income==0)
assert(L.advance(m) and m.stage=="battle" and m.sides[1].sun==before)
print("PASS roster, hidden offers, duplicate locks, 3-2, cap, aid, high/low HP and no-cost draw replay")
m=ready()
for i=1,9 do
    game(m,2,180)
    assert(not m.champion)
    assert(L.advance(m))
end
local p=m.sides[1]
assert(p.life==0 and p.sun>0 and p.income==0 and #p.pool==#C.order)
local sun=p.sun
game(m,1,13)
assert(p.carry.hp==150 and p.sun==sun-75 and p.income==0 and not m.champion)
assert(L.advance(m))
local remaining=p.sun
for i=1,30 do
    game(m,1,150,"Pea","Pea",true)
    assert(p.sun==remaining and p.income==0 and p.life==0)
    if m.champion then break end
    assert(L.advance(m))
end
assert(m.champion==1 and not L.advance(m))
assert(not L.canPlay({sun=74,life=0,pool={"Pea"}}))
assert(L.canPlay({sun=0,life=0,pool={"Pea"},carry={id="Pea",hp=150}}))
print("PASS three lost sets, stopped income, retained sun, zero-cost survivor, complete comeback and elimination")
for l=1,5 do
    for i,k in ipairs(C.catalog) do
        local duel=C.new({k,C.catalog[#C.catalog+1-i]},{.3,math.pi+.2})
        for n=1,70 do
            AI.act(duel,1,l) AI.act(duel,2,l) C.step(duel,1/60)
        end
        for _,b in ipairs(duel.balls) do assert(b.x>0 and b.y>0 and b.think>1) end
    end
end
print("PASS all 13 stored combat definitions under five difficulty levels")
