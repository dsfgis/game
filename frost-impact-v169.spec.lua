-- Isolate local animation impulses. A light copy impact must not shorten a stronger hold.
local previous=math.atan2
math.atan2=math.atan2 or math.atan
local Feedback=dofile("src/ImpactFeedback.luau")
local function hit(power,fx,level,full,copy)
    local actor={kind="Frost"}
    Feedback.hit(actor,{kind="hit",fx=fx,nx=1,ny=0,amount=power,frost=level,full=full,frostCopy=copy},0,5,false)
    local heading,lean,lift,slide=Feedback.recoil(actor,0)
    assert(heading==0 and lean>0 and slide>0 and lift<0)
    assert(Feedback.recoil(actor,.28)==nil)
    local top=Feedback.sample(actor,0)
    assert(actor.press and top==actor.press.power)
    local hold=actor.press.release
    assert(Feedback.sample(actor,hold/2)==top)
    assert(Feedback.sample(actor,hold+.109)<0)
    assert(Feedback.sample(actor,.301)==0 and not actor.press)
    return top,hold
end
local a,s=hit(1.1,"Frost",nil,nil,true)
local b,t=hit(4.4,"Frost")
local c,u=hit(4.8,"Spike")
local d,v=hit(9.6,"Chill",6,true)
assert(a<b and b<c and c<d and s<t and t<u and u<v)
local echo,duration=hit(1.2,"Spike",nil,nil,true)
assert(echo==a and duration==s)
local previousImpact=0
for level=1,6 do
    local impact=hit(level*.8,"Chill",level,false,true)
    local primary=hit(level*1.6,'Chill',level,false)
    assert(previousImpact<impact and impact<primary)
    previousImpact=impact
end
local actor={kind="Frost"}
Feedback.hit(actor,{kind="hit",fx="Chill",nx=0,ny=1,amount=9.6,frost=6,full=true},.3,1,false)
local first=actor.press
Feedback.hit(actor,{kind="hit",fx="Frost",nx=1,ny=0,amount=1.1,frostCopy=true},.31,5,false)
assert(actor.press==first and math.abs(first.heading-math.pi/2)<.0001)
math.atan2=previous
print("PASS Frost copy, base, spike and burst impulse order, recovery, same-tick priority")
