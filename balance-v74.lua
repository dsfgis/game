math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local AI=dofile("src/GardenBot.luau")(C)
local n=sampleCount or 1
local lines={}
for i,a in ipairs(C.order) do
    if not row or i==row then
        for j,b in ipairs(C.order) do
            local wins,draw,timeout,time=0,0,0,0
            math.randomseed(74000+i*30+j)
            for m=1,n do
                local s=C.new({a,b},{math.random()-.5,math.pi+math.random()-.5})
                for step=1,5402 do
                    AI.act(s,1,3)
                    AI.act(s,2,3)
                    C.step(s,1/60)
                    if s.result then break end
                end
                assert(s.result and s.time>0)
                if s.result==1 then wins=wins+1 elseif s.result~=2 then draw=draw+1 end
                if s.timeout then timeout=timeout+1 end
                time=time+s.time
            end
            lines[#lines+1]=string.format("%s,%s,%d,%d,%d,%d,%.2f",a,b,n,wins,draw,timeout,time/n)
        end
    end
end
return table.concat(lines,"\n")
