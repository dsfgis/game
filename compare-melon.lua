-- Fed by compare-melon.ps1 after the selected release's combat module.
math.atan2=math.atan2 or math.atan
local dt=1/60
for _,turn in ipairs({false,true}) do
    for _,kind in ipairs({"whole","slice","giant"}) do
        local contacts,direct,all,damage=0,0,0,0
        local n=kind=="slice" and 3 or 1
        for _,d in ipairs({72,100,128}) do
            for j=0,11 do
                math.randomseed(61000+d+j)
                local yaw=j*math.pi/6
                local s=C.new({"Melon","Pea"},{0,yaw})
                local a,b=s.balls[1],s.balls[2]
                a.x,a.y,a.vx,a.vy=30,80,0,0
                b.x,b.y=30+d-29*b.vx*dt,80-29*b.vy*dt
                a.load,a.nextShot,b.nextShot=kind,.475,math.huge
                if kind=="giant" then
                    if version=="V60" then a.slices=3 else a.rounds=3 end
                end
                local seen,hits,launch=0,0,0
                for frame=1,96 do
                    if frame==29 then assert(C.melonAim(s,1,30+d,80,true)) end
                    if turn and frame==35 then assert(C.turn(s,2,math.atan2(math.cos(yaw),-math.sin(yaw)))) end
                    C.step(s,dt)
                    for _,e in ipairs(s.events) do
                        if e.id>seen then
                            seen=e.id
                            if e.kind=="toss" then
                                assert(e.fruit==kind and (launch>0 or frame==29))
                                launch=launch+1
                            elseif e.kind=="hit" then
                                hits=hits+1
                                if e.direct then direct=direct+1 end
                            end
                        end
                    end
                end
                assert(launch==n and hits<=n)
                contacts=contacts+hits
                if hits==n then all=all+1 end
                damage=damage+300-b.hp
            end
        end
        print(string.format("%s %s %s contacts=%d/%d direct=%d/%d full=%d/36 meanDamage=%.2f",
            version,turn and "turn" or "straight",kind,contacts,36*n,direct,36*n,all,damage/36))
    end
end
