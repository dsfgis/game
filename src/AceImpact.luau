-- Handled exclusively on the client. The real hit carries both the
-- incoming unit direction and the result of the server's two-hit check.
local S=game:GetService("ReplicatedStorage")
local Art=require(S:WaitForChild("AceArt"))
local Flight=require(S:WaitForChild("CitronFlight"))
local Display=require(S:WaitForChild("DisplaySettings"))
local Sound=require(S:WaitForChild("CourtAudio"))
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local pi,sin,cos,clamp,max,min=math.pi,math.sin,math.cos,math.clamp,math.max,math.min
local Light=require(S:WaitForChild("AceLight"))
local Strike=require(S:WaitForChild("AceStrike"))
local Timing=require(S:WaitForChild("AceTiming"))
local Fx={observe=Timing.observe}
local function paired(e)
    return e.doubleIndex==2 and e.boosted==true and not e.drone
end
local function ease(t)
    t=clamp(t,0,1)
    return t*t*(3-2*t)
end
local function bits(parent,n,color,other)
    local result={}
    for j=1,n do result[j]=Art.beam(parent,"Foil",j%2==1 and color or other) end
    return result
end
local function square(t,cf,r,thick,gain)
    local last=cf*V(r,0,0)
    for i=1,4 do
        local p=cf*V(cos(i*pi/2)*r,sin(i*pi/2)*r,0)
        Art.line(t[i],last,p,thick,gain)
        last=p
    end
end
local function pip(p,cf,size,a)
    p.Size=V(size,size,.036)
    p.CFrame=cf
    p.Transparency=1-clamp(a,0,1)
end
function Fx.fire(u,e,now)
    if not u.aceKit or not (e.doubleIndex or e.drone) then return end
    if e.doubleIndex==1 then u.firstDeal=now elseif e.doubleIndex==2 then u.secondDeal=now end
    local k=e.drone and u.aceKit.crest.style(u.aceKit,e.drone) or u.aceKit.styles[e.element or "plain"]
    if not k or not k.high or Display.reduce then return end
    if u.deal then u.deal.root:Destroy() end
    local root=Instance.new("Folder")
    root.Name,root.Parent="Gambit",u.root
    u.deal={root=root,at=now,follow=e.doubleIndex==2,k=k,
        border=bits(root,4,k.light,k.trim),glints=bits(root,4,k.lime,k.light),
        icon=Art.effect(root,k),sweep=bits(root,2,k.light,k.trim)}
end
function Fx.actor(u,now)
    if u.aceKit.high and not Display.reduce and not Display.sparse and not u.aceIdle then
        local root=Instance.new("Folder")
        root.Name,root.Parent="PocketAces",u.root
        u.aceIdle={root=root}
        for i,k in ipairs({"plain","flame","ice","blue"}) do
            u.aceIdle[i]=Art.effect(root,u.aceKit.styles[k])
        end
    end
    local cam=workspace.CurrentCamera.CFrame
    if u.aceIdle then
        local show=u.aceKit.high and not Display.sparse and not Display.reduce and not u.drones and not u.drillHeld
        for i,p in ipairs(u.aceIdle) do
            local a=now*1.54+i*pi*.5
            local ref=u.model.PrimaryPart.Position+V(1.29*cos(a),1.46+.18*sin(a*2),1.16*sin(a))
            pip(p,C(ref)*cam.Rotation*A(0,0,.21*sin(a)),.163,show and .51*Display.peak*Light.exposure(u.aceKit) or 0)
        end
    end
    local f=u.deal
    if not f then return end
    local t=(now-f.at)/.226
    if t>=1 or not u.muzzle or Display.reduce then
        f.root:Destroy()
        u.deal=nil
        return
    end
    local muzzle=u.muzzle.CFrame*C(.49*u.muzzle.Size.X,0,0)
    local center=muzzle.Position+cam.ZVector*.15
    local forward=u.model.PrimaryPart.CFrame.RightVector
    local q=C(center)*cam.Rotation*A(0,0,(f.follow and -.85 or .85)*ease(t))
    local size=.39+.43*ease(4*t)+.32*t
    local gain=(1-ease((t-.42)/.58))*Light.power(f.k)
    square(f.border,q,size,.028,gain*.71)
    for j,s in ipairs(f.sweep) do
        local edge=q*A(0,0,pi*j/2+.31)
        local width=(j==1 and .81 or .51)*size
        Art.line(s,edge*V(-width,0,0),edge*V(width,0,0),.096,gain*(1-ease(t*2)))
    end
    pip(f.icon,q,.415,gain)
    for i,p in ipairs(f.glints) do
        local s=pi*.5*i
        local a=q*V(cos(s)*size,sin(s)*size,0)
        Art.line(p,a,a+forward*(.093+.61*t),.084*(1-t),gain)
    end
end
-- Each tail has its own colour and an eye in the opposite colour.
local twinColors={
    plain={rgb(219,247,255),rgb(109,83,232)},
    flame={rgb(255,197,91),rgb(232,21,61)},
    ice={rgb(255,194,46),rgb(117,214,255)},
    blue={rgb(255,241,186),rgb(112,164,255)},
}
local voices={plain="aceClub",flame="aceHeart",ice="aceDiamond",blue="aceSpade"}
function Fx.new(parent,e,center,k,target,now,scene,audible)
    local combo=paired(e)
    local heavy=combo and k.high
    local meet=combo and not Display.reduce and (k.air and .5 or .56) or 0
    local reveal=Display.reduce and .46 or k.air and .38 or .62
    local root=Instance.new("Folder")
    root.Name,root.Parent=combo and "DoubleReveal" or "CardContact",parent
    local dir=V(e.nx or 1,0,e.ny or 0)
    dir=dir.Magnitude>.001 and dir.Unit or V(1,0,0)
    local near=target.now or center+dir
    local q={root=root,kind=k.id,k=k,combo=combo,heavy=heavy,entry=center,
        normal=dir,origin=V(near.X,center.Y,near.Z),target=target,
        stamp=now,scene=scene,meet=meet,
        duration=combo and (meet+reveal) or .31,draw=Fx.draw}
    Timing.start(q,e,scene and scene.actors and scene.actors[3-e.seat])
    Strike.new(q,e,audible)
    q.star=bits(q.strike.root,heavy and 4 or 2,k.light,k.trim)
    q.flash=Light.star(q.strike.root,"ContactStar",k.light)
    if not Display.reduce and not Display.sparse then
        q.silk=Light.silk(root,k,k.high)
    end
    if combo then
        q.mark=k.flight.makeCard(k,root,k.air and "RisingAce" or "KingCard")
        q.mark:SetAttribute("Suit",k.id)
        q.mark:SetAttribute("Royal",heavy)
        k.flight.setCard(q.mark,C(near),.01,1)
        q.bloom=Flight.sprite(q.mark,"FruitVeil","Reveal",2,k.lime)
        if k.air then q.lift=bits(root,heavy and 3 or 1,k.lime,k.light) end
        if not Display.reduce then
            local colors=k.air and {k.trim:Lerp(k.pip,.22),k.light} or twinColors[k.id]
            q.comets={}
            q.spin=dir:Dot(workspace.CurrentCamera.CFrame.RightVector)>=0 and 1 or -1
            for i=1,2 do
                local col=colors[i]
                local base=k.air and k.lime or k.ink:Lerp(col,.53)
                local arc=Light.arc(root,i==1 and "SuitOrbit" or "TwinOrbit",heavy and not Display.sparse and 8 or 5,base,col,heavy)
                local ball=Art.beam(root,"OrbitLight",col)
                local eye=heavy and Art.beam(root,"OrbitEye",colors[3-i]) or nil
                q.comets[i]={orb=ball,eye=eye,star=Light.star(root,"Comet",col),arc=arc,memory={},
                    haze=heavy and Flight.sprite(ball,"Mist","CometVeil",1,col) or nil}
                local head=q.comets[i]
                head.thread=Light.arc(root,"SilkThread",heavy and 7 or 4,col,k.light,false)
                if heavy and not Display.sparse then
                    Light.filament(arc,k.light)
                    head.dash=Art.beam(root,"CometEdge",k.light)
                    head.wisp=Light.arc(root,"OuterWisp",7,base,k.light,false)
                    head.beads={}
                    for j=1,3 do head.beads[j]=Light.star(root,"RunningGlint",j==2 and col or k.light) end
                end
            end
            q.ring,q.counter=q.comets[1].arc,q.comets[2].arc
            q.splash=Light.star(root,"Confluence",k.lime)
            q.coreFlash=Light.star(root,"BloomCore",k.light)
            q.rays=bits(root,Display.count(heavy and 10 or 6),k.light,k.trim)
            if heavy and not Display.sparse then
                q.shock=Light.arc(root,"Ripple",5,k.lime,k.light,false)
                q.afterRing=Light.arc(root,"HaloEcho",5,k.trim,k.light,false)
                q.wings,q.points,q.shards={},{},{}
                for j=1,2 do
                    local wing=Light.arc(root,"Crescent",7,k.lime,k.trim,true)
                    Light.filament(wing,k.light)
                    q.wings[j]=wing
                    q.points[j]=Light.star(root,"CrescentPoint",k.light)
                end
                for j=1,9 do
                    q.shards[j]=j%3==0 and Art.effect(root,k) or Art.fragment(root,k)
                end
            end
            q.apex=Light.star(root,"SkyPoint",k.light)
            if not k.air then
                q.outline=bits(root,4,k.trim,k.light)
                q.seal=bits(root,4,k.lime,k.light)
                q.lock=Light.star(root,"SealClick",k.trim)
            end
        end
        if heavy then
            q.glint=bits(root,2,k.light,k.trim)
            if not Display.sparse and not Display.reduce then
                if k.air then
                    q.sky={}
                    for i=1,7 do q.sky[i]=i%3==0 and Art.effect(root,k) or Art.fragment(root,k) end
                end
                do
                    q.echo={}
                    for i=1,2 do
                        local clone=k.flight.makeCard(k,root,"AceEcho")
                        clone.Transparency=1
                        q.echo[i]=clone
                    end
                end
                q.flakes={}
                for i=1,4 do
                    local f=Art.effect(root,k)
                    f.Name="SuitFleck"
                    q.flakes[i]=f
                end
            end
        end
    end
    return q
end

local function position(q)
    local target=q.target
    return target.showPose and target.showPose.pos or target.now or q.origin
end
local centers={Nut=1.34,Husk=1.52,Melon=1.47,Torch=2.04}
-- Save where each head actually flew. Old samples stay in world space
-- while the target moves. No control point is pulled to the newest centre.
local function remember(c,t,p)
    local samples=c.memory
    local last=samples[#samples]
    if last and t>last.t and (p-last.p).Magnitude>5.6 then table.clear(samples) last=nil end
    if last and t-last.t<.003 then
        last.p=p
        return
    end
    local item
    if #samples>1 and (t-samples[2].t>.264 or #samples>=68) then item=table.remove(samples,1) end
    item=item or {}
    item.p,item.t=p,t
    samples[#samples+1]=item
end

local function paintTrail(c,rail,now,duration,offset,cam,width,gain,phase,kind)
    if gain<.003 then Light.trace(rail,width,0,phase) return end
    local samples=c.memory
    local j=1
    local endTime=now-offset
    local first=max(endTime-duration,samples[1].t)
    for i=0,rail.n do
        local f=i/rail.n
        local t=first+(endTime-first)*f
        while j<#samples and samples[j+1].t<t do j+=1 end
        local a,b=samples[j],samples[j+1]
        local p=a.p
        if b then p=p:Lerp(b.p,clamp((t-a.t)/max(.0001,b.t-a.t),0,1)) end
        if kind~=0 then
            local theta=kind*1.47+t*24.3+(1-f)*4.7+phase*.17
            local wide=(kind==1 and .188 or .323)*(1-f^2)*ease((now-.02)/.106)
            local tangent=b and b.p-a.p or p-samples[max(1,j-1)].p
            local across=cam.ZVector:Cross(tangent)
            across=across.Magnitude>.001 and across.Unit or cam.UpVector
            p+=across*(wide*sin(theta))+cam.ZVector*(wide*.69*cos(theta))
        end
        rail.path[i]=p
    end
    Light.trace(rail,width,gain,phase)
end

-- Two shearing crescents emerge from the crossing. The second rim and
-- the crystal fragments have their own timing, independent of the flash.
local function scatter(q,elapsed,anchor,cf,power)
    local k=q.k
    local air=k.air
    for i,arc in ipairs(q.wings) do
        local sign=(i==1 and 1 or -1)*q.spin
        local u=clamp((elapsed-.022-(i-1)*.014)/(air and .193 or .229),0,1)
        local alpha=power*ease(u/.136)*(1-ease((u-.403)/.597))
        local expand=1-(1-u)^3
        local roll=(air and .07 or -.13)*q.spin+(.52-.71*u)*sign
        local frame=C(anchor+cf.ZVector*.16)*cf.Rotation*A(0,0,roll)
        for j=0,arc.n do
            local f=j/arc.n
            local x=.08+expand*((air and 3.81 or 4.22)*f+1.31*u)
            local y=(air and 1.21 or .96)*sin(pi*f)*(.23+.77*expand)
                +.56*sin(2*pi*f)*expand+.41*f*u
            arc.path[j]=frame*V(sign*x,(air and 1 or sign)*y,.47*sin(4*f+u*2))
        end
        Light.trace(arc,(air and .214 or .317)*(1-.63*u),alpha,13*u+i,true)
        Light.flash(q.points[i],arc.path[arc.n-1],1.56,1.2,roll,alpha)
    end
    local halo=clamp((elapsed-.071)/.21,0,1)
    Light.wind(q.afterRing,C(anchor)*cf.Rotation*A(1.12,0,.31*q.spin),
        .67+3.15*(1-(1-halo)^2),.31,pi*2,0,.058*(1-.89*halo),power*.72*sin(pi*halo),true)
    for j,p in ipairs(q.shards) do
        local f=clamp((elapsed-.076-.009*(j%4))/.226,0,1)
        local a=2*pi*j/#q.shards+.23*sin(7*j)
        local flight=1-(1-f)^2
        local drift=cf.UpVector*((air and .93 or -.68)*f*f)
        local x,y=cos(a)*(1.98+.37*(j%4)),sin(a)*(1.48+.46*(j%3))
        local pt=anchor+(cf.RightVector*x+cf.UpVector*y)*(.28+flight)+drift+cf.ZVector*(.33+.57*f*cos(j))
        p.CFrame=C(pt)*cf.Rotation*A(.33*sin(f*pi),.68*sin(7*f+j),a+f*(air and 3.36 or 5.7))
        p.Size=(j%3==0 and V(.248,.252,.036) or V(.144,.42,.03))*(1-.55*f)
        p.Transparency=1-power*sin(pi*f)^.84
    end
end
local function converge(q,cf,age,power)
    local elapsed=age-q.meet
    if not q.ring or q.converged then return end
    if elapsed>=.356 then q.converged=true end
    local k=q.k
    local start=.04
    local orbit=k.air and .32 or .36
    local drawIn=k.air and .1 or .12
    local turn=clamp((age-start)/orbit,0,1)
    local fold=ease((age-start-orbit)/drawIn)
    local squeeze=ease((elapsed+.04)/.04)
    -- The two lights sprout from the intersection. By the first full
    -- orbit frame they are on the same rails and timing as the previous turn.
    local split=ease((age-.029)/.059)
    local gain=power*ease((age-.025)/.036)*(1-ease(elapsed/.028))
    local side=q.spin
    local full=(q.heavy and 2.73 or 2.2)*(.22+.78*ease(age/start))
    local radius=full*(1-fold)*split
    local center=position(q)+V(0,centers[q.target.kind] or 1.85,0)
    local axis=C(center+cf.ZVector*(.19+1.57*fold+1.5*(1-split)))*cf.Rotation*A(0,0,side*.35)
    local angle=side*(turn*(.66+.34*turn)*2*pi+1.178*fold)
    local width=q.heavy and (k.air and .214 or .281) or .128
    for i,comet in ipairs(q.comets) do
        local a=angle+(i-1)*pi
        local hand=i==1 and 1 or -1
        local r=radius*(1+hand*(.10+.034*sin(angle*2)))
        local tilt=.778+.233*fold+.277*hand*cos(turn*2*pi+.31)*(1-fold)
        local frame=axis*A(tilt,0,0)
        local point=frame*V(r*cos(a),hand*.32*(1-fold)*sin(pi*turn)*split,r*sin(a))
        remember(comet,age,point)
        local weight=width*(i==1 and 1.07 or .83)*(1+.15*fold)
        local wave=age*(k.air and 25.7 or 21.4)+pi*i
        local life=k.air and .151 or .179
        local tail=power*split*ease(age/.055)*(1-ease((elapsed+.022)/.083))
        local late=power*split*ease(age/.074)*(1-ease((elapsed+.018)/.142))
        paintTrail(comet,comet.arc,age,life,0,cf,weight,tail,wave,0)
        paintTrail(comet,comet.thread,age,life*1.11,.008,cf,width*.29,tail,wave+pi,1)
        if comet.wisp then
            paintTrail(comet,comet.wisp,age,life*1.21,.032,cf,width*.215,late*.84,wave,-1)
            local behind=Light.sample(comet.arc,.926)
            Art.line(comet.dash,behind,point+(point-behind)*.21,width*.413,gain*.94)
            for j,star in ipairs(comet.beads) do
                local f=(j/3+age*(k.air and 2.76 or 2.41)+.13*i)%1
                local rail=j==1 and comet.arc or j==2 and comet.thread or comet.wisp
                local pt=Light.sample(rail,f)
                local size=(k.air and .73 or .91)*(.46+.54*f)
                Light.flash(star,pt,size,size*.83,a+f*2,(j==3 and late or tail)*sin(f*pi)^2)
            end
        end
        local d=(q.heavy and (k.air and .264 or .352) or .262)*(1+.24*fold)*(1-.61*squeeze)*(i==1 and 1.11 or .91)
        comet.orb.CFrame=C(point)
        comet.orb.Size=V(d,d,d)
        comet.orb.Transparency=1-gain
        local eye=point+cf.ZVector*d*.53
        if comet.eye then
            comet.eye.CFrame=C(eye)
            comet.eye.Size=V(d,d,d)*.44
            comet.eye.Transparency=1-gain
            Flight.glow(comet.haze,4.6*d,4.2*d,0,gain*(.59+.13*cos(wave)))
        end
        Light.flash(comet.star,eye,1.42,1.17,-a,gain*.76)
    end
    if q.flakes then
        for i,g in ipairs(q.flakes) do
            local c=q.comets[1+i%2]
            local f=i<=2 and .61 or .22
            local pt=Light.sample(c.wisp,f)+cf.UpVector*(.19*sin(age*18+i))
            pip(g,C(pt)*cf.Rotation*A(0,.42*sin(angle+i),.56*cos(angle)),.24,gain*(1-fold))
        end
    end
    if elapsed<0 then
        local pin=power*fold^3*(1-.71*squeeze)
        local size=(1.11+1.03*fold)*(1-.72*squeeze)
        Light.flash(q.coreFlash,axis.Position+cf.ZVector*.12,size,size*1.28,angle,pin)
        return
    end
    if not q.burstAt then q.burstAt=axis.Position end
    local anchor=q.burstAt
    if q.wings then scatter(q,elapsed,anchor,cf,power) end
    local scale=q.heavy and 1 or .72
    local t=clamp((elapsed-.052)/.163,0,1)
    local cross=power*(1-ease((elapsed-.014)/(k.air and .068 or .078)))
    local radiusOut=scale*(.17+2.76*(1-(1-t)^2))
    local spread=scale*(.51+.58*ease(elapsed/.026)+.29*t)
    Light.flash(q.splash,anchor,5.93*spread,4.89*spread,.074,cross*(q.silk and .62 or 1))
    Light.flash(q.coreFlash,anchor+cf.ZVector*.09,3.57*spread,5.12*spread,-.17,cross)
    if q.shock then
        Light.wind(q.shock,C(anchor)*cf.Rotation*A(1.32,0,0),radiusOut,0,pi*2,0,
            .107*(1-.95*t),power*ease(t/.084)*(1-ease(t)),true)
    end
    for i,beam in ipairs(q.rays) do
        local a=2*pi*i/#q.rays+.21*sin(i*3.61)
        local u=cf.RightVector*cos(a)+cf.UpVector*sin(a)
        local r=radiusOut*(.79+.13*(i%3))
        Art.line(beam,anchor+u*r*t,anchor+u*(.34+r),.145*(1-.83*t),power*sin(pi*t)^.82)
    end
end

-- Measure the space above the nine-pixel health bar in camera space.
-- If the target is against the top edge, move the reveal beside the bar.
local function above(q,cf)
    local cam=workspace.CurrentCamera
    local bar=q.target.bar
    local point=position(q)+(bar and bar.StudsOffsetWorldSpace or V(0,4.08,0))
    local depth=max(1,(point-cf.Position):Dot(cf.LookVector))
    local pixel=2*depth*math.tan(math.rad(cam.FieldOfView*.5))/max(1,cam.ViewportSize.Y)
    local tall=(centers[q.target.kind] or 1.85)-1.85
    local half=q.heavy and 1.54 or 1.2
    local gap=half+pixel*13+max(0,tall)
    local screen=cam:WorldToViewportPoint(point)
    if screen.Y*pixel<gap+half+.25 and screen.Z>0 then
        local sign=screen.X<cam.ViewportSize.X*.5 and 1 or -1
        return point+cf.RightVector*(sign*(half+pixel*41))+cf.ZVector*.35
    end
    return point+cf.UpVector*gap+cf.ZVector*.35
end
local function rim(lines,cf,size,width,alpha)
    local x,y=.376*size,.554*size
    local p=cf*V(-x,y,0)
    for j,line in ipairs(lines) do
        local to=cf*V(j<=2 and x or -x,(j==2 or j==3) and -y or y,0)
        Art.line(line,p,to,width,alpha)
        p=to
    end
end
-- From top left to bottom right in the printed card's local plane. This
-- axis is steeper than 45 degrees. The two corners stay on the hinge.
local hinge=V(.752,-1.108,0).Unit
local function turnKing(q,cf,age,power)
    local still=Display.reduce
    local show=still and 1 or ease((age-.01)/.072)
    local fade=still and ease((age-.295)/.147) or ease((age-.483)/.134)
    local visible=show*(1-fade)
    local function spin(t) return still and 0 or ease((t-.094)/.32) end
    local progress=spin(age)
    local preload=still and 0 or sin(pi*clamp((age-.037)/.057,0,1))^2
    local settle=still and 1 or clamp((age-.414)/.127,0,1)
    local vibration=sin(settle*4*pi)*(1-settle)^1.42
    local hit=sin(pi*clamp((age-.391)/.072,0,1))^2
    local size=(q.heavy and 2.05 or 1.62)*(.46+.54*show+.12*hit+.069*vibration)*(1-.45*fade)
    local center=above(q,cf)+cf.UpVector*(.075*vibration-.19*(1-show))
        +cf.RightVector*(.068*vibration)-cf.ZVector*(.17*preload)
    local frame=C(center)*cf.Rotation
    local card=frame*CFrame.fromAxisAngle(hinge,2*pi*progress-.143*preload)*A(0,0,.068*vibration)
    q.k.flight.setCard(q.mark,card,size,1-visible)
    Flight.glow(q.bloom,1.61*size,1.96*size,0,visible*power*(.46+.4*hit))
    if not q.seal then return end
    if not q.locked and age>=.414 then
        q.locked=true
        if q.scene and q.scene.seat and age<.504 then
            Sound.play(q.scene,"aceCut",q.stamp+q.realAge,.71,1.42,"aceLock")
            Sound.play(q.scene,"clash",q.stamp+q.realAge,.29,1.51,"aceChime")
        end
    end
    local pulse=clamp((age-.414)/.179,0,1)
    rim(q.outline,card*C(0,0,-.044),1.036*size,.038,power*visible*(.54+.39*hit))
    rim(q.seal,frame,size*(1+.72*(1-(1-pulse)^2)),.076*(1-.86*pulse),power*sin(pi*pulse)^.8)
    Light.flash(q.lock,center-cf.ZVector*.18,5.18,5.24,-.596,hit*.76*power)
    Light.flash(q.apex,card*V(-.375*size,.551*size,.077),.91,1.46,0,visible*power)
    for i,echo in ipairs(q.echo or {}) do
        local lag=spin(age-i*.027)
        local pose=(frame-cf.ZVector*(.17*i))*CFrame.fromAxisAngle(hinge,2*pi*lag)
        q.k.flight.setCard(echo,pose,size*(1+.039*i),1-power*visible*sin(pi*lag)^.68*(.36-.09*i))
    end
    for i,p in ipairs(q.glint or {}) do
        local axis=frame*A(0,0,(i==1 and 1 or -1)*.974)
        Art.line(p,axis*V(-size*.931,0,-.19),axis*V(size*.931,0,-.19),.063,hit*power)
    end
end

local function rise(q,cf,age,power)
    local still=Display.reduce
    local t=age/(q.heavy and .298 or .268)
    if not q.launch then
        q.side=q.normal:Dot(cf.RightVector)>=0 and 1 or -1
        q.launch=above(q,cf)
        q.flight=V(0,q.heavy and 7.65 or 5.24,0)+cf.UpVector*(q.heavy and 1.12 or .72)
        q.drift=cf.RightVector*q.side*(q.heavy and 1.08 or .64)
    end
    local side=q.side
    local flip=ease((t-.055)/.263)
    local shine=sin(pi*clamp((t-.19)/.43,0,1))^2
    local visible=still and (1-ease((age-.27)/.15)) or ease((t-.045)/.147)*(1-ease((t-.73)/.245))
    local function location(f)
        if still then return above(q,cf) end
        local u=clamp((f-.063)/.87,0,1)
        return q.launch+q.flight*(.235*u+.765*u*u)+q.drift*(u+.164*sin(u*pi))
    end
    local pos=location(t)
    local size=(q.heavy and 1.88 or 1.31)*(still and 1 or
        (.53+.47*flip+.063*shine)*(1-.74*ease((t-.51)/.45)))
    local turn=still and C() or A(-.17*(1-flip),side*pi*(1-flip),side*(.49*(1-flip)-.13-.24*ease((t-.48)/.53)))
    local card=C(pos)*cf.Rotation*turn
    q.k.flight.setCard(q.mark,card,size,1-visible)
    Flight.glow(q.bloom,1.98*size,1.92*size,0,power*visible*(.63+.29*shine))
    local trail=power*ease((t-.117)/.24)*(1-ease((t-.76)/.304))
    for j,p in ipairs(q.lift) do
        local x=(j==1 and 0 or j==2 and -.244 or .244)
        local delta=cf.RightVector*x
        local from=location(max(0,t-.52+.51*ease((t-.68)/.43)))+delta*.33-cf.ZVector*.27
        Art.line(p,from,pos+delta-cf.ZVector*.24,j==1 and .193 or .061,trail)
    end
    if q.echo then
        for i,p in ipairs(q.echo) do
            local point=location(t-.069*i)-cf.ZVector*(.12*i)
            q.k.flight.setCard(p,C(point)*cf.Rotation*turn,size*(1-.14*i),1-trail*(.41-.125*i)*visible)
        end
    end
    for i,g in ipairs(q.sky or {}) do
        local side=i%2==0 and -1 or 1
        local f=clamp((t-(.214+.043*i))/.734,0,1)
        local base=location(.33+.091*i)
        local pt=base+cf.RightVector*(side*(.22+f*(1.08+.24*cos(i))))
            +cf.UpVector*(.52*sin(pi*f)-1.38*f*f)
        local alpha=sin(pi*f)*power
        g.CFrame=C(pt)*cf.Rotation*A(0,.52*sin(f*7+i),side*(.13+f*3.3))
        g.Size=(i%3==0 and V(.235,.235,.032) or V(.171,.379,.035))*(1-.52*f)
        g.Transparency=1-alpha*.92
    end
    if q.glint then
        local gleam=card*C(.314*size,.472*size,.111)
        for i,p in ipairs(q.glint) do
            local w=i==1 and .48 or .36
            local ray=gleam*A(0,0,.19+i*pi/2)
            Art.line(p,ray*V(-w,0,0),ray*V(w,0,0),.07,shine*power)
        end
    end
    local spark=sin(pi*clamp((t-.813)/.312,0,1))^2
    Light.flash(q.apex,location(1),3.96,3.15,.12,power*spark)
end

function Fx.draw(q,age)
    if q.combo and q.scene and q.scene.show and q.scene.show.winner and age>.158 then q.duration=0 end
    if not Timing.advance(q,age) then return false end
    local now=q.stamp+age
    age=q.artTime
    local cf=workspace.CurrentCamera.CFrame
    local k=q.k
    local power=Light.power(k)
    if not q.contactDone then
        if age<.31 then
            local center=position(q)+V(0,centers[q.target.kind] or 1.85,0)
            Strike.draw(q,cf,center,age,power)
        else
            q.contactDone=true
            if q.strike.chip and q.strike.chip.Parent then q.strike.chip:Stop() end
            q.strike.root:Destroy()
            if q.silk then q.silk.gui.Enabled=false end
            q.strike,q.star,q.flash=nil,nil,nil
        end
    end
    if q.combo then
        converge(q,cf,age,power)
        local elapsed=age-q.meet
        if q.heavy and not Display.reduce and elapsed>=-.127 and elapsed<0 and q.scene and q.scene.seat then
            if not q.drawCue then
                q.drawCue=true
                q.rush=Sound.play(q.scene,"aceDeal",now,.31,.86,"aceGather")
            end
            if q.rush and q.rush.Parent then
                q.rush.PlaybackSpeed=.86+.71*ease((elapsed+.127)/.111)
                q.gatherVolume=q.gatherVolume or q.rush.Volume
                q.rush.Volume=q.gatherVolume*(1-ease((elapsed+.031)/.031))
            end
        end
        if elapsed>=0 then
            if q.silk and q.burstAt and not q.faded then
                local life=q.heavy and (k.air and .291 or .342) or .202
                Light.sweep(q.silk,q.burstAt+cf.ZVector*.32,q.spin*(k.air and .17 or -.105),
                    q.heavy and (k.air and 7.95 or 8.68) or 5.36,elapsed/life,power)
                if elapsed>=life then q.faded=true end
            end
            if not q.released then
                q.released=true
                if q.rush and q.rush.Parent then q.rush:Stop() end
                if q.scene and q.scene.seat and elapsed<.103 then
                    local pitch=clamp(.32/max(.05,q.duration-q.realAge),q.heavy and 1 or 1.1,1.28)
                    q.voice=Sound.play(q.scene,voices[k.id],now,q.heavy and 1.08 or .9,pitch,"aceReveal")
                end
            end
            if q.voice and q.voice.Parent then
                q.volume=q.volume or q.voice.Volume
                q.voice.Volume=q.volume*ease((q.duration-q.realAge)/.061)
            end
            if k.air then rise(q,cf,elapsed,power) else turnKing(q,cf,elapsed,power) end
        end
    end
    return true
end

function Fx.castSound(scene,now,second)
    Sound.play(scene,"aceDeal",now,.86,second and 1.09 or 1,second and "aceReturn" or "aceDeal")
end
Fx.cutSound=Strike.sound
return Fx
