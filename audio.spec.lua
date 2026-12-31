local audio=dofile("src/CueSamples.lua")
local takes=dofile("src/ElementClips.lua")
local ids={"fire","hit","leaf","nut","clash","brushPea","wallPea","brushDouble","wallDouble","brushNut","wallNut","freeze","burn","blueBurn","peaTick","roll","thunder"}
for _,name in ipairs(ids) do
    local element=name=="freeze" or name=="burn" or name=="blueBurn"
    local data=audio.generate(name,44100)
    local peak,amp,encoded=0,0,{}
    for j,v in ipairs(data) do
        peak=math.max(peak,math.abs(v))
        amp=amp+v*v
        if arg[1] then encoded[j]=string.format("%04x",math.floor(v*(element and 32768 or 32767)+.5)%65536) end
    end
    assert(peak<(element and .95 or .41) and peak>.03 and data[#data]==0,name)
    if name=="fire" or name=="hit" then
        local early,late=0,0
        for i=1,1000 do early=early+data[i]^2 late=late+data[#data-i+1]^2 end
        assert(early>3*late and #data<.15*44100)
    end
    if name=="nut" or name=="clash" then
        local tail=0
        for i=#data-440,#data do tail=tail+data[i]^2 end
        assert(data[1]==0 and tail<amp*.001 and amp/#data>.0008)
        assert(#data==math.floor((name=="nut" and .610 or .610/.9+.019)*44100))
    elseif name=="thunder" then
        assert(#data==43218 and amp/#data>.001 and peak>.24 and data[1]==0)
    elseif name=="roll" then
        assert(#data==39690 and data[1]==0 and amp/#data>.001)
        local middle=0
        for j=16000,31000 do middle=middle+data[j]^2 end
        assert(middle>amp*.045 and middle<amp*.4,"missing or excessive rolling tail")
    end
    if element then
        local original=takes[name=="freeze" and "freeze" or "burn"]
        assert(#data==#original/4 and data[1]==0,"native rate and duration")
        local energy,change=0,0
        for i,v in ipairs(data) do
            local k=i*4
            local raw=tonumber(original:sub(k-3,k),16)
            local ref=(raw>=32768 and raw-65536 or raw)/32768
            if i>1764 then assert(v==ref,"changed recording tail: "..name) end
            energy=energy+ref*ref
            change=change+(v-ref)^2
        end
        assert(change>0 and change<energy*.005,"pea overlay missing or too loud")
    elseif name=="peaTick" then
        assert(#data==1764 and data[1]==0 and peak<.055)
    end
    if name:match("^wall") or name:match("^brush") then
        local front,tail,sum=0,0,0
        for j,v in ipairs(data) do
            if j<2206 then front=front+v*v end
            if j>#data-440 then tail=tail+v*v end
            sum=sum+v
        end
        assert(data[1]==0 and math.abs(sum/#data)<.0005,"wall DC or click: "..name)
        assert(front>amp*(name:find("Nut") and .3 or .84) and tail<amp*.003,"weak onset or long tail: "..name)
        assert(peak>.12 and peak<.23 and math.sqrt(amp/#data)>.014,"wall level: "..name)
    end
    if arg[1] then print(name.." "..table.concat(encoded))
    else print(string.format("PASS %s %.0f ms peak %.3f rms %.3f",name,#data/44.1,peak,math.sqrt(amp/#data))) end
end
for _,rate in ipairs({24000,48000}) do
    for _,id in ipairs(ids) do
        local data=audio.generate(id,rate)
        assert(data[1]==0 and data[#data]==0 and #data==math.floor(rate*audio.seconds[id]+1e-7))
    end
end
