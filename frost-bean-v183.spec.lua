-- Run against src or the modules extracted from a built place.
math.atan2=math.atan2 or math.atan
math.randomseed(183)
local C=dofile("src/Combat.luau")
local function close(x,y)
    assert(math.abs(x-y)<1e-6,tostring(x).." expected "..y)
end
local function step(s,n)
    for j=1,n or 1 do C.step(s,1/60) end
end
local function arena(beans,opening)
    local s=C.startDuel({"Frost","Frost"},{0,math.pi},opening,beans)
    for i,b in ipairs(s.balls) do
        b.x,b.y,b.vx,b.vy,b.nextShot=i==1 and 51 or 174,80,0,0,math.huge
    end
    return s,s.balls[1],s.balls[2]
end
local function contact(s,i,k,ghost,pair)
    local z=s.balls[3-i]
    s.buds[#s.buds+1]={owner=i,k=k,born=s.time,x=z.x-4,y=z.y,nx=1,ny=0,
        speed=k=="Spike" and 230 or 195,id=s.eventId+1,image=ghost,volley=pair}
end

local beans={false,true}
local s,a,b=arena(beans,{127.5,127.5})
beans[1],beans[2]=true,false
assert(not a.broughtBean and b.broughtBean)
assert(a.hp==378 and a.maxHP==756 and a.initialHP==378)
assert(b.hp==357 and b.maxHP==714 and b.initialHP==357)
local other,normal,boosted=arena({true,false})
assert(normal.hp==714 and boosted.hp==756 and C.plants.Frost.life==255)
local old,default=arena()
assert(default.broughtBean and default.hp==714 and C.frostProfile(default)==C.frost)
assert(C.frostProfile(a).base==5.4 and C.frostProfile(b).base==4.4)
assert(C.frostProfile(normal).mirror==1.3 and C.frostProfile(boosted).mirror==1.8)
print("PASS per-seat launch snapshot, default bean, parallel courts and proportional carry HP")

local checks={Frost=C.canFrost,Pea=C.canSquad,Double=C.canDeploy,Nut=C.canAegis,
    Torch=C.canSerpent,Melon=C.canRain,Husk=C.canSpiral,FirePea=C.canSun}
for _,id in ipairs(C.order) do
    local duel=C.startDuel({id,id},{0,math.pi},nil,{false,true})
    local x,y=duel.balls[1],duel.balls[2]
    if id=="Frost" then x.frostReady,y.frostReady=true,true end
    if id=="Pea" then
        for i=1,C.peaSquad.seeds do
            x.sprouts[i]={x=x.x,y=x.y}
            y.sprouts[i]={x=y.x,y=y.y}
        end
    end
    assert(id=="Frost" or (x.hp==y.hp and C.frostProfile(x)==C.frost))
    assert(not checks[id](x) and not C.special(duel,1,0),id)
    assert(checks[id](y) and C.special(duel,2,math.pi),id)
    assert(y.broughtBean and not C.special(duel,2,math.pi),id)
end
print("PASS eight bean gates, no boost for other plants, bean special remains single use")

s,a,b=arena({false,true})
for j=0,6 do
    local hp1,hp2=a.hp,b.hp
    for i=1,2 do
        local volley={}
        contact(s,i,"Frost",nil,volley)
        contact(s,i,"Frost",true,volley)
    end
    step(s,1)
    close(hp1-a.hp,5.5)
    close(hp2-b.hp,6.9)
    step(s,17)
    close(hp2-b.hp,6.9)
    step(s,1)
    assert(a.frost==j and b.frost==j)
    close(hp1-a.hp,5.5+2.4*j)
    close(hp2-b.hp,6.9+2.4*j)
end
assert(not a.frostReady and not C.canFrost(a) and not C.special(s,1,0))
assert(C.canFrost(b))
close(a.thawAt-s.time,2)
close(b.thawAt-s.time,2.5)
step(s,1)
close(a.pace,.88) close(b.pace,.82)
close(a.coldRate,.94) close(b.coldRate,.91)
step(s,119)
assert(a.frost==5 and b.frost==6)
step(s,30)
assert(a.frost==5 and b.frost==5)
close(a.coldRate,.95) close(b.coldRate,.925)
assert(C.special(s,2,math.pi) and b.frostUsed and b.mirror.free)
assert(b.broughtBean and C.frostProfile(b)==C.frost and b.maxHP==714)
local hp=a.hp
contact(s,2,"Spike")
contact(s,2,"Spike",true)
step(s,1)
close(hp-a.hp,6)
close(b.echo.ends-b.echo.born,1.3)
assert(not C.canFrost(b))
print("PASS simultaneous mixed duel, paired delayed chill, source-specific slow and decay, unchanged spent bean")

s,a,b=arena({false,true})
contact(s,1,"Spike")
contact(s,1,"Spike",true)
step(s,1)
close(714-b.hp,8.5)
local g=a.mirror
assert(g and not g.free and not a.echo)
close(g.ends-g.born,1.8)
assert(C.swap(s,1))
close(C.swapAimLeft(a,s.time),1)
close(a.swapAt-s.time,4.8)
step(s,107)
assert(a.mirror==g)
step(s,1)
assert(not a.mirror and not a.echo)
print("PASS boosted spike damage, 108 tick mirror, ordinary swap cooldown and aim lock")

for i=1,2 do
    s,a,b=arena({false,true})
    local u,v=s.balls[i],s.balls[3-i]
    u.series,u.aim,u.nextShot=3,math.pi/2,0
    step(s,9)
    assert(s.buds[1].k=="Spike" and math.abs(s.buds[1].nx)<1e-6 and not u.mirror)
    step(s,24)
    v.x,v.y=u.x,u.y+32
    step(s,1)
    assert(not u.mirror and not v.frost)
    close(v.pace,i==1 and .82 or .88)
end
for _,bean in ipairs({true,false}) do
    for _,series in ipairs({0,3}) do
        s,a,b=arena({bean,true})
        a.aim,a.nextShot,a.series=math.rad(12),0,series
        step(s,series==3 and 9 or 1)
        local q=s.buds[1]
        local nx,ny=q.nx,q.ny
        close(math.deg(math.atan2(ny,nx)),bean and 12 or 8.5)
        close(a.aim,math.rad(12))
        b.vy=45
        step(s,4)
        assert(q.nx==nx and q.ny==ny)
    end
end
print("PASS both ice tracks, missed spikes, 3.5 degree correction on release only, original bean aim")

local L=dofile("src/SunLeague.luau")(C)
for _,first in ipairs({true,false}) do
    local m=L.new()
    assert(L.team(m,1,{"Frost","Pea"},true) and L.team(m,2,{"Pea","Nut"},true))
    assert(L.buy(m,1,"Frost",false) and L.buy(m,2,"Pea",false))
    local start=C.startDuel({"Frost","Pea"},{0,math.pi},m.start,{first,true})
    start.balls[1].hp=start.balls[1].maxHP*.75
    start.balls[2].hp,start.result=0,1
    assert(L.settle(m,start) and L.advance(m))
    assert(L.buy(m,1,"Frost",true) and L.buy(m,2,"Pea",false))
    local nextRound=C.startDuel({"Frost","Pea"},{0,math.pi},m.start,{not first,true})
    local winner=nextRound.balls[1]
    assert(winner.maxHP==(first and 756 or 714))
    close(winner.hp,winner.maxHP*.75)
end
print("PASS paid deployment and next-round carry retain 75 percent across both loadout changes")
