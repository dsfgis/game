-- Read the same vertex data used in the picker, practice court and mirror rigs.
local Shape=dofile("src/PlantShape.luau")
local Skin=dofile("src/GardenSkin.luau")
local groups,keys={},{}
local function close(a,b) assert(math.abs(a-b)<1e-6,tostring(a).." vs "..b) end
for _,g in ipairs(Skin.build("Frost",true)) do
    assert(not keys[g.joint] and not groups[g.name],g.name)
    groups[g.name]=g
    keys[g.joint]=true
    assert(#g.faces<=10000 and #g.faces>0,g.name)
    for _,p in ipairs(g.points) do
        close(p[5]^2+p[6]^2+p[7]^2,1)
        for k=1,3 do assert(math.abs(p[k])<5,g.name) end
    end
end
print("PASS unique moving joints, normalized finite surfaces, per-part triangle limits")
local plain=Shape.build("Frost",0,true)
local head=groups.IcePod
assert(math.abs(Shape.frostEquator/Shape.frostRadius-1)<.04)
for i=1,#plain.Pod.points do
    local p=head.points[i]
    local radius=math.sqrt(((p[1]-Shape.frostCenter)^2+p[3]^2)/Shape.frostEquator^2+(p[2]/Shape.frostRadius)^2)
    if p[2]>.235 then close(radius,1) end
    assert(math.abs(radius-1)<.034)
end
local shades={}
for _,p in ipairs(head.points) do shades[p[4]]=true end
local count=0
for _ in pairs(shades) do count=count+1 end
assert(count>500,"head paint")
for _,name in ipairs({"GlacierEyes","GlacierEyeR","IceLids","IceLidR"}) do
    local eye=groups[name]
    local sign=Skin.frostEyeSign[eye.joint]
    for _,p in ipairs(eye.points) do
        local radius=math.sqrt(((p[1]-Shape.frostCenter)^2+p[3]^2)/Shape.frostEquator^2+(p[2]/Shape.frostRadius)^2)
        assert(sign*p[3]>0 and p[2]>.133,name)
        assert(radius>.955 and radius<1.065,name)
    end
    assert(eye.joint and #eye.faces>=100)
end
local function mirrored(l,r)
    local function key(p)
        return string.format("%.5f/%.5f/%.5f/%d",p[1],p[2],math.abs(p[3]),p[4])
    end
    local map={}
    for _,p in ipairs(l.points) do
        local k=key(p)
        map[k]=(map[k] or 0)+1
    end
    for _,p in ipairs(r.points) do
        local k=key(p)
        assert(map[k] and map[k]>0,"unpaired "..r.name.." "..k)
        map[k]=map[k]-1
    end
    for _,v in pairs(map) do assert(v==0) end
end
mirrored(groups.GlacierEyes,groups.GlacierEyeR)
assert(Shape.frostEquator*math.cos(Skin.iceLatitude)*math.sin(Skin.iceLongitude)>.71)
print("PASS mirrored left and right iris, rim and catchlights")
print("PASS both eye seats on pod, facial palette",count,"head faces",#head.faces)
local n=Shape.frostSegments
local last=#plain.Pod.points-n
local swollen=-1
for _,pose in ipairs(Skin.frostCheeks) do
    local copy=groups[pose[2]]
    assert(copy.botanical and #copy.faces==#head.faces and Skin.frostFace[copy.joint])
    local amount=0
    for i=1,#plain.Pod.points do
        local p,q=head.points[i],copy.points[i]
        if p[2]>.49 or i>last then close(p[2],q[2]) close(p[3],q[3]) end
        amount=math.max(amount,math.abs(p[3]-q[3]))
    end
    assert(amount>swollen+.025,amount)
    swollen=amount
end
assert(swollen>.195 and swollen<.28,swollen)
local function span(g,i)
    local h=0
    for j=1,n/2-1 do
        local a,b=g.points[i*n+1+j],g.points[i*n+1+n-j]
        close(a[3],b[3])
        assert(a[2]>=b[2])
        h=math.max(h,a[2]-b[2])
    end
    return h
end
local gap=2
for _,m in ipairs(Skin.frostMouth) do
    local g=groups[m[2]]
    assert(g.botanical and g.joint==m[1] and Skin.frostLip[m[1]])
    -- Every cheek can meet every lip without an internal cap or colour seam.
    for _,cheek in ipairs(Skin.frostCheeks) do
        local pod=groups[cheek[2]]
        for j=1,n do
            local a,b=pod.points[last+j],g.points[j]
            close(a[1],Shape.frostJoin)
            for axis=1,7 do close(a[axis],b[axis]) end
        end
    end
    for i=23*n+1,#plain[m[3]].points do
        local color=g.points[i][4]
        local blue,green,red=color%256,math.floor(color/256)%256,math.floor(color/65536)
        assert(green>=84 and blue>=130 and blue>red+51,"dark throat "..m[2])
    end
    local w=span(g,23)
    if not m[5] then assert(w<gap and w>0) gap=w
    else assert(w>span(groups.IceBell,23)) end
end
assert(gap<.04)
local opening=span(groups.IceBell,23)/span(groups.IceBell,15)
assert(opening>.55 and opening<.65)
local wide=groups.IceClosed.points[8*n+1][3]/groups.IceBell.points[8*n+1][3]
assert(wide>1.10 and wide<1.15)
print("PASS matching positions, normals, pigments in every pose",n,#Skin.frostCheeks,#Skin.frostMouth,wide)
for _,heavy in ipairs({true,false}) do
    local lastC,seen=0,{}
    for j=-96,90 do
        local t=j/240
        local c,p,eye,push,lip,back,settle=Skin.frostStroke(t,heavy)
        for _,v in ipairs({c,p,eye,push,lip,back,settle}) do assert(v>=0 and v<=1) end
        assert(math.abs(c-lastC)<.063)
        lastC=c
        seen[math.floor(c*10+.5)]=true
        if t==0 then assert(c==0 and p<.02 and eye==0 and lip>0 and push>.8) end
        if j==-24 then assert(c>.99 and p>.99 and eye>.99) end
        if j==4 then assert(lip>.8 and push>.95 and back==0) end
        if j==30 then assert(back>.99 and lip<.03 and push==0) end
        if j==55 then assert(settle>.99 and back==0) end
        if j>=79 then assert(c+p+eye+push+lip+back+settle==0) end
    end
    for j=0,10 do assert(seen[j]) end
end
print("PASS standard and heavy stroke timing, recovery and neutral pose")
local leaves=groups.FrostLeaves
local cup=groups.FrostCalyx
assert(cup.joint=="cup" and leaves.joint=="foot" and groups.MintStem.joint=="stem")
local pea=Shape.build("Pea",0,true)
local function checkPea(part,name)
    local src=pea[name]
    assert(part.court and part.botanical)
    assert(part.yaw==src.yaw and #part.faces==#src.faces and #part.points==#src.points,name)
    for i=1,3 do assert((part.tint or {})[i]==(src.tint or {})[i]) end
    for i,p in ipairs(part.points) do
        for j=1,3 do close(p[j],src.points[i][j]*1.04) end
        assert(p[4]==src.points[i][4],"wrong pigment "..name)
    end
    for i,f in ipairs(part.faces) do
        for j=1,3 do assert(f[j]==src.faces[i][j],name) end
    end
end
local expected={Rosette=true,LeafLeft=true,LeafRear=true,LeafFar=true}
assert(#Skin.frostLeaves==4)
for _,spec in ipairs(Skin.frostLeaves) do
    local leaf=groups[spec[2]]
    assert(leaf.joint==spec[1] and expected[spec[5]])
    expected[spec[5]]=nil
    checkPea(leaf,spec[5])
end
assert(not next(expected))
checkPea(groups.MintStem,"Stalk")
print("PASS identical Pea blade and stem geometry, registration, pigments and rear tint")
local optics=Skin.frostFX()
assert(#optics==8)
assert(#Skin.frostCut==8)
for j,cut in ipairs(Skin.frostCut) do
    local opposite=Skin.frostCut[(j+3)%8+1]
    local next=Skin.frostCut[j%8+1]
    local theta=cut[10]
    close(cut[2],.466*math.cos(theta))
    close(cut[3],.466*math.sin(theta))
    close(cut[5]+opposite[5],0)
    close(cut[6]+opposite[6],0)
    close(math.cos(next[10]-theta),math.sqrt(.5))
    close(math.sin(next[10]-theta),math.sqrt(.5))
    local r=math.sqrt(cut[5]^2+cut[6]^2)
    assert(cut[4]<cut[1] and r>1.3 and r<1.6)
    close(cut[5]/r,math.cos(theta))
    close(cut[6]/r,math.sin(theta))
    local found=false
    for _,p in ipairs(groups["IcePrism"..j].points) do
        if math.abs(p[1]-cut[4])+math.abs(p[2]-cut[5])+math.abs(p[3]-cut[6])<.001 then found=true end
    end
    assert(found)
end
for _,g in ipairs(optics) do
    assert(#g.points>0 and #g.faces>=20 and g.freeze)
    for _,p in ipairs(g.points) do
        close(p[5]^2+p[6]^2+p[7]^2,1)
        if g.name=="RimeArc" then
            local r=math.sqrt(p[2]^2+p[3]^2)
            assert(r>.723 and r<1.011 and p[1]>-.33 and p[1]<.179)
        elseif g.name=="FrostWave" then
            local r=math.sqrt(p[1]^2+p[3]^2)
            assert(r>.39 and r<.52 and p[2]>=0 and p[2]<.62)
        elseif g.name=="FrostWake" then
            assert(p[1]>=-.501 and p[1]<=.501 and p[2]^2+p[3]^2<.32)
        else
            assert(p[1]*p[5]+p[2]*p[6]+p[3]*p[7]>0,g.name)
        end
    end
end
print("PASS eight radial ice sectors and eight reusable optical meshes")
