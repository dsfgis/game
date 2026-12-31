-- V79 live catalog, server-side selection and the existing three draft windows.
math.randomseed(791215)
local C=dofile("src/Combat.luau")
local L=dofile("src/SunLeague.luau")(C)
local active={Pea=75,Double=150,Nut=150,Torch=225,Melon=200,Husk=250,Frost=150,FirePea=200}
local resting={"Puff","Leaf","Loop","Corn","Boxer"}
local function checkList(t)
    local seen={}
    for _,id in ipairs(t) do
        assert(active[id] and C.isPlayable(id) and not seen[id],tostring(id))
        seen[id]=true
    end
    return seen
end
assert(#C.order==8 and #C.customOrder==4 and #C.catalog==13)
assert(L.teamSize==2 and L.draftSize==2)
checkList(C.order)
checkList(C.customOrder)
for id,price in pairs(active) do assert(C.isPlayable(id) and C.plants[id].price==price) end
for _,id in ipairs(resting) do
    assert(C.plants[id] and not C.isPlayable(id))
    assert(not L.fill({id}) and not L.valid({"Pea",id}) and not L.team(L.new(),1,{id,"Pea"}))
end
for _,bad in ipairs({false,12,"Pea",{},{"Pea"},{"Pea","Pea"},{"Husk","Pea","Nut"},
    {"Double","Nut","Torch","Melon","Husk"},{[1]="Husk",[3]="Nut"},{"Pea","Husk",extra="Corn"}}) do
    assert(not L.valid(bad))
end
local random,pairsOfPlants={},{}
for i,id in ipairs(C.order) do
    local t=L.fill({id})
    assert(L.valid(t) and t[1]==id and t[1]~=t[2])
    for j=i+1,#C.order do
        local pair={id,C.order[j]}
        assert(L.valid(pair) and L.fill(pair)[2]==pair[2])
        pairsOfPlants[#pairsOfPlants+1]=pair
    end
end
for _,team in ipairs(L.presets) do assert(L.valid(team)) end
for i=1,600 do
    local a=L.fill()
    assert(L.valid(a))
    checkList(a)
    table.sort(a)
    random[table.concat(a,"/")]=true
end
local n=0
for _ in pairs(random) do n=n+1 end
assert(n==28 and #pairsOfPlants==28)
print("PASS all 28 pairs from the eight live plants, five in reserve")
local fixtures=0
for _,left in ipairs(pairsOfPlants) do
    for _,right in ipairs(pairsOfPlants) do
        local m=L.new()
        assert(L.team(m,1,left))
        assert(not L.team(m,1,right) and L.team(m,2,right))
        assert(m.stage=="draft" and #m.public==2 and m.public[1]=="Pea" and active[m.public[2]]>=200)
        for seat=1,2 do
            local v=L.view(m,seat)
            local i=m.sides[seat]
            local own=checkList(v.pool)
            assert(own.Pea and own[m.public[2]] and #i.roster==2)
            assert(not v.sides[3-seat].pool and not v.sides[3-seat].roster and not v.sides[3-seat].offers)
            checkList(v.offers)
            for _,id in ipairs(v.offers) do assert(not own[id]) end
            assert(#v.offers==math.min(5,#C.order-#v.pool) and #v.offers>=2)
            assert(not L.pick(m,seat,{v.offers[1],"Corn"}))
            assert(not L.pick(m,seat,{v.offers[1],v.offers[1]}))
            assert(L.auto(m,seat,3))
        end
        assert(m.stage=="shop")
        for seat=1,2 do
            assert(m.sides[seat].sun==350)
            checkList(m.sides[seat].pool)
            for _,id in ipairs(resting) do assert(not L.buy(m,seat,id,false)) end
        end
        m.game=2
        L.draft(m)
        assert(m.stage=="shop")
        m.game=3
        L.draft(m)
        for seat=1,2 do
            if m.stage=="draft" and not m.locked[seat] then assert(L.auto(m,seat,3)) end
            assert(#m.sides[seat].pool>=6 and #m.sides[seat].pool<=8)
            checkList(m.sides[seat].pool)
        end
        m.game=5
        L.draft(m)
        for seat=1,2 do
            if m.stage=="draft" and not m.locked[seat] then assert(L.auto(m,seat,3)) end
            assert(#m.sides[seat].pool==8)
            checkList(m.sides[seat].pool)
        end
        assert(m.stage=="shop")
        fixtures=fixtures+1
    end
end
assert(fixtures==784)
for plant,price in pairs({Double=150,Melon=200,FirePea=200,Frost=150}) do
    local trial=L.new()
    assert(L.team(trial,1,{plant,"Nut"},true) and L.team(trial,2,{"Pea","Husk"},true))
    local wallet=trial.sides[1]
    wallet.sun=price-1
    assert(not L.buy(trial,1,plant,false) and not trial.locked[1])
    wallet.sun=price
    assert(L.buy(trial,1,plant,false) and trial.orders[1].price==price)
    assert(L.buy(trial,2,"Pea",false) and wallet.sun==0 and wallet.spent==price)
end
print("PASS every ordered matchup of two-plant rosters, private and unique public/draft/shop lists, full pools skip")
do
    local m=L.new()
    assert(L.team(m,1,{"Torch","Double"},true) and L.team(m,2,{"Pea","Husk"},true))
    assert(m.stage=="shop")
    local buyer=m.sides[1]
    buyer.sun=224
    assert(not L.buy(m,1,"Torch",false) and not m.locked[1] and buyer.sun==224)
    buyer.sun=225
    assert(L.buy(m,1,"Torch",false) and m.orders[1].price==225 and buyer.sun==225)
    assert(L.buy(m,2,"Pea",false) and m.stage=="battle" and buyer.sun==0 and buyer.spent==225)
    print("PASS V98 Torch rejects 224 sun, locks at 225, pays exactly 225 on entry")
end
local m=L.new()
assert(L.team(m,1,{"Torch","Husk"},true) and L.team(m,2,{"Pea","Melon"}))
assert(m.locked[1] and L.auto(m,2,3) and m.stage=="shop")
m.sides[1].sun=75
assert(L.auto(m,1,5) and m.orders[1].id=="Pea")
assert(L.auto(m,2,3) and m.stage=="battle" and m.sides[1].sun==0)
m=L.new()
assert(L.auto(m,1,3) and L.auto(m,2,3))
for _,i in ipairs(m.sides) do assert(L.valid(i.roster)) end
m.game=5
L.draft(m)
assert(m.stage=="draft")
for i=1,2 do assert(L.auto(m,i,2)) end
assert(m.stage=="shop")
for i=1,2 do assert(L.auto(m,i,2)) end
assert(m.stage=="battle")
print("PASS fixed AI can afford public Pea, timeouts fill two, fifth-game draft retained if room remains")
