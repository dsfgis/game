for _,module in ipairs({"RainShapes","MelonStorm","MelonRig","Melon","CourtAudio","CourtView"}) do
    assert(loadfile("src/"..module..".luau"))
end
local T=dofile("src/RainShapes.luau")
local count=0
for _,name in ipairs(T.names) do
    local m=T.build(name)
    local edges={}
    local function edge(x,y)
        local key=math.min(x,y)*10000+math.max(x,y)
        local e=edges[key] or {0,0}
        e[1],e[2]=e[1]+1,e[2]+(x<y and 1 or -1)
        edges[key]=e
    end
    local volume=0
    for i,p in ipairs(m.points) do
        for j=1,3 do assert(p[j] and math.abs(p[j])<3) end
        assert(p[4]>=0 and p[4]<=0xffffff)
    end
    for _,face in ipairs(m.faces) do
        local i,j,k=table.unpack(face)
        local a,b,c=m.points[i],m.points[j],m.points[k]
        local x,y,z=b[1]-a[1],b[2]-a[2],b[3]-a[3]
        local u,v,w=c[1]-a[1],c[2]-a[2],c[3]-a[3]
        local xx,yy,zz=y*w-z*v,z*u-x*w,x*v-y*u
        assert(xx*xx+yy*yy+zz*zz>1e-18,name.." degenerate face")
        volume=volume+(a[1]*xx+a[2]*yy+a[3]*zz)/6
        edge(i,j) edge(j,k) edge(k,i)
    end
    assert(volume>0,name.." winding "..volume)
    for _,e in pairs(edges) do assert(e[1]==2 and e[2]==0,name.." open edge") end
    assert(#m.faces<1200)
    count=count+#m.faces
    print("PASS",name,#m.faces,"triangles, outward and closed")
end
assert(#T.names==10 and count<5000)
local R=dofile("src/Combat.luau")
local wave=R.melon.rain
assert(#wave==4 and wave[4].first+wave[4].air==237)
print("PASS",count,"triangles across ten reusable surfaces, 3.95 s final hit")
