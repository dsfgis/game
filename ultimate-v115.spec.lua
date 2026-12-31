-- Off-line probes of local presentation only. Also exercise multi-hit ownership.
math.atan2=math.atan2 or math.atan
local F=dofile("src/ImpactFeedback.luau")
local function check(e,style,ms,power,vertical,level)
    local actor={kind="Pea"}
    e.kind,e.nx,e.ny="hit",.8,.6
    F.hit(actor,e,1,level or 0,style=="seed")
    local p=actor.press
    assert(p.style==style and math.abs(p.release-1-ms/1000)<1e-6,style.." hold")
    assert(math.abs(p.power-power)<1e-6 and not not p.vertical==vertical,style.." power or axis")
    assert(F.sample(actor,1)==p.power and F.sample(actor,p.release)==p.power)
    local a,x,y,z=F.recoil(actor,p.release)
    assert(a==p.heading and z>=0 and x>0 and y<0)
    if vertical then
        local _,_,up=F.recoil(actor,p.release+.094)
        assert(up>0,"missing vertical recovery")
    end
    F.hit(actor,{kind="hit",nx=-1,ny=0},1.01,0,false)
    assert(actor.press==p,"weak hit stole the pose")
    actor.showPose={}
    assert(not F.recoil(actor,1.02))
    actor.showPose=nil
    assert(not F.recoil(actor,1.5) and F.sample(actor,1.5)==0 and not actor.press)
    print("PASS",style,e.direct and "direct" or "edge",ms,power)
end
check({squad=9,direct=true},"seed",60,1.81,false,5)
check({drone="ice",drop=1,direct=true},"ice",55,1.46,false)
check({drone="ice",drop=1,direct=false},"ice",30.25,1.46*.62,false)
check({drone="blast",drop=2,direct=true},"blast",85,1.76,false)
check({drone="blast",drop=2,direct=true,iceFire=true},"shatter",94,1.86,false)
check({drone="blast",drop=2,direct=false,iceFire=true},"shatter",51.7,1.86*.62,false)
check({fruit="rain",wave=4,direct=true},"melon",96,1.88,true)
check({fruit="rain",wave=4,direct=false},"melon",52.8,1.88*.68,false)
check({fx="SerpentImpact",direct=true},"dive",106,1.94,true)
check({fx="SerpentImpact",direct=false},"dive",45,1.08,false,5)
check({fx="SerpentHit",level=5,direct=true},"sweep",65,1.6,false)
check({fx="SerpentHit",level=5,direct=false},"sweep",35,.84,false)
check({fx="PearlHit",direct=true},"pearl",45,1.16,true)
check({fx="PearlHit",direct=false},"pearl",23,.68,false)
local lead={}
F.hit(lead,{kind="hit",drone="blast",element="blue",iceFire=true,nx=1,ny=0},0,0,false)
assert(not lead.press.style and not lead.press.airstrike)
print("PASS no combo for a blue ignition alone")
CFrame,Vector3,Color3={},{},{fromRGB=function() return {} end}
local audio={play=function(s,id,now,gain,pitch,slot) s[slot]=gain end}
local fx=dofile("src/SerpentFX.luau")({serpent={rise=.85,dive=.65,total=5},width=212},audio,{},{},function()return {} end)
local function pulse(s,now,nx,ny,gain) s.kick=gain end
local scene={seeds={}}
local function step(id,seat,at,dir)
    fx.event(scene,{fx=id,t=at,seat=seat,x=133,y=30,level=5,direct=dir},1,true,pulse)
end
step("SerpentCrash",1,15)
assert(not scene.dragonHead2 and scene.kick<.1)
step("SerpentImpact",2,14.99,true)
assert(not scene.dragonHead2 and scene.kick<.1)
step("SerpentCrash",2,15)
step("SerpentImpact",2,15,true)
assert(scene.kick==.52 and scene.dragonHead2 and scene.seeds.emberEvents[1].contact==1 and not scene.seeds.emberEvents[2].contact)
step("SerpentImpact",1,15,false)
assert(scene.kick<.31 and scene.kick>.22 and scene.dragonHead1<scene.dragonHead2 and scene.seeds.emberEvents[2].contact==.56)
print("PASS two simultaneous dragons, missed crater, direct slam, edge, unrelated event")
