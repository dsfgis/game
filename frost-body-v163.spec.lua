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
    close(((p[1]-Shape.frostCenter)^2+p[3]^2)/Shape.frostEquator^2+(p[2]/Shape.frostRadius)^2,1)
end
local swollen=0
for _,name in ipairs({"IceBreath","IceFull","IceCheeks"}) do
    local copy=groups[name]
    local amount=0
    for i=1,#plain.Pod.points do
        local p,q=head.points[i],copy.points[i]
        if p[2]>.46 or p[1]>.8 then close(p[2],q[2]) close(p[3],q[3]) end
        amount=math.max(amount,math.abs(p[3]-q[3]))
    end
    assert(amount>swollen+.042)
    swollen=amount
end
assert(swollen>.29)
print("PASS rounded pod and three cheek poses with fixed eye and muzzle seats")
local gap=2
local function span(m,j)
    -- Opposite sides at equal lateral position measure the aperture
    -- without counting the upward curl of the seam as open space.
    local first=2+(j-1)*52
    local opening=0
    for i=1,25 do
        local upper,lower=m.points[first+i],m.points[first+52-i]
        close(upper[3],lower[3])
        assert(upper[2]>=lower[2])
        opening=math.max(opening,upper[2]-lower[2])
    end
    return opening
end
for k,m in ipairs(Skin.frostMouth) do
    local g=groups[m[2]]
    local batch=plain[m[3]]
    assert(g.joint==m[1] and Skin.frostLip[m[1]])
    for i,p in ipairs(batch.points) do
        local q=g.points[i]
        close(q[1],p[1]) close(q[2],p[2]-2.369) close(q[3],p[3])
        if i<=261 then
            local v=groups.IceBell.points[i]
            close(q[1],v[1]) close(q[2],v[2]) close(q[3],v[3])
        end
        if i>=2+20*52 then
            local color=p[4]
            local b,green,red=color%256,math.floor(color/256)%256,math.floor(color/65536)
            assert(green>=84 and b>=136 and b>red+51,"dark throat "..m[2])
        end
    end
    local w=span(g,23)
    if k<8 then assert(w<gap and w>0) gap=w
    else assert(w>span(groups.IceBell,23)) end
end
assert(gap<.04)
local opening=span(groups.IceBell,23)/span(groups.IceBell,15)
assert(opening>.55 and opening<.62)
print("PASS blue inner wall and bowl across 8 poses, opening ratio",opening)
local leaves=groups.FrostLeaves
local cup=groups.FrostCalyx
assert(cup.joint=="cup" and leaves.joint=="foot" and groups.MintStem.joint=="stem")
local minY,front,rear=9,0,0
for _,p in ipairs(leaves.points) do
    minY=math.min(minY,p[2])
    if p[3]>.82 then front=front+1 elseif p[3]<-.74 then rear=rear+1 end
end
assert(front>0 and rear>0 and minY>-.04 and minY<.07,minY)
assert(#leaves.faces==4*16*26*2*2)
print("PASS four custom leaves, green stem and independent blue calyx")
local optics=Skin.frostFX()
assert(#optics==5)
for j,cut in ipairs(Skin.frostCut) do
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
        assert(p[1]*p[5]+p[2]*p[6]+p[3]*p[7]>0,g.name)
    end
end
print("PASS five tracked tips and five reusable optical meshes")
