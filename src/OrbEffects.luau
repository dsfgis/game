-- Ordinary stock is cosmetic. The empowered orbit uses the server's curve.
local Combat=require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"))
local Display=require(game:GetService("ReplicatedStorage"):WaitForChild("DisplaySettings"))
local Orbs={}
local vec,move,turn,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,pi,sqrt=math.sin,math.cos,math.pi,math.sqrt
local sky,blue,white=rgb(98,211,245),rgb(49,109,243),rgb(167,211,236)
local kinds={"thunder","flame","ice"}
local hues={
    thunder={rgb(157,62,255),rgb(229,177,255),rgb(92,55,230)},
    flame={rgb(248,102,39),rgb(250,194,102),rgb(219,72,42)},
    ice={rgb(86,204,243),rgb(174,230,246),rgb(26,118,250)}
}
local function group(root,name)
    local g=Instance.new("Folder")
    g.Name,g.Parent=name,root
    return {root=g,n=0}
end
local function clamp(t) return math.max(0,math.min(t,1)) end

-- Reuse each piece for its entire life. A ball can have a shorter trail
-- when first summoned or just after a correction to its world position.
local function piece(pool,name,cf,x,y,z,c,alpha,round)
    local i=pool.n+1
    pool.n=i
    local p=pool[i]
    if not p then
        p=Instance.new("Part")
        p.Name=name
        p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
        p.Material=name=="StaticDrop" and Enum.Material.SmoothPlastic or Enum.Material.Neon
        if round then p.Shape=Enum.PartType.Ball end
        pool[i]=p
        p.Parent=pool.root
    end
    p.Size,p.CFrame,p.Color=vec(x,y,z),cf,c
    local opacity=name=="Core" and 1 or Display.trail
    p.Transparency=1-(1-clamp(alpha))*opacity
end
local function finish(pool)
    for j=pool.n+1,#pool do pool[j].Transparency=1 end
    pool.n=0
end
local function stroke(pool,name,a,b,w,c,alpha)
    local d=b-a
    local xz=d.X*d.X+d.Z*d.Z
    local length=sqrt(xz+d.Y*d.Y)
    local cf=move((a+b)*.5)*turn(0,-math.atan2(d.Z,d.X),0)*turn(0,0,math.atan2(d.Y,sqrt(xz)))
    piece(pool,name,cf,length+w*.36,w,w,c,alpha)
end
local function seal(pool,pos,t)
    local radius=2.44*(1-(1-clamp(t/.32))^3)+.28*t
    local fade=clamp((t-.45)/.51)
    local base=move(pos)*move(0,.118,0)
    for j=0,29 do
        local frame=base*turn(0,j*pi/15+.46*t,0)
        piece(pool,"OuterRune",frame*move(radius,0,0),.074,.038,radius*.21,blue,.09+fade)
        piece(pool,"InnerRune",frame*move(radius*.83,.01,0),.047,.036,radius*.166,sky,.07+fade)
    end
    for j=0,5 do
        local a=j*pi/3-t*.84
        local axis=base*turn(0,a,0)
        local tip=axis*move(radius*.91,.04,0)
        local edge=base*turn(0,a+2*pi/3,0)*move(radius*.91,.04,0)
        stroke(pool,"Sigil",tip.Position,edge.Position,.052,sky,.12+fade)
        piece(pool,"Star",tip*turn(0,pi/4,0),.245,.046,.245,white,fade)
        local rise=clamp(t*1.6-j%3*.067)
        local h=3.9*math.sin(pi*rise)
        piece(pool,"Ray",axis*move(radius*.76,.05+h*.5,0),.075,.04+h,.075,sky,.33+fade)
        piece(pool,"Spark",axis*move(radius*.74,3.65*rise,0)*turn(.66,t*4,.78),.16,.16,.16,white,fade+rise^4)
    end
    finish(pool)
end

-- Interpolate a short polyline in world space. The ribbons follow the
-- turns actually taken on the lawn, independent of aim or shell rotation.
local function ribbon(pool,history,now,pos,width,color,span,count)
    local last=history[1]
    if last then
        local d=last.pos-pos
        if d.X^2+d.Y^2+d.Z^2>16 or now-last.t>.18 then
            for j=#history,1,-1 do history[j]=nil end
        end
    end
    if not history[1] or now>history[1].t then table.insert(history,1,{pos=pos,t=now}) end
    count=Display.count(count)
    local a,index=pos,2
    for j=1,count do
        local when=now-span*j/count
        while history[index] and history[index].t>when do index=index+1 end
        if not history[index] then break end
        local hi,lo=history[index-1],history[index]
        local b=hi.pos:Lerp(lo.pos,(hi.t-when)/(hi.t-lo.t))
        local f=(j-1)/count
        stroke(pool,"OrbTrail",a,b,width*(1-f),color,.095+.86*f)
        a=b
    end
    while #history>2 and history[#history-1].t<now-.28 do table.remove(history) end
end

local function orbit(ball,unit,pos,now,t,index)
    local id=kinds[index]
    local colors=hues[id]
    local grow=clamp(t/.25)
    local d=.58*grow*(1+.056*sin(now*6+index))
    -- Keep one visual per element even when several copies are stored.
    local gained=unit.orbPulse and unit.orbPulse[id]
    if gained and not Display.reduce and now-gained<.22 then
        d=d*(1+.32*sin(pi*clamp((now-gained)/.22)))
    end
    local a=unit.orbitPhase+(index-1)*2*pi/3
    -- Tilt the orbit towards the elevated duel camera. The far arc clears
    -- the crown and the near arc dips below the face.
    local offset=vec(cos(a)*2.17,-.82*sin(a)+.11*sin(2*a+now*2.1),sin(a)*2.09)
    local center=pos+vec(0,1.65-.64*(1-grow),0)+offset*(.71+.29*grow)
    local cf=move(center)
    piece(ball,"Core",cf,d,d,d,colors[1],0,true)
    piece(ball,"Aura",cf,d*1.49,d*1.49,d*1.49,colors[1],.76,true)
    local glint=cf*move(-d*.24,d*.355,d*.162)
    piece(ball,"Glint",glint,d*.39,d*.39,d*.39,colors[2],.03,true)
    if id=="thunder" then
        local p=cf*move(d*.12,d*.56,d*.24)
        for _,o in ipairs({{-.18,.31},{.14,.31},{-.12,.025}}) do
            local q=cf*move(o[1]*d,o[2]*d,d*.74-o[2]*d*.67)
            stroke(ball,"Volt",p.Position,q.Position,.067,white,.03)
            p=q
        end
    elseif id=="ice" then
        for i=1,3 do
            piece(ball,"Crystal",cf*turn(0,now*2+i*pi/3,.75),d*.19,d*1.31,d*.19,colors[2],.13)
        end
    else
        for i=1,3 do
            local h=d*(.66+.22*sin(now*17+i))
            local flame=cf*move((i-2)*d*.22,h*.57,0)*turn(.45,now*.37,.66)
            piece(ball,"Cinder",flame,d*.29,h,d*.27,i==2 and colors[2] or colors[1],.08)
        end
    end
    local r=unit.rig
    ribbon(ball,ball.path,now,center,d*.59,colors[1],unit.bowling and .235 or .174,9)
    if r.dirX and r.weight>.08 and not unit.stunned then
        local side=(index-2)*.59
        local below=pos+vec(-r.dirZ*side,.35+math.abs(side)*.52,r.dirX*side)
        ribbon(ball,ball.wake,now,below,(unit.bowling and .27 or .15)*r.weight,colors[3],unit.bowling and .18 or .13,6)
    elseif #ball.wake>0 then ball.wake={} end
    finish(ball)
end

-- Lit cores keep the true contact diameter even at minimum trail quality.
-- All accessory geometry sits in the same reusable per-element pool.
local function empowered(ball,unit,pos,now,index)
    local g=unit.aegis
    local time=unit.orbitTime or unit.matchAge
    local x,y,r,a=Combat.aegisOffset(g,index,time)
    local id=kinds[index]
    local colors=hues[id]
    local k=unit.orbitScale
    local d=r*k*2
    local power=g.bonus/Combat.nut.aegis.cap
    local locked=unit.aegisLocked
    local ready=not locked and time>=g.charges[index] and time>=g.ready
    local flash=unit.aegisHit
    local t=flash and flash.id==id and now-flash.at or 1
    local pop=Display.reduce and 0 or 1-clamp(t/.22)
    local center=pos+vec(x*k,1.53-.23*sin(a),y*k)
    local cf=move(center)
    local dir=vec(-sin(a),0,cos(a))
    local cross=vec(cos(a),0,sin(a))
    local up=vec(0,1,0)
    local core=locked and rgb(116,133,161) or ready and colors[1] or colors[3]
    local light=colors[2]
    local wave=Display.reduce and 0 or sin(now*7+index)
    local halo=d*(1.24+.23*power+.36*pop+.035*wave)
    piece(ball,"Core",cf,d,d,d,core,ready and .06 or .39,true)
    piece(ball,"Aura",cf,halo,halo,halo,colors[1],ready and .79-.16*power or .93,true)
    local seed=d*(.55+.22*power+.15*pop)
    piece(ball,"Heart",cf,seed,seed,seed,light,.03,true)
    local glint=cf*move(-.17*d,.37*d,.285*d)
    piece(ball,"Glint",glint,.22*d,.22*d,.22*d,white,.02,true)
    local floor=move(pos+vec(x*k,.066,y*k))*turn(0,-a,0)
    piece(ball,"FootLight",floor,d*1.06,.045,d*1.08,colors[3],ready and .68 or .9,true)
    local speed=Display.reduce and 1.1 or 4.6
    if id=="thunder" then
        -- Broken lightning braids, each with its own changing jagged edge.
        for side=-1,1,2 do
            local prev=center+dir*(.49*d)
            for j=1,6 do
                local u=j/6
                local amp=.52+.13*sin(j*5+math.floor(now*speed*3))
                local angle=a+side*.85+u*2.45
                local p=center+dir*((.49-u*1.24)*d)+(up*sin(angle)+cross*cos(angle))*(side*amp*d*sin(pi*u))
                stroke(ball,"Fork",prev,p,d*(.063-.033*u),j%2==0 and white or light,locked and .77 or .035)
                prev=p
            end
        end
    elseif id=="ice" then
        -- A rotating six-point crystal with short lateral facets.
        for j=1,6 do
            local face=cf*turn(0,-a,0)*turn(0,0,j*pi/3+now*speed*.5)
            local tip=face*move(d*.49,0,0)*turn(pi/4,0,0)
            piece(ball,"FrostSpire",tip,.52*d,.113*d,.113*d,light,.09)
            piece(ball,"Facet",tip*turn(0,0,.78),.224*d,.184*d,.18*d,colors[3],.15)
        end
    else
        -- Comet tongues stream away from the tangent, not the camera.
        for j=1,5 do
            local f=now*speed+j*2*pi/5
            local h=d*(.82+.22*sin(f*3))
            local p=center+(up*sin(f)+cross*cos(f))*(d*.34)
            local q=p-dir*h+up*(d*.35)
            stroke(ball,"Plume",p,q,d*.242,colors[1],.12)
            stroke(ball,"Ember",q,q-dir*(.35*d)+up*(.17*d),d*.114,light,.11)
        end
    end
    for j=1,3 do
        local f=j*2*pi/3+now*speed
        local q=center+(cross*cos(f)+up*sin(f))*(d*(.62+.33*pop))
        local w=d*(.046+.082*power+.071*pop)
        piece(ball,"ChargeSpark",move(q)*turn(f,.72,f),w,w,w,light,ready and .04 or .74)
    end
    local span=Display.reduce and .105 or .236
    ribbon(ball,ball.path,now,center,d*.46,colors[3],span,11)
    ribbon(ball,ball.wake,now,center+cross*(d*.28)+up*(d*.15),d*.14,light,span*1.17,9)
    finish(ball)
end

-- Keep the stun readable after the splash without drawing across the eyes.
-- Pairs of charged droplets hover just outside the camera-facing silhouette.
local function electrify(pool,pos,now,nut)
    local cam=workspace.CurrentCamera
    local face=cam and cam.CFrame.Rotation or turn(0,0,0)
    local base=move(pos+vec(0,nut and 1.52 or 1.84,0))*face
    local speed=Display.reduce and 2 or 6.2
    for i=1,Display.count(7) do
        local phase=now*speed+i*2.4
        local a=2.4*i+.17*sin(phase*.56)
        local radius=(nut and 1.62 or 1.94)+.14*sin(phase)
        local pivot=base*turn(0,0,a)*move(radius,0,.18)
        local size=.205+.04*cos(phase)
        piece(pool,"StaticDrop",pivot,size,size,size,hues.thunder[1],.035,true)
        local bead=pivot*move(.135+.07*sin(phase),.15+.055*cos(phase),.074)
        piece(pool,"StaticDrop",bead,size*.59,size*.59,size*.59,i%2==0 and sky or hues.thunder[2],.105,true)
    end
    finish(pool)
end

function Orbs.draw(unit,pos,now,dt)
    if unit.stunned and (not unit.finished or unit.finishAt and now-unit.finishAt<.25) then
        unit.shockFX=unit.shockFX or group(unit.root,"Paralysis")
        electrify(unit.shockFX,pos,now,unit.kind=="Nut")
    elseif unit.shockFX then
        unit.shockFX.root:Destroy()
        unit.shockFX=nil
    end
    if unit.kind~="Nut" then return end
    if not unit.orbitStart then
        unit.orbitStart=now
        unit.orbitPhase=0
        unit.orbit={}
        if (unit.matchAge or 0)<.32 then
            unit.seal=group(unit.root,"BlueSeal")
        else
            -- A spectator joining an ongoing duel sees only surviving orbs.
            unit.orbitStart=now-1
        end
    end
    local age=now-unit.orbitStart
    if unit.seal then
        if age>=.96 or unit.finished then unit.seal.root:Destroy() unit.seal=nil
        else seal(unit.seal,pos,age) end
    end
    unit.orbitPhase=unit.orbitPhase+dt*(unit.bowling and 5.75 or 2.65)
    for i,id in ipairs(kinds) do
        local ball=unit.orbit[id]
        local powered=unit.aegis~=nil
        if ball and ball.powered~=powered then
            ball.root:Destroy()
            unit.orbit[id],ball=nil,nil
        end
        local t=unit.showPose and unit.showPose.intro and unit.showPose.intro-.72 or age-.36-(i-1)*.096
        local available=powered or not unit.pool or unit.pool[id] or (unit.pendingOrbs and unit.pendingOrbs[id])
        if not available or unit.life<=0 or unit.finished then
            if ball then ball.root:Destroy() unit.orbit[id]=nil end
        elseif powered or t>0 then
            if not ball then
                ball=group(unit.root,"Orb_"..id)
                ball.path,ball.wake,ball.powered={},{},powered
                unit.orbit[id]=ball
            end
            if powered then empowered(ball,unit,pos,now,i)
            else orbit(ball,unit,pos,now,t,i) end
        end
    end
end
return Orbs
