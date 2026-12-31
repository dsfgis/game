-- Server input, ring-only feedback, and which of three plants is marked.
math.atan2=math.atan2 or math.atan
math.randomseed(2157)
local C=dofile("src/Combat.luau")
local Bot=dofile("src/GardenBot.luau")(C)
local function duo(kind)
    local s=C.startDuel({"FirePea",kind or "Pea"},{0,math.pi},nil,{true,true})
    local a,b=table.unpack(s.balls)
    a.x,a.y,b.x,b.y=48,80,152,80
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    a.nextShot,b.nextShot=0,math.huge
    assert(C.fireControl(s,1,"manual"))
    return s,a,b
end
local function step(s,n)
    for f=1,n do C.step(s,1/60) end
end
local function near(x,y) assert(math.abs(x-y)<1e-5,tostring(x).." vs "..tostring(y)) end
local function fire(s,k)
    assert(C.fireControl(s,1,"down"))
    step(s,60*(k-1))
    assert(C.fireControl(s,1,"up"))
    step(s,1)
end
-- Cross multiple rings on several legs. Even a delayed first contact after
-- a bank must use the original shot's base power exactly once.
for k,amount in ipairs({6,18.9,27}) do
    for _,afterBank in ipairs({false,true}) do
        local s,a,b=duo()
        if not afterBank then b.sunRings=3 end
        b.y=100
        fire(s,k)
        local q=assert(s.buds[1])
        if afterBank then
            for j=1,120 do
                if q.leg==2 then break end
                step(s,1)
            end
            assert(q.leg==2 and not q.graze)
            b.sunRings=3
        end
        step(s,300)
        near(840-b.hp,amount)
        assert(a.contacts==1 and not b.fireRate and not b.fireEnd)
    end
    local s,a,b=duo()
    b.sunRings=3
    fire(s,k)
    step(s,180)
    near(840-b.hp,({25,78.8,112.5})[k])
    assert(a.contacts==1)
end
print("PASS first touch before/after bank, one graze at 6/18.9/27 or single pierce at 25/78.8/112.5")
do
    local s,a,b=duo("Frost")
    b.frostReady=true
    assert(C.startFrost(s,2))
    b.y=135
    local m=b.mirror
    m.x,m.y,m.vx,m.vy,m.seek=100,80,0,0,100
    local hp=b.hp
    assert(C.visibleTarget(a,b,m.x,m.y)==m)
    assert(C.special(s,1,0))
    step(s,165)
    assert(not b.sunRings and not m.sunRings and b.hp==hp)
    print("PASS hitting an image alone never marks the real fighter")
end
for seat=1,2 do
    local s,a,b=duo("Frost")
    if seat==2 then s.balls={b,a} end
    local other=3-seat
    assert(C.special(s,seat,0))
    step(s,120)
    assert(b.sunRings==3)
    b.frostReady=true
    assert(C.startFrost(s,other))
    local m=b.mirror
    m.x,m.y=100,80
    b.echo={x=87,y=122,uid=100,vx=0,vy=50,ends=s.time+1.3,side=1,seek=12,kind="Frost"}
    local g=b.echo
    assert(C.visibleTarget(a,b,m.x,m.y)==b)
    assert(C.visibleTarget(a,b,g.x,g.y)==b)
    local ox,oy,tx,ty=b.x,b.y,g.x,g.y
    assert(C.swapTarget(b,s.time)==g and C.swap(s,other))
    near(b.x,tx) near(b.y,ty) near(g.x,ox) near(g.y,oy)
    assert(b.sunRings==3 and not m.sunRings and not g.sunRings)
    assert(C.visibleTarget(a,b,ox,oy,g)==b)
    a.sight={x=ox,y=oy,untilTime=99}
    Bot.act(s,seat,4)
    assert(not a.sight)
    step(s,390)
    assert(b.sunRings==3 and b.mirror and not b.echo and not b.mirror.sunRings)
    s.time=C.limit-1/60
    step(s,1)
    assert(s.result and not b.sunRings)
    local ns,na,nz=duo("Frost")
    assert(not nz.sunRings and not na.sunUsed)
end
print("PASS both seats, third image, farthest swap, mark follows real body after five seconds and resets on match end")
