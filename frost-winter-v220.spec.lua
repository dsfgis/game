local b=dofile("src/PlantBook.luau")
assert(#b.skins("Frost")==2 and b.quality.Frost==5 and b.skinGrade("Frost",2).prism)
local r={Frost=b.read({xp=700,skin=2,form=2,skins={PeaCandy=true}},"Frost")}
assert(r.Frost.skin==1 and not b.chooseForm(r.Frost,2,"Frost"))
r.Frost=b.read({xp=700,skin=2,form=3,skins={FrostSwan=true}},"Frost")
assert(b.look(r.Frost).form==1 and b.look(r.Frost).tier==5)
assert(b.chooseForm(r.Frost,2,"Frost") and not b.chooseForm(r.Frost,3,"Frost"))
local data={id="Frost",skin=2,tier=1,form=3,effects=false,skinEffects=false}
assert(not b.configure(r,data) and r.Frost.effects and r.Frost.skinEffects and r.Frost.form==2)
data.form=2
assert(b.configure(r,data))
local row=b.look(b.read(r.Frost,"Frost"))
assert(row.form==2 and row.skin==2 and not row.skinEffects and row.tier==1)
data.skin,data.form=1,nil
assert(b.configure(r,data) and not b.look(r.Frost).form)
data.skin=2
assert(b.configure(r,data) and b.look(r.Frost).form==2)
local skin=dofile("src/GardenSkin.luau")
for i=1,2 do
    local optics=skin.winterFX(i==2)
    local found={}
    -- The ordinary shot has a separate V206 pearl, six dyes and the Night facet.
    assert(#optics==(i==1 and 43 or 44))
    for _,g in ipairs(optics) do
        assert(not found[g.name] and g.freeze and #g.faces<10000 and #g.faces>8)
        for _,p in ipairs(g.points) do
            assert(p[4]>=0 and p[4]<=0xffffff and math.abs(p[5]^2+p[6]^2+p[7]^2-1)<.00001)
        end
        found[g.name]=true
    end
    local prefix=i==1 and "Dawn" or "Night"
    assert(found[prefix.."Vane"])
    for _,suffix in ipairs({"Pearl","IceHeart","PolarJet","FrostShard","AuroraSail","FrostWake","IceFloe"}) do
        assert(found[prefix.."Basic"..suffix],prefix..suffix)
    end
    assert((found[prefix.."BasicFacet"] or false)==(i==2))
    for _,suffix in ipairs({"Pinion","LakeSilk","SilkWing","WindTurn","IceSurf","Crescent","TwinQuill","Horizon","MirrorSheet","LakeFeather","Moonwash","IcePetal","SunVeil"}) do
        assert(found[prefix..suffix],prefix..suffix)
    end
    for _,id in ipairs({"RimeArc","GlacierGlass","FrostWake","FrostWave","QuartzBlade","FrostShard","IceMirror","IceFloe","RimeDart","CrownLance","IceHeart","PrismWing","PolarJet","AuroraSail","Facet","Pearl","Vane","Plume","Cygnus","FlightWing","Pane1","Pane2","Pane3"}) do
        assert(found[prefix..id],"missing "..prefix..id)
    end
end
math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local s=C.startDuel({"Frost","Pea"},{0,math.pi})
local a,z=s.balls[1],s.balls[2]
a.x,a.y,z.x,z.y=51,80,174,80
a.vx,a.vy,z.vx,z.vy=0,0,0,0
a.nextShot,z.nextShot=.1,math.huge
a.series=3
for k=1,144 do
    C.step(s,1/60)
    if a.mirror then break end
end
local old=assert(a.mirror)
a.frostReady=true
assert(C.startFrost(s,1) and a.echo==old and a.mirror.free)
a.series,a.nextShot=3,s.time+.04
local first,third,duet=false,false,false
for j=1,98 do
    C.step(s,1/60)
    for _,q in ipairs(s.buds) do
        if q.origin==a.mirror.uid then assert(q.firstMirror) first=true end
        if q.origin==old.uid then assert(not q.firstMirror) third=true end
    end
    for _,e in ipairs(s.events) do if e.together then duet=true end end
end
assert(first and third and s.ice.a3.firstMirror and not s.ice.a2.firstMirror and duet)
assert(C.frost.delay==.3 and C.frost.swapAim==1 and C.frost.base==4.4 and C.frost.spike==4.8)
print("PASS V220 two selectable forms under one prism unlock, wardrobe validation, 87 optical meshes, first and third roles frozen per volley, paired hits, stock balance")
