-- Server timing and feedback regressions for the V66 controls.
math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local F=dofile("src/ImpactFeedback.luau")
local function step(s,n)
    for _=1,n do C.step(s,1/60) end
end
local function practice(id)
    local s=C.new({id,"Pea"},{0,0})
    local a,b=s.balls[1],s.balls[2]
    a.vx,a.vy,b.vx,b.vy,b.nextShot=0,0,0,0,math.huge
    assert(C.fireControl(s,1,"manual"))
    return s,a,b
end
local function tap(s)
    assert(C.fireControl(s,1,"down"))
    assert(C.fireControl(s,1,"up"))
end
local function near(x,y) return math.abs(x-y)<1e-6 end
local s,a,b=practice("Pea")
step(s,180)
assert(s.shotId==0 and a.manual)
tap(s)
a.aim=math.pi/2
step(s,1)
assert(s.shotId==1 and near(s.shots[1].vy,C.shotSpeed) and not a.bufferUntil)
step(s,38)
tap(s)
step(s,10)
assert(s.shotId==1,"early tap stored indefinitely")
tap(s)
step(s,1)
assert(s.shotId==2)
step(s,40)
tap(s)
step(s,7)
assert(s.shotId==2,"cooldown bypass")
step(s,1)
assert(s.shotId==3,"late click dropped")
step(s,39)
tap(s)
C.fireControl(s,1,"cancel")
step(s,15)
assert(s.shotId==3 and not a.pressed)
assert(C.fireControl(s,1,"down"))
step(s,97)
C.fireControl(s,1,"up")
step(s,120)
assert(s.shotId==6)
C.fireControl(s,1,"auto")
step(s,1)
assert(s.shotId==7)
step(s,47)
assert(s.shotId==7)
step(s,1)
assert(s.shotId==8)
print("PASS manual press, final flick, 150 ms buffer, cancel, continuous hold, no catch-up on R")
s,a,b=practice("Double")
step(s,120)
tap(s)
step(s,1)
assert(s.shotId==1 and a.second)
step(s,7)
assert(s.shotId==1)
step(s,1)
assert(s.shotId==2 and not a.second)
step(s,100)
assert(s.shotId==2)
s,a,b=practice("Pea")
a.hits=5
b.vy=52
a.aim=.235
step(s,1)
assert(near(s.shots[1].vx,math.cos(.235)*C.shotSpeed),"overrode correct lead")
step(s,36)
assert(s.shotId==5 and not a.nextBurst and b.hp<300)
print("PASS a single click finishes the pair, a five-shot volley preserves valid lead")
s,a,b=practice("Melon")
a.load="slice"
step(s,105)
assert(C.melonAim(s,1,84,47,true))
assert(C.melonAim(s,1,103,38,false))
step(s,17)
assert(s.shotId==3 and a.rounds==1 and not a.holding)
local mid
for _,m in ipairs(s.melons) do if m.index==2 then mid=m end end
assert(mid and near(mid.tx,103) and near(mid.ty,38))
step(s,112)
assert(s.shotId==3)
a.rounds,a.load=3,"giant"
C.melonAim(s,1,90,30,true)
C.melonAim(s,1,90,30,false)
step(s,1)
assert(a.raiseAt and s.shotId==3)
step(s,27)
assert(s.shotId==3)
step(s,1)
assert(s.shotId==4 and a.rounds==0 and s.melons[1].fruit=="giant")
step(s,112)
assert(s.shotId==4)
local n=C.new({"Nut","Pea"},{0,math.pi})
assert(not C.fireControl(n,1,"manual") and not C.turn(n,1,"reverse"))
print("PASS one tap completes three slices or the giant windup, no automatic extra throw, Nut excluded")
local scene={seat=1}
local u={kind="Pea"}
for i=1,5 do
    local e={kind="hit",shotId=i,seat=2,nx=1,ny=0}
    local count=F.reward(scene,e,i*.8)
    assert(count==(i==1 and 0 or i))
    F.hit(u,e,i*.8,count)
    if i==5 then assert(near(u.press.release,4.05)) end
end
assert(F.reward(scene,{kind="hit",seat=2,shotId=6},6)==0)
F.hit(u,{kind="hit",fruit="giant",direct=true},7,0)
assert(u.press.vertical and near(u.press.release,7.075))
F.hit(u,{kind="hit",fruit="giant",direct=false},8,0)
assert(not u.press.vertical and u.press.power<1.1)
F.hit(u,{kind="hit",lethal=true},9,0)
assert(near(u.press.release,9.1))
print("PASS hit string escalation and reset, direct vertical compression, weaker splash, 100 ms KO")

