-- Consume the event log after each step. No additional random draws.
local function add(r,k,n) r[k]=(r[k] or 0)+(n or 1) end
local function pack(r)
    local out={}
    for key,v in pairs(r) do
        out[#out+1]='"'..key..'":'..string.format("%.7f",v)
    end
    return "{"..table.concat(out,",").."}"
end
local function inspect(s,R,prev,hp,last)
    local n=#s.events
    for j=n-(s.eventId-prev)+1,n do
        local e=s.events[j]
        local kind,i=e.kind,e.seat
        local r=R[i]
        if kind=="fire" then
            add(r,e.burst and "cast_Burst" or "cast_Pea")
        elseif kind=="bloom" then add(r,"cast_"..e.fx)
        elseif kind=="toss" then add(r,"cast_"..e.fruit)
        elseif kind=="splat" then add(r,"land_"..e.fruit)
        elseif kind=="turn" or kind=="bowl" then add(r,kind)
        elseif kind=="hit" or kind=="shell" then
            local own=R[3-i]
            local source=e.fx or e.fruit or (kind=="shell" and "Nut") or (e.burst and "Burst" or "Pea")
            local actual=math.min(e.amount,hp[i])
            if e.lethal then last[i]=source end
            hp[i]=math.max(0,C.roundHP(hp[i]-actual))
            add(own,"damage",actual)
            add(own,"dmg_"..source,actual)
            add(own,"hit_"..source)
            if e.fx=="Shard" and e.pinned then add(own,"wallChip",actual) end
            if e.direct then add(own,"direct_"..source) end
            if e.boosted then add(own,"doubleBonus") end
            if e.guard then
                add(r,"defended")
                add(r,"fullGuard",e.guard==25 and 1 or 0)
                add(r,"saved",e.amount*e.guard/(100-e.guard))
                if e.orbGain then add(r,"newOrb") end
            end
            if kind=="shell" then
                add(own,"rawShell",C.nut.orbDamage[e.element] or C.plants.Nut.damage)
                if e.bowling then add(own,"hitRoll") end
            end
        end
    end
end
function run(level,a,b,base,n)
    local rows,R={},{{},{}}
    for z=1,n do
        math.randomseed(base+z)
        local s=C.startDuel({a,b},{math.random()*math.pi*2-math.pi,math.pi-.23},{C.plants[a].life,C.plants[b].life})
        local x,y=s.balls[1],s.balls[2]
        local hp,last={x.hp,y.hp},{}
        if adjust then adjust(s,base+z) end
        hp[1],hp[2]=x.hp,y.hp
        local close=0
        for k=1,C.limit*60+2 do
            local prev=s.eventId
            bot.act(s,1,level)
            bot.act(s,2,level)
            if (x.x-y.x)^2+(x.y-y.y)^2<=96^2 then close=close+1 end
            C.step(s,1/60)
            if s.eventId>prev then inspect(s,R,prev,hp,last) end
            if s.result then break end
        end
        assert(s.result and x.hp==hp[1] and y.hp==hp[2])
        for i=1,2 do
            local r=R[i]
            add(r,"n")
            add(r,"time",s.time)
            add(r,"within96",close/60)
            if s.timeout then add(r,"timeouts") end
            if s.result==i then
                add(r,"wins")
                add(r,"winnerHP",hp[i])
                add(r,"low",hp[i]<s.balls[i].maxHP/2 and 1 or 0)
            elseif s.result=="simultaneous" or s.result=="draw" then
                add(r,"ties")
                if last[i] and last[3-i] then add(r,"tie_"..last[i].."_"..last[3-i]) end
            end
        end
        rows[z]=string.format("%s,%d,%.4f,%.1f,%.1f",tostring(s.result),s.timeout and 1 or 0,s.time,x.hp,y.hp)
    end
    return table.concat(rows,"\n").."|"..pack(R[1]).."|"..pack(R[2])
end
