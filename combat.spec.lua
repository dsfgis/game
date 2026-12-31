math.atan2=math.atan2 or math.atan
local Combat = dofile("src/Combat.luau")
assert(loadfile("src/Duel.client.luau"))
assert(loadfile("src/Duel.server.luau"))
math.randomseed(3101)
local dt = 1/60
local function pair(a,b)
    return Combat.new({a,b},{0,math.pi})
end
local function tick(s,n)
    for _=1,n do Combat.step(s,dt) end
end
local function near(a,b) return math.abs(a-b)<1e-6 end
local function speed(b) return math.sqrt(b.vx*b.vx+b.vy*b.vy) end
assert(Combat.width==224 and Combat.height==160)
local expanded = pair("Pea","Nut")
local left,right = expanded.balls[1],expanded.balls[2]
assert(left.x+right.x == Combat.width and left.y == Combat.height/2)
assert(right.x > 120 and right.y > 72)
right.vx, right.vy = Combat.speed,Combat.speed
right.x, right.y = Combat.width-Combat.radius,Combat.height-Combat.radius
Combat.step(expanded,dt)
assert(right.vx < 0 and right.vy < 0)
assert(near(right.x,Combat.width-Combat.radius-dt*Combat.speed))
assert(near(right.y,Combat.height-Combat.radius-dt*Combat.speed))
local s = pair("Nut","Pea")
s.balls[1].orbs={} -- ordinary rams after depletion
local a,b = s.balls[1],s.balls[2]
a.x,b.x = 50,60
Combat.step(s,dt)
assert(b.hp == 280 and a.vx < 0 and b.vx > 0)
a.vx,b.vx = 0,0
a.x,b.x = 50,60
tick(s,5)
assert(b.hp == 280)
b.x = 71
Combat.step(s,dt)
b.x,a.aim = 60,math.pi
Combat.step(s,dt)
assert(b.hp == 260 and s.entries == 2)
s = pair("Double","Nut")
a,b = s.balls[1],s.balls[2]
a.vx,b.vx = 0,0
tick(s,67)
assert(#s.shots == 1 and s.shots[1].vx > 0)
a.aim = math.pi/2
tick(s,10)
assert(#s.shots == 2 and s.shots[2].vy > 79)
local fired=0
for _,event in ipairs(s.events) do
    if event.kind=="fire" then
        fired=fired+1
        local shot=s.shots[fired]
        assert(math.abs(event.nx*Combat.shotSpeed-shot.vx)<1e-6)
        assert(math.abs(event.ny*Combat.shotSpeed-shot.vy)<1e-6)
    end
end
assert(fired==2)
print("PASS: first and retargeted second shot report their actual direction")
s = pair("Pea","Nut")
a,b = s.balls[1],s.balls[2]
a.vx,b.vx,b.hp = 0,0,8
tick(s,47)
assert(#s.shots == 0)
tick(s,2)
assert(#s.shots == 1)
tick(s,60)
assert(s.result == 1 and b.hp == 0)
local finish = s.time
tick(s,10)
assert(s.time == finish)
s = pair("Pea","Pea")
a = s.balls[1]
a.x,a.vx = Combat.radius,-Combat.speed
Combat.step(s,dt)
assert(near(a.x,Combat.radius+Combat.speed*dt) and a.vx>0 and near(speed(a),Combat.speed) and near(a.vy,0))
print("PASS: scripts parse, reflection, contact reset, mass response, shell direction, burst retarget, pea timing and terminal result")
assert(loadfile("src/CourtView.luau"))
local f=Combat.field(1,{Position={X=-176,Y=4.728,Z=96},Size={X=224*2/15,Z=160*2/15}})
for _,p in ipairs({{0,0},{224,160},{112,80},{Combat.startPosition(1)},{Combat.startPosition(2)}}) do
    local x,z=Combat.toWorld(f,p[1],p[2])
    local u,v=Combat.fromWorld(f,x,z)
    assert(math.abs(u-p[1])<.0001 and math.abs(v-p[2])<.0001)
end
local x,z=Combat.toWorld(f,0,0)
assert(near(x,-176-224/15) and near(z,96-160/15) and near(f.scale,Combat.studsPerUnit))
for i=1,2 do
    local sx,sz=Combat.toWorld(f,Combat.startPosition(i))
    assert(near(sx,f.x+(i==1 and -1 or 1)*224*2/15*7/24) and near(sz,f.z))
end
local demo=pair("Double","Pea")
for _,ball in ipairs(demo.balls) do ball.vx,ball.vy=0,0 end
tick(demo,77)
local seen={}
for _,shot in ipairs(demo.shots) do
    assert(shot.id and not seen[shot.id])
    seen[shot.id]=true
end
assert(#demo.shots>1)
print("PASS: world bounds, click projection inverse, unique projectile IDs")
local fast=pair("Nut","Pea")
assert(near(fast.balls[1].vx*f.scale,9.6) and near(-fast.balls[2].vx*f.scale,52*2/15))
assert(math.abs(Combat.shotRadius*f.scale*2-.96)<1e-6)
local fires={}
for _,e in ipairs(demo.events) do
    if e.kind=="fire" and e.seat==1 then fires[#fires+1]=e end
end
assert(#fires==2 and math.abs(fires[2].t-fires[1].t-Combat.double.gap)<=dt)
assert(fires[1].id<fires[2].id and fires[1].x==demo.balls[1].x+Combat.muzzle)
local function graze(offset)
    local test=pair("Pea","Nut")
    local target=test.balls[2]
    test.balls[1].vx,target.vx,target.vy=0,0,0
    test.shots={{id=1,owner=1,x=target.x-20,y=target.y+offset,vx=2400,vy=0,born=0}}
    tick(test,1)
    return test
end
local grazeHit=graze(Combat.radius+Combat.shotRadius-.01)
assert(grazeHit.balls[2].hp==441 and #grazeHit.shots==0 and grazeHit.events[1].kind=="hit")
assert(graze(Combat.radius+Combat.shotRadius+.01).balls[2].hp==450)
tick(grazeHit,21)
assert(#grazeHit.events==0)
local parallel=Combat.new({"Nut","Nut"},{math.pi/2,math.pi/2})
tick(parallel,600)
assert(parallel.meleeHits>=2 and parallel.balls[2].hp<450)
local tie=pair("Nut","Nut")
tie.balls[1].hp,tie.balls[2].hp=8,8
tick(tie,100)
assert(tie.result=="simultaneous")
for _,hp in ipairs({224,225,226}) do
    local match=pair("Pea","Nut")
    match.balls[1].hp,match.balls[2].hp=150,hp
    match.time=Combat.limit-dt
    tick(match,1)
    assert(match.timeout and match.result==(hp==225 and "draw" or hp<225 and 1 or 2))
end
print("PASS: melee speed, swept grazing shots, burst timing, event expiry, parallel shells, draws and timed verdicts")
local function clash(k1,k2,v)
    local state=pair(k1,k2)
    local a,b=state.balls[1],state.balls[2]
    a.x,b.x=90,90+2*Combat.radius
    a.vx,b.vx=v,-v
    tick(state,1)
    local ev=state.events[1]
    assert(ev.kind=="contact" and ev.nx==1 and ev.force>0 and ev.force<=1)
    return ev.force,#state.events
end
local light,leaves=clash("Pea","Double",8)
local heavy,nuts=clash("Nut","Nut",Combat.meleeSpeed)
assert(light<heavy and leaves==1 and nuts==3)
print("PASS: a single contact per pair, including non-damaging impacts")

-- Repeat collisions in all nine ordered match-ups, with and without a
-- glancing component. The first impact must not change later travel speeds.
local function rally(k1,k2,angleA,angleB,nearWall)
    local state=Combat.new({k1,k2},{angleA,angleB})
    local a,b=state.balls[1],state.balls[2]
    a.orbs,b.orbs={},{}
    a.hp,b.hp=10000,10000
    a.nextShot,b.nextShot=math.huge,math.huge
    a.x,b.x=95,95+2*Combat.radius+.01
    if nearWall then
        a.x,b.x=Combat.width-3*Combat.radius-.2,Combat.width-Combat.radius-.1
    end
    local va,vb=speed(a),speed(b)
    local encounters=0
    local held=0
    for i=1,900 do
        -- This fixture measures physical response without temporary elemental slows.
        if k1=="Nut" then a.orbs={} end
        if k2=="Nut" then b.orbs={} end
        local was=state.contact
        Combat.step(state,dt)
        assert(near(speed(a),va) and near(speed(b),vb),"impact altered speed")
        if state.contact and not was then encounters=encounters+1 end
        held=state.contact and held+1 or 0
        assert(held<6,"pair stuck on rebound "..k1.."/"..k2)
        for _,ball in ipairs(state.balls) do
            assert(ball.x>=Combat.radius and ball.x<=Combat.width-Combat.radius)
            assert(ball.y>=Combat.radius and ball.y<=Combat.height-Combat.radius)
        end
    end
    return encounters
end
local collisions=0
for _,ka in ipairs({"Nut","Double","Pea"}) do
    for _,kb in ipairs({"Nut","Double","Pea"}) do
        local count=rally(ka,kb,0,math.pi,false)
        assert(count>=1,"expected initial head-on contact")
        local glance=rally(ka,kb,.49,math.pi-.18,false)
        assert(glance>=1,"expected glancing contact")
        collisions=collisions+count+glance+rally(ka,kb,0,math.pi,true)
    end
end
assert(rally("Nut","Pea",0,0,false)>=1)
-- Preserve actual incoming velocity, not just the defaults for this species.
local modified=pair("Nut","Double")
local m,n=modified.balls[1],modified.balls[2]
m.orbs={}
m.x,n.x=80,96.5
m.vx,m.vy,n.vx,n.vy=67,22,-50,-8
local mv,nv=speed(m),speed(n)
tick(modified,1)
assert(modified.contact and near(speed(m),mv) and near(speed(n),nv))
print("PASS: invariant speeds for all nine match-ups, glances, overtaking and wall impacts",collisions)

-- Test the actual automatic cadence, with no input from a client.
do
    local function practice()
        local state=pair("Pea","Pea")
        local a,b=state.balls[1],state.balls[2]
        a.vx,b.vx,b.nextShot=0,0,math.huge
        assert(a.hp==300 and a.hits==0 and a.fired==0)
        return state,a,b
    end
    local function series(state,seconds)
        local times,normal,last={},0,0
        for _=1,math.floor(seconds*60) do
            tick(state,1)
            for _,e in ipairs(state.events) do
                if e.id>last then
                    last=e.id
                    if e.kind=="fire" then
                        if e.burst then
                            assert(e.burst==#times+1 and e.burst<=5)
                            if #times>0 then assert(near(e.t-times[#times],8/60)) end
                            times[#times+1]=e.t
                        else normal=normal+1 end
                    elseif e.kind=="hit" then
                        assert(e.amount==(e.burst and 8 or 12))
                    end
                end
            end
        end
        assert(#times==5 and state.balls[1].cycle==1)
        return normal
    end
    local state,a,b=practice()
    a.aim=math.pi
    assert(series(state,8.7)==10 and b.hp==300 and a.fired==0 and a.hits==0)
    state,a,b=practice()
    b.x=a.x+35
    assert(series(state,4.79)==5 and b.hp==300-5*12-5*8)
    assert(a.fired==0 and a.hits==0 and b.cycle==0)
    state,a,b=practice()
    b.x=a.x+Combat.muzzle+Combat.radius+Combat.shotRadius+.69*Combat.shotSpeed -- Preserve the late-hit window.
    a.fired,a.hits,a.nextShot=9,4,0
    state.shots={{id=1,owner=1,x=b.x-12,y=b.y,vx=180,vy=0,born=0,cycle=0}}
    state.shotId=1
    assert(series(state,.79)==1 and a.fired==0 and a.hits==0 and b.hp==276)
    assert(not a.nextBurst and not a.burstIndex)
    tick(state,3)
    assert(a.fired==1 and a.hits==0)
    print("PASS: ten misses, five hits, same tick OR, single reset, stale hits, 12 + 5x8 and eight-tick spacing")

    state,a,b=practice()
    a.hits=5
    b.x,b.y=a.x+40,a.y+40
    tick(state,1)
    local first=state.shots[1]
    assert(first.burst==1 and near(first.vx,first.vy) and a.aim==0)
    b.y=b.y+1
    tick(state,8)
    assert(state.shots[2].vy==0 and near(first.vx,first.vy))
    b.y=a.y-15
    tick(state,8)
    assert(state.shots[3].vy<0 and a.aim==0)
    print("PASS: 45-degree acquisition, retarget at release only, manual aim outside cone")

    state,a,b=practice()
    a.x,a.aim,a.hits=Combat.radius,math.pi,5
    b.x=38
    tick(state,2)
    local pea=state.shots[1]
    assert(near(pea.turns[1].x,Combat.shotRadius) and near(pea.x,Combat.shotRadius+Combat.shotSpeed/60) and pea.vx>0)
    tick(state,7)
    assert(b.hp==292 and a.hits==0)
    state,a,b=practice()
    local k=180/math.sqrt(2)
    local z=Combat.shotRadius+1
    state.shots={{id=1,owner=1,x=z,y=z,vx=-k,vy=-k,born=0,burst=1}}
    tick(state,1)
    pea=state.shots[1]
    assert(pea.vx>0 and pea.vy>0 and near(pea.turns[1].x,Combat.shotRadius) and near(pea.turns[1].y,Combat.shotRadius))
    a.nextShot=math.huge
    assert(#pea.turns==1,"corner spent two bounces")
    tick(state,90)
    assert(#state.shots==1 and #pea.turns==2 and b.hp==300)
    for _,hitAfterThird in ipairs({false,true}) do
        state,a,b=practice()
        a.nextShot=math.huge
        pea={id=1,owner=1,x=z,y=32,vx=-Combat.shotSpeed,vy=0,born=0,burst=5}
        state.shots={pea}
        local function wallTick(i)
            return math.ceil((1+(i-1)*(Combat.width-2*Combat.shotRadius))*60/Combat.shotSpeed)
        end
        for frame=1,wallTick(3) do
            tick(state,1)
            local count=frame<wallTick(2) and 1 or frame<wallTick(3) and 2 or 3
            assert(state.shots[1]==pea and #pea.turns==count)
            assert(pea.vx==(count==2 and -Combat.shotSpeed or Combat.shotSpeed) and near(pea.y,32))
        end
        if hitAfterThird then
            b.x,b.y=45,32
            tick(state,12)
            local hit=state.events[1]
            assert(#state.shots==0 and b.hp==292 and a.hits==0 and a.fired==0)
            assert(hit.kind=="hit" and hit.amount==8 and #hit.turns==3 and hit.nx==1)
        else
            tick(state,wallTick(4)-wallTick(3)-1)
            assert(#state.shots==1 and #pea.turns==3)
            tick(state,1)
            assert(#state.shots==0 and b.hp==300 and #pea.turns==3)
        end
    end
    state,a,b=practice()
    state.shots={{id=1,owner=1,x=1,y=40,vx=-180,vy=0,born=0,cycle=0}}
    tick(state,1)
    assert(#state.shots==0)
    print("PASS: wall-hugging launch, reflected damage, corner counts once, third bounce deals 8, fourth wall removes, normal no bounce")
end

-- An axial path stays straight on the first bounce, then breaks a repeating loop.
-- player aim, speed modifiers or the original point of contact.
do
    local r=Combat.radius
    local function trial(x,y,vx,vy)
        local state=pair("Pea","Double")
        local a,b=state.balls[1],state.balls[2]
        a.x,a.y,a.vx,a.vy,a.aim=x,y,vx,vy,.456
        b.x,b.y,b.vx=126,90,0
        a.nextShot,b.nextShot=math.huge,math.huge
        local before=speed(a)
        tick(state,1)
        assert(near(speed(a),before) and a.aim==.456)
        assert(#state.events==1 and state.events[1].kind=="bounce")
        return a,state.events[1],state
    end
    for _,sign in ipairs({-1,1}) do
        for _,vertical in ipairs({false,true}) do
            for i=1,64 do
                local v=sign*(i+21)
                local x=vertical and 54 or (sign<0 and r or Combat.width-r)
                local y=vertical and (sign<0 and r or Combat.height-r) or 54
                local b,e,state=trial(x,y,vertical and 0 or v,vertical and v or 0)
                local normal=vertical and b.vy or b.vx
                local tangent=vertical and b.vx or b.vy
                assert(e.nx==(vertical and 0 or -sign) and e.ny==(vertical and -sign or 0))
                assert(normal*sign<0)
                local angle=math.deg(math.asin(math.abs(tangent/v)))
                assert(angle<1e-6)
                local vx,vy=b.vx,b.vy
                tick(state,15)
                assert(b.vx==vx and b.vy==vy,"free flight randomly steered")
                if vertical then b.y=sign>0 and r or Combat.height-r else b.x=sign>0 and r or Combat.width-r end
                tick(state,1)
                local tangent2=vertical and b.vx or b.vy
                assert(near(math.abs(tangent2/v),math.sin(math.rad(3))) and near(speed(b),math.abs(v)))
            end
        end
        for _,sy in ipairs({-1,1}) do
            local x=sign<0 and r or Combat.width-r
            local y=sy<0 and r or Combat.height-r
            local b,e=trial(x,y,sign*39,sy*52)
            assert(sign*b.vx<0 and sy*b.vy<0 and e.nx*sign<0 and e.ny*sy<0)
            assert(near(b.vx,-sign*39) and near(b.vy,-sy*52),"corner mirror")
            local skim=trial(x,90,sign*.001,sy*72)
            assert(skim.vx*sign<0 and skim.vy*sy>0 and near(math.abs(skim.vx),.001))
        end
    end
    print("PASS: 256 axial wall pairs, 3 degrees only on repetition, all corners, shallow hits, stable free flight")

    for _,kind in ipairs({"Pea","Double","Nut"}) do
        local state=pair(kind,kind)
        local a,b=state.balls[1],state.balls[2]
        local v=speed(a)
        a.orbs,b.orbs={},{}
        a.hp,b.hp=10000,10000
        a.nextShot,b.nextShot=math.huge,math.huge
        for i=1,64 do
            if kind=="Nut" then a.orbs,b.orbs={},{} end
            a.x,a.y,a.vx,a.vy=90,90,v,0
            b.x,b.y,b.vx,b.vy=90+2*r,90,-v,0
            tick(state,1)
            assert(state.contact and a.vx<0 and b.vx>0)
            for _,plant in ipairs(state.balls) do
                local angle=math.deg(math.asin(math.abs(plant.vy/v)))
                assert(near(speed(plant),v) and angle<1e-6)
            end
            local vx,vy=a.vx,a.vy
            tick(state,1)
            assert(not state.contact and a.vx==vx and a.vy==vy)
        end
        assert(a.aim==0 and b.aim==math.pi)
        assert(state.meleeHits==(kind=="Nut" and 128 or 0))
    end
    print("PASS: 192 deterministic body contacts, independent aim, separation and one damage per hit")
end

-- Double draws once per pair, independent of whether its first pea connects
-- before or after the second release.
do
    local buckets={plain=0,ice=0,flame=0,blue=0}
    for i=1,100 do
        local name=Combat.element(i)
        buckets[name]=buckets[name]+1
    end
    assert(buckets.plain==60 and buckets.ice==15 and buckets.flame==15 and buckets.blue==10)
    local pick=Combat.element
    local rolls,element=0,"plain"
    Combat.element=function() rolls=rolls+1 return element end
    local function line(x)
        local s=pair("Double","Pea")
        local a,b=s.balls[1],s.balls[2]
        a.x,b.x,a.vx,b.vx,a.nextShot,b.nextShot=50,x,0,0,0,math.huge
        assert(a.hp==320)
        rolls=0
        return s,a,b
    end
    for name,amount in pairs({plain={8,11.2},ice={8,11.2},flame={16,22.4},blue={20,28}}) do
        element=name
        local s,a,b=line(146)
        tick(s,10)
        assert(rolls==1 and #s.shots==2 and a.lastElement==name and not a.pendingPair)
        local first,second=s.shots[1],s.shots[2]
        assert(first.pair==second.pair and first.doubleIndex==1 and second.doubleIndex==2)
        assert(near(second.born-first.born,8/60) and b.hp==300)
        tick(s,26)
        local count=0
        for _,e in ipairs(s.events) do
            if e.kind=="hit" then
                count=count+1
                assert(e.element==name and e.doubleIndex==count and near(e.amount,amount[count]))
                assert((e.boosted==true)==(count==2))
            end
        end
        assert(count==2 and near(b.hp,300-amount[1]-amount[2]))
        assert((b.iceUntil~=nil)==(name=="ice"))
    end
    for _,kind in ipairs({"plain","blue","ice","flame"}) do
        element=kind
        local s,a,b=line(170)
        a.aim=math.rad(16)
        tick(s,10)
        for j,p in ipairs(s.shots) do
            local expected=j==2 and 4 or kind=="plain" and 16 or 13
            assert(near(math.atan2(p.vy,p.vx),math.rad(expected)),"pair release angle")
            assert(near(math.sqrt(p.vx^2+p.vy^2),Combat.shotSpeed))
        end
        assert(near(a.aim,math.rad(16)))
        tick(s,35)
        local unboosted=kind=="blue" and 20 or kind=="flame" and 16 or 8
        assert(b.hp==300-unboosted,"only the follow-up should land, without the combo bonus")
        local wide,aiming=line(170)
        aiming.aim=math.rad(-30)
        tick(wide,10)
        assert(near(math.atan2(wide.shots[1].vy,wide.shots[1].vx),aiming.aim))
        assert(near(math.atan2(wide.shots[2].vy,wide.shots[2].vx),math.rad(-18)))
        local fine,manual=line(170)
        manual.aim=math.rad(8)
        tick(fine,10)
        local first,second=fine.shots[1],fine.shots[2]
        assert(near(math.atan2(first.vy,first.vx),math.rad(kind=="plain" and 8 or 5.2)))
        assert(near(math.atan2(second.vy,second.vx),math.rad(1.6)))
        local off,shooter=line(170)
        shooter.aim=math.rad(33)
        tick(off,10)
        assert(#off.shots==2)
        for _,p in ipairs(off.shots) do assert(near(math.atan2(p.vy,p.vx),shooter.aim)) end
    end
    element="ice"
    local moving,shooter,target=line(170)
    target.vy=42
    tick(moving,1)
    local fired=moving.shots[1]
    assert(fired.vy>0)
    local before=fired.vy
    target.vy=-42
    tick(moving,8)
    assert(fired.vy==before and moving.shots[2].vy<0,"fresh prediction only at release")
    local follow=moving.shots[2]
    local vx,vy=follow.vx,follow.vy
    target.vy=42
    tick(moving,6)
    assert(follow.vx==vx and follow.vy==vy and shooter.aim==0,"no steering or reticle snap after release")
    print("PASS: V98 plain and elemental follow-up targeting, release limits, manual aim and unboosted follow-up hits")
    element="plain"
    local s,a,b=line(72)
    tick(s,1)
    assert(b.hp==292 and a.pendingPair.firstHit)
    tick(s,8)
    assert(near(b.hp,280.8) and rolls==1)
    a.aim=math.pi
    tick(s,59)
    a.aim=0
    tick(s,8)
    assert(near(b.hp,272.8) and rolls==2,"missed opener must not inherit an earlier combo")
    Combat.element=pick
    assert(Combat.points(8)=="8" and Combat.points(9.6)=="9.6")
    print("PASS: Double 320 HP, one roll per pair 60/15/15/10, 8+11.2 close or airborne, fire scaling and no carry over")
end

do
    local function strike(s,element)
        local target=s.balls[2]
        local id=s.shotId+1
        s.shotId=id
        table.insert(s.shots,{id=id,owner=1,born=s.time,x=target.x,y=target.y,vx=180,vy=0,
            pair={element=element},doubleIndex=1})
        tick(s,1)
    end
    for _,fire in ipairs({"flame","blue"}) do
        local s=pair("Double","Double")
        local a,b=s.balls[1],s.balls[2]
        a.vx,a.nextShot,b.vx,b.vy,b.nextShot=0,math.huge,12,-16,10
        b.second,b.pendingPair=2,{element="plain"}
        strike(s,"ice")
        local expires,due,follow=b.iceUntil,b.nextShot,b.second
        assert(near(expires,s.time+2.4) and near(speed(b),15))
        assert(near(due-s.time,(10-s.time)/.8) and near(follow-s.time,(2-s.time)/.8))
        tick(s,22)
        strike(s,"ice")
        assert(b.iceUntil>expires and near(speed(b),15) and b.nextShot==due and b.second==follow)
        strike(s,"plain")
        assert(b.iceUntil and b.nextShot==due)
        strike(s,fire)
        assert(not b.iceUntil and near(b.vx,12) and near(b.vy,-16))
        assert(near(b.nextShot-s.time,(due-s.time)*.8) and near(b.second-s.time,(follow-s.time)*.8))
        assert(s.events[#s.events].thawed)
    end
    for _,kind in ipairs({"Pea","Double","Nut"}) do
        local s=pair("Double",kind)
        local a,b=s.balls[1],s.balls[2]
        a.vx,a.nextShot,b.vx,b.vy=0,math.huge,20,0
        b.nextShot=kind=="Nut" and math.huge or 10
        strike(s,"ice")
        tick(s,143)
        assert(b.iceUntil and near(speed(b),15))
        tick(s,1)
        assert(not b.iceUntil and near(speed(b),20))
        assert(kind=="Nut" and b.nextShot==math.huge or near(b.nextShot,10.48))
    end
    print("PASS: -25% speed, -20% attack rate, refresh without stacking, both fires thaw, cooldown progress and 2.4s expiry")
end

-- Alternate only by receiving a hit on the opposite physical side.
do
    local function pea(s,nx,element)
        local b=s.balls[2]
        s.shots={{owner=1,x=b.x,y=b.y,vx=nx*180,vy=0,born=0,id=s.eventId+1,
            pair=element and {element=element},doubleIndex=element and 1}}
        tick(s,1)
        return s.events[#s.events]
    end
    local s=pair("Pea","Nut")
    local a,b=s.balls[1],s.balls[2]
    a.vx,b.vx,a.nextShot=0,0,math.huge
    assert(b.frontGuard==25 and b.backGuard==25)
    assert(b.hp==450 and b.charges==2 and b.blocks==0)
    local e=pea(s,1)
    assert(e.face=="front" and e.blocked and e.amount==9 and b.hp==441)
    assert(Combat.nut.orbCap==3 and #b.orbs==3 and e.orbFull and not e.orbGain and b.blocks==1)
    assert(table.concat(b.orbs,",")=="thunder,flame,ice","overflow replaced an orb")
    b.aim=0
    tick(s,3)
    b.aim=math.pi
    assert(b.frontGuard==15 and b.backGuard==25,"turn alone refreshed the guard")
    for i,value in ipairs({10.2,11.4,12,12}) do
        local hit=pea(s,1)
        assert(hit.face=="front" and hit.amount==value and hit.guard==math.max(0,25-i*10))
        assert(hit.blocked==(i<3) and b.blocks==1 and #b.orbs==3)
        assert(not hit.orbGain and not hit.orbFull and not hit.refund)
        assert(b.frontGuard==math.max(0,15-i*10) and b.backGuard==25)
    end
    assert(b.hp==395.4)
    b.aim=0
    assert(pea(s,1).amount==9 and b.frontGuard==25 and b.backGuard==15 and b.blocks==2)
    assert(pea(s,-1).orbFull and b.blocks==3)
    assert(pea(s,1).orbFull and b.blocks==4)
    assert(Combat.bowl(s,2,0))
    local reload=b.reloadAt
    local fifth=pea(s,-1)
    assert(Combat.nut.goal==6 and #b.orbs==3 and fifth.orbFull and not fifth.orbGain)
    assert(b.blocks==5 and not fifth.refund and b.reloadAt==reload,"fifth block refunded too early")
    assert(fifth.guard==25 and b.backGuard==25 and b.frontGuard==15)
    local sixth=pea(s,1)
    assert(#b.orbs==3 and sixth.orbFull and not sixth.orbGain and b.blocks==0)
    assert(near(sixth.refund,3) and near(reload-b.reloadAt,3) and not b.powerHit)
    assert(table.concat(b.orbs,",")=="thunder,flame,ice")
    assert(sixth.guard==25 and b.frontGuard==25 and b.backGuard==15)
    b.orbs={}
    b.vx=0
    tick(s,54)
    a.x,b.x=50,70.01
    tick(s,1)
    assert(a.hp==300)
    b.x=70
    tick(s,1)
    assert(a.hp==280 and s.meleeHits==1)
    tick(s,8)
    assert(a.hp==280 and s.meleeHits==1)
    b.x=110
    tick(s,1)
    b.x=67
    tick(s,1)
    assert(a.hp==260)
    print("PASS: V56.1 full stock preserved, no refund at five, six qualifying guards refund 3 s, ordinary 20 damage and 20 reach")
    -- Isolate the percentage threshold with free space, including just above 15.
    for _,guard in ipairs({0,5,14,15,16,25}) do
        local test=pair("Pea","Nut")
        local u=test.balls[2]
        u.orbs,u.frontGuard,u.blocks,u.charges,u.reloadAt={},guard,5,1,8
        local hit=pea(test,1)
        assert(hit.guard==guard and hit.blocked==(guard>0))
        assert(hit.amount==Combat.roundHP(12*(100-guard)/100))
        if guard>15 then
            assert(#u.orbs==1 and u.orbs[1]==hit.orbGain and Combat.nut.orbDamage[hit.orbGain])
            assert(hit.refund==3 and u.reloadAt==5 and u.blocks==0)
        else
            assert(#u.orbs==0 and not hit.orbGain and not hit.orbFull and not hit.refund)
            assert(u.blocks==5 and u.reloadAt==8)
        end
    end
    -- Fill two empty slots, waste several more grants, then spend the three real balls.
    local capped=pair("Pea","Nut")
    local shooter,guard=capped.balls[1],capped.balls[2]
    shooter.vx,guard.vx,shooter.nextShot,guard.orbs=0,0,math.huge,{"ice"}
    for i=1,6 do
        local hit=pea(capped,i%2==1 and 1 or -1)
        assert(hit.guard==25 and guard.blocks==i%6 and #guard.orbs==math.min(3,1+i))
        assert((hit.orbGain~=nil)==(i<=2) and (hit.orbFull==true)==(i>2) and not hit.refund)
    end
    for i=1,4 do
        shooter.x,guard.x=50,70
        tick(capped,1)
        local shell=capped.events[#capped.events]
        assert(shell.kind=="shell" and (shell.element~=nil)==(i<=3))
        assert(shell.amount==(Combat.nut.orbDamage[shell.element] or 20))
        guard.x=110
        tick(capped,5)
        assert(#guard.orbs==math.max(0,3-i),"overflow was banked")
    end
    print("PASS: V56.1 strict >15%, real damage at 15/5%, full and empty refunds, no stored overflow")
    for _,seat in ipairs({1,2}) do
        local duel=pair("Nut","Nut")
        local owner,other=duel.balls[seat],duel.balls[3-seat]
        owner.orbs,other.orbs={},{}
        owner.blocks,owner.charges,owner.reloadAt=5,0,1
        owner.vx,other.vx=0,0
        other.x=owner.x+(seat==1 and 18 or -18)
        tick(duel,1)
        assert(owner.hp==435 and other.hp==435 and owner.charges==1)
        assert(#owner.orbs==1 and #other.orbs==1 and duel.meleeHits==2)
        assert(near(owner.reloadAt,duel.time+8))
        local first,second=owner.orbs[1],other.orbs[1]
        tick(duel,2)
        assert(#owner.orbs==1 and #other.orbs==1 and duel.meleeHits==2)
        other.x=120
        tick(duel,1)
        other.x=owner.x+(seat==1 and 18 or -18)
        tick(duel,1)
        local function remaining(id)
            return Combat.roundHP(435-Combat.roundHP(Combat.nut.orbDamage[id]*.85))
        end
        assert(owner.hp==remaining(second) and other.hp==remaining(first))
        assert(#owner.orbs==0 and #other.orbs==0 and duel.meleeHits==4)
        assert(owner.blocks==0 and other.blocks==1,"second 15% contact must not count")
    end
    print("PASS: mirrored Nut duel, both rewards first usable on the next collision, recharge capped to one")
    local r=pair("Double","Nut")
    local shooter,roller=r.balls[1],r.balls[2]
    shooter.nextShot,shooter.vx=math.huge,0
    assert(not Combat.bowl(r,1,0) and not Combat.bowl(r,2,0/0) and not Combat.bowl(r,2,4))
    assert(Combat.bowl(r,2,0) and not Combat.bowl(r,2,1))
    assert(near(speed(roller),210) and roller.charges==1)
    local ice=pea(r,1,"ice")
    assert(ice.amount==6 and near(speed(roller),157.5))
    assert(roller.aim==math.pi and ice.face=="front")
    roller.aim=0
    tick(r,24)
    assert(roller.vx<0 and near(speed(roller),157.5))
    local flame=pea(r,1,"flame")
    assert(flame.amount==12 and flame.thawed and near(speed(roller),210))
    tick(r,28)
    assert(not roller.rollUntil and near(speed(roller),Combat.meleeSpeed))
    assert(Combat.bowl(r,2,math.pi) and roller.charges==0 and near(roller.reloadAt,8))
    tick(r,60)
    assert(not Combat.bowl(r,2,0))
    tick(r,365)
    assert(roller.charges==0)
    tick(r,1)
    assert(roller.charges==1 and near(roller.reloadAt,16))
    tick(r,480)
    assert(roller.charges==2 and not roller.reloadAt)
    r.result=2
    assert(not Combat.bowl(r,2,0))
    print("PASS: two rolls, overlapping inputs rejected, ice and fire, wall rebound and sequential recharge")
end

-- Lock-on uses the two centers only once. Turning the guard must not
-- redirect either an automatic roll or a manually lined-up bank.
do
    for _,seat in ipairs({1,2}) do
        local duel=pair("Nut","Nut")
        local u,t=duel.balls[seat],duel.balls[3-seat]
        u.x,u.y,t.x,t.y=100,50,60,80
        u.aim=0
        assert(Combat.bowl(duel,seat,"auto"))
        assert(near(u.vx,-168) and near(u.vy,126) and u.aim==0)
        t.x,t.y,u.aim=200,35,math.pi
        tick(duel,1)
        assert(near(u.vx,-168) and near(u.vy,126),"roll homed after release")
        local again=pair("Nut","Nut")
        assert(Combat.bowl(again,seat,-math.pi/2))
        assert(near(again.balls[seat].vy,-210) and again.balls[seat].aim==(seat==1 and 0 or math.pi))
    end
    local function approach(gap,rolling,mirror,both)
        local s=pair("Nut",mirror and "Nut" or "Pea")
        local a,b=s.balls[1],s.balls[2]
        a.orbs,b.orbs={},{}
        a.x,a.vx,b.vx,b.nextShot=50,0,0,math.huge
        b.x=a.x+gap+(rolling and 3.5 or 0)+(both and 3.5 or 0)
        if rolling then assert(Combat.bowl(s,1,"auto")) end
        if both then assert(Combat.bowl(s,2,"auto")) end
        tick(s,1)
        return s
    end
    assert(not approach(20.01,false).contact)
    assert(approach(20,false).balls[2].hp==280)
    assert(not approach(26.01,true).contact)
    local hit=approach(26,true)
    assert(hit.contact and hit.balls[2].hp==280 and hit.events[2].reach==26)
    local duel=approach(25,true,true)
    assert(duel.balls[1].hp==450 and duel.balls[2].hp==435 and #duel.balls[2].orbs==1 and duel.meleeHits==1)
    local both=approach(26,true,true,true)
    assert(both.balls[1].hp==435 and both.balls[2].hp==435 and both.meleeHits==2)
    print("PASS: live lock-on, independent guard, no homing, extended reach for rolling attackers only")
end

-- In an empty lane, the forecast agrees with all 54 live simulation
-- steps, even when starting flush with the wall or thawing mid-roll.
do
    local r=Combat.radius
    local n=0
    for _,ice in ipairs({0,.25,2.4}) do
        for _,start in ipairs({{r,r},{112,80},{211,146},{r,80}}) do
            for k=0,23 do
                local a=k*math.pi/12-math.pi
                local s=pair("Nut","Pea")
                local b,other=s.balls[1],s.balls[2]
                b.x,b.y=start[1],start[2]
                b.iceUntil=ice>0 and ice or nil
                other.nextShot=math.huge
                local path=Combat.bowlPath(b.x,b.y,a,ice)
                assert(Combat.bowl(s,1,a))
                local sum=0
                for i=2,#path do
                    local p,last=path[i],path[i-1]
                    assert(p.x>=r-.0001 and p.x<=Combat.width-r+.0001 and p.y>=r-.0001 and p.y<=Combat.height-r+.0001)
                    sum=sum+math.sqrt((p.x-last.x)^2+(p.y-last.y)^2)
                end
                assert(near(sum,210*(.9-.25*math.min(ice,.9))))
                for j=1,54 do
                    other.x,other.y,other.vx,other.vy=b.x<112 and 200 or 24,80,0,0
                    tick(s,1)
                end
                local p=path[#path]
                assert(near(p.x,b.x) and near(p.y,b.y),"bowl forecast error")
                assert(not b.rollUntil)
                n=n+1
            end
        end
    end
    print("PASS: preview endpoints match live rolls, corners, edges and chill",n)
end

-- One server draw per distinct attacking contact, independent of the spin.
do
    local starts={}
    for trial=1,30 do
        local s=pair("Nut","Pea")
        local a,b=s.balls[1],s.balls[2]
        local left={thunder=25,ice=20,flame=30}
        assert(#a.orbs==3)
        a.vx,b.vx,b.nextShot=0,0,math.huge
        for i=1,5 do
            local before=b.hp
            a.x,b.x=50,68
            tick(s,1)
            local e=s.events[#s.events]
            assert(e.kind=="shell" and e.seat==2 and not a.powerHit)
            if i==1 then starts[e.element]=true end
            if i<=3 then
                assert(left[e.element] and before-b.hp==left[e.element])
                left[e.element]=nil
                for _,id in ipairs(a.orbs) do assert(left[id]) end
            else
                assert(not e.element and before-b.hp==20 and not next(left))
            end
            tick(s,3)
            assert(s.meleeHits==i and #a.orbs==math.max(0,3-i))
            b.x=110
            tick(s,1)
        end
    end
    assert(starts.thunder and starts.ice and starts.flame)
    print("PASS: randomized unique orb order, held contacts, depleted shells, no added ram damage")
    local s=pair("Nut","Double")
    local a,b=s.balls[1],s.balls[2]
    a.orbs={"thunder"}
    a.x,a.vx,b.x,b.vx,b.nextShot,b.second=50,0,68,-45,.5,.15
    tick(s,1)
    local x,y=b.x,b.y
    assert(b.stunUntil and speed(b)==0 and near(b.stunUntil-s.time,2))
    a.x=15
    tick(s,119)
    assert(b.x==x and b.y==y and b.stunUntil and #s.shots==0 and near(b.nextShot,2.5) and near(b.second,2.15))
    tick(s,1)
    assert(not b.stunUntil and near(speed(b),45))
    tick(s,9)
    assert(#s.shots==1)
    local dual=pair("Nut","Nut")
    local p,q=dual.balls[1],dual.balls[2]
    p.orbs,q.orbs={"thunder"},{"thunder"}
    p.x,q.x=50,68
    tick(dual,1)
    assert(p.stunUntil and q.stunUntil and dual.meleeHits==2 and p.hp==q.hp)
    assert(not Combat.bowl(dual,1,"auto") and not Combat.bowl(dual,2,"auto"))
    tick(dual,120)
    assert(near(speed(p),Combat.meleeSpeed) and near(speed(q),Combat.meleeSpeed))
    print("PASS: two-second shock pauses movement, attack and follow-up; mutual shocks and bowl gating")
    local ice=pair("Nut","Pea")
    a,b=ice.balls[1],ice.balls[2]
    a.orbs={"ice"}
    a.x,a.vx,b.x,b.vx,b.nextShot=50,0,68,-45,10
    tick(ice,1)
    assert(near(b.iceUntil-ice.time,2.4) and near(speed(b),45*.75) and near(b.nextShot-ice.time,(10-ice.time)/.8))
    a.orbs={"flame"}
    b.x=110
    tick(ice,1)
    b.x,b.y=66,a.y
    tick(ice,1)
    assert(ice.events[#ice.events].thawed and not b.iceUntil and near(speed(b),45))
    print("PASS: ice orb chills for 2.4 s and flame restores movement and attack")
end

do
    local s=pair("Pea","Pea")
    local a,b=s.balls[1],s.balls[2]
    a.x,a.vx,b.x,b.vx,b.nextShot=45,0,70,0,math.huge
    for i=1,2 do
        a.hits=5
        local volley=s.shotId+1
        local count=0
        for j=1,40 do
            tick(s,1)
            for _,e in ipairs(s.events) do
                if e.kind=="hit" or e.kind=="fire" then
                    assert(e.volleyId==volley and e.shotId==volley+e.burst-1)
                    if e.kind=="hit" then count=count+1 assert(e.amount==8) end
                end
            end
            s.events={}
        end
        assert(count==5 and b.hp==300-40*i)
    end
    print("PASS: distinct volley ids propagated to five shots and impacts, 40 per full set")
end

do
    local s=pair("Nut","Pea")
    local a,b=s.balls[1],s.balls[2]
    a.x,b.x,b.vx,b.nextShot,a.orbs=11,68,0,math.huge,{}
    assert(Combat.bowl(s,1,math.pi))
    tick(s,1)
    assert(a.banked and b.hp==300)
    tick(s,12)
    local ram=s.events[#s.events]
    assert(ram.kind=="shell" and ram.banked and b.hp==280 and not a.banked)
    -- A subsequent contact without a new wall cannot reuse that bank.
    a.x,a.vx,b.x,b.vx=40,0,110,0
    a.y,b.y,a.vy,b.vy=80,80,0,0
    tick(s,1)
    b.x=62
    tick(s,1)
    assert(not s.events[#s.events].banked and b.hp==260)
    a.x,a.vx,b.x,b.vx=11,-210,200,0
    tick(s,1)
    assert(a.banked)
    tick(s,40)
    assert(not a.rollUntil and not a.banked)
    a.x,b.x,b.hp=50,72,20
    a.y,b.y,a.vy,b.vy=80,80,0,0
    assert(#Combat.bowlPath(a.x,a.y,math.pi,0)>2)
    assert(Combat.bowl(s,1,0))
    tick(s,1)
    local last=s.events[#s.events]
    assert(last.kind=="shell" and not last.banked and last.lethal and s.result==1)
    print("PASS: actual bank only, collision and roll reset, no preview credit, lethal flag")
end
