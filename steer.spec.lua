math.atan2=math.atan2 or math.atan
local Combat=dofile("src/Combat.luau")
local dt=1/60
local function step(s,n)
    for j=1,n do Combat.step(s,dt) end
end
local function near(a,b)
    assert(math.abs(a-b)<1e-6,tostring(a).." vs "..tostring(b))
end
local function setup(kind,foe)
    local s=Combat.new({kind,foe or "Double"},{.33,0})
    local a,b=s.balls[1],s.balls[2]
    a.nextShot,b.nextShot=math.huge,math.huge
    b.vx,b.vy=0,0
    return s,a,b
end
local bot=dofile("src/GardenBot.luau")(Combat)
for _,id in ipairs({"Pea","Double","Melon","Husk","Leaf","Corn","Loop","Frost"}) do
    for seat=1,2 do
        local s=Combat.new({id,id},{.33,-.52})
        local a=s.balls[seat]
        local vx,vy,aim,shot,load=a.vx,a.vy,a.aim,a.nextShot,a.load
        assert(not Combat.hasTurn(id) and a.turnCharges==nil and not Combat.canTurn(a,0))
        for _,action in ipairs({0,math.pi/2,"reverse"}) do
            assert(not Combat.turn(s,seat,action))
        end
        -- A cached old stock value cannot bypass the character rule.
        a.turnCharges=2
        assert(not Combat.turn(s,seat,"reverse"))
        a.turnCharges=nil
        assert(not a.turnReadyAt and not a.turnLock and #s.events==0)
        assert(vx==a.vx and vy==a.vy and aim==a.aim and shot==a.nextShot and load==a.load)
        assert(Combat.fireControl(s,seat,"manual") and a.manual)
        assert(Combat.fireControl(s,seat,"down") and a.pressed)
        assert(Combat.fireControl(s,seat,"up") and not a.pressed and Combat.wantsShot(a,0))
        assert(Combat.fireControl(s,seat,"auto") and not a.manual)
        for level=1,5 do
            s.time=level
            bot.act(s,seat,level)
            assert(not a.steerAt and not a.turnReadyAt and a.vx==vx and a.vy==vy)
        end
        a.x,a.y,a.vx,a.vy=Combat.radius+.01,40,-50,0
        a.nextShot,s.balls[3-seat].nextShot=math.huge,math.huge
        step(s,1)
        assert(a.vx>0,"wall reflection "..id)
    end
    print("PASS "..id.." no turns in either seat, AI, firing modes and passive bounce")
end
for _,id in ipairs({"Torch","Puff"}) do
    local s,a=setup(id)
    local speed=math.sqrt(a.vx^2+a.vy^2)
    local aim,load=a.aim,a.load
    local x,y=a.x,a.y
    assert(not Combat.turn(s,3,.2))
    for _,bad in ipairs({0/0,math.huge,math.pi+.001,"north",false,{},.33}) do
        assert(not Combat.turn(s,1,bad) and not a.turnReadyAt)
    end
    assert(Combat.turn(s,1,math.pi/2))
    assert(s.events[1].kind=="turn" and s.events[1].seat==1)
    near(a.vy,speed)
    near(a.vx,0)
    assert(a.aim==aim and a.load==load and a.nextShot==math.huge and x==a.x and y==a.y)
    assert(not Combat.turn(s,1,"reverse"))
    step(s,1)
    near(a.y,y+speed*dt)
    local due=a.turnReadyAt
    near(due,3.5)
    assert(a.turnCharges==1)
    s.time=Combat.turnGap-.001
    assert(not Combat.turn(s,1,"reverse"))
    s.time=Combat.turnGap
    assert(Combat.turn(s,1,"reverse"))
    near(a.vy,-speed)
    assert(a.turnCharges==0 and a.turnReadyAt==due)
    s.time=due-.001
    assert(not Combat.turn(s,1,0))
    s.time=due
    assert(Combat.turn(s,1,0) and a.turnCharges==0 and a.turnReadyAt==7)
    s.time=10.5
    step(s,1)
    assert(a.turnCharges==2 and not a.turnReadyAt)
    print("PASS "..id.." unchanged speed, two charges, 250ms gap and sequential refills")
end
do
    local s,a=setup("Torch","Melon")
    a.vx,a.vy=34,0
    a.iceUntil=6
    s.puddles[1]={id=21,owner=2,x=a.x,y=a.y,untilTime=1}
    step(s,1)
    assert(a.inJuice and a.iceUntil)
    assert(Combat.turn(s,1,math.pi/2))
    near(a.vy,34*.65)
    step(s,60)
    near(a.vy,34)
    assert(not a.inJuice and a.iceUntil)
    local s2,p=setup("Torch")
    p.stunUntil=1
    assert(not Combat.turn(s2,1,0))
    p.stunUntil,p.hp=nil,0
    assert(not Combat.turn(s2,1,0))
    p.hp,s2.result=300,1
    assert(not Combat.turn(s2,1,0))
    local n=setup("Nut")
    assert(not Combat.turn(n,1,0) and Combat.bowl(n,1,0))
    print("PASS juice and ice retained, no turn under stun, after KO, after result or as Nut")
end
do
    local s,a,b=setup("Melon")
    b.vx,b.vy=-23,19
    assert(Combat.melonAim(s,1,117,43,true))
    a.load,a.nextShot="whole",.35
    for j=1,20 do
        step(s,1)
        local x,y=Combat.melonPoint(a,b,false)
        near(x,117) near(y,43)
    end
    local x,y=Combat.melonPoint(a,b,true,{x=10,y=100})
    near(x,10) near(y,100)
    assert(not Combat.turn(s,1,-math.pi/2))
    step(s,1)
    local shot=s.melons[1]
    near(shot.tx,117) near(shot.ty,43)
    assert(a.holding and a.targetX==117)
    assert(Combat.melonAim(s,1,101,106,false))
    assert(not Combat.melonAim(s,1,12,24,3))
    assert(shot.tx==117 and shot.ty==43)
    a.rounds,a.load,a.nextShot=3,"giant",s.time+.48
    step(s,3)
    assert(a.raiseAt)
    assert(Combat.melonAim(s,1,104,120,false))
    step(s,27)
    local giant=s.melons[#s.melons]
    assert(giant.fruit=="giant" and giant.tx==104 and giant.ty==120)
    assert(not a.targetX and not a.holding and a.rounds==0)
    local newX,newY=Combat.melonPoint(a,b,false)
    assert(newX~=104 and newY~=120 and newX<b.x and newY>b.y)
    assert(Combat.melonAim(s,1,0,0,false))
    local edgeX,edgeY=Combat.melonPoint(a,b,false)
    near(edgeX,0) near(edgeY,0)
    Combat.melonAuto(a)
    assert(not a.targetX and not a.targetY)
    print("PASS ground-locked hold, immediate local override, denied turn while aiming, in-flight lock, tap, giant and auto resume")
end
for _,kind in ipairs({"whole","slice","giant"}) do
    local cfg=Combat.melon[kind]
    local old=({whole={10,24},slice={10,16},giant={14,32}})[kind]
    assert(cfg.core>old[1] and cfg.radius>old[2])
    for _,test in ipairs({{cfg.core,cfg.direct},{cfg.core+.01,cfg.splash},{cfg.radius,cfg.splash},{cfg.radius+.01,0}}) do
        local s,a,b=setup("Melon")
        s.melons[1]={id=1,owner=1,fruit=kind,index=1,nx=1,ny=0,tx=b.x-test[1],ty=b.y,land=0}
        local hp=b.hp
        step(s,1)
        near(hp-b.hp,test[2])
        if kind=="giant" and test[1]>24 then assert(not b.inJuice) end
    end
    print("PASS "..kind.." direct and splash edges "..cfg.core.."/"..cfg.radius.." damage "..cfg.direct.."/"..cfg.splash)
end
