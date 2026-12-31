-- The ground pose matches the server's hurtboxes. From takeoff onward
-- only the landing mark can deal damage.
return function(C,Audio,Display,Dragon,point,drawMesh,dot,orb)
local F,A,V,rgb=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromRGB
local sin,cos,pi,min,max,clamp=math.sin,math.cos,math.pi,math.min,math.max,math.clamp
local cfg=C.serpent
local danger,warning,mint=rgb(240,48,20),rgb(255,128,24),rgb(99,255,166)
local FX={}
local function smooth(x)
    x=clamp(x,0,1)
    return x*x*(3-2*x)
end
local function circle(s,name,p,r,col,alpha,width,count,spin)
    for j=1,count do
        local a=spin+2*pi*j/count
        dot(s,name,F(p)*A(0,-a,0)*F(r,0,0),V(width,.057,r*5.99/count),col,alpha,true)
    end
end
-- One airborne route, sampled at successive delays. At zero the nose
-- reaches the mark. Later links follow it below the rim, never along it.
local tailTime=.40
local nose=.21
local function diveRoute(s,i,x,y,ax)
    local dx=(ax or C.width/2)-x
    local sign=math.abs(dx)<32 and (x>C.width/2 and -1 or 1) or (dx<0 and -1 or 1)
    return {strike=point(s,x,y,.31),sign=sign,turn=i==1 and 1 or -1}
end
local airTime=cfg.rise+cfg.dive
local approach,turnEnd,release=.12,1,1.10
local function routePoint(route,q)
    -- The hot tip hits first. The same curve continues below ground.
    return route.strike+V(route.sign*q*(4.98+.92*q),q*(14.39-2.4*q),.46*sin(pi*q)*route.turn)
end
local function along(j,elapsed)
    return nose+(1-nose)*j/cfg.links-elapsed/tailTime
end
local function plunge(route,elapsed)
    local path={}
    for j=0,cfg.links do path[j]=routePoint(route,along(j,elapsed)) end
    return path
end

-- Each render frame interpolates the two most recent server poses. The
-- showcase may reuse a mutable state, so retain compact copies of paths.
function FX.sync(s,v)
    local cache=s.seeds.serpents
    -- The authoritative dragon disappears on the hit tick. Transfer only
    -- its presentation path to the crash event received in this snapshot.
    s.seeds.arrivals=nil
    for i=1,2 do
        local d=v.balls and v.balls[i].serpent
        if d and not v.result then
            if not cache then cache={} s.seeds.serpents=cache end
            local old=cache[i]
            local pose={}
            for k,value in ipairs(d.path) do pose[k]=value end
            local same=old and old.d.at==d.at
            local route,center
            if d.phase=="rise" or d.phase=="dive" then
                local enemy=v.balls[3-i]
                local x,y=d.tx or enemy.x,d.ty or enemy.y
                route=same and old.route or diveRoute(s,i,x,y,d.path[1])
                -- Keep the entry side fixed across midcourt. Follow the opponent
                -- only until the authoritative dodge window starts.
                center=route.strike
                if not route.locked then
                    route.strike=point(s,x,y,.31)
                    route.locked=d.tx~=nil
                end
            end
            cache[i]={d=d,pose=pose,prev=same and old.pose or pose,route=route,center=center,
                paired=same and old.paired or nil}
        elseif cache then
            if cache[i] and cache[i].route and cache[i].route.locked then
                local arrivals=s.seeds.arrivals or {}
                arrivals[i]=cache[i].route
                s.seeds.arrivals=arrivals
            end
            cache[i]=nil
        end
    end
    -- A simultaneous mirror cast targets exactly the same midpoint.
    -- Remember the pairing locally so sampling either dragon first (or
    -- consuming one pearl early) cannot flip the other pearl's trajectory.
    if s.seeds.azure and cache and cache[1] and cache[2] then
        for _,a in ipairs(cache[1].d.drops) do
            for _,b in ipairs(cache[2].d.drops) do
                if math.abs(a.land-b.land)<.13 and (a.x-b.x)^2+(a.y-b.y)^2<16 then
                    for i=1,2 do
                        local entry=cache[i]
                        entry.paired=entry.paired or {}
                        entry.paired[i==1 and a.index or b.index]=true
                    end
                end
            end
        end
    end
end
-- One revolution about the target. The last quarter rears up into a
-- short hooked crest. The following sections retrace it by arc length.
local function coil(origin,center,route,t,crest,launch)
    local side,turn=route.sign,route.turn
    if t>crest then
        local u=clamp((t-crest)/(launch-crest),0,1)
        local a=1-u
        local x=7.24*a^3+3*u*a*a*8.02+3*u*u*a*6.31+5.9*u^3
        local h=10.4*a^3+3*u*a*a*13.93+3*u*u*a*12.57+11.99*u^3
        return center+V(side*x,h,.5*turn*sin(pi*u))
    end
    local u=clamp((t-approach)/(crest-approach),0,1)
    local a=turn*2*pi*(u+.114*sin(pi*u))
    local r=8.55-2.55*smooth(u)
    local up=clamp((u-.67)/.33,0,1)
    local h=1.29+2.06*smooth(u)+7.05*up*up
    local pos=center+V(side*(cos(a)*r+1.24*up*up),h,sin(a)*r)
    if t>=approach then return pos end
    local k=clamp(t/approach,0,1)
    return origin:Lerp(pos,smooth(k))+V(0,.61*sin(pi*k),-turn*1.21*sin(pi*k))
end
-- Keep the flash preference, the spectator view and early teardown
-- independent. Two dragons use the same subtle exposure change.
local function dusk(s,weight,cool)
    local amount=s.seat and Display.peak*weight or 0
    if amount>.001 then
        local effect=s.serpentGrade
        if not effect then
            effect=Instance.new("ColorCorrectionEffect")
            effect.Name="SerpentDusk"
            s.serpentGrade=effect
        end
        effect.Parent=workspace.CurrentCamera
        effect.Brightness=-.083*amount
        effect.Contrast=.12*amount
        effect.TintColor=rgb(255,255,255):Lerp(rgb(255,226,207):Lerp(rgb(195,224,255),cool),amount)
    elseif s.serpentGrade then
        s.serpentGrade:Destroy()
        s.serpentGrade=nil
    end
end

local sounds={
    SerpentCall={"riseTorch",1.03,.81},PearlFall={"diveTorch",.56,1.34},PearlBurst={"clash",1.11,.75},
    PearlBite={"popTorch",1.09,.81},SerpentHit={"roarTorch",.65,1.14},SerpentGift={"peaTick",.86,1.45},
    SerpentRise={"riseTorch",1.16,.72},SerpentDive={"diveTorch",1.25,.82},SerpentCrash={"clash",1.43,.64}
}
function FX.event(s,e,now,audible,shake)
    -- Crash describes the ground, Impact confirms the victim. They are
    -- distinct server events even if they arrive together in one snapshot.
    if e.fx=="SerpentImpact" then
        local events=s.seeds.emberEvents or {}
        for j=#events,1,-1 do
            local item=events[j]
            if item.route and item.e.seat==3-e.seat and item.e.t==e.t then
                item.contact=e.direct and 1 or .56
                if audible then
                    s.gatherUntil=max(s.gatherUntil or 0,now+.19)
                    local force=item.contact
                    local axis=-item.route.sign
                    Audio.play(s,"wallNut",now,1.17*force,.66,"dragonHead"..e.seat)
                    Audio.play(s,"hit",now,.91*force,.71,"dragonStrike"..e.seat)
                    local blue=s.actors and s.actors[item.e.seat] and s.actors[item.e.seat].torchFive
                    local power=blue and .296+.015*e.level or .42+.02*e.level
                    shake(s,now,.46*axis,.89,power*force,blue and .174 or .257,Dragon.impulse)
                end
                break
            end
        end
        return true
    end
    if e.fx=="PearlHit" then return true end
    local snd=sounds[e.fx]
    if not snd then return false end
    local pool=s.seeds
    local events=pool.emberEvents or {}
    pool.emberEvents=events
    local roar=e.fx=="PearlBite" and e.level==cfg.total
    local slam=e.fx=="SerpentCrash"
    local power=slam and .088 or roar and .34 or e.fx=="PearlBurst" and (e.direct==nil and .038 or e.direct and .23 or .113)
        or e.fx=="SerpentCall" and .17 or e.fx=="SerpentHit" and (e.direct and .145+.024*e.level or .072)
    if audible then
        local pitch=snd[3]+(e.fx=="PearlBite" and .086*e.level or 0)
        local gain=slam and .58 or e.fx=="PearlBurst" and (e.direct==nil and .36 or e.direct and 1 or .65)
            or e.fx=="SerpentHit" and not e.direct and .6 or 1
        Audio.play(s,snd[1],now,snd[2]*gain,pitch,e.fx..e.seat)
        if power then shake(s,now,e.nx or 0,e.ny or 1,power,slam and .246 or .19,Dragon.impulse) end
        if slam then
            Audio.play(s,"crack",now,.72,.73,"dragonRock"..e.seat)
            Audio.play(s,"burn",now,.85,.71,"dragonBurn"..e.seat)
        elseif e.fx=="SerpentDive" then
            s.gatherUntil=max(s.gatherUntil or 0,now+.58)
        elseif e.fx=="SerpentRise" then Audio.play(s,"roarTorch",now,1.22,.73,"dragonRise"..e.seat)
        elseif roar or e.fx=="SerpentCall" then Audio.play(s,"roarTorch",now,1.13,roar and .89 or .68,"incantation"..e.seat)
        elseif e.fx=="PearlBurst" then Audio.play(s,"burn",now,1.2*gain,.93,"pearlFire"..e.seat) end
    end
    if e.fx~="PearlFall" and (e.fx~="SerpentDive" or audible) then
        local item={e=e,at=now,life=slam and 2.45 or e.fx=="PearlBurst" and 1.22 or roar and .81 or .54}
        if e.fx=="PearlBurst" and pool.azure then
            for _,other in ipairs(events) do
                local p=other.e
                if p.fx=="PearlBurst" and p.seat~=e.seat and math.abs(other.at-now)<.16
                    and (p.x-e.x)^2+(p.y-e.y)^2<16 then
                    item.paired,other.paired=true,true
                    break
                end
            end
        end
        if slam then
            -- A late observer may receive the hit with no previous dive.
            item.route=pool.arrivals and pool.arrivals[e.seat] or diveRoute(s,e.seat,e.x,e.y)
            item.lift=s.serpentLift or 0
            if audible then
                item.kick=shake
                item.layers={{at=.14,id="hit",gain=.37,pitch=.65,slot="bore"},
                    {at=tailTime,id="clash",gain=.91,pitch=.78,slot="tailImpact"},
                    {at=tailTime+.048,id="crack",gain=.58,pitch=.94,slot="tailRock"},
                    {at=tailTime+.084,id="burn",gain=.71,pitch=1.08,slot="tailFire"}}
            end
        elseif e.fx=="SerpentDive" then
            item.layers={{at=.13,id="roarTorch",gain=.84,pitch=.81,slot="crestRoar"},
                {at=release-cfg.rise,id="diveTorch",gain=1.02,pitch=1.32,slot="crestDive"}}
        end
        events[#events+1]=item
    end
    return true
end

-- Two immutable palettes are shared across courts. No player or camera
-- can change the other dragon's colors, even on simultaneous crash frames.
-- Danger zones and restorative signals deliberately keep their team cues.
local function painter(blue)
local crestTime=blue and .947 or turnEnd
local launchTime=blue and 1.168 or release
local red,orange,gold,ivory,brown=danger,warning,rgb(255,208,56),rgb(255,247,178),rgb(91,41,25)
if blue then
    red,orange,gold,ivory,brown=rgb(41,59,197),rgb(19,117,252),rgb(35,193,255),rgb(172,240,255),rgb(44,50,78)
end
local function mesh(pool,name,cf,size,fade)
    return drawMesh(pool,name,cf,size,fade,blue)
end
local function emit(s,...)
    local draw=blue and s.seeds.azure or s.seeds.emit
    draw(...)
end
-- The shadow is a tapered streak along the ground, with the original
-- readiness colour. Keep the separate red circles for actual damage areas.
local function traceGround(s,name,frame,length,width,tint,fade)
    if blue then
        local stroke=mesh(s.seeds,"SerpentGlide",frame,V(length,1,width),fade)
        if stroke then stroke.Color=tint return end
        width=width*.14
    end
    dot(s,name,frame,V(length,.062,width),tint,fade)
end
local function flashFire(s,p,width,power,phase)
    if power<.01 then return end
    if blue then s.seeds.detail.glow(s.seeds,p,width*1.91,width*1.34,power*.75) end
    for j=1,3 do
        local axis=F(p)*A(0,phase+2*pi*j/3,.23+.06*j)
        emit(s,"FlameHeart",axis*F(width*.54,0,0),width,.41*width,.29*width,1-.81*power)
    end
end
-- All components run along the tangent of the same stream. Even on the
-- primitive renderer, the silhouette comes from tapered streaks of fire.
local function stream(s,cf,len,width,c,fade)
    if blue then
        local tip=cf*F(.64*len,0,0)
        emit(s,"FlameHeart",tip,len*1.34,width,width,fade)
        emit(s,"Ribbon",tip*F(-.36*width,.19*width,0),len*1.57,width,width,fade)
        return
    end
    for k=0,3 do
        local u=k/3
        local r=width*(1-.76*u)
        dot(s,"FlameStream",cf*F((.35-u)*len,u*u*width*.49,0)*A(0,0,-.11-u*.29),
            V(len*.74,r,r),k==3 and red or c,fade)
    end
end
local function wisp(s,cf,x,y,z,fade)
    if not mesh(s.seeds,"SerpentWisp",cf,V(x,y,z),fade) then
        if blue then emit(s,"Ribbon",cf*A(0,0,-.414),x*2.68,y,z,fade)
        else dot(s,"FlameTongue",cf*F(-x*.72,y*.42,0)*A(0,0,-.414),V(x*2.72,y*.47,z*.58),orange,fade) end
    end
end
local function leadingFire(s,cf,fade,surge,level,t,light,fold)
    if blue then
        local detail=s.seeds.detail
        local focus=smooth(surge/2.36)
        local grow=level/cfg.total
        local scale=cfg.head/10*(.769+.034*focus)
        local x=scale*1.237
        local y=scale*(.986+.034*sin(t*7.6))*(1-.097*fold)
        local z=scale*.973*(1-.081*fold)
        local reach=2.608+.14*focus+.366*fold
        local head=cf*F(reach-1.68*x,0,0)
        if not mesh(s.seeds,"SerpentBlaze",head,V(x,y,z),fade) then
            stream(s,head*F(.27*x,0,0),2.85*x,1.71*z,orange,fade)
            for sign=-1,1,2 do
                local fork=head*F(-.578*x,.99*y,sign*.775*z)
                stream(s,fork*A(0,sign*(.32-.14*fold),-.513+.18*fold),1.97*x,.403*z,gold,fade)
            end
        end
        detail.crown(s.seeds.azure,head,x,y,z,t,grow,fold,.29+.686*focus,fade,light,Display.reduce)
        detail.mane(s.seeds,head,x,y,z,t,grow,fold,focus,fade)
        local mane=head*F(-.42*x,.792*y,0)*A(0,.095*sin(4*t),-.133+.084*cos(6*t))
        wisp(s,mane,x*(.94+.33*grow),y*(.58+.526*grow),z*.706,fade)
        if level>=2 then
            for sign=-1,1,2 do
                local fan=head*F(-.584*x,.277*y,.913*sign*z)
                    *A(.43*sign,sign*(.247-.144*fold),.096*sin(t*6-sign))
                wisp(s,fan,x*(.788+.254*grow),y*(.64+.425*grow),z*.74,.12+.88*fade)
            end
        end
        if not light then detail.glow(s.seeds,head.Position,6.4*z,4.6*y,(.182+.09*focus)*(1-fade)) end
        return
    end
    local m=cfg.head/10*(1+.011*level+.081*surge+(level==cfg.total and .079 or 0))
    local y,z=m,m
    local bend=sin(t*7.6)
    if not mesh(s.seeds,"SerpentBlaze",cf,V(m*(1+.021*bend),y*(1+.047*bend),z),fade) then
        stream(s,cf*F(.44*m,0,0),3.42*m,1.78*z,orange,fade)
        stream(s,cf*F(.55*m,.51*y,0),2.94*m,.91*y,gold,fade)
        for sign=-1,1,2 do
            stream(s,cf*F(-.824*m,.9*y,sign*.865*z)*A(0,sign*(.373-.19*fold),-.509+.28*fold),2.25*m,.536*z,gold,fade)
        end
    end
    for sign=-1,1,2 do
        local f=sin(t*8+sign*1.39)
        local plume=cf*F(-.55*m,.25*y,sign*.96*z)*A(sign*.41,sign*(.264+.06*f-.14*fold),.112*f)
        wisp(s,plume,m*(.973+.15*f),y*(.91+.166*bend),.91*z,fade)
        if not light then
            local lick=cf*F(-.26*m,.77*m,sign*.431*m)*A(sign*.17,sign*.15,-.29-.14*f)
            wisp(s,lick,m*(.75-.13*f),.91*m,.92*m,fade)
        end
    end
    local blaze=cf*F(-.61*m,1.166*y,0)*A(0,.073*bend,-.14+.063*bend)
    wisp(s,blaze,m*(1.066+.188*bend),y*1.03,z*1.46,fade)
    -- A narrow hot line follows the entire ridge. No separate head markers.
    mesh(s.seeds,"SerpentCurrent",cf*F(.21*m,.51*y,0),V(m*1.03,y,z*1.11),fade)
    if level>=1 then
        for sign=-1,1,2 do
            local horn=cf*F(-.45*m,1.17*m,sign*.61*m)*A(.15*sign,.42*sign,-.21)
            emit(s,"GoldTongue",horn,m*(1.12+.11*level),.44*m,.47*m,.09+.91*fade)
        end
    end
end

local function flight(s,i,d,age,item,alpha)
    local route=item.route
    local scale=s.field.scale
    local origin=point(s,d.path[1],d.path[2],1.46)
    local impact=d.tx and route.strike
    local side=i==1 and 1 or -1
    local elapsed=clamp(age-cfg.duration+airTime,0,impact and airTime or cfg.rise)
    local center=impact or item.center:Lerp(route.strike,alpha)
    local dive=clamp((elapsed-cfg.rise)/cfg.dive,0,1)
    local gather=smooth(elapsed/cfg.rise)
    local step=cfg.spacing*scale*(1-(blue and .009 or .112)*gather-(blue and .089 or .39)*smooth((elapsed-.85)/.4))
    local function position(t)
        return coil(origin,center,route,t,crestTime,launchTime)
    end
    local u=clamp((elapsed-launchTime)/(airTime-launchTime),0,1)
    local q=1-(1-nose)*u*(.12+u*(1.494-.614*u))
    local sample=min(elapsed,launchTime)
    local points={[0]=u>0 and routePoint(route,q) or position(sample)}
    local prev,index,carry=points[0],1,0
    local function append(p)
        local vec=p-prev
        local length=vec.Magnitude
        while index<=cfg.links and length>1e-6 and carry+length>=step do
            local u=(step-carry)/length
            points[index]=prev+vec*u
            prev=points[index]
            vec=p-prev
            length=vec.Magnitude
            index,carry=index+1,0
        end
        carry,prev=carry+length,p
    end
    if u>0 then
        local gap=(1-nose)/cfg.links
        while index<=cfg.links and q+gap*index<=1+1e-6 do
            points[index]=routePoint(route,q+gap*index)
            index=index+1
        end
        prev=position(launchTime)
        carry=clamp((1-q)/gap-index+1,0,1)*step
    end
    for n=1,math.ceil(sample*72) do
        if index>cfg.links then break end
        append(position(max(0,sample-n/72)))
    end
    for j=1,cfg.links do
        if index>cfg.links then break end
        append(point(s,d.path[2*j+1],d.path[2*j+2],1.29))
    end
    -- On the very first frame, the chord of a turn is slightly shorter
    -- than its arc. Clamp that last fractional link to the original tail.
    for j=index,cfg.links do points[j]=prev end
    if blue and u>.53 then
        -- As the tail leaves the orbit, unwrap the very last bend onto
        -- the incoming tangent. At contact these are the exact plunge poses.
        local straighten=smooth((u-.53)/.47)
        for j=1,cfg.links do
            local follow=q+(1-nose)*j/cfg.links
            if follow>1 then
                points[j]=points[j]:Lerp(routePoint(route,follow),straighten)
            end
        end
    end
    -- The wake is a broken, cooling sweep behind the dragon. Keep the
    -- open middle clear for steering, even with two simultaneous casts.
    if elapsed>approach and elapsed<launchTime+.18 then
        local thin=s.seeds.light or Display.reduce
        local n=thin and 6 or 13
        local intensity=smooth((elapsed-approach)/.18)*(1-smooth((elapsed-.83)/.45))
        local tip=min(.91,elapsed)
        for j=1,n do
            local t=tip-j*.49/n
            if t>approach then
                local a,b=position(t),position(t+.009)
                local yaw=math.atan2(b.Z-a.Z,b.X-a.X)
                local f=(1-j/(n+1))*intensity
                local mark=F(a.X,s.field.y+.083,a.Z)*A(0,-yaw,0)
                traceGround(s,"OrbitGlow",mark,3.42,1.57,red,1-.33*f)
                if not thin then
                    local h=.24+.32*sin(j*4+elapsed*8)
                    emit(s,"FlameCurl",mark*F(0,.12,0),1.33,.54+h,.5,1-.63*f)
                    local v=(j*.618+elapsed*1.62)%1
                    local spark=mark*F(-v*.83,.21+2.9*v,1.09*sin(j*3.7))*A(0,.41,.64)
                    dot(s,"SpiralAsh",spark,V(.42,.089,.096),gold,1-f*sin(pi*v))
                end
            end
        end
    end
    if impact then
        local r=(cfg.outer+cfg.spread*d.level)*scale
        local foot=impact-V(0,.23,0)
        -- The owner sees only converging sparks. The opponent also sees
        -- both damage regions, fixed for the whole dodge window.
        if s.seat~=i then
            local core=(cfg.inner+d.level)*scale
            dot(s,"DragonDanger",F(foot),V(2*r,.055,2*r),danger,.82-.22*dive)
            dot(s,"DragonCore",F(foot+V(0,.03,0)),V(2*core,.055,2*core),danger,.49)
            circle(s,"DragonWarning",foot+V(0,.057,0),r,danger,.09,.11+.14*dive,s.seeds.light and 14 or 24,.27*side)
        end
        for j=1,(s.seeds.light and 4 or 8) do
            local a=2.4*j+.88*side*dive
            local cf=F(foot)*A(0,a,0)*F(r*(.88-.71*dive),.13+.06*sin(a),0)*A(0,0,.39)
            dot(s,"Infall",cf,V(.82,.104,.127),j%2==0 and orange or red,.17+.3*dive)
        end
    end
    return points,gather,dive,elapsed
end

local function body(s,i,item,alpha,t,landed)
    local d=item.d or item.e
    local last,cur=item.prev,item.pose
    local age=landed and cfg.duration+landed or t-d.at
    local light,reduce=s.seeds.light,Display.reduce
    local night=d.level==cfg.total
    local owner=s.seat==i
    local ready=owner and d.available
    local burn=d.swallowed and t-d.swallowed or 10
    local gain=burn<.3 and sin(clamp(burn/.3,0,1)*pi) or 0
    local path,gather,dive,air=nil,0,0,nil
    if landed then
        path=plunge(item.route,landed)
        gather,dive=1,1
        gain=2.95*(1-smooth(landed/.35))
    elseif d.phase=="rise" or d.phase=="dive" then
        path,gather,dive,air=flight(s,i,d,age,item,alpha)
        gain=gain+gather*(1.5+dive*1.45)
    end
    local function at(j)
        if landed then return d.x,d.y end
        local h=2*j+1
        return last[h]+(cur[h]-last[h])*alpha,last[h+1]+(cur[h+1]-last[h+1])*alpha
    end
    local spacing=cfg.spacing*s.field.scale
    local motion=reduce and .25 or 1
    local awaken=night and not path and sin(pi*clamp(burn/.48,0,1)) or 0
    local bank=air and sin(pi*clamp((air-approach)/.88,0,1)) or 0
    local charge=air and smooth((air-.92)/.15)*(1-smooth((air-1.14)/(blue and .154 or .25))) or 0
    local plungeSpeed=air and smooth((air-launchTime)/.28) or 0
    local fold=blue and (landed and 1 or air and smooth((air-.84)/.56) or 0) or 0
    local clock=age*(reduce and .39 or 1)
    -- Feed the same eleven simulation links to the skin and the outer fire.
    local spine=blue and path
    if blue and not spine then
        spine={}
        for j=0,cfg.links do
            local x,y=at(j)
            local crest=sin(clock*6.18-j*.91)
            local pulse=1-smooth(math.abs(burn-j*.047)/.15)
            local h=1.29+motion*(.176*crest+.094*pulse)+(j==0 and .172+.74*awaken*motion or 0)
            spine[j]=point(s,x,y,h)
        end
    end
    local function breadth(j,fade)
        local u=j/cfg.links
        -- A narrow throat, a raised shoulder and a long flexible tail.
        local breast=.644+.362*smooth((u-.068)/.204)
        local flank=.197*smooth((u-.242)/.268)
        local taper=.564*smooth((u-.475)/.525)
        local pulse=1-smooth(math.abs(burn-j*.047)/.152)
        local swell=1+.034*sin(clock*6.18-j*.91)+.051*pulse
        local keel=cfg.body*s.field.scale*(breast-flank-taper)*swell*(night and 1.022 or 1)
        return keel*(1-.173*fold-.079*bank-.199*fade)
            *(landed and .72+.28*smooth((along(j,landed)-.08)/.44) or 1)
    end
    if blue then
        -- Reduce the radius at the field edge and below the rim. Shrinking
        -- the cross-section keeps the visible skin closed as the tail dives in.
        local width={}
        for j=0,cfg.links do
            local x,y=at(j)
            local edge=min(x,C.width-x,y,C.height-y)
            local visible=landed and smooth((along(j,landed)+.055)/.143) or path and 1 or smooth((edge+21)/21)
            width[j]=visible*breadth(j,1-visible)
        end
        s.seeds.detail.skin.draw(s.seeds,i,spine,function(u)
            local j=min(cfg.links-1,math.floor(u))
            return width[j]+(width[j+1]-width[j])*(u-j)
        end,clock,d.level,fold,charge,burn)
    end
    local streamA,streamB
    local strength=landed and 1-smooth(landed/.147) or 1
    if blue and strength>.01 then streamA,streamB=s.seeds.detail.beginSpine(s.seeds) end
    for j=cfg.links,0,-1 do
        local x,y=at(j)
        local edge=min(x,C.width-x,y,C.height-y)
        if edge> -21 or path then
            local remaining=landed and along(j,landed) or 1
            local fade=path and 0 or 1-smooth((edge+21)/21)
            if landed then
                if blue then
                    fade=j==0 and smooth((.183-remaining)/.158) or smooth((.056-remaining)/.156)
                else
                    fade=j==0 and smooth((.164-remaining)/.231) or smooth((.023-remaining)/.14)
                end
            end
            if fade<1 then
                local px,py=at(max(0,j-1))
                local bx,by=at(min(cfg.links,j+1))
                local yaw=j==0 and d.angle or math.atan2(py-by,px-bx)
                local wave=sin(clock*6.18-j*.91)
                local flutter=sin(clock*12.37-j*1.71)
                local pulse=1-smooth(math.abs(burn-j*.047)/.15)
                local base=point(s,x,y,.066)
                local h=1.29+motion*(.176*wave+.094*pulse)+(j==0 and .172 or 0)
                local pitch=motion*.048*cos(clock*5-j*.82)
                if path or (blue and j>0) then
                    local line=spine or path
                    local axis=line[max(0,j-1)]-line[min(cfg.links,j+1)]
                    yaw=math.atan2(axis.Z,axis.X)
                    pitch=math.atan2(axis.Y,math.sqrt(axis.X^2+axis.Z^2))
                end
                if j==0 then
                    pitch=pitch+awaken*.39*motion
                    h=h+.74*awaken*motion
                end
                local roll=motion*(.147*wave+bank*(i==1 and 1 or -1)*.53)
                local cf=F(blue and spine[j] or path and path[j] or point(s,x,y,h))*A(0,-yaw,0)*A(0,0,pitch)*A(roll,0,0)
                local size=cfg.body*s.field.scale*(1.025-.19*(j/cfg.links)^2)*(1+.052*wave+.082*pulse)
                    *(night and 1.11 or 1)*(1+.11*awaken-.17*bank)
                local focus=0
                if blue then
                    size=breadth(j,fade)
                    local u=1-j/cfg.links
                    local arc=air and 1-smooth(math.abs(air-(.801+.325*u))/.155) or 0
                    local wake=night and 1-smooth(math.abs(burn-.556*u)/.172) or 0
                    focus=reduce and 0 or max(wake,arc)
                    if focus>.08 and j%2==0 and not light then
                        s.seeds.detail.glow(s.seeds,cf.Position,4.33*size,3.18*size,.31*focus*(1-fade))
                    elseif (j==3 or j==7) and not light and not reduce then
                        s.seeds.detail.glow(s.seeds,cf.Position,4.15*size,2.27*size,
                            (.09+.029*wave+.016*d.level)*(1-fade))
                    end
                end
                local side=sin(j*1.613-clock*4.7)
                local core=night or j<=2*d.level
                if streamA then
                    strength=min(strength,1-fade)
                    s.seeds.detail.link(streamA,streamB,cf,j,cfg.links,size,clock)
                end
                if j==0 then
                    leadingFire(s,cf,fade,gain+1.39*charge+1.26*awaken,d.level,clock,light,fold)
                    if blue and not reduce and (charge>0 or plungeSpeed>0) then
                        for sign=-1,1,2 do
                            local wind=cf*F(.49,.09,sign*(1.19+.87*charge))*A(sign*.19,sign*.23,.059*wave)
                            emit(s,"Ribbon",wind,2.31+1.49*plungeSpeed,.71,.64,1-.77*max(charge,plungeSpeed))
                        end
                    elseif charge>0 and not reduce then
                        for k=1,light and 4 or 9 do
                            local angle=2.4*k+clock*4
                            local length=1+1.86*sin(pi*charge)
                            local beam=cf*F(.77,0,0)*A(angle,0,0)*F(0,2.26+.64*sin(k),0)*A(0,0,1.9)
                            dot(s,"CrestRay",beam,V(length,.134,.129),ivory,1-.85*charge)
                        end
                    elseif plungeSpeed>0 and not blue then
                        -- A swept bow of hot air travels with the nose.
                        local n=light and 7 or 13
                        for k=1,n do
                            local a=(k/n-.5)*2.65
                            local bow=cf*F(1.79,0,0)*A(0,a,0)*F(1.75,.14,0)
                            dot(s,"BowFlame",bow,V(.147,.18,5.35/n),ivory,1-.74*plungeSpeed)
                        end
                    end
                elseif j==cfg.links then
                    local w=cfg.tail*s.field.scale*(blue and .81*(1-.22*fold) or 1.38)
                    if not mesh(s.seeds,"SerpentPlume",cf*A(0,.133*side,0),V((blue and (1.61-.19*fold) or 1.31)+.16*flutter,w,w),fade) then
                        stream(s,cf*F(-.79,0,0),4.32,blue and .83 or 1.43,orange,fade)
                    end
                    if blue then
                        if not light and not reduce then s.seeds.detail.tail(s.seeds,cf,clock,w,fade,fold,d.level) end
                        for sign=-1,1,2 do
                            local tip=cf*F(-.54,.13,sign*.26)*A(sign*.3,sign*(.14+.06*side),-.12*wave)
                            emit(s,"Ribbon",tip,3.53+.71*sign*wave,.72,.6,1-(d.level>=4 and .99 or .385)*(1-fade))
                            if not light and not reduce then
                                local u=(clock*2.84+sign*.253)%1
                                local spark=tip*F(-2.44-2.64*u,.55*u*u,.182*sign*sin(5.7*u))
                                emit(s,"FireMote",spark,.29-.102*u,.142,.077,1-.69*sin(pi*u)*(1-fade))
                            end
                        end
                    else
                        wisp(s,cf*F(-.74,.27,0)*A(.23,side*.22,.11),1.32+.14*wave,1.05,.94,fade)
                    end
                    if d.level>=3 and not blue then
                        for n=-1,1,2 do
                            wisp(s,cf*F(-1.48,.17,.54*n)*A(.51*n,n*.38,-.2),1.41+.17*wave,.72,.49,fade)
                        end
                    end
                else
                    local span,turn=spacing,0
                    if blue then
                        local p=spine[j]
                        turn=clamp((spine[j-1]+spine[j+1]-p*2).Magnitude/spacing,0,1)
                        span=clamp(((spine[j-1]-p).Magnitude+(spine[j+1]-p).Magnitude)*.5,
                            spacing*.396,spacing*1.21)*(1-.43*turn)*(1-.203*smooth((j-6)/4))
                    elseif not mesh(s.seeds,core and "SerpentSurge" or "SerpentFlow",cf,V(span*.57,size,size),fade) then
                        dot(s,"FireWake",cf,V(spacing*2.27,1.37*size,1.49*size),core and orange or red,fade)
                    end
                    local hot=cf*A(blue and .386*sin(j*.68-clock*3.38) or .44*side,0,0)
                    local glow=(core or path) and 1 or d.level>=2 and .62 or .24
                    local current=V(spacing*.61,size*1.08,size*(.98+.21*flutter))
                    if blue then
                        glow=min(1,.623+.064*d.level+.56*focus+.21*gather)
                        current=V(span*.81,size*(.938+.075*focus+.038*glow),size*(.628+.14*glow+.117*flutter))
                    end
                    if not mesh(s.seeds,"SerpentCurrent",hot,current,1-glow*(1-fade)) then
                        if blue then
                            emit(s,"Ribbon",hot*F(span*.59,.537*size,0),span*1.68,.88*size,1.16*size,1-glow*(1-fade))
                        else
                            dot(s,"HotStream",hot*F(0,.47,0),V(spacing*1.76,.71*size,.88*size),gold,1-glow*(1-fade))
                        end
                    end
                    -- On the flowing skin, replace rigid side streaks with
                    -- embers lifting away from the hottest bends.
                    if blue and not light and not reduce and not landed and j%2==1 then
                        local f=(clock*(1.89+.32*sin(j))+j*.618)%1
                        local side=j%4==1 and 1 or -1
                        local ember=cf*F(-f*1.46,size*(.52+.43*f)+f*f,side*size*(.93+.72*f))
                            *A(0,.22*side,-.17-f*.87)
                        local alpha=(1-fade)*sin(pi*f)*(.55+.22*focus+.21*pulse)
                        emit(s,"FireMote",ember,.27+.16*focus,.059,.05,1-alpha)
                        emit(s,"GoldTongue",ember*F(.06,0,0),.59-.22*f,.069,.047,1-alpha*.77)
                    end
                    local sign=j%2==1 and -1 or 1
                    local lick=cf*F(.37,.23,sign*.61*size)*A(sign*(.85+.28*wave),sign*.13,.08*side)
                    local crest=(.91+.22*cos(2.23*j)+.13*pulse)*(blue and .72*(1-.24*fold) or 1)
                    if blue then
                        local p,now,q=spine[j-1],spine[j],spine[j+1]
                        local outside=clamp(-cf.LookVector:Dot(now-(p+q)*.5)/spacing,-.29,.29)
                        crest=crest*(1+sign*outside)*(1-.437*turn)
                        lick=cf*F(.37,.264*size,sign*.817*size)*A(sign*(.69+.22*wave),sign*.135,.08*side)
                    end
                    if not blue or (j==1 or j%3==0) and j<cfg.links-1 then
                        wisp(s,lick,(1.08+.286*flutter+.057*d.level)*crest,(.87+.18*wave)*crest,blue and .57 or .897,fade)
                    end
                    if blue then
                        if not light and not reduce and j%2==0 then
                            s.seeds.detail.spine(s.seeds.azure,cf,j,size,span,clock,fade,d.level)
                        end
                        if j%3==2 and (not light or j==2) then
                            local crown=cf*F(.23,size*.642,0)*A(.36*side+.165*wave,.083*wave,-.09+.118*fold)
                            local h=size*(.518+.24*wave+.216*focus+.081*d.level)*(1-.55*fold)
                            emit(s,"DrakeWick",crown,span*(1.11+.185*wave+.092*focus),h,.978*size,
                                1-(.715+.16*flutter)*(1-fade))
                        end
                        if (d.level>=4 and j%2==1 or focus>.16) and not light and not reduce then
                            local lit=cf*F(0,.942*size,0)*A(.31*side,.088*wave,.012)
                            emit(s,"Ribbon",lit,span*(1.21+.41*focus),.59*size,.36*size,
                                1-(1-fade)*max(focus,.73))
                        end
                    end
                    if core and not blue and not light and not reduce and j%2==1 then
                        local wind=cf*F(-.52,.27+.13*wave,-.89*size*sign)*A(.36*sign,.08*sign,-.126)
                        dot(s,"GoldSlipstream",wind,V(spacing*1.94,.12+.06*pulse,.14),ivory,.32+.68*fade)
                    end
                    if not blue and (not light or d.level>=3 and j%2==1) then
                        local spike=d.level>=3 and 1 or 0
                        wisp(s,cf*F(.11,.596,-sign*.27)*A(-sign*.52,0,-.36*spike+.032*wave),
                            .745+.29*side+.28*spike,.66+.24*flutter+.35*spike,.74,fade)
                    end
                    if d.level>=4 and not light and not landed and (not blue or (j%3==1 and not path)) then
                        local a=.83*j-clock*6.8
                        local drift=cf*A(a,0,0)*F(-.32,size*1.36,0)*A(0,-.49,0)
                        emit(s,"GoldTongue",drift,1.32+.29*wave,.19,.21,.23)
                    end
                end
                -- The ground under the fire stays readable. A green ribbon
                -- to either side signals that the owner can collect a gift.
                local foot=F(base)*A(0,-yaw,0)
                local floorColor=owner and (ready and mint or orange) or red
                local w=(j==0 and cfg.head or j==cfg.links and cfg.tail or cfg.body)*s.field.scale
                if not path then
                    traceGround(s,"HeatWake",foot,spacing*1.62,w*2.3,floorColor,.68+.32*fade)
                elseif air and j%2==0 and air<.92 then
                    local p=path[j]
                    local shade=clamp((p.Y-s.field.y)/8,0,1)
                    traceGround(s,"CoilLight",F(p.X,s.field.y+.061,p.Z)*A(0,-yaw,0),3.55,2.14,orange,.74+.26*shade)
                end
                if (night or path) and j<cfg.links then
                    local a=j*1.24-clock*7.6
                    local radius=size*(.73+.19*cos(a))
                    local flare=cf*F(-.21,radius*cos(a),radius*sin(a))*A(.3*a,0,.14*sin(a))
                    if not blue or not streamA then
                        dot(s,"SunFilament",flare,V(spacing*(1.49+.34*dive),.21,.23),ivory,.19+.78*fade)
                    end
                    if path and j>0 and not light and not reduce and remaining>.16 then
                        local spin=clock*5-j*.59
                        local radius2=size*(1.38+.72*gather-.63*dive)
                        local streak=cf*A(spin,0,0)*F(0,radius2,0)*A(0,.39,0)
                        dot(s,"RisingFlame",streak,V(2.4,.111,.147),j%3==0 and ivory or gold,.31+.65*fade)
                    end
                    if j==0 and not blue then
                        emit(s,"FlameHeart",cf*F(1.41,.39,0),3.19+gather*1.37,1.23+.39*charge,1.15,.115+.885*fade)
                    elseif j>0 and plungeSpeed>0 and not reduce then
                        local half=(j%2==1 and 1 or -1)
                        local streak=cf*F(-.61,.36*side,half*(2.13+.37*wave))
                        dot(s,"DiveSlip",streak,V(2.76+1.55*wave,.076,.087),j%3==0 and gold or ivory,1-.84*plungeSpeed)
                    end
                end
                if ready then
                    local intensity=.5+.5*cos(j*.97-clock*7)
                    for sign=-1,1,2 do
                        if sign==1 or not light then
                            dot(s,"RestoringLight",foot*F(.12,.14,sign*(w+.154)),V(spacing*(.79+.41*intensity),.123,.186+.114*intensity),
                                mint,.085+.38*(1-intensity)+.5*fade)
                        end
                    end
                end
                if pulse>.01 then
                    -- Travel down both flanks, without inflating a sphere around each link.
                    for sign=-1,1,2 do
                        local ridge=cf*F(.54*spacing,.55*size,sign*.68*size)*A(sign*.64,sign*.082,-.094)
                        emit(s,blue and "Ribbon" or "GoldTongue",ridge,1.62*spacing,1.28*size,.74*size,1-(1-fade)*pulse*.92)
                    end
                end
                if not light and not reduce and not landed then
                    for m=1,(night and 2 or 1) do
                        local u=(clock*1.94+.618*j+.51*m)%1
                        local spark=cf*F(1.09-3.48*u,.59+u*1.81,(m==1 and 1 or -1)*(.83+u*.86+side*.393))
                        dot(s,"DriftingEmber",spark*A(0,.195*side,-.53*u),V(.488,.129,.127)*(1-.48*u),
                            m==1 and gold or ivory,1-(1-fade)*sin(pi*u))
                    end
                end
            end
        end
    end
    if streamA then
        s.seeds.detail.finishSpine(streamA,streamB,clock,strength,max(gather,d.level/cfg.total),d.level)
    end
    return gather*(1-smooth((dive-.65)/.35)),gather
end

local function pearl(s,i,d,q,t)
    local u=t-q.land
    local light=s.seeds.light
    local foot=point(s,q.x,q.y,.106)
    local pulse=.5+.5*sin(t*9)
    local size=.69+.055*pulse
    local a=clamp(1+u/cfg.air,0,1)
    local pos
    local pair=s.seeds.serpents[i].paired
    local twin=pair and pair[q.index]
    local side=twin and (i==1 and -1 or 1) or (q.index%2==0 and 1 or -1)
    if u<0 then
        local f=1-a*a
        -- Only the incoming red danger zone needs a ground marker.
        if i~=s.seat then
            local r=cfg.radius*s.field.scale
            dot(s,"PearlDanger",F(foot),V(2*r,.056,2*r),danger,.84-.19*a)
            dot(s,"PearlCore",F(foot+V(0,.027,0)),V(2*r*cfg.core/cfg.radius,.053,2*r*cfg.core/cfg.radius),warning,.52)
            circle(s,"PearlWarning",foot+V(0,.04,0),r,danger,.08,.105+clamp(a-.72,0,.28)*.52,light and 12 or 20,.36*t)
        end
        pos=foot+V(side*5.9*f,12.3*f+.62,-3.6*f)
        size=1.07
        if not blue then
            for m=1,(light and 4 or 8) do
                local j=m*.135
                orb(s,"BurningTail",pos+V(side*1.49*j,3.38*j,-.96*j),1.84-j*1.18,m<3 and gold or red,.21+j*.57)
            end
        end
    else
        local pull=0
        if d.target==q.index then
            local dist=math.sqrt((d.path[1]-q.x)^2+(d.path[2]-q.y)^2)
            pull=1-smooth((dist-cfg.bite)/10)
        end
        pos=point(s,q.x+(d.path[1]-q.x)*pull*.59,q.y+(d.path[2]-q.y)*pull*.59,
            .83+.13*sin(t*6.8)+.61*pull+max(0,1-u*3)*.48)
        size=size*(1-.5*pull)
        if twin then
            -- They meet at the true strike. The two orbiting cores separate
            -- just inside that scorch mark, then follow the feeding sockets.
            local lift=(.065+.57*smooth(u/.14))*(1-pull)
            pos=pos+V(side*lift,.09*side,0)
            size=size*.86
            foot=foot+V(side*lift,.006*side,0)
        end
        dot(s,"PearlShadow",F(foot),V(1.54,.072,1.54),brown,.41)
    end
    local fade=smooth((u-cfg.life+.28)/.28)
    if blue then
        s.seeds.detail.pearl(s.seeds.azure,pos,size,t,side,u<0,fade,light,s.seeds)
        s.seeds.detail.glow(s.seeds,pos,4.17*size,4.17*size,.46*(1-fade))
    end
    local axis=F(pos)*A(.16,t*3.8,.74)
    if blue then
        local rise=u<0 and 1 or 1-smooth(u/.21)
        axis=F(pos)*A(0,math.atan2(-3.6,-side*5.9),.512*rise)*A(0,t*(Display.reduce and .84 or 3.8),0)
    end
    local shell=mesh(s.seeds,"SerpentPearl",axis,V(size,size,size),fade)
    if not shell and blue then
        emit(s,"FlameHeart",axis*A(0,0,-pi/2)*F(.68*size,0,0),2.19*size,1.78*size,1.63*size,fade)
        emit(s,"FlameCurl",axis*A(0,t*3,-1.28),1.59*size,1.27*size,1.24*size,fade)
    elseif not blue then
        if not shell then orb(s,"Blaze",pos,1.68*size,orange,fade) end
        orb(s,"Heat",pos,2.12*size,orange,.68+.3*fade)
        orb(s,"Sunspot",pos+V(.17,.67,.24)*size,.76*size,ivory,.085+.915*fade)
    end
    if u>=0 then
        emit(s,"FlameCurl",F(pos)*A(0,t*4,-1.42),1.15*size,.71*size,.78*size,.16+.84*fade)
    end
end

local function burst(s,e,age,life,paired)
    local light=s.seeds.light
    local hit,gift=e.fx=="SerpentHit",e.fx=="SerpentGift"
    local blast=e.fx=="PearlBurst"
    local inner=paired and e.seat==2
    local p=point(s,e.x,e.y,inner and .144 or .115)
    local u=clamp(age/(blast and .46 or life),0,1)
    local r=(blast and cfg.radius*s.field.scale or hit and 1.8 or 2.43)*(1-(1-u)^3)
    if blast then
        if not inner then dot(s,"CinderPit",F(p),V(3.94,.077,3.88),brown,.28+.72*(age/life)^2) end
        for j=1,(light and 3 or 7) do
            local a=j*2.4+e.index+(inner and .75 or 0)
            local ray=F(p)*A(0,a,0)
            local fissure=blue and mesh(s.seeds,"SerpentFault",ray*F(0,.058,0),
                V((1.93+.38*sin(j))*(.28+.72*smooth(age/.16)),.82,.95),.11+.89*age/life)
            if fissure then
                fissure.Color=ivory
            else
                dot(s,"Fissure",ray*F(1.25,.057,0)*A(0,.3*sin(j),0),
                    V(1.19+.6*sin(j),.066,.13),orange,.12+.88*age/life,true)
            end
        end
    end
    if u>=1 then return end
    if blue and (blast or hit or e.fx=="PearlBite") then
        local f=F(p)*A(0,-math.atan2(e.ny or 0,e.nx or 1),0)
        if blast then
            s.seeds.detail.aftershock(s.seeds.azure,f,cfg.radius*s.field.scale*.61,age,1,light)
        else
            s.seeds.detail.impact(s.seeds.azure,f*F(0,1.26,0),age,.34,hit and 1.61 or 1.16,e.direct,light)
        end
    end
    local c=gift and mint or gold
    if gift then
        local actor=s.actors[e.seat]
        if actor and actor.now then p=actor.now end
        circle(s,"Corona",p+V(0,.114,0),max(.01,r),c,u*u,.18,light and 8 or 15,age)
    end
    if blast then
        local lip=r*(inner and .56 or .75)+.12
        emit(s,"FireCrown",F(p)*A(0,inner and .68 or 0,0),lip,2.1*(1-u)+.1,lip,u)
        flashFire(s,p+V(0,.45,0),2.87*(1-u)+.12,.94*(1-u),e.index+u)
    elseif e.fx=="PearlBite" and e.level==cfg.total then
        local wave=.16+4.81*(1-(1-u)^3)
        emit(s,"FireCrown",F(p),wave,1.76*(1-u)+.07,wave,.08+.92*u)
        mesh(s.seeds,"SerpentWave",F(p)*A(0,u*.41,0),V(wave*1.25,1.47,wave*1.25),u)
    end
    for j=1,(light and 5 or gift and 6 or 13) do
        local a=j*2.4
        local h=gift and .82+u*3.72 or .7+4*u*(1-u)*(1.15+.614*sin(j))
        local x=p+V(cos(a)*r*.81,h,sin(a)*r*.81)
        if gift then
            for n=0,1 do dot(s,"Heal",F(x)*A(-.65,0,n*pi/2),V(.486,.142,.115),mint,u*u,true) end
        else
            dot(s,"Cinders",F(x)*A(0,-a,.68-u*1.3),V(.67,.158,.145)*(1-u*.93),j%2==1 and c or orange,u,true)
        end
    end
end

-- The head and the last plume release concentric pulses from the same
-- point. The wave decelerates over the turf while the inner fire persists.
local function pressure(s,ring,r,t,echo,seed)
    local duration=blue and (echo and .49 or tailTime) or (echo and .56 or .68)
    if t<0 or t>=duration then return end
    local u=t/duration
    local light=s.seeds.light
    local front=r*(echo and 1.76 or blue and 1.075 or 1.32)*(.06+.94*(1-(1-u)^2.53))
    local fade=smooth((u-.13)/.87)
    local twist=(echo and -.19 or .19)*(Display.reduce and 0 or u)
    local rim=ring*F(0,.106,0)*A(0,seed*.43+twist,0)
    local gain=echo and .78 or 1.11
    local lift=(1-u)*gain*(blue and (echo and .81 or .42) or 1)
    local drawn=mesh(s.seeds,"SerpentWave",rim,V(front,.43+2.96*lift,front),fade)
    if drawn and not light and not blue then
        mesh(s.seeds,"SerpentWave",rim*A(0,.37-.7*twist,0),
            V(front*.855,.16+1.52*lift,front*.855),.18+.82*fade)
    end
    local count=light and 7 or (blue and (echo and 9 or 11) or (echo and 11 or 15))
    for j=1,count do
        local a=j*2*pi/count+.041*sin(j*4.1)
        local ray=rim*A(0,a,0)
        local lobe=.5+.5*cos(j*2.38+seed)
        local dist=front*(.96+.076*lobe)
        local streak=ray*F(dist,.087+.12*lobe,0)*A(0,.17*lobe,.066)
        local span=(.47+.94*lobe)*(.29+lift)*1.65
        dot(s,"DragonPulse",streak,V(span,.097+.105*lift,.119+.09*lobe)*(blue and .77 or 1),
            j%3==0 and orange or ivory,.08+.92*fade)
        if not drawn then
            dot(s,"ShockFront",ray*F(front,.16,0),V(.23+.18*lift,.33+.35*lift,max(.08,front*6.46/count)),orange,fade)
        end
        if not light and j%(blue and 3 or 2)==0 then
            local curl=ray*F(dist*.94,.056,0)*A(0,pi+.27,-.12)
            wisp(s,curl,.36+.43*lift,.28+lift*(.94+.72*lobe),1.15,.12+.88*fade)
            if echo and not blue then
                emit(s,"GoldTongue",curl*F(0,.16,0),1.23*lift+.04,.41,.34,.14+.86*fade)
            end
        end
    end
end

-- Continue the dive's turn around the rim until the last link arrives.
-- A pair of curved flames rises on the far side, leaving the victim visible.
local function spiralBurst(s,item,ring,r,power,age)
    if Display.reduce or age<.035 or age>=tailTime+.64 then return end
    local route,light=item.route,s.seeds.light
    local incoming=route.sign>0 and pi or 0
    local wind=clamp((age-.035)/(tailTime-.035),0,1)
    local release=clamp((age-tailTime)/.64,0,1)
    local intensity=smooth(wind*3.6)*(1-smooth((release-.36)/.64))
    local dist=r*(.51+.31*wind+.72*(1-(1-release)^3))
    local u=route.turn*(wind*(1.39-.39*wind)*pi+.82*release)
    for k=0,1 do
        for j=0,(light and 1 or blue and 2 or 3) do
            local arc=j*(light and .57 or .36)
            local a=incoming+pi*k+u-route.turn*arc
            local f=ring*A(0,a,0)*F(dist*(1-.039*j),.21+.63*release,0)
            local curl=f*A(0,route.turn*(pi*.5+.19),-.12)
            local strength=(1-.166*j)*intensity
            local h=power*(.76+.24*sin(a))*(.68+wind*.73+3.21*sin(release*pi))
            if blue then h=h*(.52+.17*sin(a)) end
            wisp(s,curl,.33+.42*strength,h*strength+.09,(blue and .68 or 1.2)*power,1-.94*strength)
            if j==0 then
                dot(s,"RimRunner",curl,V(1.34,.28,.46)*power*(blue and .7 or 1),ivory,1-.95*strength)
            end
        end
    end
    if release<=0 then return end
    local count=light and 4 or blue and 5 or 7
    for j=1,count do
        local a=incoming+2*pi*j/count+.21*sin(j*8)+route.turn*release*.37
        local q=clamp((release-.036*(j%3))*1.12,0,1)
        local arc=4*q*(1-q)
        if arc>.01 then
            local height=(1.12+.38*sin(a)+.15*cos(j*2))*power*arc
            local lip=ring*A(0,a,0)*F(r*(.79+.65*q),.24,0)*A(0,route.turn*.44,-.24-.39*q)
            -- Lift the far rim and keep the front lip low, leaving a window
            -- into the crater even at the peak of the tail strike.
            if blue then height=height*(.46+.19*sin(a)) end
            emit(s,"FlameCurl",lip,(blue and 1.16 or 1.86)*arc+.22,3.83*height+.12,
                (blue and .85 or 1.49)*power,1-arc*(blue and .79 or .93))
            if not light then
                dot(s,"TailCinder",lip*F(-.29,2.94*height,0)*A(q*6,0,1.29),
                    V(.91,.2,.19)*power*(blue and .67 or 1),gold,1-.91*arc)
            end
        end
    end
end

-- The pit is a single disc centered on the authoritative strike. Its rim,
-- coals and flames are presentation only; none of them can deal damage.
local function crash(s,e,age,life,item)
    local light=s.seeds.light
    local p=point(s,e.x,e.y,.099)
    local ring=F(p)
    local r=(cfg.outer+cfg.spread*e.level)*s.field.scale
    local power=.68+.32*e.level/cfg.total
    local grow=1-(1-clamp(age/.185,0,1))^3
    local radius=r*(.25+.75*grow)
    local collapse=blue and smooth((age-.237)/.148)*(1-smooth((age-tailTime)/.106)) or 0
    local fade=smooth((age-(blue and 1.61 or 1.27))/(life-(blue and 1.61 or 1.27)))
    local cool=smooth((age-.56)/(life-.56))
    local heat=1-smooth((age-(blue and .872 or 1.03))/(blue and 1.019 or 1.2))
    local char=blue and rgb(24,26,50) or rgb(49,25,29)
    local echo=smooth((age-tailTime+.06)/.06)*(1-smooth((age-tailTime)/.25))
    local fire=max(1-smooth(age/(blue and .221 or .36)),(blue and .94 or .7)*echo)
    local molten=gold:Lerp(red,smooth((age-.38)/1.35))
    local basin=blue and mesh(s.seeds,"SerpentBasin",ring,V(radius,1,radius),fade)
    dot(s,"DragonCrater",ring,V(radius*1.92,.091,radius*1.92),char,.035+.965*fade)
    if not basin then
        dot(s,"BurntCore",ring*F(0,.039,0),V(radius*1.53,.077,radius*1.53),
            (blue and rgb(27,65,159) or rgb(181,47,11)):Lerp(char,cool),.095+.905*fade)
    end
    local heart=blue and (.53+.41*fire)*(1-.53*collapse) or 1.17+.24*fire
    dot(s,"PitHeart",ring*F(0,blue and .107 or .086,0),V(radius*heart,blue and .048 or .098,radius*heart),
        molten,blue and 1-(.029+.294*fire)*(1-cool) or .35+.65*cool)
    local lip=blue and ring*A(0,.862*e.id,0) or ring
    local rim=mesh(s.seeds,"SerpentRim",lip,V(radius,1.4*power,radius),fade)
    if blue and rim then rim.Color=ivory:Lerp(rgb(103,119,154),cool) end
    spiralBurst(s,item,ring,radius,power,age)
    if blue then s.seeds.detail.aftershock(s.seeds.azure,ring,r,age-tailTime,item.route.turn,light,true) end
    -- A low fan tears away along the final tangent of the dive. Keep
    -- the centre free for the remaining links and the victim silhouette.
    if not light and age<.79 and not Display.reduce then
        local forward=ring*A(0,item.route.sign>0 and pi or 0,0)
        for j=-3,3 do
            local t=clamp((age-.014*math.abs(j))/(.38+.041*(j+3)),0,1)
            local a=j*.37+.075*sin(j*7)
            local run=forward*A(0,a,0)
            local lit=item.contact or .26
            local dx=r*(.23+(1-(1-t)^2)*(.81+.31*lit+.21*cos(j*5)))
            local h=.22+t*(1-t)*(4+5*lit+2*sin(j))
            local pos=run*F(dx,h,0)
            if t<1 then
                local scale=(.65+.43*lit)*(1-t*t)
                dot(s,"BoreRock",pos*A(j+6*t,a,7*t),V(.48,.36,.31)*scale,char,t^3,true)
                dot(s,"BoreWake",pos*F(-.47,.016,0)*A(0,0,.58-1.14*t),
                    V(1.26,.156,.18)*scale,j%2==0 and ivory or orange,.13+.87*t)
            end
            if j%2==0 then
                local u=clamp((age-.09)/.7,0,1)
                local size=(.57+u*1.38)*(.8+.16*cos(j))
                dot(s,"RimSmoke",run*F(r*(.77+.57*u),.44+u*1.23,0),
                    V(1.64,.81,1.02)*size*(blue and .64 or 1),brown,1-(blue and .216 or .38)*sin(pi*u))
            end
        end
    end
    local count=light and 7 or 13
    for j=1,count do
        local a=j*2*pi/count+.169*sin(j*13+e.id)
        local ray=ring*A(0,a,0)
        local k=sin(j*2.76+e.id)
        local bend=1.03*sin(5.63*j+e.id)
        local length=radius*(.74+.23*k)*(.34+.66*smooth(age/(.17+.13*(1+k))))
        local seam=0
        if blue then
            local downrange=max(0,-item.route.sign*cos(a))
            local reach=.83+.47*downrange+.118*sin(2.8*j+e.id)
            local surge=smooth((age-tailTime-.029*k)/.153)
            length=length*reach*(.85+.31*surge)
            seam=smooth((age-tailTime+.023-.027*k)/.089)*(1-smooth((age-tailTime-.093)/.257))
        end
        local first=ray*F(.211*length,.15,.106*length*sin(2.7*j))
        local joint=first*F(.211*length,0,0)*A(0,bend,0)
        local tip=joint*F(.27*length,0,0)*A(0,-1.48*bend,0)
        local cooling=blue and smooth((age-.632-.176*k)/1.27) or cool
        local fault=blue and mesh(s.seeds,"SerpentFault",ray*F(0,.131+.003*k,0),
            V(length,1,1.18+.51*k),.05+.95*cooling)
        if fault then
            fault.Color=rgb(102,159,218):Lerp(Color3.new(1,1,1),max(fire*.59,seam)):Lerp(red,cooling)
            if not light and not Display.reduce and seam>.035 then
                local wave=clamp((age-tailTime-.023*k)/.226,0,1)
                local flash=ray*F(length*wave,.206,0)*A(0,-bend*.26,.11)
                dot(s,"FissureLight",flash,V(.186*length,.067,.126),ivory,1-.868*seam)
            end
        else
            local vein=blue and ivory:Lerp(red,cooling) or gold
            dot(s,"DragonFissure",first,V(.456*length,.067,.137+.061*k),vein,.24+.76*cooling,true)
            dot(s,"DragonFissure",joint*F(.135*length,0,0),V(.32*length,.059,.118),molten,.18+.82*cooling,true)
            dot(s,"DragonFissure",tip*F(.15*length,0,0),V(.359*length,.053,.077),orange,.21+.79*cooling,true)
        end
        if not rim then
            dot(s,"CharredRim",ray*F(radius*.856,.112,0),V(radius*.28,.296,radius*5.76/count),brown,fade)
        end
        if not light then
            local size=blue and .316+.218*k or .242+.133*k
            dot(s,"ScorchedRock",ray*F(radius*(.935+.061*k),.116,.061)*A(.3,bend,.29),
                V(size,blue and size*.94 or .28,size*1.56),char,.05+.95*fade,true)
            if not fault then
                local branch=tip*A(0,bend>=0 and 1.16 or -1.16,0)*F(.119*length,0,0)
                dot(s,"DragonBranch",branch,V(.269*length,.07,.066),blue and gold or red,.12+.88*cooling,true)
            end
        end
        -- Licks spring up from the inner wall, leaving the middle open.
        if heat>0 and (not blue or j%3~=1) then
            local beat=.5+.5*sin((Display.reduce and 3 or 11)*age+j*2.31)
            local h=(.48+.46*beat+.16*k+.76*fire+.75*echo)*power*heat
            if not Display.reduce then h=h*(.81+.19*sin(a)) end
            if blue then
                h=h*(.44+.74*beat+.179*k)*(.724+.25*sin(a))*(1-.74*collapse)
            end
            local lip=ray*F(radius*(.74+(blue and .138 or .045)*k),.24,0)*A(0,1.04+.34*beat,-.46)
            emit(s,"FlameCurl",lip,.55+.28*beat,h*1.68+.036,.64+.21*beat,.07+.93*(1-heat))
            if not light and j%2==0 and (not blue or age>.72 or sin(a)>0) then
                wisp(s,lip*A(0,.43,-.26),.41+.28*beat,h*.94+.048,.88,.09+.91*(1-heat))
            end
        end
        if not Display.reduce then
            local v=clamp(age/(.55+.108*(j%4)),0,1)
            if v<1 then
                local shard=ray*F(r*(.32+v*.92),.21+power*v*(1-v)*(9+j%4*3),0)*A(v*5,a,v*8)
                dot(s,"Ejecta",shard,V(.32,.51,.37)*(1-.6*v)*(blue and .69 or 1),j%3==1 and char or orange,v*v,true)
            end
            local z=(age*1.43+j*.63)%1
            local spark=ray*F(r*(.58+.19*k+.13*z),.19+z*(1.24+j%3),.28*sin(8*z))
            dot(s,"Afterglow",spark,V(.12,.292,.11),gold,1-sin(pi*z)*(1-cool))
        end
    end
    pressure(s,ring,r,age,false,e.id)
    pressure(s,ring,r,age-tailTime,true,e.id+2)
    -- A low eruption follows the last section into the pit. Keep the
    -- center visible during the plunge and send the debris out radially.
    if age<tailTime+.48 and not Display.reduce then
        local n=light and 5 or blue and 7 or 10
        for j=1,n do
            local ray=ring*A(0,j*2*pi/n+.08*sin(j*8),0)
            if age<tailTime then
                local v=(age*6+j*.47)%1
                local reach=blue and .71-.6*v or .21+.61*v
                local pos=ray*F(r*reach,.29+sin(pi*v)*(.81+.27*(j%4)),0)
                dot(s,"BoreEmber",pos*A(0,0,1.03-v*1.87),V(.79,.14,.14),j%2==0 and gold or ivory,v*v)
            else
                local v=clamp((age-tailTime)/.48,0,1)
                local pos=ray*F(r*(.22+(1-(1-v)^2)*(1+.17*sin(j))),.24+v*(1-v)*(9+j%4*3),0)
                dot(s,"BlastStone",pos*A(v*9,j,v*4),V(.47,.32,.31)*(1-v*.6),j%3==0 and orange or char,v*v,true)
                if not light then
                    emit(s,"FlameCurl",pos*A(0,0,1.22-v*2.2),1.38*(1-v)+.07,.47,.49,.1+.9*v)
                end
            end
        end
    end
    if heat>0 then
        local extent=radius*.87*(1-.244*collapse)
        local alpha=blue and 1-(.16+.561*fire)*heat or .13+.87*(1-heat)
        emit(s,"FireCrown",ring*F(0,.106,0),extent,
            power*(.56*heat+(blue and 1.31 or 2.33)*fire)+.032,extent,alpha)
    end
    if age<.27 or echo>0 then
        local flash=Display.peak*(item.contact or .26)*(age>=tailTime and .22 or .59)
        flashFire(s,p+V(0,.37,0),r*(.47+.36*fire),(.11+flash)*fire,item.route.turn*age)
    end
end

return {body=body,pearl=pearl,burst=burst,crash=crash}
end
local warm,azure=painter(false),painter(true)
local function style(s,i)
    return s.actors and s.actors[i] and s.actors[i].torchFive and azure or warm
end

function FX.draw(s,now,time)
    local pool=s.seeds
    local parts=pool.serpents
    local events=pool.emberEvents
    s.serpentLift=nil
    if not parts and not events then
        if pool.spines then pool.detail.skin.finish(pool) end
        return
    end
    local before=pool.n+pool.used
    local shade,lift,hotShade,coldShade=0,0,0,0
    -- Reserve the normal projectile budget even during a mirror match.
    local base=pool.cap
    pool.cap=base+(pool.light and 185 or 375)
    if parts then
        local alpha=clamp((now-s.received)/(s.blend or .033),0,1)
        for i=1,2 do
            local item=parts[i]
            if item then
                local artist=style(s,i)
                local dim,height=artist.body(s,i,item,alpha,time)
                if artist==azure then coldShade=dim else hotShade=dim end
                shade,lift=max(shade,dim),max(lift,height)
                if time<item.d.at+cfg.duration then
                    for _,q in ipairs(item.d.drops) do artist.pearl(s,i,item.d,q,time) end
                end
            end
        end
    end
    dusk(s,shade,coldShade/max(.001,hotShade+coldShade))
    if events then
        local light=pool.light
        local slams=0
        for _,item in ipairs(events) do
            if item.route and now-item.at<1.4 then slams=slams+1 end
        end
        if slams>1 then
            pool.light=true
            pool.cap=max(pool.cap,base+248)
        end
        for j=#events,1,-1 do
            local item=events[j]
            local age=now-item.at
            if item.layers and item.route and not item.mixed and age>=.14 then
                item.mixed=true
                local level=item.contact or .31
                for _,layer in ipairs(item.layers) do layer.gain=layer.gain*level end
            end
            if item.layers then Audio.drawLayers(s,item.layers,now,age) end
            if item.kick and age>=tailTime then
                if item.contact and age<tailTime+.1 then
                    local blue=style(s,item.e.seat)==azure
                    local power=blue and .396+.019*item.e.level or .184+.014*item.e.level
                    item.kick(s,now,-.31*item.route.sign,.95,power*item.contact,blue and .259 or .213,Dragon.impulse)
                end
                item.kick=nil
            end
            if age>=item.life then table.remove(events,j)
            elseif item.route then
                local artist=style(s,item.e.seat)
                lift=max(lift,item.lift*(1-smooth(age/.62)))
                if age<tailTime*1.14 then artist.body(s,item.e.seat,item,1,time,age) end
                artist.crash(s,item.e,age,item.life,item)
            elseif item.e.fx~="SerpentDive" and not pool.v.result then
                local e=item.e
                style(s,e.fx=="SerpentHit" and 3-e.seat or e.seat).burst(s,e,age,item.life,item.paired)
            end
        end
        pool.light=light
    end
    if lift>0 then s.serpentLift=lift end
    if pool.spines then pool.detail.skin.finish(pool) end
    pool.cap=base+pool.n+pool.used-before
    if parts and not parts[1] and not parts[2] then pool.serpents=nil end
    if events and #events==0 then pool.emberEvents=nil end
end
return FX
end
