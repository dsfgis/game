-- Uses the same transform and colour doubles as the solar render suite.
local Display={reduce=false,peak=1,trail=1}
local seen,points,cues,peak={}, {}, {},0
local function draw(s,key,cf,size,tone,a)
    assert(valid(cf.Position) and valid(size) and valid(tone) and a>=0 and a<=1,key)
    assert(size.X>0 and size.Y>0 and size.Z>0,key)
    if key~="CinderSpit" then
        local radius=size.Z*.5
        for side=-1,1,2 do
            local p=cf.Position+vec(cf.r[3],cf.r[6],cf.r[9])*(side*radius)
            assert(p.X>0 and p.Z>0 and p.X<Combat.width*s.field.scale and p.Z<Combat.height*s.field.scale,key)
        end
    end
    s.seeds.n=s.seeds.n+1
    local t=points[key] or {}
    points[key]=t
    t[#t+1]={pos=cf.Position,len=size.Z,alpha=a}
    seen[key]=(seen[key] or 0)+1
end
local function play(_,id,now,g,p,slot) cues[#cues+1]={id=id,t=now,g=g,p=p,slot=slot} end
local FX=assert(loadfile("src/FirePeaFX.luau","t",env))()(Combat,{play=play},Display,point,draw)
local seq=0
local function scene(light)
    return {actors={{},{}},field={scale=Combat.studsPerUnit,y=0},seat=1,seeds={light=light,n=0,events={}}}
end
local function emit(s,e,clock)
    seq=seq+1
    e.seat=e.kind=="hit" and 2 or 1
    e.fx,e.stage,e.id="FirePea",e.stage or 3,e.id or seq
    e.nx,e.ny=e.nx or 1,e.ny or 0
    e.x,e.y=e.x or 110,e.y or 77
    e.t=clock or 0
    FX.event(s,e,e.t,true,function() end,function() return {} end)
end
local function sample(s,t)
    seen,points={},{}
    s.seeds.n=0
    FX.scars(s,t)
    local n=s.seeds.n
    peak=math.max(peak,n)
    assert(n<=((Display.reduce or s.seeds.light) and 42 or 108))
    assert(n<=(s.seeds.cap or 535)-(s.seeds.used or 0))
    return n
end
for mode=1,3 do
    Display.reduce=mode==3
    local small=mode==2
    for _,d in ipairs({{1,0},{0,1},{-1,0},{0,-1},{1,1},{-1,1},{1,-1},{-1,-1}}) do
        local x,z=d[1],d[2]
        local s=scene(small)
        local v=vec(x,0,z).Unit
        local bounce={kind="bank",banks=2,x=112-x*105,y=80-z*73,nx=v.X,ny=v.Z,inX=-v.X,inY=-v.Z}
        emit(s,bounce)
        emit(s,bounce)
        assert(#s.seeds.sunScars==1,"duplicate contact")
        sample(s,.282)
        assert(seen.WallChar==1 and seen.HotCrack and not seen.ImpactChar,"wall "..x..","..z.." soot="..tostring(seen.WallChar).." hot="..tostring(seen.HotCrack))
        if mode>1 then assert(not seen.CinderSpit and not seen.RiftGlow) end
        local m=s.seeds.sunScars[1]
        local p=points.WallChar[1].pos
        if x~=0 then assert(math.abs(p.X-(x<0 and Combat.width*s.field.scale or 0))<1.1) end
        if z~=0 then assert(math.abs(p.Z-(z<0 and Combat.height*s.field.scale or 0))<1.1) end
        sample(s,m.life*.67)
        assert(not seen.HotCrack and seen.WallChar and (p-points.WallChar[1].pos).Magnitude<.0001)
        assert(sample(s,m.life+.01)==0 and not s.seeds.sunScars)
    end
    print("PASS wall positions, single corner, clipping, fixed soot, cooling and expiry",mode)
    for k=1,3 do
        local s=scene(small)
        local ring={kind="hit",direct=true,solar=true,rings=k}
        emit(s,ring)
        sample(s,.275)
        assert(seen.SealChar==6 and not seen.ImpactChar and seen.HotCrack)
        local p=points.SealChar[1].pos
        local center=point(s,ring.x,ring.y,0)
        assert(math.abs((p-center).Magnitude-Combat.firePea.rings[k]*s.field.scale-.293-.058*k)<.01)
        s.actors[2].now=vec(8,6,2)
        ring.x,ring.y=9,145
        sample(s,.706)
        assert((points.SealChar[1].pos-p).Magnitude<.0001,"seal dragged the soil")
        s=scene(small)
        emit(s,{kind="hit",direct=true,stage=k,contact="body"})
        sample(s,.317)
        assert(seen.ImpactChar==1 and not seen.PierceChar and seen.HotCrack)
        emit(s,{kind="hit",direct=true,stage=k,contact="pierce",nx=.6,ny=-.8},.72)
        sample(s,1.03)
        assert(seen.PierceChar and seen.ImpactChar==2)
    end
    for _,d in ipairs({{1,0},{0,1},{.6,.8}}) do
        local s=scene(small)
        emit(s,{kind="hit",direct=true,contact="pierce",x=Combat.radius,y=Combat.radius,nx=d[1],ny=d[2],banks=3})
        sample(s,.45)
        assert(seen.ImpactChar==1 and seen.PierceChar)
    end
    print("PASS all three layers and stages, moved target, exit scar, corner hits",mode)
    local s=scene(small)
    for _,ev in ipairs({{kind="bloom"},{kind="emberSkid",force=.7},{kind="wick"},
            {kind="hit",contact="graze"},{kind="hit",contact="wall"},{kind="hit",direct=true,blocked=true},
            {kind="hit",direct=true,aegis=true}}) do emit(s,ev) end
    assert(sample(s,.28)==0,"spurious burn")
    cues={}
    emit(s,{kind="cinder",stage=1,banks=1,x=220,y=72})
    assert(#cues==1 and cues[1].id=="sunCinder" and cues[1].slot=="solarLastWall")
    emit(s,{kind="hit",stage=1,banks=1,contact="wall"})
    assert(#cues==2 and cues[2].id=="sunGraze" and cues[2].g<cues[1].g)
    sample(s,.331)
    assert(seen.WallChar==1 and not seen.ImpactChar)
    for i=1,18 do emit(s,{kind="hit",direct=true,solar=i%2==0,rings=i%3+1,x=i*5,y=i*7},.1*i) end
    assert(#s.seeds.sunScars==6)
    peak=0
    for tick=0,180 do sample(s,1.8+tick/60) end
    assert(not s.seeds.sunScars)
    emit(s,{kind="hit",direct=true,contact="pierce"})
    s.seeds.cap,s.seeds.used=111,109
    assert(sample(s,.49)==2)
    s.seeds.used=111
    assert(sample(s,.52)==0)
    print("PASS cinder + splash single deposit, no invented hits, spent pool, 18 overlaps, peak",mode,peak)
end
print("PASS V219 scorch tests")
