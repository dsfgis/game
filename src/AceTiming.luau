-- Visual clock for a single victim. Predict the nearest arriving Double card
-- from a snapshot, never advance the battle or change a projectile.
local C=require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"))
local Timing={}
local sqrt,min,max=math.sqrt,math.min,math.max
local radius=C.radius+C.peaRadius()
local function arrival(s,b)
    local x,y=s.x-b.x,s.y-b.y
    local vx,vy=s.vx-b.vx,s.vy-b.vy
    local rr=x*x+y*y-radius*radius
    if rr<=0 then return 0 end
    local v=vx*vx+vy*vy
    local dot=x*vx+y*vy
    local disc=dot*dot-rr*v
    if dot>=0 or v<.001 or disc<0 then return end
    return rr/(-dot+sqrt(disc))
end

function Timing.observe(unit,snapshot,seat,now)
    if not snapshot.balls or snapshot.phase~="fight" then
        unit.cardClock=nil
        return
    end
    local a,b=snapshot.balls[seat],snapshot.balls[3-seat]
    local clock=unit.cardClock or {flights={}}
    unit.cardClock=clock
    table.clear(clock.flights)
    for _,s in ipairs(snapshot.shots or {}) do
        if s.owner==seat and s.doubleIndex and not s.drone then
            local t=arrival(s,b)
            if t then clock.flights[s.id]=now+t end
        end
    end
    -- Before release, use the next firing time and the distance both
    -- plants can close by then. Never treat an idle pointer as rapid fire.
    local at=a.second or a.nextShot
    local sim=snapshot.time or 0
    clock.future=nil
    if not at or at<=sim or at==math.huge or a.stunUntil or a.drillHeld then return end
    if not a.second and not C.wantsShot(a,sim) then return end
    local x,y=b.x-a.x,b.y-a.y
    local d=sqrt(x*x+y*y)
    if d<.001 then return end
    local delay=at-sim
    local close=max(0,(x*(a.vx-b.vx)+y*(a.vy-b.vy))/d)
    local approaching=max(0,-(x*b.vx+y*b.vy)/d)
    local flight=max(0,d-delay*close-C.muzzle-radius)/(C.shotSpeed+approaching)
    clock.future=now+delay+flight
end

-- Lengths in the animation code describe its authored curve, in seconds.
-- The real time budget is separate, so all phases can speed up together.
local function deadline(q)
    local clock=q.source and q.source.cardClock
    if not clock then return end
    local at=clock.future
    for id,t in pairs(clock.flights) do
        if id>q.id and (not at or t<at) then at=t end
    end
    if at then
        local gap=at-q.stamp
        local spare=q.combo and .075 or min(.033,gap*.31)
        return max(.032,gap-spare)
    end
end
function Timing.finish(q)
    if q.done then return end
    q.done=true
    if q.target.activeCardHit==q then q.target.activeCardHit=nil end
    if q.target.acePulse and q.target.acePulse.owner==q then
        if q.target.light then q.target.light.OutlineColor=q.target.acePulse.base end
        q.target.acePulse=nil
    end
    if q.rush and q.rush.Parent then q.rush:Stop() end
    if q.voice and q.voice.Parent then q.voice:Stop() end
    if q.strike and q.strike.chip and q.strike.chip.Parent then q.strike.chip:Stop() end
    q.root:Destroy()
end

function Timing.start(q,e,source)
    -- A skill may land between two normal shots. Give it an independent
    -- short cut so neither impact takes ownership of the other's reveal.
    if e.drone then
        q.length,q.artTime,q.realAge=q.duration,0,0
        q.duration=.215
        return
    end
    local prior=q.target.activeCardHit
    -- Two hits can arrive in a single network update. Release the first
    -- graph before allocating its successor, without delaying either hit.
    if prior then Timing.finish(prior) end
    q.target.activeCardHit=q
    q.source,q.id=source,e.shotId or 0
    q.length=q.duration
    if q.combo and q.meet>0 then
        q.duration=q.k.air and .70 or .78
    end
    q.duration=min(q.duration,deadline(q) or math.huge)
    q.artTime,q.realAge=0,0
end

function Timing.advance(q,age)
    if q.done then return false end
    -- A late turn or a nearer new shot may reduce the remaining budget.
    -- Use the remaining fraction only. No phase is rewound or replayed.
    local endAt=deadline(q)
    if endAt then q.duration=min(q.duration,endAt) end
    if age+1e-6>=q.duration then
        Timing.finish(q)
        return false
    end
    local delta=max(0,age-q.realAge)
    local fraction=delta/max(.00001,q.duration-q.realAge)
    q.artTime+=(q.length-q.artTime)*min(1,fraction)
    q.realAge=max(q.realAge,age)
    return true
end
return Timing
