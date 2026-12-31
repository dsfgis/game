math.atan2=math.atan2 or math.atan
local Combat=dofile("src/Combat.luau")
local dt=1/60
math.randomseed(59012)
local function step(s,n)
    for i=1,n do Combat.step(s,dt) end
end
local function setup(foe)
    local s=Combat.new({"Melon",foe or "Pea"},{0,math.pi})
    local a,b=s.balls[1],s.balls[2]
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    a.x,b.x,a.nextShot,b.nextShot=66,154,math.huge,math.huge
    return s,a,b
end
local function close(x,y) assert(math.abs(x-y)<1e-5,tostring(x).." ~= "..tostring(y)) end
for _,m in ipairs({"Melon","MelonSkin","MelonRig","Duel.client","Duel.server","PlantShow","PlantModels","CourtView","PlantEffects"}) do assert(loadfile("src/"..m..".luau")) end
local skin=dofile("src/MelonSkin.luau")
for _,id in ipairs({"Rind","Striped","Crescent","Basket","Coil","Shard","Blade","Bloom"}) do
    local m=skin(id,true)
    for _,f in ipairs(m.faces) do for _,n in ipairs(f) do assert(m.points[n]) end end
    if not arg[1] and (id=="Rind" or id=="Bloom" or id=="Crescent" or id=="Basket" or id=="Striped" or id=="Blade") then
        local edges={}
        local volume=0
        for _,f in ipairs(m.faces) do
            local a,b,c=m.points[f[1]],m.points[f[2]],m.points[f[3]]
            volume=volume+a[1]*(b[2]*c[3]-b[3]*c[2])+a[2]*(b[3]*c[1]-b[1]*c[3])+a[3]*(b[1]*c[2]-b[2]*c[1])
            for k=1,3 do
                local i,j=f[k],f[k%3+1]
                local key=math.min(i,j)*10000+math.max(i,j)
                assert(i~=j and m.points[i][4]>=0 and m.points[i][4]<=16777215,id.." invalid vertex")
                local edge=edges[key] or {n=0,sum=0}
                edge.n,edge.sum=edge.n+1,edge.sum+(i<j and 1 or -1)
                edges[key]=edge
            end
        end
        for k,e in pairs(edges) do assert(e.n==2 and e.sum==0,id.." open edge "..k) end
        assert(volume>0 and #m.faces<4000,id.." winding or budget")
        if id=="Bloom" then
            local rim,inner=-1,1
            for _,p in ipairs(m.points) do
                rim=math.max(rim,p[2])
                if p[2]>0 and p[1]^2+p[3]^2<.01 then inner=math.min(inner,p[2]) end
            end
            assert(rim-inner>.41,"flat cap")
        end
        print("PASS "..id.." closed, oriented, "..#m.faces.." triangles")
    end
    if arg[1]=="export" then
        local lo,hi={9,9,9},{-9,-9,-9}
        for _,p in ipairs(m.points) do
            for i=1,3 do lo[i]=math.min(lo[i],p[i]) hi[i]=math.max(hi[i],p[i]) end
        end
        local lines={}
        for _,p in ipairs(m.points) do
            for i=1,3 do p[i]=(p[i]-(hi[i]+lo[i])*.5)/(hi[i]-lo[i]) end
            lines[#lines+1]=string.format("%.6f %.6f %.6f %d",p[1],p[2],p[3],p[4])
        end
        for _,f in ipairs(m.faces) do lines[#lines+1]=table.concat(f," ") end
        print(id.." "..table.concat(lines,"|"))
    end
end
if arg[1]=="export" then return end
do
    for _,hit in ipairs({{0,36},{24,18}}) do
        local s,a,b=setup()
        assert(a.hp==360 and Combat.plants.Melon.life==360 and Combat.plants.Melon.damage==36)
        s.melons[1]={id=1,owner=1,fruit="whole",index=1,land=0,tx=b.x-hit[1],ty=b.y,nx=1,ny=0}
        step(s,12)
        assert(b.hp==300-hit[2] and #s.melons==0 and #s.linger==0)
    end
    print("PASS Melon 360 HP, ordinary fruit deals 36 direct or 18 splash exactly once")
end
do
    local s,a,b=setup()
    assert(s.pieces==nil and not Combat.melonAim(s,1,0/0,1) and not Combat.melonAim(s,2,4,2))
    assert(not Combat.melonAim(s,1,225,2) and not Combat.melonAim(s,1,1,math.huge))
    assert(Combat.melonAim(s,1,10,10,true))
    -- First, miss three entire bursts with ordinary fruit in between.
    for round=1,3 do
        a.load,a.nextShot="slice",s.time
        step(s,1)
        assert(a.rounds==round-1 and a.sliceIndex==2)
        step(s,7)
        assert(a.rounds==round-1 and a.sliceIndex==3)
        step(s,9)
        assert(a.rounds==round and not a.sliceAt)
        step(s,40)
        assert(s.pieces==nil and #s.melons==0 and #s.linger==0 and b.hp==300 and #s.puddles==0)
        if round<3 then
            a.load,a.nextShot="whole",s.time
            step(s,40)
            assert(a.rounds==round and b.hp==300)
        end
    end
    assert(a.load=="giant" and a.rounds==3)
    Combat.melonAuto(a)
    while not a.raiseAt do step(s,1) end
    assert(a.rounds==3 and a.load=="giant")
    while a.rounds~=0 do step(s,1) end
    assert(#s.melons==1 and s.melons[1].fruit=="giant" and s.shotId==12)
    a.nextShot=math.huge
    step(s,48)
    assert(b.hp==270 and #s.puddles==1 and b.inJuice and not a.inJuice)
    b.x=s.puddles[1].x+25
    step(s,1)
    assert(not b.inJuice)
    b.x=s.puddles[1].x+24
    step(s,1)
    assert(b.inJuice)
    step(s,183)
    assert(not b.inJuice and #s.puddles==0 and s.shotId==12)
    print("PASS 3 missed volleys count on last slice only, intervening whole fruit, one giant, charge reset, no pickup, correct pool")
end
do
    local s,a,b=setup("Melon")
    local original=math.random
    math.random=function(n) assert(n==100) return 1 end
    a.nextShot,a.load=0,"slice"
    local counts={slice=0,giant=0,sprout=0,splat=0}
    local last=0
    for tick=1,math.floor(7.8*Combat.plants.Melon.interval*60) do
        step(s,1)
        assert(b.rounds==0 and not s.pieces)
        for _,e in ipairs(s.events) do
            if e.id>last then
                assert(e.kind~="collect")
                local key=e.kind=="toss" and e.fruit or e.kind
                if counts[key] then counts[key]=counts[key]+1 end
                last=e.id
            end
        end
    end
    math.random=original
    assert(counts.slice==18 and counts.giant==2 and counts.sprout==2 and counts.splat==20)
    assert(b.hp==360-2*(9*13+30) and a.rounds==0)
    print("PASS 2 repeated cycles with 18 shattering slices and 2 giants, no overflow or shared progress")
end
do
    local s,a,b=setup()
    local original=math.random
    for i=1,100 do
        math.random=function(n) assert(n==100) return i end
        a.load,a.nextShot="whole",s.time
        step(s,1)
        assert(a.load==(i<=25 and "slice" or "whole"))
        s.melons={}
    end
    math.random=original
    print("PASS 25 slice rolls out of 100")
end
do
    for _,v in ipairs({0,Combat.speed}) do
        for _,manual in ipairs({true,false}) do
            local values={}
            for _,kind in ipairs({"whole","slice","giant"}) do
                local s,a,b=setup()
                a.x,b.x,b.vy,b.y=48,148,v,80-29*v*dt
                a.load,a.nextShot=kind,.475
                if kind=="giant" then a.rounds=3 end
                step(s,28)
                if manual then assert(Combat.melonAim(s,1,148,80,true)) end
                step(s,1)
                close(b.y,80)
                local shot=s.melons[1]
                local air=shot.land-shot.born
                if kind=="slice" then assert(air>=.2 and air<=.32 and a.slicePlan[1].x~=a.slicePlan[2].x)
                elseif kind=="giant" then assert(air>=.65 and air<=.75)
                else assert(air>=.28 and air<=.42) end
                step(s,61)
                assert(300-b.hp==({whole=36,slice=39,giant=30})[kind])
                values[#values+1]=300-b.hp
            end
            print("PASS range 100 speed "..v.." "..(manual and "held" or "auto").." damage "..table.concat(values,"/"))
        end
    end
end
do
    local s,a,b=setup("Torch")
    b.vx,b.vy=14,47
    assert(Combat.melonAim(s,1,b.x,b.y,false))
    assert(a.lockedThrow)
    a.load,a.nextShot="whole",1.13
    step(s,62)
    assert(Combat.turn(s,2,-math.pi/2))
    step(s,48)
    assert(b.hp==Combat.plants.Torch.life-36 and not a.lockedThrow)
    a.load="slice"
    local plan=Combat.melonPlan(a,b,{x=0,y=0})
    for _,p in ipairs(plan) do assert(p.x>=0 and p.x<=Combat.width and p.y>=0 and p.y<=Combat.height) end
    close(plan[2].x,0) close(plan[2].y,0)
    print("PASS tap near target tracks a turn before launch, distant shots preserve the pointer, all corners bounded")
end
do
    local s,a,b=setup()
    local function drop(id,d)
        s.melons[1]={id=id,owner=1,fruit="slice",index=1,series=id,land=s.time,tx=b.x-d,ty=b.y,nx=1,ny=0}
    end
    drop(1,Combat.melon.slice.radius+.1)
    step(s,1)
    assert(#s.linger==1 and #s.melons==0 and b.hp==300)
    step(s,5)
    b.x=b.x-.3
    step(s,1)
    assert(b.hp==294 and #s.linger==0)
    step(s,18)
    assert(b.hp==294)
    drop(2,Combat.melon.slice.radius+.1)
    step(s,8)
    b.x=b.x-.3
    step(s,3)
    assert(#s.linger==0 and b.hp==294)
    s.melons[1]={id=3,owner=1,fruit="whole",index=1,born=s.time-.37,land=s.time+.025,
        x=80,y=80,tx=b.x+2,ty=b.y,nx=1,ny=0}
    step(s,1)
    assert(b.hp==258 and #s.melons==0 and #s.linger==0)
    step(s,8)
    assert(b.hp==258)
    print("PASS descending contact, last-tick splash, expired miss, no duplicate damage")
end
do
    local feedback=dofile("src/ImpactFeedback.luau")
    local scene,u={seat=1},{kind="Pea"}
    local s,a,b=setup()
    a.load,a.nextShot="slice",0
    local n,last=0,0
    for j=1,54 do
        step(s,1)
        for _,e in ipairs(s.events) do
            if e.id>last and e.kind=="hit" then
                n=n+1
                assert(e.chain==n and e.total==13*n and e.direct)
                local count=feedback.reward(scene,e,s.time)
                feedback.hit(u,e,s.time,count)
                close(u.press.release-s.time,({.035,.045,.065})[n])
            end
            last=math.max(e.id,last)
        end
    end
    assert(n==3 and scene.reward.text:find("39"))
    print("PASS individual 35/45/65 ms poses, third hit and 39 total")
end
do
    local s,a,b=setup("Nut")
    local speed=Combat.meleeSpeed
    b.vx=speed
    for i=1,4 do s.puddles[i]={x=b.x,y=b.y,owner=1,untilTime=5} end
    step(s,2)
    close(b.vx,speed*.65)
    assert(Combat.bowl(s,2,0))
    close(b.vx,210*.65)
    step(s,16)
    close(b.vx,210)
    step(s,45)
    close(math.sqrt(b.vx*b.vx+b.vy*b.vy),speed)
    print("PASS four overlapping pools slow once, entering and leaving during nut roll restores both speeds")
end
do
    local s,a,b=setup()
    s.puddles[1]={x=b.x,y=b.y,owner=1,untilTime=.12}
    b.stunUntil,b.stunVX,b.stunVY=.3,56.25,0
    step(s,1)
    close(b.stunVX,56.25*.65)
    step(s,21)
    close(b.vx,56.25)
    assert(not b.stunUntil and not b.inJuice)
    s.puddles[1]={x=b.x,y=b.y,owner=1,untilTime=2}
    a.rounds=2
    b.hp=0
    step(s,1)
    assert(s.result==1 and not b.inJuice and #s.puddles==0)
    assert(not s.pieces and a.rounds==0 and not Combat.melonAim(s,1,60,30))
    print("PASS stored stun velocity, match cleanup and rejected post-result action")
end
for _,other in ipairs({"Pea","Double","Nut","Melon"}) do
    for side=1,2 do
        local choices={other,other}
        choices[side]="Melon"
        local s=Combat.new(choices,{.33,2.4})
        for t=1,5401 do
            if s.result then break end
            for i,b in ipairs(s.balls) do
                if b.kind=="Melon" then assert(b.rounds>=0 and b.rounds<=3) end
                assert(b.x==b.x and b.y==b.y and b.hp>=0)
            end
            step(s,1)
            assert(#s.puddles<=8 and #s.melons<=8)
        end
        assert(s.result and #s.puddles==0 and #s.melons==0 and not s.pieces)
    end
end
print("PASS all opponents in both seats, finite state, bounded active fruit and ground effects")
do
    -- Exercise the real event handler with a recording sound bus and camera.
    local cues,pulses={},{}
    local function play(_,id,now,gain) cues[#cues+1]={id=id,gain=gain} end
    local function pulse(_,now,x,y,strength) pulses[#pulses+1]=strength end
    local mock={Combat=Combat,MelonRig={},SprayShapes=dofile("src/SprayShapes.luau"),DisplaySettings={},CourtAudio={play=play}}
    local function tuple(x,y,z) return {x,y,z} end
    local env=setmetatable({
        game={GetService=function() return {WaitForChild=function(_,name) return name end} end},
        require=function(name) return assert(mock[name]) end,
        Vector3={new=tuple},Color3={fromRGB=tuple},CFrame={new=tuple,Angles=tuple}
    },{__index=_G})
    mock.MelonStorm=assert(loadfile("src/MelonStorm.luau","t",env))()
    local Melon=assert(loadfile("src/Melon.luau","t",env))()
    local scene={field={x=0,y=0,z=0,scale=1},fruitFX={splash={}}}
    local function dispatch(e)
        e.fruit,e.seat,e.id,e.index,e.x,e.y="slice",1,1,e.chain or 1,4,4
        Melon.event(scene,e,0,true,pulse)
    end
    dispatch({kind="splat",outcome="miss"})
    assert(#pulses==0 and #cues==1 and scene.fruitFX.splash[1].n==6)
    dispatch({kind="splat",outcome="splash",chain=1})
    assert(#pulses==0 and #cues==1)
    dispatch({kind="hit",direct=false,chain=1})
    for j=1,3 do
        dispatch({kind="splat",outcome="direct",chain=j})
        dispatch({kind="hit",direct=true,chain=j})
    end
    assert(#cues==6 and cues[1].gain<cues[2].gain and cues[2].gain<cues[3].gain)
    assert(cues[6].id=="melonSmash" and #pulses==4)
    assert(pulses[1]<pulses[2] and pulses[2]<pulses[3] and pulses[3]<pulses[4])
    local p=scene.fruitFX.splash
    assert(p[3].n==18 and p[4].n==22 and p[5].n==30)
    print("PASS miss has no camera pulse, graded splash/strike audio and shake, 18/22/30 direct particles")
end
do
    local s,a,b=setup()
    local calls={}
    for index=1,3 do
        s.melons[1]={id=index,owner=1,fruit="slice",index=index,series=1,land=s.time,
            tx=b.x,ty=index==2 and b.y-65 or b.y,nx=1,ny=0}
        step(s,1)
        for _,e in ipairs(s.events) do
            if e.kind=="hit" then calls[e.index]=e.chain end
        end
    end
    assert(calls[1]==1 and not calls[2] and calls[3]==1)
    assert(b.hp==274)
    print("PASS missing the middle slice resets strike chain without inventing a triple hit")
end
