-- Local fruit and juice renderer. Gameplay owns drop positions and wet intervals.
local S=game:GetService("ReplicatedStorage")
local Rig=require(S:WaitForChild("MelonRig"))
local Rules=require(S:WaitForChild("Combat"))
local Display=require(S:WaitForChild("DisplaySettings"))
local Audio=require(S:WaitForChild("CourtAudio"))
local drops=require(S:WaitForChild("SprayShapes"))
local M={pose=Rig.pose,model=Rig.model,sample=Rig.sample}
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,pi,min,max=math.sin,math.cos,math.pi,math.min,math.max
local red,coral,pink,cream=rgb(211,44,64),rgb(255,77,88),rgb(255,134,129),rgb(255,224,141)
local green,ink,stone=rgb(125,192,52),rgb(62,37,40),rgb(59,70,48)
local up=V(0,1,0)
local function rand(i) return (sin(i*13.2713)*8317.414)%1 end
local function clip(x) return min(1,max(0,x)) end
local function place(s,x,y)
    local a,b=Rules.toWorld(s.field,x,y)
    return V(a,s.field.y+.062,b)
end
local function group(root,name)
    local f=Instance.new("Folder")
    f.Name,f.Parent=name,root
    return {root=f,slots={},court=true}
end
local Storm=require(S:WaitForChild("MelonStorm"))(group,place)
local function get(s)
    if not s.fruitFX then
        local a=group(s.root,"FruitCourt")
        a.drops,a.pools,a.splash,a.dots,a.dropsFX={}, {}, {}, {}, {}
        s.fruitFX=a
    end
    return s.fruitFX
end
local function stamp(set,key,v,x,y,z,color,fade,angle)
    Rig.put(set,key,C(v)*A(0,angle or 0,0),V(x,y,z),color,clip(fade))
end
-- The opaque silhouettes near the rim are cosmetic, the large translucent
-- ellipse has exactly the same radius and center as the server circle.
local function slick(set,v,d,id,age,left,friendly)
    local w=clip(left/.46)
    local h=.005*(id%7)
    v=v+up*(.008+h)
    local a=id*2.11
    local settle=Display.reduce and 1 or 1-(1-clip(age/.30))^3
    stamp(set,"JuiceFootprint",v,d,.023,d,red,1-.50*w)
    stamp(set,"WatermelonJuice",v+up*.015,d*(.54+.37*settle),.025,d*(.62+.32*settle),coral,1-.50*w,a)
    local sparse=Display.sparse
    for j=1,11 do
        local yaw=a+j*2.4
        local x=V(cos(yaw),0,sin(yaw))
        local offset=(.285+rand(j+id)*.13)*d*(.57+.43*settle)
        stamp(set,"Scallop"..j,v+x*offset+up*.019,d*(.93-2*offset/d),.026,d*(.14+rand(j+.8)*.16),
            j%3==1 and pink or j%3==2 and coral or red,1-(.3+.17*rand(id-j))*w,-yaw)
        local p=v+x*(d*(.16+.29*rand(j+id*11)))+up*.045
        local glint=(j%3)==1
        local bubble=Display.reduce and .93 or .88+.12*sin(age*4+j)
        local r=d*(glint and .053*bubble or .027)
        stamp(set,"JuiceFleck"..j,p,r,.029,r*.48,glint and (friendly and rgb(126,255,198) or cream) or ink,1-.84*w,-yaw+1.45)
        if j%2==0 then
            local edge=clip(age/.19)*(.36+.07*rand(j+id))
            local wave=Display.reduce and 0 or .014*sin(4*age+j)
            local shine=v+x*(d*(edge+wave))+up*.064
            stamp(set,"Drip"..j,v+x*(.485*d)+up*.02,.19+.16*rand(j),.046,.169,red,1-.63*w)
            if not sparse then
                stamp(set,"JuicePearl"..j,shine,.09+.21*rand(j+id),.055,.085,cream,1-.6*w,-yaw+1.49)
                stamp(set,"JuicePearlSide"..j,shine+V(-x.Z,0,x.X)*.21,.076,.04,.064,pink,1-.84*w)
            end
        end
    end
end
local function splash(a,v,id,index,seed,now,spectating,outcome,chain)
    local big,cut=id=="giant",id=="slice"
    local miss=outcome=="miss"
    local n=big and 58 or 34
    local r=big and 3.36 or 2.18
    if cut then
        n=chain==3 and 30 or chain==2 and 22 or 18
        r=1.36*(chain==3 and 1.65 or chain==2 and 1.25 or 1)
    end
    if miss then
        n,r=cut and 6 or big and 18 or 10,cut and .88 or r*.72
    elseif outcome=="splash" then
        n,r=n*.62,r*.78
    end
    n=math.floor(n*(Display.sparse and .54 or 1)*(Display.reduce and .57 or 1)*(spectating and .50 or 1))
    table.insert(a.splash,{v=v,t=now,id=id,seed=seed*5.03+index,n=max(3,n),r=r,miss=miss})
end
local function splatter(b,now)
    local count,shards,wet=0,0,0
    local function oval(name,cf,size,color,alpha)
        if alpha>=1 or count+wet>=150 then return end
        count=count+1
        local p=b.dots[count]
        if not p then p=Rig.part(b.root,name) b.dots[count]=p end
        p.Name,p.CFrame,p.Size,p.Color,p.Transparency=name,cf,size,color,clip(alpha)
    end
    for i=#b.splash,1,-1 do
        local e=b.splash[i]
        local t=now-e.t
        if t>.74 then table.remove(b.splash,i) else
            local r=e.r
            local s=clip(t/.43)
            local rise=1-(1-s)^4
            -- Thin, uneven sheets fan out horizontally and leave an open
            -- center for the warm impact glints. No full-screen flash.
            if e.id=="slice" and t<.41 then
                local f=t/.41
                for j=1,(Display.sparse or Display.reduce) and 2 or 4 do
                    local k=e.seed+j
                    local a=j*pi*.5+e.seed
                    local range=(.68+.49*rand(k))*r*(1-(1-f)^2)
                    local y=.14+4*f*(1-f)*(.39+.78*rand(k+3))*r
                    local pos=e.v+V(cos(a)*range,y,sin(a)*range)
                    local cf=C(pos)*A(f*6+k,-a,f*8+.8*k)
                    local fade=clip((f-.52)/.48)
                    shards=shards+1
                    Rig.put(b,"RindShard"..shards,cf,V(.43,.48,.17)*(.82+.32*rand(k))*(1-.58*fade),coral,fade,"Shard")
                end
            end
            for j=1,e.miss and 0 or 11 do
                local ang=j*2*pi/11+e.seed
                local reach=rand(j+e.seed)
                local h=(.14+.34*reach)*r*(1-s)
                local radial=(.55+.23*reach)*r*rise
                local pos=e.v+V(cos(ang)*radial,.066+h*.73,sin(ang)*radial)
                oval("JuiceCrown",C(pos)*A(0,-ang,.26+.58*reach-.60*s),
                    V(r*(.33+.55*reach),r*(.067+.108*(1-s)),r*(.23+.19*reach)),j%2==1 and coral or pink,.17+.83*s)
                if j%2==1 then
                    local p=e.v+V(cos(ang)*r*.35*rise,.42+rise*(.29+reach*.49),sin(ang)*r*.35*rise)
                    local sparkle=1-clip(t/.28)
                    oval("PipFlash",C(p)*A(0,-ang,.33),V(.037+.148*sparkle,.065+.134*sparkle,.028+.18*sparkle),cream,1-sparkle)
                end
            end
            for j=1,e.n do
                local k=e.seed+j
                local f=t/(.28+.44*rand(k*2.31))
                if f<1 then
                    local a=k*2.4
                    local travel=r*(.56+.86*rand(k))*(1-(1-f)^2)
                    local y=.11+4*f*(1-f)*r*(.18+.83*rand(k*1.71))
                    local pos=e.v+V(cos(a)*travel,y,sin(a)*travel)
                    local fade=clip((f-.52)/.48)
                    local d=r*(1-.68*fade)
                    local tint,size,label
                    if j%6==0 then
                        tint,size,label=green,V(.23,.046,.135)*d,"Peel"
                    elseif j%4==1 then
                        tint,size,label=ink,V(.057,.046,.119)*d,"Seed"
                    elseif j%5==0 then
                        tint,size,label=cream,V(.061,.112,.067)*d,"Fleck"
                    else
                        tint,size,label=j%2==0 and coral or red,V(.082,.085+.127*rand(k),.069)*d,"Juice"
                    end
                    if label=="Juice" and count+wet<150 then
                        local vel=V(cos(a)*2*(1-f),4*(1-2*f)*(.18+.83*rand(k*1.71)),sin(a)*2*(1-f))
                        local stretch=1+.62*(1-f)^3+.34*f*f
                        local dropSize=V(size.X,size.Z,size.Y*stretch)
                        local cf=CFrame.lookAt(pos,pos+vel)
                        local p=b.dropsFX[wet+1]
                        if not p then
                            p=not Display.sparse and drops.clone("JuiceDrop") or Rig.part(b.root,"Juice")
                            p.Name,p.Parent="Juice",b.root
                            b.dropsFX[wet+1]=p
                        end
                        wet=wet+1
                        p.CFrame,p.Size,p.Color,p.Transparency=cf,dropSize,tint,.098+.902*fade
                        if j%3==0 and not Display.sparse then
                            oval("PulpDew",C(pos+V(-.019,.028,.017)*d),V(.038,.024,.035)*d,pink,.18+.82*fade)
                        end
                    elseif label~="Juice" then
                        oval(label,C(pos)*A(2.6*f+k,-a,f*5),size,tint,fade)
                    end
                end
            end
        end
    end
    for i=count+1,b.used or 0 do b.dots[i].Transparency=1 end
    for i=shards+1,b.shards or 0 do b.slots["RindShard"..i].p.Transparency=1 end
    for i=wet+1,b.wet or 0 do b.dropsFX[i].Transparency=1 end
    b.shards,b.used,b.wet=shards,count,wet
end
function M.event(scene,e,now,localGame,pulseCamera)
    local a=get(scene)
    if e.kind=="rain" or e.wave then
        Storm.event(scene,a,e,now,localGame,pulseCamera)
        return
    end
    local big=e.fruit=="giant"
    local cut=e.fruit=="slice"
    if e.kind=="splat" then
        splash(a,place(scene,e.x,e.y),e.fruit,e.index,e.id,now,not localGame,e.outcome,e.chain)
        if localGame and big then
            Audio.play(scene,"wallNut",now,e.outcome=="miss" and .37 or .74,.74,"melonBody")
            a.wetAt=now+.066
        end
        if localGame and e.outcome=="miss" then
            Audio.play(scene,cut and "melonPop" or "melonSmash",now,cut and .23 or .37,1.31,"fall"..e.seat)
        end
    elseif localGame and e.kind=="hit" then
        local chain=e.chain or 1
        local gain=big and 1.1 or cut and (.61+.14*chain) or .91
        local pitch=big and .83 or cut and (chain==3 and .91 or 1+.13*chain) or 1.09
        local power=big and .26 or cut and (chain==3 and .148 or chain==2 and .085 or .054) or .115
        local key="fruitHit"..e.seat.."_"..chain
        Audio.play(scene,cut and "melonPop" or "melonSmash",now,gain*(e.direct and 1 or .64),pitch,key)
        if chain==3 then Audio.play(scene,"melonSmash",now,e.direct and .78 or .46,1.06,key.."end") end
        pulseCamera(scene,now,big and 0 or e.nx,big and 1 or e.ny,power*(e.direct and 1 or .53),big and .20 or chain==3 and .13 or .087)
    elseif localGame and e.kind=="toss" then
        Audio.play(scene,big and "melonLift" or "melonThrow",now,cut and .52 or .88,
            big and .94+.038*e.index or cut and 1.24+.07*e.index or 1,"throw"..e.seat)
    elseif localGame and e.kind=="sprout" then
        Audio.play(scene,"melonCharge",now,.88,1,"rise"..e.seat)
    end
end
local function sweep(t)
    for k,item in pairs(t) do
        if item.keep then item.keep=nil else item.root:Destroy() t[k]=nil end
    end
end
local function drop(a,id,origin,target,fruit,dt,alpha,height,d)
    local item=a.drops[id]
    if not item then
        item=group(a.root,"Drop_"..fruit)
        a.drops[id]=item
        item.start=origin
    end
    item.keep=true
    local big=fruit=="giant"
    local travel=Rules.melonTravel(fruit,alpha)
    local pos=item.start:Lerp(target+up*(d*.29),travel)
    local arc=4*alpha*(1-alpha)
    if big then arc=arc*(.84+.43*alpha) end
    pos=pos+up*(height*arc)
    local orient=fruit=="slice" and A(.06+alpha*1.06,alpha*.65,alpha*4.2) or A(.42,dt*3.4,1.2+dt*8.9)
    -- Grow from the visible fruit in the opening during the first
    -- instant of flight. Fall marker, hit radius and duration stay fixed.
    local emerge=big and clip(dt/.097) or 1
    Rig.fruit(item,fruit,C(pos)*orient,d*(.60+.40*emerge*(2-emerge)))
    local ground=V(pos.X,target.Y,pos.Z)
    local shade=d*(.66+alpha*.6+(big and .46*clip((alpha-.72)/.28)^2 or 0))
    if fruit=="slice" then
        for i=1,2 do
            local f=clip(alpha-.048*i)
            local v=item.start:Lerp(target+up*(d*.29),Rules.melonTravel(fruit,f))+up*(height*4*f*(1-f)-.12*i)
            local radius=.21-.037*i
            local fade=Display.reduce and 1 or 1-.9*clip(alpha*7)*clip((1-alpha)*6)
            if not Display.reduce or item.slots["TrailingPulp"..i] then
                stamp(item,"TrailingPulp"..i,v,radius,radius,radius,i==1 and coral or pink,fade)
            end
        end
    end
    stamp(item,"DropShade",ground,shade,.049,shade*.82,stone,.43+.36*arc)
    local width=big and 2.13+.83*alpha or fruit=="slice" and .91 or 1.35
    stamp(item,"FallSpot",target+up*.026,width,.044,width,red,.73-.27*alpha)
    stamp(item,"LandingSeed",target+up*.059,.21,.053,.21,cream,.13)
end
-- Draw at the local ground intersection every frame. The server uses the same
-- centers and radii to resolve impacts. Dash vertices trace the outer envelope
-- of the three overlapping circles during a slice volley.
local function aim(scene,a,now)
    local seat=scene.seat
    local b=seat and scene.snapshot and scene.snapshot[seat]
    if not b or scene.phase~="fight" or b.kind~="Melon" then
        if a.aim then a.aim.root:Destroy() a.aim=nil end
        return
    end
    a.aim=a.aim or group(a.root,"MelonAim")
    if scene.queuedSpot and (now>=scene.queuedUntil or
        (not b.holding and b.targetX==scene.queuedSpot.x and b.targetY==scene.queuedSpot.y)) then
        scene.queuedSpot=nil
    end
    local spot=scene.spot or scene.queuedSpot
    local plan,_,assist=Rules.melonPlan(b,scene.snapshot[3-seat],spot)
    if b.slicePlan then plan=b.slicePlan end
    local cut=#plan==3
    local cfg=Rules.melon[b.load]
    local r,core=cfg.radius*scene.field.scale,cfg.core*scene.field.scale
    local tracking=spot or b.targetX
    local edge=tracking and rgb(255,220,107) or rgb(130,238,210)
    local fill=b.load=="giant" and coral or cream
    local center=plan[cut and 2 or 1]
    local q=place(scene,center.x,center.y)
    local raw=spot and place(scene,spot.x,spot.y) or q
    stamp(a.aim,"Cursor",raw+up*.14,.24,.09,.24,cream,spot and assist>0 and .03 or 1)
    local time=scene.sim+min(.12,now-scene.received)
    local left=max(0,b.nextShot-time)
    local span=Rules.plants.Melon.interval/(b.iceUntil and Rules.double.attackRate or 1)
    local progress=clip(1-left/span)
    local close=Display.reduce and 0 or clip(1-left/.20)
    local radius=core*(.69-.36*close)
    for j=1,16 do
        local k=j*pi/8
        stamp(a.aim,"Charge"..j,q+V(cos(k)*radius,.105,sin(k)*radius),
            .102+.04*close,.042,.30,edge,j<=progress*16 and .03 or .8,-k)
    end
    -- Merge arcs of the three circles without rotating the fan away from
    -- the target. The outer line remains on the true damage boundary.
    local used=0
    for j=-1,1 do
        local p=plan[cut and j+2 or 1]
        local show=cut or j==0
        local v=place(scene,p.x,p.y)+up*(.012*j+.009)
        stamp(a.aim,"Splash"..j,v,2*r,.025,2*r,edge,show and (cut and .932 or .88) or 1)
        stamp(a.aim,"Core"..j,v+up*.041,2*core,.026,2*core,fill,show and (cut and .89 or .78) or 1)
        stamp(a.aim,"Mark"..j,v+up*.083,.39,.084,.39,coral,show and .03 or 1)
        if show then
            local steps=cut and 16 or 24
            for n=1,steps do
                local k=n*2*pi/steps
                local dx,dy=cos(k),sin(k)
                local visible=true
                if cut then
                    for idx,c in ipairs(plan) do
                        if idx~=j+2 and (p.x+dx*cfg.radius-c.x)^2+(p.y+dy*cfg.radius-c.y)^2<cfg.radius^2-.001 then
                            visible=false break
                        end
                    end
                end
                if visible then
                    used=used+1
                    stamp(a.aim,"Edge"..used,v+V(dx*r,.059,dy*r),.114,.046,r*4/steps,edge,.09,-k)
                end
            end
        end
    end
    for i=used+1,a.aim.used or 0 do a.aim.slots["Edge"..i].p.Transparency=1 end
    a.aim.used=used
end
function M.draw(scene,now)
    local a=get(scene)
    if a.wetAt and now>=a.wetAt then
        if now-a.wetAt<.08 then Audio.play(scene,"melonPop",now,.49,1.19,"melonTail") end
        a.wetAt=nil
    end
    local t=scene.sim+min(.12,now-scene.received)
    aim(scene,a,now)
    Storm.draw(scene,a,now,t)
    for _,s in ipairs(scene.fruit) do
        local dt=t-s.born
        if s.wave and dt>=0 then
            Storm.meteor(scene,a,s,now,clip(dt/(s.land-s.born)))
        elseif dt>=0 and t<s.land then
            local u=scene.actors[s.owner]
            local big=s.fruit=="giant"
            local start=place(scene,s.x,s.y)+up*(big and 3.39 or 2.8)
            if dt<.12 and big and u.nozzle then start=u.nozzle end
            if dt<.12 and not big and u.cradle then start=u.cradle end
            drop(a,s.id,start,place(scene,s.tx,s.ty),s.fruit,dt,dt/(s.land-s.born),
                big and 8.15 or s.fruit=="slice" and 2.49 or 3.85,big and 2.91 or s.fruit=="slice" and 1.51 or 1.67)
        end
    end
    sweep(a.drops)
    for _,p in ipairs(scene.puddles) do
        local q=a.pools[p.id] or group(a.root,"Juice_"..p.owner)
        a.pools[p.id],q.keep=q,true
        if p.wave then
            Storm.crater(scene,q,p,t)
        else
            slick(q,place(scene,p.x,p.y),2*Rules.melon.puddle*scene.field.scale,p.id,t-p.at,p.untilTime-t,scene.seat==p.owner)
        end
    end
    Storm.settle(scene,a,t)
    sweep(a.pools)
    splatter(a,now)
end

-- This sequence only poses the rigs. All times below are offsets from the
-- shared finishing hit, so late observers sample the same throw and spray.
local function ramp(t,a,b)
    local f=clip((t-a)/(b-a))
    return f*f*(3-2*f)
end
local function arc(x)
    x=clip(x)
    return 4*x*(1-x)
end
local function spinSpray(s,a,w,t,light)
    if t<=.48 or t>=1.96 or light then return end
    local layer=a.drops.spin or group(a.root,"SpinSpray")
    a.drops.spin,layer.keep=layer,true
    local pivot=w.pos+up*1.52
    local scale=ramp(t,.48,.76)*(1-ramp(t,1.48,1.96))
    -- Scattered pulp and pips pick up angular momentum from the basket.
    -- Stagger the two streams so neither draws a continuous ring.
    local n=max(4,math.floor(18*s.density))
    for j=1,n do
        local f=((j-1)%9)/9
        local angle=w.spin+pi+f*2.07+(j>9 and pi or 0)
        local arm=s.axis*cos(angle)+up*sin(angle)
        local r=(2.74+.92*f+.34*rand(j))*scale
        local v=pivot+arm*r+s.side*((rand(j*21)-.5)*1.38)
        local d=(.12+.185*rand(j*4))*(1-.47*f)*scale
        local color=j%5==0 and ink or j%4==0 and cream or j%2==0 and pink or coral
        Rig.put(layer,"Fling"..j,C(v)*A(0,-s.yaw,angle),V(1,1.61,.93)*max(.012,d),color,1-scale*(.96-.56*f))
    end
    for j=n+1,layer.count or 0 do layer.slots["Fling"..j].p.Transparency=1 end
    layer.count=n
end
local function smash(s,a,t)
    if t<0 or t>=.61 then return end
    local layer=a.drops.smash or group(a.root,"DunkBurst")
    a.drops.smash,layer.keep=layer,true
    local center=s.b+up*1.34
    local fade=ramp(t,.033,.143)
    local squash=clip(t/.106)
    stamp(layer,"CrushedFruit",center-up*(squash*.65),3.68+1.07*squash,2.69-1.94*squash,3.13,coral,fade,-s.yaw)
    -- The open wedges have a striped outside and a cut red face. They separate
    -- at the contact point, then fall under gravity as the juice thins out.
    local n=max(3,math.ceil(9*s.density))
    for i=1,n do
        local yaw=i*2*pi/n+.53
        local k=rand(i+9)
        local u=clip(t/(.46+.15*k))
        local r=(.82+(4.16+2.3*rand(i*2))*u*(1.33-.33*u))*(Display.reduce and .61 or 1)
        local h=1.34*(1-u)+.2+arc(u)*(.92+2.02*k)*(Display.reduce and .43 or 1)
        local v=s.b+V(r*cos(yaw),h,r*sin(yaw))
        local size=(.75+.64*rand(i*3))*(1-.55*u)
        local cf=C(v)*A(.31+u*(Display.reduce and 1 or 6),-yaw,.63+u*(2.8+2*k))
        Rig.put(layer,"FlyingRind"..i,cf,V(.98,1,.54)*size,coral,ramp(u,.63,.99),"Shard")
    end
    for i=n+1,layer.count or 0 do layer.slots["FlyingRind"..i].p.Transparency=1 end
    layer.count=n
    local age=clip(t/.36)
    local open=1-(1-age)^2
    for i=1,7 do
        local angle=i*2*pi/7+.14
        local h=(1.1+1.64*rand(i))*(Display.reduce and .47 or 1)
        local radius=1.16+2.24*open
        local v=s.b+V(cos(angle)*radius,.16+h*arc(age)*.85,sin(angle)*radius)
        Rig.put(layer,"PulpFan"..i,C(v)*A(0,-angle,1.18-age*.94),
            V(.97+1.62*arc(age),.19+.42*(1-age),.92-.56*age),i%2==1 and red or pink,.06+.94*ramp(age,.35,1))
    end
end

function M.finish(s,scene,w,l,FX)
    local now,impact=s.t,w.impact
    local dt=now-impact
    -- Compress, jump, turn twice, hang briefly, then accelerate into the hit.
    local t=now
    local light=Display.reduce
    local plant=ramp(t,.12,.405)*(1-ramp(t,.405,.56))
    local takeoff=clip((t-.43)/.99)
    local plunge=clip((dt+.411)/.411)
    local fall=plunge*plunge*(.64+.36*plunge)
    local back=clip((dt-.081)/.389)
    local recover=back*(2-back)
    local rise=takeoff*(2-takeoff)
    local peak=light and 2.24 or 5.46
    local height=peak*rise+(1.29-peak)*fall-1.29*back*back+(light and .27 or .94)*arc(back)
    local travel=(s.b-s.a).Magnitude-3*Rules.visualScale
    local advance=travel*(.73*ramp(t,.43,1.58)+.27*fall)-2.39*recover
    local landing=arc((dt-.42)/.19)
    local coiled=ramp(t,.39,.73)*(1-ramp(dt,.31,.51))
    local grow=ramp(t,.79,1.64)
    local swing=ramp(dt,-.428,-.014)*(1-ramp(dt,.082,.457))
    local hang=ramp(t,1.32,1.63)*(1-ramp(dt,-.35,-.04))
    local held=ramp(dt,-.043,.0)*(1-ramp(dt,.081,.215))
    local turn=ramp(t,.492,1.55)
    w.pos=w.pos+s.axis*(advance-.69*plant)+up*height
    w.spin=(light or turn>=1) and 0 or -4*pi*turn
    w.tilt=.19*plant+.31*hang-.48*plunge*(1-recover)+.126*landing
    w.squash=.294*plant-.125*arc((t-.434)/.3)+.121*coiled+.20*held+.193*landing
    w.yaw=w.yaw+(s.axis.X<0 and -1 or 1)*(.30*hang+.175*plant)
    w.dunk={drive=coiled,grow=grow,swing=swing,wind=hang,age=dt,height=height,brace=plant}
    l.squash=l.squash+.185*held
    l.tilt=l.tilt+.195*hang
    s.slamLift=height/5.46
    if dt<s.duration-impact then
        local a=get(s)
        spinSpray(s,a,w,t,light)
        smash(s,a,dt)
        if dt>=0 and not a.split then
            a.split=true
            splash(a,s.b,"giant",1,12,impact,not s.localGame)
        end
        sweep(a.drops)
        splatter(a,now)
    elseif s.fruitFX then
        s.fruitFX.root:Destroy()
        s.fruitFX=nil
    end
    FX.burst(s,.443,"leaf",s.a-s.axis*.52+up*.15,24,3.23,.442,true)
    FX.burst(s,impact,"leaf",s.b+up*.27,23,5.69,.481,true)
    FX.burst(s,impact+.475,"leaf",s.b-s.axis*(3*Rules.visualScale+2.39)+up*.12,11,2.09,.235,true)
    FX.sound(s,.158,"melonCharge",.84,.92,"load")
    FX.sound(s,.428,"melonLift",1.06,1.09,"leap")
    FX.sound(s,.704,"melonThrow",.75,1.04,"spin1")
    FX.sound(s,1.078,"melonThrow",.83,1.28,"spin2")
    FX.sound(s,impact-.392,"brushNut",.94,.87,"swing")
    FX.sound(s,impact-.204,"melonThrow",1.13,.83,"slam")
    FX.sound(s,impact,"melonSmash",1.30,.80,"pulp")
    FX.sound(s,impact,"wallNut",1.08,.71,"weight")
    FX.sound(s,impact+.086,"melonPop",.90,1.12,"split")
    FX.sound(s,impact+.476,"leaf",.69,.81,"settle")
    FX.beat(s,scene,.44,.285,.144)
    FX.beat(s,scene,impact,1,.32)
    FX.beat(s,scene,impact+.475,.22,.12)
end
return M
