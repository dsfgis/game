local skin=dofile("src/GardenSkin.luau")
local counts={}
for _,form in ipairs({"Dawn","Night"}) do
    local checked,extra,ice=0,0,0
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
        elseif batch.name==form.."IcePetal" or batch.name==form.."Moonwash" or batch.name==form.."SunVeil" then
            extra=extra+1
            assert(#batch.opacity==#batch.points and #batch.faces<7000)
            local clear,bright,lo,hi=0,0,15,0
            for i,a in ipairs(batch.opacity) do
                assert(a>=0 and a<=15 and a%1==0)
                local v=batch.points[i]
                assert(math.abs(v[5]^2+v[6]^2+v[7]^2-1)<.001)
                if a==0 then clear=clear+1 end
                if a>=9 then bright=bright+1 end
                lo=math.min(lo,a) hi=math.max(hi,a)
            end
            if batch.name==form.."IcePetal" then assert(lo>=6 and hi>=13)
            else assert(clear>#batch.points*.17 and bright>0 and hi>=10 and lo==0) end
            counts[#counts+1]=batch.name.." "..#batch.faces.." triangles, opacity "..lo.."-"..hi

        elseif batch.name==form.."Pinion" or batch.name==form.."LakeSilk" or batch.name==form.."IceSurf" or batch.name==form.."WindTurn" or batch.name==form.."SilkWing" then
            ice=ice+1
            assert(#batch.opacity==#batch.points and #batch.faces<=1800,"new translucent surface budget")
            local lo,hi=15,0
            for j,v in ipairs(batch.points) do
                local a=batch.opacity[j]
                assert(a%1==0 and a>=0 and a<=15)
                lo,hi=math.min(lo,a),math.max(hi,a)
            end
            assert(hi-lo>=5,batch.name.." limited tint")
            if batch.name==form.."Pinion" then assert(hi>=14 and lo>0) end
            if batch.name==form.."LakeSilk" or batch.name==form.."WindTurn" or batch.name==form.."SilkWing" then assert(lo<=1) end
            counts[#counts+1]=batch.name.." "..#batch.faces.." triangles, opacity "..lo.."-"..hi
        else
            assert(not batch.opacity,"opacity escaped into "..batch.name)
        end
    end
    assert(checked==2 and extra==3 and ice==5)
    for _,g in ipairs(skin.build("Frost",true,form=="Night" and 2 or 1)) do
        assert(not g.opacity,"live decoration changed")
    end
end
print("PASS V215 translucent ice, "..table.concat(counts,", "))
