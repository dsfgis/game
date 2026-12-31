local shape=dofile("src/PlantShape.luau")
local battle=arg[1]=="battle" or not arg[1]
for _,id in ipairs({"Pea","PeaCap","Double","Nut","Seed","Nut1","Nut2","Nut3","Nut4"}) do
    local total=0
    local stage=tonumber(id:match("^Nut(%d)$"))
    local parts=shape.build(stage and "Nut" or id,stage,arg[1]=="battle" or not arg[1])
    if stage then
        local exposed=0
        for _,p in ipairs(parts.Hull.points) do if p[4]==0xfff0bb then exposed=exposed+1 end end
        assert((exposed>0)==(stage>=2))
        local triangles=#parts.Hull.faces
        if arg[1]=="battle" or not arg[1] then
            assert(triangles>3360 and triangles<4200,"missing crack geometry or oversized court shell")
        else
            assert(triangles>9120)
        end
    end
    if battle and parts.Stalk then
        assert(#parts.Stalk.faces==504 and math.abs(parts.Stalk.points[1][1])<.001)
        assert(math.abs(parts.Stalk.points[#parts.Stalk.points][1])<.001)
        assert(not parts.StemMid and not parts.StemTip,"split stem")
    end
    if id=="Pea" then assert(parts.CrownLeaf and not parts.Cap) end
    if id=="PeaCap" then assert(parts.Cap and #parts.Cap.faces>950 and not parts.CrownLeaf) end
    if not stage and id~="Seed" and id~="Nut" then assert(parts.Pod and parts.Bell and parts.Stalk and (battle and not parts.StemMid and not parts.StemTip or not battle and parts.StemMid and parts.StemTip) and parts.Rosette and parts.LeafLeft and parts.LeafRear and parts.LeafFar) end
    for name,b in pairs(parts) do
        local edges,lines={},{}
        local volume=0
        for i,p in ipairs(b.points) do
            assert(p[4]>=0 and p[4]<=16777215)
            if arg[1] then
                local color=p[4]
                local tint=b.tint
                if tint then
                    local value=0
                    for k,factor in ipairs({65536,256,1}) do
                        value=value+factor*math.floor((math.floor(color/factor)%256)*tint[k]/255+.5)
                    end
                    color=value
                end
                local x,y,z=p[1],p[2],p[3]
                if b.pitch then
                    local c,s=math.cos(b.pitch),math.sin(b.pitch)
                    x,y=b.cx+c*x-s*y,b.cy+s*x+c*y
                end
                if b.yaw then
                    local c,s=math.cos(b.yaw),math.sin(b.yaw)
                    x,z=c*x-s*z,s*x+c*z
                end
                lines[i]=string.format("%.5f %.5f %.5f %d",x,y,z,color)
                if p[5] then lines[i]=lines[i]..string.format(" %.6f %.6f %.6f",p[5],p[6],p[7]) end
            end
        end
        for _,f in ipairs(b.faces) do
            local a,c,d=b.points[f[1]],b.points[f[2]],b.points[f[3]]
            volume=volume+a[1]*(c[2]*d[3]-c[3]*d[2])+a[2]*(c[3]*d[1]-c[1]*d[3])+a[3]*(c[1]*d[2]-c[2]*d[1])
            for i=1,3 do
                local u,v=f[i],f[i%3+1]
                local key=math.min(u,v)*10000+math.max(u,v)
                edges[key]=(edges[key] or 0)+(u<v and 1 or -1)
            end
            if arg[1] then lines[#lines+1]=table.concat(f," ") end
        end
        assert(volume>0,name)
        for _,v in pairs(edges) do assert(v==0,name) end
        total=total+#b.faces
        if arg[1] then print(id.." "..name.." "..table.concat(lines,"|")) end
    end
    assert(total<10000)
    if not arg[1] then print("PASS: "..id.." closed surfaces, outward winding, "..total.." triangles") end
end
if arg[1] then
    for i=2,#arg do if shape.replaces(arg[i]) then print("skip "..arg[i]) end end
end
