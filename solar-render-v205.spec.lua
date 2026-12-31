-- FirePeaFX branch tests. Reuses court-view.spec.lua transform doubles.
math.atan2=math.atan2 or math.atan
local Combat = dofile("src/Combat.luau")
local clock = 1
local function vec(x,y,z)
    local p = {X=x,Y=y,Z=z}
    function p:Lerp(b,t) return self+(b-self)*t end
    function p:Cross(q)return vec(self.Y*q.Z-self.Z*q.Y,self.Z*q.X-self.X*q.Z,self.X*q.Y-self.Y*q.X) end
    return setmetatable(p,{
        __add=function(a,b)return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end,
        __div=function(a,b)return a*(1/b) end,
        __unm=function(a)return vec(-a.X,-a.Y,-a.Z)end,
        __sub=function(a,b)return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end,
        __mul=function(a,b)
            if type(a)=="number" then return b*a end
            if type(b)=="table" then return vec(a.X*b.X,a.Y*b.Y,a.Z*b.Z) end
            return vec(a.X*b,a.Y*b,a.Z*b)
        end,
        __index=function(a,k)
            if k=="Magnitude" then return math.sqrt(a.X^2+a.Y^2+a.Z^2) end
            if k=="Unit" then return a*(1/math.sqrt(a.X^2+a.Y^2+a.Z^2)) end
        end})
end
local function frame(x,y,z,r)
    if x==nil then return frame(0,0,0) end
    if type(x)=="table" then return frame(x.X,x.Y,x.Z) end
    local cf={X=x,Y=y,Z=z,r=r or {1,0,0,0,1,0,0,0,1},Lerp=function(_,b)return b end}
    function cf:PointToWorldSpace(v)return self:VectorToWorldSpace(v)+self.Position end
    function cf:PointToObjectSpace(p) return self:VectorToObjectSpace(p-self.Position) end
    function cf:VectorToObjectSpace(v)
        local a=self.r
        local function dot(i) return a[i]*v.X+a[i+3]*v.Y+a[i+6]*v.Z end
        return vec(dot(1),dot(2),dot(3))
    end
    function cf:VectorToWorldSpace(v)
        local a=self.r
        local function dot(i) return a[i]*v.X+a[i+1]*v.Y+a[i+2]*v.Z end
        return vec(dot(1),dot(4),dot(7))
    end
    return setmetatable(cf,{
        __index=function(a,k) if k=="XVector" then return vec(a.r[1],a.r[4],a.r[7]) elseif k=="ZVector" then return vec(a.r[3],a.r[6],a.r[9]) elseif k=="Rotation" then return frame(0,0,0,a.r) elseif k=="Position" then return vec(a.X,a.Y,a.Z) end end,
        __mul=function(a,b)
            local A,B,R=a.r,b.r,{}
            local function row(i,x,y,z) return A[i]*x+A[i+1]*y+A[i+2]*z end
            for i=1,9,3 do
                for j=1,3 do R[i+j-1]=row(i,B[j],B[j+3],B[j+6]) end
            end
            return frame(a.X+row(1,b.X,b.Y,b.Z),a.Y+row(4,b.X,b.Y,b.Z),a.Z+row(7,b.X,b.Y,b.Z),R)
        end,
        __add=function(a,b)return frame(a.X+b.X,a.Y+b.Y,a.Z+b.Z,a.r)end})
end
local function angles(x,y,z)
    local c,s=math.cos,math.sin
    return frame(0,0,0,{1,0,0,0,c(x),-s(x),0,s(x),c(x)})
        *frame(0,0,0,{c(y),0,s(y),0,1,0,-s(y),0,c(y)})
        *frame(0,0,0,{c(z),-s(z),0,s(z),c(z),0,0,0,1})
end
local function basis(p,x,y,z)
    return frame(p.X,p.Y,p.Z,{x.X,y.X,z.X,x.Y,y.Y,z.Y,x.Z,y.Z,z.Z})
end
local function look(p,z)
    local back=(p-z).Unit
    local x0=math.abs(back.Y)<.997 and vec(0,1,0) or vec(0,0,1)
    local x=x0:Cross(back).Unit
    return basis(p,x,back:Cross(x),back)
end
local signal={new=function(...)return {...} end}
local Flight={sprite=function()return{face={}}end,glow=function()end}
local env={Vector3={new=vec},CFrame={new=frame,Angles=angles,fromMatrix=basis,lookAt=look},
    Color3={fromRGB=vec},NumberSequence=signal,NumberSequenceKeypoint=signal,ColorSequence=signal,
    Instance={new=function(name)return {Name=name} end},require=function()return Flight end}
env.game={GetService=function()return {WaitForChild=function()end}end}
setmetatable(env,{__index=_G})
local function point(s,x,y,h) return vec(x*s.field.scale,h,y*s.field.scale) end
local function valid(p) return math.abs(p.X)<1e3 and math.abs(p.Y)<1e3 and math.abs(p.Z)<1e3 end
local counts,beamNames,sounds={},{},{}
local function place(s,key,cf,size,c,a)
    assert(valid(cf.Position) and valid(size) and valid(c) and a==a,key)
    counts[key]=(counts[key] or 0)+1
end
local Display={reduce=false,peak=1,trail=1}
local Audio={play=function(s,id) sounds[id]=(sounds[id] or 0)+1 end}
local FX=assert(loadfile("src/FirePeaFX.luau","t",env))()(Combat,Audio,Display,point,place)
local function check(s)
    local pool=s.seeds
    assert((pool.sunN or 0)<=(pool.light and 16 or 46))
    for i=1,pool.sunN or 0 do
        local q=pool.sunLines[i]
        assert(valid(q.p.CFrame.Position) and valid(q.z.CFrame.Position))
        assert(q.beam.Width0>0 and q.beam.Width1>0)
        beamNames[q.beam.Name]=true
    end
    FX.finish(pool)
end
-- Simulate real marked players instead of assigning flags, then sample every moving frame.
local function markedMotion(kind,frames)
    local v=Combat.startDuel({"FirePea",kind},{0,math.pi},nil,{true,true})
    local a,b=table.unpack(v.balls)
    a.x,a.y,b.x,b.y=50,80,170,80
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    a.nextShot,b.nextShot=0,math.huge
    assert(Combat.fireControl(v,1,"manual") and Combat.special(v,1,0))
    local function advance(n) for i=1,n do Combat.step(v,1/60) end end
    advance(frames)
    local expected=frames==46 and 1 or frames==58 and 2 or 3
    assert(b.sunRings==expected)
    local active=b.sunRings
    if kind=="Nut" then assert(Combat.bowl(v,2,math.pi*.5))
    else
        b.nextShot=0
        assert(Combat.fireControl(v,2,"manual") and Combat.fireControl(v,2,"down"))
        advance(123)
        assert(Combat.fireControl(v,2,"up"))
    end
    local scenes={}
    for j=1,3 do
        scenes[j]={field={x=0,y=0,z=0,scale=Combat.studsPerUnit},phase=j==3 and "observe" or "fight",
            seat=({1,2})[j],seeds={root={},light=j>1},actors={{},{}}}
    end
    local n=0
    for k=1,58 do
        advance(1)
        assert(b.sunRings==active)
        local moving=b.rollUntil or b.fireKick
        if moving then n=n+1 end
        for _,s in ipairs(scenes) do
            counts={}
            for i,u in ipairs(s.actors) do u.now=point(s,v.balls[i].x,v.balls[i].y,0) end
            FX.draw(s,v,v.time,0,v.time)
            assert((counts.SolarDrag or 0)==(moving and 2 or 0),"Missing or stale drag")
            assert(counts["SolarBoundary"..b.sunRings],"Missing boundary")
            check(s)
        end
    end
    assert(n>5)
    print("PASS marked",kind,expected,n,"frames per view")
end
markedMotion("Nut",46)
markedMotion("Nut",58)
markedMotion("Nut",90)
markedMotion("FirePea",90)

local function fire(mode,x,aim,stage)
    local s={field={x=0,y=0,z=0,scale=Combat.studsPerUnit},phase="fight",seat=1,seeds={root={},light=mode},actors={{},{}}}
    local now=12.71
    local v=Combat.startDuel({"FirePea","Pea"},{0,math.pi})
    local a,b=table.unpack(v.balls)
    a.x,a.y,b.x,b.y=x,80,143,17
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    a.nextShot,b.nextShot=0,math.huge
    local u=s.actors[1]
    u.solarHead=frame(x,2.3,80)
    u.solarPort=u.solarHead.Position
    Display.reduce=mode
    Combat.fireControl(v,1,"manual")
    a.aim=aim
    Combat.fireControl(v,1,"down")
    local hold=({5,62,123})[stage]
    local marked={}
    for tick=1,hold+99 do
        if tick==hold+1 then Combat.fireControl(v,1,"up") end
        Combat.step(v,1/60)
        now=now+1/60
        FX.draw(s,v,v.time,0,now)
        check(s)
        for _,e in ipairs(v.events) do
            if e.fx=="FirePea" and not marked[e.id] then
                marked[e.id]=true
                local item
                FX.event(s,e,now,true,function()end,function(_,event,t,d)
                    item={e=event,at=t,life=d}
                    return item
                end)
                if item then
                    for _,age in ipairs({0,.013,.037,.121,.233,item.life-.001}) do
                        if age<item.life then FX.burst(s,item,age) check(s) end
                    end
                end
            end
        end
    end
    for i=1,2 do FX.finish(s.seeds) end
    for _,q in ipairs(s.seeds.sunLines) do assert(q.beam.Enabled==false) end
end
for _,light in ipairs({true,false}) do
    for _,x in ipairs({Combat.radius+.24,Combat.width-Combat.radius-.24}) do
        fire(light,x,0,3)
    end
    for stage=1,3 do fire(light,47,math.atan2(17-80,143-47),stage) end
end
for _,key in ipairs({"EmberSpear","RollingShell","BlastTongue","PlumeTear","SunRibbon","BankTrace","DetachedEmber","MoltenSpine"}) do assert(beamNames[key],key) end
for _,key in ipairs({"sunRush","sunBank1","sunHit1","sunHit2","sunHit3","sunFire1","sunFire2","sunFire3"}) do assert(sounds[key],key) end
assert(counts.BurnFleck and counts.RailCompression and counts.WhiteLance)
print("PASS real FX draw, channels, normal and sparse, point-blank banks, near wall kick, beam cleanup, direct hits")

-- Cover multiple simultaneous seals and the two players' separate audio mix.
do
    local first=vec(11,0,6)
    local second=vec(22,0,9)
    local s={field={x=0,y=0,z=0,scale=Combat.studsPerUnit},phase="fight",seat=1,
        seeds={root={}},actors={{now=first},{now=second}}}
    local v={balls={{kind="FirePea"},{kind="FirePea"}}}
    local seen,n,cues={},0,{}
    local function sample(_,key,cf,size,c,alpha)
        assert(valid(cf.Position) and valid(size) and valid(c) and alpha==alpha,key)
        n=n+1
        local index=tonumber(key:match("^SolarBoundary(%d)$"))
        if index then
            local p=cf.Position
            local function distance(origin)
                return math.sqrt((p.X-origin.X)^2+(p.Z-origin.Z)^2)
            end
            local d=math.min(distance(first),distance(second))
            assert(math.abs(d-Combat.firePea.rings[index]*s.field.scale)<1e-5,"boundary mismatch")
        end
        seen[key]=(seen[key] or 0)+1
    end
    local A={play=function(_,id,t,g,pitch,channel)
        assert(g>0 and g<=1 and pitch>0)
        cues[id]=(cues[id] or 0)+1
    end}
    local render=assert(loadfile("src/FirePeaFX.luau","t",env))()(Combat,A,Display,point,sample)
    for _,thin in ipairs({false,true}) do
        Display.reduce=thin
        s.seeds.light=thin
        for seats=1,2 do
            for j=1,3 do
                for i=1,seats do v.balls[i].sunRings=j end
                for _,time in ipairs({2.01,7.88,8.01,89.99,90.01}) do
                    seen,n={},0
                    if time>90 then for i=1,seats do v.balls[i].sunRings=nil end end
                    render.draw(s,v,time,0,time)
                    if time<90 then
                        assert(seen.SolarRay==12*seats and seen["SolarBoundary"..j])
                        assert(not seen["SolarBoundary"..(j+1)])
                        assert(n<(thin and 315 or 454),tostring(n))
                        if j==3 and time==2.01 then print("rings",seats,thin,n) end
                    else assert(not seen.SolarRay) end
                    check(s)
                end
                for _,b in ipairs(v.balls) do b.sunRings=nil end
            end
        end
        -- Ring remains on the true actor. Only its caster gets the inward ticks.
        v.balls[2]={kind="Frost",mirror={x=122,y=12},echo={x=148,y=88},sunRings=2}
        for seat=1,3 do
            s.seat=seat<3 and seat or nil
            s.phase=seat==3 and "observe" or "fight"
            n,seen=0,{}
            render.draw(s,v,45,0,45)
            assert(seen.SolarBoundary2 and (seen.SolarReveal or 0)==(seat==1 and 6 or 0))
        end
        s.seat,s.phase=1,"fight"
        v.balls[2].mirror,v.balls[2].echo=nil,nil
        n,seen=0,{}
        render.draw(s,v,89.99,0,89.99)
        assert(seen.SolarBoundary2 and not seen.SolarReveal)
        v.balls[2]={kind="FirePea"}
        print("PASS visible Frost mark, private center, global lifetime, reduced",thin)
        for _,t in ipairs({-.35,-.08,0,.071,.135,.45,.86,.91,1.07,1.15,1.29}) do
            n,seen=0,{}
            render.finale(s,{b=second,axis=vec(1,0,0),t=t+1,sunAt=1,sunMode={rings=3,mode="pierce"}})
            if t<.22 then assert(seen.SolarRay==12) end
            if t==.135 then assert(seen.CoronaFragment==6 and seen.ImpactSliver and seen.CharShard,"missing finisher") end
            if t==.91 then assert(seen.ScorchedEarth and not seen.CoronaFragment,"stale or missing embers") end
            if t>=1.14 then assert(n==0,"stale finisher") end
            check(s)
        end
    end
    local function ev(tab)
        tab.id,tab.stage,tab.nx,tab.ny,tab.x,tab.y=53,3,1,0,74,58
        local item
        render.event(s,tab,2.45,true,function()end,function(_,e,t,d)item={e=e,at=t,life=d};return item end)
        render.burst(s,item,.021)
        check(s)
    end
    for i=1,3 do
        s.seat=i~=3 and i or nil
        cues={}
        ev({kind="bloom",seat=1,solar=true})
        ev({kind="hit",seat=2,solar=true,direct=true,rings=1})
        ev({kind="bank",seat=1,inX=-1,inY=0,reach=4,rad=3,banks=1})
        ev({kind="hit",seat=2,contact="pierce",banks=3,direct=true})
        if i==1 then assert(cues.sunSalvo==1 and cues.sunBank1==1)
        else assert(not cues.sunSalvo and not cues.sunBank1) end
        if i~=3 then assert(cues.sunSeal==1 and cues.sunHit3==1 and cues.sunBreach==1)
        else assert(not next(cues)) end
    end
    local state=Combat.startDuel({"FirePea","Pea"},{0,math.pi})
    local a,b=table.unpack(state.balls)
    a.x,a.y,a.vx,a.vy=57,77,0,0
    b.x,b.y,b.vx,b.vy=119,77,0,0
    a.nextShot,b.nextShot=0,math.huge
    local found=false
    for frame=1,45 do
        Combat.step(state,1/60)
        for _,e in ipairs(state.events) do
            if e.fx=="FirePea" and e.kind=="hit" and e.direct then
                assert(math.abs(e.touchX-(b.x-Combat.radius))<.0001 and math.abs(e.touchY-b.y)<.0001)
                found=true
            end
        end
    end
    assert(found)
    print("PASS V205 1/2/3 annuli, 6 rays/owner, match end, duel, spectator, audio roles, surface, finale")
end

