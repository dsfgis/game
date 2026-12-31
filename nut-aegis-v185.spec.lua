math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local function tick(s,n)
    for _=1,n do C.step(s,1/60) end
end
local function duel(seat,armed)
    local ids,beans={"Double","Double"},{true,true}
    ids[seat],beans[seat]="Nut",armed
    local s=C.startDuel(ids,{0,math.pi},nil,beans)
    local nut,target=s.balls[seat],s.balls[3-seat]
    for _,v in ipairs(s.balls) do
        v.vx,v.vy,v.manual=0,0,true
    end
    nut.x,nut.y,target.x,target.y=100,80,181,80
    assert(nut.maxHP==1260 and nut.charges==2 and nut.frontGuard==25)
    assert((C.special(s,seat,0) or false)==armed)
    tick(s,15)
    return s,nut,target
end
local function touch(s,nut,target,index)
    local x,y=C.aegisOffset(nut.aegis,index,s.time)
    target.x,target.y=nut.x+x*1.4,nut.y+y*1.4
    local before=target.hp
    tick(s,1)
    local dealt=before-target.hp
    target.x,target.y=181,80
    return dealt
end
for seat=1,2 do
    local s,nut,t=duel(seat,false)
    assert(not nut.aegis and not C.canAegis(nut) and not C.startAegis(s,seat))
    assert(C.nut.orbDamage.thunder==25 and C.nut.orbDamage.flame==30 and C.nut.orbDamage.ice==20)
    s,nut,t=duel(seat,true)
    assert(C.canDeploy(t) and not C.special(s,seat,0))
    assert(touch(s,nut,t,1)==30 and not C.canDeploy(t))
    tick(s,26)
    assert(t.stunUntil and not C.canDeploy(t))
    tick(s,1)
    assert(not t.stunUntil and C.canDeploy(t),"target must be free at frame 27")
    tick(s,16)
    assert(touch(s,nut,t,2)==0,"another orb hit before frame 45")
    assert(touch(s,nut,t,2)==38,"second orb failed on frame 45")
    tick(s,52)
    assert(touch(s,nut,t,1)==0,"thunder rearmed before frame 99")
    assert(touch(s,nut,t,1)==30,"thunder did not rearm on frame 99")
    tick(s,44)
    assert(touch(s,nut,t,3)==26 and t.iceRate==.6)
end
print("PASS both seats, unarmed denial, unchanged regular orbs, 27-frame stun, 45/99-frame shared and per-orb recovery")

-- Actual health lost, after guard, is counted once. A capped charge
-- survives the lock and cannot leak into the following contact.
for seat=1,2 do
    local s,a,b=duel(seat,true)
    a.aim=0
    local function shoot()
        s.shotId=s.shotId+1
        s.shots[1]={id=s.shotId,x=a.x+12,y=a.y,vx=-C.shotSpeed,vy=0,owner=3-seat,born=s.time}
        tick(s,1)
    end
    shoot()
    assert(a.hp==1254 and a.aegis.bonus==1.2)
    for j=2,14 do shoot() end
    assert(a.aegis.bonus==16)
    assert(touch(s,a,b,2)==54 and a.aegis.bonus==0 and a.aegis.lost==0)
    shoot()
    assert(a.aegis.bonus==1.6 and touch(s,a,b,1)==0 and a.aegis.bonus==1.6)
    tick(s,42)
    assert(math.abs(touch(s,a,b,1)-31.6)<1e-6 and a.aegis.bonus==0)
    tick(s,44)
    assert(touch(s,a,b,3)==26)
end
print("PASS 20% counter based on guarded HP loss, cap 16, blocked contact preserves charge, one successful hit consumes it")
