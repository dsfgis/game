math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local function match(other)
    local s=C.new({"Melon",other or "Pea"},{0,math.pi})
    local a,b=s.balls[1],s.balls[2]
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    a.nextShot,b.nextShot=math.huge,math.huge
    return s,a,b
end
local function step(s,n)
    for i=1,n do C.step(s,1/60) end
end
local function close(x,y) assert(math.abs(x-y)<1e-6,tostring(x).." vs "..tostring(y)) end
local s,a,b=match()
assert(not C.startRain(s,2) and not C.canRain(b) and not C.special(s,2,0))
a.stunUntil=1
assert(not C.special(s,1,0))
a.stunUntil=nil
a.butterUntil=1
assert(not C.startRain(s,1))
a.butterUntil=nil
assert(C.special(s,1,.4) and not C.special(s,1,0) and s.eventId==1)
local ticks={54,64,74,90,98,106,114,122,144,165,237}
local damage={8,8,8,10,10,10,10,10,18,18,50}
local last,hits,falls,peak=0,0,0,0
for tick=1,417 do
    step(s,1)
    peak=math.max(peak,#s.melons)
    for _,e in ipairs(s.events) do
        if e.id>last then
            last=e.id
            if e.kind=="splat" then
                falls=falls+1
                assert(e.index==falls and e.fruit=="rain" and e.outcome=="direct")
                assert(tick==ticks[falls] and e.drop==falls)
                local p=s.puddles[#s.puddles]
                assert(p.id==e.drop and p.wave==e.wave and p.x==e.x and p.y==e.y)
                close(p.untilTime-p.at,C.melon.rain[e.wave].duration)
            elseif e.kind=="hit" then
                hits=hits+1
                assert(e.wave and e.direct and e.index==hits and hits==falls and e.amount==damage[hits])
            end
        end
    end
    if tick>=165 and tick<183 then assert(#s.melons==0 and a.rain.landed==10) end
    if tick==183 then assert(#s.melons==1 and s.melons[1].wave==4) end
    if tick==237 then assert(not a.rain and b.inJuice and b.hp==140) end
    assert(#s.linger==0 and not a.inJuice and not C.special(s,1,0))
end
assert(hits==11 and falls==11 and peak==5 and not b.inJuice and not s.puddles[1])
print("PASS 3/5/2/1, 18 quiet ticks, independent landing clocks, 160 direct damage, cleanup, no recast")
s,a,b=match()
assert(C.special(s,1,0))
step(s,10)
local drop=s.melons[1]
local x,y=drop.tx,drop.ty
b.x,b.y=111,39
step(s,44)
assert(b.hp==300 and not b.inJuice and #s.linger==0)
assert(s.puddles[1].x==x and s.puddles[1].y==y)
b.x,b.y,b.vx=x,y,50
step(s,1)
close(b.vx,32.5)
assert(b.inJuice and b.hp==300)
b.x,b.y=x-24,y
step(s,1)
close(b.vx,50)
assert(not b.inJuice)
s,a,b=match()
assert(C.startRain(s,1))
step(s,53)
b.x=b.x-14
step(s,1)
assert(b.hp==296 and not b.inJuice)
b.x=b.x+14
step(s,20)
b.vx=20
b.inJuice=nil
step(s,1)
close(b.vx,13)
assert(#s.puddles==3 and b.inJuice)
step(s,1)
close(b.vx,13)
print("PASS locked points, miss still leaves juice, no delayed damage, splash, non-stacking wet speed")
s,a,b=match()
a.load,a.nextShot,a.rounds="slice",1/60,2
step(s,1)
assert(a.sliceIndex==2)
local when,series=a.nextShot,a.sliceSeries
assert(C.special(s,1,0))
step(s,18)
assert(a.rounds==3 and a.load=="giant" and a.nextShot==when and a.rainUsed)
local count=0
for _,m in ipairs(s.melons) do if m.fruit=="slice" then count=count+1 assert(m.series==series) end end
assert(count>=1 and a.rain.launched==1)
step(s,80)
assert(a.thrown=="giant" and a.rounds==0 and a.rain)
print("PASS mid-slice launch does not interrupt the volley, change its interval or skip the giant")
s,a,b=match("Melon")
assert(C.special(s,1,0) and C.special(s,2,0))
step(s,237)
assert(a.hp==200 and b.hp==200 and s.shotId==22 and not a.rain and not b.rain)
s,a,b=match()
b.hp=8
assert(C.startRain(s,1))
step(s,54)
assert(s.result and not a.rain and #s.melons==0 and #s.puddles==0 and not b.inJuice)
s,a,b=match()
assert(C.canRain(a) and not a.rainUsed)
local bot=dofile("src/GardenBot.luau")(C)
s.time=7.5
bot.act(s,1,1)
assert(a.rainUsed)
print("PASS simultaneous casts, KO cleanup, fresh battle and practice bot")
s,a,b=match("Double")
assert(C.special(s,2,0) and C.useDrone(s,2,"flight") and C.special(s,1,0))
step(s,54)
close(b.hp,C.plants.Double.life-6)
local lastHit=s.events[#s.events]
assert(lastHit.kind=="hit" and lastHit.shielded and lastHit.wave==1)
s,a,b=match("Nut")
assert(C.special(s,1,0))
step(s,54)
lastHit=s.events[#s.events]
assert(lastHit.kind=="hit" and lastHit.face=="front" and lastHit.guard>0 and lastHit.amount<8)
print("PASS flight reduction and directional wall-nut guard use the shared damage rules")
