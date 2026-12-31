-- Exercise the same launch and settlement entry points used by the live server.
math.atan2=math.atan2 or math.atan
math.randomseed(8416)
local C=dofile("src/Combat.luau")
local L=dofile("src/SunLeague.luau")(C)
local headings={0,math.pi}
local base={Pea=300,Double=320,Torch=330,Melon=360,Husk=325,Nut=450,Frost=255,FirePea=280}
local full={Pea=840,Double=896,Torch=924,Melon=1008,Husk=910,Nut=1260,Frost=714,FirePea=784}
assert(C.limit==90 and #C.order==8)
for _,a in ipairs(C.order) do
    assert(C.plants[a].life==base[a])
    for _,b in ipairs(C.order) do
        local picks={a,b}
        local plain=C.new(picks,headings)
        local quick=C.startDuel(picks,headings)
        local paid=C.startDuel(picks,headings,{base[a]*.5,base[b]})
        for i,p in ipairs(quick.balls) do
            local k=picks[i]
            local cap=full[k]
            assert(C.battleHP(C.plants[k].life)==cap)
            assert(p.hp==cap and p.maxHP==cap and p.initialHP==cap)
            assert(paid.balls[i].maxHP==cap and paid.balls[i].hp==cap*(i==1 and .5 or 1))
            assert(paid.balls[i].initialHP==paid.balls[i].hp)
            local ref=plain.balls[i]
            assert(p.nextShot==ref.nextShot and p.vx==ref.vx and p.vy==ref.vy)
        end
    end
end

-- The very first real hit still lands for 12, even if two players close fast.
local s=C.startDuel({"Pea","Melon"},headings)
local p,z=s.balls[1],s.balls[2]
p.x,p.y,z.x,z.y=60,80,105,80
p.vx,p.vy,z.vx,z.vy=0,0,0,0
z.nextShot=math.huge
for n=1,72 do C.step(s,1/60) end
assert(z.hp==996 and p.dealt==12 and p.contacts==1)
z.hp=12
for n=1,60 do C.step(s,1/60) if s.result then break end end
assert(s.result==1 and z.hp==0 and s.time<2.2 and not s.timeout)

-- At the cap the decision is still relative to full HP, not to inherited HP.
for _,case in ipairs({{420,504,"draw"},{420.1,504,1},{420,504.1,2}}) do
    local t=C.startDuel({"Pea","Melon"},headings,{225,270})
    t.balls[1].hp,t.balls[2].hp,t.time=case[1],case[2],90-1/60
    for _,b in ipairs(t.balls) do b.nextShot=math.huge end
    C.step(t,1/60)
    assert(t.timeout and t.result==case[3])
end

local function shop(m)
    if m.stage=="draft" then
        for i=1,2 do if not m.locked[i] then assert(L.auto(m,i,3)) end end
    end
    assert(m.stage=="shop")
end
local function carry(first,second,remaining,expected,kind)
    kind=kind or "Pea"
    local m=L.new()
    for i=1,2 do assert(L.team(m,i,{"Pea","Nut"})) end
    shop(m)
    assert(L.buy(m,1,kind,false) and L.buy(m,2,first,false))
    local battle=C.startDuel({kind,first},headings,m.start)
    battle.balls[1].hp,battle.balls[2].hp,battle.result=remaining,0,1
    assert(L.settle(m,battle) and not L.settle(m,battle))
    assert(C.battleHP(m.sides[1].carry.hp)==expected)
    local bank=m.sides[1].sun
    assert(L.advance(m))
    shop(m)
    assert(L.buy(m,1,kind,true) and L.buy(m,2,second,false))
    local nextBout=C.startDuel({kind,second},headings,m.start)
    local u=nextBout.balls[1]
    assert(u.hp==expected and u.initialHP==expected and u.hp<=u.maxHP)
    assert(m.sides[1].sun==bank)
    local opponent=nextBout.balls[2]
    assert(opponent.hp==opponent.maxHP)
    nextBout.result="draw"
    assert(L.settle(m,nextBout) and L.advance(m) and m.stage=="battle")
    assert(C.startDuel({kind,second},headings,m.start).balls[1].hp==expected)
end
carry("Pea","Pea",617.6,617.6)
carry("Pea","Nut",630,630)
carry("Nut","Pea",630,630)
carry("Pea","Nut",7,420)
carry("Nut","Pea",1,420)
carry("Pea","Pea",420,420)
carry("Nut","Pea",832.7,832.7,"Nut")
carry("Pea","Nut",3,630,"Nut")
carry("Nut","Nut",1260,1260,"Nut")
print("PASS 64 pairings, 12 damage, immediate KO, percentage timeout, consistent carry HP, free replay")
