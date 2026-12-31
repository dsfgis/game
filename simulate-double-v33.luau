-- Run as a Studio RunScript task against a copy of the V33 place.
-- The simulator only supplies aim angles. Combat.new/step own every match.
local Combat = require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"))
assert(Combat.plants.Double.life == 320 and Combat.plants.Pea.life == 300)
assert(Combat.peaBurst.maxBounces == 3 and Combat.double.followDamage == 11)

local dt = 1/60
-- Primary scenario uses the existing practice opponent's exact aim formula.
-- Control scenarios change acquisition speed, prediction, or the opening.
local profiles = {
    {name="practice", count=10000, interval=.16, predict=true, error=.035},
    {name="fast", count=3000, interval=1/30, predict=true, error=0},
    {name="slow", count=3000, interval=.30, predict=true, error=.035},
    {name="direct", count=3000, interval=.16, predict=false, error=.035},
    {name="straight", count=3000, interval=.16, predict=true, error=.035, straight=true},
}
local seed=331213
local started=os.clock()
local function aim(a,b,profile,time)
    local dx,dy=b.x-a.x,b.y-a.y
    local lead=profile.predict and math.min(.7,math.sqrt(dx*dx+dy*dy)/Combat.shotSpeed) or 0
    a.aim=math.atan2(dy+lead*b.vy,dx+lead*b.vx)+profile.error*math.sin(4*time)
end
local function match(profile,i,tot)
    -- Use an independent opening RNG so the same openings can be reused
    -- across profiles without changing the game's own stream of draws.
    local opening=Random.new(seed+i*1789)
    local cone=math.pi/3
    local x,y=opening:NextNumber(-cone,cone),opening:NextNumber(-cone,cone)
    if profile.straight then x,y=0,0 end
    local seat=i%2+1
    math.randomseed(seed+i*7919)
    local choices=seat==1 and {"Double","Pea"} or {"Pea","Double"}
    local s=Combat.new(choices,{x,math.pi+y})
    local a,b=s.balls[1],s.balls[2]
    local pea=s.balls[3-seat]
    local due,last,tick=0,0,0
    local totalCold=0
    while not s.result do
        if s.time>=due then
            aim(a,b,profile,s.time)
            aim(b,a,profile,s.time)
            due=s.time+profile.interval
            if profile.name=="fast" then due=due-1e-9 end
        end
        if pea.iceUntil then totalCold=totalCold+1 end
        Combat.step(s,dt)
        tick=tick+1
        if s.eventId~=last then
            local events=s.events
            for k=#events-(s.eventId-last)+1,#events do
                local e=events[k]
                if e.kind=="fire" then
                    if e.seat==seat then
                        tot.dshot=tot.dshot+1
                        if e.doubleIndex==1 then tot[e.element]=tot[e.element]+1 end
                    elseif e.burst then
                        tot.bshot=tot.bshot+1
                        if e.burst==1 then tot.volley=tot.volley+1 end
                    else tot.pshot=tot.pshot+1 end
                elseif e.kind=="hit" then
                    if e.seat~=seat then
                        tot.dhit=tot.dhit+1
                        if e.boosted then tot.combo=tot.combo+1 end
                    elseif e.burst then
                        tot.bhit=tot.bhit+1
                        if e.turns and #e.turns>0 then tot.bank=tot.bank+1 end
                    else tot.phit=tot.phit+1 end
                end
            end
            last=s.eventId
        end
    end
    assert(tick<=5401)
    tot.ticks=tot.ticks+tick
    tot.cold=tot.cold+totalCold
    tot.n=tot.n+1
    if s.timeout then tot.timeout=tot.timeout+1 end
    if s.result==seat then
        tot.d=tot.d+1
        if seat==1 then tot.left=tot.left+1 else tot.right=tot.right+1 end
        tot.dHP=tot.dHP+s.balls[seat].hp
    elseif s.result==3-seat then
        tot.p=tot.p+1
        tot.pHP=tot.pHP+pea.hp
    elseif s.result=="simultaneous" then tot.ko=tot.ko+1
    else assert(s.result=="draw") tot.draw=tot.draw+1 end
end
local fields={"n","d","p","ko","draw","timeout","left","right","ticks","cold","dshot","dhit","combo",
    "pshot","phit","bshot","bhit","volley","bank","plain","ice","flame","blue","dHP","pHP"}
print("DUEL_HEADER,name,"..table.concat(fields,","))
for _,profile in ipairs(profiles) do
    local tot={}
    for _,key in ipairs(fields) do tot[key]=0 end
    local yieldAt=os.clock()+.45
    for i=1,profile.count do
        match(profile,i,tot)
        if i%1000==0 or i==100 then
            print(string.format("DUEL_PROGRESS %s %d %.1fs",profile.name,i,os.clock()-started))
        end
        if os.clock()>yieldAt then
            task.wait()
            yieldAt=os.clock()+.45
        end
    end
    assert(tot.d+tot.p+tot.ko+tot.draw==tot.n and tot.left+tot.right==tot.d)
    assert(tot.combo*2<=tot.dhit and tot.bhit<=tot.bshot and tot.bank<=tot.bhit)
    local row={}
    for _,k in ipairs(fields) do row[#row+1]=string.format("%.1f",tot[k]) end
    print("DUEL_ROW,"..profile.name..","..table.concat(row,","))
end
print("DUEL_DONE",os.clock()-started)
