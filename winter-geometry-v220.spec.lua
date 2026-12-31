-- Reuse the V218 test court. Load the actual V206 and V219 modules separately
-- so a comparison can catch changes to both primitives and their materials.
local palettes,assets={},{}
local function index(skin)
    local t={}
    for _,dark in ipairs({false,true}) do
        for _,g in ipairs(skin.winterFX(dark)) do t[g.name]=g end
    end
    return t
end
local skin206=assert(load(raw206GardenSkin,"@v206/GardenSkin"))()
local skin219=assert(load(raw219GardenSkin,"@v219/GardenSkin"))()
local stock=index(skin206)
local prior=index(skin219)
local current=index(Skin)
local function sameArray(x,y,tag)
    assert(#x==#y,tag.." size")
    for i,r in ipairs(x) do
        local b=y[i]
        if type(r)=="table" then
            assert(#r==#b,tag.." stride")
            for j,n in ipairs(r) do assert(n==b[j],tag.." row "..i.." component "..j) end
        else assert(b==r,tag.." index "..i) end
    end
end
local function compare(g,a,tag)
    sameArray(g.points,a.points,tag)
    sameArray(g.faces,a.faces,tag)
    if g.opacity or a.opacity then sameArray(g.opacity,a.opacity,tag) end
end
local shared,basics=0,0
for name,g in pairs(current) do
    local original=name:gsub("Basic","")
    if original==name then
        compare(g,assert(prior[name]),name)
        shared=shared+1
    else
        compare(g,assert(stock[original]),name)
        basics=basics+1
    end
end
for name in pairs(prior) do assert(current[name],name) end
assert(shared==72 and basics==15)
report("PASS 72 V219 shared and 15 V206 ordinary meshes, vertices, normals, RGB and faces")
local function historical(pool,name,cf,size,alpha)
    local g=stock[name]
    if g then
        local basic=name:gsub("^Dawn","DawnBasic"):gsub("^Night","NightBasic")
        local dest=current[basic] and basic or name
        if not assets[dest] then
            compare(g,assert(current[dest]),name)
            assets[dest]=true
        end
        return mesh(pool,dest,cf,size,alpha)
    end
    return mesh(pool,name,cf,size,alpha)
end
local oldFX=assert(load(raw206FrostFX,"@v206/FrostFX"))()(C,{play=noop},D,point,dot,dot,historical,nil,Cast)
local priorFX=assert(load(raw219FrostFX,"@v219/FrostFX"))()(C,{play=noop},D,point,dot,dot,mesh,nil,Cast)
local function signature(pool)
    local seq={}
    for _,p in ipairs(pool.fx) do
        local row={p.Name,p.source or "-",p.Color:hex(),number(p.Transparency),number(p.Size.X),number(p.Size.Y),number(p.Size.Z)}
        for _,v in ipairs({p.CFrame:GetComponents()}) do row[#row+1]=number(v) end
        seq[#seq+1]=table.concat(row," ")
    end
    for j=1,pool.flowN do
        local r=pool.streams[j]
        local b=r[1]
        local row={b.Name,number(b.Width0),number(b.Width1),number(b.CurveSize0),number(b.CurveSize1)}
        for _,point in ipairs({r[2],r[3]}) do
            for _,v in ipairs({point.CFrame:GetComponents()}) do row[#row+1]=number(v) end
        end
        for _,n in ipairs(b.Transparency.Keypoints) do row[#row+1]=number(n.Value) end
        seq[#seq+1]=table.concat(row," ")
    end
    return seq
end
local checks={}
local function match(a,b,kind,tag)
    local x,y=signature(a.seeds),signature(b.seeds)
    for i=1,max(#x,#y) do
        assert(x[i]==y[i],kind.." "..tag.." at "..i.." got "..(x[i] or "-").." expected "..(y[i] or "-"))
    end
    checks[kind]=(checks[kind] or 0)+1
end
local function pair(style,low,five,spike)
    local a,hero,victim=start(style,low)
    local b=start(style,low)
    hero.frostFive=five
    hero.fire=0
    hero.snapshot.attack=spike and "Spike" or "Frost"
    pose(hero,V(-5,0,0),0,.24)
    victim.now=V(7,0,0)
    b.actors=a.actors
    for _,s in ipairs({a,b}) do
        s.field.x,s.field.y,s.field.z=0,0,0
        s.seeds.events={}
        s.seeds.v.balls[2].frost=2
        s.seeds.v.buds={}
    end
    return a,b,hero,spike and priorFX or oldFX
end
local function flight(style,low,five,spike,role)
    local a,b,hero,ref=pair(style,low,five,spike)
    local label=(spike and "spike" or "ordinary")
    local key=spike and (five and "CrownLance" or "IceHarpoon") or (five and "RimeDart" or "RimePearl")
    local q={owner=1,id=17,nx=1,ny=0,x=1.61/C.studsPerUnit,y=0,k=hero.snapshot.attack,
        born=.8,speed=spike and 230 or 195,image=role~=0,firstMirror=role==1}
    a.seeds.v.buds={q}
    if role>0 then
        a.seeds.v.buds[2]={owner=1,id=21,k=q.k,x=q.x+4,y=0}
    end
    b.seeds.v.buds=a.seeds.v.buds
    for _,age in ipairs({.012,.026,.044,.084,.107,.17,.233,.309,.467}) do
        local t=age+q.born
        reset(a,t) reset(b,t)
        FX.shot(a,q,t) ref.shot(b,q,t)
        local shell=assert(findByName(a.seeds,key),key)
        match(a,b,label,style.."/"..role.."/"..age)
        if not low and role==0 and age==.233 then
            local slot=spike and 358 or five and 208 or 209
            local center=V(-.77,2.48,0)
            local cam=look(center+V(.54,3.47,10.46),center)
            capture("combat",style,slot,cam,a)
            local last=start(style,low)
            last.actors[1]=hero
            last.seeds.v.buds=a.seeds.v.buds
            reset(last,t)
            priorFX.shot(last,q,t)
            capture("prior",style,slot,cam,last)
            report(("PASS body form=%d %s size=%.3f %.3f %.3f"):format(style,key,shell.Size.X,shell.Size.Y,shell.Size.Z))
        end
    end
    if spike and five then
        q.struck=true
        for _,t in ipairs({1.3,1.36,1.44,1.495}) do
            reset(a,t) reset(b,t)
            FX.shot(a,q,t) ref.shot(b,q,t)
            match(a,b,"pierce",style.."/"..role.."/"..t)
        end
        assert(findByName(a.seeds,"PiercedCore"))
    end
    if role==0 then
        a.seeds.preview,b.seeds.preview=true,true
        local halo=start(style,low)
        halo.seeds.preview=true
        for _,t in ipairs({.07,.33,.611,.942,1.14}) do
            reset(a,t) reset(b,t)
            FX.sample(a,hero,t,t,spike) ref.sample(b,hero,t,t,spike)
            -- The surrounding halo belongs to the equipped plant, not to the
            -- projectile. Sample it independently from V219 before comparing.
            if five and not spike then
                reset(halo,t)
                priorFX.sample(halo,hero,t,-1,false)
                for i,p in ipairs(halo.seeds.fx) do
                    assert(p.Name==b.seeds.fx[i].Name,"halo order")
                    b.seeds.fx[i]=p
                end
            end
            match(a,b,"backpack",key.."/"..t)
        end
    end
end
local function effects(style,low,five,spike)
    for _,kind in ipairs({"bloom","hit","blocked","link"}) do
        local a,b,hero,ref=pair(style,low,five,spike)
        local function setup(scene,lib)
            local e={seat=kind=="bloom" and 1 or 2,fx=hero.snapshot.attack,x=61,y=0,t=1,nx=1,ny=0,frostId=12,
                blocked=kind=="blocked",kind=kind=="bloom" and "bloom" or "hit"}
            local item
            local function enqueue(_,msg,at,life)
                item={e=msg,at=at,life=life}
                table.insert(scene.seeds.events,item)
                return item
            end
            scene.seeds.v.time=1
            assert(lib.event(scene,e,1,false,noop,enqueue))
            if kind=="link" then
                e.frostId=13
                e.t=1.05
                lib.event(scene,e,e.t,false,noop,enqueue)
                assert(item.link)
            end
            return item
        end
        local m,n=setup(a,FX),setup(b,ref)
        for _,age in ipairs({.004,.014,.036,.051,.08,.101,.116,.132,.152,.173,.19,.22,.258,.294}) do
            if age<m.life then
                reset(a,1+age) reset(b,1+age)
                FX.burst(a,m,age) ref.burst(b,n,age)
                FX.traces(a,1+age) ref.traces(b,1+age)
                match(a,b,kind,hero.snapshot.attack.."/"..style.."/"..age)
            end
        end
    end
    local a=pair(style,low,five,spike)
    local queued
    local wall={x=194,y=2,kind="mirror",fx="PrismWall",seat=1,spike=spike,t=1.4,nx=1,ny=0}
    assert(FX.event(a,wall,1.4,false,noop,function(_,e,t,life)
        queued={e=e,at=t,life=life} return queued
    end))
    assert(queued)
    reset(a,1.45)
    FX.burst(a,queued,.05)
    assert((findByName(a.seeds,"EndCrystal")~=nil)==spike)
    checks.wall=(checks.wall or 0)+1
end
local function path(style,low)
    local a,b=pair(style,low,true,false)
    for _,length in ipairs({.75,2,6,18,94,177,219}) do
        local z={owner=1,id=3,nx=1,ny=0,dx=length,dy=0,x=-length/2,y=0,ends=C.frost.duration}
        for _,t in ipairs({.067,.859,z.ends-.133,z.ends}) do
            reset(a,t) reset(b,t)
            FX.path(a,z,t) priorFX.path(b,z,t)
            match(a,b,"ice",style.."/"..length.."/"..t)
        end
    end
end
for i=1,2 do
    for _,low in ipairs({false,true}) do
        for _,five in ipairs({false,true}) do
            for _,spike in ipairs({false,true}) do
                for role=0,2 do flight(i,low,five,spike,role) end
                effects(i,low,five,spike)
            end
        end
        path(i,low)
    end
end
for _,kind in ipairs({"ordinary","spike","pierce","backpack","bloom","hit","blocked","link","wall","ice"}) do
    report("PASS "..kind.." "..checks[kind].." matches")
end

-- Identical V219 and V220 combat inputs. Record requests before CourtAudio's
-- playback limiter so differences between two live sessions cannot mask drift.
local function requests(version,scene,style,spike,listener)
    local rows={}
    local function note(s,id,at,gain,pitch,slot,offset,channel)
        rows[#rows+1]=table.concat({id,("%.9f"):format(at),("%.9f"):format(gain),("%.9f"):format(pitch),
            tostring(slot),tostring(offset),tostring(channel)}," ")
    end
    local fx=version(C,{play=note},D,point,dot,orb,mesh,nil,Cast)
    local function add(kind,key,t,options)
        local e=options or {}
        e.t,e.kind,e.fx=t,kind,key
        e.seat=kind=="hit" and 2 or 1
        e.x,e.y,e.nx,e.ny=61,0,1,0
        reset(scene,t)
        scene.seat=listener
        local item
        assert(fx.event(scene,e,t,true,noop,function(_,event,now,life)
            item={e=event,life=life,at=now}
            table.insert(scene.seeds.events,item)
            return item
        end))
        assert(item,key)
        return item
    end
    local bolt=spike and "Spike" or "Frost"
    local function frames(item)
        for j=0,19 do
            local u=j/60
            if u<item.life then
                reset(scene,item.at+u)
                fx.burst(scene,item,u)
            end
        end
    end
    frames(add("bloom",bolt,0))
    frames(add("hit",bolt,.41,{frostId=1}))
    frames(add("mirror","PrismWall",.81,{spike=spike}))
    frames(add("hit",bolt,1.24,{blocked=true}))
    local a=add("hit",bolt,2.1,{frostId=2})
    local b=add("hit",bolt,2.127,{frostId=3,frostCopy=true,firstMirror=true,together=true})
    local c=add("hit",bolt,2.167,{frostId=4,frostCopy=true,together=true,frostTrio=true})
    frames(a) frames(b) frames(c)
    frames(add("hit","Chill",2.4,{frost=6,full=true,frostTrio=true}))
    return rows
end
local v219=assert(load(raw219FrostFX,"@v219/FrostFX"))()
local v220=require("FrostFX")
local rows,runs=0,0
for style=1,2 do
    for _,low in ipairs({false,true}) do
        for _,five in ipairs({false,true}) do
            for _,spike in ipairs({false,true}) do
                for seat=1,2 do
                    local a,b=pair(style,low,five,spike)
                    local x=requests(v219,a,style,spike,seat)
                    local y=requests(v220,b,style,spike,seat)
                    assert(#x>0 and #x==#y,"voice count")
                    for i,row in ipairs(x) do assert(row==y[i],row.." vs "..tostring(y[i])) end
                    runs=runs+1 rows=rows+#x
                end
            end
        end
    end
end
report("PASS audio V219 vs V220 "..runs.." identical inputs, "..rows.." matched playback requests")
