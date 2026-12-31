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

local cues,slots={},{}
local function note(scene,id,t,gain,pitch,key)
    assert(gain>0 and pitch>0)
    cues[id]=(cues[id] or 0)+1
    slots[key]=id
end
local function quiet() end
local fx=dofile("src/FrostFX.luau")({frost={delay=.3}},{play=note},{},function() return vec(0,0,0) end)
local lake=dofile("src/WinterLake.luau")
for style=1,2 do
    local dark=style==2
    local s={seeds={events={}},field={scale=.12},actors={{frostFive=true,frostStyle=style},{}},seat=1}
    local function queue(s,e,t,life)
        local item={at=t,e=e,life=life}
        table.insert(s.seeds.events,item)
        return item
    end
    local function fire(kind,id,t,opts)
        local e=opts or {}
        e.kind,e.fx,e.t,e.seat,e.nx,e.ny=kind,id,t,kind=="hit" and 2 or 1,1,0
        slots,cues={},{}
        assert(fx.event(s,e,t,true,quiet,queue))
        return s.seeds.events[#s.seeds.events]
    end
    fire("bloom","Frost",0)
    assert(cues.budFrost and not (cues.haloThrow or cues.noctThrow))
    fire("hit","Frost",.39)
    assert(cues.popFrost and cues.hit)
    local shot=fire("hit","Spike",1)
    assert(cues.popFrost and cues[dark and "drillSnap" or "aceDiamond"] and shot.lance)
    assert(shot.pressAt==1.046 and shot.snap==1.094 and shot.echoAt==1.143 and shot.chipsAt==1.216)
    local side=fire("hit","Spike",1.041,{frostCopy=true})
    assert(side.link and not side.pressAt and not cues.popFrost)
    fire("hit","Spike",1.6,{blocked=true})
    assert(cues[dark and "noctGuard" or "haloGuard"] and not cues.popFrost)
    local chill=fire("hit","Chill",1.92,{frost=6,full=true})
    assert(chill.crownSound and chill.crownTail and cues.crack and cues.freeze)
    assert(slots.sixthFrost2==(dark and "drillBreach" or "aceDiamond"))
    fire("hit","Chill",2.62,{frost=6})
    assert(not slots.sixthFrost2)
    fire("mirror","MirrorSwap",3.29)
    assert(cues[dark and "drillZip" or "brushDouble"])
    local scene={actors={{snapshot={frostImages=1}},{lastBlow={fx="Spike",frostTrio=true}}}}
    local show={t=.5,winner=1,b=vec(0,0,0),axis=vec(1,0,0),duration=2.8,lake=style,impact=dark and 2.04 or 1.92}
    local hits,still=0,0
    local function play(s,when,id)
        if s.t>=when and (s.prev or -1)<when then
            if id=="popFrost" then hits=hits+1 end
            if when>=(dark and 1.84 or 1.78) and when<(dark and 2.10 or 1.92) then still=still+1 end
        end
    end
    for j=0,168 do
        local function pose() return {yaw=0,pos=vec(0,0,0)} end
        show.t=j/60
        local w,l=pose(),pose()
        lake.sample(show,scene,w,l,{sound=play,beat=quiet},false)
        assert(show.frostImages==1 and show.rite==3 and show.spear)
        assert(l.pos.X==0 and l.pos.Z==0)
        if show.t>2.21 then assert(l.fade==1) end
        show.prev=show.t
    end
    assert(hits==1 and still==0)
end
print("PASS V209 V206 base, four spear offsets, copy, block, sixth, swap, last-hit and silence windows")
