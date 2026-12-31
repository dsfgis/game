local skin=dofile("src/GardenSkin.luau")
local fresh=skin.frostFX(true)
local count={}
assert(#fresh==3 and #skin.frostFX()==8)
for _,batch in ipairs(fresh) do
    local key=batch.name
    assert(not count[key] and batch.freeze and #batch.faces>60 and #batch.faces<800)
    count[key]=#batch.faces
    local nose,tail,radius=-1,1,0
    local colors={}
    for _,p in ipairs(batch.points) do
        nose=math.max(nose,p[1])
        tail=math.min(tail,p[1])
        radius=math.max(radius,math.sqrt(p[2]^2+p[3]^2))
        assert(math.abs(p[5]^2+p[6]^2+p[7]^2-1)<1e-6,key)
        colors[p[4]]=true
    end
    local diversity=0
    for _ in pairs(colors) do diversity=diversity+1 end
    assert(diversity>=20 and math.abs(nose-.5)<1e-6 and math.abs(tail+.5)<1e-6,key)
    if key=="RimeDart" then assert(radius>=.49 and radius<=.51) end
    if key=="CrownLance" then assert(radius>.7 and radius<.73) end
    for _,tri in ipairs(batch.faces) do
        assert(#tri==3 and batch.points[tri[1]] and batch.points[tri[2]] and batch.points[tri[3]])
    end
end
assert(count.CrownLance>count.RimeDart and count.PolarJet)
print("PASS V171 faceted dart, fluted lance and tapered wake, frozen meshes and normals")
