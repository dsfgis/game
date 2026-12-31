math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local function test(order,gap,expect)
    local s=C.startDuel({"Frost","Pea"},{0,math.pi})
    local a,b=table.unpack(s.balls)
    a.x,a.y,b.x,b.y=51,80,174,80
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    a.nextShot,b.nextShot=math.huge,math.huge
    b.frost=5
    local hp=b.hp
    local v={}
    local function plant(k)
        s.buds[#s.buds+1]={owner=1,k="Frost",born=s.time,x=b.x-5,y=b.y,nx=1,ny=0,
            speed=195,image=k~=1 or nil,id=30+k,firstMirror=k==2 or nil,volley=v}
    end
    plant(order[1]) plant(order[2])
    local log={}
    local function step()
        C.step(s,1/60)
        for _,e in ipairs(s.events) do log[e]=true end
    end
    for j=1,gap do step() end
    plant(order[3])
    for j=1,19 do step() end
    local full,contact,chill,duet=0,0,0,0
    for e in pairs(log) do
        if e.full then full=full+1 end
        if e.together then duet=duet+1 end
        if e.frostTrio then
            if e.fx=="Chill" then chill=chill+1 else contact=contact+1 end
        end
    end
    assert(contact==expect and chill==expect,table.concat(order).."/"..gap.." trio "..contact.." "..chill)
    assert(duet==2 and full==1 and b.frost==6 and b.hp<hp and not s.pendingFrost,table.concat(order).." "..gap.." duo="..duet.." full="..full.." stack="..tostring(b.frost).." damage="..(hp-b.hp))
    assert(math.abs(hp-b.hp-(4.4+1.1*2+9.6*2))<.001,"coincidence changed damage")
end
for _,v in ipairs({{1,2,3},{1,3,2},{2,1,3},{2,3,1},{3,1,2},{3,2,1}}) do
    test(v,0,1) test(v,7,1) test(v,8,0)
end
test({1,2,2},0,0)
test({1,3,3},0,0)
print("PASS 20 volley cases, all orderings, 0/7/8 ticks, repeated source, single threshold, matching damage")
