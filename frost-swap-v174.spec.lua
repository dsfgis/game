-- Exercise actual combat steps, including manual shot timing and both seats.
math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local Bot=dofile("src/GardenBot.luau")(C)
math.randomseed(174)
local dt=1/60
local function close(x,y)
    assert(math.abs(x-y)<1e-6,tostring(x).." should be "..tostring(y))
end
local function onTarget(u,z)
    local d=math.atan2(z.y-u.y,z.x-u.x)
    close(math.cos(u.aim),math.cos(d))
    close(math.sin(u.aim),math.sin(d))
end
local function stand(i,rival)
    local kinds={"Pea","Pea"}
    kinds[i],kinds[3-i]="Frost",rival or "Pea"
    local s=C.startDuel(kinds,{0,math.pi})
    local a,z=s.balls[i],s.balls[3-i]
    a.x,a.y,z.x,z.y=44,82,186,95
    a.vx,a.vy,z.vx,z.vy=0,0,0,0
    a.nextShot,z.nextShot=math.huge,math.huge
    a.frostReady=true
    assert(C.startFrost(s,i))
    a.mirror.x,a.mirror.y=91,38
    a.aim=-2.131
    return s,a,z
end
local function step(s,n)
    for _=1,n do C.step(s,dt) end
end
for i=1,2 do
    local s,a,z=stand(i)
    local x,y=a.mirror.x,a.mirror.y
    a.mirror.x,a.mirror.y=z.x,z.y
    assert(not C.swap(s,i) and C.swapAimLeft(a,s.time)==0)
    a.mirror.x,a.mirror.y=x,y
    a.vx,a.vy,z.vx,z.vy=30,40,-12,31
    a.mirror.vx,a.mirror.vy=0,50
    a.nextShot=s.time+2
    assert(C.swap(s,i))
    close(a.x,x) close(a.y,y) close(a.vx,0) close(a.vy,50)
    close(a.swapAt,3.8) close(a.nextShot,2) close(C.swapAimLeft(a,s.time),1)
    onTarget(a,z) onTarget(a.mirror,z)
    for f=1,59 do
        a.aim=-2.51
        C.step(s,dt)
        onTarget(a,z) onTarget(a.mirror,z)
        assert(not C.swap(s,i))
        close(C.swapAimLeft(a,s.time),1-f/60)
    end
    a.aim=-1.23
    step(s,1)
    close(C.swapAimLeft(a,s.time),0) close(a.aim,-1.23)
    assert(not s.result and #s.buds==0)
end
print("PASS swap is immediate for both seats, 59 moving updates, exact expiry, blocked and repeat attempts")
local s,a,z=stand(1)
a.mirror.free,a.mirror.ends,a.frostUsed=nil,.1,nil
assert(C.swap(s,1))
close(a.swapAt,4.8)
step(s,7)
assert(not a.mirror)
z.vy=-35
step(s,18)
onTarget(a,z)
close(C.swapAimLeft(a,s.time),35/60)
a.frostReady=true
assert(C.startFrost(s,1))
close(a.swapAt,3.8)
step(s,34)
onTarget(a,z)
close(C.swapAimLeft(a,s.time),dt)
step(s,1)
close(C.swapAimLeft(a,s.time),0)
print("PASS temporary mirror expiry and ultimate do not shorten or renew tracking")
s,a,z=stand(1)
a.echo={x=109,y=136,vx=-50,vy=0,uid=2,ends=1.3,seek=1.3,side=-1,hp=a.hp,aim=0}
a.nextShot,a.series=0,3
step(s,1)
assert(a.pending=="Spike" and a.wind)
local due,when=a.nextShot,a.wind
assert(C.swap(s,1) and a.swapUid==2)
onTarget(a,z) onTarget(a.mirror,z) onTarget(a.echo,z)
z.vy=29
while s.time+1e-7<when do step(s,1) end
assert(#s.buds==3 and a.series==4 and a.nextShot==due)
for _,q in ipairs(s.buds) do
    assert(q.k=="Spike")
    local d=math.atan2(z.y-q.y,z.x-q.x)
    close(q.nx,math.cos(d)) close(q.ny,math.sin(d))
end
print("PASS farthest echo swap during windup, three spike bearings, charge and cadence unchanged")
s,a,z=stand(1)
a.nextShot=0
assert(C.fireControl(s,1,"manual") and C.swap(s,1))
step(s,12)
assert(#s.buds==0 and a.series==0)
assert(C.fireControl(s,1,"down") and C.fireControl(s,1,"up"))
step(s,1)
assert(#s.buds==2 and a.series==1 and not a.pressed)
for _,q in ipairs(s.buds) do
    assert(q.k=="Frost")
    local d=math.atan2(z.y-q.y,z.x-q.x)
    close(q.nx,math.cos(d)) close(q.ny,math.sin(d))
end
step(s,51)
assert(a.series==1)
print("PASS manual input still requires a trigger, one press buys one volley")
s,a,z=stand(2,"Frost")
z.frostReady=true
assert(C.startFrost(s,1))
z.mirror.x,z.mirror.y=130,38
a.aim=0
assert(C.swap(s,2))
onTarget(a,z.mirror)
onTarget(a.mirror,z.mirror)
Bot.act(s,2,5)
onTarget(a,z.mirror)
assert(math.abs(a.aim)<1e-6)
z.hp=0
step(s,1)
assert(s.result and C.swapAimLeft(a,s.time)==0)
print("PASS visible decoy remains eligible, bot respects assist and result clears the window")
