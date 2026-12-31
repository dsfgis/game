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
    local hold=({5,38,75})[stage]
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
