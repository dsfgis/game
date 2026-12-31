-- Integrate each leg independently, including nearly zero-length corners,
-- then compare swept contacts and frame partitions in the actual simulator.
local F=dofile('src/FirePea.luau')
local C={width=320,height=160,radius=8,muzzle=12,roundHP=function(n)return n end}
local function event(s,kind,seat,x,y,num,nx,ny)
    local e={kind=kind,id=#s.events+1,nx=nx,ny=ny}
    s.events[#s.events+1]=e
    return e
end
F.install(C,event,function(s,t,v) s.hits=s.hits+1 t.hp=t.hp-v end)
local function near(a,b) assert(math.abs(a-b)<.00001,tostring(a).." vs "..tostring(b)) end
local path=C.flarePath(40,80,0,3,false)
local checks=0
for bank=1,3 do
    local l=path[1+bank]
    local deficit=0
    for _,duration in ipairs({0,.0001,.012,.043,.084,.143,.49,1.11}) do
        local scale=math.min(l.window,duration)
        local d={d=l.speed*duration,speed=l.speed,thrust=l.thrust,window=l.window}
        local prev=0
        for step=0,200 do
            local time=duration*step/200
            local dist,speed=C.flareDistance(d,time)
            assert(dist>=prev-1e-7 and dist<=l.speed*time+.00001 and speed>0)
            deficit=math.max(deficit,time-dist/l.speed)
            prev=dist
            checks=checks+1
        end
        near(prev,d.d)
        if duration>0 then
            local _,crest=C.flareDistance(d,scale*.5)
            near(crest,l.speed*(1+.65*l.thrust))
            local _,endSpeed=C.flareDistance(d,scale)
            near(endSpeed,l.speed)
        end
    end
    assert(deficit<=({.01532,.02686,.04057})[bank])
    near(l.window,({.096,.128,.156})[bank])
    local _,v1=C.flareDistance(l,l.window*.249)
    local _,v2=C.flareDistance(l,l.window*.649)
    near(v1,l.speed*(1-l.thrust))
    near(v2,({371.525,438.45,510.9})[bank])
    print('PASS bank',bank,'minimum speed',l.speed*(1-l.thrust),'peak',l.speed*(1+.65*l.thrust),'max time deficit ms',deficit*1000)
end
for _,p in ipairs({C.flarePath(41,20,0,1),C.flarePath(44,95,.3,2),C.flarePath(25,40,-.4,3,true),{path[1]}}) do
    for _,l in ipairs(p) do
        assert(not l.thrust)
        near(C.flareDistance(l,.034),math.min(.034*l.speed,l.d))
    end
end
local function start(gap,rings)
    local l=path[4]
    local z={x=l.x-gap-l.r-C.radius,y=80,oldY=80,hp=840,nextShot=math.huge,sunRings=rings}
    local s={time=0,events={},hits=0,balls={{},z}}
    local q={k='FirePea',id=1,x=l.x,y=l.y,nx=l.dx,ny=l.dy,speed=l.speed,owner=1,leg=4,stage=3,along=0,path=path}
    return s,z,q
end
for _,hz in ipairs({30,60,120,240}) do
    local s,z,q=start(145)
    local t=0
    for j=1,math.ceil(hz*.24) do
        t=t+1/hz
        s.time=t
        assert(not F.travel(s,q,1/hz))
        near(q.along,C.flareDistance(path[4],t))
        near(q.x,path[4].x-q.along)
    end
    for _,gap in ipairs({.01,1,3,7,12,19,27,44,67,123}) do
        for _,moving in ipairs({false,true}) do
            local s,z,q=start(gap,3)
            local hit=false
            for j=1,hz do
                s.time=j/hz
                z.oldY=z.y
                if moving then z.y=z.y+21/hz end
                if F.travel(s,q,1/hz) then hit=true break end
            end
            assert(hit and s.hits==1)
            local e=s.events[#s.events]
            assert(e.kind=='hit' and e.direct and e.contact=='pierce' and e.banks==3)
            near(z.hp,660)
            if not moving then
                local delay=s.time-gap/325
                assert(delay>=-1e-7 and delay<.04057+1/hz)
            end
        end
    end
    print('PASS motion, 10 static and 10 moving close or long third-bank hits at Hz',hz)
end
local corner=C.flarePath(40,40,-math.pi*.75,3,false)
assert(corner[2].dx>0 and corner[2].dy>0)
local s,z,q=start(0)
z.x,z.y=235,66
q.leg,q.path=1,corner
q.x,q.y=corner[1].x,corner[1].y
local t=corner[1].d/corner[1].speed+.049
s.time=t
assert(not F.travel(s,q,t))
assert(q.leg==2 and s.events[1].kind=='bank' and #s.events==1)
near(q.along,C.flareDistance(corner[2],.049))
print('PASS single corner, carry residual time, unboosted charges and salvo, samples',checks)

for _,hz in ipairs({30,60,120,240}) do
 for k,expected in ipairs({7,14,26}) do
  for _,factor in ipairs({1,.5}) do
   local b={x=90,y=80,vx=0,vy=24,sunRings=factor==.5 and 1 or nil,
          fireKick={stage=k,dx=-1,dy=0,left=C.firePea.kick[k]}}
   for j=1,hz do
    F.recoil(b,1/hz)
    b.y=b.y+b.vy/hz
   end
   assert(not b.fireKick)
   near(90-b.x,expected*factor)
   near(b.y,104)
  end
 end
 local b={x=8.05,y=75,vx=0,vy=0,fireKick={stage=3,dx=-1,dy=0,left=.16}}
 F.recoil(b,1/hz)
 assert(not b.fireKick and b.fireRail==3)
 print('PASS recoil full/half at all three levels, lateral motion, rail',hz)
end

-- In a point-blank third bank, the damage must not wait for any release animation.
-- Move the target progressively away until a full five 30 Hz ticks are required.
for ticks,gap in ipairs({.2,3,12,28,44}) do
    local s,z,q=start(gap,3)
    for j=1,ticks do
        s.time=j/30
        local done=F.travel(s,q,1/30)
        assert((done==true)==(j==ticks),'premature or late third-bank hit at gap '..gap)
    end
    assert(s.hits==1 and s.events[#s.events].kind=='hit')
    near(z.hp,660)
    print("PASS short exit to ring",gap,"frames",ticks,"damage",840-z.hp)
end
