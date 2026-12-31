math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local dt=1/60
local function eq(a,b) assert(math.abs(a-b)<1e-5,tostring(a).." ~= "..tostring(b)) end
local function arena(kind,dist,hp)
    local s=C.new({"Husk",kind or "Pea"},{0,math.pi})
    local a,b=s.balls[1],s.balls[2]
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    a.manual,b.manual=true,true
    a.x,b.x=18,C.width-C.radius-(dist or 100)
    b.hp=hp or b.hp
    return s,a,b
end
local function step(s,n)
    for k=1,n do C.step(s,dt) end
end
local function cast(s,a,b)
    local angle=math.atan2(b.y-a.y,b.x-a.x)
    assert(C.special(s,1,angle) and not C.special(s,1,angle))
    step(s,29)
    assert(a.drill.phase=="charge" and a.lockAim)
    local n=0
    repeat step(s,1) n=n+1 until b.drillHeld or not a.drill or n>=90
    assert(n<90)
end
local function crash(s,b)
    local n=0
    while b.drillHeld and n<200 do step(s,1) n=n+1 end
    assert(not b.drillHeld and n<=192)
    local found
    for _,e in ipairs(s.events) do if e.fx=="DrillCrash" then assert(not found) found=e end end
    return assert(found,"crash missing"),n
end
do
    local s,a,b=arena()
    b.vy=10
    assert(not C.special(s,1,0/0) and not C.special(s,1,9))
    assert(C.special(s,1,math.pi*.5))
    step(s,23) eq(b.vy,7)
    a.aim=0 step(s,1) eq(a.lockAim,0)
    a.aim=math.pi step(s,6)
    eq(a.drill.nx,1) eq(a.drill.born,.5)
    step(s,10) eq(b.vy,10)
    assert(a.x<18 and not b.drillSlow)
    print("PASS one use, slow, steering, lock, launch, recoil")
end
for _,hp in ipairs({300,150,60}) do
    local s,a,b=arena("Pea",100,hp)
    cast(s,a,b)
    eq(a.drill.duration,3.2-.4*hp/300)
    eq(b.drillHeld-a.drill.at,a.drill.duration)
    local frames=math.ceil(a.drill.duration/dt-1e-7)
    eq(C.spiralSeconds(b.drillHeld,s.time),math.ceil(10*a.drill.duration-1e-7)/10)
    local d=a.drill
    eq(b.hp,hp)
    local x=b.x
    step(s,3) local start=b.x-x
    b.manual=nil b.nextShot=0
    while s.time+4*dt<b.drillHeld do
        assert(b.x<C.width-C.radius and b.drillHeld and not s.result)
        assert(#s.shots==0 and b.hp==hp)
        step(s,1)
    end
    x=b.x
    local e=crash(s,b)
    eq(e.t-d.at,frames*dt)
    assert(b.x-x>start and e.amount==110 and e.level==0)
    eq(b.x,C.width-C.radius)
    if not s.result then
        step(s,1)
        assert(#s.shots==1 and b.x<C.width-C.radius and not C.special(s,1,0))
    end
    print("PASS hp%, push seconds, ending acceleration, silence, release",hp/3,d.duration)
end
for _,kind in ipairs({"Pea","Husk","Melon","Double","Nut","Torch"}) do
    local s,a,b=arena(kind)
    if kind=="Pea" then b.sprouts={1,2,3,4} end
    if kind=="Double" then assert(C.special(s,2,0)) end
    cast(s,a,b)
    assert(b.drillHeld and not C.special(s,2,0))
    assert(not C.turn(s,2,1) and not C.bowl(s,2,0) and not C.fireControl(s,2,"down"))
    if kind=="Double" then assert(not C.useDrone(s,2,"ice")) end
    if kind=="Pea" then b.hits=5 end
    if kind=="Melon" then assert(not C.melonAim(s,2,50,50,true)) end
    b.manual,b.nextShot=nil,kind=="Nut" and math.huge or 0
    step(s,9)
    assert(#s.shots==0 and #s.buds==0 and not b.wind and not b.rain)
    local e=crash(s,b)
    if kind=="Nut" then eq(e.amount,82.5) assert(e.blocked and b.blocks==1) end
end
print("PASS input/attack lock for six plants, guarded crush")
do
    local s,a,b=arena("Double")
    assert(C.special(s,2,0) and C.useDrone(s,2,"flight"))
    cast(s,a,b)
    local e=crash(s,b)
    eq(e.amount,110) assert(not e.shielded) -- 3s flight expired before the wall.
    s,a,b=arena("Double")
    assert(C.special(s,2,0) and C.special(s,1,0))
    step(s,35) assert(C.useDrone(s,2,"flight"))
    while not b.drillHeld and s.time<1 do step(s,1) end
    assert(b.drillHeld)
    e=crash(s,b) eq(e.amount,82.5) assert(e.shielded)
    s,a,b=arena("Torch")
    assert(C.special(s,2,0))
    cast(s,a,b)
    step(s,5) assert(b.serpent and s.serpents)
    s,a,b=arena("Melon")
    assert(C.special(s,2,0))
    cast(s,a,b)
    step(s,10) assert(b.rain.launched>0)
    print("PASS flight resistance, existing dragon and rain")
end
do
    local s,a,b=arena("Pea",0)
    b.wallRush={nx=1,ny=0}
    assert(C.special(s,1,0) and not b.wallRush and b.drawIn)
    local x=b.x
    for k=1,24 do
        step(s,1)
        assert(b.x<x and not b.drillHeld and b.hp==300)
        if k==12 then eq(b.x,(C.width-C.radius+C.width/2)/2) end
        x=b.x
    end
    eq(b.x,C.width/2) eq(b.y,C.height/2) assert(a.lockAim and not b.drawIn)
    repeat step(s,1) until b.drillHeld or s.time>1
    assert(b.drillHeld)
    eq(a.drill.duration,2.8)
    local e,n=crash(s,b) assert(n==168 and e.amount==110)
    print("PASS flush wall, mid in 24 ticks, push in 168 ticks, single damage")
    s,a,b=arena("Pea",100)
    a.x,a.y,b.x,b.y=C.radius,C.radius,C.width-C.radius,C.height-C.radius
    cast(s,a,b)
    e=crash(s,b)
    assert(e.wx==1 and e.wy==1 and b.hp==190)
    eq(b.x,C.width-C.radius) eq(b.y,C.height-C.radius)
    s,a,b=arena("Pea",165,1)
    -- Nearly empty life reaches the upper bound after tick rounding.
    a.x,a.y,b.x,b.y=C.radius,C.radius,C.width-C.radius,C.height-C.radius
    cast(s,a,b) eq(a.drill.duration,3.2-.4/300)
    e,n=crash(s,b) assert(n==192 and e.lethal and s.result==1)
    print("PASS corner single damage, 3.2 s cap, lethal cleanup")
end
local function setup()
    local s,a,b=arena("Torch",0,72)
    a.manual=nil
    a.x,b.x,a.aim,a.nextShot=42,C.width-C.radius,2.9,.11
    step(s,129)
    assert(s.rinds and #s.rinds[1].chips==5 and s.rinds[1].lastLand<s.time)
    return s,a,b
end
for _,v in ipairs({{330,3},{165,4},{66,5}}) do
    local s,a,b=setup()
    b.hp,b.x,b.y=v[1],C.width-C.radius-100,a.y
    cast(s,a,b)
    local d=a.drill
    assert(d.n==1)
    local e=crash(s,b)
    eq(e.amount,110+8*v[2]) eq(e.level,v[2])
    local count=0
    for _ in pairs(C.rind.decode(s.rindWire)) do count=count+1 end
    assert(count+v[2]==5)
    print("PASS real pinned absorption and replication",v[1],v[2],e.amount)
end
do
    local s,a,b=setup()
    cast(s,a,b)
    local e=crash(s,b)
    assert(e.lethal and e.level==5 and e.amount==150 and #s.rinds==0)
    s,a,b=setup()
    assert(C.special(s,1,-math.pi/2))
    step(s,51)
    assert(not a.drill and not b.drillHeld and #s.rinds==2 and #s.rinds[1].chips==5)
    s,a,b=arena("Husk",100)
    a.x,b.x=60,164
    assert(C.special(s,1,0) and C.special(s,2,math.pi))
    step(s,50) assert(b.drillHeld and a.drillHeld)
    step(s,170) assert(a.hp==215 and b.hp==215 and not a.drill and not b.drill)
    print("PASS showcase, miss splash, mirror match")
end
do
    local s=C.startDuel({"Husk","Pea"},{0,math.pi},{325,150})
    local a,b=table.unpack(s.balls)
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    cast(s,a,b) eq(a.drill.hp,.5)
    s.time=C.limit-dt
    step(s,1)
    assert(s.result and not a.drill and not b.drillHeld)
    print("PASS league HP basis and timeout")
end
do
    local s,a,b=setup()
    b.x=C.width/2
    local first=s.rinds[1]
    local distance,expected=math.huge,nil
    local angle=math.atan2(b.y-a.y,b.x-a.x)
    local x,y=b.x-(C.radius+C.spiral.radius)*math.cos(angle),b.y-(C.radius+C.spiral.radius)*math.sin(angle)
    for _,p in ipairs(first.chips) do
        local q=(x-p.tx)^2+(y-p.ty)^2
        if q<distance then distance,expected=q,p.id end
    end
    cast(s,a,b)
    assert(not C.rind.decode(s.rindWire)[expected] and #first.chips==4)
    local deadline=b.drillHeld
    b.hp=320
    local interval=(3.2-.4*72/330)*20*(1+72/330)/(C.width/2-C.radius)
    local ticks=math.ceil(interval/dt-1e-7)
    step(s,ticks-1)
    assert(b.drillHeld==deadline and a.drill.n==1)
    step(s,1) assert(a.drill.n==2)
    print("PASS nearest live chip, locked HP ratio and progress-based pickup",ticks)
end
do
    local s,a,b=setup()
    s.rinds[1].owner=2
    for _,p in ipairs(s.rinds[1].chips) do p.owner=2 end
    cast(s,a,b)
    local e=crash(s,b)
    assert(e.level==0 and e.amount==110 and #s.rinds[1].chips==5)
    s,a,b=setup()
    b.x,b.y=C.width-C.radius,a.y
    cast(s,a,b)
    e=crash(s,b)
    assert(e.level==5 and e.amount==150)
    print("PASS other seat's chips excluded, wall start now has time for five chips")
end
do
    local s,a,b=arena("Pea",0)
    b.manual,b.nextShot,b.aim=nil,0,math.pi/2
    b.vx=20
    assert(C.special(s,1,0))
    step(s,5)
    assert(#s.shots==1 and b.drawIn and b.hp==300)
    step(s,19) eq(b.x,112) eq(b.vx,14)
    step(s,1) assert(b.x>112)
    s,a,b=arena()
    b.x,b.y=112,80
    assert(C.special(s,1,0) and not b.drawIn)
    step(s,24) eq(b.x,112) eq(b.y,80)
    s,a,b=arena("Pea",0)
    s.time=C.limit-3*dt
    assert(C.special(s,1,0))
    step(s,3) assert(s.result and not a.drill and not b.drawIn and not b.drillSlow)
    print("PASS firing during pull, slow resumes, already centered, round cleanup")
end
for i=1,2 do
    for _,xy in ipairs({{160,80,215.75,80},{112,80,8.25,8.25},{100,93,8.25,151.75},
            {45,40,215.75,8.25},{75,80,8.25,80},{112,120,112,151.75}}) do
        local s,a,b=arena("Pea",0)
        if i==2 then s.balls={b,a} end
        a.x,a.y,b.x,b.y=table.unpack(xy)
        a.vx=42
        local ax,ay=a.x,a.y
        local input=math.atan2(b.y-a.y,b.x-a.x)
        assert(C.special(s,i,input))
        for k=1,24 do
            step(s,1)
            assert((b.x-a.x)^2+(b.y-a.y)^2>=4*C.radius^2-.001)
            eq(a.x,ax) eq(a.y,ay)
            assert(b.x>=C.radius and b.x<=C.width-C.radius and b.y>=C.radius and b.y<=C.height-C.radius)
        end
        eq(math.cos(a.lockAim-math.atan2(b.y-a.y,b.x-a.x)),1)
        assert((b.x-112)^2+(b.y-80)^2<=(C.spiral.clearance+C.spiral.center)^2)
        while s.time<1 and not b.drillHeld do step(s,1) end
        assert(b.drillHeld)
        local e=crash(s,b)
        eq(e.amount,110)
    end
end
print("PASS both seats, off-axis pulls, obstacle arcs, cannon on center, aim correction")
do
    local s,a,b=arena()
    a.x,a.y,b.x,b.y=23.52,139.71,10.35,151.75
    assert(C.special(s,1,math.atan2(b.y-a.y,b.x-a.x)))
    for k=1,24 do
        step(s,1)
        assert((b.x-a.x)^2+(b.y-a.y)^2>=4*C.radius^2-.001)
    end
    eq(b.x,112) eq(b.y,80) eq(a.x,23.52) eq(a.y,139.71)
    s,a,b=arena()
    a.x,b.x=112,134
    assert(C.special(s,1,0) and not b.drawIn)
    step(s,24) eq(b.x,134)
    print("PASS corner clearance and no outward pull near center")
end
do
    local s,a,b=arena("Husk",0)
    a.x=22
    assert(C.special(s,1,0))
    step(s,6)
    assert(C.special(s,2,math.pi))
    step(s,18)
    assert(not a.drawIn and not b.drawIn)
    eq((a.x+b.x)/2,112)
    assert(b.x-a.x>36)
    -- The second cannon pauses its wind-up while held, then answers.
    step(s,12)
    assert(b.drillHeld and b.pending=="Drill" and not a.drillHeld)
    local first,firstTicks=crash(s,b)
    assert(first.seat==2 and firstTicks==164 and b.hp==215 and a.hp==325)
    for k=1,40 do
        if a.drillHeld then break end
        step(s,1)
    end
    assert(a.drillHeld and not b.drillHeld)
    local second,secondTicks=crash(s,a)
    assert(second.seat==1 and secondTicks==168 and b.hp==215 and a.hp==215)
    assert(not a.drill and not b.drill and not a.drawIn and not b.drawIn)
    print("PASS staggered mirror pull, two separate impacts and releases")
end
for _,angle in ipairs({0,math.pi/2,.54,-.75,math.pi}) do
    local s,a,b=arena("Pea",100,150)
    b.x,b.y=C.width/2,C.height/2
    a.x,a.y=b.x-60*math.cos(angle),b.y-60*math.sin(angle)
    cast(s,a,b)
    local d=a.drill
    local start,previous=d.at,0
    for n=1,179 do
        step(s,1)
        assert(b.drillHeld and b.hp==150)
        local dist=(b.x-d.ox)^2+(b.y-d.oy)^2
        assert(dist>previous)
        previous=dist
        if n==90 then eq(C.spiralSeconds(b.drillHeld,s.time),1.5) end
        if n==179 then eq(C.spiralSeconds(b.drillHeld,s.time),.1) end
    end
    local e,n=crash(s,b)
    eq(e.t-start,3) assert(n==1 and e.amount==110 and b.hp==40)
    print("PASS 180-tick push for half health, angle",angle)
end
