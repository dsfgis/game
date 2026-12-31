-- Deterministic Fengari fixture. Print one rolling fingerprint per matchup.
local Combat=dofile("src/Combat.luau")
math.atan2=math.atan2 or math.atan
local seed
math.random=function(a,b)
    seed=(seed*16807.0)%2147483647
    local r=seed/2147483647
    if not a then return r end
    if not b then b,a=a,1 end
    return a+math.floor(r*(b-a+1))
end
local kinds={"Pea","Double","Nut","Melon"}
local fields={"x","y","vx","vy","hp","iceUntil","stunUntil","frontGuard","backGuard","blocks",
    "charges","turnCharges","turnReadyAt","rounds","thrownAt","sliceAt","reloadAt","rollUntil","nextShot","second","nextBurst","hits","fired","blocks"}
local cfg=Combat.plants
assert(cfg.Pea.damage==12 and cfg.Double.damage==8 and Combat.double.followDamage==11.2)
assert(Combat.peaBurst.damage==8 and Combat.peaBurst.count==5 and Combat.nut.bonus==nil and Combat.nut.rollReach==26)
for i,left in ipairs(kinds) do
    for j,right in ipairs(kinds) do
        seed=42000+10*i+j
        local s=Combat.new({left,right},{.14,math.pi-.16})
        local tick,h,last=0,1,0
        local function mix(x)
            local v=x==math.huge and -2 or x==true and -3 or not x and -1 or math.floor(x*1e6+.5)
            h=(h*65599.0+v)%2147483647
        end
        repeat
            tick=tick+1
            for k,b in ipairs(s.balls) do
                local other=s.balls[3-k]
                if tick%6==1 then
                    b.aim=math.atan2(other.y-b.y,other.x-b.x)
                    if b.kind=="Nut" and tick%90>45 then b.aim=b.aim+math.pi end
                end
                if b.kind=="Nut" and tick%97==k then Combat.bowl(s,k,"auto") end
                if b.kind~="Nut" and tick%139==k then Combat.turn(s,k,"reverse") end
            end
            Combat.step(s,1/60)
            for _,b in ipairs(s.balls) do
                for _,key in ipairs(fields) do mix(b[key]) end
            end
            for _,e in ipairs(s.events) do
                if e.id>last then
                    mix(e.t) mix(e.seat) mix(e.shotId) mix(e.amount) mix(e.orbGain and Combat.nut.orbDamage[e.orbGain])
                    last=e.id
                end
            end
            s.events={}
        until s.result
        print(string.format("%s/%s seed=%d frames=%d events=%d result=%s hp=%.1f/%.1f digest=%.0f",
            left,right,42000+10*i+j,tick,last,tostring(s.result),s.balls[1].hp,s.balls[2].hp,h))
    end
end
