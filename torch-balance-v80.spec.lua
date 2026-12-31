-- Paired local matches using only the active roster and difficulty 3.
-- Each version gets the same starting angles and seed in each seat.
math.atan2=math.atan2 or math.atan
for _,version in ipairs({79,80}) do
    local C=dofile("src/Combat.luau")
    local bot=dofile("src/GardenBot.luau")(C)
    local plant=C.plants.Torch
    if version==79 then
        C.dragon.reach,plant.damage,plant.speed=72,10,53
    else
        assert(C.dragon.reach==96 and plant.damage==13 and plant.speed==56)
    end
    local total,won,draw,first,contacts=0,0,0,0,0
    for idx,foe in ipairs(C.order) do
        if foe~="Torch" then
            local w,d=0,0
            for seat=1,2 do
                for n=1,10 do
                    math.randomseed(801215+idx*100+n)
                    local pair={foe,foe}
                    pair[seat]="Torch"
                    local s=C.new(pair,{math.random()*math.pi*2,math.random()*math.pi*2})
                    local hit=false
                    for frame=1,C.limit*60+1 do
                        bot.act(s,1,3)
                        bot.act(s,2,3)
                        C.step(s,1/60)
                        if not hit and s.balls[seat].heat>0 then
                            hit=true
                            contacts=contacts+1
                            first=first+s.time
                        end
                        if s.result then break end
                    end
                    assert(s.result)
                    if s.result==seat then w=w+1 elseif s.result~=3-seat then d=d+1 end
                    total=total+1
                end
            end
            won,draw=won+w,draw+d
            print(string.format("V%d vs %s  W%d D%d L%d",version,foe,w,d,20-w-d))
        end
    end
    assert(total==100 and contacts>0)
    print(string.format("PASS V%d matches=%d wins=%d draws=%d first_contact=%.2fs in %d matches",version,total,won,draw,first/contacts,contacts))
end
