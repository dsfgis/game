-- The costume borrows the existing, synchronized Double result clock. No
-- state is sent to the server and no extra shots are inserted into the duel.
local S=game:GetService("ReplicatedStorage")
local Art=require(S:WaitForChild("AceArt"))
local Light=require(S:WaitForChild("AceLight"))
local Crest=require(S:WaitForChild("AceCrest"))
local Flight=require(S:WaitForChild("CitronFlight"))
local FX=require(S:WaitForChild("ShowEffects"))
local Display=require(S:WaitForChild("DisplaySettings"))
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi,clamp=math.sin,math.cos,math.pi,math.clamp
local up=V(0,1,0)
local Finale={}
local stings={plain="aceClub",flame="aceHeart",ice="aceDiamond",blue="aceSpade"}
local function curve(t,a,b)
    local u=clamp((t-a)/(b-a),0,1)
    return u*u*(3-2*u)
end
local function pulse(t,a,b,c)
    return curve(t,a,b)*(1-curve(t,b,c))
end
local function make(s,k)
    local root=Instance.new("Folder")
    root.Name,root.Parent="AceFinale",s.root
    root:SetAttribute("Suit",k.id)
    root:SetAttribute("Rank",k.rank)
    root:SetAttribute("Royal",k.high)
    local rich=k.high and not Display.sparse and s.localGame and not Display.reduce
    local q={root=root,k=k,royal=rich,paths={},wakes={},flashes={},hand={},rays={},stars={},dust={},bands={},gems={},
        threads={},edges={},spark={},blades={},splinters={},flakes={},cuts={},discard={},leadLines={}}
    if s.localGame and not Display.reduce then
        local grade=Instance.new("ColorCorrectionEffect")
        grade.Name="AceSpotlight"
        grade.Parent=workspace.CurrentCamera
        q.grade=grade
        root.Destroying:Once(function() grade:Destroy() end)
    end
    Crest.seal(q,k,rich)
    q.crown=Light.arc(root,"UpperSeal",5,k.trim,k.light,true)
    q.master=k.flight.makeCard(k,root,k.air and "SkyAce" or "RoyalStrike")
    q.master.Transparency=1
    q.corner=Light.star(root,"LeadingStar",k.light)
    for i=1,2 do q.leadLines[i]=Art.beam(root,"MasterEdge",i==1 and k.light or k.lime) end
    for i=1,(rich and 3 or 2) do
        q.bands[i]=Light.arc(root,"Ascension",rich and 5 or 3,k.lime,k.light,rich)
        if rich then q.threads[i]=Light.arc(root,"Spiral",5,k.trim,k.light,false) end
    end
    if rich then q.silk=Light.silk(root,k,true) end
    q.pin=Light.star(root,"Focus",k.light)
    for i=1,4 do q.blades[i]=Art.beam(root,"Fold",i%2==0 and k.lime or k.light) end
    if rich then
        q.echo=Light.arc(root,"Aftershock",5,k.trim,k.light,false)
        for i=1,6 do
            q.splinters[i]=Light.arc(root,"StarArc",2,k.lime,k.light,true)
            q.flakes[i]=Light.star(root,"StarFragment",i%2==0 and k.light or k.lime)
        end
        q.inner=Light.arc(root,"OrbitInlay",5,k.lime,k.light,false)
        q.shock=Light.arc(root,"Refraction",5,k.lime,k.light,true)
    end
    q.pillar=Art.beam(root,"Zenith",k.light)
    q.veil=Art.beam(root,"Column",k.lime)
    q.shaft=Light.shaft(root,k.lime)
    q.haze=Flight.sprite(q.veil,"Mist","PrismLight",1,k.lime)
    q.glory=Light.star(root,"CrownLight",k.light)
    q.flare=Light.star(root,"FourPointStar",k.light)
    q.tint=Light.star(root,"StarBloom",k.lime)
    q.glint=Light.star(root,"LowerFlash",k.light)
    for i=1,(rich and (k.air and 10 or 12) or Display.sparse and 4 or 6) do
        local card=k.flight.makeCard(k,root,"OrbitCard")
        k.flight.setCard(card,C(s.b),.03,1)
        q.hand[i]=card
        q.cuts[i]=Art.beam(root,"PiercingStroke",i%2==1 and k.light or k.lime)
        if rich then
            q.edges[i]=Art.beam(root,"Rim",k.light)
            q.spark[i]=Light.star(root,"Corner",k.light)
            q.wakes[i]=Light.arc(root,"CardEdgeTrail",4,k.lime,k.light,false)
            if i%2==1 then q.flashes[i]=Light.star(root,"CutFlash",k.light) end
        end
        if (rich and i<=8) or i<3 then q.stars[i]=Light.star(root,"Diadem",k.light) end
    end
    for i=1,(rich and (k.air and 14 or 18) or 7) do
        q.rays[i]=Art.beam(root,"StarRay",i%3==0 and k.trim or i%2==0 and k.lime or k.light)
        local pip=i%3==0 and Art.effect(root,k) or Art.fragment(root,k)
        pip.Name="FallingSuit"
        q.dust[i]=pip
        if rich and i<=6 then
            local scrap=k.flight.makeCard(k,root,"TumblingCard")
            k.flight.setCard(scrap,C(s.b),.02,1)
            q.discard[i]=scrap
        end
    end
    return q
end

-- One hero card owns the last beat. It stays ahead of the upper ring, so
-- no orbit line crosses the ink. A launches upward and K dives into the seal.
local function lead(q,t,top,center,cam,lum,motion)
    local k=q.k
    local appear=curve(t,.315,.594)
    local strike=curve(t,k.air and 1.105 or 1.158,1.372)
    local high=top-up*.26
    local start=k.air and center-up*(.87+.77*appear) or high+up*.29
    local finish=k.air and top+up*1.25 or center-up*2.69
    local point=start:Lerp(finish,strike*motion)+cam.ZVector*1.62
    if k.air then
        point+=cam.RightVector*((.47*sin(pi*strike)-.96*(1-strike))*motion)
    else
        point-=up*.39*(1-appear)
    end
    local flip=Display.reduce and 0 or curve(t,.43,.919)
    local twist=k.air and A(0,pi*(1-appear)*motion,.15*motion-.48*strike)
        or CFrame.fromAxisAngle(V(.752,-1.108,0).Unit,2*pi*flip)
    local card=C(point)*cam.Rotation*twist
    local alpha=appear*(1-curve(t,1.315,1.437))
    local size=(k.air and 1.79 or 2.01)*(.29+.71*appear)*(1+.14*pulse(t,.85,1.09,1.29))
    k.flight.setCard(q.master,card,size,1-alpha)
    Light.flash(q.corner,card*V(-.369*size,.53*size,.076),1.31,1.66,.13,lum*alpha)
    local power=lum*pulse(t,1.125,1.306,1.452)
    for j,beam in ipairs(q.leadLines) do
        local delta=cam.RightVector*(j==1 and -.59 or .59)
        local from=start+cam.ZVector*1.39+delta
        local to=point+delta-cam.ZVector*.15
        Art.line(beam,from:Lerp(to,curve(t,1.36,1.46)),to,.092,power)
    end
end

-- Each row exits its orbit, slices across the target and re-enters on a
-- second bearing. Signed coordinates keep both halves of each cut visible.
local firstWave=.648
local rowDelay=.112
local passA,passB=.157,.409
local function route(air,row,lane,rank)
    local sign=lane%2==0 and 1 or -1
    local spread=(math.floor(lane/2)-.5)
    local a=(air and (.67+.43*(row-1)) or ({.64,-.64,.047})[row])
        +spread*.22+(air and .26*sign or 0)
    local b=air and (pi-a+.28*sign) or -a+.32*sign
    local entry=V(cos(a),sin(a),0)*(air and 1 or sign)
    local exit=V(cos(b),sin(b),0)*(air and 1 or -sign)
    local function normal(v) return V(-v.Y,v.X,0) end
    return {entry=entry,exit=exit,side=normal(entry),out=normal(exit),sign=sign,
        offset=.27*spread+.14*sign,spin=rank*.73,air=air}
end
local function stroke(path,t,start)
    local a,b,side,out=path.entry,path.exit,path.side,path.out
    local n=path.offset
    local depth=V(0,0,n*.62)
    local span=3.19
    local function cut(d,v,u)
        return d*(span*u)+v*(n+.23*u^2)+depth-V(0,0,1.61*u*u)
    end
    if t<passA-.076 then
        return start:Lerp(cut(a,side,-1),curve(t,0,passA-.076))
    elseif t<passA+.076 then
        return cut(a,side,(t-passA)/.076)
    elseif t<passB-.076 then
        local f=curve(t,passA+.076,passB-.076)
        local around=path.air and side*path.sign or (side-out)*.69
        return cut(a,side,1):Lerp(cut(b,out,-1),f)
            +(around*2.57+V(0,path.air and .48 or .21,-1.52))*sin(pi*f)
    elseif t<passB+.076 then
        return cut(b,out,(t-passB)/.076)
    end
    local f=curve(t,passB+.076,passB+.422)
    local wind=path.sign*f*(path.air and 1.92 or 2.62)
    local drift=V(0,path.air and 2.18 or -1.46,-.6)*f
    return CFrame.Angles(0,0,wind)*cut(b,out,1)*(1+.38*f)+drift
end
local function fly(q,index,row,j,now,start,aim,cam,lum,hand,tilt,size,alpha)
    local k=q.k
    local path=q.paths[index]
    if not path then
        path=route(k.air,row,j,index)
        q.paths[index]=path
    end
    local t=now-.017*math.floor(j/2)
    local origin=cam:VectorToObjectSpace(start-aim)
    local join=curve(t,0,.102)
    local cut1=pulse(t,passA-.085,passA,passA+.105)
    local cut2=pulse(t,passB-.085,passB,passB+.105)
    local cut=cut1+cut2
    local p=stroke(path,t,origin)
    local point=aim+cam:VectorToWorldSpace(p)
    local v=stroke(path,t+.009,origin)-stroke(path,t-.009,origin)
    local rot=math.atan2(v.Y,v.X)-pi*.5
    local angle=tilt+math.atan2(sin(rot-tilt),cos(rot-tilt))*join
    local twirl=curve(t,passA+.071,passB-.068)+curve(t,passB+.063,passB+.39)
    local bank=.17*math.sin(path.spin+t*21)+hand*(.69*cut+2*pi*twirl)
    local body=C(point)*cam.Rotation*A(.14*cos(path.spin+t*16),bank,angle)
    size=size+join*((k.air and 1.03 or 1.157)*(.92+.13*cut)-size)
    alpha=alpha+(1-alpha)*join
    local age=now+firstWave+(row-1)*rowDelay
    alpha*=1-curve(age,1.392,1.61+.031*(index%3))
    local arc=q.wakes[index]
    if arc and t>0 and t<.706 then
        for m=0,arc.n do
            local lag=(1-m/arc.n)*(.071+.031*cut)
            arc.path[m]=aim+cam:VectorToWorldSpace(stroke(path,t-lag,origin))-cam.ZVector*.173
        end
        Light.trace(arc,(k.air and .117 or .16)*(.73+.52*cut),
            lum*alpha*curve(t,0,.077)*(1-curve(t,.565,.694)),t*24+index)
    elseif arc and arc.visible then Light.trace(arc,0,0,0) end
    local second=t>.278
    local rel=t-(second and passB or passA)
    local direction=second and path.exit or path.entry
    local d=cam:VectorToWorldSpace(direction)
    local transverse=cam:VectorToWorldSpace(second and path.out or path.side)
    local focus=aim+transverse*path.offset+cam.ZVector*.1
    local sliver=pulse(rel,-.053,.019,.116)
    Art.line(q.cuts[index],focus-d*(3.22-2.98*curve(rel,.004,.118)),
        focus+d*(-.77+4.37*curve(rel,-.061,.075)),k.air and .059 or .089,lum*sliver)
    if q.flashes[index] then
        Light.flash(q.flashes[index],focus+cam.ZVector*.17,3.58,1.29,
            math.atan2(direction.Y,direction.X),lum*pulse(rel,-.019,.007,.071))
    end
    return body,size,alpha
end

-- Stagger three orbits in height and phase. K's middle row counters the
-- outer rows. A's ribbons travel up together and launch in successive waves.
local function crown(q,s,base,top,center,cam,lum,motion)
    local t,k=s.t,q.k
    local opening=curve(t,.19,.556)
    local rise=curve(t,.26,.923)
    local release=curve(t,1.36,1.666)
    local gain=lum*opening*(1-curve(t,1.693,2.121))
    local radius=.18+(1.89+.58*release)*opening
    local time=t*motion
    local rotate=-time*1.87
    local cap=top-cam.ZVector*1.38+up*.31
    Light.wind(q.crown,C(cap),radius,rotate,2*pi,0,.065,gain*.81,true)
    if q.inner then Light.wind(q.inner,C(cap),radius*.843,-rotate,5.7,0,.029,gain*.78) end
    for i,star in ipairs(q.stars) do
        local a=rotate+2*pi*i/#q.stars
        local pos=cap+V(cos(a)*radius,0,sin(a)*radius)
        local f=(i%2==0 and .92 or .57)*(.84+.16*sin(time*9+i))
        Light.flash(star,pos,f,f*1.26,.12,gain)
    end
    local aim=center+cam.ZVector*1.69
    local gather=curve(t,.535,.694)
    local step=.91-math.max(0,.91-t)^1.25
    local n=#q.bands
    local index=0
    for row,arc in ipairs(q.bands) do
        local count=math.floor(#q.hand/n)+(row<=#q.hand%n and 1 or 0)
        local layer=(row-1)/(n-1)
        local hand=not k.air and row==2 and -1 or 1
        local open=curve(t,.136+.093*layer,.481+.121*layer)
        local turn=hand*step*(k.air and 6.59 or 7.64+1.12*layer)*motion+1.281*row
        local lift=(k.air and 1.56 or .92)*rise
        local origin=base+up*(1.06+lift+layer*(k.air and 2.47 or 3.17))
        local frame=C(origin)*cam.Rotation*A(.207+.071*layer,0,(layer-.5)*.19)
        local r=(.39+open*(row==2 and 2.21 or 2.87))*(1+.106*gather)
        local slope=k.air and .831 or .246
        local sweep=hand*2*pi
        local send=firstWave+(row-1)*rowDelay
        local bright=lum*open*(1-curve(t,send-.12,send+.03))
        local band=frame*C(0,0,-.157)
        Light.wind(arc,band,r,turn,sweep,slope,k.air and .067 or .089,bright*.72)
        if q.threads[row] then
            Light.wind(q.threads[row],band,r,turn,sweep,slope,.027,bright*.78,false,0,row*pi+time*12,.169)
        end
        for j=0,count-1 do
            index+=1
            local f=j/count
            local a=turn-sweep*f
            local pt=frame*V(r*cos(a),-slope*f,r*sin(a))
            local near=.5+.5*sin(a)
            local tilt=hand*(.334+.16*sin(a))*(1-.57*gather)
            local size=(q.royal and .96 or .871)*(.42+.58*open)*(.74+.26*near)
            local alpha=open*(.53+.47*near)
            local body=C(pt)*cam.Rotation*A(.19*cos(a),(.54*sin(a)+hand*pi*(1-open))*(1-gather),tilt)
            if Display.reduce then
                alpha*=1-curve(t,.92,1.27)
            elseif t>=send then
                body,size,alpha=fly(q,index,row,j,t-send,pt,aim,cam,lum,hand,tilt,size,alpha)
            end
            k.flight.setCard(q.hand[index],body,size,1-alpha)
            if q.edges[index] then
                local blink=(.5+.5*cos(14*time+2.7*index))^4
                local corner=body*V(.379*size,.552*size,.054)
                Art.line(q.edges[index],body*V(.379*size,-.552*size,.054),corner,
                    (.039+.031*blink)*size,alpha*lum*(.42+.57*blink))
                local span=(.36+.76*blink)*size
                Light.flash(q.spark[index],corner,span,1.36*span,tilt*.31,alpha*lum)
            end
        end
    end
    lead(q,t,top,center,cam,lum,motion)
end

local function detonate(q,s,cam,center,lum,motion)
    local age=s.t-1.36
    local k=q.k
    local bloom=pulse(age,-.044,.023,.294)
    local flash=pulse(age,-.021,.039,.197)
    local force=curve(age,0,.445)
    local gain=(1-curve(age,.074,.553))*curve(age,-.005,.042)*lum
    local pos=center+cam.ZVector*(1.41-.93*force)+up*(k.air and .58 or -.86)*motion
    -- The spiral closes on a pin of light for 80 ms before the big star.
    local pull=curve(age,-.322,-.086)
    local charge=pulse(age,-.302,-.083,.013)
    local peak=k.air and .88 or 1
    local face=C(pos)*cam.Rotation
    for i,p in ipairs(q.blades) do
        local line=face*A(0,0,pi/4+(i-1)*pi/2)
        local reach=4.72*(1-.902*pull)*motion
        Art.line(p,line*V(.074,0,0),line*V(reach,0,0),.052+.086*pull,charge*lum)
    end
    Light.flash(q.pin,pos,1.86,2.74,pi/4,charge*lum)
    Light.flash(q.tint,pos,(7.53+force*4.62)*peak,8.74+2.16*force,.018,lum*bloom*(q.silk and .69 or .84))
    if q.silk then
        Light.sweep(q.silk,pos+cam.ZVector*.44,k.air and .185 or -.094,k.air and 11.64 or 12.96,age/.446,lum)
    end
    Light.flash(q.flare,pos+cam.ZVector*.11,5.59+2.17*force,6.84+force*2.41,-.033,lum*flash)
    if q.shock then
        local plane=face*A(pi*.5,0,0)
        for i,p in ipairs(q.discard) do
            local a=pi*i/3+.24
            local travel=curve(age,.053,.621+.089*cos(i))
            local d=cam.RightVector*cos(a)+cam.UpVector*sin(a)
            local drift=up*(k.air and 1.46 or -1.71)*travel^2
            local point=pos+d*(.54+travel*4.67)+drift+cam.ZVector*cos(i)*travel
            local body=C(point)*cam.Rotation*A(a*travel,travel*6.48,a+travel*5)
            k.flight.setCard(p,body,.66-.33*travel,1-lum*pulse(age,.036,.163,.656)*.82)
        end
        local echo=curve(age,.084,.545)
        Light.wind(q.shock,plane,.25+5.36*force,.24,2*pi,0,.145*(1-.96*force),gain*.96,true)
        Light.wind(q.echo,plane,.27+4.54*echo,-.24,2*pi,0,.068*(1-.92*echo),lum*pulse(age,.07,.175,.572),true)
        for i,arc in ipairs(q.splinters) do
            local tick=curve(age,.018*(i%3),.507+.084*(i%2))
            local a=i*pi/3+.13+.81*tick
            local radius=(.36+(4.66+.62*sin(7*i))*tick)
            local power=lum*pulse(age,.018*(i%3),.132+.027*(i%2),.599)
            local tip=Light.wind(arc,plane,radius,a,1.16-.76*tick,0,.139*(1-.91*tick),
                power,false,-.63*tick)
            local size=(i%2==0 and 2.86 or 1.57)*(1-.52*tick)
            Light.flash(q.flakes[i],tip,size,1.23*size,.45*tick,power)
        end
    end
    for j,p in ipairs(q.rays) do
        local theta=j/#q.rays*2*pi+.166*sin(9*j)
        local dir=cam.RightVector*cos(theta)+cam.UpVector*sin(theta)
        local a=curve(age,-.012,.315+.098*cos(j*24))
        local d=(3.37+2.54*(j%3)*.5)*motion
        local from=pos+dir*d*(.019+.98*a)
        local tip=pos+dir*d*(.46+.74*a)
        Art.line(p,from,tip,(j%3==0 and .216 or .082)*(1-.85*a),gain*(1-.6*a)*peak)
        local g=q.dust[j]
        local drift=(k.air and 1.06 or -1.39)*force^2*motion
        local v=pos+dir*(.52+force*d)+cam.ZVector*(.33*cos(j))+up*drift
        local size=(.26+.124*(j%3))*(1-.31*force)
        g.CFrame=C(v)*cam.Rotation*A(0,sin(theta+age*18),age*(j%2==0 and 6 or -6)*motion)
        g.Size=V(j%3==0 and size or size*.56,j%3==0 and size or size*1.26,.038)
        g.Transparency=1-lum*pulse(age,.074,.186,.663)
    end
end

function Finale.play(s,scene,w,l,kit)
    local t=s.t
    local target=scene.actors[3-s.winner]
    if not s.aceStyle then
        local hit=target.lastBlow
        local skill=hit and hit.drone and Crest.style(kit,hit.drone)
        s.aceStyle=skill or kit.styles[hit and hit.element] or kit.styles.plain
    end
    local k=s.aceStyle
    local motion=Display.reduce and .13 or 1
    local rise=curve(t,.216,.842)
    local wind=pulse(t,.65,1.212,1.411)
    local flash=pulse(t,1.334,1.388,1.668)
    local follow=curve(t,1.31,1.486)
    local drift=sin(t*6.8)*.072
    local base=s.b+up*.085
    local height=Display.reduce and 5.17 or 7.38
    local center=base+up*(1.714+2.07*rise*motion)
    local top=base+up*(.18+(height-.18)*curve(t,.2,.634))
    -- The defeated plant stays at the axis of the column until the flash.
    l.pos+=up*((2.07+drift)*rise+.97*follow)*motion
    l.tilt=(.17*rise-.43*flash)*motion
    l.spin=.11*motion*sin(t*5)*rise
    local hit=0
    if not Display.reduce then
        for i=1,3 do
            local delay=firstWave+(i-1)*rowDelay
            local slice=pulse(t,delay+passA-.012,delay+passA+.025,delay+passA+.097)
            local back=pulse(t,delay+passB-.011,delay+passB+.017,delay+passB+.084)
            local sign=i==2 and -1 or 1
            hit=math.max(hit,slice,back)
            l.tilt+=.186*sign*(slice-back)
            l.pos+=s.axis*(.193*sign*(slice-back))+up*(k.air and .149 or -.082)*math.max(slice,back)
            FX.sound(s,delay+passA,"aceCut",.71-.055*i,1.08+i*.161,"cutIn"..i)
        end
        FX.sound(s,firstWave+passB+.03,"aceCut",.68,1.62,"cutReturn")
        FX.sound(s,firstWave+rowDelay*2+passB,"aceCut",.72,.93,"cutDown")
        FX.beat(s,scene,firstWave+passA,.144,.078)
        FX.beat(s,scene,firstWave+passB+.03,.169,.084)
    end
    l.squash=(l.squash or 0)+.09*hit
    l.fade=curve(t,1.348,1.49)
    w.pos-=s.axis*(.38*wind+.47*flash)*motion
    w.mouth=.26*wind+.13*flash
    w.flick=-.51*wind+.42*flash
    w.tilt=(.162*rise+.11*wind-.26*flash)*(1-curve(t,1.58,2.14))
    w.squash=.064*wind+.12*flash
    if t>=2.161 then
        if s.trick then s.trick.root:Destroy() s.trick=nil end
        return
    end
    if not s.trick then s.trick=make(s,k) end
    local q=s.trick
    local cam=workspace.CurrentCamera.CFrame
    local lum=Light.power(k)
    local early=pulse(t,.168,.261,.52)
    local endLight=pulse(t,1.319,1.405,2.134)
    local open=curve(t,.116,.399)*(1-curve(t,1.45,2.068))
    local radius=.18+curve(t,.117,.431)*(3.21+.46*early+.48*flash)
    if q.grade then
        local shade=lum*(k.air and .53 or 1)*curve(t,.14,.48)*(1-curve(t,1.51,2.108))
        q.grade.TintColor=Color3.new(1,1,1):Lerp(k.lime,.127*shade)
        q.grade.Brightness=-shade*(.071+.045*wind)
        q.grade.Contrast=.089*shade
        q.grade.Saturation=-.117*shade
    end
    Crest.floor(q,base,radius,t*motion*1.46,lum*open,(.097*open+.19*early+.158*flash)*lum)
    local light=lum*(1-curve(t,1.736,2.146))*curve(t,.149,.242)
    local cap=top+up*(.42+1.82*endLight)
    Art.line(q.pillar,base,cap,.035+.14*early+.26*endLight,light*(.21+.73*early+.79*endLight))
    local heightOnScreen=(cap-base).Magnitude*math.sqrt(math.max(0,1-cam.ZVector.Y^2))
    Light.flash(q.shaft,(base+cap)*.5-cam.ZVector*.53,4.61+2.28*wind+1.18*flash,
        heightOnScreen*1.08,0,light*(.73+.26*endLight))
    Art.line(q.veil,base,cap,q.shaft and .19 or .58,light*(.18+.34*early+.31*endLight))
    Flight.glow(q.haze,5.33,10.97,0,light*(.48+.39*endLight))
    Light.flash(q.glint,base+up*.15,7.05,4.21,0,lum*(early+.6*flash))
    Light.flash(q.glory,top,4.23+2.43*endLight,3.29+5.97*endLight,0,light*(.53+.43*endLight))
    local imprint=lum*curve(t,1.281,1.564)*(1-curve(t,1.864,2.141))
    Crest.signature(q,base,cam,imprint,.59+.41*curve(t,1.35,1.665),1)
    crown(q,s,base,top,center,cam,lum,motion)
    detonate(q,s,cam,center,lum,motion)
    FX.sound(s,.203,"aceCut",.84,.82,"aceLift")
    FX.sound(s,.463,"aceDeal",.75,.8,"aceFan")
    FX.sound(s,.652,"aceDeal",.5,1.16,"aceSpiral")
    FX.sound(s,1.239,"aceDeal",.73,k.air and 1.45 or .74,"aceLead")
    FX.sound(s,1.36,stings[k.id],k.air and .99 or 1.18,k.air and 1.13 or .81,"aceBreak")
    FX.sound(s,1.367,"wallDouble",k.air and .49 or .78,k.air and .96 or .69,"aceBass")
    FX.beat(s,scene,.22,.28,.146)
    FX.beat(s,scene,1.36,k.air and .62 or .84,.297)
end
return Finale
