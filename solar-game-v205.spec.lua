-- Drive actual server entry points at 60Hz, including wall and ring arbitration.
math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local function near(a,b) assert(math.abs(a-b)<1e-5,tostring(a).." differs from "..tostring(b)) end
local function duo(z,bean)
    local s=C.startDuel({"FirePea",z or "Pea"},{0,math.pi},nil,{bean~=false,true})
    local a,b=table.unpack(s.balls)
    a.x,a.y,b.x,b.y=50,80,170,80
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    a.nextShot,b.nextShot=0,math.huge
    assert(C.fireControl(s,1,"manual"))
    return s,a,b
end
local function step(s,n) for i=1,n do C.step(s,1/60) end end
local function control(s,key) assert(C.fireControl(s,1,key)) end
local function hold(s,n)
    control(s,"down")
    step(s,n)
    control(s,"up")
    step(s,1)
end
local function mark(b,k) b.sunRings=k end
assert(C.isPlayable("FirePea") and C.battleHP(C.plants.FirePea.life)==784)
for _,u in ipairs({{0,1},{59,1},{60,2},{119,2},{120,3},{155,3}}) do
    local s,a,b=duo()
    local ticks,k=table.unpack(u)
    b.nextShot=10
    hold(s,ticks)
    local q=assert(s.buds[1])
    assert(q.stage==k and #q.path==k+1 and not a.fireSince and a.series==1)
    near(a.nextShot-s.time,.8)
    near(q.speed,({185,215,250})[k])
    for j,v in ipairs(q.path) do
        near(v.blast,({8,14,22})[k]+(j-1)*2)
        near(v.power,({20,63,90})[k]*(1+.2*(j-1)))
        near(v.speed,q.speed*(1+.1*(j-1)))
        near(v.r,({3.6,5,6.5})[k]*(1+.1*(j-1)))
    end
    step(s,38)
    near(a.x,50-({7,14,26})[k])
    near(b.hp,840-({20,63,90})[k])
    near(b.fireRate,({.9,.85,.8})[k])
    assert(b.nextShot>10 and #s.buds==0)
    step(s,70)
    assert(not b.fireRate and not b.fireEnd and a.series==1)
    near(b.nextShot,10+({.04,.105,.2})[k])
end
do
    local s,a=duo()
    a.vx=52
    control(s,"down")
    for _,v in ipairs({{19,.94},{39,.8},{59,.65},{89,.43},{109,.26},{119,.2},{139,.2}}) do
        step(s,v[1]-math.floor(s.time*60+.5))
        local x=a.x
        step(s,1)
        near((a.x-x)*60,52*v[2])
    end
    control(s,"cancel")
    step(s,10)
    near(a.vx,52)
    assert(a.series==0 and not a.fireSince)
    control(s,"auto")
    step(s,49)
    assert(a.series==2 and a.fireStage==1)
end
do
    local s,a,b=duo()
    control(s,"auto")
    control(s,"down")
    step(s,122)
    assert(a.series==0 and a.fireSince)
    a.aim=.37
    control(s,"up")
    a.aim=-2
    step(s,1)
    assert(a.fireStage==3 and a.series==1)
    near(s.buds[1].nx,math.cos(.37))
    local p=C.flarePath(80,80,-math.pi*.75,3)
    assert(p[2].dx>0 and p[2].dy>0)
    local wall=C.flarePath(C.radius,80,math.pi,3)
    near(wall[1].d,0)
    assert(wall[2].dx>0)
end
for rings=1,3 do
    local s,a,b=duo()
    mark(b,rings)
    hold(s,120)
    step(s,45)
    near(b.hp,727.5)
    assert(a.contacts==1 and b.sunRings==rings)
    s,a,b=duo()
    mark(b,rings)
    b.y=95
    hold(s,0)
    step(s,148)
    near(b.hp,834)
    assert(a.contacts==1 and not b.fireRate)
    s,a,b=duo("Nut")
    b.x=90
    mark(b,rings)
    assert(C.bowl(s,2,0))
    step(s,5)
    near(b.x,90+105*5/60)
    local normal=C.bowlPath(50,80,0)
    local slow=C.bowlPath(50,80,0,nil,nil,5)
    local function distance(path)
        local d=0
        for i=2,#path do d=d+math.abs(path[i].x-path[i-1].x) end
        return d
    end
    near(distance(slow),distance(normal)*.5)
end
do
    local s,a,b=duo()
    b.x,b.y=11,94
    mark(b,3)
    hold(s,0)
    step(s,150)
    near(b.hp,828)
    assert(a.contacts==1 and not b.fireRate)
end
do
    local s,a,b=duo()
    mark(b,3)
    a.aim=math.atan2(3*C.height-6.5*(1+2.2+2.4+1.3),b.x-a.x)
    hold(s,120)
    step(s,124)
    near(b.hp,660)
    assert(a.contacts==1)
end
do
    local s,a,b=duo()
    control(s,"down")
    step(s,39)
    assert(C.special(s,1,0) and not a.fireSince)
    assert(not C.special(s,1,0))
    local start=s.time
    for f=1,100 do
        step(s,1)
        local count=f>=42 and 3 or f>=30 and 2 or f>=18 and 1 or 0
        assert(a.series==count)
        if count<3 then near(a.x,50) end
        if b.sunRings then assert(b.sunRings<=count) end
    end
    near(a.x,24)
    assert(not a.sunAt and a.sunUsed and b.sunRings==3 and not b.fireRate and not a.sunRings)
    near(b.hp,804)
    step(s,360)
    assert(b.sunRings==3 and b.hp==804)
    s.time=C.limit-2/60
    step(s,1)
    assert(b.sunRings==3 and not s.result)
    step(s,1)
    assert(s.result and not b.sunRings)
    local disabled=duo("Nut",false)
    assert(not C.special(disabled,1,0))
end
do
    local last=1
    for j=0,200 do
        local pace=C.flarePace(j*.01)
        assert(pace<=last+1e-8 and pace>=.2-1e-8 and last-pace<.012)
        last=pace
    end
    for k,n in ipairs({5,62,123}) do
        for _,v in ipairs({52,0,-52}) do
            local s,a=duo()
            -- Keep the longer draw clear of both the target and walls.
            a.x=v>0 and 56 or 133
            a.vx=v
            control(s,"down") step(s,n)
            local x=a.x
            control(s,"up")
            local peak=0
            for f=0,12 do
                step(s,1)
                if f==3 and v==0 then assert(x-a.x>C.firePea.shove[k]*.6) end
                peak=math.max(peak,x-a.x)
            end
            if v==52 then
                print(string.format("forward stage %d peak %.2f",k,peak))
                assert(peak>({5,10,18})[k])
            elseif v==0 then near(peak,C.firePea.shove[k]) end
            near(a.vx,v)
        end
    end
    local s,a=duo()
    a.y,a.vy=46,52
    hold(s,122)
    local y=a.y
    step(s,10)
    near(a.x,24) near(a.y-y,52/6)
    s,a=duo()
    mark(a,1) hold(s,120) step(s,12) near(a.x,37)
    s,a=duo()
    a.x=13
    hold(s,120) step(s,11)
    local rails=0
    for _,e in ipairs(s.events) do
        if e.kind=="emberSkid" then rails=rails+1 assert(e.kickWall==3 and e.nx==1) end
    end
    assert(rails==1 and a.x>=C.radius and not a.fireKick)
end
print("PASS FirePea thresholds, automatic and manual fire, recoil, banks, splash, recovery, annular hits, dash speed and nonstacking salvo")
