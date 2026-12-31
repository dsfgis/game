-- Run the production event handler in a headless, deterministic court.
local v={}
v.__index=v
local function vec(x,y,z) return setmetatable({X=x,Y=y,Z=z,Magnitude=1},v) end
function v:Min(w) return self end
function v:Max(w) return self end
v.__add=function(a,b) return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
v.__sub=function(a,b) return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
v.__mul=function(a,b) return vec(a.X*b,a.Y*b,a.Z*b) end
v.Unit=vec(1,0,0)
Vector3={new=vec}
CFrame={}
Color3={fromRGB=vec}
ColorSequence={new=function(x) return x end}
NumberSequence,ColorSequenceKeypoint,NumberSequenceKeypoint=ColorSequence,ColorSequence,ColorSequence
math.clamp=function(x,l,h) return math.max(l,math.min(h,x)) end
local cues,shakes={},{}
local function play(s,id,now,gain,pitch,slot)
    if now-(cues[slot] or -1)<.052 then return end
    cues[slot]=now
end
local function shake(s,now,x,y,force) shakes[#shakes+1]=force end
local fx=dofile("src/FrostFX.luau")({frost={delay=.3}},{play=play},{},function()return vec(0,0,0) end)
local function setup(seat,style)
    cues,shakes={},{}
    local scene={seeds={events={}},field={scale=.12},actors={{frostFive=true,frostStyle=style},{}},seat=seat}
    local function queue(s,e,t,life)
        local item={at=t,e=e,life=life}
        table.insert(s.seeds.events,item)
        return item
    end
    return function(t,copy,kind,blocked,full)
        local e={kind="hit",fx=kind or "Spike",frostCopy=copy,firstMirror=copy,t=t,seat=2,
            blocked=blocked,full=full,frost=full and 6 or 1,nx=1,ny=0}
        assert(fx.event(scene,e,1+t,true,shake,queue))
        local item=scene.seeds.events[#scene.seeds.events]
        assert(item.e==e and e.t==t and e.frostCopy==copy)
        return item
    end
end
for style=1,2 do
    for _,dt in ipairs({0,.016,.051,.116}) do
        local hit=setup(1,style)
        local a,b=hit(0,true),hit(dt,false)
        assert(a.link and not a.lance and b.lance and not b.link and b.upgrade and b.snap)
        assert(cues.lanceAttack2 and cues.promotedThud2 and cues.icePromoted2popFrost)
        assert(#shakes==1 and shakes[1]>.20)
        local c,d=hit(.3,true,"Chill"),hit(.3+dt,false,"Chill",false,true)
        assert(c.link and not c.fracture and d.fracture and not d.link and cues.sixthFrost2)
        hit=setup(1,style)
        a,b=hit(0,false),hit(dt,true)
        assert(a.lance and not a.link and b.link and not b.lance and #shakes==1)
        assert(hit(dt,true).link and hit(.118,false).lance)
        hit=setup(1,style)
        a,b=hit(0,false,"Frost"),hit(dt,false)
        assert(a.link and not a.snap and b.lance and cues.promotedThud2)
        assert(not hit(.22,false,"Spike",true).lance)
        assert(hit(.24,false).lance)
        for seat=0,2,2 do
            hit=setup(seat,style)
            a,b=hit(0,true),hit(dt,false)
            assert(a.style==style and b.style==style and a.lance and b.link)
        end
    end
end
print("PASS V179 same tick, 16/51/116/118ms, both hit orders, full chill, guard, sound slots, public silhouettes")
