-- Reproduce the range where the two attacks used to obscure each other.
math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local T=dofile("src/ShowTiming.luau")
for k,t in pairs(T.duration) do
    if k~="Frost" then assert(T.finish(k,{skin=2,form=1})==t) end
end
assert(T.finish("Frost")==2.02 and T.finish("Frost",{skin=2,skinEffects=false})==2.02)
for f=1,2 do
    local duration,impact,style=T.finish("Frost",{skin=2,form=f})
    assert(duration==2.8 and style==f and impact==(f==2 and 2.04 or 1.92))
end
for _,range in ipairs({60,90,110,120,140,150}) do
    math.randomseed(161)
    local s=C.startDuel({"Frost","Pea"},{0,math.pi},nil,{true,true})
    local a,b=s.balls[1],s.balls[2]
    a.x,a.y,b.x,b.y=12,80,12+range,80
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    a.nextShot,b.nextShot,a.aim=0,math.huge,0
    local id,full,wind,hit,rise,count,wall=0,nil,nil,nil,nil,0,0
    for tick=1,413 do
        C.step(s,1/60)
        for _,event in ipairs(s.events) do
            if event.id>id then
                id=event.id
                if event.full then full=full or tick end
                if event.kind=="gather" then wind=tick end
                if event.kind=="hit" and event.fx=="Spike" and not event.frostCopy then
                    hit=tick count=count+1
                end
                if event.fx=="MirrorRise" then rise=tick end
                if event.fx=="PrismWall" then
                    assert(event.kind=="mirror" and not event.amount and event.spike)
                    assert(event.x==0 or event.x==C.width or event.y==0 or event.y==C.height)
                    wall=wall+1
                end
            end
        end
    end
    assert(full and wind==337 and hit==rise and count==2 and wall>0)
    if range==120 then assert(full==337 and hit==370,"120-unit regression") end
    print("PASS range",range,"six",full,"gather",wind,"pierce and image",hit,"wall",wall)
end
