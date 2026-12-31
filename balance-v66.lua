-- Compare individual changes against the same V65 engine and deterministic inputs.
math.atan2=math.atan2 or math.atan
local V66=dofile("src/Combat.luau")
local original=V66.plants.Double.interval
local seed
math.random=function(a,b)
    seed=(seed*16807.0)%2147483647
    local r=seed/2147483647
    if not a then return r end
    if not b then b,a=a,1 end
    return a+math.floor(r*(b-a+1))
end
for _,name in ipairs({"V65","movement","projectiles","intervals","double-1.00","double-1.05","double-1.10","V66"}) do
    V66.plants.Double.interval=original
    local C=baseline()
    if name=="movement" then C.speed,C.meleeSpeed=V66.speed,V66.meleeSpeed
    elseif name=="projectiles" then C.shotSpeed=V66.shotSpeed
    elseif name=="intervals" then
        C.plants.Double.interval=V66.plants.Double.interval
        C.plants.Melon.interval=V66.plants.Melon.interval
    elseif name=="V66" then C=V66
    elseif name:sub(1,7)=="double-" then C=V66 C.plants.Double.interval=assert(tonumber(name:sub(8)))
    else assert(name=="V65" and C~=V66 and C.speed==56.25 and C.shotSpeed==180) end
    assert(C.plants.Double.interval and C.plants.Double.interval>0)
    for _,kind in ipairs(name:sub(1,7)=="double-" and {"Double"} or {"Pea","Double","Melon","Nut"}) do
        local damage,taken,shots,hits,turns,secs=0,0,0,0,0,0
        for run=1,16 do
            seed=899+run*5709
            local s=C.new({kind,"Pea"},{((run-1)%8-3.5)*.17,math.pi-.23})
            local a,b=s.balls[1],s.balls[2]
            for tick=1,720 do
                if tick%6==1 then
                    for i,u in ipairs(s.balls) do
                        local v=s.balls[3-i]
                        local x,y=v.x-u.x,v.y-u.y
                        local lead=i==2 and math.min(.7,math.sqrt(x*x+y*y)/C.shotSpeed) or 0
                        u.aim=math.atan2(y+lead*v.vy,x+lead*v.vx)
                        if u.kind=="Nut" and tick%90>45 then u.aim=u.aim+math.pi end
                    end
                end
                if tick%120==45 then
                    if kind=="Nut" then C.bowl(s,1,"auto")
                    elseif C.turn(s,1,"reverse") then turns=turns+1 end
                end
                C.step(s,1/60)
                for _,e in ipairs(s.events) do
                    if e.seat==1 and (e.kind=="fire" or e.kind=="toss" or e.kind=="bowl") then shots=shots+1 end
                    if e.seat==2 and (e.kind=="hit" or e.kind=="shell") then hits=hits+1 end
                end
                s.events={}
                if s.result then break end
            end
            damage,taken=damage+300-b.hp,taken+C.plants[kind].life-a.hp
            secs=secs+s.time
        end
        assert(shots>0 and secs>0, "missing actions for "..kind.." in "..name)
        print(string.format("%-12s %-7s dealt %.2f/s received %.2f/s  attacks %d hits %d turns %d",name,kind,damage/secs,taken/secs,shots,hits,turns))
    end
end
print("PASS 368 scripted openings (max 12s), same headings and initial seeds. Not player win rates.")
