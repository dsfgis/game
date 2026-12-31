-- Eight independent attack patterns, sharing Combat's session clock and damage path.
local Garden={}
local Frost=script and require(script.Parent:WaitForChild("Frost")) or dofile("src/Frost.luau")
local Spiral=script and require(script.Parent:WaitForChild("Spiral")) or dofile("src/Spiral.luau")
local Fire=script and require(script.Parent:WaitForChild("FirePea")) or dofile("src/FirePea.luau")
local Serpent
if script then Serpent=require(script.Parent:WaitForChild("EmberSerpent")) else Serpent=dofile("src/EmberSerpent.luau") end
local sqrt,cos,sin,abs,pi=math.sqrt,math.cos,math.sin,math.abs,math.pi
local min,max=math.min,math.max
local function distance(x,y) return sqrt(x*x+y*y) end
local function clamp(x,l,h) return min(h,max(l,x)) end
local function unit(x,y)
    local d=distance(x,y)
    if d<.00001 then return 1,0,0 end
    return x/d,y/d,d
end
local function gap(b,x,y) return distance(b.x-x,b.y-y) end
local function line(px,py,x,y,dx,dy)
    local den=dx*dx+dy*dy
    local u=den==0 and 0 or clamp(((px-x)*dx+(py-y)*dy)/den,0,1)
    return distance(px-x-u*dx,py-y-u*dy),u
end
local extra={
    -- name, health, interval, base, speed, projectile speed, skill
    FirePea={"火焰豌豆射手",280,.8,20,52,185,"蓄力 1 / 2 秒升档，伤害 20 / 63 / 90。借墙增伤。禁环命中后整局标记真身，擦环传伤 30%，穿环重击"},
    Puff={"小喷菇",250,.4,4,58,165,"每三次命中引爆孢子，短暂加速"},
    Leaf={"卷心菜投手",300,1.2,19,50,0,"落空后向前滚动，每第三颗变大"},
    Loop={"回旋镖射手",300,1.2,13,54,210,"借墙增伤，按 E 收回，接住减伤"},
    Corn={"玉米投手",320,.8,15,49,0,"第四发黄油，短暂限制转向"},
    Frost={"寒冰射手",255,.8,4.4,50,195,"普通弹4.4，第四发冰锥4.8，命中召唤1.3秒分身。每层失温追加1.6/0.8，满层开大，与最远分身换位后自动瞄准1秒"},
    Boxer={"菜问",375,2.5,6,65,0,"近身五拳，按 E 朝准星突进"},
    Torch={"火龙草",330,.86,14,56,0,"龙息命中五次召龙。炎龙逐珠每场一次，触龙回血充能，满级追敌，最后焚天龙陨"},
    Husk={"椰子炮",325,2.8,60,42,235,"直击可将护体坚果推至墙边，碎壳反弹两次后钉墙。螺旋破城炮将对手吸向中场，命中后吸壳推墙，每场一次"},
}
function Garden.install(C,event,damage)
    Frost.install(C,event,extra.Frost[4])
    Fire.install(C,event,damage)
    Garden.mirror=Frost.move
    local W,H=C.width,C.height
    -- One advancing front, one hit. The client draws these same world dimensions.
    -- Match Puff’s endpoint (8 units forward + 88 travel) from the plant center.
    local fire={reach=96,start=12,speed=160,charge=20,seconds=3,tick=3,
        rise=.86,flight=185,core=11,wing=22,direct=110,graze=55,
        trailWidth=14,hot=2,ash=3.5,interval=.5,ticks=4,
        inner=12,outer=24,blast=24,splash=12}
    function fire.width(x) return min(38,5+.74*x) end
    C.dragon=fire
    -- The full catalog keeps model and damage data for plants awaiting their own art pass.
    C.catalog={"Puff","Pea","Leaf","Loop","Double","Corn","Nut","Frost","Boxer","Torch","Melon","Husk","FirePea"}
    local prices={50,75,100,100,150,125,150,150,175,225,200,250,200}
    for id,p in pairs(extra) do
        C.plants[id]={name=p[1],life=p[2],interval=p[3],damage=p[4],speed=p[5],travel=p[6],info=p[7],custom=true}
    end
    local info={Pea="十发或命中五次自动反弹五连发，四芽释放撒豆成兵，每场限一次",Double="首发命中后次发基础伤害升至 "..C.points(C.double.followDamage).."。带豆可开启浮游炮，飞行、冰冻、高爆各两次",Nut=string.format("翻面格挡补球，冲刺贴近。三相护体持续至终场，实际掉血的 %d%% 加到下一击，最多 +%d",C.nut.aegis.ratio*100,C.nut.aegis.cap),Melon="三轮瓜片后投大瓜。爆裂瓜雨每场一次，四轮空袭留下减速瓜汁"}
    for i,k in ipairs(C.catalog) do
        local p=C.plants[k]
        p.price,p.info=prices[i],p.info or info[k]
        p.ground=k=="Leaf" or k=="Corn" or k=="Melon"
    end
    -- Every public entry point (including quick practice) uses this release list.
    C.order={"Pea","Double","Nut","Torch","Melon","Husk","Frost","FirePea"}
    -- Demo ownership unlocks the active list only. Reserve definitions stay in
    -- the catalogue until their ultimates are ready for selection.
    C.testRoster=script~=nil and game:GetService("RunService"):IsStudio()
    C.customOrder={}
    local active={}
    for _,id in ipairs(C.order) do
        active[id]=true
        if C.plants[id].custom then C.customOrder[#C.customOrder+1]=id end
    end
    function C.isPlayable(id) return active[id]==true end
    function C.special(s,i,a)
        local b=s.balls[i]
        if b and b.kind=="Nut" then return C.startAegis(s,i) end
        if s.result or not b or b.hp<=0 or b.stunUntil or b.butterUntil or b.drillHeld then return false end
        if b.kind=="Husk" then return C.startSpiral(s,i,a) end
        if b.kind=="FirePea" then return C.startSun(s,i,a) end
        if b.kind=="Frost" then return C.startFrost(s,i) end
        if b.kind=="Pea" then return C.summon(s,i) end
        if b.kind=="Double" then return C.deployDrones(s,i) end
        if b.kind=="Melon" then return C.startRain(s,i) end
        if b.kind=="Torch" then return C.startSerpent(s,i) end
        if b.kind=="Boxer" then return C.turn(s,i,a) end
        if b.kind=="Loop" and b.loop and s.time>=b.loop+.15 then b.recall=true return true end
        return false
    end
    local function cue(s,k,i,x,y,fx,dx,dy)
        local e=event(s,k,i,x,y,nil,dx,dy)
        e.fx=fx
        return e
    end
    local function hit(s,i,n,k,nx,ny,dot)
        local b=s.balls[3-i]
        local e=event(s,"hit",3-i,b.x,b.y,n,nx,ny,min(1,n/34))
        e.fx,e.dot=k,dot
        damage(s,b,n,-nx,-ny,e)
        return e
    end
    local function push(b,x,y,d,t,power)
        if b.aegis or b.wallRush or b.drillHeld or b.drawIn then return end -- Firing back cannot cancel an incoming shove.
        b.pushX,b.pushY,b.pushEnd,b.smash=x*d/.18,y*d/.18,t+.18,power
    end
    local function wall(x,d,limit)
        if d>1e-8 then return (limit-x)/d end
        if d< -1e-8 then return -x/d end
        return math.huge
    end
    local function launch(s,i,b,kind,dx,dy)
        local t=s.time
        local speed=kind=="Spike" and 230 or kind=="Wyrm" and fire.flight or kind=="Flare" and fire.speed or C.plants[b.kind].travel
        if b.kind=="Frost" and b.broughtBean==false then
            local profile=C.frostProfile(b)
            dx,dy=C.assistShot(b,C.visibleTarget(b,s.balls[3-i]),dx,dy,
                profile.assistCone,profile.assistCap,profile.assistGain,8,speed)
        end
        local q={owner=i,k=kind,born=t,x=b.x,y=b.y,nx=dx,ny=dy,id=s.eventId+1}
        local e=cue(s,"bloom",i,b.x,b.y,kind,dx,dy)
        b.firedAt,b.attack=t,kind
        if kind=="Leaf" or kind=="Heart" or kind=="Corn" or kind=="Butter" then
            local x,y,air=C.gardenTarget(b,s.balls[3-i])
            q.tx,q.ty,q.land=x,y,t+air
            q.nx,q.ny=unit(x-b.x,y-b.y)
            q.ox,q.oy=b.x,b.y
            if not b.holding then C.melonAuto(b) end
        else
            q.speed=speed
            q.x,q.y=clamp(b.x+dx*8,0,W),clamp(b.y+dy*8,0,H)
            if kind=="Puff" then q.left=88
            elseif kind=="Loop" then b.loop=t q.banks=0
            elseif kind=="Flare" then
                q.x,q.y=b.x+dx*fire.start,b.y+dy*fire.start
                q.left=fire.reach-fire.start
            elseif kind=="Wyrm" then
                q.left=min(wall(q.x,dx,W),wall(q.y,dy,H))
            elseif kind=="Husk" then push(b,-dx,-dy,10,t) end
        end
        s.buds[#s.buds+1]=q
        if b.kind=="Frost" then
            Frost.launch(s,q,b)
        end
        return e
    end
    function C.gardenTarget(b,enemy,spot)
        local corn=b.kind=="Corn"
        local x,y=b.targetX,b.targetY
        if spot then x,y=spot.x,spot.y end
        enemy=C.visibleTarget(b,enemy,x,y)
        local air=(corn and .19 or .30)+min(1,gap(b,x or enemy.x,y or enemy.y)/230)*(corn and .12 or .15)
        local function mirror(z,limit)
            local r=C.radius
            local n=limit-2*r
            local p=(z-r)%(2*n)
            return r+min(p,2*n-p)
        end
        local tx,ty=mirror(enemy.x+enemy.vx*air,W),mirror(enemy.y+enemy.vy*air,H)
        if x then
            local k=clamp(1-gap(enemy,x,y)/22,0,1)*.83
            tx,ty=x+(tx-x)*k,y+(ty-y)*k
        end
        return tx,ty,air
    end
    local function punch(s,i,b)
        local t,target=s.time,s.balls[3-i]
        local n=b.tickNo
        local dx,dy,d=unit(target.x-b.x,target.y-b.y)
        local nx,ny=cos(b.aim),sin(b.aim)
        local landed=d<=36 and dx*nx+dy*ny>=.5
        local last=n==5
        local k=last and (b.power and "UpperPlus" or "Upper") or "Fist"
        b.firedAt,b.attack=t,k
        local e=cue(s,"bloom",i,b.x,b.y,k,nx,ny)
        e.index,e.landed=n,landed
        if landed then
            b.connected=(b.connected or 0)+1
            if n==1 then b.follow=t+.4 end
            hit(s,i,last and (b.power and 32 or 22) or n<3 and 6 or 8,k,dx,dy)
            if last then push(target,dx,dy,b.power and 32 or 22,t) end
        end
        if last then
            b.focus=b.power and 0 or min(2,b.focus+(b.connected==5 and 1 or 0))
            b.tickNo,b.strikeAt,b.connected,b.power=nil,nil,nil,nil
        else
            b.tickNo=n+1
            b.strikeAt=b.strikeAt+(n==4 and .16 or .08)
        end
    end
    -- Both sources share one meter. A gift cannot restart a pending launch.
    local function charge(s,i,owner,amount,nx,ny)
        local old=owner.heat
        owner.heat=min(100,old+amount)
        if owner.heat==100 and owner.pending~="Wyrm" and s.balls[3-i].hp>0 then
            owner.wind,owner.pending=s.time+fire.rise,"Wyrm"
            cue(s,"gather",i,owner.x,owner.y,"Wyrm",nx,ny)
        end
        return owner.heat-old
    end
    Serpent.install(C,event,hit,push,charge)
    local function ignite(s,i,owner,target,q)
        local t=s.time
        hit(s,i,C.plants.Torch.damage,"Flare",q.nx,q.ny)
        -- Preserve the tick clock. Repeated breaths extend one burn, never stack it.
        target.burn=target.burn or {at=t+1}
        target.burn.ends=t+fire.seconds
        charge(s,i,owner,fire.charge,q.nx,q.ny)
    end
    -- The wave moves perpendicular to aim. Only the visible strip can ignite.
    local function breathe(s,q,dt,owner,target)
        local step=min(q.left,dt*q.speed)
        local x,y=target.x-q.x,target.y-q.y
        local along=x*q.nx+y*q.ny
        local side=abs(x*q.ny-y*q.nx)
        local front=fire.reach-q.left
        if target.mirror and not q.struck then
            C.touchMirror(s,q,target,q.x,q.y,q.nx*step,q.ny*step,fire.width(front))
        end
        if not q.struck and along>=-4 and along<=step+1e-7 and
            side<=fire.width(front+clamp(along,0,step)) then
            q.struck=true
            ignite(s,q.owner,owner,target,q)
        end
        q.x,q.y,q.left=q.x+step*q.nx,q.y+step*q.ny,q.left-step
        return q.left<.0001 or q.x<0 or q.y<0 or q.x>W or q.y>H
    end
    function Garden.attack(s,b,i,rate)
        if b.kind=="FirePea" then return Fire.attack(s,b,i,rate) end
        if b.drill then return Spiral.charge(s,b,i) end
        local t,k=s.time,b.kind
        local enemy=C.visibleTarget(b,s.balls[3-i])
        if b.targetX then b.aim=math.atan2(b.targetY-b.y,b.targetX-b.x) end
        if b.wind then
            if b.wind-t<=.1 and k=="Husk" and not b.lockAim then b.lockAim=b.aim end
            if b.wind<=t+1e-8 then
                local a=b.lockAim or b.aim
                if b.pending=="Wyrm" then
                    b.heat=0
                    b.nextShot=t+C.plants[k].interval/rate
                end
                launch(s,i,b,b.pending,cos(a),sin(a))
                b.pending,b.wind,b.lockAim=nil,nil,nil
            end
            return
        end
        if b.strikeAt then
            if t+1e-8>=b.strikeAt then punch(s,i,b) end
            return
        end
        if t+1e-8<b.nextShot or b.loop or not C.wantsShot(b,t) then return end
        if not b.manual then
            if k=="Boxer" and gap(b,enemy.x,enemy.y)>36 then return end
            if k=="Torch" and gap(b,enemy.x,enemy.y)>fire.reach then return end
        end
        b.bufferUntil=nil
        b.nextShot=t+C.plants[k].interval/rate
        b.series=b.series+1
        local kind=k
        if k=="Torch" then kind="Flare"
        elseif k=="Boxer" then
            b.tickNo,b.strikeAt,b.power=1,t,b.focus==2
            punch(s,i,b)
            return
        elseif k=="Frost" and b.series%4==0 then kind="Spike"
        elseif k=="Corn" and b.series%4==0 then kind="Butter"
        elseif k=="Leaf" and b.series%3==0 then kind="Heart" end
        local wind=kind=="Husk" and .35 or kind=="Spike" and .12
        if wind then
            b.wind,b.pending=t+wind,kind
            cue(s,"gather",i,b.x,b.y,kind,cos(b.aim),sin(b.aim))
        else launch(s,i,b,kind,cos(b.aim),sin(b.aim)) end
    end

    -- Both sides derive the three legs from the same quantized burst origin.
    -- The wall where a missed coconut opens does not count as a rebound.
    local rind={count=5,speed=640,bounces=2,radius=3.75,damage=8,near=36,far=17,knockSpeed=720}
    C.rind=rind
    local function trace(id,bit,owner,x,y,nx,ny,born)
        local p={id=id,bit=bit,owner=owner,x=x,y=y,nx=nx,ny=ny,born=born,legs={}}
        local at=born
        for j=1,rind.bounces+1 do
            local wx,wy=wall(x,nx,W),wall(y,ny,H)
            local length=min(wx,wy)
            local ex,ey=clamp(x+nx*length,0,W),clamp(y+ny*length,0,H)
            -- Snap the impacted axes. A corner reverses both at one instant.
            local hitX,hitY=wx<=wy+1e-7,wy<=wx+1e-7
            if hitX then ex=nx>0 and W or 0 end
            if hitY then ey=ny>0 and H or 0 end
            local stop=at+length/rind.speed
            p.legs[j]={x=x,y=y,nx=nx,ny=ny,tx=ex,ty=ey,start=at,stop=stop}
            x,y,at=ex,ey,stop
            if hitX then nx=-nx end
            if hitY then ny=-ny end
        end
        p.tx,p.ty,p.land=x,y,at
        return p
    end
    local function paths(owner,tick,x,y,phase,mask,previous)
        local ix=x<=.01 and 1 or x>=W-.01 and -1 or 0
        local iy=y<=.01 and 1 or y>=H-.01 and -1 or 0
        local arc=ix*iy~=0 and pi/2 or (ix~=0 or iy~=0) and pi or 2*pi
        local angle=arc==2*pi and 0 or math.atan2(iy,ix)
        local offset=arc==2*pi and phase/256 or .18+.64*phase/256
        local chips={}
        for j=0,rind.count-1 do
            local bit=2^j
            if mask%(2*bit)>=bit then
                local id=(tick*2+owner)*8+j
                local chip=previous and previous[id]
                if not chip or chip.x~=x or chip.y~=y or chip.phase~=phase then
                    local a=angle+arc*((j+offset)/rind.count-.5)
                    chip=trace(id,bit,owner,x,y,cos(a),sin(a),tick/600)
                    chip.phase=phase
                end
                chips[#chips+1]=chip
            end
        end
        return chips
    end
    function rind.position(p,t)
        for j,leg in ipairs(p.legs) do
            if t<leg.stop then
                local d=max(0,t-leg.start)*rind.speed
                return leg.x+leg.nx*d,leg.y+leg.ny*d,false,leg.nx,leg.ny,j
            end
        end
        local last=p.legs[#p.legs]
        return p.tx,p.ty,true,last.nx,last.ny,#p.legs
    end
    -- Eight bytes per explosion, independent of flight duration. The low five
    -- bits record surviving chips. A late spectator receives the full field.
    local format="<I2I2I2BB"
    local function packRinds(s)
        local data={}
        for j,v in ipairs(s.rinds) do
            data[j]=string.pack(format,v.tick,v.x,v.y,v.phase,v.mask+(v.owner-1)*32)
        end
        s.rindWire=table.concat(data)
    end
    function rind.decode(data,previous)
        local result={}
        for i=1,#data,8 do
            local tick,x,y,phase,flags=string.unpack(format,data,i)
            for _,p in ipairs(paths(flags>=32 and 2 or 1,tick,x/100,y/100,phase,flags%32,previous)) do
                result[p.id]=p
            end
        end
        return result
    end
    local function scatter(s,q)
        local v={owner=q.owner,tick=math.floor(s.time*600+.5),
            x=math.floor(q.x*100+.5),y=math.floor(q.y*100+.5),
            phase=(q.id*97)%256,mask=2^rind.count-1}
        v.chips=paths(v.owner,v.tick,v.x/100,v.y/100,v.phase,v.mask)
        -- A target overlapping the epicentre must first separate from a chip.
        local b=s.balls[3-v.owner]
        v.lastLand=0
        for _,p in ipairs(v.chips) do
            p.clear=gap(b,p.x,p.y)>C.radius+rind.radius
            v.lastLand=max(v.lastLand,p.land)
        end
        s.rinds=s.rinds or {}
        s.rinds[#s.rinds+1]=v
        packRinds(s)
    end
    local function contact(p,b,t,dt)
        local from=t-dt
        local r=C.radius+rind.radius
        local bx,by=b.oldX or b.x,b.oldY or b.y
        local dx,dy=b.x-bx,b.y-by
        if from<p.land then
            -- Sweep each leg in target-relative space. A chord across a
            -- rebound would miss the wall and could hit an unrelated target.
            for j,leg in ipairs(p.legs) do
                local first,last=max(from,leg.start),min(t,leg.stop)
                if last>first then
                    local u=(first-from)/dt
                    local d=(first-leg.start)*rind.speed
                    local ox=leg.x+leg.nx*d-bx-dx*u
                    local oy=leg.y+leg.ny*d-by-dy*u
                    local sx=(leg.nx*rind.speed-dx/dt)*(last-first)
                    local sy=(leg.ny*rind.speed-dy/dt)*(last-first)
                    if p.clear then
                        if line(0,0,ox,oy,sx,sy)<=r then return "flight",leg.nx,leg.ny,j-1 end
                    elseif (ox+sx)^2+(oy+sy)^2>r*r then
                        -- Clear initial overlap before allowing a returning hit.
                        p.clear=true
                    end
                end
            end
            if t<p.land then return end
        end
        local x,y=p.tx,p.ty
        if min(bx,b.x)>x+r or max(bx,b.x)<x-r or min(by,b.y)>y+r or max(by,b.y)<y-r then
            p.clear=true
            return
        end
        local u=max(0,(p.land-from)/dt)
        if p.clear and line(x,y,bx+dx*u,by+dy*u,dx*(1-u),dy*(1-u))<=r then
            local nx,ny=unit(b.x-x,b.y-y)
            return "wall",nx,ny,rind.bounces
        end
        if not p.clear then p.clear=gap(b,x,y)>r end
    end
    local function nearWall(b)
        local x,y=b.oldX or b.x,b.oldY or b.y
        local r=C.radius+rind.radius
        return min(x,b.x,y,b.y)<=r or max(x,b.x)>=W-r or max(y,b.y)>=H-r
    end
    local function rinds(s,dt)
        local changed=false
        for j=#s.rinds,1,-1 do
            local v=s.rinds[j]
            local b=s.balls[3-v.owner]
            if v.lastLand>=s.time-dt or nearWall(b) then
                for k=#v.chips,1,-1 do
                    local p=v.chips[k]
                    if b.hp<=0 then break end
                    local mode,nx,ny,bounces=contact(p,b,s.time,dt)
                    if mode then
                        local e=hit(s,v.owner,rind.damage,"Shard",nx,ny)
                        e.pinned,e.banks=mode=="wall",bounces
                        v.mask=v.mask-p.bit
                        table.remove(v.chips,k)
                        changed=true
                    end
                end
                if v.mask==0 then table.remove(s.rinds,j) end
            end
        end
        if changed then packRinds(s) end
    end

    local function impact(s,q,b,a,splashOnly)
        local t,k,i=s.time,q.k,q.owner
        local nx,ny=q.nx,q.ny
        if k=="Puff" then
            hit(s,i,4,k,nx,ny)
            b.spores=(b.spores or 0)+1
            b.sporeEnd=t+1.8
            if b.spores==3 then b.pop=t+.25 end
        elseif k=="Frost" or k=="Spike" then
            Frost.hit(s,q,b,hit)
        elseif k=="Wyrm" then
            local direct=a<=fire.core
            local e=hit(s,i,direct and fire.direct or fire.graze,k,nx,ny)
            e.direct=direct
            if e.lethal then e.flight,e.drakeX,e.drakeY=t-q.born,q.x,q.y end
            if direct then push(b,nx,ny,18,t) end
        elseif k=="Loop" then
            local n=q.back and 8+2*q.banks or 13+3*q.banks
            local e=hit(s,i,n,k,nx,ny)
            e.banks,e.back=q.banks,q.back
        elseif k=="Husk" then
            local direct=not splashOnly and a<=C.radius+7
            local n=direct and C.plants.Husk.damage or a<=18 and rind.near or a<=34 and rind.far
            if n then
                local e=hit(s,i,n,k,nx,ny)
                e.direct=direct
            end
            if direct and b.hp>0 and not b.drillHeld and not b.drawIn then
                -- A direct coconut carries even an armoured Nut to the first wall.
                -- Only the short-range turn users take the ordinary shove.
                if C.hasTurn(b.kind) then
                    push(b,nx,ny,28,t,true)
                else
                    -- This replaces voluntary movement only until the first
                    -- wall. Cooldowns and shots continue throughout the trip.
                    b.pushEnd,b.smash=nil,nil
                    b.wallRush={nx=nx,ny=ny}
                end
            end
            scatter(s,q)
            cue(s,"scatter",i,q.x,q.y,k,nx,ny)
        end
    end
    Spiral.install(C,cue,hit,push,wall,packRinds,impact)
    local function ground(s,q,b)
        local t,k,i=s.time,q.k,q.owner
        local big=k=="Heart"
        local leaf=big or k=="Leaf"
        local r=big and 18 or k=="Butter" and 23 or 14
        if t+1e-8<q.land then
            local u=(t-q.born)/(q.land-q.born)
            q.x,q.y=q.ox+(q.tx-q.ox)*u,q.oy+(q.ty-q.oy)*u
            return false
        end
        q.x,q.y=q.tx,q.ty
        cue(s,"scatter",i,q.x,q.y,k,q.nx,q.ny)
        if gap(b,q.x,q.y)<=r then
            hit(s,i,big and 25 or leaf and 19 or 15,k,q.nx,q.ny)
            if big then push(b,q.nx,q.ny,14,t)
            elseif k=="Butter" and not b.aegis then b.butterUntil=t+.6 end
        elseif leaf then
            q.land,q.roll,q.left,q.speed=nil,true,big and 66 or 44,big and 132 or 110
            return false
        end
        return true
    end
    -- One swept strip per flight, independent of how many flames are rendered.
    -- Each position cools exactly two seconds after the head passes over it.
    local function igniteTrail(s,q,dt)
        s.fireTrails=s.fireTrails or {}
        local strip={id=q.id,owner=q.owner,x=q.x,y=q.y,nx=q.nx,ny=q.ny,
            born=s.time-dt,length=q.left,hits=0}
        s.fireTrails[#s.fireTrails+1]=strip
        q.laid=true
    end
    -- Clip a target's motion during this tick to both sides, the two ends,
    -- and the advancing front and cooling edge. Fast rolls can cross in one tick.
    local function clip(lo,hi,x,v,bottom,top)
        if abs(v)<1e-9 then
            if x<bottom or x>top then return 1,0 end
            return lo,hi
        end
        local a,b=(bottom-x)/v,(top-x)/v
        return max(lo,min(a,b)),min(hi,max(a,b))
    end
    local function trailContact(z,b,t,dt)
        local x,y=b.oldX-z.x,b.oldY-z.y
        local dx,dy=b.x-b.oldX,b.y-b.oldY
        local along,advance=x*z.nx+y*z.ny,dx*z.nx+dy*z.ny
        local lo,hi=clip(0,1,along,advance,0,z.length)
        if lo>hi then return end
        local half=fire.trailWidth*.5
        lo,hi=clip(lo,hi,x*z.ny-y*z.nx,dx*z.ny-dy*z.nx,-half,half)
        if lo>hi then return end
        lo,hi=clip(lo,hi,t-dt-z.born-along/fire.flight,dt-advance/fire.flight,0,fire.hot-1e-8)
        local ready=z.nextTick or z.born
        if lo<=hi and t-dt+dt*hi+1e-9>=ready then
            return max(ready,t-dt+dt*lo)
        end
    end
    local function trails(s,dt)
        local list=s.fireTrails
        if not list then return end
        for j=#list,1,-1 do
            local z=list[j]
            local b=s.balls[3-z.owner]
            local endAge=s.time-z.born-z.length/fire.flight
            if endAge>=fire.ash then
                table.remove(list,j)
            elseif b.hp>0 and z.hits<fire.ticks and endAge<fire.hot+dt then
                local at=trailContact(z,b,s.time,dt)
                if at then
                    z.nextTick,z.hits=at+fire.interval,z.hits+1
                    local e=hit(s,z.owner,fire.tick,"Scorch",z.nx,z.ny,true)
                    e.dragonId=z.id
                end
            end
        end
        if #list==0 then s.fireTrails=nil end
    end
    local function burstAtWall(s,q,wx,wy,b)
        -- A corner is a single contact. Its inward normal bisects the walls.
        local ix=wx<=wy+1e-7 and (q.nx>0 and -1 or 1) or 0
        local iy=wy<=wx+1e-7 and (q.ny>0 and -1 or 1) or 0
        local nx,ny=unit(ix,iy)
        local blast=cue(s,"scatter",q.owner,q.x,q.y,"DragonBurst",nx,ny)
        blast.dragonId,blast.ax,blast.ay=q.id,q.nx,q.ny
        local dx,dy,d=unit(b.x-q.x,b.y-q.y)
        if b.hp<=0 or d>fire.outer then return end
        local center=d<=fire.inner
        local power=(center and fire.blast or fire.splash)*(q.struck and .5 or 1)
        local e=hit(s,q.owner,power,"DragonBurst",dx,dy)
        e.dragonId,e.direct,e.reduced=q.id,center,q.struck
    end
    local function travel(s,q,dt)
        local t,k,i=s.time,q.k,q.owner
        local b,owner=s.balls[3-i],s.balls[i]
        if k=="Flare" then return breathe(s,q,dt,owner,b) end
        if k=="Wyrm" and not q.laid then igniteTrail(s,q,dt) end
        if q.land then return ground(s,q,b) end
        local loop=k=="Loop"
        if loop and not q.back and (owner.recall or t>=q.born+1 or (q.returnAt and t>=q.returnAt)) then
            q.back,q.speed,q.struck=true,300,nil
            owner.recall=nil
        end
        local len=min(q.left or math.huge,q.speed*dt)
        if q.back then
            local nx,ny,d=unit(owner.x-q.x,owner.y-q.y)
            if d<=len+5 then
                owner.loop,owner.recall,owner.banks=nil,nil,0
                owner.parry,owner.parryEnd=.10+.05*q.banks,t+.45
                cue(s,"scatter",i,owner.x,owner.y,"Catch",nx,ny)
                return true
            end
            q.nx,q.ny=nx,ny
        end
        for _=1,3 do
            local wx,wy=wall(q.x,q.nx,W),wall(q.y,q.ny,H)
            local step=max(0,min(wx,wy,len))
            local x,y=q.x,q.y
            q.x,q.y=clamp(x+q.nx*step,0,W),clamp(y+q.ny*step,0,H)
            if q.left then q.left=q.left-step end
            len=len-step
            local d,u=line(b.x,b.y,x,y,q.x-x,q.y-y)
            if k=="Spike" then
                local ice=s.ice[q.lane or (i==1 and "a" or "b")]
                if ice and ice.id==q.id then ice.dx,ice.dy=q.x-ice.x,q.y-ice.y end
            elseif k=="Wyrm" then
                for key,zone in pairs(s.ice) do
                    if line(q.x,q.y,zone.x,zone.y,zone.dx,zone.dy)<20 then s.ice[key]=nil end
                end
            end
            local r=C.radius+(k=="Spike" and 5.58 or k=="Husk" and 7 or q.roll and 6 or loop and 5 or 4)
            if k=="Wyrm" then
                -- The head strikes first. A wingtip cannot hit a target behind the dragon.
                local along=(b.x-x)*q.nx+(b.y-y)*q.ny
                d=abs((b.x-x)*q.ny-(b.y-y)*q.nx)
                r=along>=-6 and along<=step+14 and fire.wing or -1
            end
            if b.mirror and not q.struck then C.touchMirror(s,q,b,x,y,q.x-x,q.y-y,r) end
            if not q.struck and d<=r then
                if q.roll then
                    hit(s,i,k=="Heart" and 16 or 10,k,q.nx,q.ny)
                    cue(s,"scatter",i,q.x,q.y,k,q.nx,q.ny)
                    return true
                end
                if k=="Husk" then q.x,q.y=x+(q.x-x)*u,y+(q.y-y)*u end
                impact(s,q,b,d)
                q.struck=true
                if not loop and k~="Spike" and k~="Wyrm" then return true end
            end
            if k=="Wyrm" and (q.left<1e-7 or step+1e-7>=min(wx,wy)) then
                burstAtWall(s,q,wx,wy,b)
                return true
            end
            if k~="Wyrm" and q.left and q.left<.0001 then
                cue(s,"scatter",i,q.x,q.y,k,q.nx,q.ny)
                return true
            end
            if step+1e-7<min(wx,wy) then break end
            if k=="Frost" or k=="Spike" then
                -- A rendering cue only, emitted after the true wall test. A normal
                -- projectile consumed by a fighter never reaches this branch.
                local edge=cue(s,"mirror",i,q.x,q.y,"PrismWall",q.nx,q.ny)
                edge.spike=k=="Spike"
                return true
            end
            if k=="Husk" then impact(s,q,b,gap(b,q.x,q.y)) return true end
            if loop and not q.back then
                if q.banks>=2 then owner.recall=true break end
                q.banks=q.banks+1
                owner.banks=q.banks
                if q.banks==2 then q.returnAt=t+.25 end
            elseif q.roll and not q.reflected then q.reflected=true
            else return true end
            if wx<=wy+1e-7 then q.nx=-q.nx end
            if wy<=wx+1e-7 then q.ny=-q.ny end
            cue(s,"scatter",i,q.x,q.y,k,q.nx,q.ny)
            if len<=1e-7 then break end
        end
        return false
    end
    function Garden.fly(s,dt)
        for i,b in ipairs(s.balls) do
            if b.drill and b.drill.phase=="flight" then Spiral.fly(s,i,b.drill,dt) end
        end
        if s.rinds then rinds(s,dt) end
        local n=1
        while n<=#s.buds do
            local advance=s.buds[n].k=="FirePea" and Fire.travel or travel
            if advance(s,s.buds[n],dt) then table.remove(s.buds,n) else n=n+1 end
        end
        trails(s,dt)
        Frost.resolve(s,hit)
        Frost.decay(s)
        if s.serpents then Serpent.step(s,dt) end
    end
    function Garden.status(s,b,i,dt)
        local t=s.time
        local a=s.balls[3-i]
        if b.parryEnd and t>=b.parryEnd then b.parry,b.parryEnd=nil,nil end
        if b.spores and b.pop and t>=b.pop then
            b.spores,b.pop,b.sporeEnd=nil,nil,nil
            local dx,dy=unit(b.x-a.x,b.y-a.y)
            hit(s,3-i,6,"Pop",dx,dy,true)
            a.swift=t+.65
        end
        if b.sporeEnd and t>b.sporeEnd then b.spores,b.sporeEnd=nil,nil end
        local burn=b.burn
        if burn then
            if t+1e-8>=burn.at and burn.at<=burn.ends+1e-8 then
                hit(s,3-i,fire.tick,"Ember",1,0,true)
                burn.at=burn.at+1
            end
            if t+1e-8>=burn.ends then b.burn=nil end
        end
        for _,key in ipairs({"butterUntil","snowUntil","frozen","swift","follow"}) do
            if b[key] and t+1e-8>=b[key] then b[key]=nil end
        end
        local rate=b.butterUntil and .6 or b.snowUntil and .85 or 1
        for id,ice in pairs(s.ice) do
            if ice.ends<t then s.ice[id]=nil
            elseif not b.aegis and ice.owner~=i and line(b.x,b.y,ice.x,ice.y,ice.dx,ice.dy)<=8 then b.frostStep=t+.3 end
        end
        if not b.aegis and (b.frost or (b.frostStep or 0)>t) then
            local profile=C.frostProfile(a)
            if (b.frostStep or 0)>t then rate=min(profile.trackRate,rate) end
            if b.frost then rate=min(rate,1-profile.slow*b.frost) end
        end
        if b.inJuice then rate=min(rate,C.melon.rate)/C.melon.rate end
        if b.swift then rate=rate*1.1 end
        if b.drillSlow then
            if t>b.drillSlow+1e-8 then b.drillSlow=nil else rate=rate*C.spiral.rate end
        end
        rate=rate*Fire.status(s,b,dt)
        local scale=rate/(b.pace or 1)
        if scale~=1 then
            b.vx,b.vy=b.vx*scale,b.vy*scale
            if b.stunVX then b.stunVX,b.stunVY=b.stunVX*scale,b.stunVY*scale end
            b.pace=rate
        end
        if b.stunUntil or b.drillHeld then
            if b.strikeAt then b.strikeAt=b.strikeAt+dt end
            if b.wind then b.wind=b.wind+dt end
        end
        if b.dashEnd and (b.stunUntil or t+1e-7>=b.dashEnd or gap(b,a.x,a.y)<=22) then
            local m=65/240
            b.vx,b.vy=b.vx*m,b.vy*m
            if b.stunVX then b.stunVX,b.stunVY=b.stunVX*m,b.stunVY*m end
            b.dashEnd=nil
        end
    end
    Garden.finishFire=Fire.finish
    Garden.fireRail=Fire.rail
    function Garden.motion(s,b,i,dt)
        if b.drillHeld then return Spiral.move(s,b,i) end
        if b.drawIn then return Spiral.drawIn(s,b,i) end
        if b.drill and b.drill.braced and s.time<=b.drill.braced+1e-7 then return true end
        if b.wallRush then
            local nx,ny=b.wallRush.nx,b.wallRush.ny
            local r=C.radius
            local wx=wall(b.x-r,nx,W-2*r)
            local wy=wall(b.y-r,ny,H-2*r)
            local travel=rind.knockSpeed*dt
            local d=max(0,min(wx,wy,travel))
            b.x,b.y=b.x+nx*d,b.y+ny*d
            if min(wx,wy)<=travel+1e-7 then
                if wx<=wy+1e-7 then
                    b.x=nx>0 and W-r or r
                    b.vx=nx>0 and -abs(b.vx) or abs(b.vx)
                end
                if wy<=wx+1e-7 then
                    b.y=ny>0 and H-r or r
                    b.vy=ny>0 and -abs(b.vy) or abs(b.vy)
                end
                b.wallRush=nil
                hit(s,3-i,10,"Crush",nx,ny)
            end
            return true
        end
        if b.stunUntil then return end
        if b.fireKick then Fire.recoil(b,dt) end
        if b.follow then
            local other=s.balls[3-i]
            local x,y,d=unit(other.x-b.x,other.y-b.y)
            local step=min(45*dt,max(0,d-19))
            b.x,b.y=b.x+x*step,b.y+y*step
        end
        if b.pushEnd then
            local f=min(dt,max(0,b.pushEnd-s.time+dt))
            b.x,b.y=b.x+b.pushX*f,b.y+b.pushY*f
            local r=C.radius
            if b.x<=r or b.x>=W-r or b.y<=r or b.y>=H-r then
                if b.smash then hit(s,3-i,10,"Crush",b.pushX*.00643,b.pushY*.00643) end
                b.pushEnd=nil
            elseif s.time>=b.pushEnd then b.pushEnd=nil end
        end
    end
end
return Garden
