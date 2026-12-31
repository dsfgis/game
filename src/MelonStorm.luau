-- Presentation for the existing 3 / 5 / 2 / 1 attack. All world positions,
-- contact times, damp areas and damage come from the replicated match.
local S=game:GetService("ReplicatedStorage")
local Rules=require(S:WaitForChild("Combat"))
local Rig=require(S:WaitForChild("MelonRig"))
local D=require(S:WaitForChild("DisplaySettings"))
local Audio=require(S:WaitForChild("CourtAudio"))
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local cos,sin,pi,min,max,abs=math.cos,math.sin,math.pi,math.min,math.max,math.abs
local up=V(0,1,0)
local white,cream,lemon=rgb(255,255,255),rgb(255,247,194),rgb(255,203,45)
local jade,lime,orange=rgb(49,220,107),rgb(187,252,65),rgb(255,105,27)
local red,rose,peach=rgb(224,33,63),rgb(255,75,83),rgb(255,167,131)
local dark,dirt,dust=rgb(57,24,30),rgb(83,44,23),rgb(214,162,95)
local sizes={1.5,1.79,2.85,5.02}
local colors={jade,lime,lemon,orange}
local power={.076,.112,.289,.52}
local intensity={.30,.45,.70,1}
local fragments={9,12,26,42}
local voices={.46,.57,1.04,1.32}
local waves=Rules.melon.rain
local last=waves[#waves]
local duration=(last.first+last.air)/60
local function clip(t) return max(0,min(1,t)) end
local function ease(t)
    t=clip(t)
    return t*t*(3-2*t)
end
local function arc(t) t=clip(t) return 4*t*(1-t) end
local function rand(k) return (sin(13.43*k)*9172.31)%1 end
local function radial(a) return V(cos(a),0,sin(a)) end
local function spin(a) return A(0,-a,0) end
local function light(scene) return D.reduce or D.sparse or not scene.seat end

-- Each group retains its parts until the end of its own animation. A quality
-- change can hide an optional layer without leaking its previous pose.
local function put(g,key,cf,size,tint,opacity,shape,glow)
    if opacity<=.007 then return end
    local geometry=shape and (shape=="Striped" or shape=="Shard" or shape=="Blade") and shape
        or shape and "Storm"..shape
    Rig.put(g,key,cf,size,tint,1-clip(opacity),geometry)
    local item=g.slots[key]
    item.fx=true
    item.p.Material=glow and D.peak>=.9 and Enum.Material.Neon or Enum.Material.SmoothPlastic
    if item.mesh and shape~="Striped" and shape~="Shard" and shape~="Blade" then item.p.Color=tint end
end
local function finish(g)
    for _,s in pairs(g.slots) do
        if s.fx==false then s.p.Transparency=1
        elseif s.fx then s.fx=false end
    end
end
local function ring(g,key,cf,r,h,tint,strength)
    if strength<.01 or r<.035 then return end
    if Rig.stormReady("Ripple") then
        put(g,key,cf,V(2*r,h,2*r),tint,strength,"Ripple",true)
    else
        for j=1,10 do
            put(g,key..j,cf*spin(j*pi/5)*C(r,0,0),V(h,h,r*.61),tint,strength,nil,true)
        end
    end
end
local function beam(g,key,start,tail,w,color,opacity,shape)
    local d=tail-start
    if d.Magnitude<.035 or opacity<.01 then return end
    local cf=CFrame.lookAt((start+tail)*.5,start,abs(d.Unit.Y)>.97 and V(0,0,1) or up)
    put(g,key,cf,V(w,w,d.Magnitude),color,opacity,shape,true)
end
local function flare(g,key,p,size,tint,f)
    if f<.008 or D.peak==0 then return end
    local cf=C(p)*A(.76,0,0)
    if Rig.stormReady("Star") then
        put(g,key,cf,V(size,.07,size*1.24),tint,f*D.peak,"Star",true)
    else
        put(g,key,cf,V(size,.09,size*.11),tint,f*D.peak,nil,true)
        put(g,key.."V",cf,V(size*.1,.09,size),tint,f*D.peak,nil,true)
    end
end
local function kick(t)
    return cos(4.7*pi*t-.65)*(1-t)^1.68-.19*sin(pi*clip((t-.56)/.44))*(1-t)
end

return function(group,place)
local Storm={}
function Storm.event(scene,a,e,now,localGame,pulse)
    if e.kind=="rain" then
        if localGame then Audio.play(scene,"melonCharge",now,.96,1.14,"rainLoad") end
    elseif e.kind=="splat" then
        local w=e.wave
        a.impacts=a.impacts or {}
        local g=group(a.root,"MelonImpact")
        g.at,g.base,g.wave,g.seed,g.owner=now,place(scene,e.x,e.y),w,e.drop*2.71,e.seat
        g.side=(e.index%2==0 and 1 or -1)*(e.seat==1 and 1 or -1)
        g.short,g.hit=light(scene),e.outcome~="miss"
        g.direct=e.outcome=="direct"
        g.weight=g.direct and 1 or g.hit and .64 or .33
        a.impacts[e.drop]=g
        if localGame then
            local volume=voices[w]*g.weight
            if g.direct and w>=3 then scene.gatherUntil=max(scene.gatherUntil or 0,now+(w==4 and .24 or .11)) end
            local pitch=({1.31,1.16,.92,.76})[w]
            Audio.play(scene,"wallNut",now,volume*(w<3 and .69 or 1.12),pitch*.85,"rainStone"..e.seat)
            Audio.play(scene,"melonSmash",now,volume,pitch,"rainPulp"..e.seat)
            if w>=3 then Audio.play(scene,"crack",now,.68*volume,.86*pitch,"rainCrack"..e.seat) end
            if w==4 and g.hit then Audio.play(scene,"droneBlast",now,.76*g.weight,.84,"kingThud") end
            pulse(scene,now,-g.side*.24,.97,power[w]*(g.hit and g.weight or .13),({.103,.125,.215,.343})[w],kick)
        end
    end
end
local function sky(scene,a,t)
    if not scene.seat then return end
    local elapsed=a.finale and t-a.finale
    local weight=0
    if elapsed and scene.phase=="fight" then
        weight=ease((elapsed+1.21)/.47)*(1-ease((elapsed+.026)/.39))
    end
    scene.rainHush=weight>0 and elapsed<0 and weight or nil
    scene.rainPull=weight>0 and (.062*weight-.048*arc(elapsed/.21)) or nil
    local amount=weight*D.peak
    if amount>.001 then
        local effect=scene.rainGrade
        if not effect then
            effect=Instance.new("ColorCorrectionEffect")
            effect.Name="RainDusk"
            scene.rainGrade=effect
        end
        effect.Parent=workspace.CurrentCamera
        effect.Brightness=-.068*amount
        effect.Contrast=.13*amount
        effect.TintColor=white:Lerp(rgb(205,218,245),clip(amount))
    elseif scene.rainGrade then
        scene.rainGrade:Destroy()
        scene.rainGrade=nil
    end
end
local function launch(scene,a,seat,b,t,now)
    local age=t-b.rain.at
    a.finale=b.rain.at+duration
    if age<0 or age>3.33 then return end
    local actor=scene.actors[seat]
    local base=place(scene,b.x,b.y)
    local index=age>2.62 and 4 or min(3,math.floor(age/.30))
    local u=index==4 and (age-2.62)/.69 or (age-index*.30)/.32
    if u<0 or u>=1 then return end
    local id="volley"..seat
    local g=a.drops[id] or group(a.root,"RainLaunch")
    a.drops[id],g.keep=g,true
    if g.round~=index then
        g.round=index
        if scene.seat then
            Audio.play(scene,index==4 and "thunder" or "melonLift",now,index==4 and .55 or .73,index==4 and .66 or 1.02+index*.083,"launch"..seat)
        end
    end
    local glow=arc(u)
    ring(g,"SpringWave",C(base+up*.101),1.18+u*1.86,.12,cream,.85*glow)
    if not D.reduce then
        for i=1,light(scene) and 3 or 7 do
            local yaw=i*2.4+age*5
            local p=base+radial(yaw)*(2.21-.64*u)+up*(.28+glow*(.5+rand(i)))
            put(g,"LiftLeaf"..i,C(p)*A(.38,-yaw,-.3+u*1.6),V(.57,.095,.22),lime,glow,"Blade")
        end
        -- Eleven ascending silhouettes, in five short strokes.
        local count=index<2 and 3 or index==4 and 1 or 2
        for i=1,count do
            local f=clip((u-.29-.069*(i-1))/.566)
            if f>0 and f<1 then
                local key="Launch"..i
                if g[key]~=index then
                    g[key]=index
                    g["from"..i]=actor.cradle or base+up*2.82
                end
                local v=g["from"..i]
                local p=v+V((i-(count+1)*.5)*(3.9+index*.63),14.7,-1.6)*f
                local size=(index==4 and 1.76 or 1.12)*(1-ease((f-.64)/.36))
                local op=1-ease((f-.74)/.26)
                put(g,key,C(p)*A(.47,2*f,f*6),V(size*1.24,size,size),lime,op,"Striped")
                beam(g,"Jet"..i,p,p:Lerp(v,min(1,.23/f)),size*.69,index==4 and lemon or lime,op*D.trail,"Plume")
                flare(g,"SpringStar"..i,v,2.83,cream,1-clip(f*3))
            end
        end
    end
    finish(g)
end

-- Opposite horizontal curvature on consecutive flights keeps their silhouettes
-- separate. Only the replicated destination is used for the last contact.
local function position(base,sky,bow,d,f,king)
    local fall=f*f*(.86+.14*f)
    if king then fall=fall*(.76+.24*f) end
    return base+up*(d*.42)+sky*(1-fall)+bow*(4*f*(1-f))
end
local function target(scene,g,s,f,base,d)
    local king=s.wave==4
    local r=waves[s.wave].radius*scene.field.scale
    local shade=d*(.49+.93*f*f)
    local face=C(base+up*.071)
    put(g,"CometShade",face,V(shade,.051,shade*.9),dark,.16+.48*f)
    if scene.seat~=s.owner then
        ring(g,"FallRing",face*C(0,.046,0),r,.042,rose,.27+.39*f)
    end
    if king and not light(scene) then
        for j=1,8 do
            local cf=face*spin(2*pi*j/8+f*1.7+s.index)
            local p=(cf*C(r*(.52+.49*rand(j)),.1+arc(f)*(.52+1.68*rand(9-j)),0)).Position
            put(g,"Float"..j,C(p)*A(f*4,j,f*6),V(.38,.34,.44)*(.54+.83*rand(j)),dirt,arc(f),"Stone")
        end
    end
    if f>.75 and s.wave>=3 and not D.reduce then
        local u=clip((f-.75)/.25)
        for j=1,light(scene) and 3 or 9 do
            local yaw=j*2.4+s.id
            local p=base+radial(yaw)*r*(.47+.71*u)+up*(.13+.56*arc(u))
            put(g,"Grass"..j,C(p)*A(u,-yaw,.6-u),V(.7,.11,.29),lime,arc(u),"Blade")
        end
    end
end

function Storm.meteor(scene,a,s,now,f)
    local w=s.wave
    local king=w==4
    local g=a.drops[s.id] or group(a.root,king and "KingMelon" or "RainMeteor")
    a.drops[s.id],g.keep=g,true
    local base=place(scene,s.tx,s.ty)
    local side=(s.index%2==0 and 1 or -1)*(s.owner==1 and 1 or -1)
    local d=sizes[w]
    local sky=V(side*(king and 8.1 or 4.3+6.2*rand(s.index)),king and 13.45 or 11.8+2.87*rand(s.index+2),
        (w==2 and 4.6 or 2.8)*cos(1.67*s.index))
    local bow=V(side*(w==2 and 3.93 or 2.13),.61,-1.63)
    local function path(fraction) return position(base,sky,bow,d,fraction,king) end
    local pos=path(f)
    local tail=(path(f-.037)-pos).Unit
    local axis=CFrame.lookAt(pos,pos-tail,V(0,0,1))
    local roll=D.reduce and .44 or f*(1.1+f*(king and 5.77 or 9.16))
    local orientation=A(.36+f*.32,roll*.55*side,roll*side+1.32)
    target(scene,g,s,f,base,d)
    local tint=colors[w]
    local op=clip(f*5)*D.trail*(.56+.44*intensity[w])
    local length=d*(1.27+f*f*(king and 1.28 or 2.21))
    local plume=axis*A(0,0,D.reduce and 0 or roll*1.12)
    put(g,"Comet",plume*C(0,0,length*.48),V(d*1.06,d*1.03,length),tint,op*.85,"Plume",true)
    put(g,"Heart",plume*C(0,0,length*.42),V(d*.71,d*.74,length*.86),cream,op,"Plume",true)
    if not light(scene) then
        -- Two curved ribbons trace the descent of the heavy fruit. The
        -- near edge runs red, the outer edge retains the green rind.
        if w>=3 then
            for side=-1,1,2 do
                local previous
                for j=0,king and 7 or 5 do
                    local u=j/(king and 7 or 5)
                    local q=max(0,f-u*.41)
                    local a=roll*.79+u*3.61
                    local edge=(plume*C(cos(a),sin(a),0)).Position-pos
                    local p=path(q)+edge*(side*d*(.53-.23*u))
                    if previous then
                        beam(g,"RindTrail"..side.."_"..j,previous,p,d*(.117-.081*u),
                            side==1 and lime or rose,op*(1-.76*u))
                    end
                    previous=p
                end
            end
        end
        for j=1,king and 5 or w>=3 and 4 or 2 do
            local theta=j*2.4+f*6
            local len=length*(.58+.24*sin(19*f+j)+.11*rand(j))
            local cf=axis*A(0,0,theta)*C(d*.39,0,len*.5)*A(.16,-.077,0)
            put(g,"Tongue"..j,cf,V(.24*d,.32*d,len),j%2==1 and tint or lemon,op*.89,"Plume",true)
        end
        for j=1,king and 10 or w>=3 and 6 or 3 do
            local k=(j*.38+f*3)%1
            local cf=plume*A(0,0,2.39*j)
            local p=(cf*C(d*(.43+.54*k+rand(j)*.14),0,length*k)).Position
            local h=d*(.047+.053*rand(j))
            if j%4==1 then
                put(g,"Skid"..j,C(p)*A(k*4,j,roll),V(.19,.11,.14)*d,lime,1-k,"Shard")
            else
                beam(g,"Spark"..j,p,p+tail*h*3,h,cream,op*(1-k))
            end
        end
        for j=1,w>=3 and 2 or 1 do
            local p=path(max(0,f-j*.067))
            put(g,"Ghost"..j,C(p)*orientation,V(1.24,1,1)*d*(1-.12*j),lime,(.27-.071*j)*f,"Striped")
        end
    end
    Rig.fruit(g,"whole",C(pos)*orientation,d)
    if w>=3 then
        local n=king and 2 or 1
        for j=1,n do
            local k=D.reduce and .48 or (f*2.63+j*.49)%1
            ring(g,"Sonic"..j,axis*C(0,0,d*(.18+.55*k))*A(pi/2,0,0),d*(.47+.35*k),d*.034,cream,
                (1-k)*op)
        end
        if king then
            for j=-1,1,2 do
                local cf=C(pos)*A(.25+j*.23,D.reduce and 0 or f*6,j*.68)
                ring(g,"Orbit"..j,cf,d*(.64+.044*j),.089,j==1 and lemon or lime,.8*op)
                if not light(scene) then
                    for k=1,3 do
                        local x=cf*spin(k*2*pi/3+f*4)
                        local start=(x*C(.61*d,0,0)).Position
                        local stop=(x*C(.41*d,.49*d*j,.51*d)).Position
                        beam(g,"Bolt"..j.."/"..k,start,stop,.21*d,k==2 and cream or lime,op*D.peak,"Arc")
                        flare(g,"Tip"..j.."/"..k,start,.51+.21*sin(18*f+k),cream,op)
                    end
                end
            end
        end
    end
    if not g.whistled and f>=.48 then
        g.whistled=true
        if scene.seat then
            Audio.play(scene,king and "melonLift" or "melonThrow",now,king and .99 or w==3 and .69 or .33,
                king and .64 or 1.66-.167*w,"fallingMelon"..s.owner)
        end
    end
    finish(g)
end

-- Contact is sampled from the first rendered impact so even a late packet
-- shows the compressed rind before the next render releases the splash.
-- Follow the same six coloured wedges from initial compression through
-- their roll and first bounce. Juice peels off the cut face on the way up.
local function splitKing(g,base,t,d,h,pause,seed,weight)
    local start=.46*pause
    for j=1,6 do
        local yaw=j*pi/3+seed
        local duration=.45+.14*rand(j+seed)
        local u=clip((t-start)/duration)
        local hop=clip((t-start-duration)/.182)
        local spinout=u*(1.58-.58*u)
        local tall=.83-.32*sin(yaw)
        local height=d*(.22+.31*rand(j+17))*tall
        local radius=d*(.297+(.83+.31*rand(j))*spinout+.12*hop)
        local width=d*(.565-.255*u)
        local thick=h*(1-u)+.15*d*u
        local y=.061+.4*thick+height*(arc(u)+.133*arc(hop))
        local roll=(1.34+.92*rand(j))*spinout+.41*hop
        local run=base*spin(yaw+.26*g.side*spinout)
        local cf=run*C(radius,y,0)*A(roll*.71,0,-roll)
        local alpha=1-ease((t-start-duration-.113)/.26)
        put(g,j==1 and "CrushedRind" or "SplitRind"..j,cf,V(width,thick,width*.96),white,alpha,"Section")
        local wet=arc(clip(u*1.61))*(.5+.49*weight)
        if wet>.015 then
            local head=run*C(radius,y,0)
            local tail=run*C(radius-d*(.11+.26*arc(u)),.16+.43*y,0)
            beam(g,"RindRibbon"..j,tail.Position,head.Position,.059*d,rose,wet,"Plume")
            put(g,"SugarDrop"..j,head*C(-.17,.22,-.17),V(.067,.088,.067)*d,peach,wet)
        end
        if hop>0 and hop<1 then
            local tap=run*C(radius,.097,0)
            put(g,"RindTap"..j,tap,V(1.54,.064,.78)*(.33+hop),red,.83*(1-hop))
            put(g,"RindDew"..j,tap*C(.63*hop,.49*arc(hop),.21),V(.32,.25,.26),rose,arc(hop))
        end
    end
end

local function impact(scene,g,t,now)
    local w,v,seed=g.wave,g.base,g.seed
    local king=w==4
    local heavy=w>=3
    local sparse=g.short or light(scene)
    local r=({1.93,2.34,3.48,5.01})[w]
    local d=sizes[w]
    local weight=g.weight
    local impactScale=(.44+.56*weight)*intensity[w]
    local pause=(king and .093 or heavy and .062 or .038)*(.64+.36*weight)
    local crush=clip(t/pause)
    local dt=t-pause
    local base=C(v)
    local burst=clip(dt/(king and .58 or .405))
    local spread=1-(1-burst)^3
    local orientation=spin(seed)
    local split=king and not sparse and Rig.stormReady("Section")
    if split and t<.98 then
        splitKing(g,base,t,d,d*(.84-.67*crush),pause,seed,weight)
    end
    if t<.313 then
        local h=d*(.84-.67*crush)
        if split then
            for j=1,6 do
                local direction=radial(seed+j*pi/3+pi/6)
                local p=v+direction*.14*d+up*(.68*h)
                local q=v+direction*d*(.53+.52*crush)+up*.14
                beam(g,"Fracture"..j,p,q,.074*d,cream,arc(clip(t/.143))*D.peak,"Arc")
            end
        elseif heavy and Rig.stormReady("Section") then
            local open=clip((t-.46*pause)/(.54*pause+.197))
            local roll=1-(1-open)^3
            local radius=d*(.297+.78*roll)
            local width=d*(.565-.22*open)
            local y=.087+h*.41+d*.139*arc(open)
            for j=1,6 do
                local yaw=j*pi/3+seed
                local slant=roll*(.68+.47*rand(j))*(1+.19*sin(j+seed))
                local cf=base*spin(yaw)*C(radius,y,0)*A(slant*.57,0,-slant)
                put(g,j==1 and "CrushedRind" or "SplitRind"..j,cf,V(width,h+.16*d*roll,width*.96),
                    white,1-ease((open-.51)/.49),"Section")
                if not sparse then
                    local dir=radial(yaw+pi/6)
                    local p=v+dir*(radius*.36)+up*(y+.29*h)
                    local q=v+dir*(radius+width*.53)+up*.171
                    beam(g,"Fracture"..j,p,q,.102*d,lemon,arc(clip(t/.139))*D.peak,"Arc")
                end
            end
        else
            local f=1-ease(dt/.051)
            put(g,"CrushedRind",base*C(0,h*.43,0)*spin(seed*.32),
                V(d*(1.21+crush*.36),h,d*(1+.284*crush)),lime,f,"Striped")
        end
        local glare=(1-ease(t/(king and .128 or .097)))*impactScale
        flare(g,"ImpactGlint",v+up*(.34*d),r*(1.38+1.5*crush),cream,glare)
        put(g,"ImpactFlash",base*C(0,.186,0),V(r*1.39,.14,r*1.39),cream,.44*glare*D.peak,nil,true)
    end
    -- The leading edge is nearly white with a red pressure front just inside it.
    local pulse=clip(t/(king and .365 or .26))
    local rad=r*(.24+1.24*(1-(1-pulse)^2.9))
    ring(g,"ImpactRing",base*C(0,.173,0),rad,.094+.25*(1-pulse),cream,(1-pulse^1.52)*impactScale)
    if heavy then ring(g,"RoseRing",base*C(0,.141,0),rad*.91,.15,rose,(1-pulse)*.84*weight) end
    if dt<0 then return end
    if scene.seat and not g.split then
        g.split=true
        if dt<.14 then Audio.play(scene,"melonPop",now,(king and 1.11 or heavy and .85 or .36)*weight,king and .93 or 1.27,"pulpWave"..g.owner) end
    end
    if king and scene.seat and not g.echo and dt>.255 then
        g.echo=true
        if dt<.38 then
            Audio.play(scene,"wallNut",now,.67*weight,.67,"kingRebound")
            Audio.play(scene,"melonPop",now,.53*weight,.78,"kingPeel")
        end
    end
    if heavy then
        local u=clip(dt/.46)
        ring(g,"GroundWave",base*C(0,.208,0),r*(.31+1.04*(1-(1-u)^2)),.154,lime,(1-u)^1.25*weight)
        if king and dt>.099 then
            local b=clip((dt-.099)/.405)
            ring(g,"Echo",base*C(0,.116,0),r*(.72+.98*b),.079,peach,.71*(1-b)*weight)
        end
    end
    if burst<1 then
        local width=(.29+1.51*spread)*r
        local h=.12+arc(burst)*r*(D.reduce and .26 or king and (.25+.21*impactScale) or .42+.31*impactScale)
        local opacity=(1-ease((burst-.46)/.54))*(.53+.39*impactScale)
        if Rig.stormReady("Splash") then
            if king then
                width=width*(1+.18*spread)
                opacity=opacity*(1-.33*spread)
            end
            put(g,"JuiceCrown",base*C(0,.09+.46*h,0)*orientation,V(width,h,width),white,opacity*.97,"Splash")
        else
            for i=1,7 do
                local k=seed+i*2.4
                put(g,"JuiceCrown"..i,C(v+radial(k)*width*.37+up*h*.26)*spin(k)*A(0,0,.78-burst),
                    V(width*.44,h*.33,width*.28),i%2==0 and rose or peach,opacity*.84)
            end
        end
        -- Sheets of pulp spread across the ground first. Their leading
        -- drops detach as the two tall side jets go up.
        if heavy and not sparse then
            local count=king and 8 or 5
            for j=1,count do
                local yaw=seed+j*2*pi/count+.19*sin(j*5)
                local run=base*spin(yaw)
                local u=clip((dt-.014*(j%3)) / (.39+.107*rand(j+seed)))
                local head=r*(.18+(.87+.25*rand(j))*(1-(1-u)^2))
                local tail=r*(.11+.84*u*u)
                local length=max(.09,head-tail)
                local h=.24+arc(u)*r*(.09+.09*rand(j*4))
                local flow=run*C(.5*(head+tail),h*.57,0)*A(0,0,.26-.44*u)
                local wet=arc(u)*(.63+.32*weight)
                put(g,"PulpSheet"..j,flow,V(length,.079+.24*h,.21*r*(1-.72*u)),red,wet)
                put(g,"JuiceTip"..j,run*C(head,h,0),V(.14*r,.061+h*.39,.12*r),rose,wet)
            end
        end
        -- Two uneven fountains on the flanks leave the victim's face clear.
        if not sparse then
            for j=-1,1,2 do
                local k=clip((burst-(heavy and .075 or 0))*(j==1 and 1.39 or 1.12))
                local jet=v+V(j*(king and .55 or .42)*r,.11,-.24*r)
                local tip=jet+V(j*r*(.23+.38*k),r*(j==1 and .76 or 1.05)*arc(k)*(.36+.64*impactScale),-.12*r)
                if king then
                    local run=clip((k-.25)*1.48)
                    local endDrop=tip+V(j*r*run*.26,r*.18*arc(run),-.21*run)
                    beam(g,"ForkJet"..j,tip,endDrop,.12*r*(1-run),peach,arc(run),"Plume")
                    put(g,"ForkTip"..j,C(endDrop),V(.46,.66,.45),rose,arc(run))
                end
                local d=r*.33*(1-k)
                beam(g,"PulpJet"..j,jet,tip,d,rose,arc(k)*.93,"Plume")
                put(g,"Dollop"..j,C(tip+up*(.44*k)),V(d*.6,d*.91,d*.55),peach,arc(k))
            end
        end
        local q=clip(dt/.29)
        for i=1,sparse and 2 or king and 9 or heavy and 5 or 3 do
            local a=seed+i*2.4
            local p=v+radial(a)*r*(.26+q*(.45+.51*rand(i+seed)))+up*(.31+arc(q)*r*.32)
            flare(g,"PipFlash"..i,p,r*(.156+.2*rand(i)),i%3==0 and lemon or cream,arc(q)*impactScale)
            if not sparse and q<.79 then
                local dir=radial(a)+up*(.05+.75*rand(14+i))
                beam(g,"ImpactLine"..i,p,p+dir*(.82*r*(1-q)),.054*r*(1-q),cream,D.peak*impactScale*(1-q))
            end
        end
    end
    if heavy and not sparse then
        local f=clip(dt/.69)
        for j=1,king and 13 or 8 do
            local k=j+seed
            local p=v+radial(2.4*k)*r*(.55+.95*(1-(1-f)^3))+up*(.08+.8*f*rand(k))
            local size=r*(.087+.29*f)*(.6+rand(k+3))
            put(g,"Dust"..j,C(p)*spin(k),V(size*1.5,size*.66,size),dust,.44*arc(f)*(1-f))
        end
    end
    -- Each projectile has a ballistic upstroke, one or two short bounces,
    -- a different time of flight and a tangent-aligned splash on landing.
    local count=math.ceil(fragments[w]*(.52+.48*weight))
    if sparse then count=math.ceil(count*.43) end
    for j=1,count do
        local k=j+seed
        local peel=j%6==1
        local soil=j%6==2
        local pip=j%6==3
        local yaw=j*2.4+seed
        local life=(.34+.32*rand(k*4))*(king and 1.24 or 1)
        local u=dt/life
        if u<1.55 then
            local q=min(1,u)
            local bounce=clip((u-1)/.32)
            local tap=clip((u-1.32)/.23)
            local solid=peel or soil or pip
            local reach=r*(.73+.67*rand(k+4))*(q*(1.46-.46*q)+.101*bounce+.063*tap)
            local high=r*(.24+.68*rand(k*2.18))*(D.reduce and .39 or .59+.41*impactScale)
            local y=.078+high*(arc(q)+(solid and .15*arc(bounce)+.042*arc(tap) or 0))
            local p=v+radial(yaw)*reach+V(-g.side*.25*r*q,y,0)
            local size=r*(1-.46*q)*(.72+.48*rand(k+7))
            local cf=C(p)*A(D.reduce and 0 or u*(peel and 11 or 6),yaw,u*3+seed)
            local opacity=1-ease((u-1.24)/.31)
            if peel then
                put(g,"RindShard"..j,cf,V(.29,.31,.14)*size,rose,opacity,"Shard")
            elseif soil then
                put(g,"TurfChip"..j,cf,V(.166,.14,.13)*size,dirt,opacity,"Stone")
            elseif pip then
                put(g,"PipFly"..j,cf,V(.067,.043,.12)*size,dark,opacity)
            elseif q<1 then
                local vel=radial(yaw)*(1.46-.92*q)+up*(high*4*(1-2*q)/r)
                local tint=j%3==0 and peach or j%2==0 and red or rose
                local stretch=.11+(.18+.16*intensity[w])*abs(1-2*q)^1.4
                put(g,"Juice"..j,CFrame.lookAt(p,p+vel),V(.103,.094,stretch)*size,tint,.95)
            elseif u<1.29 then
                local land=clip((u-1)/.29)
                put(g,"Dew"..j,C(p)*spin(yaw),V((.13+.27*land)*size,.034,.12*size),rose,1-land)
            end
        end
    end
end

-- Only the aligned juice footprint represents the server's speed modifier.
-- All brown soil and cooled fractures can outlive the liquid without slowing.
local function mark(g,t)
    local r,age,left=g.radius,t-g.start,g.untilTime-t
    local w=g.wave
    local heavy=w>=3
    local king=w==4
    local short=g.short or D.sparse
    local wet=clip(left/.46)
    local cooled=clip((left+g.linger)/.71)
    local grow=D.reduce and 1 or 1-(1-clip(age/.25))^3
    local base=g.cf
    if age>.69 and left>.6 and g.settled and g.minimal==short then return end
    g.settled=age>.69 and left>.6
    g.minimal=short
    local width=r*(.37+.63*grow)
    local cracks=width*(king and 4.33 or 3.87)
    local hot=(1-clip(age/.58))*D.peak
    if Rig.stormReady("Fissures") then
        put(g,"Crack1",base,V(cracks,.036,cracks),dark,cooled,"Fissures")
        if heavy then
            put(g,"FractureGlow",base*C(0,.024,0),V(cracks,.032,cracks),lemon,hot,"Fissures",true)
        end
    else
        for j=1,king and 9 or 5 do
            local cf=base*spin(2.4*j)
            put(g,"Crack"..j,cf*C(width*1.2,0,0),V(width*.99,.043,.111),dark,cooled)
            put(g,"Fork"..j,cf*C(width*1.56,0,0)*spin(.66)*C(.22*width,0,0),V(width*.55,.044,.086),dark,cooled)
        end
    end
    if heavy then
        local rim=width*(king and 2.55 or 2.39)
        local h=width*.114
        put(g,"Pit",base*C(0,.016,0),V(rim*.85,.049,rim*.85),dirt,.86*cooled)
        if Rig.stormReady("Rim") then
            put(g,"EarthRim",base*C(0,.20*h,0),V(rim,h,rim),white,cooled,"Rim")
        end
        for j=1,short and 3 or king and 11 or 6 do
            local yaw=j*2.4+g.start
            local pos=base*spin(yaw)*C(width*(1.09+.225*rand(j)),.082,0)
            put(g,"TurfLip"..j,pos*A(0,0,-.36),V(.204,.13,.24)*width,white,cooled,"Stone")
        end
    end
    if wet>0 then
        local d=width*2*(.84+.16*wet)
        local flow=base*C(0,.078,0)
        put(g,"JuiceFootprint",flow,V(2*r,.025,2*r),red,.34*wet)
        if heavy and not short and age<.65 then
            -- Liquid enters grooves in the exposed earth. Keep it inside
            -- the active slow radius, even when the dry cracks extend out.
            for j=1,king and 6 or 4 do
                local u=clip((age-.036*j)/.38)
                local line=flow*spin(j*2.4)*C(r*(.47+.27*u),.165,0)
                put(g,"JuiceRun"..j,line,V(r*(.15+.32*u),.064,.121*r*(1-.49*u)),peach,arc(u)*wet)
            end
        end
        put(g,"Pulp",flow*C(0,.059,0),V(d,.159,d),Rig.stormReady("Spill") and white or rose,.93*wet,"Spill")
        local n=short and 4 or king and 13 or 7
        for j=1,n do
            local k=j+g.start*4
            local cf=flow*spin(j*2.4)
            local fleck=cf*C(width*(.34+.49*rand(k)),.164,0)
            put(g,"Pip"..j,fleck*spin(k),V(.09,.029,.049)*r,dark,wet)
            if j%2==1 then
                local gloss=cf*C(width*.735,.161,.055)
                put(g,"Shine"..j,gloss*spin(.31),V(.042*r,.044,.218*r),g.friendly and cream or peach,.9*wet)
                put(g,"Drip"..j,cf*C(width*(.81+.098*rand(j)),.021,0),V(.22*r,.041,.16*r),red,.84*wet)
            end
        end
        if age<.54 and not short then
            ring(g,"Pulse",flow*C(0,.172,0),width*(.24+.69*clip(age/.54)),.044,peach,.61*(1-age/.54))
        end
    end
    finish(g)
end

function Storm.crater(scene,g,p,t)
    if not g.start then
        g.start,g.untilTime,g.wave=p.at,p.untilTime,p.wave
        g.friendly,g.short=scene.seat==p.owner,not scene.seat
        g.linger=p.wave==4 and 1.84 or p.wave==3 and 1.03 or .44
        g.radius=waves[p.wave].puddle*scene.field.scale
        g.cf=C(place(scene,p.x,p.y)+up*(.019+.009*(p.id%7)))*spin(p.id*2.4)
    end
    mark(g,t)
end
function Storm.settle(scene,a,t)
    if scene.phase~="fight" then return end
    for _,g in pairs(a.pools) do
        if not g.keep and g.start and t<g.untilTime+g.linger then
            g.keep=true
            mark(g,max(t,g.untilTime))
        end
    end
end
function Storm.draw(scene,a,now,t)
    if scene.phase=="fight" and scene.snapshot then
        for seat,b in ipairs(scene.snapshot) do
            if b.rain then launch(scene,a,seat,b,t,now) end
        end
    end
    sky(scene,a,t)
    if a.impacts then
        for id,g in pairs(a.impacts) do
            local dt=now-g.at
            if dt>(g.wave==4 and 1.39 or 1.12) then
                g.root:Destroy()
                a.impacts[id]=nil
            else
                impact(scene,g,dt,now)
                finish(g)
            end
        end
    end
end
return Storm
end
