local skin=dofile("src/GardenSkin.luau")
for _,mode in ipairs({"Dawn","Night"}) do
    local models={}
    for _,g in ipairs(skin.winterFX(mode=="Night")) do models[g.name]=g end
    for _,name in ipairs({"FlightWing","Cygnus","Pane1","Pane2","Pane3"}) do
        local m=assert(models[mode..name])
        assert(#m.faces<10000 and #m.points<60000)
        for _,v in ipairs(m.points) do
            for j=1,7 do assert(v[j]==v[j] and math.abs(v[j])<1e9) end
        end
    end
    -- The six pieces must partition the old front silhouette with no holes.
    local area=0
    for i=1,3 do
        local mesh=models[mode.."Pane"..i]
        assert(#mesh.faces==16)
        for _,tri in ipairs(mesh.faces) do
            local a,b,c=mesh.points[tri[1]],mesh.points[tri[2]],mesh.points[tri[3]]
            if a[3]==.5 and b[3]==.5 and c[3]==.5 then
                local k=(b[1]-a[1])*(c[2]-a[2])-(b[2]-a[2])*(c[1]-a[1])
                assert(k>0)
                area=area+k
            end
        end
    end
    assert(math.abs(area-3.248)<.00001,area)
end
math.atan2=math.atan2 or math.atan
math.randomseed(3537)
local C=dofile("src/Combat.luau")
for n=0,2 do
    local s=C.startDuel({"Frost","Pea"},{0,math.pi})
    local a,b=s.balls[1],s.balls[2]
    a.x,a.y,b.x,b.y=51,80,174,80
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    a.nextShot,b.nextShot=.1,math.huge
    if n==2 then
        a.series=3
        for k=1,144 do
            C.step(s,1/60)
            if a.mirror then break end
        end
        assert(a.mirror)
    end
    if n>0 then a.frostReady=true assert(C.startFrost(s,1)) end
    b.hp=0
    C.step(s,1/60)
    assert(s.result==1 and a.frostImages==n and not a.mirror and not a.echo)
    assert(not b.frostImages and not a.frostUsed)
end
print("PASS V177 two articulated swans, six shared mirror sectors, solo and both copy counts captured before clean-up")
