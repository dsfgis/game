math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local skin=dofile("src/GardenSkin.luau")
local function stage(d,y,opponent)
    local s=C.new({"Torch",opponent or "Pea"},{0,math.pi})
    local a,b=s.balls[1],s.balls[2]
    a.x,a.y,b.x,b.y=55,80,55+d,80+(y or 0)
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    a.nextShot,b.nextShot=.05,math.huge
    return s,a,b
end
local function step(s,frames)
    s.history=s.history or {}
    for i=1,frames do
        C.step(s,1/60)
        for _,e in ipairs(s.events) do s.history[e.id]=e end
    end
end
local function count(s,k,fx,amount)
    local n=0
    for _,e in ipairs(s.history) do
        if e.kind==k and e.fx==fx then
            n=n+1
            if amount then assert(e.amount==amount,e.fx.." damage "..e.amount) end
        end
    end
    return n
end
assert(C.plants.Torch.damage==14 and C.plants.Torch.interval==.86 and C.dragon.speed==160 and C.plants.Torch.speed==56 and C.dragon.reach==96 and C.plants.Torch.life==330 and C.plants.Torch.price==225)
-- Toggle and release a single click. Head-on, touching, lateral, end of range.
for _,d in ipairs({16.6,32,54,72,88,96}) do
    local s,a,b=stage(d)
    C.fireControl(s,1,"manual")
    C.fireControl(s,1,"down") C.fireControl(s,1,"up")
    step(s,35)
    assert(b.hp==286 and a.heat==20 and count(s,"hit","Flare",14)==1)
    local start=b.burn.at-1
    for i=1,3 do
        while s.time+1/60<start+i-1e-8 do step(s,1) end
        assert(b.hp==289-i*3,"early tick")
        step(s,1)
        assert(b.hp==286-i*3 and a.heat==20 and not b.pushEnd,"tick")
    end
    step(s,240)
    assert(b.hp==277 and not b.burn and count(s,"hit","Ember",3)==3 and a.heat==20)
end
for _,cfg in ipairs({{96.1,0,0},{88,20,20},{88,38.1,0},{51,39,0},{51,-36,20},{22,24,0},{56,0,0,math.pi}}) do
    local s,a,b=stage(cfg[1],cfg[2])
    a.aim=cfg[4] or 0
    C.fireControl(s,1,"manual") C.fireControl(s,1,"down")
    step(s,36)
    assert(a.heat==cfg[3] and b.hp==(cfg[3]==20 and 286 or 300),"wave boundary")
end
do
    local ref=C.new({"Puff","Pea"},{0,math.pi})
    local p,target=ref.balls[1],ref.balls[2]
    p.vx,p.vy,target.vx,target.vy,p.nextShot,target.nextShot=0,0,0,0,0,math.huge
    step(ref,1)
    local q=ref.buds[1]
    assert(q.k=="Puff" and math.abs(q.x-p.x+q.left-C.dragon.reach)<1e-6,"spore endpoint")
    local move=C.new({"Torch","Pea"},{0,math.pi})
    local b=move.balls[1]
    local x,y=b.x,b.y
    step(move,15)
    assert(math.abs(b.x-x-14)<1e-6 and C.turn(move,1,math.pi/2))
    step(move,15)
    assert(math.abs(b.y-y-14)<1e-6,"speed after turn")
    local auto,caster,victim=stage(96.1)
    step(auto,36)
    assert(caster.series==0 and not victim.burn and #auto.buds==0,"auto beyond reach")
    victim.x=caster.x+96
    step(auto,33)
    assert(caster.series==1 and victim.hp==286 and caster.heat==20,"auto at maximum reach")
end
print("PASS Puff endpoint 96, speed 56 before and after turn, auto boundary 96 / 96.1")
local s,a,b=stage(64)
step(s,10)
assert(b.hp==300 and s.buds[1].k=="Flare","instant hit")
a.aim=math.pi
step(s,300)
assert(a.heat==20 and b.hp==277 and not b.burn,"wave should keep original heading")
print("PASS forward moving wave, range, aim, edge, touch, manual, miss, exact 3 x 3 burn, no passive energy")
s,a,b=stage(60)
step(s,232)
assert(b.hp==221 and a.heat==100 and a.pending=="Wyrm" and count(s,"hit","Flare",14)==5)
assert(count(s,"hit","Ember",3)==3)
local due=a.wind
C.fireControl(s,1,"manual")
while s.time+1/60<due-1e-8 do step(s,1) end
assert(a.pending=="Wyrm" and a.heat==100)
step(s,1)
assert(a.heat==0 and not a.pending and s.buds[1].k=="Wyrm","automatic release")
step(s,200)
assert(b.hp==90 and count(s,"hit","Scorch",3)==4 and not b.burn and count(s,"hit","Wyrm",110)==1 and count(s,"bloom","Wyrm")==1)
assert(count(s,"hit","Ember",3)==6 and count(s,"gather","Wyrm")==1 and #s.buds==0)
for _,offset in ipairs({0,10.8,11.2,21.8,22.5}) do
    s,a,b=stage(60)
    a.heat=80
    step(s,30)
    b.y=b.y+offset
    C.fireControl(s,1,"manual")
    step(s,180)
    local power=offset<=11 and 110 or offset<=22 and 55 or 0
    assert(b.hp==277-power-(offset==0 and 12 or 0) and a.heat==0 and not a.wind,"wing "..offset)
end
print("PASS five breaths, uninterrupted burn clock, manual automatic discharge, 110 / 55 / 0, one hit and cleanup")
s,a,b=stage(50,0,"Torch")
b.nextShot=a.nextShot
step(s,300)
assert(a.hp==135 and b.hp==135 and a.heat==0 and b.heat==0 and count(s,"hit","Wyrm",110)==2,"mirror")
s,a,b=stage(58,0,"Nut")
local old=b.frontGuard
step(s,32)
assert(a.heat==20 and b.frontGuard<old)
local used=b.frontGuard
C.fireControl(s,1,"manual")
step(s,184)
assert(b.frontGuard==used and count(s,"hit","Ember",3)==3)
s,a,b=stage(54)
a.heat=80
step(s,24)
a.stunUntil,a.stunVX,a.stunVY=s.time+.43,0,0
local was=a.wind
step(s,27)
assert(a.wind>was+.42 and a.heat==100 and not s.result)
step(s,81)
assert(count(s,"hit","Wyrm",110)==1)
print("PASS mirror, guard, burn bypasses guard, stunned summon resumes")
s,a,b=stage(16.6)
a.heat,b.hp=80,115
step(s,92)
local lethal
for _,e in ipairs(s.history) do if e.lethal then lethal=e end end
assert(s.result==1 and lethal and lethal.fx=="Wyrm" and lethal.flight>=0)
assert(lethal.drakeX>55 and lethal.drakeX<=b.x and lethal.drakeY==80)
assert(count(s,"hit","Wyrm",110)==1)
print("PASS point-blank finishing dive records its actual flight position")
local feedback=dofile("src/ImpactFeedback.luau")
for _,test in ipairs({{"Flare",false,.052},{"Wyrm",false,.04},{"Wyrm",true,.09},{"Ember",false,.012}}) do
    local u={}
    feedback.hit(u,{fx=test[1],direct=test[2],nx=1,ny=0},0,0)
    assert(u.press.dragon and u.press.release==test[3])
    assert(feedback.sample(u,0)==u.press.power and feedback.sample(u,test[3])==u.press.power)
    assert(feedback.sample(u,.5)==0)
end
print("PASS display-only holds of 52 ms for breath, 40 ms for wing and 90 ms for core")
local meshes={}
for _,g in ipairs(skin.dragonFX()) do
    assert(g.freeze and #g.faces<10000 and #g.faces>16)
    for _,v in ipairs(g.points) do
        assert(v[4]>=0 and v[4]<=0xffffff and math.abs(v[5]^2+v[6]^2+v[7]^2-1)<.00001)
    end
    meshes[g.name]=true
end
for _,k in ipairs({"GoldTongue","SolarCrest","SunDrake","SolarWingL","SolarWingR","FireMote","WarmAsh","BreathStream","DrakeJaw","DrakeScale","FireCrown","CinderLeaf","FlameHeart","FlameCurl","DrakeClawL","DrakeClawR","ScorchBed","ScorchCoal","DrakeSmoke"}) do assert(meshes[k]) end
local m={} m.__mul=function()return m end setmetatable(m,m)
local function frame() return m end
local D=dofile("src/Dragon.luau")(frame,frame)
assert(D.prepare(nil)==0 and D.prepare(.15)==0 and D.prepare(-.06)==0)
assert(D.prepare(.11)<D.prepare(.053) and D.prepare(.053)<D.prepare(0))
for _,light in ipairs({false,true}) do
    local seen={}
    local function emit(name,cf,x,y,z,t)
        assert(meshes[name] and cf==m and x>0 and y>0 and z>0 and t>=0 and t<=1,name)
        seen[name]=true
    end
    for i=0,72 do
        local t=i/72
        local travel=(C.dragon.reach-C.dragon.start)/C.dragon.speed
        D.front(m,travel*t,1+t*4,travel*(1-t),light,light,emit,nil,nil,t>.65)
        D.hit(m,t*.46,false,light,light,emit)
        D.fly(m,t*1.76-.86,.86,light,light,emit)
        D.wall(m,t*3.5,3.2,3.5,light,light,emit)
        D.trail(m,{born=0,length=242,id=2},t*5,2/15,C.dragon,light,light,emit)
        D.burn(m,t,light,light,emit,t,t)
        D.finale(m,m,m,m,3.25*t,1.98,light,light,emit)
        D.hit(m,t*.46,true,light,light,emit)
    end
    for name in pairs(meshes) do assert(seen[name],name) end
end
local function collect(callback)
    local n={}
    callback(function(name) n[name]=(n[name] or 0)+1 end)
    return n
end
local prev=0
for _,heat in ipairs({0,20,40,60,80}) do
    local total=0
    D.charge(m,m,1,heat,false,false,function() total=total+1 end)
    assert(heat==0 and total==0 or total>prev)
    prev=total
end
for _,time in ipairs({.14,.35,.455,.626,.83}) do
    local list=collect(function(e) D.fly(m,time-.86,.86,false,false,e) end)
    assert((list.SunDrake~=nil)==(time>.299))
end
local graze=collect(function(e) D.hit(m,.122,true,false,false,e,false) end)
local core=collect(function(e) D.hit(m,.122,true,false,false,e,true) end)
assert(not graze.FireCrown and core.FireCrown and core.FireMote>graze.FireMote)
local timing=dofile("src/ShowTiming.luau")
local trail={born=0,length=185,id=2}
local hot=collect(function(e) D.trail(m,trail,1.1,2/15,C.dragon,false,false,e) end)
local cold=collect(function(e) D.trail(m,trail,3.1,2/15,C.dragon,false,false,e) end)
local clear=collect(function(e) D.trail(m,trail,4.51,2/15,C.dragon,false,false,e) end)
assert(hot.ScorchCoal and hot.FlameCurl and hot.ScorchBed and cold.ScorchBed and not cold.ScorchCoal and next(clear)==nil)
local blast=collect(function(e) D.wall(m,.111,3.2,3.5,false,false,e) end)
assert(blast.FlameHeart and blast.FlameCurl and blast.DrakeSmoke and blast.ScorchBed==2)
assert(next(collect(function(e) D.wall(m,3.51,3.2,3.5,false,false,e) end))==nil)
assert(timing.impact.Torch==1.98 and timing.duration.Torch==3.04)
local late=collect(function(e) D.finale(m,m,m,m,3.2,timing.impact.Torch,false,false,e) end)
assert(next(late)==nil)
local flash=collect(function(e) D.charge(m,m,1,20,false,false,e,.06) end)
local rest=collect(function(e) D.charge(m,m,1,20,false,false,e,.23) end)
local flare=collect(function(e) D.hit(m,.03,false,false,false,e) end)
local clear=collect(function(e) D.hit(m,D.flareLife,false,false,false,e) end)
assert(flash.FlameCurl==2 and not rest.FlameCurl)
assert(flare.FlameHeart and flare.FlameCurl==4 and not flare.FireCrown and next(clear)==nil)
print("PASS 19 baked effects, heat confirmation, summon, graze vs direct, finale cleanup, sparse mode, reduced motion and finite dimensions")
