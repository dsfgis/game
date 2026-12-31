local C=require(game.ReplicatedStorage.Combat)
local fired,hits=0,0
local gained,spent,ramCount,full,refunds=0,0,0,0,0
local function play(a,b,i,mode)
    local flip=i%2==0
    local seed=530000+i
    math.randomseed(seed)
    local s=C.new(flip and {b,a} or {a,b},{math.random()*2*math.pi-math.pi,math.random()*2*math.pi-math.pi})
    local tick,nextAim=0,0
    repeat
        if s.time>=nextAim then
            nextAim=s.time+.16
            for k,u in ipairs(s.balls) do
                local v=s.balls[3-k]
                local x,y=v.x-u.x,v.y-u.y
                local lead=mode=="direct" and 0 or math.min(.7,math.sqrt(x*x+y*y)/C.shotSpeed)
                if u.kind=="Nut" then
                    u.aim=math.atan2(y,x)
                    if mode~="fixed" and math.floor(tick/50)%2==1 then u.aim+=math.pi end
                    if mode~="passive" then C.bowl(s,k,"auto") end
                else
                    u.aim=math.atan2(y+lead*v.vy,x+lead*v.vx)+.035*math.sin(4*s.time)
                end
            end
        end
        C.step(s,1/60)
        for _,e in ipairs(s.events) do
            if e.guard then
                assert((e.guard>15)==(e.orbGain~=nil or e.orbFull==true))
                assert(not (e.orbGain and e.orbFull))
                assert(#s.balls[e.seat].orbs<=3)
            end
            if e.orbFull then full+=1 end
            if e.refund then assert(e.refund>0 and e.refund<=3.00001) refunds+=1 end
            if e.orbGain then gained+=1 end
            if e.kind=="shell" then
                ramCount+=1
                if e.element then spent+=1 end
            end
            if e.doubleIndex and e.element~="plain" then
                if e.kind=="fire" then fired+=1 elseif e.kind=="hit" then hits+=1 end
            end
        end
        table.clear(s.events)
        tick+=1
    until s.result
    return s.result==(flip and 2 or 1) and 1 or (type(s.result)=="number" and 0 or .5),s.timeout
end
for _,mode in ipairs({"lead","direct","fixed","passive"}) do
    for _,pair in ipairs({{"Pea","Double"},{"Pea","Nut"},{"Double","Nut"}}) do
        if pair[2]=="Nut" or mode=="lead" or mode=="direct" then
            local n=mode=="lead" and 400 or 160
            fired,hits,gained,spent,ramCount,full,refunds=0,0,0,0,0,0,0
            local w,d,t=0,0,0
            for i=1,n do
                local score,timeout=play(pair[1],pair[2],i,mode)
                if score==1 then w+=1 elseif score==.5 then d+=1 end
                if timeout then t+=1 end
                if i%12==0 then task.wait() end
            end
            print("ROW",mode,pair[1],pair[2],n,w,n-w-d,d,t,fired,hits,gained,spent,ramCount,full,refunds)
        end
    end
end
print("DONE")
