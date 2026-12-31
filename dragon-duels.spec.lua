-- Full moving match regression, both seats and all difficulty levels.
-- Run with Lua 5.4 or a compatible embedded VM.
math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local bot=dofile("src/GardenBot.luau")(C)
local total,breaths,contacts,flights,hits,dots=0,0,0,0,0,0
math.randomseed(781215)
for level=1,5 do
    for _,foe in ipairs(C.catalog) do
        for who=1,2 do
            local team={foe,foe}
            team[who]="Torch"
            local s=C.new(team,{math.random()*6.28,math.random()*6.28})
            local player=s.balls[who]
            local latest,lastBurn,charge,tracked=0,-1,0,0
            for _=1,math.ceil(C.limit*60)+1 do
                bot.act(s,1,level)
                bot.act(s,2,level)
                C.step(s,1/60)
                for _,e in ipairs(s.events) do
                    if e.id>latest then
                        latest=e.id
                        if e.seat==who and e.kind=="bloom" then
                            if e.fx=="Flare" then breaths=breaths+1 end
                            if e.fx=="Wyrm" then
                                assert(charge==100,"early launch")
                                charge,tracked=0,0
                                flights=flights+1
                            end
                        elseif e.seat==3-who and e.kind=="hit" then
                            if e.fx=="Flare" then
                                charge=charge+20
                                contacts=contacts+1
                            elseif e.fx=="Ember" then
                                assert(e.t-lastBurn>=1-1e-7 and e.dot and e.amount==3)
                                lastBurn=e.t
                                dots=dots+1
                            elseif e.fx=="Wyrm" then
                                tracked=tracked+1
                                assert(tracked==1 and e.amount<=110,"extra strike")
                                hits=hits+1
                            end
                        end
                    end
                end
                assert(charge==player.heat and charge<=100,"energy discrepancy")
                if s.result then break end
            end
            assert(s.result,"unfinished match")
            total=total+1
        end
    end
end
assert(total==120 and contacts>0 and contacts<=breaths and hits>0 and hits<=flights)
print("PASS",total,"duels",breaths,"breaths",contacts,"contacts",dots,"ticks",flights,"flights",hits,"dragon hits")
