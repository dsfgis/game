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
        close(p[1],c*v[1]-s*v[3])
        close(p[2],v[2])
        close(p[3],s*v[1]+c*v[3])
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
print("PASS original Pea stalk and four authored leaf poses",count,leaves)
local head=groups.IcePod
local r=1.11
for _,v in ipairs(head.points) do close(math.sqrt((v[1]+.14)^2+v[2]^2+v[3]^2),r) end
assert(#head.points>3000)
print("PASS spherical resting head, 2.22 diameter on all axes",#head.points)
for _,label in ipairs({"IceBreath","IceCheeks"}) do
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
