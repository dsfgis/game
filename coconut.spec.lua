-- Mathematical checks across the full cycle plus the reduced motion and sparse settings.
local M=dofile("src/Coconut.luau")
local reload=dofile("src/Combat.luau").plants.Husk.interval-.35
local Skin=dofile("src/GardenSkin.luau")
local assets={}
local chips={}
for _,mesh in ipairs(Skin.coconutFX()) do
    assert(#mesh.faces>0 and #mesh.faces<20000)
    assets[mesh.name]=true
    if mesh.name=="RindChip" or mesh.name=="RindChipHot" then
        chips[mesh.name]=mesh
        local vol,ends,edges=0,0,{}
        for _,p in ipairs(mesh.points) do
            if math.abs(p[1])>.499 then ends=ends+1 end
        end
        for _,f in ipairs(mesh.faces) do
            local a,b,c=mesh.points[f[1]],mesh.points[f[2]],mesh.points[f[3]]
            vol=vol+a[1]*(b[2]*c[3]-b[3]*c[2])+a[2]*(b[3]*c[1]-b[1]*c[3])+a[3]*(b[1]*c[2]-b[2]*c[1])
            for j=1,3 do
                local u,v=f[j],f[j%3+1]
                local id=math.min(u,v)*1000+math.max(u,v)
                edges[id]=(edges[id] or 0)+1
            end
        end
        for _,count in pairs(edges) do assert(count==2,"open or non-manifold edge") end
        assert(ends==2 and vol/6>.075 and vol/6<.077,"tip or volume regression")
        print("PASS watertight two-tip shell, local mesh volume",vol/6)
    end
    for _,p in ipairs(mesh.points) do
        assert(p[4]>=0 and p[4]<=0xffffff)
        assert(math.abs(p[5]^2+p[6]^2+p[7]^2-1)<.0001)
    end
    for _,f in ipairs(mesh.faces) do for _,i in ipairs(f) do assert(mesh.points[i]) end end
end
local marks=0
for i,p in ipairs(chips.RindChip.points) do
    local q=chips.RindChipHot.points[i]
    for _,j in ipairs({1,2,3,5,6,7}) do assert(p[j]==q[j],"different silhouette across seats") end
    if p[4]~=q[4] then
        assert(p[1]>-.26 and p[1]<-.15)
        assert(p[4]%256>math.floor(p[4]/65536) and q[4]%256<math.floor(q[4]/65536))
        marks=marks+1
    end
end
assert(marks==28,"missing team stripe")
print("PASS matching shape and normals, separate warm and cool stripes")
local function count(kind,t,sparse,reduce)
    local n=0
    M.effects(kind,t,14,sparse,reduce,function(key,x,y,z,w,h,d,rx,ry,rz,a)
        assert(assets[key] and not chips[key],key)
        assert(w>0 and h>0 and d>0)
        assert(math.abs(x)+math.abs(y)+math.abs(z)<15)
        assert(a>=0 and a<=1)
        n=n+1
    end)
    return n
end
for _,lite in ipairs({false,true}) do
    for i=0,70 do
        local t=i/100
        local n=count("scatter",t,lite,lite)
        local smoke=count("bloom",t,lite,lite)
        assert(n<=(lite and 12 or 22) and smoke<=(lite and 2 or 7))
        if t>=.53 then assert(n==0 and smoke==0) end
        assert(count("flight",t,lite,lite)==(lite and 3 or 8) and count("hit",t,lite,lite)==0)
        assert(count("flight",t,lite,not lite)==3)
        assert(count("shatter",t,lite,lite)==(t<.29 and (lite and 4 or t<.084 and 10 or 9) or 0))
    end
end
for _,side in ipairs({-1,1}) do
    local function pose(t,lite) return M.motion(t,t,0,reload-t,true,0,0,side,lite,{}) end
    assert(pose(0,false).shut>.96 and not pose(0,false).lit)
    for i=36,math.floor((reload-.69)*100),3 do
        local p=pose(i/100,false)
        assert(p.shut>.96 and p.tilt<.041 and not p.fused)
    end
    assert(pose(reload-.35,false).fused and not pose(reload-.35,false).lit)
    assert(pose(reload-.13,false).lit)
    local full,low=pose(.14,false),pose(.14,true)
    assert(full.rise>.61 and low.rise<full.rise*.36)
    assert(full.travel<-.31 and full.shut>.9 and not full.lit)
    assert(pose(1,false).dim>.43 and pose(1,false).rise==0)
    local ready=pose(reload+.01,false)
    assert(ready.lit and ready.dim==0 and ready.shut==0 and ready.tilt>.39)
end
assert(M.wave(0)==0 and M.wave(1)==0 and M.wave(.12)>.81 and M.wave(.36)<0)
assert(M.impactStrength(54,true)>M.impactStrength(36,false) and M.impactStrength(36,false)>M.impactStrength(17,false))
print("PASS 2 sides, reduced motion, full and sparse effects, no duplicate hit, smoke and flash expire after .53 s")
local braced=M.motion(9,9,.72,0,false,0,0,1,false,{})
local released=M.motion(9,9,1,0,false,0,0,1,false,{})
assert(braced.dip>.2 and braced.rise<0 and braced.curl<-.2 and released.x>braced.x+.21)
local streak
for i=1,10 do
    local before=streak
    streak=M.streak(streak,i*.031,{amount=8})
    assert(streak.count==i and streak.total==i*8 and streak.kick<=.19)
    if before then assert(streak.pitch>=before.pitch and streak.kick>=before.kick) end
end
assert(streak.pitch==1.312 and streak.kick==.19)
assert(M.streak(streak,.53,{amount=8}).count==1)
local blocked=M.streak(streak,.34,{amount=6,blocked=true,face="front"})
assert(blocked.count==1 and blocked.total==6 and blocked.kick<.104)
assert(M.streak(blocked,.36,{amount=8}).total==8)
local plain=M.streak(nil,0,{amount=8})
local bank=M.streak(nil,0,{amount=8,banks=2})
local pin=M.streak(nil,0,{amount=8,pinned=true})
assert(plain.kick==.104 and bank.kick>plain.kick and pin.kick>bank.kick)
local husks,milk=0,0
M.effects("shatter",.05,12,false,false,function(key,x,y,z)
    assert(key~="Aura","flash disabled")
    if key=="Pith" then assert(x<-.6) husks=husks+1 end
    if key=="CoconutMilk" then milk=milk+1 end
end,{dim=true,banks=2})
assert(husks==3 and milk==6)
print("PASS directional entry-side shatter, heavier ricochet and pin, guard and capped chain")
local a,b=M.pin(.014,false)
assert(a>.09 and b>0 and M.pin(.045,false)<0)
for _,t in ipairs({.15,1,20}) do
    a,b=M.pin(t,false)
    assert(a==0 and b==0)
end
assert(M.pin(.014,true)==0)
assert(M.crush.strength==.75*M.impact.strength and M.release.strength<M.crush.strength)
print("PASS windup, damped pin, capped shard combo, independent wall accent")
math.atan2=math.atan2 or math.atan
local F=dofile("src/ImpactFeedback.luau")
for _,kind in ipairs({"Pea","Double","Melon","Husk","Torch","Nut"}) do
    local actor={kind=kind}
    for _,stage in ipairs({0,1,2,3}) do
        local hit={kind=kind}
        F.hit(hit,{fx="Shard",nx=-1,ny=0,banks=math.min(2,stage),pinned=stage==3},0,0)
        local hold=stage==3 and .042 or .034+.003*stage
        assert(hit.press.release==hold and hit.press.power>=.84)
        local direction,bend,rise=F.shellPose(hit,0)
        assert(math.abs(direction-math.pi)<.001 and bend>.06 and rise==0)
        local _,recovery=F.shellPose(hit,.079)
        assert(recovery<0 and not F.shellPose(hit,.17))
    end
    F.hit(actor,{fx="Husk",direct=true,nx=0,ny=1},0,0)
    assert(F.sample(actor,0)>1.4 and F.sample(actor,.049)>1.4)
    local angle,lean,lift=F.shellPose(actor,.08)
    assert(math.abs(angle-math.pi/2)<.001)
    if kind=="Nut" or kind=="Torch" then assert(lift==0 and lean>0)
    else assert(lift>.4 and lean<-.17) end
    F.hit(actor,{fx="Crush",nx=0,ny=1},.09,0)
    F.hit(actor,{fx="Shard",nx=1,ny=0},.09,0)
    assert(actor.press.power==1.19 and actor.press.heading==angle)
    local _,out=F.shellPose(actor,.13)
    local _,back=F.shellPose(actor,.24)
    assert(out<0 and back>0 and not F.shellPose(actor,.33))
end
print("PASS 6 plant reactions, preserved heading, secondary squash and return")
