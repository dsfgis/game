-- All currency, picks, carry HP and settlement are server owned.
return function(C)
local L={}
local P=C.plants
local min,max=math.min,math.max
local function copy(a)
    local out={}
    for i,v in ipairs(a) do out[i]=v end
    return out
end
local function mix(a)
    for j=#a,2,-1 do local i=math.random(j) a[i],a[j]=a[j],a[i] end
    return a
end
local function has(a,x)
    for _,v in ipairs(a) do if v==x then return true end end
    return false
end
L.teamSize=2
L.draftSize=2
L.basic="Pea"
L.presets={
    {"Pea","Melon"},{"Double","Husk"},{"Nut","Torch"},{"Double","Melon"},{"Torch","Husk"},{"Frost","Pea"}
}
local function validPicks(a,limit)
    if type(a)~="table" or #a>limit then return false end
    local used={}
    for key in pairs(a) do
        if type(key)~="number" or key%1~=0 or key<1 or key>#a then return false end
    end
    for j=1,#a do
        local id=a[j]
        if not C.isPlayable(id) or used[id] then return false end
        used[id]=true
    end
    return true
end
function L.fill(locked)
    if locked==nil then locked={} end
    if not validPicks(locked,L.teamSize) then return end
    local list=copy(locked)
    if #list==L.teamSize then return list end
    for _,id in ipairs(mix(copy(C.order))) do
        if not has(list,id) then list[#list+1]=id end
        if #list==L.teamSize then return list end
    end
end
function L.valid(a)
    return validPicks(a,L.teamSize) and #a==L.teamSize
end
local function player()
    return {sun=350,life=3,wins=0,losses=0,rounds=0,spent=0,damage=0,best=0,streak=0,longest=0,usage={}}
end
function L.new()
    return {sides={player(),player()},round=1,game=1,total=0,stage="team",locked={},offers={},start={}}
end
function L.draft(m)
    m.locked,m.orders,m.start,m.offers={},{},{},{}
    m.stage="shop"
    local pick=m.game%2==1
    for i,b in ipairs(m.sides) do
        local t={}
        if pick and not b.fixed then
            for _,id in ipairs(C.order) do if not has(b.pool,id) then t[#t+1]=id end end
            mix(t)
            if m.game~=5 then while #t>5 do table.remove(t) end end
        end
        m.offers[i]=t
        m.locked[i]=#t==0
        if #t>0 then m.stage="draft" end
    end
    if m.stage=="shop" then m.locked={} end
end
function L.team(m,i,team,fixed)
    if m.stage~="team" or m.locked[i] or not L.valid(team) then return false end
    local p=m.sides[i]
    p.pool,p.fixed,p.roster=copy(team),fixed,copy(team)
    m.locked[i]=true
    if m.locked[1] and m.locked[2] then
        -- Keep an affordable public option even when both starters are expensive.
        local high,unused={},{}
        for _,k in ipairs(C.order) do
            if P[k].price>=200 then
                high[#high+1]=k
                if not has(m.sides[1].pool,k) and not has(m.sides[2].pool,k) then
                    unused[#unused+1]=k
                end
            end
        end
        local candidates=#unused>0 and unused or high
        m.public={L.basic,candidates[math.random(#candidates)]}
        for _,b in ipairs(m.sides) do
            for _,k in ipairs(m.public) do
                if not has(b.pool,k) then b.pool[#b.pool+1]=k end
            end
        end
        L.draft(m)
    end
    return true
end
function L.pick(m,i,ids)
    if m.stage~="draft" or m.locked[i] or type(ids)~="table" then return false end
    local n=min(L.draftSize,#m.offers[i])
    if #ids~=n or not validPicks(ids,n) then return false end
    for j=1,n do if not has(m.offers[i],ids[j]) then return false end end
    local pool=m.sides[i].pool
    for j=1,n do pool[#pool+1]=ids[j] end
    m.locked[i]=true
    if m.locked[1] and m.locked[2] then m.stage,m.locked="shop",{} end
    return true
end
function L.buy(m,i,id,keep)
    if m.stage~="shop" or m.locked[i] or not C.isPlayable(id) then return false end
    local p=m.sides[i]
    if keep then
        if not p.carry or p.carry.id~=id then return false end
    elseif not has(p.pool,id) or p.sun<P[id].price then return false end
    m.orders[i]={id=id,price=keep and 0 or P[id].price,hp=keep and p.carry.hp or P[id].life}
    m.locked[i]=true
    if m.locked[1] and m.locked[2] then
        m.stage="battle"
        for seat,b in ipairs(m.sides) do
            local order=m.orders[seat]
            b.sun,b.spent=b.sun-order.price,b.spent+order.price
            b.usage[order.id]=(b.usage[order.id] or 0)+1
            if not b.favorite or b.usage[order.id]>b.usage[b.favorite] then b.favorite=order.id end
            m.start[seat]=order.hp
        end
    end
    return true
end
function L.canPlay(p)
    if p.carry or p.life>0 then return true end
    for _,id in ipairs(p.pool) do if p.sun>=P[id].price then return true end end
    return false
end
function L.settle(m,s)
    if m.stage~="battle" or not s.result or s.paid then return false end
    s.paid=true
    m.stage,m.total="result",m.total+1
    local w=s.result
    local tie=type(w)~="number"
    m.tie,m.won=tie,nil
    if not tie then
        local a,b=m.sides[w],m.sides[3-w]
        a.wins,b.losses=a.wins+1,b.losses+1
        a.streak,b.streak=a.streak+1,0
        a.longest=max(a.longest,a.streak)
        if a.wins==3 then
            a.rounds=a.rounds+1
            b.life=max(0,b.life-1)
            if b.life==0 then b.dried=true end
            m.won=w
        end
    end
    for i,b in ipairs(m.sides) do
        local u=s.balls[i]
        b.damage=b.damage+(u.dealt or 0)
        b.best=max(b.best,u.maxHit or 0)
        b.base,b.aid,b.bonus,b.income,b.over=0,0,0,0,0
        if not tie then
            b.carry=nil
            if i==w and u.hp>0 then
                -- Preserve the exact fraction in catalog units. Only round
                -- when displaying or starting the next battle.
                local life=P[u.kind].life
                local remaining=u.hp/(u.maxHP or life)
                b.carry={id=u.kind,hp=life*max(.5,min(1,remaining))}
            end
            if b.life>0 then
                b.base,b.aid,b.bonus=75,i~=w and 25 or 0,(i~=w and b.losses==2) and 50 or 0
                local sum=b.base+b.aid+b.bonus
                b.income=min(450-b.sun,sum)
                b.over=sum-b.income
                b.sun=b.sun+b.income
            end
        end
    end
    if not tie and not L.canPlay(m.sides[3-w]) then m.champion=w end
    return true
end
function L.advance(m)
    if m.stage~="result" or m.champion then return false end
    if m.tie then
        m.stage="battle" -- replay the exact paid deployment
    else
        if m.won then
            m.round,m.game=m.round+1,1
            m.sides[1].wins,m.sides[2].wins=0,0
        else m.game=m.game+1 end
        L.draft(m)
    end
    m.tie,m.won=nil,nil
    return true
end
function L.view(m,i)
    local v={round=m.round,game=m.game,total=m.total,won=m.won,champion=m.champion,
        stage=m.stage,public=m.public,tie=m.tie,sides={}}
    for seat,b in ipairs(m.sides) do
        local out={life=b.life,sun=b.sun,wins=b.wins,rounds=b.rounds,carry=b.carry}
        if m.stage=="result" then
            for _,key in ipairs({"spent","best","damage","longest","favorite","dried","income","base","aid","bonus","over"}) do
                out[key]=b[key]
            end
        end
        v.sides[seat]=out
    end
    if m.stage=="draft" then v.offers=m.offers[i] end
    if m.stage=="draft" or m.stage=="shop" then v.pool=m.sides[i].pool end
    return v
end
function L.auto(m,i,level)
    if m.locked[i] then return end
    local b=m.sides[i]
    if m.stage=="team" then return L.team(m,i,L.fill()) end
    if m.stage=="draft" then
        local list=copy(m.offers[i])
        table.sort(list,function(a,d) return P[a].price>P[d].price end)
        return L.pick(m,i,{list[1],list[2]})
    end
    if m.stage~="shop" then return end
    if b.carry and (b.sun<100 or b.carry.hp>=P[b.carry.id].life*.59 or level<4 or b.life==0) then
        return L.buy(m,i,b.carry.id,true)
    end
    local choice,best=nil,-1e5
    for _,id in ipairs(b.pool) do
        local price=P[id].price
        if price<=b.sun and (not b.fixed or has(b.roster,id)) then
            local score=price+math.random()*max(20,140-level*19)
            if level>=3 and b.life==0 and b.sun-price<50 and price>100 then score=score-95 end
            if b.fixed or has(b.roster,id) then score=score+40 end
            if score>best then choice,best=id,score end
        end
    end
    if not choice and b.carry then return L.buy(m,i,b.carry.id,true) end
    return L.buy(m,i,choice or L.basic,false)
end
return L
end
