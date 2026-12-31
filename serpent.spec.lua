-- Run with Lua 5.3+ or Fengari from D:/game.
math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local function testArena(second,large)
    local s=(large and C.startDuel or C.new)({"Torch",second or "Pea"},{0,math.pi})
    local a,b=s.balls[1],s.balls[2]
    for _,u in ipairs(s.balls) do u.vx,u.vy,u.manual=0,0,true end
    s.history={}
    return s,a,b
end
local function advance(s,n)
    for k=1,n do
        local last=s.eventId
        C.step(s,1/60)
        if s.eventId>last then
            for _,e in ipairs(s.events) do
                if e.id>last then s.history[#s.history+1]=e end
            end
        end
    end
end
local function events(s,k)
    local out={}
    for _,e in ipairs(s.history) do if e.fx==k then out[#out+1]=e end end
    return out
end
local function near(x,y) assert(math.abs(x-y)<.00001,tostring(x).." expected "..y) end
local function start(s)
    assert(C.special(s,1,0) and not C.special(s,1,0))
    local d=s.balls[1].serpent
    assert(d and #d.path==24 and d.path[1]<0 and not d.drops[1] and d.speed==80 and d.phase=="seek")
    return d
end
do
    local s,a,b=testArena()
    a.stunUntil=1 assert(not C.special(s,1,0))
    a.stunUntil=nil a.butterUntil=2 assert(not C.special(s,1,0))
    a.butterUntil=nil assert(not a.serpentUsed)
    assert(not C.startSerpent(s,2))
    local d=start(s)
    advance(s,11) assert(not d.drops[1])
    advance(s,1) assert(d.drops[1] and not d.drops[1].down)
    local x,y=d.drops[1].x,d.drops[1].y
    advance(s,36) assert(math.abs(d.path[1])<.02)
    b.x,b.y=x,y
    advance(s,11) near(b.hp,300)
    advance(s,1) near(b.hp,288)
    assert(d.drops[1].down and d.level==0)
    b.x,b.y=215,151
    advance(s,81) assert(d.level==1) near(d.speed,96)
    advance(s,758) assert(a.serpent and s.time<15)
    advance(s,1)
    assert(not a.serpent and not s.serpents and a.serpentUsed and not C.special(s,1,0))
    local sky,blast=events(s,"PearlFall"),events(s,"PearlBurst")
    assert(#sky==5 and #blast==5)
    for k=1,5 do
        near(sky[k].t,.2+(k-1)*2) near(blast[k].t,1+(k-1)*2)
        near(sky[k].x,blast[k].x) near(sky[k].y,blast[k].y)
    end
    print("PASS once, status locks, 0.8s entry, fixed warnings, direct hit, all five drops, cleanup")
end
do
    local s,a,b=testArena("Torch",true)
    start(s)
    assert(C.special(s,2,0))
    -- Different positions for each warning, including midpoints inside the
    -- old 19-unit edge margin. Both casters should choose the same center.
    local pairs={{24,32,130,108},{209,149,48,150},{9,36,11,89},
        {214,138,213,59},{57.5,9,162,12}}
    for k,p in ipairs(pairs) do
        advance(s,k==1 and 11 or 71)
        a.x,a.y,b.x,b.y=p[1],p[2],p[3],p[4]
        a.vx,a.vy,b.vx,b.vy=6,5,-3,7
        advance(s,1)
        local x,y=(a.x+b.x)/2,(a.y+b.y)/2
        local warnings=events(s,"PearlFall")
        assert(#warnings==k*2)
        for i,u in ipairs(s.balls) do
            local e=warnings[2*k-2+i]
            assert(e.index==k and e.seat==i)
            near(e.x,x) near(e.y,y)
            local q=u.serpent.drops[#u.serpent.drops]
            assert(q.index==k and not q.down)
            near(q.x,x) near(q.y,y)
        end
        a.x,a.y,b.x,b.y=33,60,175,97
        advance(s,48)
        local impacts=events(s,"PearlBurst")
        assert(#impacts==k*2)
        for i=1,2 do
            local e=impacts[2*k-2+i]
            assert(e.index==k and e.seat==i)
            near(e.x,x) near(e.y,y)
            near(e.t-warnings[2*k-2+i].t,C.serpent.air)
        end
    end
    print("PASS both casters lock each moving midpoint, including all four edges, until impact")
end
do
    local s,a,b=testArena(nil,true)
    a.x,a.y=34,12
    assert(C.special(s,1,0))
    a.x,a.y,b.x,b.y=9,9,9,28
    local d=a.serpent
    for frame=1,294 do
        advance(s,1)
        if frame==12 then near(d.drops[1].x,9) near(d.drops[1].y,18.5) end
        if frame>48 then
            local x,y=d.path[1],d.path[2]
            assert(x>=0 and y>=0 and x<=C.width and y<=C.height,"entry arc left the court")
        end
    end
    print("PASS corner midpoint keeps its true position and the entering dragon stays in bounds")
end
for _,offset in ipairs({10.01,29,29.01}) do
    local s,a,b=testArena()
    local d=start(s)
    advance(s,59)
    local q=d.drops[1]
    b.x,b.y=q.x+offset,q.y
    advance(s,1)
    near(b.hp,offset<=29 and 294 or 300)
end
do
    local s,a,b=testArena()
    local d=start(s)
    a.x,a.y=207,132
    b.x,b.y=185,27
    advance(s,60)
    b.x,b.y=d.path[1],d.path[2]
    advance(s,1) near(b.hp,293)
    for k=1,95 do
        b.x,b.y=d.path[1],d.path[2]
        advance(s,1)
    end
    assert(#events(s,"SerpentHit")==1,"a sustained overlap hit twice")
    b.x,b.y=199,22 advance(s,20)
    b.x,b.y=d.path[9],d.path[10]
    local hp=b.hp
    advance(s,1)
    near(hp-b.hp,3.5+d.level)
    assert(#events(s,"SerpentHit")==2)
    print("PASS blast edge and miss, head priority and one continuous contact across all segments")
end
for _,scale in ipairs({false,true}) do
    for level=0,5 do
        local s,a,b=testArena(nil,scale)
        local d=start(s)
        a.x,a.y=207,132 b.x,b.y=170,133
        advance(s,61)
        local hp=(scale and 924 or 330)
        d.level=level
        a.x,a.y=d.path[1],d.path[2]
        a.hp=hp-90
        a.heat=level==5 and 84 or 0
        advance(s,1)
        near(a.hp,C.roundHP(hp-90+hp*(2+math.floor(level/2))*.005))
        assert(d.gifts==1 and d.energy==8+4*math.floor(level/2))
        if level==5 then
            assert(a.pending=="Wyrm" and a.heat==100)
            advance(s,52)
            assert(a.heat==0 and not a.pending and a.serpent and a.attack=="Wyrm")
        end
    end
end
do
    local s,a,b=testArena(nil,true)
    local d=start(s)
    b.x,b.y=212,152
    for n=1,898 do
        a.x,a.y=207,22
        if n==65 or n==130 or n==260 or n==475 or n==761 then
            a.x,a.y=d.path[1],d.path[2]
        end
        advance(s,1)
        if n==65 then assert(a.hp==924 and a.heat==8) end
        if n==130 then assert(d.gifts==1) end
    end
    local gifts=events(s,"SerpentGift")
    assert(#gifts==3 and d.gifts==3)
    for n=2,3 do assert(gifts[n].t-gifts[n-1].t>=3-1e-7) end
    print("PASS six tiers at both HP scales, full HP energy, pending Wyrm, cooldown and three-gift cap")
end
do
    local s,a,b=testArena("Torch",true)
    local d=start(s)
    assert(C.special(s,2,0))
    for k=1,840 do
        advance(s,1)
        for _,u in ipairs(s.balls) do
            local q=u.serpent
            assert(q and q.level<=5 and q.speed<=160.00001)
            for j=3,23,2 do
                local len=math.sqrt((q.path[j]-q.path[j-2])^2+(q.path[j+1]-q.path[j-1])^2)
                assert(len>13.7 and len<14.001)
            end
        end
    end
    assert(#events(s,"PearlBurst")==10 and d.level>0 and b.serpent.level>0)
    b.hp=0 advance(s,1)
    assert(s.result==1 and not a.serpent and not b.serpent and not s.serpents)
    print("PASS two independent dragons, fixed arc spacing and KO cleanup")
end
do
    local s,a,b=testArena(nil,true)
    local d=start(s)
    advance(s,600)
    assert(d.phase=="hunt" and d.level==5 and not d.target and #d.drops==0)
    advance(s,209)
    near(d.speed,160)
    local hunted=false
    for _,e in ipairs(events(s,"SerpentHit")) do
        if e.level==5 and e.direct then near(e.amount,17) hunted=true end
    end
    assert(hunted and d.phase=="hunt")
    advance(s,1)
    assert(d.phase=="rise" and not d.available)
    local x,y=d.path[1],d.path[2]
    local hits,gifts=#events(s,"SerpentHit"),#events(s,"SerpentGift")
    a.hp,a.x,a.y=700,x,y
    b.x,b.y=d.path[11],d.path[12]
    advance(s,51)
    assert(d.phase=="dive" and not d.available)
    near(d.path[1],x) near(d.path[2],y)
    near(a.hp,700)
    assert(#events(s,"SerpentHit")==hits and #events(s,"SerpentGift")==gifts)
    advance(s,40)
    assert(not a.serpent and not s.serpents and a.serpentUsed)
    for _,fx in ipairs({"SerpentRise","SerpentDive","SerpentCrash","SerpentImpact"}) do
        assert(#events(s,fx)==1,fx)
    end
    near(events(s,"SerpentRise")[1].t,13.5)
    near(events(s,"SerpentDive")[1].t,14.35)
    near(events(s,"SerpentCrash")[1].t,15)
    print("PASS natural full pursuit, max speed, three phases, no airborne damage or healing, one impact")
end
-- Isolate the last 1.5 seconds at every possible level, including no
-- pearls. A moving target can dodge a mark even when already locked.
for level=0,5 do
    local inner,outer=9+level,22+level*2
    for _,offset in ipairs({0,inner,inner+.01,outer,outer+.01}) do
        local s,a,b=testArena(nil,true)
        local d=start(s)
        d.level=level
        s.time=13.5-1/60
        advance(s,51)
        assert(d.phase=="rise" and not d.tx)
        b.x,b.y,b.vx,b.vy=108,75,25,0
        advance(s,1)
        local tx,ty=d.tx,d.ty
        near(tx,b.x+25*.16) near(ty,b.y)
        b.x,b.y,b.vx=tx+offset,ty,0
        local hp=b.hp
        advance(s,38)
        near(b.hp,hp) near(d.tx,tx) near(d.ty,ty)
        advance(s,20)
        local hit=events(s,"SerpentImpact")
        local crash=events(s,"SerpentCrash")
        assert(#crash==1 and #hit==(offset<=outer and 1 or 0))
        near(crash[1].x,tx) near(crash[1].y,ty)
        local power=14+level*5
        near(hp-b.hp,offset<=inner and power or offset<=outer and power*.5 or 0)
    end
end
print("PASS levels 0-5, fixed lock, exact core/splash boundaries, miss, no residual damage")
do
    local s,a,b=testArena("Torch",true)
    start(s)
    assert(C.special(s,2,0))
    advance(s,870)
    a.hp,b.hp=1,1
    advance(s,30)
    assert(s.result=="simultaneous" and not s.serpents and not a.serpent and not b.serpent)
    assert(#events(s,"SerpentCrash")==2 and #events(s,"SerpentImpact")==2)
    print("PASS simultaneous lethal dives resolve on the same tick")
end
