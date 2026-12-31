-- Short identical-seed openers against all six active opponents.
math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local bot=dofile("src/GardenBot.luau")(C)
local total,casts,attacks,misses,damage,bonus=0,0,0,0,0,0
for n,kind in ipairs(C.order) do
    local count,hits,value,charge=0,0,0,0
    for trial=1,12 do
        math.randomseed(12300+n*100+trial)
        local i=trial%2+1
        local id={"Nut","Nut"}
        id[3-i]=kind
        local s=C.startDuel(id,{(math.random()-.5)*2.5,math.pi+(math.random()-.5)*2.5})
        local a=s.balls[i]
        local at,last,connect=nil,0,0
        local level=2+trial%3
        for k=1,960 do
            bot.act(s,1,level)
            bot.act(s,2,level)
            if a.aegis then at=at or a.aegis.at end
            C.step(s,1/60)
            for _,e in ipairs(s.events) do
                if e.id>last and e.aegis and e.seat==3-i then
                    assert(e.bonus>=0 and e.bonus<=20)
                    hits,value,charge=hits+1,value+e.amount,charge+e.bonus
                    connect=connect+1
                end
            end
            last=s.eventId
            if s.result or (at and s.time>=at+7) then break end
        end
        if at then
            count=count+1
            if connect==0 then misses=misses+1 end
        end
        total=total+1
    end
    casts,attacks,damage,bonus=casts+count,attacks+hits,damage+value,bonus+charge
    print(kind,count,hits,C.points(value),C.points(charge))
end
assert(casts>0 and attacks>0)
print("PASS openers, casts, whiffs, contacts, average damage per cast, average bonus spent",total,casts,misses,attacks,C.points(damage/casts),C.points(bonus/casts))
