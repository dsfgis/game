local crown=assert(loadfile("src/FlameCrown.luau","t",env))()
local function rig()
    local g={}
    for j=1,6 do g["solar"..j]={{cf=frame(.1,.3,0),p={Size=vec(1,1,1)}}} end
    return {fine=true,groups=g}
end
local function fire(r,h,t,age,dt)
    local pose={}
    crown.motion(r,pose,h,t,age,0,false,{vx=0,vy=0,fireStage=3},dt,false)
    for i=1,6 do
        local key="solar"..i
        assert(valid(pose[key].Position))
        local part=r.groups[key][1].p
        assert(part.Size.Y>.1 and part.Transparency>=0 and part.Transparency<=1)
    end
    return r.wicks
end
local a=rig()
local x=fire(a,frame(),0,20,0)
local saved={}
for i=1,4 do saved[i]=x[i].free end
x=fire(a,frame(52,3,0)*angles(0,2,0),.012,.031,.012)
local detached=0
for i=1,4 do
    if (x[i].free-saved[i]).Magnitude<.26 then
        assert((x[i][1]-saved[i]).Magnitude>40)
        detached=detached+1
    end
end
assert(detached>=3)
for _,fps in ipairs({30,60,120}) do
    for phase=0,15 do
        local maxPush,maxKick,maxReturn=0,0,0
        for i=0,math.floor(.34*fps) do
            local t=(i+phase/16)/fps
            local _,_,eyes,push,_,snap,reset=crown.stroke(t,0,false,false,3)
            if t<=.09 then assert(eyes>=.568,"eyes opened at release") end
            if t>=.10 then assert(eyes<.568,"eyes failed to recover") end
            maxPush=math.max(maxPush,push)
            maxKick=math.max(maxKick,snap)
            if t>.14 then maxReturn=math.max(maxReturn,reset) end
        end
        assert(maxPush>.85 and maxKick>.86 and maxReturn>.86,fps)
    end
    print('PASS 16 sub-frame offsets for push, recoil and recovery',fps)
end
print("PASS detached crown embers after pivot",detached)
for _,thin in ipairs({false,true}) do
    local cap=thin and 16 or 46
    local s={field={scale=Combat.studsPerUnit,y=0},actors={{},{}},seeds={light=thin,root={}},phase="fight"}
    local v={balls={},buds={}}
    for i=1,2 do
        local base=frame(5*i,2.62,9)
        s.actors[i]={solarHead=base,solarPort=base.Position,now=base.Position,solarWicks=fire(rig(),base,2,1,.015)}
        v.balls[i]={kind='FirePea',sunRings=3,sunEnd=9}
        local path=Combat.flarePath(30,80,1.22,3,false)
        v.buds[i]={k="FirePea",owner=i,stage=3,path=path,leg=4,id=10+i,along=17}
    end
    -- Real wall contact visibly retracts both tails, even on the light pool.
    for _,p in ipairs(v.buds) do p.legTime=.021 p.along=Combat.flareDistance(p.path[4],p.legTime) end
    FX.draw(s,v,3,0,3)
    local heads,tails=0,0
    for i=1,s.seeds.sunN do
        local name=s.seeds.sunLines[i].beam.Name
        if name=='EmberSpear' then heads=heads+1 elseif name=='SunRibbon' then tails=tails+1 end
    end
    assert(heads==2 and tails==0)
    FX.finish(s.seeds)
    for _,p in ipairs(v.buds) do p.legTime=.167 p.along=Combat.flareDistance(p.path[4],p.legTime) end
    for rep=1,3 do
        FX.draw(s,v,3,0,3)
        local event={kind="bank",id=38,seat=1,stage=3,banks=3,nx=0,ny=-1,inX=0,inY=1,x=40,y=135,rad=7,reach=27}
        FX.burst(s,{e=event,life=.483,at=3,flash=true},rep==1 and .073 or .105)
        local n=s.seeds.sunN
        local names={}
        for i=1,n do
            local q=s.seeds.sunLines[i]
            names[q.beam.Name]=(names[q.beam.Name] or 0)+1
            assert(q.beam.Width0>0 and q.beam.Width1>0)
        end
        assert(n<=cap and names.EmberSpear==2 and names.SunRibbon==2)
        assert(names.BankTrace)
        if rep==1 then assert(not names.BankWave and not names.LastRail)
        else
            assert(names.BankWave)
            if not thin then assert(names.LastRail==2) end
        end
        if rep==1 then print('PASS two casters, two rings, 3rd bank and contact',n,cap) end
        FX.finish(s.seeds)
        FX.finish(s.seeds)
        for _,q in ipairs(s.seeds.sunLines) do assert(not q.beam.Enabled) end
    end
end
