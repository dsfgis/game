local s=dofile("src/GardenSkin.luau")
for i=1,2 do
    local found={}
    for _,g in ipairs(s.winterFX(i==2)) do
        found[g.name]=g
        assert(#g.faces>8 and #g.faces<10000 and #g.points<60000)
        for _,p in ipairs(g.points) do
            assert(p[4]>=0 and p[4]<=0xffffff)
            assert(math.abs(p[5]^2+p[6]^2+p[7]^2-1)<.00001)
        end
    end
    local facet=found[i==1 and "DawnFacet" or "NightFacet"]
    assert(#facet.faces==(i==1 and 64 or 48))
    local lo,hi=0,0
    for _,v in ipairs(facet.points) do
        lo,hi=math.min(lo,v[1]),math.max(hi,v[1])
        local normal=v[1]*v[5]+v[2]*v[6]+v[3]*v[7]
        assert(normal>0, "inverted cut")
    end
    assert(hi-lo==1)
end
print("PASS V176 cut faces, closed front/back, variant facets and vertex normals")
