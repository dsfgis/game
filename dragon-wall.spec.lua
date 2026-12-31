-- Exercise the real server clock, the swept trail and the first wall.
math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local function stage(x,y,angle,tx,ty)
    local s=C.new({"Torch","Pea"},{angle,math.pi})
    local a,b=s.balls[1],s.balls[2]
    a.x,a.y,b.x,b.y=x,y,tx,ty
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    a.nextShot,b.nextShot=math.huge,math.huge
    a.manual,a.wind,a.pending,a.heat=true,0,"Wyrm",100
    s.seen={}
    return s,a,b
end
local function tick(s,n,dt)
    for i=1,n do
        C.step(s,dt or 1/60)
        for _,e in ipairs(s.events) do s.seen[e.id]=e end
    end
end
local function tally(s,kind,fx)
    local n,sum,last=0,0,nil
    for _,e in pairs(s.seen) do
        if e.kind==kind and e.fx==fx then
            n,sum=n+1,sum+(e.amount or 0)
            if not last or e.id>last.id then last=e end
        end
    end
    return n,sum,last
end
local function check(s,kind,fx,n,damage)
    local count,amount,e=tally(s,kind,fx)
    assert(n==count and amount==damage,kind.." "..fx.." count "..count.." damage "..amount)
    return e
end
local function close(x,y) return math.abs(x-y)<1e-5 end
-- At the chosen spawn this flight is longer than the old 190 unit lifetime.
for _,dt in ipairs({1/30,1/60,1/120}) do
    local s,a,b=stage(10,80,0,215,80)
    tick(s,math.floor(3.4/dt),dt)
    local wall=check(s,"scatter","DragonBurst",1,0)
    assert(close(wall.x,224) and close(wall.y,80) and wall.nx==-1)
    check(s,"hit","Wyrm",1,110)
    assert(check(s,"hit","DragonBurst",1,12).reduced)
    check(s,"hit","Scorch",4,12)
    assert(a.heat==0 and a.hp==330 and b.hp==166 and not b.burn)
    assert(not s.result and #s.buds==0 and a.dealt==134)
    tick(s,math.ceil(1.4/dt),dt)
    assert(not s.fireTrails)
end
print("PASS 30/60/120 Hz, one 206-unit flight, 110 + 12 + 12, no self damage, no recharging")
for _,cfg in ipairs({{0,16,64,224,64},{math.pi,210,144,0,144},{math.pi/2,100,12,100,160},{-math.pi/2,100,142,100,0}}) do
    local ang,x,y=cfg[1],cfg[2],cfg[3]
    local s=stage(x,y,ang,55,107)
    tick(s,110)
    local e=check(s,"scatter","DragonBurst",1,0)
    assert(close(e.x,cfg[4]) and close(e.y,cfg[5]))
end
local corner=stage(12,12,math.atan2(148,212),34,124)
tick(corner,100)
local e=check(corner,"scatter","DragonBurst",1,0)
assert(close(e.x,224) and close(e.y,160) and e.nx<0 and e.ny<0 and not corner.buds[1])
print("PASS four wall normals and a single inward burst at a diagonal corner")
for _,c in ipairs({{16,55,6},{22.1,0,12},{23,0,0}}) do
    local s,a,b=stage(26,80,0,215,80+c[1])
    tick(s,154)
    check(s,"hit","Wyrm",c[2]>0 and 1 or 0,c[2])
    check(s,"hit","DragonBurst",c[3]>0 and 1 or 0,c[3])
    assert(b.hp==300-c[2]-c[3])
end
-- Enter behind the head, after it has swept past the target's location.
local s,a,b=stage(26,80,0,120,122)
tick(s,61)
b.x,b.y=212,80
tick(s,2)
check(s,"hit","Wyrm",0,0)
local burst=check(s,"hit","DragonBurst",1,24)
assert(burst.direct and not burst.reduced)
print("PASS 24/12 area damage, half after body or wing, outside radius zero")
s,a,b=stage(40,80,0,128,103)
tick(s,48)
b.x,b.y=128,96
b.vy=-1200
tick(s,1,1/30)
b.vy=0
check(s,"hit","Scorch",1,3)
b.y=80
for i=1,12 do
    tick(s,1)
    b.y=i%2==0 and 80 or 97
end
check(s,"hit","Scorch",1,3)
tick(s,94)
check(s,"hit","Scorch",4,12)
assert(a.heat==0 and b.hp==288 and not b.burn and b.vx==0 and b.vy==0)
print("PASS fast crossing, exits and re-entry share one tick cooldown and four-hit cap")
s,a,b=stage(20,80,0,125,116)
tick(s,134)
b.x,b.y=52,80
tick(s,2)
assert(b.hp==300 and s.fireTrails,"ash must be harmless")
b.x=191
tick(s,2)
assert(b.hp==297,"far end should still burn")
b.hp=3
tick(s,32)
assert(s.result==1 and not s.fireTrails)
assert(check(s,"hit","Scorch",2,6).lethal)
local old=s.eventId
tick(s,200)
assert(s.eventId==old)
print("PASS local cooling times, ash safety, lethal trail attribution, end-of-round cleanup")
