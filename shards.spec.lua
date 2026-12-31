math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local R=C.rind
local W,H,r=C.width,C.height,C.radius
local function close(a,b) return math.abs(a-b)<.00001 end
local function step(s,n)
    for _=1,n do C.step(s,1/60) end
end
local function new(k)
    local s=C.new({"Husk",k or "Pea"},{0,math.pi})
    local a,b=s.balls[1],s.balls[2]
    a.x,a.y,b.x,b.y=60,80,W-r,14
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    a.nextShot,b.nextShot=math.huge,math.huge
    return s,a,b
end
local function shell(s,x,y,nx,ny,owner)
    local q={owner=owner or 1,k="Husk",id=#s.buds+1+s.eventId,born=s.time,
        x=x,y=y,nx=nx,ny=ny,speed=C.plants.Husk.travel}
    table.insert(s.buds,q)
end
local function check(s)
    local list=R.decode(s.rindWire)
    assert(#s.rindWire==8*#s.rinds)
    local n=0
    for _,v in ipairs(s.rinds) do
        for _,p in ipairs(v.chips) do
            local d=assert(list[p.id])
            assert(d.owner==p.owner and close(d.land,p.land) and close(d.tx,p.tx) and close(d.ty,p.ty))
            assert(p.land>p.born and p.tx>=0 and p.tx<=W and p.ty>=0 and p.ty<=H)
            assert(close(p.tx,0) or close(p.tx,W) or close(p.ty,0) or close(p.ty,H))
            assert(#p.legs==3 and #d.legs==3)
            local len=0
            for j,l in ipairs(p.legs) do
                local m=d.legs[j]
                assert(close(l.start,m.start) and close(l.stop,m.stop) and close(l.tx,m.tx) and close(l.ty,m.ty))
                local dist=math.sqrt((l.tx-l.x)^2+(l.ty-l.y)^2)
                len=len+dist
                assert(close(dist/(l.stop-l.start),R.speed),"speed along each leg")
                local x,y,fixed,nx,ny,index=R.position(d,(l.start+l.stop)/2)
                assert(not fixed and index==j and close(nx,l.nx) and close(ny,l.ny))
                assert(close(x,(l.x+l.tx)/2) and close(y,(l.y+l.ty)/2))
                local ex,ey,pinned=R.position(d,l.stop)
                assert(close(ex,l.tx) and close(ey,l.ty) and pinned==(j==3))
                if j<3 then
                    local nextLeg=p.legs[j+1]
                    assert(close(nextLeg.nx,(l.tx==0 or l.tx==W) and -l.nx or l.nx))
                    assert(close(nextLeg.ny,(l.ty==0 or l.ty==H) and -l.ny or l.ny))
                end
            end
            assert(close(len/(p.land-p.born),R.speed),"full flight speed")
            list[p.id]=nil
            n=n+1
        end
    end
    assert(not next(list))
    return n
end
local function last(s,fx)
    for j=#s.events,1,-1 do
        if s.events[j].fx==(fx or "Shard") then return s.events[j] end
    end
end
local function burst(s)
    shell(s,W-1,80,1,0)
    step(s,1)
    assert(check(s)==5 and #s.buds==0)
    for _,p in ipairs(s.rinds[1].chips) do
        if p.tx>30 and p.tx<W-30 and (p.ty<.01 or p.ty>H-.01) then return p end
    end
    error("missing accessible chip")
end
local function stand(b,p)
    b.x,b.y=math.max(r,math.min(W-r,p.tx)),math.max(r,math.min(H-r,p.ty))
end
assert(C.plants.Husk.price==250 and C.plants.Husk.life==325 and C.plants.Husk.interval==2.8)
assert(R.count==5 and R.damage==8 and R.speed==640 and R.bounces==2 and R.radius==3.75 and C.plants.Husk.damage==60)
assert(close(W/R.speed,.35) and C.plants.Husk.travel==235 and R.knockSpeed==720)
local s,a,b=new()
a.nextShot=.05
step(s,24)
assert(close(a.firedAt,.4))
step(s,168)
assert(close(a.firedAt,3.2) and a.series==2 and not C.canTurn(a,s.time))
for _,pair in ipairs({{0,60},{15,36},{25,17},{45,0}}) do
    s,a,b=new()
    b.y=80+pair[1]
    shell(s,W-1,80,1,0)
    step(s,1)
    assert(300-b.hp==pair[2] and check(s)==5)
    assert((b.wallRush~=nil)==(pair[1]==0),"only a direct hit can carry a target to the wall")
end
print("PASS 2.8s cadence, wind, 60/36/17 hit zones and clean miss")

s,a,b=new()
local p=burst(s)
b.x,b.y=R.position(p,p.born+.08)
step(s,5)
assert(b.hp==292 and last(s).pinned==false and last(s).seat==2 and a.dealt==8)
assert(check(s)==4 and not R.decode(s.rindWire)[p.id])
step(s,150)
stand(b,p)
step(s,20)
assert(b.hp==292,"spent flight shard pinned again")
print("PASS in-flight hit consumes exactly one chip, no second wall hit")

s,a,b=new()
p=burst(s)
local original=s.rindWire
step(s,175)
stand(a,p)
step(s,23)
assert(a.hp==325 and b.hp==300 and check(s)==5 and s.rindWire==original)
s.time=87
a.x,a.y=60,80
stand(b,p)
step(s,1)
assert(b.hp==292 and last(s).pinned and check(s)==4)
step(s,20)
assert(b.hp==292 and a.contacts==1 and a.dealt==8 and not R.decode(s.rindWire)[p.id])
local fresh=new()
assert(not fresh.rinds and not fresh.rindWire)
print("PASS own wall harmless, 87s contact once, removal, credit and fresh round")

s,a,b=new()
p=burst(s)
step(s,120)
b.x,b.y=p.tx,p.ty==0 and 12.05 or H-12.05
step(s,1)
assert(b.hp==300 and check(s)==5,"hit from outside enlarged wall range")
b.y=p.ty==0 and 11.95 or H-11.95
step(s,1)
assert(b.hp==292 and check(s)==4 and last(s).pinned,"enlarged edge missed")
print("PASS 640 units/s, two reflections, third wall anchors, 3.75 radius and wall edge threshold")

s,a,b=new("Nut")
p=burst(s)
step(s,170)
stand(b,p)
b.aim=math.atan2(p.ty-b.y,p.tx-b.x)
step(s,1)
assert(last(s).face=="front" and last(s).guard==25 and b.hp==444 and b.blocks==1)
assert(check(s)==4 and a.dealt==6)
s,a,b=new()
p=burst(s)
step(s,170)
stand(b,p)
b.hp=8
step(s,1)
assert(s.result==1 and last(s).lethal and b.hp==0)
print("PASS wall direction, Nut guard, one block and lethal damage")

for _,corner in ipairs({{0,0,1,1},{W,0,-1,1},{0,H,1,-1},{W,H,-1,-1}}) do
    s,a,b=new()
    b.x,b.y=112,80
    local x,y,u,v=table.unpack(corner)
    shell(s,x,y,-u,0)
    step(s,1)
    assert(check(s)==5)
    for _,q in ipairs(s.rinds[1].chips) do
        assert(q.nx*u>0 and q.ny*v>0 and q.land-q.born>=H/R.speed-1e-6)
    end
end
s,a,b=new("Husk")
shell(s,W,80,1,0,1)
shell(s,0,80,-1,0,2)
step(s,1)
assert(check(s)==10 and #s.rindWire==16)
assert(s.rinds[1].owner==1 and s.rinds[2].owner==2)
print("PASS four corner fans and two same-tick shots with distinct owners")

s,a,b=new()
b.x,b.y=140,80
shell(s,140,80,1,0)
step(s,1)
assert(b.hp==240 and check(s)==5)
for _,q in ipairs(s.rinds[1].chips) do assert(not q.clear) end
step(s,2)
assert(b.hp==240,"overlap stacked damage")
s,a,b=new()
p=burst(s)
step(s,170)
stand(b,p)
b.x,b.vx=b.x-13,26*60
step(s,1)
assert(b.hp==292 and last(s).pinned,"skipped swept contact")
print("PASS no immediate stack at centre, swept wall hit between frames")

s,a,b=new("Husk")
a.x,a.y,b.x,b.y=45,12,179,140
for n=1,32 do
    s.time=n*2.74
    shell(s,W,80,1,0,1)
    shell(s,0,80,-1,0,2)
    step(s,1)
end
assert(#s.rindWire==512 and check(s)==320)
print("PASS 320 concurrent pieces, 512 byte snapshot, no oldest-first culling")

-- A snapshot changing only one bit can retain all other decoded paths.
local cached=R.decode(s.rindWire)
local again=R.decode(s.rindWire,cached)
for id,q in pairs(cached) do assert(again[id]==q) end
assert(not next(R.decode("",again)))
print("PASS last snapshot cache reused for live IDs and released on clean round")

-- Isolate one path and intercept it on each individual leg. A returning chip
-- must strike from its reflected direction, also for front/back guard tests.
for j=1,3 do
    s,a,b=new()
    p=burst(s)
    local v=s.rinds[1]
    v.chips,v.mask={p},p.bit
    local l=p.legs[j]
    s.time=l.start
    b.x,b.y=R.position(p,(l.start+l.stop)/2)
    step(s,math.ceil(30*(l.stop-l.start)))
    local e=assert(last(s))
    assert(not e.pinned and e.banks==j-1 and close(e.nx,l.nx) and close(e.ny,l.ny))
    assert(b.hp==292 and a.contacts==1 and s.rindWire=="")
    step(s,100)
    assert(b.hp==292 and #s.rinds==0)
end
print("PASS first leg, bank one and bank two deal exactly one hit from the incoming direction")

-- The target crosses the reflected path between simulation
-- samples; a check at either endpoint alone would fail to see it.
s,a,b=new()
p=burst(s)
local v=s.rinds[1]
v.chips,v.mask={p},p.bit
local leg=p.legs[2]
s.time=(leg.start+leg.stop)/2
local x,y=R.position(p,s.time+1/120)
b.x,b.y,b.vx=x-24,y,48*60
step(s,1)
assert(last(s).banks==1 and b.hp==292 and a.dealt==8)
print("PASS fast relative motion cannot skip a reflected chip")

-- At an exact corner both components reverse and consume just one bank.
do
    local corner
    for _,up in ipairs({true,false}) do
        local cx,cy=up and 144 or 80,80
        local mask=up and 8 or 1
        local wire=string.pack("<I2I2I2BB",20,cx*100,cy*100,up and 32 or 160,mask)
        corner=false
        for _,q in pairs(R.decode(wire)) do
            for index=1,2 do
                local l,n=q.legs[index],q.legs[index+1]
                if (l.tx==0 or l.tx==W) and (l.ty==0 or l.ty==H) then
                    assert(close(l.nx,-n.nx) and close(l.ny,-n.ny))
                    corner=true
                end
            end
        end
        assert(corner,"missing corner bank")
    end
end
print("PASS exact corner entry reverses both components and counts once")

-- Strip the shards after the direct hit to check the shove independently.
local function fireAt(k,x,y,nx,ny)
    local state,owner,victim=new(k)
    victim.x,victim.y=x,y
    shell(state,x,y,nx,ny)
    step(state,1)
    state.rinds,state.rindWire=nil,nil
    return state,owner,victim
end
for _,k in ipairs({"Pea","Double","Melon","Husk","Loop","Frost","Leaf","Corn"}) do
    s,a,b=fireAt(k,94,45,1,0)
    local full=C.plants[k].life
    assert(b.wallRush and b.hp==full-60)
    b.vx,b.vy=-42,17
    step(s,10)
    assert(b.wallRush and b.x<W-r and b.y==45 and b.hp==full-60)
    step(s,1)
    assert(not b.wallRush and close(b.x,W-r) and close(b.y,45) and b.hp==full-70)
    assert(b.vx==-42 and b.vy==17 and a.contacts==2 and a.dealt==70)
    step(s,6)
    assert(b.x<W-r and b.hp==full-70)
end
for _,k in ipairs({"Torch","Boxer","Puff"}) do
    s,a,b=fireAt(k,94,45,1,0)
    local hp=b.hp
    assert(not b.wallRush and b.pushEnd)
    step(s,16)
    assert(close(b.x,122) and not b.pushEnd and b.hp==hp and a.contacts==1)
end
print("PASS wall carry for eight ranged plants; turn users keep 28-unit shove")

-- An intact shell mitigates both hits. Guard can activate during a shove
-- without clearing it, and need not restart after reaching the wall.
for _,mode in ipairs({"ordinary","powered","during","rolling"}) do
    for seat=1,2 do
        s,a,b=new("Nut")
        if seat==1 then s.balls[1],s.balls[2]=b,a end
        b.x,b.y=94,45
        if mode=="powered" or mode=="rolling" then assert(C.special(s,seat,0)) end
        if mode=="rolling" then assert(C.bowl(s,seat,math.pi)) end
        shell(s,94,45,1,0,3-seat)
        step(s,1)
        s.rinds,s.rindWire=nil,nil
        assert(b.wallRush and not b.pushEnd and b.hp==405 and b.blocks==1)
        local x=b.x
        step(s,3)
        assert(b.wallRush and close(b.x-x,36) and close(b.y,45))
        if mode=="during" then assert(C.special(s,seat,0) and b.wallRush) end
        local g=b.aegis
        step(s,8)
        assert(not b.wallRush and close(b.x,W-r) and close(b.y,45))
        local crash=assert(last(s,"Crush"))
        assert(crash.amount==8.5 and b.hp==396.5)
        assert(b.aegis==g and (mode=="ordinary" or g.bonus==(mode=="during" and 1.7 or 10.7)))
        if mode=="rolling" then assert(b.rollUntil and b.vx<0) end
        step(s,3)
        assert(a.contacts==2 and b.hp==396.5)
    end
end
for _,dy in ipairs({15,25,45}) do
    s,a,b=new("Nut")
    b.y=80+dy
    assert(C.special(s,2,0))
    shell(s,W-1,80,1,0)
    step(s,1)
    assert(not b.wallRush and not b.pushEnd and b.aegis)
    assert(b.hp==450-(dy==15 and 27 or dy==25 and 12.8 or 0))
end
s,a,b=new("Nut")
b.x,b.y=115,60
assert(C.special(s,2,0))
shell(s,b.x,b.y,.6,.8)
step(s,1)
s.rinds,s.rindWire=nil,nil
step(s,10)
assert(not b.wallRush and close(b.y,H-r) and close(b.x,115+(H-r-60)*.75))
assert(a.contacts==2 and b.aegis)
s,a,b=new("Nut")
b.x,b.y,b.hp=115,60,45
assert(C.special(s,2,0))
shell(s,115,60,1,0)
step(s,1)
assert(s.result==1 and not b.aegis and not b.wallRush and a.contacts==1)
print("PASS direct coconut vs both Nut seats, guard before/during push, active roll, single crush, diagonal, splash and lethal")

for _,d in ipairs({{1,0},{0,1},{-1,0},{0,-1},{.6,.8},{-.8,-.6}}) do
    s,a,b=fireAt("Pea",124,60,d[1],d[2])
    local left=24
    while b.wallRush and left>0 do step(s,1) left=left-1 end
    assert(left>0 and b.hp==230 and a.dealt==70 and a.contacts==2)
    assert(b.x==r or b.x==W-r or b.y==r or b.y==H-r)
    assert(close((b.x-124)*d[2],(b.y-60)*d[1]))
end
local u=math.sqrt(.5)
s,a,b=fireAt("Pea",W-r-60,H-r-60,u,u)
step(s,12)
assert(b.x==W-r and b.y==H-r and a.dealt==70 and a.contacts==2)
s,a,b=fireAt("Pea",W-r,54,1,0)
step(s,2)
assert(b.hp==230 and a.contacts==2 and not b.wallRush)
s,a,b=new()
b.x,b.y,b.hp=115,60,60
shell(s,115,60,1,0)
step(s,1)
assert(s.result==1 and not b.wallRush and b.hp==0 and a.dealt==60)
print("PASS four walls, diagonal, corner, point-blank and 60 HP lethal without phantom crush")
