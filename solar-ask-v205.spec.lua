-- Player input and bot behavior under the shipped combat rules.
math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local bot=dofile("src/GardenBot.luau")(C)
local function near(a,b) assert(math.abs(a-b)<1e-6,tostring(a).." vs "..tostring(b)) end
local function match(distance,bean)
    local s=C.startDuel({"FirePea","Pea"},{0,math.pi},nil,{bean,bean})
    local a,b=table.unpack(s.balls)
    a.x,a.y,b.x,b.y=36,80,36+distance,80
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    b.nextShot=math.huge
    return s,a,b
end
for _,bean in ipairs({true,false}) do
    for _,q in ipairs({{0,1,20},{59,1,20},{60,2,63},{119,2,63},{120,3,90},{163,3,90}}) do
        local s,a,b=match(118,bean)
        assert(C.fireControl(s,1,"down"))
        for i=1,47 do C.step(s,1/60) assert(not a.fireSince) end
        C.step(s,1/60)
        near(a.fireSince,.8)
        for i=1,q[1] do C.step(s,1/60) end
        assert(a.series==0 and C.fireControl(s,1,"up"))
        for i=1,42 do C.step(s,1/60) end
        near(a.fireStage,q[2])
        near(840-b.hp,q[3])
        near(36-a.x,({7,14,26})[q[2]])
        near(a.series,1)
    end
end
for level=1,5 do
    for _,d in ipairs({35,82,146}) do
        local s,a,b=match(d,false)
        local k=d<45 and 1 or (d<102 or level<=2) and 2 or 3
        for f=1,240 do
            bot.act(s,1,level)
            C.step(s,1/60)
            if a.series>0 then break end
        end
        assert(a.fireStage==k,"AI L"..level.." d"..d.." fired "..tostring(a.fireStage))
        assert(s.time>=.8+C.firePea.hold[k]-1e-6)
    end
end
for k=1,3 do
    for n=0,k do
        local damage=C.flareStats(k,n,false)
        near(damage,({20,63,90})[k]*(1+.2*n))
    end
    for n=0,1 do near(C.flareStats(k,n,true),12) end
end
print("PASS V205 automatic hold, loaded and unarmed, 59/60/119/120 ticks, no early shot, all 15 bot tiers, 3x damage, unchanged salvo")
