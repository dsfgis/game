local skin=dofile("src/GardenSkin.luau")
local counts={}
for _,form in ipairs({"Dawn","Night"}) do
    local checked=0
    for _,batch in ipairs(skin.winterFX(form=="Night")) do
        local isVeil=batch.name==form.."Cygnus" or batch.name==form.."FlightWing"
        if isVeil then
            checked=checked+1
            assert(#batch.opacity==#batch.points and #batch.faces<2400,"ice surface budget")
            local steps={}
            local count,sum,clear=0,0,0
            for i,v in ipairs(batch.points) do
                local a=batch.opacity[i]
                assert(a>=0 and a<=15 and a%1==0)
                if not steps[a] then count=count+1 steps[a]=true end
                if a<3 then clear=clear+1 end
                sum=sum+a
                assert(math.abs(v[5]^2+v[6]^2+v[7]^2-1)<.001)
            end
            local mean=sum/(#batch.points*15)
            assert(count>=12 and mean>.23 and mean<.69 and clear>#batch.points*.08,"missing soft edge")
            counts[#counts+1]=batch.name.." "..#batch.faces.." triangles, "..count.." opacity steps"
        else
            assert(not batch.opacity,"opacity escaped into "..batch.name)
        end
    end
    assert(checked==2)
    for _,g in ipairs(skin.build("Frost",true,form=="Night" and 2 or 1)) do
        assert(not g.opacity,"live decoration changed")
    end
end
print("PASS V182 translucent ice, "..table.concat(counts,", "))
