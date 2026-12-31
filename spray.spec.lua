-- The exact unit meshes used by the client. Also feed the offline renderer.
local Shapes=dofile("src/SprayShapes.luau")
for _,name in ipairs({"Pear","Leaf","Flake"}) do
    local points,faces=Shapes.build(name)
    local lines,edges={},{}
    local volume=0
    for _,p in ipairs(points) do
        for _,x in ipairs(p) do assert(math.abs(x)<=.500001) end
        lines[#lines+1]=string.format("%.6f %.6f %.6f 16777215",p[1],p[2],p[3])
    end
    for _,f in ipairs(faces) do
        local a,b,c=points[f[1]],points[f[2]],points[f[3]]
        volume=volume+a[1]*(b[2]*c[3]-b[3]*c[2])+a[2]*(b[3]*c[1]-b[1]*c[3])+a[3]*(b[1]*c[2]-b[2]*c[1])
        for i=1,3 do
            local key=f[i].."/"..f[i%3+1]
            assert(not edges[key])
            edges[key]=true
        end
        lines[#lines+1]=table.concat(f," ")
    end
    for _,f in ipairs(faces) do
        for i=1,3 do assert(edges[f[i%3+1].."/"..f[i]],"open edge") end
    end
    assert(volume>0 and #faces<250,"winding or triangle count")
    if arg[1]=="export" then print(name.." "..table.concat(lines,"|"))
    else print("PASS: "..name..", closed mesh, "..#faces.." faces") end
end
