-- Validate the geometry in the same units as the camera and the combat rig.
local Shape=dofile("src/PlantShape.luau")
local Skin=dofile("src/GardenSkin.luau")
local pea=Shape.build("Pea",0,true)
local groups={}
for _,m in ipairs(Skin.build("Frost",true)) do groups[m.name]=m end
local function close(x,y) assert(math.abs(x-y)<1e-6,tostring(x).." vs "..y) end
local function match(piece,copy,index)
    local c,s=math.cos(copy.yaw or 0),math.sin(copy.yaw or 0)
    for j,v in ipairs(copy.points) do
        local p=piece.points[j+index]
        local stalk=copy==pea.Stalk
        local k=stalk and .81 or .773
        close(p[1],(c*v[1]-s*v[3])*k)
        close(p[2],stalk and .19+(v[2]-.19)*1.361 or .72*v[2])
        close(p[3],(s*v[1]+c*v[3])*k)
    end
    return index+#copy.points
end
local count=match(groups.MintStem,pea.Stalk,0)
assert(count==#groups.MintStem.points)
local leaves=0
for _,key in ipairs({"Rosette","LeafLeft","LeafRear","LeafFar"}) do
    leaves=match(groups.FrostLeaves,pea[key],leaves)
end
assert(leaves==#groups.FrostLeaves.points)
print("PASS scaled Pea stalk and four authored leaf poses",count,leaves)
local head=groups.IcePod
local r=1.18
for _,v in ipairs(head.points) do close(math.sqrt((v[1]+.14)^2+v[2]^2+v[3]^2),r) end
assert(#head.points>3000)
print("PASS spherical resting head, 2.36 diameter on all axes",#head.points)
for _,label in ipairs({"IceBreath","IceFull","IceCheeks"}) do
    local copy=groups[label]
    assert(#copy.points==#head.points)
    local swell=0
    for i,v in ipairs(head.points) do
        local p=copy.points[i]
        close(p[1],v[1])
        if v[2]>.5 or v[1]>.81 then close(p[2],v[2]) close(p[3],v[3]) end
        swell=math.max(swell,math.abs(v[3]-p[3]))
    end
    assert(swell>.05)
end
print("PASS cheek inflation preserves crown and mouth seat")
local gap=2
local face=Shape.build("Frost",0,true)
for k,m in ipairs(Skin.frostMouth) do
    local piece=groups[m[2]]
    assert(piece.joint==m[1] and #piece.faces==2400 and Skin.frostLip[m[1]])
    local a,b=100,-100
    for i,v in ipairs(piece.points) do
        if i<=193 then
            local p=groups.IceBell.points[i]
            close(v[1],p[1]) close(v[2],p[2]) close(v[3],p[3])
        elseif i>=915 and i<=961 then
            a,b=math.min(a,v[2]),math.max(b,v[2])
        end
    end
    if k<8 then assert(b-a<gap and b>a) gap=b-a else assert(b-a>1.12) end
end
assert(gap<.032)
print("PASS seven progressively closing apertures, open burst, fixed lip base")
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
