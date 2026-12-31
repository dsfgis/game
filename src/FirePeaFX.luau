-- The local court owns every transient, including private guide marks.
return function(C,Audio,Display,point,place)
local glow={CinderSpit=true,RiftGlow=true,CoalSlit=true,SunFleck=true,HotRim=true,LockPeel=true,DeepStrike=true,ShellFlint=true,SearingCoil=true,FadingRay=true,HotSeam=true,CinderWheel=true,MeteorPin=true,StarTine=true,CoilSpark=true,BoreFlash=true,FusionBlaze=true,FusionSpark=true,WhiteEmber=true,HotPool=true,CoronaFragment=true,RailFlash=true,HeatNeedle=true,ImpactSliver=true,CinderRift=true,SunRim=true,SunFlame=true,SolarRay=true,SolarBoundary1=true,SolarBoundary2=true,SolarBoundary3=true,EntryCore=true,Plasma=true,ImpactLens=true,HotCrack=true,BankStar=true,SunThread=true,SunGlint=true,WhiteLance=true,ThreadGleam=true,MoltenHeart=true,SolarCore=true,SunHeart=true,SeedGleam=true,FlowThread=true,PressureHeart=true,SolarFlash=true,Kindle=true}
local function dot(s,key,cf,d,c,a,block) place(s,key,cf,d,c,a,block,glow[key]) end
local FX={}
local V,F,rgb=Vector3.new,CFrame.new,Color3.fromRGB
local sin,cos,pi,abs,min,max=math.sin,math.cos,math.pi,math.abs,math.min,math.max
local cfg=C.firePea
local secondTier,fullTier=cfg.hold[2],cfg.hold[3]
local red,amber,lemon,core=rgb(255,71,12),rgb(255,153,16),rgb(255,221,50),rgb(255,252,191)
local palette={rgb(255,97,20),rgb(255,178,30),rgb(255,236,124)}
local up=V(0,1,0)
local function bead(s,k,p,r,c,a)
    dot(s,k,F(p),V(r,r,r),c,a)
end
local function line(s,k,a,b,w,c,alpha,block,h)
    local d=(b-a).Magnitude
    if d<.002 then return end
    dot(s,k,CFrame.lookAt((a+b)*.5,b),V(w,h or w,d),c,alpha,block)
end
local function ring(s,key,center,r,width,color,alpha,phase,n)
    local arc=2*pi/n
    for j=1,n do
        local a=phase+j*arc
        local p=center+V(cos(a)*r,0,sin(a)*r)
        local tint=color:Lerp(core,.43*(.5+.5*cos(a*5+phase*7)))
        dot(s,key,F(p)*CFrame.Angles(0,-a,0),V(width,width*.78,2*r*math.tan(arc/2)*.97),tint,alpha,true)
    end
end
-- The camera-facing ribbons are cubic curves on each real sweep. The
-- same pool survives bank, impact and the next shot. Never join two legs
-- by a diagonal, even if the snapshot skipped the exact impact frame.
local Flight=require(game:GetService("ReplicatedStorage"):WaitForChild("CitronFlight"))
local dark=rgb(146,34,12)
local white=rgb(255,255,239)
local copper=rgb(255,102,9)
local gold=rgb(255,191,23)
local function sat(x) return min(1,max(0,x)) end
local function smooth(x) x=sat(x) return x*x*(3-2*x) end
-- The red shell stays legible even when the last jet turns white.
local shells={rgb(229,46,9),rgb(255,82,9),rgb(255,119,12),rgb(255,151,28)}
local embers={rgb(255,166,27),rgb(255,211,54),rgb(255,240,108),rgb(255,251,205)}
local function heat(n)
    return min(1,n/3)
end
local values={}
-- Gas has a hot lip, a thin window and a second rolling crest.
-- Keep sparks and the sharp contact marks on their own envelope.
local gas={SunRibbon=true,SunFold=true,HotWake=true,FlamePeel=true,TorchTear=true,
    WickFold=true,WickStream=true,HearthFoil=true,FiringWick=true,EmberCrescent=true,
    CoilPlume=true,FlameHem=true,FlashPetal=true,PyreThroat=true,PyreCurl=true,
    BlastTongue=true,FlameBelly=true,ContactPeel=true,Afterburn=true,TornSkirt=true,
    MoltenSpine=true,SolarMantle=true,JetCrest=true,SplitFlame=true,ColdEdge=true,
    FlareWing=true,WallComb=true,RollingShell=true,KilnWhorl=true}
local function opacity(gain,fire)
    local n=math.floor(32*sat(gain)+.5)
    local i=fire and n+33 or n
    if not values[i] then
        local k=n/32
        local p=NumberSequenceKeypoint.new
        values[i]=NumberSequence.new(fire and {
            p(0,1-.79*k),p(.14,1-k),p(.39,1-.63*k),p(.55,1-.84*k),
            p(.78,1-.42*k),p(1,1)} or {
            p(0,1-.81*k),p(.14,1-k),p(.69,1-.67*k),p(1,1)})
    end
    return values[i]
end
local function mount(pool)
    if pool.sunAnchor then return pool.sunAnchor end
    local part=Instance.new("Part")
    part.Name,part.Size,part.Transparency="SolarOptics",V(.05,.05,.05),1
    part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch,part.CastShadow=true,false,false,false,false
    part.CFrame=F()
    part.Parent=pool.root
    pool.sunAnchor=part
    return part
end
-- The active segment and the major contacts must survive simultaneous
-- rings, two shooters, a close bank and the compact 16-Beam pool. A
-- critical request may reuse a purely decorative slot in the same frame.
local primary={HotWake=true,ArcSeed=true,SealPull=true,WallKiss=true,Afterburn=true,PressureArc=true,EmberSpear=true,SunRibbon=true,BankTrace=true,BankWave=true,
    LastRail=true,PressureRoll=true,JetThrough=true,BlastTongue=true,ReboundCut=true}
local optional={SunFold=true,BraidFire=true,SunHook=true,CoilPlume=true,SpineFlash=true,FlameHem=true,FlameBelly=true,FlameHeartline=true,ThermalAir=true,ColdEdge=true,TorchTear=true,FireSkirt=true,LaunchVein=true,TornSkirt=true,SplitFlame=true,BoreCrescent=true,HotSlip=true,CometEdge=true,LavaCleft=true,WakeShard=true,ShearBow=true,HearthFoil=true,BurstTear=true,CrownWash=true,IntakeVein=true,JetCrest=true,FlamePeel=true,GoldStream=true,
    WickStream=true,EmberCrescent=true,FiringWick=true,WickFold=true,FreedAsh=true,
    DetachedEmber=true,SlipCone=true,GoldWing=true,ShockFin=true,
    CinderFin=true,FlowThread=true,PlumeTear=true,PlumeFlow=true,
    WallEcho=true,ContactPeel=true,Aftershock=true,FlashCurl=true,ExitWake=true,
    RailFlare=true,FlashVein=true,ImpactWake=true,EmberRoll=true}
local function cubic(s,key,a,b,c,d,w,h,c1,c2,gain,light)
    local pool=s.seeds
    if w<.009 or gain<.04 or (b-a).Magnitude<.002 or (d-c).Magnitude<.002 then return end
    local i=(pool.sunN or 0)+1
    local cap=pool.light and 16 or 46
    -- Preserve one travelling spark and one broken glint on the long leg.
    -- Reuse a secondary layer of the crown when the seal fills the pool.
    -- Primary ribbons can still displace these details on a later hit.
    local detail=not pool.light and (key=="WakeShard" or key=="LaunchVein")
    if i>cap and detail then
        if pool[key] then return end
        local j=pool.sunDetail or 1
        while j<=cap do
            local name=pool.sunLines[j].beam.Name
            if name=="HearthFoil" or name=="FreedAsh" then break end
            j=j+1
        end
        pool.sunDetail=j+1
        if j>cap then return end
        i=j
    elseif i>cap then
        if not primary[key] then return end
        local j=pool.sunSpare or cap
        while j>0 and not optional[pool.sunLines[j].beam.Name] do j=j-1 end
        pool.sunSpare=j-1
        if j<=0 then return end
        i=j
    else
        pool.sunN=i
    end
    if detail then pool[key]=true end
    pool.sunLines=pool.sunLines or {}
    local q=pool.sunLines[i]
    if not q then
        local root=mount(pool)
        local p,z=Instance.new("Attachment"),Instance.new("Attachment")
        p.Parent,z.Parent=root,root
        local beam=Instance.new("Beam")
        beam.Attachment0,beam.Attachment1=p,z
        beam.FaceCamera,beam.Segments,beam.LightInfluence=true,9,0
        beam.Parent=root
        q={p=p,z=z,beam=beam}
        pool.sunLines[i]=q
    end
    local ax,bx=(b-a).Unit,(d-c).Unit
    local function tip(p,x)
        local side=abs(x.Y)>.96 and V(1,0,0) or up
        local z=x:Cross(side).Unit
        return CFrame.fromMatrix(p,x,z:Cross(x),z)
    end
    q.p.CFrame,q.z.CFrame=tip(a,ax),tip(d,bx)
    local beam=q.beam
    beam.Name,beam.Enabled=key,true
    beam.Width0,beam.Width1=w,h
    beam.CurveSize0,beam.CurveSize1=(b-a).Magnitude,(d-c).Magnitude
    local fire=gas[key]
    if c1~=q.c1 or c2~=q.c2 or fire~=q.gas then
        local p=ColorSequenceKeypoint and ColorSequenceKeypoint.new
        if fire and p then
            beam.Color=ColorSequence.new({p(0,c1),p(.27,c1:Lerp(lemon,.47)),
                p(.69,c2:Lerp(copper,.39)),p(1,c2:Lerp(dark,.52))})
        else
            beam.Color=ColorSequence.new(c1,c2)
        end
        q.c1,q.c2,q.gas=c1,c2,fire
    end
    beam.LightEmission=light and min(Display.trail,.38) or .042
    beam.Transparency=opacity(gain*(Display.reduce and .68 or 1),fire)
end
local function haze(s,p,size,gain,color)
    local pool=s.seeds
    if pool.light or Display.peak<=0 or gain<.024 then return end
    local i=(pool.sunFogN or 0)+1
    if i>7 then return end
    pool.sunFogN=i
    pool.sunFog=pool.sunFog or {}
    local q=pool.sunFog[i]
    if not q then
        local mark=Instance.new("Attachment")
        mark.Parent=mount(pool)
        q={mark=mark,view=Flight.sprite(mark,"Mist","ThermalBloom",1,color)}
        pool.sunFog[i]=q
    end
    if q.view then
        q.mark.Position=p
        q.view.face.ImageColor3=color
        Flight.glow(q.view,size,size*.91,0,gain*min(1,Display.peak))
    end
end
function FX.finish(pool)
    for j=(pool.sunN or 0)+1,#(pool.sunLines or {}) do pool.sunLines[j].beam.Enabled=false end
    for j=(pool.sunFogN or 0)+1,#(pool.sunFog or {}) do Flight.glow(pool.sunFog[j].view,1,1,0,0) end
    pool.sunN,pool.sunFogN,pool.sunSpare=0,0,nil
    pool.sunDetail,pool.WakeShard,pool.LaunchVein=nil,nil,nil
end
local function flare(s,p,dir,side,r,alpha)
    if alpha>=.97 or r<.016 then return end
    line(s,"SunGlint",p-side*r,p+side*r,.13*r+.018,white,alpha)
    line(s,"SunGlint",p-dir*r*.57,p+dir*r*.57,.14*r+.013,lemon,alpha)
end
-- The same two knots govern the simulation, recoil, trail and flight tone.
-- Only a charged shot has a variable launch window.
local function springPhase(phase,n)
    return smooth((phase-.25)/.10)*(1-smooth((phase-.51)/(.6*cfg.squash[n]/cfg.boost[n]-.42)))
end
local function wallDelay(e)
    local normal=cfg.surge[min(3,max(1,e.banks or 1))]
    local window=e.stage==3 and not e.solar and (e.window or normal) or .048
    window=min(window,max(0,e.legSpan or window))
    return window*.25,normal*.25
end
local function tail(s,q,l,p,dir,side,r,span,beam,n,t,jet)
    if span<.065 then return end
    local lean=sin(t*17.4+q.id*1.33)+.33*cos(t*27.6-q.id)
    local hot=heat(n)
    local edge=red:Lerp(amber,hot*.91)
    local flame=beam and embers[n+1] or amber
    local fire=beam and shells[n+1] or red
    local width=r*(beam and (1.32+.166*sin(21*t+q.id)+.14*hot)*(1-.21*jet) or q.stage==1 and .786 or 1.21)
    local endAt=p-dir*span
    local rear=side*((beam and .29 or .39)*r*lean)+up*(r*(.29+.143*sin(t*16.7)))
    local a=p+up*r*.13
    local b=a-dir*span*.27
    local c=p-dir*span*.72
    local d=endAt+rear
    if beam then
        -- Measure distance on this leg only. Subdivide the wake into a flame,
        -- an intermittent seam, then the world-space stars sampled by starTrail.
        local sweep=dir*span
        local phase=t*(13.7+1.26*n)+q.id*.744
        local twist=(side*cos(phase)+up*sin(phase))*width
        local arc=side*width*(.49+.396*lean)+up*width*(.26+.191*sin(phase))
        local reach=min(.964,.723+.035*cos(phase)+.079*hot+.204*jet)
        local heel=p-sweep*reach+arc*.63+twist*.13
        -- One long, unbroken hot filament. Two shorter, counter-rotating
        -- edges break away progressively. All points are clipped to this leg.
        -- Keep the tongue attached at the nose. Turbulence grows behind it,
        -- and relaxes during the first few frames of the launch.
        local sway=min(1,span/(3.8*r))*(1-.53*jet)
        local eddy=(side*sin(phase*.76)+up*cos(phase*.76))*(.56*width*sway)
        local length=min(.999,.818+.062*hot+.095*jet+.024*cos(phase*1.76))
        local far=p-sweep*length+rear*.51+eddy*.984
        cubic(s,"SunRibbon",a,a-sweep*.225+arc*.71+eddy*.14,far+sweep*.19-arc*.61-eddy,far,
            width*(1.06+.073*hot+.094*cos(phase*1.87)),.019,flame,amber,.926,true)
        cubic(s,"FlamePeel",a-up*r*.14,a-sweep*.206-arc*.66-eddy*.49,heel+sweep*.174+arc*.99,
            heel-sweep*.028+eddy*1.38,(1.59+.23*lean)*width,.024,rgb(255,86,6),rgb(136,22,9),.87)
        cubic(s,"FlowThread",a+up*r*.19,a-sweep*.29+eddy,p-sweep*.63-eddy*.66,
            p-sweep*min(.985,length+.034)+rear*.25+eddy*.84,width*(.189+.111*jet),.009,core,gold,.91,true)
        if n>0 and span>2.14*r then
            local sweepN=n>=2 and 1 or .68
            local phase2=phase*.818
            for h=-1,1,2 do
                local start=a+twist*(.34*h)
                local wave=(side*sin(phase2)+up*cos(phase2))*(width*h)
                local finish=p-sweep*(.648+.122*h+.092*hot+.098*sin(phase2*1.62+h))+eddy*(1.68*h)
                local waist=a-sweep*.228+wave*(1.14+.31*n)+up*width*.14
                local bend=finish+sweep*.208-wave*(.96+.133*n)
                cubic(s,h==1 and "HotWake" or "SunFold",start,waist,bend,finish,
                    width*sweepN*(.24+.122*n+.176*jet+.065*h*cos(phase)),.014,h==1 and gold or amber,
                    h==1 and copper or red,.864,h==1 and n==3)
            end
        end
        -- Long gold seam and two trailing tongues. Travel is parameterised on
        -- this leg so an edge cannot cut across the inside of an acute turn.
        if span>r*1.32 then
            local crest=.5+.5*sin(phase*.811)
            local wind=side*width*(.183+.137*crest)+up*width*.15
            local taper=.809+.129*jet+.049*crest
            local endGlow=p-sweep*taper+wind*.22
            cubic(s,"Afterburn",a-dir*r*.26,b+wind*.54,c-wind*.73,endGlow,
                width*(.26+.097*hot+.134*jet),.018,lemon,amber,.86,true)
            -- Gold breaks travel along the bright seam, separate from the
            -- cooling embers that remain over the grass. Clip to this leg.
            if not Display.reduce and span>3.34*r then
                local count=s.seeds.light and 1 or 2+math.min(2,n)
                for i=1,count do
                    local u=((t*(1.49+.22*n)+i/count+q.id*.152)%1)
                    local age=.18+.695*u
                    local ripple=phase-8.3*age
                    local lift=sin(pi*u)^.69
                    local drift=width*(.27+u*.85)*(.82+.18*cos(phase+age))
                    local offset=side*(drift*cos(ripple))+up*(.12*r+drift*.57*sin(ripple))
                    local center=p-sweep*age+offset
                    local half=min(span*.046,width*(.254+.491*jet+.32*lift))
                    local glow=(.53+.34*jet+.11*hot)*lift
                    line(s,"Plasma",center+dir*half,center-dir*half+offset*.22,
                        width*(.066+.063*lift),i%2==0 and lemon or core,1-glow)
                    if not s.seeds.light and i%2==1 then
                        local w=side*width*(.138+.14*jet)*lift
                        line(s,"SunGlint",center-w,center+w,width*.077,core,1-.85*glow)
                    end
                end
            end
            if not s.seeds.light then
                for j=-1,1,2 do
                    local warp=side*(width*j)+up*width*.126
                    local drift=sin(phase*.87+j*1.91)
                    local peel=a+warp*.46-sweep*.048
                    local z=p-sweep*(.487+.184*j+.093*drift+.127*jet)+warp*(.46+.27*drift)
                    cubic(s,"FireSkirt",peel,peel+warp*(.83+.24*drift)-sweep*.124,
                        z+sweep*.136-warp*(.73+.32*drift),z,
                        width*(.63-.19*j),.022,j==1 and gold or copper,red,.74)
                end
            end
        end
        -- Blobs of hot gas leave the wake at different ages. Stay on the
        -- current segment so a bank never draws a diagonal through the arena.
        if span>r*1.4 and not s.seeds.light and not Display.reduce then
            for j=1,5 do
                local m=(t*(2.89+.269*n)+q.id*.369+j*.381966)%1
                local grow=sin(pi*m)
                local sign=j%2==1 and 1 or -1
                local edge=side*(sign*(.53+.57*m+.216*sin(m*9+j)))+up*(.46+.21*sin(phase+j))
                local c=a-sweep*(.114+.672*m)+edge*width*(.57+.43*grow)
                local plume=(dir*(-span*(.048+.094*grow))+edge*(.21*width*grow))
                local z=(.15+.37*grow)*width*(1-.6*m)
                line(s,"WakeLobe",c,c+plume,z*(1.45-.35*jet),j%2==0 and red or copper,1-.8*grow)
                line(s,"SunFleck",c+up*.03,c+plume*.55,z*.61,amber:Lerp(core,.52*(1-m)),1-.84*grow)
            end
        end
        for j=-1,1,2 do
            local bow=side*j*width+twist*.38
            local tip=p-sweep*(j==1 and .48 or .32)+bow*(.34+.58*sin(phase+j))
            cubic(s,"CinderFin",a+bow*.38,a+bow*1.24-sweep*.063,
                tip+sweep*.16-bow*.72,tip,width*(j==1 and .282 or .428),.012,
                j==1 and gold or flame,copper,.87)
        end
        -- Interlaced plasma threads laid in the tangent frame of THIS leg.
        -- A pair of drifting highlights transfers the twist to the thin preset.
        if span>r*1.2 and not Display.reduce then
            local length=.756+.066*hot+.123*jet
            local phase0=t*(14.6+n*1.72)+q.id*1.618
            local function strand(u,j)
                local a=phase0-8.91*u
                local amp=width*(.52+.45*sin(pi*u))*(1-.8*u^3)
                return p-sweep*(.08+u*(length-.08))+up*r*.11+
                    (side*cos(a)+up*sin(a)*.91)*(amp*j)
            end
            for j=-1,1,2 do
                local last=strand(0,j)
                local m=s.seeds.light and 3 or 6
                for i=1,m do
                    local u=i/m
                    local z=strand(u,j)
                    local pulse=.5+.5*cos(phase0*1.53-6*u+j)
                    local thick=width*(.084+.067*pulse+.036*jet)*(1-.61*u)
                    line(s,"SearingCoil",last,z,thick,j==1 and core or gold,
                        1-(.51+.38*pulse)*(1-.52*u))
                    last=z
                end
            end
        end
        -- Detached white slivers chase the moving crest. A broader, slower
        -- red underlayer is shed behind it, never on the other side of a rail.
        if n>0 and span>r*.71 and not Display.reduce then
            for j=1,s.seeds.light and 1 or 2 do
                local u=(t*(3.8+.42*n)+q.id*.61+j*.53)%1
                local fade=sin(pi*u)^.61
                local v=j==1 and side or -side
                local peel=(v*(.56+.35*cos(phase+u*pi))+up*(.23+.21*sin(phase)))*width
                local cut=a-sweep*(.045+.51*u)+peel
                local tip=cut-sweep*((.111+.068*n+.081*jet)*fade)+v*width*.32
                cubic(s,"LaunchVein",cut,cut-sweep*.061+peel*.33,tip+sweep*.08-peel*.63,tip,
                    (.08+.11*jet)*width,.012,white,gold,(.57+.42*jet)*fade,true)
                if n>=2 then
                    line(s,"WhiteLance",cut,cut-sweep*(.034+.06*jet)*fade,.079*width,lemon,1-.94*fade)
                end
            end
        end
        if span>r*1.26 then
            for j=1,s.seeds.light and 2 or 4 do
                local u=(t*(3.26+.23*n)+q.id*.35+j*.61803)%1
                local phi=j*2.4-u*4.85+t*5.63
                local drift=side*cos(phi)+up*sin(phi)
                local h=sin(pi*u)^.63
                local center=a-sweep*(.196+.446*u)+drift*width*(.48+.76*u)
                local v=dir*min(width*(.452+.68*h),span*.094)
                local w=.034+width*(.25-.17*u)*h
                line(s,"MoltenWake",center+v*.51,center-v*.62+drift*w,w,j==2 and gold or amber,1-.85*h)
                if not s.seeds.light then
                    local tip=center-v*.86+drift*width*.65
                    cubic(s,"WakeShard",center+v*.42,center+drift*width*.61,tip+v*.65,tip,
                        .13*width*h,.011,j%2==0 and core or gold,copper,.93*h,true)
                end
            end
        end
        return
    end
    -- Twist the outer sheet separately from the bright filament. Both
    -- strands stop at the most recent collision on short wall rebounds.
    local stage=q.stage==2 and not q.solar
    local phase=t*(stage and 19.1 or 13.7)+q.id*.836
    local spiral=side*cos(phase)+up*sin(phase)
    local fin=spiral*width*(stage and .85 or .56)
    local plume=rear+fin*.69
    cubic(s,"FlamePeel",a-up*r*.29,b-fin*.8,c+rear*.24,d,width*1.54,.024,red,dark,.86)
    cubic(s,"SunRibbon",a,b+fin*.71,c-plume*.5,d,width*1.14,.018,flame,edge,.982)
    cubic(s,"FlowThread",a+up*.12,b+fin*.39,c-rear*.31,d,width*(.363+.115*hot),.009,core,amber,.91,true)
    if stage and span>.54*r then
        for j=-1,1,2 do
            local turn=fin*j
            local split=p-dir*span*(.866+.1*sin(phase*.64+j))+plume*.67
            cubic(s,"BraidFire",a+turn*.58,b+turn*2.37,c-turn*2.48,split,
                width*.619,.019,j>0 and core or amber,j>0 and amber or red,.98,true)
            -- Keep the two opposed shoulders visible on the low beam budget.
            line(s,"MoltenWake",a+turn*.81,b+turn*.92,r*.145,j>0 and gold or copper,.206)
        end
    end
    local sweep=dir*span
    for j=-1,1,2 do
        local lateral=side*j
        local roll=t*(15+2*j)+1.85*j+q.id
        local f=.536+.264*sin(roll*.87)+.107*sin(roll*1.56)
        local start=p+lateral*.72*r+up*.12*r
        local kink=lateral*r*(1.1+.39*sin(roll))+up*r*(.61+.34*cos(roll))
        local finish=p-sweep*f+side*.31*r*cos(roll)+up*.38*r
        cubic(s,"CinderFin",start,p-sweep*.26+kink*1.28,p-sweep*.52-kink*.323,finish,
            width*.52,.012,j==1 and gold or copper,edge,.86)
    end
end
local function progress(q,l,delta)
    local age=min(l.d/l.speed,max(0,(q.legTime or q.along/l.speed)+delta))
    return C.flareDistance(l,age),age
end
local function trail(s,q,t,delta)
    local index=q.leg
    local l=q.path[index]
    local dist,age=progress(q,l,delta)
    local k,n=q.stage,index-1
    local beam=k==3 and not q.solar
    local r=l.r*s.field.scale
    local p=point(s,l.x+dist*l.dx,l.y+dist*l.dy,2.66)
    local dir,side=V(l.dx,0,l.dy),V(l.dy,0,-l.dx)
    local small=s.seeds.light
    local hot=heat(n)
    local col=beam and gold:Lerp(white,hot) or amber
    local edge=red:Lerp(gold,hot*.9)
    local head=F(p)*CFrame.Angles(0,-math.atan2(l.dy,l.dx),0)
    local remaining=l.d/l.speed-age
    -- Start drawing the compression just before the contact, keeping the
    -- simulation and the moment of release untouched. Halve on short legs.
    local prep=beam and q.path[index+1] and min(.34*l.d/l.speed,.071+.014*n) or .049
    local lead=sat(remaining/max(.0001,prep))
    local squeeze=beam and (1-smooth((lead-.197)/.803)) or 1-smooth(lead)
    if beam and not q.path[index+1] then squeeze=0 end
    -- Preserve physical time and hitboxes. Shape only the flame behind
    -- the contact point, anchoring the squash to the real wall normal.
    local rebound=beam and n>0
    local window=rebound and max(.00001,l.window or cfg.surge[n]) or 1
    local phase=age/window
    local loaded=rebound and 1-smooth((phase-.244)/.117) or 0
    local surge=rebound and springPhase(phase,n) or 0
    local total=beam and (12.46+4.33*n+1.14*n*n+14.35*surge) or (k==2 and 5.49 or q.solar and 2.61 or 1.81)*(q.solar and 1 or 1+n*.21)
    local span=min(total,dist*s.field.scale)
    if beam then
        local envelope=1
        if rebound then
            -- Keep a live tail on short runs to the body. Only a real wall
            -- draws it in again. Release when the outgoing velocity crests.
            envelope=.012+.988*smooth((phase-.238)/.106)
        end
        span=span*envelope*(1-.788*squeeze)
    end
    local flareUp=1-(beam and .57 or .28)*squeeze
    local size=r*2
    local spin=t*15.3+q.id*.668
    local kick=beam and (1-smooth(age/.096)) or 0
    -- Only the visible fire stretches. The leading edge at full extension
    -- stays within one radius of p, except for the thin optical glint.
    if beam then
        local squash=max(squeeze,loaded)
        local stage=loaded>0 and n or min(n+1,3)
        local spread=r*(.948-.154*hot+(.451+.172*stage)*squash-.147*surge)
        local radii=r*(1-(.195+.17*stage)*squash)
        local skid=rebound and (1-smooth((phase-.29)/.29)) or 0
        local skin,molten=shells[index],embers[index]
        local leg=loaded>0 and q.path[index-1] or q.path[index+1]
        if leg and squash>.001 then
            local normal=dir-V(leg.dx,0,leg.dy)
            if normal.Magnitude>.01 then
                head=head+normal.Unit*((loaded>0 and -1 or 1)*r*(.421+.118*stage)*squash)
            end
        end
        local center=head.Position
        local front=center+dir*radii*.982
        local nose=front+up*r*.071+dir*radii*(.119+.26*hot+.25*surge)*(1-squash)
        local len=min(span,r*(4.65+1.21*n+4.52*surge))
        local tip=p-dir*len+up*r*.2
        local shoulder=center-dir*min(.37*radii,span*.24)
        local root=shoulder-dir*min(.94*radii,span*.29)
        local seed=shoulder+up*r*.052
        -- Rounded, low ember below the leading point. The visible point itself
        -- consists of converging tapered surfaces instead of a hemispherical cap.
        local extension=min(span*.762,radii*(.416+.532*n+3.76*surge))
        local face=head*F(.053*radii-extension*.417,.092*r,0)
        -- The core springs ahead first. The red outer skirt peels off
        -- from the flattened wall footprint before it catches the spine.
        local fireTint=skin:Lerp(copper,.33+.28*hot)
        if rebound and skid>.03 and not Display.reduce then
            local prev=q.path[index-1]
            local normal=dir-V(prev.dx,0,prev.dy)
            if normal.Magnitude>.001 then
                local cross=V(normal.Z,0,-normal.X).Unit
                local pad=p-dir*dist*s.field.scale-normal.Unit*r*.74
                for j=-1,1,2 do
                    local flank=cross*(r*j)
                    local tip=pad+flank*(.58+1.04*skid)+up*(.14+.16*skid)*r
                    local bend=tip+normal.Unit*(.36*r*skid)
                    cubic(s,"TornSkirt",center,center+flank*(.82+.21*skid),bend,tip,
                        r*(.13+.26*skid),.016,lemon,dark,.89*skid)
                end
            end
        end
        -- Split the dark lower skin and the hot kernel. Only the skin fans
        -- out on contact. The kernel narrows to a bright, compressed seam.
        local pinch=1-.31*squash
        local pulse=sin(spin*1.39+.81*n)*(1-squash)
        dot(s,"SunGlass",head*F(-.38*radii-extension*.52,-.153*spread,0),
            V(1.47*radii+extension,1.36*spread,1.69*spread),rgb(171,33,7):Lerp(fireTint,.27),.442+.166*hot-.199*squash)
        dot(s,"SolarCore",face,V(1.49*radii+extension,(.89+.04*pulse)*spread*pinch,1.02*spread),
            molten:Lerp(gold,.41),.173+.128*hot)
        dot(s,"WhiteEmber",head*F(.286*radii-extension*.27,.127*spread,0),
            V((.95+.24*hot)*radii+.928*extension,.437*spread*pinch,(.512+.23*squash)*spread),molten:Lerp(white,.136+.59*hot),.137)
        if len>.21*r and squash<.71 then
            -- Continuous teardrop profile. Both shoulders feed the same core
            -- but peel away at different phases along the flight direction.
            local thin=1-smooth(squash/.71)
            local tipAt=nose+dir*(.133+.166*hot+.24*surge)*radii
            local back=seed-dir*len*.73
            local wave=sin(spin+1.19*n)
            local fin=(side*(.391*wave)+up*(.294*cos(spin*.69)))*spread*(1-.52*surge)
            back=back+fin
            line(s,"HotSeam",tipAt,back+fin*.43,(.101+.052*surge)*spread,white,1-.87*thin)
            cubic(s,"SpineFlash",tipAt,center+up*.23*r,back+dir*len*.27,back,
                (.33+.219*hot+.106*surge)*spread,.011,white,gold,.94*thin,true)
            if not small then
                for j=-1,1,2 do
                    local w=side*spread*j+up*r*(.17+.29*sin(spin*1.61+j*.82))
                    local roll=sin(spin*.88+1.97*j)
                    local curl=seed-dir*len*(.629+.143*j+.108*roll)+w*(.767+.29*wave)+fin*.62
                    cubic(s,"TorchTear",nose-dir*radii*.28+w*.303,shoulder+w*(1.78+.32*roll),
                        curl+dir*.28*len-w*.97,curl,spread*(.533+.157*roll),.016,
                        j==1 and gold or amber,red,.934*thin)
                end
            end
        end
        for j=-1,1,2 do
            local flank=side*j*spread
            local edge=shoulder+flank*(.759+.066*j*sin(spin))+up*.096*spread*cos(spin+j)
            local bend=front-dir*radii*.58+flank*.53
            cubic(s,"CometEdge",edge,edge+dir*radii*.29,bend,nose,
                spread*(.585-.147*hot),.014,j==1 and molten or gold,lemon,.94,true)
            -- The lower crescent is dark against a bright court and ring.
            if not small then
                local h=flank*.95-up*spread*.39
                cubic(s,"LavaCleft",nose-dir*.17*radii,bend+h*.38,shoulder+h*1.45,
                    root+h*.47,.108*spread,.011,copper,dark,.83)
            end
        end
        if n>=2 and squash<.72 then
            local back=front-dir*(radii*.43+extension*.48)
            local spanSide=side*spread*(1.07+.28*surge)
            local glint=front+up*.23*spread
            cubic(s,"ShearBow",back-spanSide,glint-spanSide*.46+dir*.27*radii,
                glint+spanSide*.46+dir*.27*radii,back+spanSide,.095*r,.021,lemon,white,.72+.27*surge,true)
            line(s,"MeteorPin",glint,glint-dir*min(span,(1.49+.33*n)*radii),.116*r,white,.039)
        end
        cubic(s,"EmberSpear",root,seed+up*spread*.064,nose-dir*radii*.24,nose,
            spread*(.905-.158*hot),.022*spread,molten,white,.951,true)
        if squash<.78 then
            -- Two open crescents expose the inner flame. Spiral backwards
            -- from the shoulder rather than collecting a hard collar at the lip.
            for j=-1,1,2 do
                local phi=spin*.81+j*1.57
                local flank=(side*cos(phi)+up*sin(phi))*spread
                local curl=(up*cos(phi)-side*sin(phi))*spread
                local start=center+dir*radii*.48+flank*.47
                local behind=root-dir*min(span*.14,r*(.77+.36*sin(phi)))+curl*.77
                cubic(s,"GoldStream",start,center+flank*1.82+curl*.58,
                    behind+flank*1.14-curl*.41,behind,
                    spread*(.38-.05*n),.014,j==1 and core or gold,skin,.87,n>=2)
            end
        end
        if n==3 and not Display.reduce and squash<.38 then
            flare(s,nose,side,up,spread*(.48+.43*surge),.18)
        end
        local ripple=side*spread*(.29+.13*hot)*pulse
        cubic(s,"MoltenSpine",center,center-dir*len*.18+ripple*.58,tip+dir*len*.47-ripple*.81,tip+ripple,
            (1.27-.078*n)*spread,.014,molten,copper,.91)
        line(s,"WhiteLance",p+up*r*.237-dir*len*.39,p+up*r*.29,
            r*(.105+.039*hot),n>=2 and white or core,.21)
        if span>.084 then
            for j=-1,1,2 do
                local phi=spin*.86+j*1.27
                local sideDir=side*j
                local wing=sideDir*(.86+.17*cos(phi))+up*(.24+.37*sin(phi))
                local right=wing*spread
                local base=center+right*.63+dir*radii*.28
                local bend=base+right*(1.37+.33*sin(phi))-dir*len*.23
                local f=(j==1 and .918 or .62)+.079*cos(phi*1.31)
                local endAt=p-dir*(len*f)+right*(.91+.81*sin(phi))+ripple*.64
                local heel=endAt+dir*len*.33+up*.144*r-right*.61
                cubic(s,"SolarMantle",base,bend,heel,endAt,
                    (.67-.04*n+.12*sin(phi))*r,.019,j==1 and molten or amber,j==1 and red or copper,.925)
                if not small and n>=1 then
                    local flight=min(span*.64,r*(2.91+.71*n))
                    local root=center-dir*flight*.16+right*.77
                    local mid=root+right*(n==2 and 1.53 or .92)-dir*flight*.208
                    local end0=p-dir*flight*(j==1 and .86 or .58)+right*(1.81+.36*sin(phi))
                    cubic(s,"GoldWing",root,mid,end0+dir*flight*.18-right*.839,end0,
                        .117*r,.012,core,skin,.826,true)
                    local start=p-dir*flight*.31+right*.66
                    local finish=p-dir*flight*.95+right*(2.04+.64*sin(phi))
                    cubic(s,"ShockFin",start,start+right*1.32-dir*flight*.23,finish+dir*.363+right*.31,
                        finish,.102*r,.014,molten,amber,.41+.26*surge)
                end
                if surge>.025 then
                    -- Two curved, unequal slipstreams peak on release and
                    -- shorten under the spear. Avoid long solid side rods.
                    local tear=1-smooth((phase-.492)/.356)
                    local thrust=min(span*(j==1 and .74 or .55),r*(2.41+2.37*tear))
                    local start=p-dir*thrust*.11+right*1.24
                    local tip=p-dir*thrust+right*(.92+.88*tear)+up*r*.256
                    local edge=start+right*.69-dir*thrust*.19
                    local bend=tip+dir*thrust*.322-right*.516
                    cubic(s,"HotSlip",start,edge,bend,tip,
                        (.081+.204*tear)*r,.011,lemon,copper,(.64+.28*tear)*surge,true)
                    if tear>.04 then
                        local mark=start-dir*thrust*.11+right*.28
                        line(s,"WhiteLance",mark,mark-dir*thrust*.26+right*.16,
                            .042+.063*tear,core,1-.862*surge*tear)
                    end
                end
                if kick>.035 and not small and loaded<.05 then
                    local heel=p-dir*min(span,r*4.34)*.64
                    cubic(s,"SlipCone",base,bend,heel+right*1.55,heel+right*2.19,
                        .138,.014,molten,skin,kick*.76,true)
                end
            end
        end
        if not small then
            local spark=nose-dir*radii*.416+up*r*.367
            flare(s,spark,dir,side,r*(.23+.063*cos(spin)),.18)
            local ground=V(p.X,s.field.y+.056,p.Z)
            if n>0 and span>.5*r then
                local hotLen=math.min(span,(2.9+1.72*surge)*r)
                local smear=ground-dir*hotLen*.38
                dot(s,"HeatGlide",CFrame.lookAt(smear,smear+dir),V(.81*r,.024,hotLen),amber,.844)
            end
        end
        haze(s,center,r*(2.85+.227*hot),(.235+.091*hot)*(1-.78*loaded),amber)
    elseif k==2 and not q.solar then
        dot(s,"KilnSeed",head*F(-.14*r,0,0),V(2.28*r*flareUp,size*.76,size*.82),rgb(177,34,5),.292)
        dot(s,"KilnHeart",head*F(.18*r,.24*r,0),V(1.63*r*flareUp,1.17*r,1.23*r),amber,.062)
        for j=1,small and 2 or 4 do
            local a=spin*1.26+j*(small and pi or pi*.5)
            local bend=(side*cos(a)+up*sin(a))*r
            local arc=(up*cos(a)-side*sin(a))*r
            cubic(s,"RollingShell",p+dir*r*.68,p+dir*r*.79+bend*1.91,p+bend*1.89+arc,
                p-dir*min(span,r*(2.58+.73*sin(a)))+arc*(.66+.22*cos(a)),r*(.641+.161*sin(a)),.026,
                j%2==1 and lemon or amber,red,.976)
        end
        for j=-1,1,2 do
            local a=spin*1.27+j*pi*.5
            local w=side*cos(a)+up*sin(a)
            local h=up*cos(a)-side*sin(a)
            local c=p+w*r*.96
            local flame=p-dir*min(span,r*1.61)-w*r*.63
            cubic(s,"KilnWhorl",c,c+h*r*1.69,flame+h*r*.86,flame,.244*r,.021,core,copper,.88,true)
            bead(s,"SolarCore",c,.285*r,lemon,.172)
        end
        for j=0,2 do
            local a=spin*1.17+2*pi/3*j
            local lens=p+(side*cos(a)+up*sin(a))*r*.884
            line(s,"LavaCleft",lens+dir*.383*r,lens-dir*min(.96*r,span),r*.128,core,.148)
        end
        haze(s,p,4.22*r,.34,amber)
    else
        local round=q.solar and 1 or 1.029
        dot(s,"SolarShell",head*F(-r*.18,0,0),V(size*flareUp,size*round,size*round),q.solar and edge or red,.133)
        if not q.solar then
            dot(s,"SeedSkin",head*F(-.036*r,.124*r,0),V(1.88*r,1.65*r,1.75*r),rgb(255,117,11),.193)
            bead(s,"SunFleck",p+up*r*.89+side*r*.28+dir*.32*r,.48*r,core,.02)
        end
        dot(s,"SolarCore",head*F(.07*r,.18*r,0),V(size*.88,1.58*r,1.66*r),col,.054)
        bead(s,"FireSeed",p+up*r*.59+dir*r*.055,r*(q.solar and 1.198 or .84),q.solar and gold or rgb(255,126,9),.127)
        local orbit=small and 2 or 3
        for j=1,orbit do
            local a=spin+j*2*pi/orbit
            local h=side*cos(a)+up*sin(a)
            local w=side*sin(a)-up*cos(a)
            local ember=p+h*r*.86
            local z=p-dir*min(span,r*(1.48+.37*sin(3*spin+j)))+w*.35*r
            cubic(s,"SeedPlume",ember,ember+h*r*.49+w*.38*r,z+h*r*.53,z,
                (q.solar and .41 or .442)*r,.017,lemon,red,.937,true)
        end
        if q.solar then
            flare(s,p+up*r*.89,side,dir,r*.548,.173)
            haze(s,p,3.83*r,.38,gold)
        end
        bead(s,"SeedGleam",p+up*r*1.19+dir*r*.225+side*r*.145,.36*r,core)
    end
    if q.graze and not q.solar then
        -- Energy taken from the ring remains attached to this projectile.
        local spanSide=side*(1.19*r)
        local glow=p+dir*r*.74+up*(r*.21)
        local hold=p-dir*min(span*.6,r*1.63)
        for j=-1,1,2 do
            local wing=spanSide*j
            local back=hold+wing*(.72+.19*sin(spin+j))+up*(r*.09)
            line(s,"SunGlint",glow+wing*.26,back,.161*r,white,.13)
            cubic(s,"SealPull",glow,glow+wing*1.55,back-dir*r*.32,back,
                .311*r,.018,white,gold,.95,true)
        end
    elseif not beam and not q.solar then
        local h=(up*cos(spin)+side*sin(spin))*r
        local tailEnd=p-dir*min(span,2.56*r)-h*.26
        cubic(s,"ArcSeed",p+dir*r*.85,p+dir*r*.39+h*1.76,tailEnd+h,tailEnd,
            .36*r,.018,core,copper,.9,true)
        line(s,"SunGlint",p+up*.77*r+dir*.46*r,p+up*.91*r-dir*.52*r,.16*r,lemon,.212)
    end
    dot(s,"FireSilhouette",F(p-up*2.58),V((beam and 1.48 or 2)*r,.036,(beam and 1.29 or 1.65)*r),rgb(101,55,23),beam and .791 or .68)
    if span>.08 then
        tail(s,q,l,p,dir,side,r,span,beam,n,t,surge)
        -- A physical inner streak stays readable even when beams are culled.
        line(s,"SunThread",p+up*r*.22,p-dir*span*(beam and .36 or .79)+up*r*.16,
            r*(beam and .152 or .246),beam and core or lemon,.23)
    end
    if squeeze>.05 and not small then
        local front=p+dir*r*1.15
        local spread=side*r*(1.34+.44*squeeze)
        cubic(s,"ShockBow",front-spread-dir*r*.64,front-spread*.5+dir*r*.39,
            front+spread*.5+dir*r*.39,front+spread-dir*r*.64,.099,.05,lemon,core,.78*squeeze,true)
    end
    -- Use the shot clock for particle birth. Once shed, embers lag in
    -- world space, even while the main ribbon advances at another speed.
    local count=small and 4 or beam and 5+n or 5+k
    local lifetime=beam and .216 or k==2 and .163 or .112
    local interval=lifetime/count
    local cycle=t/interval+q.id*.381
    local birth=math.floor(cycle)
    for j=0,count-1 do
        local u=(cycle-birth+j)/count
        local life=u*lifetime
        local seed=(birth-j)*13.681+q.id
        local lag=(dist-C.flareDistance(l,age-life))*s.field.scale
        if life<=age and lag>.05 then
            local drift=side*(sin(seed)*r)*(.66+1.57*u)
            local z=up*r*(.145+u*1.31+.53*cos(seed*3))
            local pos=p-dir*lag+drift+z
            local width=r*(.046+.134*(1-u)^2)
            line(s,"GoldShaving",pos,pos-dir*(.043+.36*(1-u))+up*.1,width,
                beam and gold:Lerp(dark,smooth(u)) or (birth-j)%3==0 and lemon or amber,.075+.866*u*u)
            if beam and not small and (birth-j)%11==0 then
                flare(s,pos,dir,side,r*(.183+.17*sin(7*u+seed)^2)*(1-u*.58),.067+.78*u)
            end
            if beam and n>0 and (birth-j)%9==0 and not Display.reduce then
                -- Sample the old path instead of following the current head.
                local star=p-dir*lag+drift*.32+z*.57
                local pulse=sin(pi*smooth((u-.049)/.95))^.62
                local arm=r*(.19+.045*n+.093*sin(seed*1.64))*pulse
                local tint=gold:Lerp(core,.64+.35*sin(seed+9*u))
                if arm>.029 then
                    line(s,"StarTine",star-dir*arm,star+dir*arm,.08*r,tint,.14+.6*u)
                    line(s,"StarTine",star-side*arm*.74,star+side*arm*.74,.076*r,core,.17+.61*u)
                    if not small then bead(s,"CoilSpark",star,.47*arm,core,.072+.5*u) end
                end
            end
        end
    end
    if beam and not small then
        -- Fraying wisps follow successively older segments of the wake.
        for j=1,2 do
            local u=(t*6.37+j*.25+q.id*.373)%1
            local f=(t*6.37+j*.25+q.id*.373-u)*4.37
            local lag=(dist-C.flareDistance(l,age-u*.219))*s.field.scale
            if lag>r*.73 and u*.219<age then
                local start=p-dir*lag+up*r*(.42+u)+side*r*(1.18+u*.83)*sin(f)
                local d=dir*min(lag*.75,r*(2.19-1.24*u))
                cubic(s,"DetachedEmber",start+d,start+d*.55+side*r*.4*cos(f),
                  start+up*r*.37,start,r*.142,.012,j%2==1 and lemon or amber,copper,.915*(1-u))
            end
        end
    end
end
local function sight(s,b,t,idx)
    local u=s.actors[idx]
    local yaw=s.override or b.aim
    local level=C.flareLevel(t-b.fireSince)
    local path=C.flarePath(b.x,b.y,yaw,level)
    local clock=0
    local count=cfg.preview[level]+1
    local h=.17
    for i=1,count do
        local l=path[i]
        local a=point(s,l.x,l.y,h)
        local dir=V(l.dx,0,l.dy)
        local tail=a+dir*(l.d*s.field.scale)
        local last=i==4
        local c=({lemon,amber,rgb(255,128,38),rgb(255,191,116)})[i]
        line(s,"FireSight",a,tail,2*l.r*s.field.scale,c,last and .963 or .868,true,.018)
        if i==1 then line(s,"FireGuide",a,tail,.088,core,.045,true,.044)
        else
            local d=l.d*s.field.scale
            local step=last and (s.seeds.light and 2.75 or 1.74) or s.seeds.light and 2.25 or i==2 and 1.32 or 1.07
            for j=0,d,step do
                line(s,"FirePrediction",a+dir*j,a+dir*min(d,j+(last and .46 or .59)*step),last and .068 or .081,c,last and (.29+.54*j/max(.01,d)) or .06,true,.055)
            end
        end
        local nextTime=.15-clock%.15
        for at=nextTime,l.d/l.speed,.15 do
            bead(s,"TimeTick",a+dir*(C.flareDistance(l,at)*s.field.scale),.169,core,last and .55 or .08)
        end
        clock=clock+l.d/l.speed
        if i<count then
            dot(s,"BankPoint",F(tail)*CFrame.Angles(0,pi/4,0),V(.489,.082,.489),c,.02,true)
            bead(s,"BankGlint",tail+up*.078,.22,core)
        end
    end
    local forward=V(cos(yaw),0,sin(yaw))
    local side=V(-forward.Z,0,forward.X)
    local root=point(s,b.x,b.y,h)-forward*1.4
    local endAt=root-forward*cfg.shove[level]*(b.sunRings and cfg.slow or 1)*s.field.scale
    line(s,"RecoilAim",root,endAt,.115,amber,.02,true)
    for i=-1,1,2 do line(s,"RecoilTip",endAt,endAt+forward*.334+side*(i*.26),.12,core,0,true) end
end
-- Flame wisps use the animated head frame. They stay behind the eyes even
-- as the player turns and fade before hitting the tip of the crest.
local function plume(s,u,t,f)
    local head=u.solarHead
    local growth=u.firePlume or .87
    if not head then return end
    local rate=Display.reduce and .42 or 1
    local base=head:PointToWorldSpace(V(-1.01,.48,0))
    local function localPoint(x,y,z) return head:PointToWorldSpace(V(x,y*growth,z)) end
    -- Keep the guide-following streaks thin. Their tips become detached coals.
    if u.solarWicks then
        for j=1,s.seeds.light and 2 or 4 do
            local w=u.solarWicks[j]
            local q=w.life
            local gain=sin(pi*q)^.75
            local hot=j%2==1 and core or gold
            if not s.seeds.light then
                -- A rounded, travelling knot of hotter gas. It rolls outwards
                -- across each crest, burning through the cooler gaps in the mesh.
                local breadth=(j==1 and .51 or .37)*(.824+.43*f)*gain
                local lap=smooth((q-.31)/.49)
                local sweep=head.ZVector*((.228+.211*q)*sin(j*2.13+q*5.1))
                    +up*((.09+.128*f)*sin(j+q*7.41)*gain)
                local middle=(w[2]+w[3])*.5
                local shade=hot:Lerp(copper,.83*lap)
                cubic(s,"WickStream",w[1],w[2]+sweep,w[3]-sweep,w[4],
                    breadth*.62+.014,.008,shade,red,.931*gain,true)
                if (s.seeds.sunN or 0)<34 then
                    cubic(s,"WickFold",w[1]-up*.067,w[2]-sweep,middle+sweep,w[4],
                        breadth+.036,.011,gold,copper,.644*gain)
                    if j<=2 then
                        local edge=(w[4]-w[3])*(.32+.27*q)+up*.086-sweep*.4
                        cubic(s,"HearthFoil",middle,middle+sweep,w[3]+edge,w[4]+edge,
                            breadth*.51,.009,shade,copper,.83*gain,true)
                    end
                end
            end
            if w.free and w.fade<1 and not Display.reduce then
                local life=w.fade
                local size=(.061+.042*f)*sin(pi*life)
                local vel=w.speed*(.025+.044*(1-life))
                local shade=hot:Lerp(copper,life)
                if not s.seeds.light and life<.79 and (s.seeds.sunN or 0)<30 then
                    local z=head.ZVector*(.097*sin(j+life*13))*sin(pi*life)
                    local size=.094*(1+f)*sin(pi*life/.79)
                    cubic(s,"HearthFoil",w.free-vel*1.91,w.free-vel*1.22+z,
                        w.free+z*.26,w.free+vel*.27,size,.011,gold,red,.65*(1-life))
                end
                line(s,"Kindle",w.free-vel,w.free+vel*.13,size+.022,shade,1-.92*sin(pi*life)^.52)
                if not s.seeds.light and (s.seeds.sunN or 0)<35 then
                    local curl=V(.062*cos(j),.053,.035*sin(j))*sin(life*pi)
                    cubic(s,"FreedAsh",w.free-vel*1.48,w.free-vel+curl,w.free-curl,w.free,
                        .088+.076*f,.011,copper,red,.632*(1-life))
                end
            end
        end
    else
        -- Rigs may take a few frames to arrive on low memory devices.
        local step=(t*rate*1.7)%1
        local p=localPoint(-1.39-step,.68+step,0)
        line(s,"SunFlame",p,p+up*.163,.061,amber,1-.71*sin(pi*step))
    end
    -- Incandescent roots stay visible during flight. Extra filaments
    -- yield their slots to contacts later in the frame.
    if not s.seeds.light then
        local pulse=.5+.5*sin(t*rate*13+f*4)
        haze(s,base,2.34+.44*f+.17*pulse,.176+.074*f+.057*pulse,amber)
        -- The roots pick up a shifting reflection. Feed sparks into the
        -- crown during charging without adding more beam attachments.
        if f>.46 and not Display.reduce then
            for i=1,4 do
                local h=(t*(1.84+.22*i)+.237*i)%1
                local turn=1-h
                local a=i*2.4+h*1.36
                local function spark(k)
                    return localPoint(-.95-.71*k+.18*k*sin(a),.41+k*(.46+.67*sin(a)),k*1.03*cos(a))
                end
                line(s,"CoilSpark",spark(turn),spark(turn+.12),.041+.033*f,
                    i%2==1 and gold or core,1-(f-.46)*1.47*sin(pi*h))
            end
        end
    end
    for j=-1,1,2 do
        local lap=(t*2.4*rate+.25*j)%1
        local rise=sin(pi*lap)
        local a=localPoint(-.63-.165*lap,.143+.095*j,j*.69)
        local b=localPoint(-1.049-.47*lap,.343+.071*j+.32*lap,j*.788)
        local c=localPoint(-1.23-.378*lap,.419+.268*lap,j*.401)
        local h=localPoint(-1.28-.322*lap,.475+.598*lap,j*.37)
        line(s,"CrownHeat",a,b,.046+.083*rise,gold,.57+.37*(1-rise))
        if not s.seeds.light and (s.seeds.sunN or 0)<36 then
            cubic(s,"CrownWash",a,b,c,h,.247+.263*rise,.011,core,copper,.87*rise,true)
        end
    end
    if s.seeds.light or (s.seeds.sunN or 0)>38 then return end
    for j=-1,1,2 do
        local phase=t*(5.27+.563*j)*rate+j*1.86+.64*sin(t*6.4+j)
        local trail=.23*sin(phase)
        local a=localPoint(-.81,.01,j*.41)
        local b=localPoint(-1.64,.31,j*(.76+trail))
        local c=localPoint(-1.25+trail,1.13,j*(.63+.22*sin(phase*2)))
        local z=localPoint(-1.92-.44*cos(phase),1.42+.29*cos(phase),j*.32)
        cubic(s,"PlumeFlow",a,b,c,z,.188+.11*f,.013,amber,red,.41+.203*sin(phase))
        local h=(t*rate*(1.73+.14*j)+j*.23)%1
        local d=localPoint(-1.14-.73*h+.12*cos(phase),.24+1.44*h,j*(.391+.213*sin(phase)))
        local m=head:VectorToWorldSpace(V(-.37,.63*growth,trail))
        local fold=head.ZVector*(.18*j)+head.XVector*(.23*sin(phase+.51))
        cubic(s,"PlumeTear",d,d+m*.63-fold,d+m*.59+fold,d+m,
            .112+.094*f,.011,core,copper,.84*sin(pi*h),true)
        if f>.45 then
            -- Heat gathers under each eye, flowing back into the muzzle.
            local start=localPoint(-.87,.152,j*.54)
            local endAt=localPoint(.916,-.198/growth,j*.639)
            cubic(s,"IntakeVein",start,localPoint(-.59,-.28/growth,j*1.21),
                localPoint(.61,-.39/growth,j*1.11),endAt,.071,.015,amber,lemon,
                smooth((f-.45)/.55)*(.294+.24*cos(phase)),true)
        end
    end
    if not Display.reduce and f>.54 then
        local v=smooth((f-.54)/.46)
        local edge=localPoint(-.61,.635,.02)
        haze(s,edge,2.24+.49*v,.27*v,lemon)
    end
    haze(s,base,2.24+1.236*f,.187+.181*f,amber)
end
-- The thin circles and the bright outer rim sit on the three actual sweep radii.
-- A separate six-ray corona breathes outside the last rim. It never enters collision tests.
local function coronaAngle(t)
    return -pi/2+(Display.reduce and .21 or 1)*(t*.248+.083*sin(t*2.18))
end
local function seal(s,b,u,t,now)
    local small=s.seeds.light
    local layers=min(3,b.sunRings)
    local remain=b.fadeEnd and b.fadeEnd-t or 1
    if layers<1 or remain<=0 or not u.now then return nil end
    local center=V(u.now.X,s.field.y+.134,u.now.Z)
    local fade=.86*(1-smooth(remain/.395))
    local dim=fade
    local motion=Display.reduce and .21 or 1
    local born=u.sunSealAt and sat((now-u.sunSealAt)/.26) or 1
    local age=u.sunCollapse and now-u.sunCollapse or 1
    local hit=sat(age/.285)
    -- Quiet the decoration on impact. Keep the playable radius readable.
    local echo=u.solarBankAt and sat((now-u.solarBankAt)/.184) or 1
    local fold=u.solarBank or 0
    local pulseBank=motion*sin(pi*echo)^2*(1-smooth((echo-.35)/.65))
    local eclipse=(1-smooth((age-.107)/.16))*(Display.reduce and .16 or .76)
    eclipse=max(eclipse,.105*fold*pulseBank)
    dim=dim+(1-dim)*eclipse
    local pulse=motion*(sin(pi*born)^2+.86*sin(pi*hit)^2)
    local burn=motion*(1-smooth(hit))
    local theta=coronaAngle(t)+.17*pulseBank
    local r=cfg.rings[layers]*s.field.scale
    local dual=s.seeds.sunPair
    local rich=not small and not dual
    local n=small and 18 or dual and 24 or 36
    local function tint(x) return sat(x+(1-x)*dim) end
    -- Each boundary stays at its true radius. Only the exterior gas moves.
    for j=layers,1,-1 do
        local outer=j==layers
        local rad=cfg.rings[j]*s.field.scale
        local w=outer and .092+.018*layers+.056*pulse or .028
        local color=outer and palette[j]:Lerp(core,.12+.076*j+.32*burn) or copper
        local rest=outer and (.29-.055*layers)*(1-pulse*.62) or .781
        ring(s,"SolarBoundary"..j,center,rad,w,color,tint(rest),theta*.53,outer and n or max(12,n-16))
    end
    if rich then
        ring(s,"SunSmelt",center-up*.043,r,.27+.17*pulse,dark,tint(.535),theta*.53,n)
        haze(s,center,r*2.38,.125+.072*layers,red)
    end
    local wick=u.sunTouch
    local travel=wick and (now-wick.at)/.233 or 2
    if travel>=0 and travel<1 then
        -- Two ignitions race in opposite directions from the real entry side.
        for j=-1,1,2 do
            local a=wick.angle+j*pi*(1-(1-travel)^2)
            local v=V(cos(a),0,sin(a))
            local z=V(-v.Z,0,v.X)*j
            local p=center+v*r+up*.16
            local power=(1-travel)^.61
            line(s,"Kindle",p,p-z*r*.22,.04+.214*power,core,tint(.08+.79*travel))
            if not small then
                local q=p-z*(.81*r)-v*(.394*r)
                cubic(s,"FlashRim",p,p-z*(r*.34),q+(z*.203+v*.292)*r,q,
                    .364*power,.021,white,amber,power,true)
            end
            local root=center+V(cos(wick.angle),0,sin(wick.angle))*r
            local contact=wick.p or root
            local v0=root+up*.081+z*r*(.35+.24*travel)
            local focus=contact+up*(.02+.17*travel)
            cubic(s,"SealPull",v0,v0+up*1.31,focus+z*.59,focus,
                .362*power,.041,amber,core,.965*power,true)
        end
    end
    -- The roots stay on the hit circle even while the flames stream downwind.
    local velocity=V(b.vx or 0,0,b.vy or 0)
    local wind=velocity*(-motion*.404/max(velocity.Magnitude,28))
    -- Six directions drive both the flame roots and the inward jets, including the finisher.
    for h=0,5 do
        local angle=theta+h*pi/3+.037*motion*sin(t*3.47+2.71*h)
        local dir=V(cos(angle),0,sin(angle))
        local tangent=V(-dir.Z,0,dir.X)
        local phi=h*2.4+t*motion*(7.3+h*.39)
        local wave=sin(phi)+.42*sin(2.1*phi)
        local root=center+dir*r
        local echoPeak=smooth(1-abs(echo*3.2-(h%3)*.46-.56)*1.71)*motion
        local breath=sin(2.17*h+1.41*phi+.57*cos(.57*phi))
        local l=r*(.067+.079*layers+.034*wave+.125*pulse+.046*motion*breath)*(1-.58*burn)*(1+echoPeak*(.127+.067*fold)-pulseBank*(fold==3 and .54 or .13))
        local drift=tangent*(l*(.29*sin(phi*.8)+.145*motion+.053))+wind*(.69+.21*breath)
        local tip=root+dir*l+drift+up*(.10+.078*layers+.061*wave)
        if age>=0 and age<.147 then
            -- Each opposite pair enters together. The six roots stay on
            -- the real outer rim even as the inner light spirals up.
            local phase=sat((age-.008*(h%3))/.127)
            local pull=smooth(phase*1.58)
            local endAt=center+up*(1.39+.26*pull)
            local turn=tangent*r*(.429+.146*sin(phi))
            local from=root:Lerp(endAt,.91*pull)+turn*(.49*sin(pi*pull))
            local mid=from:Lerp(endAt,.42)+turn*((1-pull)*.76)+up*(.39*(1-pull))
            local power=(1-smooth((phase-.37)/.63))*(.69+.31*sin(pi*phase))
            if not small and not Display.reduce and age<.084 then
                local glow=1-smooth(phase*1.56)
                flare(s,root,dir,tangent,.69*glow,1-.91*glow)
            end
            local tail=from:Lerp(mid,.64)
            line(s,"FirePierce",from,tail,.045+.076*power,amber,tint(1-.84*power))
            if not small or not dual then
                cubic(s,"RingCollapse",from,from+turn*.57*(1-pull)+up*.124,mid,endAt,
                    .194*power+.019,.012,gold,core,.845*power,true)
            end
        end
        for j=-1,1,2 do
            local side=tangent*j
            local foot=root+side*(.277*r)-dir*(.038*r)
            local knee=tip-dir*(l*(.42+.11*sin(phi+j)))-drift*.68+side*(r*.078)+up*.06
            -- Transparent coal beneath the swept flare, never a hard triangle edge.
            line(s,"SolarRay",foot,knee,.09+.061*layers,red,tint(.548+.05*wave))
            if rich then
                line(s,"SunFlame",foot:Lerp(root,.32),knee,.116+.025*wave,amber,tint(.245))
                local flow=(t*(.86+.14*j)*motion+h*.73+j*.49)%1
                local p=foot:Lerp(tip,flow)+up*(.26*sin(flow*pi))+side*(.09*sin(phi))
                line(s,"SealCinder",p,p+dir*.162+up*.142,.073,lemon,tint(.91-.81*sin(pi*flow)))
            end
        end
        local outerTone=layers==1 and red or layers==2 and amber or lemon
        line(s,"SunFlame",root,tip,.12+.046*layers,outerTone,tint(.28))
        line(s,"SunRim",root+up*.097,root:Lerp(tip,.71),.098,layers==3 and core or gold,tint(.171))
        if layers>=2 and h%2==0 then
            -- Three counter-rotating incandescences, no change to playable radii.
            local ang=2*pi*h/6-theta*1.59+.11*motion*sin(t*2.73+h)
            local v=V(cos(ang),0,sin(ang))
            local tang=V(-v.Z,0,v.X)
            local source=center+v*r+up*.13
            local arc=center+(v*.598+tang*.801)*r+up*.075
            cubic(s,"SunHook",source,source+tang*(.374*r)+up*.131,
                arc+(v*.801-tang*.598)*(.312*r),arc,.136+.042*layers,.02,core,copper,.74*(1-dim))
            line(s,"SunGlint",source,source+tang*.42,.092,lemon,tint(.19))
        end
        if rich then
            -- In flight, every outer flare separates and burns out at its own phase.
            local curl=tangent*((.241+.027*breath)*r)+wind*.33
            local foot=center+(dir*.91-tangent*.408)*r
            cubic(s,"EmberCrescent",foot,foot+curl*1.39+up*(.27+.15*breath),tip-curl*.688+up*(.36+.095*wave),tip,
                .244+.117*layers+.061*breath,.012,outerTone,red,.90*(1-dim))
            if layers>=2 and not s.seeds.sunBusy then
                local v=tip+dir*.14+up*.148
                cubic(s,"FiringWick",root+up*.091,root+curl*.51+up*.21,v+curl*.34,v,
                    .223+.04*wave,.014,core,amber,.883*(1-dim),true)
            end
            for j=0,1+layers do
                local seed=h*7+j
                local f=(t*(.887+.117*(seed%5))*motion+seed*.618)%1
                local a=angle+(j+.17)*pi/(3*(4+layers))+.084*f
                local v=V(cos(a),0,sin(a))
                local hot=sin(pi*f)
                local roll=sin(1.73*phi+j)
                local p=center+v*r*(1+.17*f+.046*roll)+up*(.057+(.51+.21*roll)*f*f)+wind*f
                local slip=tangent*(.23*roll*hot)+wind*(.26*f)
                local jet=j%3==0
                local nose=p+slip+v*(.086+hot*(jet and .26 or .139))+up*(hot*(jet and .33 or .133))
                local tone=(jet and core or amber):Lerp(red,smooth(f*.95))
                line(s,"SunFlame",p,nose,.031+(jet and .097 or .042)*hot,tone,tint(1-.91*hot))
            end
            if layers==3 then
                local a=angle+((t*.76*motion+h*.61)%1)*pi/3
                local v=V(cos(a),0,sin(a))
                local p=center+v*r+up*.122
                local z=V(-v.Z,0,v.X)
                line(s,"SunGlint",p,p+z*.47,.104,white,tint(.16+.13*sin(phi)))
                flare(s,p,v,z,.19+.067*wave,tint(.38))
            end
        end
    end
    return center
end
-- Fixed samples along the actual polyline. Keep one record per owner and
-- only the legs already traversed. An impact stops writing, never extrapolates.
local function starTrail(s,shot,now)
    local sparse=s.seeds.light or Display.reduce
    local life=sparse and .30 or .48
    local elapsed=now-shot.at
    if elapsed>=life or elapsed<0 then return false end
    local cursor=elapsed
    for leg=shot.leg,1,-1 do
        local l=shot.path[leg]
        local dist=leg==shot.leg and shot.dist or l.d
        local duration=leg==shot.leg and (shot.age or dist/l.speed) or l.d/l.speed
                -- Grounded afterlight has its own lifetime. Adjacent spans terminate
        -- exactly at the rail, independent of where the next leg is heading.
        local fadeTime=({.12,.16,.21,.28})[min(4,leg)]
        if not Display.reduce and cursor<fadeTime and dist>.02 then
            local m=sparse and 1 or 3
            local endAge=min(fadeTime,cursor+duration)
            local function position(since)
                local d=min(dist,C.flareDistance(l,max(0,duration+cursor-since)))
                return point(s,l.x+d*l.dx,l.y+d*l.dy,2.661)
            end
            local prev=position(cursor)
            for h=1,m do
                local since=cursor+(endAge-cursor)*h/m
                local pos=position(since)
                local fade=1-smooth((since-(endAge-cursor)*.63/m)/fadeTime)
                line(s,"FadingRay",prev,pos,(.063+.019*leg)*(.43+.57*fade),
                    leg==4 and core or gold,1-.65*fade)
                prev=pos
            end
        end
        local pitch=sparse and .081 or (.052-.0025*leg)
        local endIndex=math.floor(duration/pitch+.56)
        for i=endIndex,1,-1 do
            -- A rounded sample count can put the last fleck ahead of a short
            -- or already finished leg. Never advance a spark beyond contact.
            local born=min(duration,(i+.286*sin(i*9.7+leg*3.3+shot.id)-.27)*pitch)
            local z=C.flareDistance(l,born)
            local u=(cursor+duration-born)/life
            if u>=1 then break end
            if u>=0 then
                local hash=i*3.714+leg*8.32+shot.id
                local drift=.205*sin(hash)+u*.31*sin(hash*3)
                local at=point(s,l.x+l.dx*z-l.dy*drift,l.y+l.dy*z+l.dx*drift,2.73+.29*u+.158*sin(hash)*u)
                    local star=sin(hash*1.37)>.843 and not sparse
                    local pulse=.61+.34*sin(hash+u*10)
                    local size=(star and .23+.09*leg or .105+.097*pulse)*(1-.55*u)
                    local tint=gold:Lerp(leg>=3 and core or copper,.48+.29*pulse)
                    local alpha=.074+.912*smooth((u-.17-.071*sin(hash))/.68)
                    local axis=V(l.dx,0,l.dy)
                    local drift=V(0,.17*sin(hash+5*u),0)
                    local wisp=axis*min(z*s.field.scale,(.81+.389*leg)*size*3.24*(1-u))
                    bead(s,"Plasma",at,size*.86,tint,alpha)
                    if not sparse and i%2==1 then
                        line(s,"GoldShaving",at,at-wisp+drift,size*.58,tint,alpha)
                    end
                    if star then
                        line(s,"SunGlint",at-up*size*.51,at+up*size*.64,.081*size+.025,core,alpha)
                    end
            end
        end
        cursor=cursor+duration
        if cursor>=life then break end
    end
    return true
end
-- Follow the interpolated path, including partial frames just before the wall.
-- A ramp survives across legs, even for a near-zero first leg on a corner.
local function flightAir(s,q,t,delta,now)
    if not Audio.flight or not s.seat or s.seat~=q.owner or q.solar or not q.id then return end
    local l=q.path[q.leg]
    local n,k=q.leg-1,q.stage
    local _,age=progress(q,l,delta)
    local near=1-smooth((l.d/l.speed-age)/.071)
    local rush=n>0 and smooth(age/.038)*(1-smooth((age-.068)/.144)) or 0
    local start=smooth((t-(q.born or 0))/.081)
    local final=k==3 and n==3
    local press=0
    if k==3 and n>0 then
        local phase=age/max(.00001,l.window or cfg.surge[n])
        press=1-smooth((phase-.204)/.16)
        rush=springPhase(phase,n)
    end
    -- The incoming whistle folds away before the wall. The return shares
    -- the velocity crest, then releases to cruise even on the third leg.
    -- Keep the moving flame audible on long legs, including the first one.
    -- Leave space at the wall and rebuild the air only as the shot springs out.
    local cruise=.05+.043*k+.011*n
    local air=(cruise+(.105+.035*n)*rush)*(1-.9*near)*start*(1-.97*press)
    if s.solarDirectUntil and now<s.solarDirectUntil then air=air*.27 end
    local tone=.63+.081*k+.071*n+(.26+.104*n)*rush-.197*press-.164*near+.019*sin(age*16)
    if final then tone=1.052-.261*press+.668*rush-.177*near end
    Audio.flight(s,q.id,s.airTick,air,tone)
end
-- The shoulder plume and the victory fire share a yellow belly, a broken
-- orange rim and a pale, moving tongue. Keep the four control points in
-- world space so the fronts keep their depth as the camera swings around.
local function flameFan(s,base,along,across,t,height,width,weight,engulf,solid)
    if weight<=.014 or height<.06 then return end
    local low=s.seeds.light
    local quiet=Display.reduce
    local phase=t*(quiet and 3.8 or 10.9)
    local count=engulf and (low and 5 or solid and 5 or 8) or (low and 2 or 4)
    local drift=sin(phase*.76+.45*cos(phase*.29))
    local lift=up*height
    local swept=along*(height*(engulf and (.164*drift-.053) or .34))
    local gain=weight*(quiet and .72 or 1)
    local radius=width*(engulf and .821 or .69)
    -- A rolling front with overlapping lobes. Near and far roots are
    -- staggered, so that the fire can close around a target in 3D.
    for i=1,count do
        local angle=2.399963*i+.24*sin(phase*.44)
        local x=i==1 and 0 or cos(angle)
        local z=i==1 and 0 or sin(angle)
        local w=phase*(1+.089*i)+i*3.862
        local roll=.72*sin(w+.62*sin(phase))+.28*cos(w*.67)
        local fold=cos(w*.72+x)
        local depth=across*(z*radius)
        local dx=along*(x*radius)
        local foot=base+dx*.57+depth*.7+up*(engulf and .156 or 0)
        local length=i==1 and 1+.063*drift or (.49+.37*(.5+.5*sin(3.34*i))+.146*roll)
        local top=lift*length*(solid and (.89+.09*fold) or 1)
        local belly=foot+top*.254+dx*.92+depth*.52+along*(.36*roll*width)
        local elbow=base+dx*.497+depth*.647+top*.78+swept*.39+along*(.74*width*fold)
        local tip=base+top+swept*(.77+.34*roll)+dx*.66+depth*.35+along*(width*(.186*drift+.298*roll))
        local r=width*(i==1 and 1.33 or .82+.172*fold)*(low and 1.13 or 1)*(solid and .605 or 1)
        -- A rolling return stroke leaves an open notch in each side of
        -- the flame. Break up the uniform triangular fans of the old pyre.
        if engulf then
            local bend=(dx+depth)*(.29+.25*roll)
            tip=tip+.42*bend+lift*.048*fold
            elbow=elbow-bend
            belly=belly+depth*.33
            r=r*(1.07+.199*roll)
        end
        cubic(s,"FlameHem",foot,belly,elbow,tip,r,.022,copper,red,.92*gain)
        local hot=foot+up*(.045*height)+across*(.047*r)
        local plume=tip:Lerp(belly,.13+.06*roll)+across*(.066*r)
        cubic(s,"FlameBelly",hot,belly+across*(.13*r),elbow+across*(.11*r),plume,r*.785,.023,white,lemon,gain,true)
        if not low and i<=4 then
            local pos=hot:Lerp(belly,.33+.19*roll)
            local lick=elbow:Lerp(tip,.38+.26*fold)
            cubic(s,"FlameHeartline",hot,pos+across*(.19*r),elbow-dx*.42,lick,r*.416,.019,white,core,.97*gain,true)
        end
    end
    -- Broken white wisps travel with the rolling edge. Use tapered curves
    -- instead of a row of inflated particles across the front of the flame.
    local lobes=engulf and (low and 3 or 10) or (low and 1 or 3)
    for j=1,lobes do
        local born=(j*.618034+phase*(.164+.008*cos(j)))%1
        local angle=2.39996*j+.182*phase
        local puff=sin(pi*born)
        local v=along*cos(angle)+across*sin(angle)*.56
        local root=base+swept*(born*.68)+v*(radius*(.23+.73*born))+lift*(.068+born*.503)
        local lean=along*(width*(.28*drift+.227*sin(phase+j)))
        local axis=lift*(.22+.082*puff)+lean+v*radius*.114
        local mid=root+across*(engulf and width*.545 or 0)
        local size=width*(.156+.478*puff)
        local opacity=puff*gain
        if opacity>.025 then
            local arc=along*(width*(.194+.265*puff)*sin(phase*1.74+j*2.88))
            local lower=mid-axis*.28
            local crest=mid+axis*.62
            local gust=crest+lean*.46+v*width*.19+up*size*.71
            local tint=born<.47 and white or core
            cubic(s,"FlameBelly",lower,mid+arc,crest-arc*.93,gust,size,.013,tint,
                j%3==1 and gold or lemon,.94*opacity,true)
            local raised=mid+across*(size*.046)
            line(s,"SunHeart",raised-axis*.335,raised+axis*.73,.224*size,core,1-.41*opacity)
            if engulf and not low then
                local z=mid+v*width*.44
                local spur=gust+v*width*.37+arc*.51
                line(s,"SunFlame",z,z+axis*.63,.112*size,gold,1-.74*opacity)
                if j%2==0 then
                    cubic(s,"FlameHem",z,z+arc*.74,spur-axis*.41-arc,spur,
                        size*.41,.011,gold,red,.94*opacity)
                end
            end
        end
    end
    if not quiet then
        for i=1,(low and 3 or engulf and 13 or 5) do
            local a=i*2.39996
            local p=(phase*(.086+i*.0019)+i*.618)%1
            local side=along*(sin(a+p*1.4)+.23*drift)+across*cos(a)
            local from=base+side*(width*(.57+.39*p))+lift*(.31+p*.89)+swept*p
            local thick=width*(.047+.04*sin(a)^2)*sin(pi*p)
            if thick>.009 then
                line(s,"Kindle",from,from+up*(thick*2.55)+side*thick,thick,lemon,1-.92*gain*sin(pi*p))
            end
        end
    end
    haze(s,base+lift*.41,width*3.64,.28*gain,copper)
end

local function kindle(s,u,t,charge,age)
    local face=u.solarHead
    local f=smooth((charge-.72)/.28)
    if not face or f<=.001 then return end
    local dir,side=face.XVector,face.ZVector
    local breath=Display.reduce and 0 or .5+.5*cos(2*pi*max(0,age-fullTier)/.48)
    local draw=math.exp(-((charge-.928)/.046)^2)
    local root=face.Position-dir*.81+up*.22
    local height=(1.48+1.83*f+.27*breath)*(1-.47*draw)
    -- Fold the corona around the outside of the crown. Leave the eyes clear.
    local heel=root-dir*.37
    for j=-1,1,2 do
        local flank=side*j
        local wave=sin(8.9*t+j*1.78)
        local tip=heel-dir*(.76+.39*wave)+flank*.31+up*height
        local curl=heel+flank*(1.09+.29*wave)+up*.6
        cubic(s,"CoilPlume",heel,curl,tip+dir*.56+flank*.73-up*.81,tip,
            .564*f,.014,lemon,red,.89*f)
        line(s,"CrownHeat",heel+flank*.33,heel+flank*.73+up*(.73*height),
            .272*f,amber,1-.33*f)
    end
    haze(s,root+up*.49,1.76+1.45*f,(.139+.124*breath)*f,copper)
    -- Side currents skim the cheek without covering either eye.
    if s.seeds.light or Display.reduce then return end
    for j=-1,1,2 do
        local k=(t*2.34+j*.26)%1
        local v=side*j
        local a=root+v*.42+up*.45
        local tip=u.solarPort-dir*.262+v*.54-up*.142
        local flank=face.Position+v*1.24-up*.29
        cubic(s,"IntakeVein",a,flank-dir*.56,flank+dir*.77,tip,.077*f,.011,amber,lemon,.58*f)
        local p=a:Lerp(tip,k)+v*(.66*sin(pi*k))-up*(.452*sin(pi*k))
        line(s,"Kindle",p,p+dir*.121,.061,core,1-.93*f*sin(pi*k))
    end
end

function FX.draw(s,v,t,delta,now)
    now=now or t
    s.airTick=(s.airTick or 0)+1
    local small=s.seeds.light
    -- Two simultaneous rings use the two compact skirts so both rims retain their budget.
    local pool=s.seeds
    pool.sunPair=v.balls[1].sunRings and v.balls[2].sunRings or false
    local a,b=s.actors[1],s.actors[2]
    local last=max(a and a.solarStrikeAt or -1,b and b.solarStrikeAt or -1)
    pool.sunBusy=(now>=last and now-last<.347) or pool.sunPair
    if not pool.sunBusy then
        for _,shot in ipairs(v.buds or {}) do
            if shot.k=="FirePea" and shot.stage==3 then pool.sunBusy=true break end
        end
    end
    for i,b in ipairs(v.balls) do
        local u=s.actors[i]
        if b.sunRings then
            local center=seal(s,b,u,t,now)
            -- The seal is on the actor's live transform, never on either mirror.
            -- Three small inward points keep the real center clear under overlapping images.
            if center and b.kind=="Frost" and b.mirror and s.phase=="fight" and s.seat==3-i then
                local pulse=Display.reduce and 0 or .5+.5*cos(t*5)
                local r=C.radius*s.field.scale
                for j=1,3 do
                    local angle=2*pi*j/3-pi/2
                    local axis=V(cos(angle),0,sin(angle))
                    local side=V(-axis.Z,0,axis.X)
                    local tip=center+axis*r*(1.05+.08*pulse)+up*.095
                    for n=-1,1,2 do
                        line(s,"SolarReveal",tip,tip+(axis*.31+side*(.18*n))*r,.077,core,.09,true)
                    end
                end
            end
            if center and (b.rollUntil or b.fireKick or b.dashEnd) then
                local motion=b.fireKick and V(b.fireKick.dx,0,b.fireKick.dy) or V(b.vx or 0,0,b.vy or 0)
                if motion.Magnitude>.001 then
                    local rail=V(motion.Z,0,-motion.X).Unit
                    local d=cfg.rings[min(3,b.sunRings)]*s.field.scale
                    for j=-1,1,2 do
                        local p=center+rail*(d*.73*j)-motion.Unit*(d*.68)
                        line(s,"SolarDrag",p+up*.11,p-motion.Unit*1.94,.119,amber,.29)
                    end
                end
            end
        end
        if b.kind=="FirePea" and u.solarPort then
            local drawAge=b.fireSince and max(0,t-b.fireSince) or 0
            local fraction=sat(drawAge/fullTier)
            if fraction>.72 then kindle(s,u,t,fraction,drawAge) end
            plume(s,u,t,fraction)
            local port=u.solarPort
            if b.fireSince then
                local age=max(0,t-b.fireSince)
                local progress=min(1,age/fullTier)
                local stage=C.flareLevel(age)
                if i==s.seat and s.phase=="fight" then
                    if Audio.charge then Audio.charge(s,b.fireSince,age,now,stage,fullTier) end
                end
                local f=smooth(progress)
                local color=copper:Lerp(core,f)
                local pulse=.5+.5*sin(age*(16+stage*3))
                if stage==3 then
                    local life=math.max(0,age-fullTier)
                    pulse=.5+.37*cos(2*pi*life/.48)+.13*sin(life*26)
                end
                local dir=u.solarHead.XVector
                local heart=port+dir*(.146*f-.098)
                local pinch=math.exp(-((age-fullTier*.924)/.045)^2)
                local radius=(.124+.341*f+.067*pulse+.114*math.exp(-((age-secondTier)/.058)^2))*(1-.59*pinch)
                -- Two outward pressure fronts. The underlying locks are still exactly
                -- 1 s and 2 s, and releasing cancels any unearned effects.
                local wake=age-(stage==3 and fullTier or secondTier)
                if stage>1 and wake>=0 and wake<.247 and not Display.reduce then
                    local a=wake/.247
                    local ease=1-(1-a)^3
                    local amp=stage==3 and 1.23 or .844
                    local normal=u.solarHead.ZVector
                    local realm=port-dir*(1.99+ease*.89)
                    for j=-1,1,2 do
                        local w=normal*(j*amp)
                        local heel=realm+w*.51+up*.19
                        local far=realm+w*(.84+ease*1.52)+up*(.54+ease*.89)-dir*ease*.84
                        cubic(s,"LockPeel",heel,heel+w*1.27+up*.129,far+w*.38-up*.55,far,
                            (.522-.42*a)*amp,.014,stage==3 and core or gold,red,.937*(1-a))
                        line(s,"SunFleck",far,far+up*.59-dir*.21,.145*amp,lemon,.18+.82*a)
                    end
                    if stage==3 then
                        haze(s,realm+up*.57,3.76+ease*1.29,.519*(1-a),gold)
                    end
                end
                -- Two streams skim the lower muzzle, gather, then leave a dark
                -- beat before the full lock. Keep the eyes and brow clear.
                if not small and not Display.reduce and age>secondTier*.62 and age<fullTier then
                    local z=smooth((age-secondTier*.62)/(fullTier-secondTier*.62))
                    local draw=smooth((progress-.76)/.169)
                    local gain=smooth(z*3.4)*(1-smooth((progress-.932)/.067))
                    local side=u.solarHead.ZVector
                    for j=-1,1,2 do
                        local w=side*j
                        local wave=sin(age*14+j)*.12
                        local root=port-dir*(1.48-.51*draw)+w*(1.04+.19*z)-up*(.53+wave)
                        local arc=heart+w*(.71+.19*wave-.51*draw)-up*.23
                        local focus=heart+dir*(.35-.24*draw)+w*(.26-.19*draw)
                        cubic(s,"CoilPlume",root,root+w*.406+dir*.96-up*.43,arc+dir*.35,focus,
                            .098+.138*z,.025,copper,lemon,gain*.91)
                        local spark=root:Lerp(arc,.32+.56*draw)+w*.08
                        line(s,"Kindle",spark,spark:Lerp(focus,.23+.13*draw),.036+.034*z,core,1-.81*gain)
                    end
                end
                -- Pull airborne sparks into the firing axis, before the lock.
                if age<fullTier+.02 and not Display.reduce then
                    local side=u.solarHead.ZVector
                    for j=1,(small and 2 or 5) do
                        local w=(age*(1.84+.06*j)+j*.618034)%1
                        local phi=j*2.39996+age*3.26-.98*w
                        local v=side*cos(phi)+up*sin(phi)
                        local a=heart+(dir*(.73+.45*f)+v*(.78+.69*f))*(1-w)^1.42
                        local alpha=sin(pi*w)*smooth(age/.12)
                        if alpha>.04 then
                            line(s,"Kindle",a,a:Lerp(heart,.12+.157*w),.029+.036*f,
                                w<.53 and amber or core,1-.94*alpha)
                        end
                    end
                end
                local chamber=port-dir*(.37-.148*f)
                local hotBreath=Display.reduce and .47 or 1
                if f>.061 then
                    local h=.46+.32*f+.048*pulse
                    local size=h*(.42+.52*f)*(1-.46*pinch)
                    dot(s,"MoltenHeart",CFrame.lookAt(chamber,chamber+dir),V(size,size,.49*h),
                        red:Lerp(lemon,f*f),1-.86*f*hotBreath)
                    if stage==3 then
                        haze(s,heart,1.61+.34*pulse,(.28+.12*pulse)*hotBreath,lemon)
                        if not small and not Display.reduce then
                            local phase=2*pi*(age-fullTier)/.48
                            local side=u.solarHead.ZVector
                            local y=u.solarHead:VectorToWorldSpace(up)
                            for j=-1,1,2 do
                                local curl=(side*cos(phase)+y*sin(phase))*j
                                local arc=(y*cos(phase)-side*sin(phase))*j
                                local stem=chamber+curl*.23
                                cubic(s,"EmberCrescent",stem,stem+curl*.53+arc*.24+dir*.19,
                                    heart+arc*.49-curl*.16,heart+dir*.23,
                                    .105+.046*pulse,.014,gold,core,.65+.21*pulse,true)
                            end
                        end
                    end
                end
                -- A pulse moves into the muzzle with each real tier cue.
                local beat=(age>=fullTier and age-fullTier or age-secondTier)
                if beat>=0 and beat<.145 and not Display.reduce then
                    local a=beat/.145
                    local side=u.solarHead.ZVector
                    local ringAt=port+dir*(.25-.315*a)
                    local h=(.943-.53*smooth(a))*(stage==3 and 1.29 or 1)
                    for j=-1,1,2 do
                        local bend=side*(j*h*1.34)
                        cubic(s,"IntakeVein",ringAt-up*h,ringAt-up*h+bend,
                            ringAt+up*h+bend,ringAt+up*h,.096+.045*(1-a),.014,core,gold,1-a,true)
            end
            if stage==3 then
                local center=u.solarHead.Position-dir*.91+up*.13
                for j=1,6 do
                    local w=j*pi/3+.31*a
                    local v=side*cos(w)+up*sin(w)
                    local flare=center+v*(.91+a*.76)
                    line(s,"SunRim",flare,flare+v*(.21+.37*a),.104*(1-a)+.011,lemon,.18+.82*a)
                end
            end
                end
                line(s,"PressureHeart",heart-dir*.139,heart+dir*radius*.48,radius,color,.041)
                if not small then
                    for j=-1,1,2 do
                        local a=t*7.56+j*pi*.5
                        local function orbit(w)
                            local r=.149+.19*f+.093*w
                            return heart+u.solarHead:VectorToWorldSpace(V(.06*w,r*cos(a+w),r*sin(a+w)))
                        end
                        cubic(s,"EmberIntake",orbit(0),orbit(.65),orbit(1.25),orbit(2.26),radius*.44,.011,white,copper,.91,true)
                    end
                end
                if stage>=2 then
                    haze(s,port,1.73+1.13*f,.26+.13*f,amber)
                    if not small then
                        for j=-1,1,2 do
                            local a=t*6.6+j*pi*.5
                            local function socket(offset,dist,width)
                                return u.solarHead:VectorToWorldSpace(V(dist,width*cos(a+offset),width*sin(a+offset)))
                            end
                            cubic(s,"Furnace",port+socket(0,.105,.1),port+socket(.5,.22,.411),
                                port+socket(1.92,.34,.86),port+socket(2.83,.12,1.12),
                                .112*f,.011,core,gold,.68+.16*pulse,true)
                        end
                    end
                    if stage==3 then
                        flare(s,port+up*.292,u.solarHead.ZVector,up,.42+.12*pulse,.39)
                    end
                end
                for j=1,small and 3 or 7 do
                    local step=(j*.669+age*(1.17+1.02*progress))%1
                    local a=t*2.71+j*2.4+.91*step
                    local d=V(.42,cos(a),sin(a))
                    local p=port+u.solarHead:VectorToWorldSpace(d)*(1-step)*1.06
                    line(s,"Intake",p,p-u.solarHead:VectorToWorldSpace(d)*(.06+.219*step),
                        .038+.052*step,lemon,.088+.51*step^4)
                end
                if s.seat==i and s.phase=="fight" then
                    sight(s,b,t,i)
                    for j=-1,1 do
                        local p=port+V(.232*j,.828-.064*abs(j),0)
                        -- Keep all three charge indicators, away from the intake.
                        bead(s,"SolarCharge",p,j+2<=stage and .149 or .109,
                            j+2<=stage and core or rgb(147,78,29),.071)
                    end
                end
            elseif b.sunAt then
                for j=b.sunIndex,3 do
                    local a=(j-2)*2.09+(t-b.sunAt)*2.47
                    local p=u.solarHead:PointToWorldSpace(V(.25,1.57*cos(a),1.65*sin(a)))
                    local v=p-u.solarHead.Position
                    local curl=u.solarHead.ZVector*cos(a)-u.solarHead.YVector*sin(a)
                    bead(s,"SolarAmmo",p,.57,red)
                    bead(s,"SunHeart",p+up*.083,.405,core)
                    cubic(s,"CoilPlume",p,p-curl*.74,p-curl*1.31-v*.33,p-curl*1.5-v*.85,
                        .37,.02,lemon,copper,.937,true)
                end
            end
        end
    end
    for _,q in ipairs(v.buds or {}) do
        if q.k=="FirePea" then
            flightAir(s,q,t,delta,now)
            trail(s,q,t,delta)
            if not q.solar and q.stage==3 then
                local leg=q.path[q.leg]
                local key=q.owner or 1
                s.solarTraces=s.solarTraces or {}
                local record=s.solarTraces[key] or {}
                s.solarTraces[key]=record
                record.path,record.id,record.leg,record.at=q.path,q.id,q.leg,now
                record.dist,record.age=progress(q,leg,delta)
            end
        end
    end
    local own=s.seat and v.balls[s.seat]
    if s.solarPressure and (s.phase~="fight" or not own or own.kind~="FirePea" or not own.fireSince or own.hp and own.hp<=0) then
        Audio.endCharge(s,s.seat and .012 or nil)
    end
    if Audio.endFlights then Audio.endFlights(s,s.seat and s.airTick or nil) end
    if s.solarTraces then
        for key,record in pairs(s.solarTraces) do
            if not starTrail(s,record,now) then s.solarTraces[key]=nil end
        end
    end
end
-- A short initial shelf survives a 33 ms frame. A grazing change of heading
-- pushes along the wall normal. The second body kick arrives with the fire.
local function castWave(t)
    return (.96+.04*sin(pi*sat(t/.19)))*(1-smooth((t-.153)/.211))
        -.537*sin(pi*sat((t-.338)/.416))^2+.101*sin(pi*sat((t-.693)/.307))^2
end
local function ricochetWave(t)
    -- Hold through 33 ms even on the short 55 ms first reflection.
    return (.916+.084*sin(pi*sat(t/.511)))*(1-smooth((t-.614)/.138))
        -.42*sin(pi*sat((t-.658)/.342))^2
end
-- Contact holds through a 30 Hz frame on a full-length rail. The rebound
-- kicks in the opposite direction, then releases without a third bump.
local function railWave(delay,duration,ratio)
    local crest=delay+.009
    local edge=min(crest,max(delay,.0335*min(1,duration/.095)))
    local full=min(duration*.78,delay+.049)
    return function(t)
        local a=t*duration
        local thud=(1-.078*smooth(a/edge))*(1-smooth((a-edge)/.006))
        local spring=smooth((a-max(edge+.010,crest+.002))/.009)*(1-smooth((a-full)/max(.001,duration-full)))
        return thud-ratio*spring
    end
end
local function strikeWave(t)
    return (1-smooth((t-.144)/.197))-.413*sin(pi*sat((t-.196)/.395))^2
        +.126*sin(pi*sat((t-.525)/.475))^2
end
local function heavyWave(t)
    -- The first sample is the highest. Broad, lower pressure follows.
    local edge=(1-.13*smooth(t/.12))*(1-smooth((t-.112)/.073))
    local boom=.704*smooth((t-.294)/.142)*(1-smooth((t-.493)/.153))
    return edge+boom-.214*sin(pi*sat((t-.514)/.318))^2
        +.067*sin(pi*sat((t-.799)/.201))^2
end
-- Each event keeps its own clock, even if one network snapshot carries all three.
-- A scar is fixed to the contact, independent of the live seal and of
-- the much shorter projectile / sound envelopes. Never create a second
-- explosion from the wall splash or a delayed graze confirmation.
local function rememberScar(s,e,now)
    local wall=e.kind=="bank" or e.kind=="cinder"
    local ring=e.kind=="hit" and e.solar and e.rings
    local strike=e.kind=="hit" and e.direct and not (e.blocked or e.aegis)
    local pool=s.seeds
    if not pool or not (wall or ring or strike) or not e.x or not e.y then return end
    local list=pool.sunScars or {}
    pool.sunScars=list
    if e.id then
        for _,mark in ipairs(list) do if mark.id==e.id then return end end
    end
    local tier,n=e.stage or 1,e.banks or 0
    local pierce=e.contact=="pierce"
    local weight=e.solar and .67 or .49+.204*tier+.096*n+(pierce and .18 or 0)
    local life=ring and (1.42+.23*ring) or (wall and 1.05 or 1.27)+weight*.94
    if #list>=6 then table.remove(list,1) end
    list[#list+1]={id=e.id,at=now,life=life,x=e.x,y=e.y,dx=e.nx or 1,dy=e.ny or 0,
        inX=e.inX,inY=e.inY,wall=wall,final=e.kind=="cinder",weight=weight,
        layer=ring,pierce=pierce,phase=coronaAngle(e.t or now),seed=(e.id or 0)*.831}
end

local soot,coal,clay,ember=rgb(53,33,29),rgb(29,23,27),rgb(117,52,26),rgb(225,54,7)
-- Cache the irregular outline once. Clip strokes against the play surface,
-- including the ends of the six petals when the seal blooms in a corner.
local function scarGeometry(s,m)
    local origin=point(s,0,0,0)
    local bound=point(s,C.width,C.height,0)
    local ground=point(s,m.x,m.y,0)
    local body,veins,grit,sparks={},{},{},{}
    local scale=s.field.scale/C.studsPerUnit
    local function stroke(batch,key,a,b,width,y,color,opacity,delay,hot,hard)
        width=width*scale
        local d=b-a
        local pad=.5*width
        local u,v=0,1
        if abs(d.X)<.0001 then
            if a.X<origin.X+pad or a.X>bound.X-pad then return end
        else
            local i,j=(origin.X+pad-a.X)/d.X,(bound.X-pad-a.X)/d.X
            u,v=max(u,min(i,j)),min(v,max(i,j))
        end
        if abs(d.Z)<.0001 then
            if a.Z<origin.Z+pad or a.Z>bound.Z-pad then return end
        else
            local i,j=(origin.Z+pad-a.Z)/d.Z,(bound.Z-pad-a.Z)/d.Z
            u,v=max(u,min(i,j)),min(v,max(i,j))
        end
        if (v-u)*d.Magnitude<.042 then return end
        local p=a+d*u+up*y
        local q=a+d*v+up*y
        batch[#batch+1]={key=key,from=p,to=q,w=width,c=color,a=opacity,at=delay,hot=hot,block=hard}
    end
    local function fault(a,b,w,delay,deep)
        stroke(veins,"BurnFleck",a,b,w,.064,coal,.92,delay,false,true)
        if deep then
            stroke(veins,"HotCrack",a,b,w*.42,.094,amber,.96,delay+.016,true,true)
            stroke(grit,"RiftGlow",a,b,w*1.64,.076,ember,.43,delay+.012,true)
        end
    end
    local function chip(p,d,w,delay)
        local seed=m.seed+2.74*#sparks
        local offset=V(d.Z,0,-d.X)*sin(seed)
        stroke(grit,"CharFlake",p,p+d,w,.056,soot,.78,delay)
        stroke(grit,"CoalSlit",p,p+d*.68,w*.43,.078,copper,.87,delay+.012,true)
        local base=p-d*1.52+offset
        stroke(grit,"AshChip",base,base+offset*.62-d*.37,w*1.29,.051,clay,.64,delay+.027)
        if p.X>origin.X and p.X<bound.X and p.Z>origin.Z and p.Z<bound.Z then
            sparks[#sparks+1]={base=p,drift=offset-d*.62,h=.26+.43*cos(seed)^2,
                delay=delay+.066+.281*sin(seed*.74)^2,duration=.26+.219*sin(seed)^2}
        end
    end
    local k=m.weight
    local axis=V(m.dx,0,m.dy)
    if axis.Magnitude<.001 then axis=V(1,0,0) end
    if m.layer then
        -- Stamp the six flame roots, leaving the exact moving boundary clear.
        local r=cfg.rings[m.layer]*s.field.scale
        for j=0,5 do
            local a=m.phase+j*pi/3
            local v=V(cos(a),0,sin(a))
            local side=V(-v.Z,0,v.X)
            local noise=sin(j*2.7+m.seed)
            local root=ground+v*r
            local edge=root+v*(.293+.058*m.layer)*scale
            local lag=.022+.017*(j%3)
            local slash=side*r*(.266+.032*noise)+v*r*.071
            stroke(body,"SealChar",edge-slash,edge+slash,.46+.052*m.layer,.033,soot,.73,lag)
            local mid=edge+side*r*(.072+.039*noise)
            local tip=mid+v*(.503+.172*noise)*scale+side*r*.159
            fault(root-side*r*.092,mid,.137,lag+.029,true)
            fault(mid,tip,.08,lag+.076,j%2==0)
            stroke(grit,"AshTongue",mid-side*.081*scale,tip,.259,.039,soot,.57,lag+.063)
            chip(tip+v*.125*scale,side*.211*scale+v*.154*scale,.091,lag+.103)
        end
    elseif m.wall then
        -- Reflecting a corner changes both velocity components, but is one strike.
        local left,right=m.x,C.width-m.x
        local top,bottom=m.y,C.height-m.y
        local dx,dz=min(left,right),min(top,bottom)
        local onX,onZ=dx<=dz+.0001,dz<=dx+.0001
        if m.inX and m.inY then
            local flipX,flipZ=abs(m.inX-m.dx)>.00001,abs(m.inY-m.dy)>.00001
            if flipX or flipZ then onX,onZ=flipX,flipZ end
        end
        local normal=V(onX and (left<right and 1 or -1) or 0,0,onZ and (top<bottom and 1 or -1) or 0)
        if normal.Magnitude<.01 then normal=V(1,0,0) end
        local edge=ground-V(normal.X*dx,0,normal.Z*dz)*s.field.scale
        normal=normal.Unit
        local side=V(-normal.Z,0,normal.X)
        local r=scale*k*(m.final and 1.66 or 1.29)
        local root=edge+normal*r*.481
        local run=side*r
        local bias=axis.X*side.X+axis.Z*side.Z
        if onX and onZ then
            -- A long tangent is outside both edges at a true corner.
            -- Carry the deposit into the court along their bisector instead.
            stroke(body,"WallChar",edge,edge+normal*r*1.06,.792*k,.034,soot,.78,0)
        else
            stroke(body,"WallChar",root-run*1.38,root+run*1.38,1.13*k,.034,soot,.78,0)
        end
        stroke(body,"RailCoal",root-run*1.07,root+run*.81,.684*k,.049,coal,.89,.019)
        -- An irregular hot lip travels along the rail before the transverse cracks.
        local joint=root-normal*r*.091
        for sign=-1,1,2 do
            local kink=root+run*.467*sign+normal*r*.034*sin(m.seed+sign)
            local stop=root+run*(.981+.214*bias*sign)*sign-normal*r*(.137+.085*sign)
            fault(joint,kink,.133*k,.006,true)
            fault(kink,stop,.091*k,.062,true)
        end
        for j=-2,2 do
            local noise=sin(j*4.28+m.seed)
            local alt=cos(j*3.69+m.seed)
            local a=root+run*(.39*j+.07*alt)-normal*r*.051
            local bend=a+normal*r*(.301+.14*noise)+run*(.061*j-.185*alt)
            local tip=bend+normal*r*(.41+.237*alt+.173*(2-abs(j)))+run*(.216*j+.33*bias+.157*noise)
            local endAt=tip+normal*r*(.145+.09*noise)+run*(.22*alt+.058*j)
            local delay=.027+.021*abs(j)
            stroke(body,"AshTongue",a,bend:Lerp(tip,.63),(.58+.17*noise)*k,.038,soot,.49,delay)
            fault(a,bend,.126*k,delay,true)
            fault(bend,tip,.081*k,delay+.044,j%2==0)
            fault(tip,endAt,.049*k,delay+.096,false)
            if j%2==0 then fault(bend,bend+normal*r*.17-run*.283,.056*k,delay+.092,false) end
            chip(tip+normal*.069*r,normal*.084*r+run*.136*noise,.105*k,delay+.122)
        end
    else
        -- The longer torn edge tracks the outgoing vector on a piercing shot.
        local side=V(-axis.Z,0,axis.X)
        local r=scale*k*1.42
        local p=ground+axis*.109*r
        local clearance=min(m.x,C.width-m.x,m.y,C.height-m.y)*C.studsPerUnit
        stroke(body,"ImpactChar",p-axis*r*.93,p+axis*r*1.29,min(2.18*k,1.68*clearance),.031,soot,.76,.022)
        stroke(body,"ImpactCoal",p-side*r*.626,p+side*r*.626,1.36*k,.048,coal,.87,.046)
        if m.pierce then
            stroke(body,"PierceChar",p-axis*r*.87,p+axis*r*1.93,.75*k,.053,soot,.88,.041)
            fault(p-axis*r*.84,p+axis*r*1.69,.175*k,.054,true)
        end
        for j=0,7 do
            local noise=sin(j*5.33+m.seed)
            local angle=pi*j*.25+.228*noise
            local dir=axis*cos(angle)+side*sin(angle)
            local turn=V(-dir.Z,0,dir.X)
            local bend=p+(dir*(.64+.12*noise)+turn*.143)*r
            local tip=p+(dir*(1.13+.32*cos(3.51*j+m.seed))+axis*.175-turn*.095)*r
            local lag=.038+.015*(j%3)
            stroke(body,"AshTongue",p+dir*.251*r,bend:Lerp(tip,.81),(.64+.138*noise)*k,.04,soot,.46,lag)
            fault(p+dir*(.138+.065*noise)*r,bend,.146*k,lag,true)
            fault(bend,tip,.097*k,lag+.054,j%2==0)
            local fork=tip+(dir*(.117+.077*noise)+turn*.169)*r
            fault(tip,fork,.043*k,lag+.106,false)
            if j%2==1 then fault(bend,bend+(turn*.32+dir*.156)*r,.063*k,lag+.098,false) end
            chip(tip+dir*.081*r,(dir*.121+turn*.143*noise)*r,.109*k,lag+.113)
        end
    end
    m.bed,m.veins,m.grit,m.sparks=body,veins,grit,sparks
end

-- Draw last, using only the court budget left after the fighters, guides,
-- active boundaries and bursts. Give every deposit a silhouette before detail.
function FX.scars(s,now)
    local pool=s.seeds
    local list=pool.sunScars
    if not list then return end
    for i=#list,1,-1 do
        local t=now-list[i].at
        if t<0 or t>=list[i].life then table.remove(list,i) end
    end
    if #list==0 then pool.sunScars=nil return end
    local small=pool.light or Display.reduce
    local left=min(small and 42 or 108,(pool.cap or 535)-(pool.n or 0)-(pool.used or 0))
    if left<=0 then return end
    for pass=1,small and 2 or 3 do
        for i=#list,1,-1 do
            local m=list[i]
            if not m.bed then scarGeometry(s,m) end
            local t=now-m.at
            local fade=1-smooth((t/m.life-.39)/.61)
            local heat=1-smooth((t/m.life-.093)/.443)
            -- The last hot grains detach after the shock front. No long-lived emitters.
            if pass==3 and t<1.16 then
                for _,q in ipairs(m.sparks) do
                    local u=(t-q.delay)/q.duration
                    if u>0 and u<1 then
                        local pos=q.base+q.drift*u+up*(.11+q.h*u*(2-u))
                        line(s,"CinderSpit",pos,pos+up*(.083+.077*(1-u))+q.drift*.24,
                            .067-.032*u,amber:Lerp(ember,u),.15+.85*u*u)
                        left=left-1
                        if left<=0 then return end
                    end
                end
            end
            local batch=pass==1 and m.bed or pass==2 and m.veins or m.grit
            for j,p in ipairs(batch) do
                local age=t-p.at
                local detail=small and (p.key=="AshTongue" or (pass==2 and p.w<.09 and not p.hot))
                if age>0 and not detail and (not p.hot or heat>.01) then
                    local grow=smooth(age/(p.hot and .078 or .115))
                    local opacity=p.a*fade*min(1,age*26)
                    local color=p.c
                    if p.hot then
                        local flicker=small and 1 or .93+.07*sin(19*age+m.seed+j*1.76)
                        opacity=opacity*heat*flicker*(Display.reduce and .53 or 1)
                        color=ember:Lerp(p.c,heat*heat)
                    elseif pass==1 then
                        color=color:Lerp(clay,heat*.42)
                    end
                    if opacity>.021 then
                        local a,b=p.from,p.to
                        if grow<1 then
                            if pass==1 then
                                a,b=a:Lerp(b,.5-.5*grow),b:Lerp(a,.5-.5*grow)
                            else b=a:Lerp(b,grow) end
                        end
                        line(s,p.key,a,b,p.w,color,1-opacity,p.block,.019)
                        left=left-1
                        if left<=0 then return end
                    end
                end
            end
        end
    end
end

function FX.event(s,e,now,audible,shake,shell)
    local cast=e.kind=="bloom"
    local bank=e.kind=="bank"
    local hit=e.kind=="hit"
    local skid=e.kind=="emberSkid"
    local k,n=e.stage or 1,e.banks or 0
    local owner=hit and 3-e.seat or e.seat
    local mine=s.seat==owner
    local u=s.actors[owner]
    local hot=e.contact=="pierce"
    local springCue
    if not e.solar and e.flareId and (bank or hit or e.kind=="cinder") and s.seeds and s.seeds.events then
        local list=s.seeds.events
        for j=#list,1,-1 do
            local item=list[j]
            if item.e.kind=="bank" and item.e.flareId==e.flareId then
                if not item.capped then
                    item.capped=true
                    if item.spring and Audio.endSpring then
                        Audio.endSpring(item.spring,now-item.at,item.delay)
                    end
                end
                break
            end
        end
    end
    if e.kind=="wick" then
        local target=s.actors[3-owner]
        if target and target.now then
            local d=point(s,e.x,e.y,0)-target.now
            target.sunTouch={angle=math.atan2(d.Z,d.X),at=now,p=point(s,e.x,e.y,2.66)}
        end
    end
    if hit and e.direct and not (e.blocked or e.aegis or e.solar) then
        local target=s.actors[e.seat]
        if target then
            target.solarContact=now
            target.solarJolt={axis=V(e.nx,0,e.ny),gain=(.168+.021*k)*k+.054*n+(hot and .104 or 0),
                duration=.133+.028*k+.014*n+(hot and .035 or 0)}
        end
        if u then u.solarStrikeAt=now end
    end
    if hot and hit then s.actors[e.seat].sunCollapse=now end
    if bank and k==3 and not e.solar then
        local target=s.actors[3-owner]
        if target then target.solarBank,target.solarBankAt=n,now end
    end
    if e.solar and hit then s.actors[e.seat].sunSealAt=now end
    if cast then
        u.fire,u.lastFire=now,now
        if mine and not e.solar then
            local gain=k==3 and .302 or k==2 and .158 or .063
            shake(s,now,-e.nx,-e.ny,gain,k==3 and .15 or k==2 and .08 or .04,castWave,"solarShotPulse")
        end
    elseif skid then
        u.solarWall={at=now,x=e.nx,z=e.ny,gain=e.kickWall and .55+.15*k or .18+.42*e.force}
        if mine and e.kickWall then shake(s,now,e.nx,e.ny,.052+.037*k,.122,ricochetWave,"solarWallPulse") end
    elseif bank and mine and not e.solar then
        local dx,dz=e.nx-(e.inX or 0),e.ny-(e.inY or 0)
        local len=math.sqrt(dx*dx+dz*dz)
        if len<.0001 then dx,dz,len=e.nx,e.ny,1 end
        local delay=wallDelay(e)
        local amp=(n==3 and .228 or n==2 and .164 or .119)*(.4+.2*k)
        local duration=min(delay+.066+.007*n,e.legSpan or 1)
        if duration>.002 then
            local wave=duration>=delay+.037 and railWave(delay,duration,1.019+.116*n) or ricochetWave
            shake(s,now,dx/len,dz/len,amp,duration,wave,"solarRailPulse")
        end
    elseif hit and s.seat==e.seat then
        local strength=min(.368,(e.duration or .1)*(hot and 1.79 or 1.504))
        local wave=e.direct and k==3 and not (e.blocked or e.aegis) and heavyWave or strikeWave
        shake(s,now,e.nx,e.ny,strength*(e.blocked and .54 or 1),e.duration,wave,"solarTakenPulse")
    elseif hit and mine and e.direct and not e.solar then
        local weight=k==3 and (.409+.029*n+(hot and .022 or 0)) or (.056+.056*k+.023*n)
        local life=k==3 and (.196+.012*n+(hot and .018 or 0)) or (.063+.025*k+.017*n)
        local wave=k==3 and not (e.blocked or e.aegis) and heavyWave or strikeWave
        shake(s,now,e.nx,e.ny,weight*((e.blocked or e.aegis) and .5 or 1),life,wave,"solarHitPulse")
    end
    if audible and s.seat then
        local victim=hit and s.seat==e.seat
        -- Keep the air, spring and delayed explosion on their exact clocks.
        -- Small variations on the dry takes depend only on the projectile.
        local identity=e.flareId or e.id or 0
        local bend=1+(((identity*17+3*n)%11)-5)*.003
        if e.kind=="cinder" then
            -- One final wall blast, even if the separate splash event misses.
            if mine then
                Audio.play(s,"sunCinder",now,e.solar and .31 or (.316+.081*k+.021*n),
                    (e.solar and 1.21 or 1.135-.063*k)*bend,"solarLastWall",nil,nil,e)
            end
        elseif e.solar then
            if cast and mine then
                Audio.play(s,"sunSalvo",now,.56,1+.044*((e.id or 1)%3),"solarSalvo")
            elseif hit and (mine or victim) then
                local count=min(3,e.rings or 1)
                Audio.play(s,"sunSeal",now,(mine and .49 or .41)+count*.052,
                    1.086-.039*count,mine and "solarSeal" or "solarReceiveSeal",nil,nil,e)
            elseif bank and mine then
                Audio.play(s,"sunBank1",now,.34,1.19,"solarSalvoWall",nil,nil,e)
            end
        elseif cast and mine then
            local attack=Audio.play(s,"sunFire"..k,now,.397+.086*k,bend,"solarFire")
            if attack then s.solarBlastId=identity end
            if k>=2 then
                -- Measure the same first sweep as the projectile. Make room
                -- for the contact before a near-wall shot even starts.
                local leg=C.flarePath(e.x,e.y,math.atan2(e.ny,e.nx),k,false)[1]
                local room=.21+.79*smooth((leg.d/leg.speed-.024)/.092)
                Audio.play(s,"sunRush",now,(k==3 and .346 or .194)*room,k==3 and 1 or 1.21,"solarJet")
            end
        elseif hit and (mine or victim) then
            local guarded=e.blocked or e.aegis
            local listener=victim and .76 or 1
            if guarded then
                Audio.play(s,"sunGuard",now,(.416+.043*k)*listener,(1.112-.051*k)*bend,
                    mine and "solarGuard" or "solarGuardTaken",nil,nil,e)
            elseif not e.direct then
                -- A ring brush can be followed by a true contact within 52 ms.
                -- Never let a soft brush consume the direct-hit slot.
                Audio.play(s,"sunGraze",now,(e.contact=="wall" and (mine and .173 or .385) or .303)*listener,
                    (e.contact=="wall" and .85 or 1.045)*bend,mine and "solarBrush" or "solarBrushTaken")
            else
                local gain=(.59+.09*k+.02*n+(k==3 and .063 or 0))*listener
                Audio.play(s,"sunHit"..k,now,gain,bend,mine and "solarImpact" or "solarReceive",nil,nil,e)
            end
            if e.direct and (k==3 or n>=2 or hot) and not guarded then
                -- The low pressure wave is printed into the sample, with no delayed task.
                Audio.play(s,"sunBreach",now,(hot and .632 or k==3 and (.314+.035*n) or .294)*(victim and .75 or 1),hot and .968 or 1.092,
                    mine and "heavy" or "solarIncoming",nil,nil,e)
            end
        elseif bank and mine then
            local index=min(3,max(1,n))
            local delay,lead=wallDelay(e)
            local gain=.207+.067*k+.047*index
            Audio.play(s,"sunBank"..index,now,gain,bend,"solarPing",nil,nil,e)
            if not e.legSpan or e.legSpan>delay+.004 then
                -- Keep the direct strike about 4 dB above the third release in
                -- the three-bank route. The new spring take is already denser.
                local launchGain=gain*(.89+.059*index)*(1.059+.126*index)
                springCue=Audio.play(s,"sunSpring"..index,now,launchGain*(index==3 and .81 or index==2 and .84 or .935),
                    1,"solarRelease"..index,lead-delay,nil,e)
            end
        elseif skid and e.kickWall and mine then
            Audio.play(s,"sunBrake",now,.215+.031*k,.99,"solarBrake")
        end
    end
    local life=cast and .246 or bank and .483 or skid and .305 or e.solar and .326 or
        (hit and e.direct and (hot or k==3) and 1.14 or k==3 and .466 or .353)
    local entry=shell(s,e,now,life)
    rememberScar(s,e,now)
    if bank then
        entry.owner,entry.at=u,now
        entry.spring,entry.delay=springCue,wallDelay(e)
    end
    if cast then entry.port=u.solarPort or point(s,e.x+e.nx*C.muzzle,e.y+e.ny*C.muzzle,2.66) end
    if hit and e.direct then
        entry.touch=point(s,e.touchX or (e.x-e.nx*C.radius),e.touchY or (e.y-e.ny*C.radius),2.61)
    end
    -- Keep a single short flash across packed bank / body contacts.
    local kind=hit and "solarHitStamp" or cast and "solarCastStamp" or "solarRailStamp"
    entry.flash=not u[kind] or now-u[kind]>=.18
    u[kind]=now
end
local function fan(s,key,origin,normal,side,size,a,gain)
    for j=-1,1,2 do
        local start=origin+normal*size
        local edge=origin+side*(size*j)
        cubic(s,key,start,start+side*(size*.552*j),edge+normal*(size*.552),edge,
            .176*(1-a)+.025,.017,core,amber,gain,true)
    end
end
local function bankStrike(s,item,t,p,axis,nx,k,n)
    local e=item.e
    local small=s.seeds.light
    local tangent=V(-nx.Z,0,nx.X)
    local strength=(.38+.161*k)*(1+(k==3 and .114+.033*n or .157)*n)
    local heavy=k==3 and not e.solar
    -- The compressed edge rests on the wall. If the target is very
    -- close, extinguish the specular flash before the impact blooms.
    local strike=item.owner and item.owner.solarStrikeAt
    local close=item.capped or (heavy and not e.flareId and strike and strike>=(item.at or 0))
    local clock=close and max(t,.143) or t
    local release=wallDelay(e)
    local launch=smooth((clock-release)/min(.018,max(.002,.6*release)))
    -- The outgoing front needs a full display window after release even
    -- when the third compression takes 85 ms. Cancel on a body impact.
    local q=heavy and (close and 1 or sat(clock/(release+.076))) or sat(clock/.18)
    local wave=heavy and sat((clock-release)/.076) or q
    local a=sat(clock/(heavy and .105+.012*n or .103))
    local ease=1-(1-q)^3
    local c=p-nx*e.rad*s.field.scale
    local base=V(c.X,s.field.y+.049,c.Z)
    local from=V(e.inX,0,e.inY)
    local ember=embers[min(4,n+1)]
    -- A seam spreads out along the impact plane. The pinched footprint
    -- stays on the wall after the true projectile has accelerated away.
    if heavy and not close and not Display.reduce and t<.112+.038*n then
        local f=sat(t/(.112+.038*n))
        local open=smooth((t-release)/.051)
        local squash=smooth(t/.022)*(1-smooth((t-release-.021)/.076))
        local reach=(.73+.37*n)*strength*(.88+.36*squash+.596*open)
        local rim=c+nx*.123
        local glow=1-smooth((f-.382)/.618)
        -- Two curved tapered strokes keep the wall visible between the flames.
        for j=-1,1,2 do
            local edge=tangent*j
            -- The near side folds first. Release curls that edge in
            -- the outgoing direction, then exposes the dark back of the flame.
            local wave=sin(f*pi*2.53+j*.92+n*.7)
            local lift=up*(.091+.424*open+.076*j+.107*wave)
            local foot=rim+edge*.34*reach
            local tip=rim+edge*reach*(.906+.107*j+.072*wave)+nx*(.092+open*(.16+n*.186))+lift
            local curl=tip+edge*(.19+.105*wave)+nx*(.207+.231*open)+up*(.19+.127*wave)+axis*(open*n*.256)
            local bend=foot+edge*(.31*reach)+up*(.082+.112*squash)
            cubic(s,"FlareWing",rim,rim+edge*(.57*reach)-lift*.65,tip-nx*.27,curl,
                (.288+.457*squash)*strength,.013,n==3 and lemon or amber,copper,.961*glow)
            line(s,"HotRim",rim,bend,.047+.117*squash,lemon,1-.88*glow)
            if n>=2 and not small then
                local crest=tip+nx*(.21+.158*open)+up*(.29+open*.32)+axis*(.543*open)
                cubic(s,"WallComb",foot,bend+up*.45,tip-edge*.224+nx*.145,crest,
                    (.27+.084*wave)*strength,.014,n==3 and white or lemon,red,glow*.97,true)
                line(s,"ShellFlint",tip,curl,.083+.042*squash,amber,1-.79*glow)
                if open>.06 then
                    local flake=crest+edge*(.13+.54*open)+up*(.42*open)+axis*(.19*n*open)
                    line(s,"Kindle",flake,flake+edge*.124+axis*(.16+.27*open),.073+.045*glow,
                        j==1 and gold or ember,1-.93*glow)
                end
            end
            if n==3 and open>.03 then
                local point=rim+axis*(.12+open*3.7)
                local along=edge*(.6+1.73*open)
                line(s,"SunFleck",point,point+along-axis*1.62,.16*(1-f)+.022,core,1-.77*glow)
            end
        end
    end
    -- The glow on the wall outlasts compression without delaying the shot.
    -- Its two lobes peel apart parallel to the rail, leaving a cool centre.
    if heavy and not close and t<.159 and not Display.reduce then
        local u=sat(t/.159)
        local cooling=1-smooth((u-.18)/.82)
        local strength0=strength*(.538+.103*n)
        for j=-1,1,2 do
            local wing=tangent*j
            local pool=c+nx*.035
            local edge=pool+wing*(strength0*(.48+2.24*smooth(u*1.73)))
            local tear=edge+nx*(.11+.41*u)+up*(.09+.32*u)
            line(s,"RailCompression",pool,edge,.16*strength0+.019,red,1-.76*cooling)
            cubic(s,"PressureArc",pool,pool+wing*.38+up*.44,
                edge-nx*.086-up*.22,tear,.32*strength0,.018,ember,red,.86*cooling)
        end
    end
    -- Bridge the two projected heights with a widening sheet of heat.
    -- It sits on the physical rail, even when viewed from the far side.
    if heavy and not close and t<release+.127 then
        local f=sat((t-release)/.127)
        local amount=(1-smooth((f-.16)/.84))*(Display.reduce and .51 or 1)
        local foot=base+nx*.068+up*.048
        local top=c+nx*.078
        local waist=foot:Lerp(top,.62)
        local wide=strength*(.73+.13*n+.43*sin(pi*f))
        local rim=tangent*wide
        cubic(s,"WallKiss",top,top-up*.54+nx*.16,foot+up*.55+nx*.11,foot,
            wide*.92,wide*.27,lemon,copper,amount*.78,true)
        line(s,"RailFlash",top,foot,wide*.154,amber,1-.62*amount)
        dot(s,"HotPool",CFrame.lookAt(foot,foot+nx),V(1.71*wide,.058,.446*wide),amber,1-.61*amount)
        if not small then
            for j=-1,1,2 do
                local tongue=rim*j
                local endAt=foot+tongue*(1.01+.51*f)+up*.14
                cubic(s,"ColdEdge",top,waist+tongue*.65,endAt+up*.62,endAt,
                    wide*.381,.021,gold,red,amount*.74)
            end
            if n>=2 then haze(s,waist,wide*2.91,.39*amount,gold) end
        end
        if launch>.05 and f<.8 then
            local mouth=top+axis*(.33+1.04*launch)
            local spread=wide*(.43+1.76*f)
            for j=-1,1,2 do
                local bend=tangent*spread*j
                cubic(s,"ThermalAir",mouth+up*spread,mouth+bend*1.32+up*spread-axis*.45,
                    mouth+bend*1.45-up*spread*.66,mouth-up*.69*spread,
                    .127+.104*n,.016,core,amber,launch*amount*.68,true)
            end
        end
    end
    if heavy and not close and clock<release+.062 then
        local delay=release
        local load=1-smooth((clock-delay*.78)/.021)
        local flash=smooth((clock-delay*.91)/.014)*(1-smooth((clock-delay-.024)/.038))
        local spark=c+nx*.085
        local spread=tangent*(.431+.738*load)*strength
        line(s,"RailFlash",spark-spread,spark+spread,.052+.136*load,core,1-.876*load)
        if load>.01 then
            line(s,"WallPress",p+nx*.124,spark,.271*strength*load,copper,.27+.71*(1-load))
        end
        if flash>.025 then
            local across=V(axis.Z,0,-axis.X)
            for j=-1,1,2 do
                local side=across*j
                local tip=spark+axis*(.19+2.44*smooth((clock-release)/.048))*strength
                local cut=tip+side*(.332+.29*n)
                line(s,"RailFlash",spark+side*.153,cut,.063+.082*flash,white,1-.836*flash)
                local slip=cut-axis*(.27+.406*flash)
                line(s,"RailSpark",slip,slip+side*.383-axis*.96,.063+.13*flash,amber,1-.861*flash)
            end
        end
    end
    -- A separate jet starts at the impact, travels along the exit vector,
    -- then tears sideways. The main trail never reaches into the next leg.
    if heavy and clock<release+.098 and not close then
        local f=sat((clock-release)/.098)
        local shoot=smooth((clock-release)/max(.005,.54*release))
        local burst=sin(pi*f)^.71
        local outward=V(axis.Z,0,-axis.X)
        local contact=c+nx*.102
        local distance=(.153+shoot*(1.14+.834*n)*(.85+.292*burst))*strength
        local endAt=contact+axis*distance
        local cleave=(.16+.66*shoot)*strength
        line(s,"WallVent",contact,endAt,(.09+.207*burst)*strength,ember,1-.921*burst)
        -- Both arms touch the same rail point. The incoming arm cools
        -- while a fresh edge unzips along the reflected trajectory.
        if clock>release and not Display.reduce then
            local cinder=1-smooth((clock-release)/(.062+.011*n))
            local extent=min(e.reach*s.field.scale,(1.43+.54*n)*strength)
            local joint=contact+up*.18
            local foot=joint-from*extent*cinder
            line(s,"SpentFire",foot,joint,.114*strength,dark,1-.86*cinder)
            local ret=endAt+up*.16+axis*strength*.55*burst
            cubic(s,"ReboundCut",joint,joint+axis*.47+nx*.22,ret-axis*.27+up*.12,ret,
                (.088+(.142+.037*n)*burst)*strength,.016,white,lemon,.97*burst,true)
            if not small and n>1 then
                -- The old leg sheds a short cooling splinter. A second and
                -- third spark run down the reflected leg as it accelerates.
                for j=1,n do
                    local u=sat((clock-release-.003*(j-1))/(.048+.005*j))
                    local drift=outward*((j%2==0 and 1 or -1)*strength*(.11+.31*u))
                    local pin=joint+axis*(distance*(.12+.77*u))+drift
                    local glow=sin(pi*u)
                    if glow>.04 then
                        line(s,"HeatNeedle",pin-axis*(.21+.52*glow),pin,
                            .079+.059*glow,j==1 and core or gold,1-.91*glow)
                    end
                end
            end
            if not small then
                local peel=joint-from*extent*.37+nx*.16
                cubic(s,"SplitFlame",foot,peel,contact+nx*.14,joint,
                    .146*strength,.024,red,gold,.82*cinder)
            end
        end
        if not small and not Display.reduce then
            for j=-1,1,2 do
                local turn=outward*j*cleave
                local tip=endAt+turn*(1.29-.49*burst)+up*(.19+.24*f*j)
                local coal=contact+axis*distance*.23+turn*.45
                cubic(s,"JetCrest",contact,coal+turn,endAt-axis*distance*.39+turn*.29,tip,
                    (.23+.064*n)*burst+.017,.017,n==3 and white or lemon,copper,.89*burst,true)
                line(s,"WallShred",coal,tip,.079*strength,lemon,1-.9*burst)
            end
        end
    end
    local burstTime=heavy and (close and 0 or release+.073) or .169
    if not e.solar and k>=2 and clock<burstTime and (not heavy or clock>=release) then
        local lag=release
        local push=sat((clock-lag)/(burstTime-lag))
        local lateral=V(axis.Z,0,-axis.X)
        local power=(1-push)^1.35*(heavy and launch or 1)
        local width=strength*(.53+1.41*sin(pi*push))
        local pad=c+nx*.093
        local kick=pad+axis*(strength*(.14+(2.48+.37*n)*smooth(push*1.58)))
        line(s,"BurnGroove",pad-tangent*width,pad+tangent*width,.301*strength,copper,.186+.784*push)
        line(s,"RailFlash",pad,kick,.039+.227*power,ember,.174+.812*push)
        for j=-1,1,2 do
            local fin=lateral*j*strength
            local slice=kick+fin*(.59+1.49*push)+up*(.21+.16*j)*sin(push*pi)
            line(s,"RailSpark",slice-axis*(.917*power),slice,.05+.117*power,ember,.13+.833*push)
            if not small then
                if heavy and not Display.reduce then
                    local foot=V(pad.X,s.field.y+.064,pad.Z)
                    local skid=foot+axis*(strength*(.53+(1.49+.81*n)*push))+fin*(.24+.48*push)
                    line(s,"HotCrack",foot+fin*.39,skid,.06+.096*power,copper,1-.78*power)
                    line(s,"SunFleck",skid,skid+axis*.37+up*.19,.093,core,1-.91*power)
                end
                cubic(s,"RailFlare",pad,pad+fin*1.67+up*.291,kick+fin*.694,slice,
                    (.17+.15*n)*power,.012,ember,red,.946*power,n>=2)
            end
        end
        if n==3 and not small then
            local z=V(pad.X,s.field.y+.06,pad.Z)
            fan(s,"LastRail",z,nx,tangent,1.4+3.69*push,push,.93*power)
            haze(s,pad,4.18,.47*power,lemon)
        end
    end
    -- The incoming flame stays pinned to this rail after the projectile
    -- leaves. Shrink back along its own leg, never through the previous wall.
    if q<1 then
        local tail=p-from*(e.reach*s.field.scale*(1-smooth(q*(heavy and 1.14 or 1))))
        local vel=tail-p
        if vel.Magnitude>.064 then
            cubic(s,"BankTrace",p,p+vel*.27,p+vel*.73+up*.18,tail,
                strength*(heavy and .312 or .64)*(1-q),.016,ember,copper,(1-q)*.86,true)
            line(s,"SpentFire",p,tail,strength*.121*(1-q),gold,.19+.81*q)
        end
        local expansion=1-(1-wave)^3
        local front=p+axis*(.098+1.29*expansion)
        if not heavy or launch>.01 then
            line(s,"BankEject",c+nx*.045,front,.38*strength*(1-q),lemon,.13+.84*q)
            fan(s,"BankWave",c+nx*.027,nx,tangent,strength*(.43+2.54*expansion),wave,.91*(1-wave))
            if not small then
                fan(s,"WallEcho",base,nx,tangent,strength*(.33+3.28*expansion),wave,.76*(1-wave))
            end
        end
    end
    if a<1 then
        local bloom=sin(pi*(.22+.78*a))*(heavy and .68 or 1)
        local bar=tangent*strength*(.52+1.14*bloom)
        local lip=c+nx*.091
        line(s,"RailCompression",lip-bar,lip+bar,((heavy and .064 or .154)+.39*bloom)*strength,amber,.051+.89*a)
        for j=-1,1,2 do
            local side=tangent*j
            local z=lip+side*strength*(.7+1.98*ease)
            local height=up*(.42+.68*bloom)
            cubic(s,"RailBurst",lip,lip+side*.47+height,z-side*.531+height*.52,z,
                ((heavy and .087 or .28)+.45*bloom)*strength,.014,heavy and amber or white,red,1-a,true)
            if not small then
                local root=lip+height*.28
                local whip=axis*(.337+3.74*ease)*strength*(heavy and launch or 1)
                cubic(s,"FlashVein",root,root+whip*.26+side*1.41*bloom,root+whip*.79+side*.31,root+whip,
                    .32*strength,.02,lemon,copper,(1-a)*(heavy and launch or 1))
            end
        end
        line(s,"FireFlash",c+up*strength,c-up*strength,(heavy and .134 or .289)*strength,core,.125+.861*a)
        if item.flash and Display.peak>0 then
            haze(s,c,3.88*strength,(heavy and .27 or .54)*(1-a),amber)
            flare(s,c+nx*.14,up,tangent,1.49*strength*bloom,1-min(1,Display.peak)*(1-a))
        end
    end
    for j=1,small and 4 or 9 do
        local life=.139+.155*((j*.618)%1)
        local u=t/life
        if u<1 then
            local dir=tangent*cos(2.4*j)*1.41+nx*(.32+.48*sin(j)^2)+up*(sin(2.4*j)*.963+.39)
            local pos=c+dir*strength*(.17+2.03*(1-(1-u)^2))-up*(.87*u*u)
            line(s,"WallSpit",pos,pos+dir*(.36-.31*u),.12*(1-.77*u),j%3==0 and white or ember,u*.94)
            if j%4==0 and not small then flare(s,pos,up,tangent,.221*(1-u),u) end
        end
    end
    if t<.284 then
        local t0=min(1,t/.284+(close and .39 or 0))
        local p0=c+nx*.102+up*.089
        local size=(1-t0)^1.53*strength*(heavy and .69 or 1)
        bead(s,"BankStar",p0,.389*size+.046,lemon,t0*.96)
        flare(s,p0,nx,tangent,.846*size,t0)
        local q0=p0+axis*strength*min(1.71,31*t)
        line(s,"BankStar",p0,q0,.119*size+.018,core,sat(t0*2.56))
        if not small then
            for i=1,4 do
                local v=p0-from*e.reach*s.field.scale*(i/5)
                local drift=tangent*(sin(i*6.8)*t0*.37)+up*t0*.55
                bead(s,"Plasma",v+drift,.044+.158*size,amber,t0)
            end
        end
    end
    -- Four pieces of the cool shell peel away along the wall at launch.
    -- Their local velocity opposes the new shot. No artificial tracer
    -- connects the two trajectories at a sharp corner.
    if heavy and not close and not Display.reduce and t>=release and t<release+.164 then
        local u=(t-release)/.164
        local roll=1-(1-u)^2
        for j=1,small and 2 or 4 do
            local flank=tangent*(j%2==0 and 1 or -1)
            local spread=flank*(.91+.43*j)+nx*(.28+.52*sin(j*3.86)^2)+up*(.26+.37*j)
            local peel=c+spread*(.21+strength*roll)-up*u*u*.66
            local edge=peel+flank*.32+up*(.27*cos(j+u*6))
            line(s,"WallPeel",peel,edge,.143*(1-u)+.033,copper,.124+.83*u)
            line(s,"WallPeel",edge,edge+flank*.147-up*.069,.073*(1-u)+.01,lemon,.18+.8*u)
        end
    end
    if heavy and t<.406 then
        local u=sat(t/.406)
        local spread=.42+smooth(u*4.7)*(.87+.485*n)
        for j=-1,1,2 do
            local start=base+nx*.101
            local branch=start+tangent*(j*spread*.48)+nx*(.061+.185*abs(sin(4.71*j+.72*n)))
            local out=start+tangent*(j*spread)+nx*.207
            line(s,"RailCrust",start,branch,.207,dark,.34+.66*u,true,.046)
            line(s,"RailMelt",start+up*.041,branch+up*.041,.116,ember,.071+.929*smooth(u*1.39),true,.032)
            line(s,"RailMelt",branch,out,.078,copper,.41+.59*u,true,.031)
        end
    end
    local h=smooth(t/.482)
    local w=strength*(1.22+.71*h)
    line(s,"RailScorch",base-tangent*w+nx*.08,base+tangent*w+nx*.08,.297,dark,.372+.619*h,true,.027)
    if h<.84 then line(s,"Smoulder",base-tangent*w*.74+nx*.11+up*.027,base+tangent*w*.74+nx*.11+up*.027,.096,copper,.27+.84*h) end
end
-- The first flash is on the incoming side of the target. Secondary jets
-- travel through it, then fan out behind the silhouette, leaving a quiet centre.
-- A torn, grazing front moves over the floor after the contact flash.
-- The trailing gas stalls as the leading coals cool and lift.
local function fireFront(s,base,axis,side,u,radius,final)
    if u<0 or u>=1 or Display.reduce or s.seeds.light then return end
    local count=final and 9 or 6
    for j=1,count do
        local seed=j*2.39996
        local phi=seed+.163*sin(seed*2.39)
        local v=axis*cos(phi)+side*sin(phi)
        local z=side*cos(phi)-axis*sin(phi)
        local life=sat((u-.103*sin(j)^2)/.892)
        local flare=sin(pi*life)^.72
        if flare>.04 then
            local fly=1-(1-life)^3
            local reach=radius*(.72+.151*sin(seed*2.63)+.16*cos(phi))
            local toe=base+v*(reach*(.28+.72*fly))+up*.083
            local root=toe-v*(reach*(.14+.24*flare))+z*(.29*sin(seed))
            local fold=z*(.26+.08*sin(life*8+j))
            local crest=toe+fold+up*((.196+.39*sin(j)^2)*flare)
            local goldAt=core:Lerp(copper,smooth(life*1.15))
            line(s,"PyreCoals",root,toe,.096+.34*flare,dark,1-.74*flare)
            line(s,"SunFlame",toe-fold*.46,crest,.037+.131*flare,goldAt,1-.935*flare)
            if final or j%2==1 then
                cubic(s,"FlameHem",root,root+up*.39-fold,crest-v*.53+fold,crest+up*.36,
                    (.38+.16*sin(j))*flare,.012,goldAt,red,.814*flare)
            end
        end
    end
end
local function detonate(s,item,t,body,axis,side,r,k,hot)
    local e=item.e
    local light=s.seeds.light
    local heavy=(k==3 or hot) and not (e.solar or e.blocked or e.aegis)
    local radius=C.radius*s.field.scale
    local entry=item.touch or body
    local direct=e.direct and not (e.blocked or e.aegis)
    local energy=(e.solar and .64 or (e.blocked or e.aegis) and .56 or 1)
    local power=r*energy*(heavy and e.direct and not hot and 1.154 or 1)
    local rim=entry-axis*.139+up*.138
    if heavy and direct and t>.088 and t<.404 then
        fireFront(s,V(body.X,s.field.y+.046,body.Z),axis,side,(t-.088)/.316,3.82*energy,false)
    end
    -- A distinct comic squash mark on the incoming side. It goes dark
    -- while the exit opens, so a straight charged hit has two legible beats.
    if direct and not e.solar and t<.123 then
        local f=sat(t/.123)
        local envelope=1-smooth((f-.193)/.71)
        local w=power*(.51+.88*smooth((f+.167)/.72))
        local focus=rim-axis*.113
        if not Display.reduce then
            for j=-1,1,2 do
                local turn=side*j
                local lip=focus+turn*w*.78+up*(w*.175)
                local tip=lip-axis*w*(.61-.19*j)+turn*w*(.44+.13*j)+up*(w*(.49+.33*j))
                line(s,"CharLine",lip,tip,.194*envelope+.018,red,1-.91*envelope)
                line(s,"ShellFlint",lip+up*.058,tip+up*.079,.103*envelope+.014,core,1-.91*envelope)
            end
        end
        if heavy and not Display.reduce and t<.074 then
            local pop=sat(t/.074)
            local size=power*(.56+.579*(1-(1-pop)^3))
            local gain=1-smooth((pop-.25)/.75)
            for i=0,(light and 3 or 6) do
                local phi=2.39996*i+.19
                local direction=side*cos(phi)+axis*sin(phi)
                local tip=focus+direction*size*(1.32+.382*cos(phi*3))+up*size*.19
                local start=focus+direction*size*(.26+.24*pop)
                line(s,"SunFleck",start,tip,(.08+.197*gain)*size,lemon,1-.947*gain)
            end
            haze(s,focus,size*3.84,.478*gain,amber)
        end
        if not heavy and k==1 then
            bead(s,"SunFleck",focus,.623*power*(1-.7*f),lemon,.08+.92*f)
        elseif heavy and item.flash then
            line(s,"DeepStrike",focus-up*.49*w,focus+up*1.18*w,.64*power*envelope+.02,core,1-.845*envelope)
        end
    end
    -- The initial crack hugs the entry side. A second pressure front
    -- starts behind the target, on the low wave of the breach recording.
    if direct and not e.solar then
        local late=heavy
        local delay=heavy and .093 or .024
        local u=sat((t-delay)/(late and .32 or .174))
        if u>0 and u<1 then
            local drift=(1-(1-u)^3)
            local bright=sin(pi*math.sqrt(u))
            local tip=late and body+axis*(radius*.87) or rim
            local w=power*(.41+drift*(late and 2.52 or 1.3))
            for j=-1,1,2 do
                local cross=side*j
                local endAt=tip+cross*w+axis*w*(late and .97 or -.32)+up*(.19+.39*u)
                local turn=tip+cross*w*.7+up*(.65*bright)
                line(s,"ImpactSliver",turn,endAt,.123*power+.01,hot and white or gold,1-.82*bright)
                cubic(s,"BlastTongue",tip,turn,endAt+up*.39-cross*.11,endAt,
                    power*(late and .671 or .395),.02,hot and white or lemon,red,.94*bright)
            end
        end
    end
    -- Anchor the first flare on the near side of the target. A fan and a
    -- broken radial wave radiate from the same point before the exit opens.
    if direct and heavy and not (e.blocked or e.aegis) then
        local f=sat(t/.139)
        local ignite=1-smooth((t-.019)/.047)
        local shock=1-(1-f)^3.63
        local center=entry+up*.205+axis*(power*.079)
        local amount=Display.reduce and .41 or min(1,Display.peak)
        if ignite>.01 then
            local w=power*(.82+.405*shock)
            local pose=CFrame.lookAt(center,center+axis)
            dot(s,"FusionBlaze",pose,V(1.64*w,1.51*w,1.03*w),gold,1-.81*ignite*amount)
            dot(s,"FusionSpark",pose*F(0,.19*w,.25*w),V(1.14*w,1.07*w,1.13*w),white,1-.968*ignite*amount)
            haze(s,center,w*3.68,.42*ignite*amount,lemon)
            -- Keep the flash at the point of entry, not in the middle of
            -- the target. A short fan recoils against the shot direction.
            for j=1,light and 3 or 7 do
                local a=j*2.4+e.id*.81
                local spoke=side*cos(a)+up*sin(a)
                local aim=spoke*(.76+.42*sin(4.76*j)^2)-axis*(.19+.31*shock)
                local tip=center+aim*w*(.44+1.59*shock)
                line(s,"BoreFlash",tip-aim*w*(.19+.56*ignite),tip,
                    (.05+.055*ignite)*w,j%3==0 and gold or core,1-.95*ignite*amount)
            end
            for j=-1,1,2 do
                local away=side*j
                local root=center-away*.11*power
                local tip=center+away*w*(.91+shock*.73)+up*(.36+.19*j)*shock
                cubic(s,"PressureArc",root,root+away*.47*w-axis*.24*w,
                    tip-axis*.39*w,tip+axis*.58*w,
                    power*(.31+.41*ignite),.023,white,gold,ignite*amount,true)
            end
        end
        if t>=.039 and t<.315 then
            local v=(t-.039)/.276
            local out=1-(1-v)^3
            local fire=sin(pi*sat(v*1.83))^.71
            local foot=V(entry.X,s.field.y+.162,entry.Z)+axis*power*.23
            local n=light and 7 or 13
            for j=1,n do
                local a=j*2.4+e.id*.115
                local polar=side*cos(a)+axis*sin(a)
                local drift=side*sin(a)-axis*cos(a)
                local reach=power*(.29+out*(1.12+1.75*cos(j*3.43)^2))
                local vel=polar*(.42+.32*out)+axis*(.51+.314*out)+up*(.35+.82*sin(j*2.88)^2)
                local spark=entry+up*.19+vel*reach-up*(v*v*1.52)
                local heat=1-smooth((v-.135)/.815)
                local w=(.081+.109*cos(a)^2)*power
                line(s,"WhiteEmber",spark-vel*(.07+.49*heat),spark,w, j%3==0 and core or gold,1-heat*amount)
                if not light and j%3==0 then flare(s,spark,drift,up,.113+.221*heat,1-heat*amount) end
                if fire>.05 then
                    local edge=foot+polar*(.26+out*power*2.24)
                    line(s,"HotPool",edge-drift*.33,edge+drift*.336,.066+.116*fire,
                        amber,1-.758*fire*amount)
                end
            end
        end
    end
    if direct and t<(heavy and .098 or .134) then
        local f=t/(heavy and .098 or .134)
        local gain=1-f
        local front=rim-axis*.124*power
        local d=.19+.57*power*gain
        -- Flatten the hot mark onto the impact face. Keep the target's
        -- expression visible between the puncture and the venting flame.
        local tangent=side*.77+up*.63
        line(s,"EntryCore",front-tangent*.76*d,front+tangent*.76*d,.31*d,core,.04+.91*f)
        if not light then
            local cut=side*.63-up*.77
            line(s,"ImpactLens",front-cut*d*.73,front+cut*d,.17*d,amber,.114+.84*f)
            flare(s,front+up*.098,axis,tangent,(.28+.28*sin(pi*f))*power,.22+.76*f)
        end
        for j=-1,1,2 do
            local blade=side*j
            local start=front+blade*d*.19
            local tip=front+blade*power*(1.04+1.12*smooth(f))+up*power*(.374+.25*j)-axis*power*.5
            cubic(s,"ContactPeel",start,start+blade*power*.9-axis*power*.81,
                tip+axis*.154+up*.254,tip,.34*power*gain+.024,.02,white,copper,gain,true)
        end
    end
    local exit=direct and body+axis*radius*(heavy and .69 or .47)+up*.235 or body
    if heavy and t>=.024 and t<.223 and direct then
        -- Sweep from the exact contact to the far side before venting.
        -- A bore is a visual streak, never a second projectile or hit test.
        local v=sat((t-.024)/.036)
        local u=sat((t-.060)/.163)
        local banks=min(3,e.banks or 0)
        local jet=1-(1-sat(u*3.22))^3
        local reach=(2.98+.67*banks+(hot and .82 or 0))*power
        local back=exit+axis*reach*jet+up*(.22+.45*u)
        local endAt=rim+(back-rim)*smooth(v)
        local flareAt=smooth(v)*(1-smooth((u-.232)/.71))
        local size=(.52+.055*banks)*power*flareAt
        local start=rim+(exit-rim)*smooth(u*1.83)
        if size>.004 then
            line(s,"Plasma",start,endAt,size*.58+.019,core,.066+.92*u)
            cubic(s,"JetThrough",start,start+axis*power*.49+up*.24,endAt-axis*power*.43+side*.12,endAt,
                size+.012,.02,white,gold,flareAt,true)
        end
        if v>=.99 then
            haze(s,exit,3.21*power,.328*flareAt,amber)
            local ring=smooth(u/.51)
            local wide=power*(.17+1.17*ring)
            local root=exit+axis*(.12+ring*power*.52)
            for j=-1,1,2 do
                local d=side*j
                local branch=d*wide
                local bend=back-axis*reach*.316*jet+branch*.93
                local tip=back+branch*.31
                line(s,"BoreFlash",root+branch*.39,bend,.079*power*flareAt+.012,j==1 and gold or white,1-.83*flareAt)
                if not light and not Display.reduce then
                    cubic(s,"ExitWake",exit+d*.23,root+branch*1.74+up*.84,bend,tip,
                        size*.62+.02,.009,lemon,copper,.86*flareAt,true)
                    local lip=root+branch*1.53
                    cubic(s,"BoreCrescent",root+up*wide,lip+up*wide,lip-up*wide,root-up*wide,
                        .148*power*flareAt+.016,.016,core,red,flareAt*(1-ring*.71),true)
                    local spark=bend+branch*u+up*u*1.27
                    line(s,"ImpactSliver",spark-axis*power*.61,spark,.084*power,amber,1-.91*flareAt)
                end
            end
        end
    end
    -- The pressure front has a short, bright leading edge. It goes through
    -- the target rather than forming an evenly spaced wreath around its face.
    if heavy and direct and t>=.034 and t<.127 then
        local f=sat((t-.034)/.093)
        local bloom=1-(1-f)^3
        local gain=(1-f)^1.82
        local w=power*(.37+bloom*2.15)
        local fork=side*.84+up*.54
        local flash=entry+axis*(.41*power)+up*.32
        line(s,"SunThread",flash-fork*w*.63,flash+fork*w,.058+.21*gain,white,.079+.91*f)
        if not light then
            haze(s,flash,2.43+1.58*bloom,.54*gain,lemon)
            for j=-1,1,2 do
                local arm=side*j*w
                local foot=exit+axis*power*(.2+3.51*bloom)+arm*.39
                line(s,"WhiteLance",flash,foot,.048+.108*gain,lemon,.159+.84*f)
                cubic(s,"BowJet",flash,flash+arm*.369+up*.94,foot-arm*.65,foot+arm*.44,
                    gain*.33*power+.013,.022,core,copper,.76*gain,true)
            end
        end
    end
    local delay=e.solar and .017 or heavy and .078 or .025
    local span=e.solar and .156 or heavy and .301 or k==2 and .228 or .149
    local f=(t-delay)/span
    if f>=0 and f<1 then
        local count=light and 4 or e.solar and 4 or heavy and 7 or k==2 and 6 or 5
        local swell=(1-(1-f)^3)
        local rad=power*(.43+(heavy and 2.13 or 1.54)*swell)
        local origin=direct and (heavy and body+axis*radius*(.29+.84*swell)+up*.126 or body+up*.16) or body+up*.13
        local lift=up*power*(.091+.406*f)
        if heavy then
            -- One expanding front, then two torn arcs travelling sideways
            -- past the silhouette. Always keep a solid accent on low settings.
            local u=sat(f*1.72)
            local gain=1-smooth(u)
            local roll=1-(1-u)^3
            local hub=origin+axis*power*(.28+.53*roll)
            local wing=power*(.43+(hot and 3.36 or 2.96)*roll)
            if gain>.01 then
                for j=-1,1,2 do
                    local v=side*j
                    local knee=hub+v*wing+up*.07
                    local root=hub+v*(wing*.27)+axis*power*.143
                    local lip=knee-axis*power*(.32+.44*roll)-up*.183
                    line(s,"BlastFront",root,knee,power*(.16+.263*gain),
                        j==1 and gold or amber,1-.92*gain)
                    local stem=root+axis*(.19*power)
                    local cap=stem+axis*power*(.16+.67*roll)+v*power*(.32+.24*roll)
                    line(s,"FusingGas",stem-v*.23,cap,power*(.26+.53*gain),copper,1-.58*gain)
                    if not light then
                        local sweep=v*power*(.19+.17*roll)
                        local spark=cap+axis*power*.28+sweep
                        flare(s,spark,up,v,power*(.14+.23*gain),1-.92*gain)
                    end
                    cubic(s,"PressureRoll",root,root+v*wing*.71+axis*power*1.36,
                        knee+axis*power*.61+up*.53,lip,power*(.34+.62*gain),.026,
                        core,copper,.96*gain,true)
                    if not light then
                        local cap=knee+up*power*.48
                        cubic(s,"EmberRoll",knee,cap+axis*power*.54,
                            cap+v*power*.61,lip+v*power*.27,.56*power,.015,
                            amber,red,.94*gain)
                    end
                end
                haze(s,hub,power*(2.64+2.69*roll),gain*.491,amber)
            end
        end
        -- The first diffuse shock unfolds behind the shoulders. Carry
        -- one bright centre and a rolling edge, then let the sparks separate.
        if direct and heavy and f<.72 then
            local f0=f/.72
            local edge=1-(1-f0)^3
            local fill=(.33+.67*smooth(f0/.184))*(1-smooth((f0-.19)/.81))
            local w=power*(.55+1.73*edge)
            local pivot=exit+axis*power*(.18+.94*edge)+up*power*(.16+.52*f0)
            local v=side*w
            local gain=(Display.reduce and .34 or 1)*fill
            local focus=CFrame.lookAt(pivot,pivot+axis)
            dot(s,"FusionBlaze",focus,V(w*1.42,w*1.12,w*(1.31+1.09*edge)),amber,1-.417*gain)
            dot(s,"FusionSpark",focus*F(0,-w*.11,w*.24),V(w*1.13,w*.71,w*1.98),lemon,1-.651*gain)
            haze(s,pivot,w*3.73,gain*.47,gold)
            for j=-1,1,2 do
                local wing=v*j
                local outer=pivot+wing*(.91+.24*f0)-axis*w*.41
                local crest=pivot+wing*.52+axis*w*(1.36-.49*f0)+up*w*(.36+.13*j)
                if not light and not Display.reduce and not (e.blocked or e.aegis) then
                    local peel=sat((f0-.046*(1+j))/.88)
                    local roll=sin(pi*peel)
                    local tip=exit+axis*power*(1.24+4.71*edge)+wing*(.36+1.27*peel)+up*w*(.21+.79*roll)
                    local cut=exit:Lerp(tip,.32+.51*peel)-wing*(.31*roll)
                    line(s,"ImpactSliver",cut,tip,power*(.11+.152*roll),core,1-.93*roll)
                    cubic(s,"BurstTear",exit+wing*.11,crest+up*w*.32,tip-wing*.78-axis*power*.5,tip,
                        (.29+.32*roll)*w,.017,lemon,red,.92*roll)
                end
                cubic(s,"BlastTongue",pivot-wing*.07,crest+up*w*.37,outer+axis*w*.49,outer,
                    w*.845,.043,j==1 and white or lemon,copper,.96*gain,true)
                if not light then
                    local endAt=outer-wing*.176-axis*w*.36+up*w*.223
                    cubic(s,"EmberRoll",crest,crest+wing*1.05,outer-up*w*.52,endAt,
                        w*.573,.025,amber,red,gain*.798)
                end
            end
        end
        -- White ignition travels from the point of entry. The second,
        -- amber volume clears the victim's shoulders and tears downrange.
        if heavy and direct and f<.79 then
            local time=sat(f/.79)
            local pulse=smooth(time*5.9)*(1-smooth((time-.19)/.81))
            local pass=smooth((time+.036)*2.88)
            local width=power*(.5+pass*(hot and 1.03 or .77))
            local head=exit+axis*(power*(.26+1.96*swell))+up*(.073+.357*swell)
            if not Display.reduce and not (e.blocked or e.aegis) then
                -- A directional spray separates from the core. Its needles
                -- contract into gold motes as the fan loses speed.
                for j=1,light and 5 or 11 do
                    local h=e.id*.982+j*2.4
                    local v=sat(f*1.39-.085*(1+cos(h)))
                    local reach=1-(1-v)^3
                    local direction=axis*(1.64+2.47*sin(h*5.17)^2)+side*(3.17*cos(h))
                        +up*(.37+1.22*sin(h))
                    local pos=exit+direction*(power*reach)
                    local dy=up*(.53*power*v*v)
                    local pin=pos-dy
                    local span=power*(.40-.34*v)*sin(pi*sat(v*2.11))
                    line(s,"ExitShard",pin-direction*span,pin,(.112+.036*sin(h))*power,
                        j%2==0 and amber or copper,.073+.922*v*v)
                    if not light and v>.16 and v<.994 and j%2==1 then
                        local arm=power*.23*sin(pi*v)^.66
                        line(s,"StarTine",pin-side*arm,pin+side*arm,.073*power,core,.12+.78*v*v)
                        line(s,"StarTine",pin-axis*arm,pin+axis*arm,.049*power,gold,.09+.81*v*v)
                    end
                end
            end
            local roll=CFrame.lookAt(head,head+axis)
            local hotAlpha=1-.19*pulse
            dot(s,"PressureFire",roll,V(1.52*width,1.28*width,1.93*width),amber,hotAlpha)
            dot(s,"BreachHeat",roll*F(0,.096,.23*width),V(.84*width,.86*width,1.62*width),lemon,1-.48*pulse)
            if not light then
                local front=exit+axis*(.18+pass*.74*power)
                haze(s,head,4.16*width,.41*pulse,gold)
                if f<.32 and not Display.reduce then
                    local glare=1-smooth(f/.32)
                    dot(s,"ContactHeat",CFrame.lookAt(front,front+axis),
                        V(width*1.49,width*1.24,.73*width),core,1-.43*glare)
                end
                -- Split the pressure cone into tapered, offset tongues. The two
                -- transparent volumes above provide only diffuse light behind them.
                for j=1,7 do
                    local seed=e.id*.891+j*4.07
                    local flip=sin(seed)
                    local height=.18+.77*sin(2.87*j+e.id)^2
                    local reach=(.71+.37*cos(4.3*j))*width
                    local wing=head+side*(flip*reach*(.8+time))+axis*reach*(.53+height*.47)
                    wing=wing+up*width*(height-.37)*(.46+time)
                    local a=head-axis*width*(.46+.24*height)+side*width*.21*flip
                    local turn=side*(.43*flip*width)+axis*(.11*width)+up*(.49*height)
                    local b=a:Lerp(wing,.53)+turn*.69
                    local thickness=(.32+.23*height)*width*(1-.69*time)
                    line(s,"SearingGust",a,b,thickness,j%2==0 and amber or gold,1-.81*pulse)
                    line(s,"SearingGust",b,wing,.38*thickness,j%2==0 and copper or core,1-.94*pulse)
                    if j%2==1 then
                        local tip=wing+turn*.61+axis*.46
                        cubic(s,"BurstTear",a,b+turn*.47,wing-turn*.27,tip,
                            thickness*.98,.018,lemon,copper,pulse,true)
                        local ember=tip+axis*(.3+.78*time)+side*(.51+time)*flip
                        flare(s,ember,side,up,.102+.297*pulse,.97-.88*pulse)
                    end
                end
            end
        end
        local shade=1-smooth((f-.29)/.68)
        for j=1,count do
            local seed=e.id*.784+j*5.537
            local phi=e.id*.713+j*(2*pi/count)+.32*sin(7*j+seed)
            local lag=heavy and (.048+.042*cos(seed*1.619)) or 0
            local advance=sat((f-lag)*(1.19+.239*sin(seed)))
            local ignition=heavy and smooth((f-lag)/.082) or 1
            local size=(.73+.34*sin(seed))*(1-smooth((advance-.26)/.74))
            local v=side*cos(phi)+axis*sin(phi)
            local turn=side*sin(phi)-axis*cos(phi)
            local h=.11+.66*sin(j*2.74+e.id)^2
            local jet=v*(.84+.356*cos(seed))+axis*(direct and (heavy and .631 or .314) or .09)+up*h*.71
            if heavy and direct then
                -- Broken spray with one long spine, short hot flanks and
                -- sparse embers, rather than an evenly spaced circle.
                local a=j==1 and 0 or sin(7.23*j+e.id*.62)
                local length=j==1 and 1.65 or .372+.947*cos(seed*1.43)^2
                jet=axis*length+side*(a*(1.16+.61*cos(seed)))+up*(.16+.39*h)
                turn=side*(a*.61-.15)+axis*.16
            end
            local extent=heavy and (.602+.197*sin(seed*1.93)+.211*sin(3.79*seed)^2) or 1
            jet=jet*extent
            local start=origin+jet*(.23+.59*rad*f)+lift
            local peak=origin+jet*(.52+rad*(.88+.38*h))+lift+turn*rad*.31
            local tip=peak+turn*rad*.185+up*(.16*rad+.19*f)+axis*rad*(.06+.46*sin(seed))
            local hook=turn*(.43+.28*sin(4*f+phi))*rad+up*rad*(heavy and .34 or .68)
            local width=power*(.324+.272*h)*(.92+.216*sin(9*f+j))*size+.012
            if heavy then
                -- Curl back into the slipstream. Shed the point early and expose the face.
                tip=tip+turn*(.271+advance*.84)*power-axis*advance*advance*power*.71
                hook=hook+turn*(sin(seed+f*7.138)*.61)
                width=width*(1.08+.37*cos(j*2.5))
                if not light and advance>.034 and advance<.84 then
                    local z=tip+jet*advance*power*.812
                    local q=sin(pi*advance)
                    line(s,"Kindle",z,z+jet*(.129+.342*q),.054+.086*q,j%2==0 and lemon or amber,1-.88*q)
                end
            end
            local col=j%3==1 and core or j%3==2 and gold or amber
            if heavy then
                col=col:Lerp(copper,.53*smooth(advance))
                -- Curl up from a darker, wider base before breaking into
                -- streaks. Use the same local phase for charring and lift.
                local mid=start:Lerp(tip,.55)+turn*.28*width
                local fade=ignition*(1-smooth((advance-.19)/.68))
                line(s,"BlastVeil",start,mid,width*(1.31+.16*h),red,1-.57*fade)
                if j%2==0 then
                    line(s,"HeatNeedle",start+up*.21,mid+up*.19,width*.43,gold,1-.83*fade)
                end
            end
            cubic(s,"BlastTongue",start,start+(jet-turn*.54)*rad*.919+up*.263,tip-hook,tip,
                width,.022,col,j%3==1 and copper or red,ignition*.922*(1-advance*advance),j%3==1)
            if j%2==1 and not light and f>.047 then
                local p=peak-jet*.282
                cubic(s,"FlashCurl",p-jet*rad*.465,p+turn*rad*.483+up*.333,
                    p+hook*.84,p+up*.32+hook*.313,width*.508,.012,gold,red,.856*ignition*(1-advance*advance))
            end
            local flank=origin+jet*(.366+rad*(.49+.183*h))+lift
            local sweep=jet*.62+turn*(heavy and .52 or .07)
            line(s,"BlastFold",flank-sweep*width*.55,flank+sweep*width*1.16+up*.115,
                width*.56,j%2==1 and copper or amber,1-.77*ignition*(1-advance))
            if heavy and advance<.95 then
                local shard=flank+jet*(.15+2.1*swell)+turn*.61
                if not light and j%2==1 and not Display.reduce then
                    local pt=body+axis*power*(1.14+3.37*swell)+side*(sin(j*7.4)*power*(.94+2.9*swell))
                        +up*(.67+f*(2.53+.54*j)-4.76*f*f)
                    flare(s,pt,side,up,.183+.47*size,.051+.94*smooth(f*1.31))
                end
                line(s,"ImpactSliver",shard-jet*power*(.76-.67*f),shard,
                    .051+.16*size,j%3==1 and white or gold,.109+.871*advance)
            end
        end
        local floor=V(body.X,s.field.y+.208,body.Z)
        if heavy then
            -- The first, hottest pulse stays at the contact while the spray clears the target.
            if f<.354 and not light then
                local crest=1-smooth(f/.354)
                local contact=entry+axis*.179
                flare(s,contact,side,up,(.589+1.159*crest)*power,1-.959*crest)
                haze(s,contact,(2.91+2.73*f)*power,.429*crest,gold)
            end
            -- Broad transient wave, with no persistent area-of-effect indicator.
            local spread=(1-(1-f)^4)*power*(hot and 3.91 or 3.31)+.43
            local dim=.19+.809*smooth(f*1.46)
            for j=1,(light and 6 or 9) do
                local angle=j*2*pi/(light and 6 or 9)+.34*f
                local v=axis*cos(angle)+side*sin(angle)
                local cross=side*cos(angle)-axis*sin(angle)
                local center=floor+v*spread+axis*(power*.43*swell)
                local len=spread*(light and .442 or .326)*(1-f)
                line(s,"HotCrack",center-cross*len,center+cross*len,.126*(1-f)+.025,amber,dim)
                if not light and j%2==0 then
                    local foot=center+v*.272
                    cubic(s,"Aftershock",foot-cross*len,foot-cross*len*.44+v*len*.31,
                        foot+cross*len*.51+v*len*.25,foot+cross*len,.184*(1-f)+.012,.021,lemon,copper,1-dim)
                end
            end
            haze(s,origin,5.17*power,.46*shade,amber)
        end
    end
    -- Keep fragments in the original contact plane as the actor recoils.
    -- Four staggered four-point glints survive the exit plume.
    if heavy and direct and not (e.blocked or e.aegis or light or Display.reduce) and t>.044 and t<.373 then
        for j=1,4 do
            local u=sat((t-.044-.014*j)/(.196+.019*j))
            local v=1-(1-u)^3
            local spoke=side*(j%2==1 and -1 or 1)*(.42+.43*j)
            local anchor=entry+(spoke-axis*(.18+.44*sin(j*2)^2))*power*(.17+.89*v)
            local h=sin(pi*u)^.68
            local star=anchor+up*power*(.08+.23*cos(j)+.84*h-.46*u*u)
            if h>.05 then
                flare(s,star,side,up,power*(.16+.061*j)*h,.09+.86*u*u)
            end
        end
    end
    if not heavy or t<.081 then return end
    if t<.62 then
        local f=(t-.081)/.539
        local g=1-(1-f)^3
        local origin=body+axis*(.49*power)
        for j=1,light and 4 or 11 do
            local a=j*2.399+e.id*.619
            local vel=(side*sin(a)+axis*(.45+cos(a)))*(.55+.42*cos(2.39*j)^2)
            local p=origin+vel*power*(1.18+g*2.97)+up*(f*(2.61+cos(j)*1.42)-4.31*f*f)
            local q=p+vel*.24+up*.189
            line(s,"CharShard",p,q,.072+.082*(1-f),dark,.16+.839*f)
            if not light and j%2==0 then
                line(s,"CoalHeat",p,q,.059,amber,.12+.87*f)
                if f<.41 and j%4==0 then
                    flare(s,q,up,side,(.32+.115*cos(j))*(1-f),smooth(f/.41))
                end
            end
        end
        if not light and not Display.reduce then
            local ash=sin(pi*f)
            for j=-1,1,2 do
                local plume=origin+side*(.58*j+f*j)+axis*(.84+1.49*f)+up*(.31+1.48*f)
                haze(s,plume,1.73+2.0*f,.174*ash,rgb(89,46,35))
            end
        end
    end
    local dust=sat((t-.081)/1.044)
    if dust>=1 then return end
    local floor=V(body.X,s.field.y+.057,body.Z)
    -- Flecks lifted by the pressure front are short-lived. The actual
    -- fissures stay on the ground after the burst has retired.
    local rad=power*(.29+1.66*smooth(t/.241))
    dot(s,"ScorchedEarth",F(floor),V(1.52*rad,.024,1.37*rad),rgb(137,42,13),.68+.32*smooth(dust))
    for j=1,light and 4 or 8 do
        local v=axis*cos(2.401*j)+side*sin(2.401*j)
        local z=floor+v*rad*(.67+.48*sin(7*j+e.id)^2)+axis*.167
        line(s,"BurnFleck",z-v*.24,z,.086*power+.024,dark,.28+.72*smooth(dust),false,.028)
        if not light then
            local rise=(dust*(1.21+.39*cos(j*13))+.164*sin(j)^2)
            if rise<1 then
                local p=z+up*rise*(1.56+.96*sin(j)^2)+side*.184*sin(j*4+rise*6)
                line(s,"CoalSpark",p,p+v*.058+up*.135,.093*power*(1-rise)+.022,gold,.149+.85*rise)
            end
        end
    end
end
function FX.burst(s,item,t)
    local e=item.e
    local a=sat(t/min(item.life,.421))
    local cast=e.kind=="bloom"
    local hot=e.contact=="pierce"
    local bank=e.kind=="bank"
    local skid=e.kind=="emberSkid"
    local pos=item.port or point(s,e.x,e.y,e.kind=="hit" and 2.22 or 2.66)
    local axis=V(e.nx or 0,0,e.ny or 0)
    if axis.Magnitude<.01 then axis=V(1,0,0) end
    local side=V(-axis.Z,0,axis.X)
    local k,n=e.stage or 1,e.banks or 0
    local r=(.33+.145*k)*(hot and 1.31 or 1)*(1+.151*n)
    local light=s.seeds.light
    if e.kind=="wick" then
        local spark=pos-up*1.49
        for j=-1,1 do
            local d=side*(j*.72)+up*(1-.24*j*j)-axis*.32
            local p=spark+d*(.16+a*1.64)
            line(s,"Kindle",p,p+d*(.61-.5*a),.128*(1-a),j==0 and core or amber,a)
        end
        return
    end
    if bank then
        local normal=axis-V(e.inX,0,e.inY)
        if normal.Magnitude>.00001 then bankStrike(s,item,t,pos,axis,normal.Unit,k,n) end
        return
    end
    if skid then
        local foot=V(pos.X,s.field.y+.12,pos.Z)-axis*(C.radius*s.field.scale)
        local power=e.kickWall and .88+.171*k or .44+.51*e.force
        if a<.57 then
            fan(s,"SkidWave",foot,axis,side,power*(.42+2.85*(1-(1-a)^4)),a,.69*(1-a/.57))
        end
        for j=1,light and 4 or 9 do
            local d=axis*(.22+.27*cos(j*27)^2)+side*sin(j*27)+up*(.25+.64*sin(j*3.63)^2)
            local tip=foot+d*power*(.3+1.88*(1-(1-a)^2))-up*(a*a*.79)
            line(s,"BrakeSpark",tip,tip+d*.4*(1-a),.114*(1-.68*a),j%2==0 and lemon or copper,a)
        end
        return
    end
    if e.kind=="cinder" and e.blast>0 then
        ring(s,"BurstLimit",point(s,e.x,e.y,.103),e.blast*s.field.scale*(1-(1-a)^4),.114,amber,a,0,light and 10 or 20)
    end
    -- The plant has already moved at this point. Leave a short pair of
    -- cooling scrapes at the firing point along the actual kick direction.
    if cast and not e.solar and k>=2 and not Display.reduce and t<.205 then
        local floor=point(s,e.x,e.y,.086)
        local age=sat(t/.205)
        local gain=sin(pi*age)^.66
        local reach=cfg.shove[k]*s.field.scale*(1-(1-sat(t/cfg.kick[k]))^3)
        local from=s.actors and s.actors[e.seat]
        if from and from.now then
            local d=floor-from.now
            reach=min(reach,max(0,d.X*axis.X+d.Z*axis.Z))
        end
        if reach>.09 then
            for j=-1,1,2 do
                local step=floor+side*(j*.56)
                local endAt=step-axis*reach
                line(s,"ToeTrace",step,endAt,.143,dark,1-.62*gain,false,.046)
                line(s,"HotRim",step:Lerp(endAt,.43),endAt,.068,amber,1-.81*gain,false,.026)
                local c=endAt+up*.083
                local spark=c+side*j*(.37+.45*age)+axis*(.2+.84*age)+up*(.61*gain)
                line(s,"SunFleck",spark,spark+side*j*.184+up*.13,.086,lemon,1-.92*gain)
            end
        end
    end
    local puncture=e.direct and (hot or k==3) and not (e.solar or e.blocked or e.aegis)
    local phase=sat(t/(cast and .082 or puncture and .067 or .106))
    local swell=1-(1-phase)^3
    if phase<1 then
        local size=(1-phase*.84)*r*(puncture and .52 or 1)
        local flareP=item.touch or (pos+axis*(cast and .08 or .147))
        line(s,"FireFlash",flareP-axis*.52*size,flareP+axis*size*.82,size*.87,amber,phase*.814+.082)
        if item.flash and Display.peak>0 then
            local f=min(1,Display.peak)*(1-phase*.94)
            line(s,"SolarFlash",flareP-axis*.31*size,flareP+axis*.81*size,size*.476,white,1-f)
            haze(s,flareP,4.1*r,.492*(1-phase),amber)
        end
        if cast then
            local edge=pos+axis*r*.84*swell
            if k==3 and not e.solar then
                local release=sin(pi*phase)^.76
                local jet=pos+axis*r*(.38+3.59*swell)
                line(s,"WhiteLance",pos,jet,.24*r*(1-phase)+.034,lemon,.12+.86*phase)
                if not light and not Display.reduce then
                    for j=-1,1,2 do
                        local wall=side*(j*r)
                        local tongue=pos+wall*(1.49+.48*release)-axis*r*swell
                        cubic(s,"SplitFlame",edge,edge+wall*1.47+up*.33,tongue+axis*.52,tongue,
                            .413*r*release+.012,.017,core,copper,.97*release,true)
                    end
                end
            end
            for j=-1,1,2 do
                local rim=side*(j*r*(.42+1.34*swell))
                cubic(s,"MuzzleBreak",edge+rim*.68+up*r,edge+rim*1.45+up*.6*r,
                    edge+rim*1.37-up*.66*r,edge+rim*.19-up*r,.437*r,.03,core,copper,.96*(1-phase),true)
            end
        elseif e.direct and not (e.aegis or e.blocked) and (not puncture or t>.024) then
            local touch=item.touch or pos
            local exit=pos+axis*r*(.44+swell)+up*.53
            line(s,"FirePierce",touch-axis*.216,exit,r*.35*(1-phase)+.055,core,phase)
        end
    end
    if cast and k>=2 and not e.solar then
        local foot=point(s,e.x,e.y,.105)
        for j=-1,1,2 do
            local z=side*j
            local origin=foot+z*(.66+r*a)-axis*(.57+2.58*a)
            if k==3 and not light then
                if not Display.reduce then
                    local scuff=1-(1-sat(t/.14))^3
                    local root=foot+z*.668
                    local endAt=root-axis*(scuff*3.18)+z*(.167*scuff)
                    line(s,"HuskTrail",root,endAt,.214,rgb(94,42,25),.41+.58*a,false,.038)
                    line(s,"HuskHeat",root+up*.03,endAt+up*.032,.087,copper,.25+.735*a)
                end
                for i=1,3 do
                    local t0=sat((t-i*.016)/.181)
                    local skid=foot-axis*(.62+i*.602+1.39*t0)+z*(.53+.47*t0+.14*i)
                    local q=sin(pi*t0)
                    local spark=skid+up*((.15+.051*i)*q)
                    line(s,"BrakeSpark",spark,spark+axis*(.078+.641*q),.045+.063*q,amber,1-.91*q)
                    if q>.09 and i<3 then
                        local dust=skid+z*(.18+.224*t0)+up*(.511+.171*i)*q
                        line(s,"ScuffedGrass",dust,dust+z*.148-axis*.103+up*(.154*(1-2*t0)),
                            .07+.036*q,i==1 and rgb(131,138,42) or rgb(103,66,35),1-q*.94)
                    end
                end
            end
            local speed=axis*(1.03+1.45*a)
            cubic(s,"KickJet",origin,origin-speed*.27,origin-speed*.77+up*.18+z*.33,origin-speed+z*.67+up*.21,
                r*.421,.013,lemon,red,.76*(1-a))
        end
    elseif e.direct and (n>0 or hot) and not e.solar then
        local u=puncture and sat((t-.078)/.289) or a
        local radius=(.35+2.23*(1-(1-u)^4))*r
        local center=pos-up*.92
        if not light or n>=2 or hot then
            for j=-1,1,2 do
                if u>0 then fan(s,"ImpactWake",center,axis*j,side,radius,u,.81*(1-u)) end
            end
        end
    end
    if e.direct or e.kind=="cinder" then detonate(s,item,t,pos,axis,side,r,k,hot) end
    if a>=1 then return end
    local power=cast and .85 or e.solar and .8 or 1
    for j=1,light and 5 or hot and 16 or 8+n*2 do
        local f=sat(a*(1+.42*((j*.618)%1)))
        local theta=j*2.4+e.id
        local out=side*cos(theta)+up*sin(theta)*.8+axis*(cast and 1.68 or .251+sin(theta*3))
        local p=(item.touch or pos)+out*(r*(.25+2.14*(1-(1-f)^2)))*power*(1+.23*cos(j*78))-up*(f*f*.7)
        line(s,"FirePetal",p,p+out*r*(.428-.326*f),r*(.094-.073*f),j%3==0 and core or j%3==1 and amber or red,f)
        if not light and j%4==0 and not cast then flare(s,p,side,up,.31*(1-f)*r,f) end
    end
end
-- The foot of the flame follows the arena, not the defeated model.
-- The victim is hidden only after the front and back tongues overlap.
-- Share the already loaded curled meshes. These six instances live under
-- the victory folder for one shot. A missing sculpt keeps the ribbon path.
local function pyreSurface(s,show,t,base,x,z,h,w,gain)
    if not show.emberTongues then
        if not show.root or gain<=.003 or s.seeds.light or Display.reduce then return false end
        local actor=s.actors and s.actors[show.winner]
        local model=actor and actor.model
        if not model or not model.FindFirstChild then return false end
        local bank={}
        show.emberTongues=bank
        local ok=pcall(function()
            for i=1,6 do
                local source=model:FindFirstChild("Hearth"..i)
                if not source or not source:IsA("MeshPart") then return end
                local p=source:Clone()
                if not p then return end
                bank[i]=p
                p.CastShadow,p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=false,true,false,false,false
                p.Transparency,p.LocalTransparencyModifier=1,0
                p.Parent=show.root
            end
        end)
        if not ok or #bank~=6 then
            for _,p in ipairs(bank) do p:Destroy() end
            show.emberTongues={}
        end
    end
    local visible=gain>.003 and not s.seeds.light and not Display.reduce
    for i,p in ipairs(show.emberTongues) do
        if visible then
            local heart=i>=5
            local phase=2.39996*i+t*(7.8+i*.64)
            local wave=sin(phase+.31*sin(phase*1.76))
            local a=1.57*i+.52*sin(phase*.55)+4.29*t
            local r=heart and .109 or .392+.108*wave
            local ll=h*(heart and (.891+.053*wave) or (.737+.149*wave+.089*cos(phase*1.73)))
            local angle=(heart and -.094 or -.21*cos(a))+.183*sin(phase*.98)
            local origin=base+(x*cos(a)+z*sin(a))*(w*r)+up*(ll*.46+.062)-x*(angle*ll*.245)
            p.Size=V(w*(heart and 1.14 or (i==2 and .593 or .785)+.114*wave),ll,w*(heart and .924 or .687))
            p.CFrame=CFrame.fromMatrix(origin,x,up)*CFrame.Angles(.158*cos(phase),a+.438*wave,angle)
            p.Transparency=1-gain*(heart and .879 or .793+.104*wave)
        else
            p.Transparency=1
        end
    end
    return visible and #show.emberTongues==6
end

local function burnAway(s,show,t,center,axis,side,hot)
    local base=show.b+up*.083
    local low=s.seeds.light
    local light=Display.reduce
    local power=hot and 1.09 or 1
    local rise=smooth((t+.022)/.215)
    local fold=smooth((t-.481)/.256)
    local coal=smooth((t-.66)/.258)
    -- Keep a tall sheet of fire across the victim until the ash replaces it.
    -- A hot wave passes through that continuous volume on the pyre transient.
    local pull=smooth((t-.195)/.124)*(1-smooth((t-.334)/.118))
    local crest=math.exp(-((t-.405)/.092)^2)
    local flare=power*(1+.211*crest-(light and .047 or .096)*pull)
    local focus=base+axis*(.13*rise)+up*(.119*pull)
    if t>.37 and t<.952 then
        fireFront(s,base,axis,side,(t-.37)/.582,5.34*power,true)
    elseif t>.203 and t<=.37 and not low and not light then
        -- Vertical filaments are sucked down into the imploding heart.
        local u=(t-.203)/.167
        local flash=sin(pi*u)
        for j=1,5 do
            local a=j*2.39996+u*1.14
            local v=axis*cos(a)+side*sin(a)
            local top=focus+up*((4.39+.41*sin(j))*(1-u*u))+v*(.74-.59*u)
            local endAt=top:Lerp(focus,.67)
            line(s,"SunThread",top,endAt,.041+.086*flash,core,1-.837*flash)
            line(s,"Kindle",endAt,endAt:Lerp(focus,.58),.139*flash+.022,gold,1-.791*flash)
        end
    end
    local a=axis
    -- Energy enters the soil before the collapse, then returns to the
    -- same centre on the blast. Keep a broken burning rim until cleanup.
    if t>=.026 and t<.902 then
        local open=smooth((t-.026)/.163)
        local withdraw=1-.289*pull
        local age=sat((t-.383)/.472)
        local after=1-(1-age)^4
        local area=(.12+open*(2.22+.64*after))*power
        local count=low and 4 or 6
        local alpha=(1-smooth((t-.668)/.234))*(light and .53 or 1)
        for j=1,count do
            local phi=j*(2*pi/count)+.09
            local normal=a*cos(phi)+side*sin(phi)
            local tangent=side*cos(phi)-a*sin(phi)
            local p=base+normal*area*(.84+.092*sin(j*1.45))+up*.071
            if t<.401 then
                local start=base+normal*.091+up*.016
                local knuckle=start:Lerp(p,.563)+tangent*(.32*open*sin(3.6*j))
                line(s,"CinderRift",start,knuckle,.11*open+.01,amber,1-.93*alpha*withdraw)
                line(s,"HotCrack",knuckle,p,.067,red,1-.86*alpha*withdraw)
                if pull>.06 and not light then
                    local ray=p:Lerp(center,pull*.89)
                    line(s,"SunFleck",ray,ray:Lerp(center,.63),.116,core,1-pull*.94)
                end
            elseif not light then
                local h=alpha*(.61+.37*sin(j*2+t*14))
                local curl=p+tangent*.49+up*(.351+h*.68)
                local tip=curl+normal*(.62*after)+tangent*.61+up*(.48*h)
                cubic(s,"RimTongue",p-tangent*.31,p+normal*.66+up*.31,curl,tip,
                    .411*alpha+.019,.022,j%2==0 and amber or lemon,red,.92*alpha)
                line(s,"HotRim",p-tangent*(.861*after),p+tangent*.53,.08+.19*h,copper,1-alpha*.85)
            end
        end
    end
    if t<.775 then
        local front=smooth(t/.112)
        local fade=1-smooth((t-.413)/.346)
        -- Three separate, tapered helixes. The front and back faces of the
        -- victim are crossed at different heights and close from the rim.
        local turn=light and .21 or 1
        local sweep=smooth((t+.023)/.296)
        local span=power*(2.09-.671*sweep)*(1-.164*pull)*(1-.81*fold)
        local swirl=fade*front
        for i=0,2 do
            local phi=2*pi*i/3+turn*(7.39*t+.63*sweep)
            local function coil(f)
                local angle=phi+f*(3.65+1.06*sweep)
                local rad=span*(1-.74*f*f+.119*sin(1.79*i+6.18*f+t*19))
                local y=(.14+f*(1.17+3.52*rise)*(1-.092*pull))*(1-.76*fold)
                return focus+(a*cos(angle)+side*sin(angle))*rad+up*y
            end
            local start=coil(0)
            for h=1,3 do
                local u=(h-1)/3
                local finish=coil(h/3)
                local c1=coil(u+.106)
                local c2=coil(u+.218)
                local w=(.369-.236*u)*span
                cubic(s,"FlameHem",start,c1,c2,finish,w,.549*w,amber,red,.747*swirl)
                line(s,h==1 and "PyreCoals" or "SunThread",start,finish,.152*w+.011,h==1 and copper or gold,1-.638*swirl)
                if not low then
                    cubic(s,"PyreCurl",start+up*.061,c1+up*.177,c2+up*.108,finish+up*.06,
                        .315*w,.026,core,copper,.764*swirl,true)
                end
                start=finish
            end
        end
        if pull>.01 then
            -- The pale throat rises through the amber mantle. The hot
            -- core has an open, roof-shaped tip, never an isolated sphere.
            local heart=base+up*(.15+.32*rise)
            for j=-1,1,2 do
                local w=side*j
                local root=heart+w*.54
                local tip=heart+up*(3.6+.53*sin(19*t+j))+.29*w-axis*.194
                cubic(s,"PyreThroat",root,root+up*1.6-w*.49,tip-up*.74+w*.8,tip,
                    .96*power,.018,lemon,amber,.836*pull,true)
            end
            haze(s,heart+up*1.22,4.21,.312*pull,amber)
        end
        if t>.39 and t<.686 and not light then
            local b=sat((t-.39)/.296)
            local flight=1-(1-b)^2
            local spray=1-smooth(b)
            for j=1,low and 3 or 6 do
                local angle=j*2.39996+.48*flight
                local dir=a*cos(angle)+side*sin(angle)
                local bend=side*cos(angle)-a*sin(angle)
                local root=base+dir*(.83+flight*1.64)+up*.43
                local tip=base+dir*(1.42+flight*(3.91+.31*cos(6.19*j)))+up*(.28+.68*sin(pi*b))
                local mid=root:Lerp(tip,.32)+up*(1.25+.148*j)*spray
                cubic(s,"FlashPetal",root,mid+bend*.51,tip-dir*1.13+up*.37,tip,
                    (.319+.188*sin(j)^2)*spray+.037,.029,lemon,red,spray*.931)
                line(s,"SunFleck",tip,tip+dir*.37+up*.26,.116*spray+.026,amber,1-.73*spray)
            end
        end
        if t>.381 and t<.722 then
            local phase=sat((t-.381)/.341)
            local reach=power*(.78+4.7*(1-(1-phase)^3))
            local alpha=(1-phase)^1.45*(light and .52 or 1)
            local count=low and 8 or 14
            for i=1,count do
                local angle=2*pi*i/count
                local d=axis*cos(angle)+side*sin(angle)
                local edge=base+d*reach+up*(.073+.17*sin(pi*phase))
                local tangent=side*cos(angle)-axis*sin(angle)
                local width=reach*3.35/count
                line(s,"RailMelt",edge-tangent*width,edge+tangent*width,
                    .34*alpha+.02,amber,1-.86*alpha)
                local spur=d*(.33+.53*cos(i*1.75)^2)+up*(.44+.63*sin(i*3.71)^2)
                line(s,"ImpactSliver",edge,edge+spur,.141*alpha+.01,core,1-.82*alpha)
            end
        end
        if t<.174 then
            local p=1-sat(t/.174)
            local v=center+axis*.14
            line(s,"BoreFlash",v-axis*1.82,v+axis*2.55,.81*p+.04,core,1-p)
            for j=-1,1,2 do
                local slant=(up*.81+axis*(j*.61))*(1+2.63*(1-p))
                line(s,"ImpactSliver",v-slant*.29,v+slant,.161*p,white,.96*(1-p))
            end
        end
        local bright=(1-smooth((t-.541)/.213))*(.55+.45*rise)*(1-.057*pull)
        local height=(1.24+4.66*rise)*flare*(1-.91*fold)
        local width=(1.12+1.071*rise)*flare*(1-.81*fold)*(1-.045*pull)*(1+crest*.192)
        local solid=pyreSurface(s,show,t,focus,a,side,height,width,bright)
        flameFan(s,focus,a,side,t,height,width,bright*(solid and .49 or .91),true,solid)
        -- Wisps shed from the retreating core after the initial blast.
        if t>.412 and t<.71 then
            local phase=(t-.412)/.298
            for j=-1,1,2 do
                local wing=side*j
                local p=base+wing*(1+2.7*phase)
                local high=p+up*(1.73+.817*sin(phase*pi))
                cubic(s,"PyreCurl",p,p+wing*.8+up,high-wing*.47,high+wing*.27,
                    .57*(1-phase),.018,lemon,red,1-phase)
            end
        end
        if t>.369 and t<.671 and not light then
            local p=(t-.369)/.302
            local v=focus+up*(2.37+1.51*p)
            local w=(1.26+2.381*p)*(1-p)
            local coreGain=sin(pi*(1-(1-p)^2.8))
            line(s,"SolarFlash",v-up*w*1.26,v+up*w*1.18,.93*w+.015,white,1-.68*coreGain)
            line(s,"SunHeart",v-up*w*.55-a*w*.36,v+up*w*.94+a*w*.18,.52*w+.012,core,1-.67*coreGain)
            for j=0,(low and 4 or 10) do
                local angle=2.39996*j
                local vec=a*cos(angle)+side*sin(angle)
                local dir=vec*(.48+.52*cos(j*1.88)^2)+up*(.11+.72*sin(angle*.32))
                local tip=v+dir*(1.35+4.4*p)
                line(s,"ImpactSliver",tip-dir*(.26+.59*p),tip,.063+.09*(1-p),lemon,1-.93*coreGain)
            end
            haze(s,v,6.13+2.4*p,.44*sin(pi*p),amber)
        end
    end
    if t>.081 and t<.92 then
        local phase=(t-.081)/.839
        local rim=2.23*power*(1-coal*.21)*(.15+.85*smooth((t-.088)/.283))
        if not light and t>.34 then
            -- Six forked scorch marks continue the radial motif after the flame dies.
            local reach=smooth((t-.34)/.165)
            local dull=1-smooth((t-.67)/.244)
            for j=1,6 do
                local theta=j*pi/3+.09+.189*sin(5.34*j)
                local v=a*cos(theta)+side*sin(theta)
                local bend=side*cos(theta)-a*sin(theta)
                local root=base+v*rim*.43+up*.065
                local edge=base+v*rim*(.67+(.623+.214*cos(3.741*j))*reach)+up*.064
                local tip=edge+bend*(.354*sin(j*2.698))
                local mid=root:Lerp(tip,.481)
                line(s,"CharShard",root,tip,.141,rgb(53,21,22),1-.83*dull,false,.045)
                line(s,"HotCrack",mid+up*.03,tip+up*.03,.068,red,1-.72*dull,false,.025)
                line(s,"HotCrack",mid,mid+bend*.263+v*.39,.044,amber,1-.56*dull,false,.024)
            end
        end
        if t>.358 and t<.86 and not light then
            local v=(t-.358)/.502
            local ext=1-(1-sat(v*3.19))^3
            local burn=(1-v)^1.56
            for i=1,(low and 4 or 8) do
                local theta=2*pi*i/(low and 4 or 8)+.081*sin(i*3.15)
                local ray=a*cos(theta)+side*sin(theta)
                local bend=side*cos(theta)-a*sin(theta)
                local far=ray*(rim*(.91+.582*cos(1.425*i)^2)*ext)
                local root=base+up*.055+ray*(.21*ext)
                local point=root+far*.647+bend*(.261*ext*sin(i*4.23))
                line(s,"CinderRift",root,point,.104*burn+.01,lemon,1-.895*burn)
                line(s,"CinderRift",point,root+far,.068*burn+.01,copper,1-.923*burn)
            end
        end
        dot(s,"ScorchedEarth",F(base),V(rim*1.85,.054,rim*1.831),rgb(61,26,19),.28+.72*coal)
        for i=1,(low and 4 or 8) do
            local theta=2.39996*i
            local v=axis*cos(theta)+side*sin(theta)
            local drift=.70+.11*sin(i*2.14)
            local w=.43+.23*sin(3.7*i)^2
            local root=base+v*(rim*drift)+up*(.003*i)
            dot(s,"ScorchRim",F(root),V(rim*w*1.44,.028,rim*w),rgb(58,24,20),.38+.62*coal)
            if t>.435 and not light then
                local lick=sin(pi*sat((t-.435)/.437))*(1-coal)
                local bend=side*cos(theta)-axis*sin(theta)
                local mid=root+up*.09
                local tip=mid+up*(.19+.748*lick*(.55+.45*cos(27*t+theta)))+bend*.238
                cubic(s,"AshFlame",mid,mid+v*.21+up*.22,tip-bend*.34,tip,
                    .29*lick,.012,amber,red,.89*lick)
            end
        end
        if t>.397 and t<.849 then
            dot(s,"HotPool",F(base+up*.041),V(rim*1.81,.031,rim*1.76),dark,.72+.28*smooth((t-.433)/.416))
        end
        for j=1,(low and 8 or 19) do
            local a=j*2.39996
            local v=axis*cos(a)+side*sin(a)
            local u=sat((phase-.024*(j%8))/.805)
            if u>0 and u<1 then
                local h=(.72+(j%7)*.73)*(light and .48 or 1)
                local p=base+v*(rim*(.42+.83*u)) +up*(.23+h*(1-(1-u)^2))
                local tip=p+up*(.09+.22*u)+v*.093
                line(s,"CharShard",p,tip,.132*(1-.83*u),gold:Lerp(red,u),.14+.86*u)
            end
        end
    end
end

-- Reuse the same marks when the match swaps to the separate victory camera.
-- This is entirely client-side and has no attack or damage callback.
function FX.finale(s,show)
    local t=show.t-show.sunAt
    if show.emberTongues and (t<0 or t>=.775) then
        for _,p in ipairs(show.emberTongues) do p.Transparency=1 end
    end
    if t<-.71 or t>=.92 then return end
    local result=show.sunMode or {}
    local hot=result.mode=="pierce"
    local axis=show.axis
    local side=show.side or V(-axis.Z,0,axis.X)
    local center=show.b+up*2.21
    if t>=-.71 and t<-.34 and show.a then
        local power=smooth((t+.71)/.209)*(1-smooth((t+.426)/.086))
        flameFan(s,show.a-axis*.946+up*2.58,-axis,side,t,2.34+.571*power,.86,power,false)
    end
    if t>=-.426 and t<0 and show.a then
        local progress=(t+.426)/.426
        local source=show.a+up*2.66+axis*1.36
        local p=source:Lerp(center,.29*progress+.71*progress*progress)
        local reach=min(4.58+2.734*progress,(p-source).Magnitude)
        local width=.54+.217*progress-.129*sin(progress*pi)
        local tail=p-axis*reach
        local tint=hot and white or lemon
        local head=p+axis*width
        line(s,"SolarComet",head,p-axis*min(1.54,reach),1.42*width,core,.05)
        line(s,"JetLance",head,tail,width*.41,tint,.09)
        haze(s,p,4.62,.534,amber)
        for j=0,3 do
            local a=t*(17+9*progress)+j*pi*.5
            local wing=(side*cos(a)+up*sin(a))*width
            local cross=(up*cos(a)-side*sin(a))*width
            if reach>.37 then
                line(s,"HotSeam",p+wing*.49,p-axis*(reach*.75)+cross*.521,.085,tint,.194)
            end
            cubic(s,"LastComet",head,head+wing*1.97,tail+cross*1.57-wing*.44,tail+wing*.39,
                .615,.018,j%2==0 and tint or gold,j%2==0 and amber or red,.96,j%2==0)
        end
    end
    -- Reserve the body of the pyre before the six incidental seal wisps.
    if t>=0 then burnAway(s,show,t,center,axis,side,hot) end
    if hot and t<.235 then
        local floor={now=show.b,sunSealAt=-.71,sunCollapse=0}
        seal(s,{fadeEnd=.235,sunRings=max(1,result.rings or 1)},floor,t,t)
        -- The seal feeds ground-hugging curls into the feet instead of
        -- raising mirrored bars around the face before the impact.
        local pull=smooth((t+.297)/.356)
        local radius=cfg.rings[max(1,result.rings or 1)]*s.field.scale
        for j=0,5 do
            local angle=coronaAngle(t)+j*pi/3+.34*pull
            local dir=V(cos(angle),0,sin(angle))
            local tangent=V(-dir.Z,0,dir.X)
            local rim=show.b+dir*radius*(1-.58*pull)+up*.096
            local slip=radius*(.12+.25*pull)
            local tip=show.b+dir*radius*(.939-.85*pull)+up*(.17+.512*pull)+tangent*.24
            cubic(s,"SolarAscent",rim,rim+tangent*slip+up*.284,tip+tangent*slip*.64+up*.36,
                tip,.102+.272*pull,.016,amber,lemon,.84*(1-smooth(t/.197)),true)
        end
    end
    if hot and t>.076 and t<.546 then
        local u=(t-.076)/.47
        local power=1-u
        local r=cfg.rings[max(1,result.rings or 1)]*s.field.scale
        local blast=r*(.16+.81*power^3)
        for j=0,5 do
            local a=coronaAngle(t)+j*pi/3
            local dir=V(cos(a),0,sin(a))
            local v=V(-dir.Z,0,dir.X)
            local p=show.b+up*.166+dir*blast
            local z=p-dir*(.581*power)+up*(.65+2.72*u)
            line(s,"CoronaFragment",p-dir*blast*.36,z,.064+.221*power,core,.152+.84*u)
            if not s.seeds.light then
                cubic(s,"SolarFracture",p,p+v*(1.33*power)+up*.41,z+v*.413,z,
                    .482*power+.017,.014,amber,red,.911*power,true)
            end
        end
    end
end
return FX
end
