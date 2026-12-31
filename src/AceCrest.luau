-- Cosmetics for the three independent drone commands. Everything is attached
-- to the owning drone, projectile or strike, and samples the combat clock.
local S=game:GetService("ReplicatedStorage")
local Art=require(S:WaitForChild("AceArt"))
local Light=require(S:WaitForChild("AceLight"))
local Display=require(S:WaitForChild("DisplaySettings"))
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local pi,sin,cos,clamp=math.pi,math.sin,math.cos,math.clamp
local up=V(0,1,0)
local Cast=require(S:WaitForChild("AceCast"))
local Crest={}
local suits={flight="plain",ice="ice",blast="blue"}
function Crest.style(kit,id)
    return kit.styles[suits[id]]
end
local function prepare(g,kit,id)
    local k=Crest.style(kit,id)
    g.k=k
    g.rich=k.high and not Display.sparse and not Display.reduce
    g.root:SetAttribute("Rank",k.rank)
    g.root:SetAttribute("Suit",k.id)
    g.root:SetAttribute("Royal",k.high)
    return k
end
local function curve(t,a,b)
    local u=clamp((t-a)/(b-a),0,1)
    return u*u*(3-2*u)
end
local function folder(parent,name)
    local root=Instance.new("Folder")
    root.Name,root.Parent=name,parent
    return root
end

-- Shared with the actual KO. The outer ring stays on the gameplay radius.
-- Scale the engraved crown/wings and suit stamps into the same footprint.
function Crest.seal(q,k,rich)
    local root=q.root
    q.floor=Light.arc(root,"LowerSeal",5,k.lime,k.trim,rich)
    q.pool=Art.part(root,"Afterglow",V(.03,1,1),C(),k.lime,"tube")
    q.pool.Material=Enum.Material.Neon
    q.pool.Transparency=1
    if rich then
        q.pattern=k.air and {{-1.55,-.46},{-.44,-.19},{-.08,.44},{-.8,.12},{-1.09,-.17},{0,.61},{1.09,-.17},{.8,.12},{.08,.44},{.44,-.19},{1.55,-.46}}
            or {{-.91,.5},{-1.15,-.42},{-.53,.006},{0,-.66},{.53,.006},{1.15,-.42},{.91,.5},{-.91,.5}}
        q.emblem,q.seals={},{}
        for i=1,#q.pattern-1 do
            q.emblem[i]=Art.beam(root,k.air and "SilverWing" or "Crown",i%2==0 and k.light or k.trim)
        end
        for i=1,4 do q.seals[i]=Art.effect(root,k) end
        q.gems={}
        q.inlay=Light.arc(root,"SealInlay",5,k.trim,k.lime,false)
        for i=1,12 do
            local p=Art.part(root,"Jewel",V(.02,.02,.02),C(),i%3==0 and k.light or k.trim)
            p.Material,p.Transparency=Enum.Material.Neon,1
            q.gems[i]=p
        end
    end
end
function Crest.floor(q,base,radius,turn,gain,pool)
    local seal=C(base)
    Light.wind(q.floor,seal,radius,turn,2*pi,0,.071,gain*.74,true)
    if q.inlay then
        Light.wind(q.inlay,seal,radius*.84,-1.5*turn,2*pi,0,.036,gain*.91,true)
        for i,p in ipairs(q.gems) do
            local angle=i*pi/6+.836*turn
            local size=i%3==0 and .35 or .159
            p.CFrame=seal*A(0,angle,0)*C(radius,.048,0)*A(0,pi/4,0)
            p.Size=V(size,.031,size)
            p.Transparency=1-gain
        end
    end
    q.pool.CFrame=seal*A(0,0,pi*.5)
    q.pool.Size=V(.018,radius*1.92,radius*1.92)
    q.pool.Transparency=1-pool
end
function Crest.signature(q,base,cam,gain,scale,ratio)
    if not q.emblem then return end
    local z=V(cam.ZVector.X,0,cam.ZVector.Z)
    z=z.Magnitude>.01 and z.Unit or V(0,0,1)
    local plane=CFrame.fromMatrix(base+up*.033,z:Cross(up)*-1,up,z)
    for i,p in ipairs(q.emblem) do
        local a,b=q.pattern[i],q.pattern[i+1]
        local function position(v) return plane*V(v[1]*scale*ratio,.012,(1.42+v[2]*scale)*ratio) end
        Art.line(p,position(a),position(b),.063,gain*.89)
    end
    for i,p in ipairs(q.seals) do
        local turn=(i-1)*pi*.5
        p.CFrame=plane*A(0,turn,0)*C(0,0,-2.91*ratio)*A(-pi*.5,0,0)
        p.Size=V(.413,.472,.031)*(scale*ratio)
        p.Transparency=1-gain*.81
    end
end

-- A small moving crescent distinguishes an aimed skill card from a normal
-- ice/spade pair. Its head passes behind the face once per revolution.
function Crest.lead(shot,cf,t)
    local d=shot.diameter
    local plane=cf*A(1.15,.26,.12)
    Light.wind(shot.signet,plane,.79*d,16*t,4.87,0,.068*d,Light.power(shot.fifth)*.88,false,-.24*d)
end

-- Unfold once. No permanent floor light when the three cards are waiting.
function Crest.deploy(g,center,age)
    if g.finished then return end
    if age>=.94 or Display.reduce then
        if g.opening then g.opening.root:Destroy() g.opening=nil end
        g.finished=true
        return
    end
    local q=g.opening
    local kit=g.kit
    if not q then
        q={root=folder(g.root,"OpeningSeal")}
        g.opening=q
        local k=prepare(q,kit,"flight")
        Crest.seal(q,k,q.rich)
        q.crown=Light.arc(q.root,"UpperSeal",5,k.trim,k.light,q.rich)
        q.star=Light.star(q.root,"DealStar",k.light)
        if q.rich then
            Cast.deck(q,kit)
            q.paths={}
            for i,id in ipairs({"plain","ice","blue"}) do
                local suit=kit.styles[id]
                q.paths[i]=Light.arc(q.root,"Ascension",4,suit.lime,suit.light,true)
            end
        end
    end
    local gain=(1-curve(age,.39,.94))*Light.power(q.k)
    local r=.29+3.07*(1-(1-curve(age,0,.39))^2)
    local rise=curve(age,.037,.72)
    Crest.floor(q,center,r,age*2.28,gain,.102*gain)
    Crest.signature(q,center,workspace.CurrentCamera.CFrame,gain,1,r/3.4)
    local cap=center+up*(.13+4.66*rise)
    Light.wind(q.crown,C(cap),r*(1-.54*rise),-3*age,2*pi,0,.062,gain*.77,true)
    for i,arc in ipairs(q.paths or {}) do
        Light.wind(arc,C(cap),r*.54,2*pi*i/3+age*5.4,3.9*rise,4.6*rise,.118,gain,false,r*.44)
    end
    if q.deck then Cast.deal(q,center,workspace.CurrentCamera.CFrame,age,gain) end
    Light.flash(q.star,cap,4.24,2.58,age,gain*curve(age,.19,.48))
end

function Crest.pod(g,kit,id,pos,t,ammo,scale)
    if not g.k then
        local k=prepare(g,kit,id)
        g.card=k.flight.makeCard(k,g.root,"OrbitCard")
        g.ammo={}
        for i=1,2 do
            local p=Art.part(g.root,"Charge"..i,V(.1,.1,.04),C(),k.light)
            p.Material=Enum.Material.Neon
            g.ammo[i]=p
        end
        if g.rich then
            g.arc=Light.arc(g.root,"CardSilk",4,k.lime,k.light,true)
            g.star=Light.star(g.root,"DealSpark",k.light)
        end
    end
    local k=g.k
    local time=Display.reduce and 0 or t
    local fired=Display.reduce and 0 or 1-curve(t-(g.shot or -1),.025,.273)
    local size=scale*((k.high and 1.23 or 1.06)+fired*.27)
    local cf=C(pos)*workspace.CurrentCamera.CFrame.Rotation*A(0,.22*sin(2.8*time+pos.X),.124*sin(time*2+pos.Z)+fired*.44)
    k.flight.setCard(g.card,cf,size,ammo==0 and .55 or 0)
    for i,p in ipairs(g.ammo) do
        p.CFrame=cf*C((i*2-3)*.14*size,-.692*size,0)*A(0,0,pi/4)
        p.Size=V(.112,.112,.052)*size
        p.Transparency=i<=ammo and .06 or .88
    end
    if g.arc then
        local tip=Light.wind(g.arc,cf*A(1.26,0,0),size*.75,3.86*time,3.88,0,.066,Light.power(k)*(.67+.31*fired))
        Light.flash(g.star,tip,1.05+fired,1.15+2*fired,time,Light.power(k)*(.59+.36*fired))
    end
end

-- The club leaves its orbit to close the shield. Wind strips trail along
-- the actor's velocity while the two fans of cards read against the camera.
function Crest.shield(g,kit,unit,center,t,age)
    if not g.k then
        local k=prepare(g,kit,"flight")
        g.guard=Light.arc(g.root,"ClubGuard",5,k.lime,k.light,g.rich)
        g.glass=Art.part(g.root,"GlassGuard",V(4.56,4.41,4.56),C(),k.lime,"oval")
        g.hand,g.streams={},{}
        for i=1,(g.rich and 6 or 2) do
            g.hand[i]=k.flight.makeCard(k,g.root,"WingCard")
            if not Display.reduce then
                g.streams[i]=Light.arc(g.root,"WindSilk",3,k.lime,k.light,i<3)
            end
        end
        if g.rich then Cast.wings(g,k) end
        g.guardStar=Light.star(g.root,"Parry",k.light)
    end
    local k=g.k
    local hit=Display.reduce and 0 or 1-curve(t-(g.hit or -1),0,.23)
    local slide=Display.reduce and 1 or curve(age,0,.23)
    local clock=Display.reduce and 0 or t
    local origin=g.from:Lerp(center,slide)
    local cf=C(origin)*workspace.CurrentCamera.CFrame.Rotation
    local frame=C(center)*A(0,-math.atan2(unit.vy or 0,unit.vx or 0),0)
    local lum=Light.power(k)
    g.glass.CFrame=C(center)
    g.glass.Transparency=1-slide*(.105+.22*hit*lum)
    Light.wind(g.guard,C(center-up*1.14),2.14,2*clock,2*pi,0,.091,.63+hit*.27,true)
    for i,p in ipairs(g.hand) do
        local side=i%2==1 and -1 or 1
        local j=math.floor((i-1)*.5)
        local pose,size=Cast.wingPose(cf,k,side,j,slide,clock,hit)
        k.flight.setCard(p,pose,size,.11+.12*j)
        if g.feathers and j==0 then Cast.wingEdge(g,cf,side,slide,clock,hit,lum) end
        local arc=g.streams[i]
        if arc then
            for n=0,arc.n do
                local v=1-n/arc.n
                arc.path[n]=frame*V(-.54-v*(3.93-.54*j),.39-.43*j+.13*sin(clock*7+4*v+j),side*(1.71+.24*j-.69*v))
            end
            Light.trace(arc,.119-.017*j,slide*lum,clock*9)
        end
    end
    local ping=C(center)*A(0,-(g.angle or 0),0)*V(2.19,.15,0)
    Light.flash(g.guardStar,ping,3.41,2.69,.22,hit*lum)
end

-- The first touch pins the warning to the predicted point, never to a
-- moving victim. The card and both edge wakes use the real ballistic arc.
function Crest.shell(g,q,t,nose,course,position,apex)
    if not g.k then
        local k=prepare(g,g.kit,q.drone)
        g.card=k.flight.makeCard(k,g.root,"DivingCard")
        g.core=Light.arc(g.root,"DirectZone",5,k.trim,k.light,false)
        g.tip=Light.star(g.root,"CardPoint",k.light)
        g.wakes,g.echoes={},{}
        Crest.seal(g,k,g.rich)
        if g.rich then Cast.gate(g,position(g,apex),apex) end
        if not Display.reduce then
            for i=1,(g.rich and 3 or 1) do
                local a=Light.arc(g.root,"SkyRibbon",5,i==1 and k.lime or k.back,k.light,true)
                if i==1 and g.rich then Light.filament(a,k.light) end
                g.wakes[i]=a
                if i>1 then g.echoes[i-1]=k.flight.makeCard(k,g.root,"AceEcho") end
            end
        end
    end
    local k=g.k
    local cam=workspace.CurrentCamera.CFrame
    local lum=Light.power(k)
    local turn=Display.reduce and 0 or t*(k.air and -2.62 or 2.62)
    local dive=curve(t,.55,.97)
    if g.gate then Cast.pass(g,cam,t,lum) end
    local a=(.69+.23*dive)*Light.exposure(k)
    Crest.floor(g,g.to,g.r,turn,a,.081*Light.exposure(k)+.063*dive*lum)
    Crest.signature(g,g.to,cam,a,1,g.r/3.4)
    Light.wind(g.core,C(g.to+up*.034),g.inner,-turn,2*pi,0,.047,.49+.38*dive,true)
    -- Project the tangent before banking, so the printed suit is still
    -- readable from above, in both travel directions and near the walls.
    local axis=cam:VectorToObjectSpace(course.RightVector)
    local yaw=math.atan2(axis.Y,axis.X)
    local size=(k.high and 2.26 or 1.96)*(.61+.39*curve(t,0,.22)+.23*dive)*(g.ice and .92 or 1.06)
    if g.gate then
        -- Compress at the lip of the gate, then snap back into a broad face.
        size*=1-.14*curve(t,.21,apex)+.295*curve(t,apex,.641)-.11*dive
    end
    local roll=Display.reduce and 0 or (k.air and -1 or 1)*pi*2*curve(t,.05,.81)
    local frame=C(nose)*cam.Rotation*A(0,0,yaw-pi*.5)
    local body=frame*C(0,-.47*size,0)*A(0,roll+.13,0)
    k.flight.setCard(g.card,body,size,0)
    Light.flash(g.tip,nose,1.61+2.17*dive,1.39+1.67*dive,yaw,lum*.93)
    for i,arc in ipairs(g.wakes) do
        local side=i==1 and 0 or (i==2 and 1 or -1)
        for j=0,arc.n do
            local f=1-j/arc.n
            local p=position(g,t-f*(.29+.11*dive))
            local angle=roll-5.8*f
            local width=size*side*(.27+.12*sin(f*4))
            arc.path[j]=p+frame.RightVector*(width*cos(angle))+cam.ZVector*(width*sin(angle))
        end
        arc.phase=24*t
        Light.trace(arc,size*(i==1 and .245 or .059),lum*curve(t,0,.081),t*24)
    end
    for i,card in ipairs(g.echoes) do
        local pos=position(g,t-.057*i)
        local face=C(pos)*frame.Rotation*C(0,-.47*size,-.07*i)*A(0,roll-.54*i,0)
        k.flight.setCard(card,face,size*(1-.095*i),1-(.34-.092*i)*lum*curve(t,.064,.24))
    end
end

-- The status clock still belongs to DoubleDrones. Its diamond prison
-- shatters outwards on thaw, and heats briefly when a spade lands.
function Crest.freeze(g,kit,center,left,thaw,split)
    if not g.k then
        local k=prepare(g,kit,"ice")
        g.lock=Light.arc(g.root,"DiamondLock",5,k.lime,k.light,g.rich)
        g.facets,g.stamps={},{}
        g.glass=Art.part(g.root,"FrozenGlass",V(3.89,3.87,3.89),C(),Color3.fromRGB(143,224,255),"oval")
        for i=1,(g.rich and 8 or 4) do
            g.facets[i]=Art.part(g.root,"FrozenFacet",V(.04,.04,.04),C(),k.trim:Lerp(g.glass.Color,.49))
            if i%2==1 then g.stamps[i]=Art.effect(g.root,k) end
        end
    end
    local k=g.k
    local thawing=thaw*thaw
    local gain=1-thaw
    local age=1-left
    local rise=Display.reduce and 1 or curve(age,0,.105)
    local radius=1.85+1.56*thawing
    local heat=g.split and (1-split)*Light.power(k) or 0
    local rot=Display.reduce and 0 or .54*age+thaw
    g.glass.CFrame=C(center+up*1.79)
    g.glass.Transparency=1-.23*gain
    Light.wind(g.lock,C(center+up*.46),radius,rot,2*pi,0,.119,gain*.82,true)
    for i,p in ipairs(g.facets) do
        local turn=i*2*pi/#g.facets+rot
        local h=(1.65+.3*sin(i*8))*(.33+.67*rise)*(1-.55*thaw)
        local base=C(center)*A(0,turn,0)*C(0,h*.54+4*thaw*(1-thaw),radius)
        p.CFrame=base*A(thaw*2,0,pi/4)
        p.Size=V(.73,.73,.086)*h
        p.Color=k.trim:Lerp(g.glass.Color,.49):Lerp(kit.styles.blue.trim,heat)
        p.Transparency=1-.38*gain
        local stamp=g.stamps[i]
        if stamp then
            stamp.CFrame=base*C(0,0,.068)*A(thaw*2,0,0)
            stamp.Size=V(.55,.65,.036)*h
            stamp.Transparency=1-.86*gain
        end
    end
end

local function strike(g)
    local k=prepare(g,g.kit,g.id)
    local a={root=folder(g.root,"StrikeSeal"),hand={},cuts={},wakes={},glass={},stars={}}
    g.burst=a
    Crest.seal(a,k,g.rich)
    a.cap=Light.arc(a.root,"UpperSeal",5,k.trim,k.light,g.rich)
    a.wave=Light.arc(a.root,"Refraction",5,k.lime,k.light,g.rich)
    local ice=g.kit.styles.ice
    if g.steam then
        a.breaker=Light.arc(a.root,"ShatteredIce",5,ice.lime,ice.light,g.rich)
    end
    if not g.reduce then
        a.flash=Light.star(a.root,"GroundStar",k.light)
        a.shaft=Light.shaft(a.root,k.lime)
        a.pillar=Art.beam(a.root,"Zenith",k.light)
        if g.rich then
            a.silk=Light.silk(a.root,k,true)
            if not g.miss then Cast.breakout(a,k,g.combo) end
        end
        local n=g.miss and 3 or g.rich and (g.id=="ice" and 6 or 8) or 4
        for i=1,n do
            a.hand[i]=k.flight.makeCard(k,a.root,"SealCard")
            a.cuts[i]=Art.beam(a.root,"SuitCut",i%2==0 and k.light or k.lime)
            if g.rich then
                a.wakes[i]=Light.arc(a.root,"CutTrail",5,k.lime,k.light,false)
                Light.filament(a.wakes[i],k.light)
                a.stars[i]=Light.star(a.root,"ShardStar",k.light)
                a.glass[i]=Art.fragment(a.root,g.steam and i%2==0 and ice or k)
            end
        end
    end
    -- A separate, inexpensive stamp remains when the transient parts go.
    g.mark=Art.effect(g.root,k)
    g.mark.Name="SuitPrint"
    g.mark.CFrame=C(g.center+up*.037)*A(-pi*.5,0,0)
    g.mark.Size=V(.57,.68,.017)*g.r
    g.cracks={}
    for i=1,(g.sparse and 4 or 8) do
        local angle=i*pi*.25+(g.id=="ice" and .96 or 1.6)
        if g.sparse then angle=angle+i*pi*.25 end
        local base=g.base*A(0,angle,0)
        local scar=Art.part(g.root,"SealCrack",V(.052,.022,g.r*(.33+.09*sin(i*3.71))),
            base*C(0,.016,g.r*.63)*A(0,.47*sin(4*i),0),k.ink)
        g.cracks[i]=scar
    end
end

function Crest.impact(g,age)
    if not g.k then strike(g) end
    local a,k=g.burst,g.k
    local lift=k.air and 1 or -1
    local frost=g.id=="ice"
    local power=g.miss and .39 or g.direct and 1 or .71
    local fade=1-curve(age,g.life-.86,g.life)
    if g.melt then fade=fade*(1-curve(age,g.melt,g.melt+.48)) end
    local residue=power*fade*(g.reduce and 1 or curve(age,.054,.33))
    if g.visible~=residue then
        g.visible=residue
        g.mark.Transparency=1-residue*.53
        for _,p in ipairs(g.cracks) do p.Transparency=1-residue*.57 end
    end
    if not a then return end
    if age>=.94 then
        a.root:Destroy()
        g.burst=nil
        return
    end
    local cam=workspace.CurrentCamera.CFrame
    local center=g.center
    local base=C(center)
    local flare=1-curve(age,.016,.244)
    local swell=1-(1-curve(age,0,.406))^2
    local fly=curve(age,.17,.768)
    local gain=power*fade*(1-curve(age,.31,.94))
    local flash=Light.power(k)*gain
    local turn=g.reduce and 0 or lift*(1.82*age+1.18*swell)
    local radius=g.r
    local seal=gain*Light.exposure(k)
    Crest.floor(a,center,radius,turn,seal,.088*seal+.17*flash*flare)
    Crest.signature(a,center,cam,seal,.81+.19*swell,radius/3.4)
    local top=center+up*(.19+(frost and 3.68 or 5.13)*swell)
    Light.wind(a.cap,C(top),radius*(.96-.32*swell),-turn,2*pi,0,.078,flash*(1-fly),true)
    Light.wind(a.wave,base,.16+radius*1.22*swell,-turn,2*pi,0,.057+.15*flare,flash*(1-fly),true)
    if a.breaker then
        local shatter=curve(age,.063,.51)
        Light.wind(a.breaker,base*A(.21,0,0),radius*(.71+.42*shatter),-2*turn,5.79,1.07*shatter,
            .15*(1-.89*shatter),flash*(1-shatter))
    end
    if g.reduce then return end
    local peak=flash*(g.combo and 1.10 or 1)
    -- The main spade flash follows the compression. It never stacks at
    -- full strength with the initial spark, especially on the pearl deck.
    local hitTime=age-(a.split or 0)
    local echo=a.split and curve(hitTime,0,.047)*(1-curve(hitTime,.047,.219)) or 0
    if a.split then flare=.56*flare+.53*echo end
    local focus=center+up*(1.15+.64*swell)
    local cap=center+up*(2.76+(frost and 2.85 or 4.13)*swell)
    Art.line(a.pillar,center,cap,.043+.25*flare,peak*(1-curve(age,.062,.37)))
    local height=(cap-center).Magnitude*math.sqrt(math.max(0,1-cam.ZVector.Y^2))
    Light.flash(a.shaft,(center+cap)*.5-cam.ZVector*.41,4.1+1.84*swell,height,0,peak*(1-fly)*.65)
    Light.flash(a.flash,focus+cam.ZVector*.36,4.21+4.58*swell,5.02+5.17*swell,.16,peak*flare)
    Light.sweep(a.silk,focus+cam.ZVector*.75,k.air and .21 or -.17,radius*(frost and 3.71 or 3.25),hitTime/.43,peak)
    Cast.ground(a,k,base,cam,age,radius,flash)
    for i,p in ipairs(a.hand) do
        local seed=i*2*pi/#a.hand
        local radial=base*A(0,seed+.33,0)
        local arc=curve(age,.014*(i%3),.317+.036*(i%2))
        local release=curve(age,.247,.754+.04*(i%3))
        local strength=flash*(1-release)
        Cast.cut(a,k,i,base,cam,age,radius,gain,flash)
        if not a.ice then
            local snap=curve(hitTime,.014*(i%3),.317+.036*(i%2))
            local tip=radial*V(radius*(.57+.74*snap),.39+snap*(frost and 3.68 or 1.16),0)
            local from=radial*V(radius*.16,.19,0)
            Art.line(a.cuts[i],from:Lerp(tip,snap*.95),tip,.054+.133*flare,hitTime>=0 and strength*(1-snap) or 0)
        end
        if a.glass[i] then
            local shard=a.glass[i]
            local v=curve(hitTime,.043,.61+.07*(i%2))
            local pos=radial*V(radius*(.22+1.17*v),.19+(2.33+.79*sin(i))*4*v*(1-v)+.41*v,0)
            shard.CFrame=C(pos)*cam.Rotation*A(v*4,seed+lift*arc,v*6)
            shard.Size=V(.195,.422,.048)*(1-.44*v)
            shard.Transparency=1-strength*(1-v)*curve(hitTime,.012,.094)
        end
    end
end
return Crest
