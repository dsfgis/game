math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local function advance(s,ticks)
    for _=1,ticks do C.step(s,1/60) end
end
local function range(i,bean)
    local kinds,beans={"Pea","Pea"},{not bean,not bean}
    kinds[i],beans[i]="Double",bean
    local s=C.startDuel(kinds,{0,math.pi},nil,beans)
    local a,b=s.balls[i],s.balls[3-i]
    assert(a.broughtBean==bean and b.broughtBean~=bean)
    assert(a.maxHP==896 and b.maxHP==840 and C.plants.Double.price==150)
    for j,p in ipairs(s.balls) do
        p.x,p.y,p.vx,p.vy,p.nextShot=50+96*(j-1),80,0,0,math.huge
    end
    return s,a,b
end
assert(C.double.followDamage==11.2 and C.plants.Double.interval==1.05)
local original=C.element
for i=1,2 do
    for _,bean in ipairs({false,true}) do
        for element,pair in pairs({plain={8,11.2},ice={8,11.2},flame={16,22.4},blue={20,28}}) do
            C.element=function() return element end
            local s,a,b=range(i,bean)
            a.nextShot=0
            advance(s,2)
            -- Opening the drones between releases must not reset or multiply the pair.
            assert((C.special(s,i,a.aim) or false)==bean)
            assert(not C.special(s,i,a.aim))
            advance(s,34)
            local count=0
            for _,e in ipairs(s.events) do
                if e.kind=="hit" then
                    count=count+1
                    assert(e.doubleIndex==count and e.amount==pair[count] and e.element==element)
                    assert((e.boosted==true)==(count==2))
                end
            end
            assert(count==2 and b.hp==C.roundHP(840-pair[1]-pair[2]))
            s,a,b=range(i,bean)
            a.nextShot=0
            local aim=a.aim
            a.aim=aim+math.pi
            advance(s,2)
            a.aim=aim
            advance(s,36)
            assert(b.hp==840-pair[1],"a missed opener should never grant the combo bonus")
        end
    end
end
C.element=original
print("PASS both seats and bean choices, four pair types, missed opener and activation between shots")
for i=1,2 do
    for id,values in pairs({ice={10,18,8},blast={20,36,16}}) do
        local s,a,b=range(i,false)
        assert(not C.deployDrones(s,i) and not C.useDrone(s,i,id))
        advance(s,90)
        assert(not a.drones and b.hp==840)
        for _,offset in ipairs({0,15}) do
            s,a,b=range(i,true)
            assert(C.special(s,i,a.aim) and a.drones[id]==2)
            assert(C.useDrone(s,i,id) and a.drones[id]==1 and not C.useDrone(s,i,id))
            advance(s,32)
            assert(b.hp==840-values[1] and #a.drones.drops==1)
            b.y=b.y+offset
            advance(s,40)
            assert(b.hp==840-values[1]-values[offset==0 and 2 or 3])
            assert((b.sealUntil~=nil)==(id=="ice" and offset==0))
            assert(not C.special(s,i,a.aim) and not C.useDrone(s,i,id))
        end
    end
end
print("PASS no-bean denial and armed ice/blast opener, direct, splash, cooldown and single use")
