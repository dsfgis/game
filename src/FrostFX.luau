-- Blue refraction for both shooters. All geometry and ribbons belong to the
-- local court, so watching another match never reuses its attachment space.
return function(C,Audio,Display,point,dot,orb,mesh,Flight,Cast)
local FX={}
local V,F,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local min,max,abs,sin,cos,pi,sqrt,clamp=math.min,math.max,math.abs,math.sin,math.cos,math.pi,math.sqrt,math.clamp
local up=V(0,1,0)
local deep,blue,sky,cyan,frost=rgb(19,92,171),rgb(38,143,255),rgb(72,202,255),rgb(142,245,255),rgb(237,255,255)
local colors={
    ColorSequence.new({ColorSequenceKeypoint.new(0,deep),ColorSequenceKeypoint.new(.33,blue),
        ColorSequenceKeypoint.new(.78,sky),ColorSequenceKeypoint.new(1,cyan)}),
    ColorSequence.new({ColorSequenceKeypoint.new(0,blue),ColorSequenceKeypoint.new(.41,cyan),
        ColorSequenceKeypoint.new(.86,frost),ColorSequenceKeypoint.new(1,cyan)}),
    ColorSequence.new(deep,sky),
    ColorSequence.new({ColorSequenceKeypoint.new(0,rgb(37,79,186)),ColorSequenceKeypoint.new(.27,rgb(46,152,244)),
        ColorSequenceKeypoint.new(.61,rgb(48,221,234)),ColorSequenceKeypoint.new(.89,rgb(133,255,250)),
        ColorSequenceKeypoint.new(1,rgb(79,196,255))})
}
-- Resolve colour for a single synchronous draw. The same pool is used for
-- spectators, both seats and bag previews, so beams also key on the palette.
local schemes={[0]={deep,blue,sky,cyan,frost,colors,""}}
local function palette(index,name,d,b,s,c,f)
    local function blend(a,m,z)
        return ColorSequence.new({ColorSequenceKeypoint.new(0,a),ColorSequenceKeypoint.new(.65,m),ColorSequenceKeypoint.new(1,z)})
    end
    schemes[index]={d,b,s,c,f,{blend(d,b,c),blend(b,c,f),blend(d,b,s),blend(d,s,f)},name}
end
palette(1,"Dawn",rgb(64,97,148),rgb(119,168,207),rgb(171,216,239),rgb(220,242,255),rgb(255,253,244))
palette(2,"Night",rgb(2,6,28),rgb(12,33,99),rgb(24,101,218),rgb(64,195,255),rgb(181,240,255))
local mode,prefix,ordinary=nil,"",false
-- V206 vertex colours and cuts belong to the first three shots only.
-- Reset on every draw, even when the next effect has the same form.
local basic={Pearl=true,FrostWake=true,FrostShard=true,IceHeart=true,PolarJet=true,AuroraSail=true,IceFloe=true}
local function selectStyle(style,normal)
    ordinary=style and normal
    if mode==style then return end
    mode=style
    deep,blue,sky,cyan,frost,colors,prefix=table.unpack(schemes[style or 0])
end
local function styleFor(s,owner,mirror)
    local actor=s.actors[owner]
    local style=actor and actor.frostStyle
    if style and mirror and s.seat==owner then return 3-style end
    return style
end
local Twin={}
-- Predict only the time available for trailing art. Never initiate a
-- hit from an estimate. A miss, guard or changing course cannot grant a link.
function Twin.budget(s,item,t)
    local v=s.seeds.v
    local e=item.e
    local ball=v and v.balls and v.balls[e.seat]
    if not (ball and ball.x and v.buds and e.t) then return end
    local r=(C.radius or 8)+(C.peaRadius and C.peaRadius() or 3.6)
    local left=.5
    for _,q in ipairs(v.buds) do
        if q.owner==item.source and q.id~=e.frostId and not q.struck and (q.k=="Spike" or q.k=="Frost") then
            local x,y=q.x-ball.x,q.y-ball.y
            local vx,vy=q.nx*q.speed-(ball.vx or 0),q.ny*q.speed-(ball.vy or 0)
            local dot=x*vx+y*vy
            local vel=vx*vx+vy*vy
            local dist=x*x+y*y-r*r
            local disc=dot*dot-vel*dist
            if dot<0 and disc>=0 and vel>.01 then
                local d=(v.time or t)-e.t+max(0,dist/(-dot+sqrt(disc)))
                if d>.117 then left=min(left,d) end
            end
        end
    end
    -- Measured from the original impact, bounded and monotonic on re-aim.
    local limit=left>=.45 and .45 or max(.103,left-.017)
    item.artLimit=min(item.artLimit or .45,limit)
end
function Twin.art(item,age)
    local limit=item.artLimit or .45
    local k=clamp((limit-.06)/.39,.12,1)
    return max(0,min(age,.06)+(age>.06 and (age-.06)/k or 0))
end


local fades,seams={},{}
for i=0,20 do
    local n=i/20
    seams[i]=NumberSequence.new({NumberSequenceKeypoint.new(0,n),NumberSequenceKeypoint.new(.5,n),NumberSequenceKeypoint.new(1,n)})
    fades[i]=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.19,n+.22*(1-n)),
        NumberSequenceKeypoint.new(.72,n),NumberSequenceKeypoint.new(.94,n+.17*(1-n)),NumberSequenceKeypoint.new(1,1)})
end
local function arcFrame(p,v)
    return CFrame.lookAt(p,p+v,abs(v.Y)>.93*v.Magnitude and V(0,0,1) or up)*A(0,pi*.5,0)
end
local function beam(pool,name,a,b,c,d,width,alpha,style,width0)
    if pool.preview or width<.004 or alpha>=.99 or pool.flowN>=pool.flowMax then return end
    local v,w=b-a,d-c
    if v.Magnitude<.0001 or w.Magnitude<.0001 then return end
    if not pool.streams then
        local anchor=Instance.new("Part")
        anchor.Name,anchor.Size,anchor.CFrame="FrostOptics",V(.05,.05,.05),F()
        anchor.Anchored,anchor.CanCollide,anchor.CanQuery,anchor.CanTouch,anchor.CastShadow=true,false,false,false,false
        anchor.Transparency,anchor.Parent=1,pool.root
        pool.streams,pool.optics={},anchor
    end
    local index=pool.flowN+1
    pool.flowN=index
    local e=pool.streams[index]
    if not e then
        local l,r=Instance.new("Attachment",pool.optics),Instance.new("Attachment",pool.optics)
        local strip=Instance.new("Beam")
        strip.Attachment0,strip.Attachment1,strip.FaceCamera=l,r,true
        strip.LightInfluence,strip.Parent=0,pool.optics
        e={strip,l,r}
        pool.streams[index]=e
    end
    local strip=e[1]
    e[2].CFrame,e[3].CFrame=arcFrame(a,v),arcFrame(d,w)
    strip.Enabled,strip.Name,strip.Segments=true,name,pool.light and 7 or 14
    strip.CurveSize0,strip.CurveSize1=v.Magnitude,w.Magnitude
    strip.Width0,strip.Width1=width0 or width*.16,width
    if e.style~=style or e.palette~=mode then
        e.palette=mode
        strip.Color=colors[style]
        strip.LightEmission=style==3 and .15 or style==4 and .26 or style==1 and .31 or .53
        e.style=style
    end
    local fade=clamp(math.floor(alpha*20+.5),0,20)
    local key=width0 and fade+21 or fade
    if e.fade~=key then strip.Transparency=width0 and seams[fade] or fades[fade] e.fade=key end
end
local function stream(s,name,a,b,c,d,width,fade,bright)
    -- Fine filaments trace a curve. Volume belongs to the meshes, not
    -- overlapping billboard strips that whiten as the camera turns.
    beam(s.seeds,name,a,b,c,d,width*.84,fade,bright and 2 or 1)
end
-- Short-lived optical images use the same immutable mesh templates as
-- live players, without a HUD, physics, input, snapshot or attack source.
local function projection(pool,key,style,base,t,shot,alpha,five,ceremony,fan,blink,lean,lag,bend,pose)
    if not Cast or not style or alpha<.022 or not Cast.winter(style) then return end
    pool.refractions=pool.refractions or {}
    local u=pool.refractions[key]
    if u and u.style~=style then u.model:Destroy() u=nil end
    if not u then
        local model=Cast.model("Frost",true,style)
        model.Name=key
        model.Parent=pool.root
        u={style=style,model=model,parts=model:GetChildren(),snapshot={},image=true,
            phase=0,sim=0,frostFive=five,showPose={}}
        pool.refractions[key]=u
    end
    u.visible=true
    u.showPose.frostWind=shot-t
    u.showPose.frostWing=sin(pi*clamp(t/.76,0,1))^2
    u.fire=t>=shot and shot or nil
    if ceremony then
        u.fire,u.showPose.frostWind=nil,nil
        u.frostStyle=style
        u.showPose.frostBlink=blink or 0
        u.showPose.tilt=lean or 0
        u.showPose.frostBend=bend
        u.showPose.frostLag=lag
        u.showPose.frostRise=pose and pose.frostRise
        u.showPose.frostLeaf=pose and pose.frostLeaf
        u.showPose.frostLean=pose and pose.frostLean
        u.showPose.tintPulse=pose and pose.tintPulse
        u.showPose.squash=pose and pose.squash
        u.showPose.frostWing=fan or sin(pi*clamp((t-.42)/1.61,0,1))
    end
    Cast.pose(u.model,base,t,u,Display.reduce)
    if u.model.GetAttribute then
        local revision=u.model:GetAttribute("GeometryRevision")
        if revision~=u.revision then u.parts,u.revision=u.model:GetChildren(),revision end
    end
    for _,part in ipairs(u.parts) do
        if part:IsA("BasePart") then part.LocalTransparencyModifier=1-alpha end
    end
    return u.frostPort
end
function FX.finish(pool)
    if pool.refractions then
        for key,u in pairs(pool.refractions) do
            if not u.visible then
                u.model:Destroy()
                pool.refractions[key]=nil
            else u.visible=false end
        end
    end
    if pool.fog then
        for j=pool.mistN+1,#pool.fog do Flight.glow(pool.fog[j].image,1,1,0,0) end
    end
    if pool.glows then
        for j=pool.glowN+1,#pool.glows do Flight.glow(pool.glows[j].image,1,1,0,0) end
    end
    if not pool.streams then return end
    for i=pool.flowN+1,pool.flowLast or #pool.streams do pool.streams[i][1].Enabled=false end
    pool.flowLast=pool.flowN
end
local function ease(v)
    v=clamp(v,0,1)
    return v*v*(3-2*v)
end
-- Source sizes are normalized. Fallbacks use the same axis, pivot and age.
local function glass(s,key,label,cf,size,fade,color)
    local pool=s.seeds
    if fade>=.993 or pool.n+pool.used>=pool.cap or size.X<.01 or size.Y<.01 or size.Z<.01 then return end
    local part
    if mesh and ordinary and (basic[key] or mode==2 and key=="Facet") then
        part=mesh(pool,prefix.."Basic"..key,cf,size,fade)
    end
    if not part and mesh then part=mesh(pool,prefix..key,cf,size,fade) end
    if not part and (key=="Cygnus" or key=="FlightWing" or key:sub(1,4)=="Pane") then return end
    if not part and mode and mesh then part=mesh(pool,key,cf,size,fade) end
    if part then
        part.Name=label
        return part
    elseif key=="Pinion" then
        dot(s,label,cf,size*V(.922,.58,.46),color or frost,fade)
    elseif key=="RimeDart" or key=="CrownLance" or key=="QuartzBlade" or key=="Facet" or key=="Pearl" then
        -- Never stretch a wedge across the court. Preserve a slender point,
        -- colder underside and a displaced glint even on a mesh-free client.
        local w=min(size.Y,size.X*.44)
        local d=min(size.Z,size.X*.44)
        dot(s,label,cf*F(-.067*size.X,0,0),V(.875*size.X,.79*w,.8*d),sky,.18+.82*fade)
        if size.X>.55 then
            dot(s,"RimeEdge",cf*F(.129*size.X,.131*w,.142*d)*A(0,.154,-.094),
                V(.756*size.X,.36*w,.361*d),cyan,.233+.767*fade)
        end
    elseif key=="PolarJet" or key=="AuroraSail" or key=="FrostWake" then
        dot(s,label,cf,size*V(.83,.29,.28),sky,.721+.279*fade)
    elseif key=="FrostShard" or key=="PrismWing" or key=="Vane" or key=="Plume" then
        dot(s,label,cf,size*V(.901,.487,.57),color or cyan,.31+.69*fade)
    elseif key=="IceMirror" or key=="IceFloe" then
        dot(s,label,cf,size*.942,color or blue,.697+.303*fade)
    else
        dot(s,label,cf,size*.89,color or sky,.29+.71*fade)
    end
end
local function shard(s,name,a,b,w,fade,col)
    local d=b-a
    if d.Magnitude<.026 then return end
    glass(s,"FrostShard",name,arcFrame((a+b)*.5,d),V(d.Magnitude,w,w*.82),fade,col)
end
local function rod(s,name,a,b,width,col,fade)
    local d=(b-a).Magnitude
    if d<.012 or fade>.993 then return end
    dot(s,name,arcFrame((a+b)*.5,b-a),V(d,width,width),col,fade)
end
local function glint(s,p,r,f)
    if f>=.98 or r<.032 then return end
    if mode and r<.391 and s.seeds.n+s.seeds.used>s.seeds.cap*.69 then return end
    local cf=F(p)*A(-.684,0,.16)
    dot(s,"PolarGlint",cf,V(.083*r,1.65*r,.109*r),frost,f)
    dot(s,"PolarGlint",cf,V(1.17*r,.109*r,.084*r),cyan,f)
end
local function flake(s,p,r,fade,branch)
    for j=1,6 do
        local cf=F(p)*A(0,j*pi/3+.21,0)
        local tip=(cf*F(r,0,0)).Position
        rod(s,"SnowAxis",p,tip,.055+r*.018,j%2==0 and cyan or sky,fade)
        if branch and not s.seeds.light and s.seeds.n+s.seeds.used<s.seeds.cap*.56 then
            for k=-1,1,2 do
                rod(s,"SnowTwig",(cf*F(.56*r,0,0)).Position,(cf*F(.77*r,0,k*.216*r)).Position,.041+.01*r,frost,fade)
            end
        end
    end
end
local function current(s,p,angle,r,height,fall,width,fade)
    local frame=F(p)*A(0,angle,0)
    stream(s,"FrostOrbit",(frame*F(-r,height-fall,0)).Position,
        (frame*F(-r,height-fall*.55,-1.37*r)).Position,(frame*F(r,height+.32*fall,-1.37*r)).Position,
        (frame*F(r,height,0)).Position,width,fade,angle>pi)
end
local function ring(s,p,r,width,f,angle)
    local a=angle or 0
    for i=0,1 do current(s,p,a+pi*i,r,.074,0,width,f) end
end
-- The six marks occupy fixed sockets. Only their geometry changes; the HUD
-- and the authoritative seat retain the actual stack count, including zero.
local function medallion(s,p,n,t)
    local night=mode==2
    local o=F(p+V(.91,3.13,.72))*A(-.803,0,0)
    local bright=night and rgb(143,226,255) or rgb(255,230,150)
    dot(s,"InkSetting",o,V(.667,.667,.121),deep,.155)
    dot(s,"StackSeed",o*F(0,0,.069),V(.332,.332,.087),bright,n==0 and .62 or .13)
    if night then
        dot(s,"Eclipse",o*F(-.261*(1-n/6),0,.127),V(.282,.285,.048),deep,.08)
    end
    for j=1,n do
        local q=o*A(0,0,j*pi/3)*F(.381,0,.08)*A(0,0,night and .956 or .09)
        glass(s,night and "Facet" or "Plume",night and "EclipseTooth" or "LotusBud",q,V(.467,.212,.166),.047)
        if not s.seeds.light then
            dot(s,"StackRim",q*F(.097,.046,.087),V(.206,.037,.042),bright,.134)
        end
    end
end
local function paintCold(s,p,n,t)
    if n==nil then return end
    if mode then medallion(s,p,n,t) return end
    local floor=p+up*.084
    local low=s.seeds.light
    -- The first, zero-damage mark is a tiny glint. Each damaging level
    -- grows a stationary crystal, leaving the head and aim arrow readable.
    if n==0 then
        glint(s,p+V(.74,2.83,.915),.224,.41+.23*sin(6*t))
        return
    end
    if n>=3 then
        glass(s,"IceFloe","RimeShelf",F(floor)*A(0,.408,0),V(2.49,.119,2.27),.823)
    end
    for j=1,n do
        local a=.31+2.39996*j
        local ray=V(cos(a),0,sin(a))
        local foot=floor+ray*1.073
        local tip=floor+ray*(1.47+.129*sin(j*7))+up*(.237+.064*n+.166*sin(5*j))
        shard(s,"FrozenSpur",foot,tip,.247+.018*n,.17)
        if not low then
            rod(s,"RimeVein",floor+ray*.31,foot,.062,cyan,.31)
            if n>3 and j%2==1 then
                glint(s,tip,.19+.082*sin(t*4+j),.38)
            end
        end
    end
    local a=t*(Display.reduce and .41 or .73+.148*n)
    current(s,p,a,1.46,.43+.073*n,.339,.092,.3)
    if n>=4 then current(s,p,a+pi,1.58,1.17,.78,.124,.294) end
    if n==6 then
        ring(s,floor,1.77,.078,.34,a)
        if not low then glint(s,p+V(.48,3.69,.25),.33+.068*sin(7*t),.16) end
    end
end
local function shimmer(s,u,g,t)
    local base,cuts=u.iceHead,u.iceCuts
    if not base or not cuts or not u.iceRoots then return end
    local low=s.seeds.light
    local charge=u.iceCharge or 0
    local hard=u.iceHeavy and charge>.04
    local free=g and g.free
    local f=Display.reduce and .33 or 1
    for j=1,#cuts do
        local tip=cuts[j]
        local a=u.iceRoots[j]:Lerp(tip,.44)
        local period=(.493*t*f-(j-1)/#cuts)%1
        local pulse=hard and (charge*1.39-(j-1)*.116) or (charge*1.14-((j-1)%4)*.108)
        local lit=charge>.1 and pulse>0 and pulse<1 and (hard or j%2==1)
        if lit or period<.157 and not low then
            local k=lit and pulse or period/.157
            local on=a:Lerp(tip,.06+.92*k)+base.UpVector*.043
            local gleam=.983-(hard and .825 or .578)*sin(pi*k)
            if lit then
                local shoulder=a:Lerp(tip,k*.55)+base.UpVector*.081
                beam(s.seeds,"PrismSpine",a,a:Lerp(shoulder,.47),shoulder,on,hard and .096 or .063,gleam,2)
            end
            if not low or j==3 then glint(s,tip,(hard and .319 or .197)*(1+.17*sin(t*11+j)),gleam) end
        end
    end
    if charge>.023 then
        for sign=-1,1,2 do
            local face=base-base.Position
            local q=F(u.frostPort)*face*A(t*4.2*f,0,0)
            local r=sign*(.822-.372*charge)
            -- A short spiral at the lip only. Nothing crosses the pupils.
            stream(s,"AuroraIntake",(q*F(.49,r,-.62*r)).Position,(q*F(.265,1.07*r,.41*r)).Position,
                (q*F(.12,.43*r,1.046*r)).Position,(q*F(.081,.17*r,.48*r)).Position,
                hard and .083 or .044,1-charge*(hard and .742 or .52),sign==1)
            if not low and not Display.reduce and charge>.34 then
                local w=sign*.42
                local lip=F(u.frostPort)*face
                local vapor=.5+.5*sin(t*19+sign)
                stream(s,"LipMist",(lip*F(-.048,-.026,w)).Position,(lip*F(.07,.047,w*1.22)).Position,
                    (lip*F(.183,.064+.091*vapor,w*1.33)).Position,(lip*F(.318,.076+.123*vapor,w*1.1)).Position,
                    .089+.025*vapor,1-.22*charge,sign==1)
            end
        end
    end
    if free and not low then
        local p=u.now
        local x,y=u.vx or 0,u.vy or 0
        local d=sqrt(x*x+y*y)
        if d<.5 then return end
        local v=V(-x/d,0,-y/d)
        local side=V(-v.Z,0,v.X)
        for sign=-1,1,2 do
            local drift=side*sign
            local a=p+up*(.647+.27*sin(t*5*f+sign))
            stream(s,"TwinWake",a+v*(1.94+f)+drift*.64,a+v*2.36-drift*.96,a+v*1.39+drift*.99,p+up*.48+drift*.657,.126,.447,sign==1)
        end
    end
end
-- Only the owning client sees the locator, arrow and charge segments.
local function lockFeathers(s,u,b,t)
    local left=C.swapAimLeft(b,t)
    if left<=0 or not u.now then return end
    local v=clamp(1-left/C.frost.swapAim,0,1)
    local strength=ease(v/.11)*(1-ease((v-.74)/.26))
    local tip=u.frostPort or u.now+up*2.42
    local head=u.iceHead
    local center=head and head.Position or u.now+up*2.421
    local axis=tip-center
    if axis.Magnitude<.1 then return end
    local side=up:Cross(axis.Unit)
    if side.Magnitude<.2 then return end
    side=side.Unit
    for sign=-1,1,2 do
        local wing=side*sign
        local a=center-axis.Unit*.914+wing*1.211
        local b=a+wing*.93+up*(.261+.287*v)
        local c=tip+wing*1.08+up*.17
        local d=tip+axis.Unit*.174
        beam(s.seeds,"LockCurrent",a,b,c,d,.122,1-.896*strength,2)
        if v<.36 then
            local p=u.now+wing*1.73+up*.14
            shard(s,"SwapLanding",p,p+up*(.917-.764*v)+wing*.341,.216,.094+.896*ease(v/.36))
        end
        local tail=a-axis.Unit*.643+wing*(.61-.412*v)+up*.412
        glass(s,"Plume","LockFeather",arcFrame((a+tail)*.5,tail-a),V(1.19,.584,.267),1-.817*strength,cyan)
    end
end
local function guide(s,u,b,t)
    local g=C.swapTarget(b,t)
    if not g then return end
    local m=g==b.echo and u.echoRig or u.reflection
    if not m then return end
    local ready=C.canSwap(b,t,s.seeds.v.balls[3-s.seat])
    local pulse=Display.reduce and 0 or sin(t*4.6)
    local p=u.now+up*.109
    local q=m.now+up*.109
    local mint=rgb(114,255,205)
    local navy=rgb(13,63,123)
    local signColor=ready and frost or rgb(140,180,203)
    -- Mark only the real owner and farthest image on this local court.
    if s.seeds.markUid~=m.uid then
        s.seeds.markUid,s.seeds.markTime=m.uid,t
    end
    local flash=Display.reduce and 0 or 1-ease((t-s.seeds.markTime)/.247)
    local crown=u.now+up*(4.78+.043*pulse)
    local c=F(crown)*A(-.728,0,0)
    dot(s,"SelfCrest",c*A(0,0,pi*.25),V(.363,.363,.069),navy,.04,true)
    dot(s,"SelfCrystal",c*F(0,0,.057)*A(0,0,pi*.25),V(.25,.25,.057),mint,.017,true)
    for j=0,2 do
        local turn=F(p)*A(0,j*2*pi/3+.17,0)
        local function at(x,z) return (turn*F(x,0,z)).Position end
        local a,c,d,h=at(.93,1.46),at(2.04,.82),at(2.04,-.82),at(.93,-1.46)
        beam(s.seeds,"SelfArc",a,c,d,h,.208,.07,2)
        local edge=turn*F(1.812,.014,0)*A(0,pi*.25,0)
        glass(s,"FrostShard","SelfCrystal",edge,V(.476,.159,.213),.037,mint)
    end
    for sign=-1,1,2 do
        local own=F(p+V(.27*sign,.035,1.98))*A(0,-.47*sign,0)
        dot(s,"SelfMarker",own,V(.684,.108,.174),mint,.039,true)
    end
    -- Double arrows use a dark inset so they remain legible on a bright ice path.
    local cf=F(m.now+up*(4.699+.061*pulse+.068*flash))*A(-.709,0,0)
    for side=-1,1,2 do
        local a=cf*A(0,0,side>0 and 0 or pi)*F(0,.185,0)
        local function bar(frame,w)
            dot(s,"ArrowShade",frame*F(0,0,-.061),V(w+.097,.262,.071),navy,.067,true)
            dot(s,"SwapArrow",frame,V(w,.124,.11),signColor,.016,true)
        end
        bar(a,1.114+.192*flash)
        for k=-1,1,2 do bar(a*F(.506,.117*k,0)*A(0,0,-.669*k),.462) end
    end
    local span=b.frostUsed and C.frost.freeSwap or C.frost.swap
    local done=clamp(1-((b.swapAt or 0)-t)/span,0,1)
    for j=1,8 do
        local a=F(q)*A(0,pi*j/4,0)*F(1.82+(ready and .095*pulse or 0),.024,0)
        local color=j<=done*8 and (ready and cyan or sky) or navy
        dot(s,"SwapSegment",a,V(.11,.091,1.018),color,.128)
        if ready and j%2==0 then
            glass(s,"FrostShard","SwapTip",a*F(-.24,0,0)*A(0,pi,0),V(.486,.201,.306),.078,frost)
        end
    end
    if ready and not Display.reduce and (p-q).Magnitude>2 then
        local d=(q-p).Unit
        local tail=p+d*2.01
        local tip=p+d*min(4.67,(q-p).Magnitude*.68)
        local h=up*.37
        local a=(t*1.23)%1
        local v=tail:Lerp(tip,a)+h*(4*a*(1-a))
        glass(s,"FrostShard","SwapBearing",arcFrame(v,d),V(.519,.208,.206),.08+.74*a^3,cyan)
        beam(s.seeds,"SwapDirection",tail,tail+h,tip+h,tip,.107,.28,2)
    end
end
-- Private fog and public shot glows have separate pools. Anchors are
-- occluded by the plants, never emit world light and never leave the court.
local function haze(pool,private,p,w,h,angle,opacity,color)
    if pool.preview or pool.light or not Flight or Display.peak<=0 or opacity<.01 then return end
    local key=private and "fog" or "glows"
    local count=private and "mistN" or "glowN"
    local n=pool[count]+1
    if n>(private and 16 or 24) then return end
    local bin=pool[key]
    if not bin then bin={} pool[key]=bin end
    pool[count]=n
    local entry=bin[n]
    if not entry then
        local part=Instance.new("Part")
        part.Size,part.Transparency,part.Name=V(.04,.04,.04),1,private and "LocalRime" or "IceLight"
        part.CanCollide,part.CanQuery,part.CanTouch,part.CastShadow,part.Anchored=false,false,false,false,true
        part.Parent=pool.root
        local curl=private and n<=11 and n~=4 and n~=8
        entry={part=part,curl=curl,image=Flight.sprite(part,curl and "FrostVapor" or "Mist","RimeVapor",1,color)}
        bin[n]=entry
    end
    entry.part.CFrame=F(p)
    if entry.image then entry.image.face.ImageColor3=color end
    Flight.glow(entry.image,w,h,angle,opacity*min(1,Display.peak))
end
local function mantle(s,u,t,b)
    local pool,base=s.seeds,u.now
    local charge=u.iceCharge or 0
    local power=charge*(u.iceHeavy and 1 or .52)
    local freed=b and b.mirror and b.mirror.free
    local victim=b and pool.v.balls[3-s.seat]
    local level=victim and victim.frost or 0
    if level>=C.frost.max and (pool.haloLevel or 0)<C.frost.max then pool.haloAt=t end
    pool.haloLevel=level
    local elapsed=pool.haloAt and t-pool.haloAt or 1
    local lift=clamp(elapsed/.574,0,1)
    local pulse=sin(pi*lift)^2*(Display.reduce and .21 or 1)
    local energy=(freed and 1.128 or 1)+.128*pulse
    local last=pool.mantleBase
    local dt=t-(pool.mantleTime or t)
    local lag=pool.mistLag or V()
    local drift=(pool.mistClock or 0)+clamp(dt,0,.115)*(Display.reduce and .24 or freed and 1.346 or 1)
    pool.mistClock=drift
    local curl=pool.mistCurl or V()
    if last and dt>0 and dt<.19 and not Display.reduce then
        local distance=(base-last).Magnitude
        if distance<2.45 then
            local shift=last-base
            local target=shift*(min(.185/max(dt,.01),1.183/max(.001,distance)))
            curl=curl:Lerp(lag-target,1-math.exp(-dt*5.47))
            lag=lag:Lerp(target,1-math.exp(-dt*9.8))
        else
            -- Leftover frost dissolves at the old position on a swap. Do
            -- not stretch a haze strand between two distant positions.
            pool.mistOld,pool.mistSwap=last,t
            lag,curl=V(),V()
        end
    elseif dt<0 or dt>=.19 or Display.reduce then lag,curl=V(),V() end
    pool.mistCurl=curl
    local motion=min(1,lag.Magnitude*.779+curl.Magnitude*.61)
    pool.mistLag,pool.mantleBase,pool.mantleTime=lag,base,t
    local bloom=(u.iceKick or 0)*(Display.reduce and .16 or 1)
    local swap=pool.mistSwap and clamp((t-pool.mistSwap)/.273,0,1) or 1
    if swap<1 then
        local p=pool.mistOld+up*(.36+.72*swap)
        haze(pool,true,p,4.28-1.33*swap,1.43+swap,0,.56*(1-swap),cyan)
        for j=1,4 do
            local phi=j*2.4
            local tip=p+V(cos(phi),.59+.34*sin(phi),sin(phi))*(.93+1.31*swap)
            shard(s,"ShedRime",tip-up*(.46-.35*swap),tip,.132,swap)
        end
    end
    local r=(1.56+.104*sin(drift*2.16)-.369*power+.359*bloom+.097*motion)*energy*(.669+.331*ease(swap))
    -- A low, broken bank of cold air, with separate lift and drift for
    -- each puff. The lee side trails a turn for a fraction of a second.
    if not pool.light and not pool.preview then
        for i=1,5 do
            local k=drift*(.361+.022*i)+i*2.4+.19*sin(i*1.32+drift)
            local rise=.5+.5*cos(k*3.07+.37*i)
            local radius=r*(.788+.238*rise)
            local foot=base+V(cos(k)*radius,.154+.314*rise,sin(k)*radius)+lag*(.69+.56*rise)+curl*(.51*rise)
            haze(pool,true,foot,3.528+.737*rise+.239*motion,1.61+.833*rise,.34*sin(k*2)+.131*i,
                (.529+.153*rise+.063*bloom)*energy*(.531+.469*swap),i%2==1 and rgb(68,158,244) or rgb(175,243,255))
        end
        local tail=lag*1.49+curl*.757
        haze(pool,true,base+tail+up*(.348+lift*.517*pulse),4.739+.78*motion,1.594+.541*pulse,
            .197*tail.Z,.439+.217*motion+.146*pulse,blue)
    end
    -- Instead of a closed ring, draw short spirals from leaf level up
    -- along the flanks. The front breaks off below the eyes.
    for i=1,pool.light and 2 or 3 do
        local f=(drift*(.341+.027*i)+i*.339)%1
        local life=sin(pi*f)
        local a=drift*(.75+.079*i)+i*2.167+.81*f+.206*sin(i+drift*2.07)
        local height=.218+f*(.976+.214*i)+.218*power+.37*pulse
        local cf=F(base+lag*(1-.63*f))*A(0,a,0)
        local span=r*(.92+.19*sin(4.91*f+i))
        local rise=.227+.622*f+.411*power
        local from=cf*V(-span,height-.208,.3*span)+lag*.37+curl*(.59*(1-f))
        local elbow=cf*V(-1.15*span,height+.04,-.77*span)
        local arch=cf*V(-.06*span,height+.376*rise,-1.433*span)
        local to=cf*V(span*(.62-.37*power),min(2.081,height+rise),-span*.67)
        if not pool.preview then
            beam(pool,"RimeMist",from,elbow,arch,to,.59+.25*life,1-(.123+.078*power)*life,4)
            if not pool.light then
                local bend=.21*sin(7*f+2*i+drift)
                local far=to+up*(.28*bend)-cf.LookVector*.192
                beam(pool,"VaporFold",from,elbow+up*bend,arch-up*.317+curl*.466,far,
                    .243+.269*motion,1-(.193+.16*pulse)*life,4)
                beam(pool,"VaporEdge",from+up*.041,elbow+up*.26,arch-up*.133,to,.141+.105*power,1-.338*life,1)
            end
            stream(s,"MistThread",from,elbow,arch+up*.079,to,.041+.039*power,1-.647*life,true)
        end
        haze(pool,true,arch:Lerp(elbow,.38),2.573,2.39+.37*f,.71*sin(a),.447*life,sky)
        haze(pool,true,to,1.856,1.814+.65*power,.58*cos(a),(.333+.153*power)*life,cyan)
    end
    if u.iceHead then
        local rear=u.iceHead
        haze(pool,true,rear*V(-1.316,-.12,0),3.35,3.229,.28,.422+.163*power+.127*pulse,blue)
        for sign=-1,1,2 do
            local p=rear*V(-1.35,.127+.262*sin(2.7*drift+sign),sign*.863)
            haze(pool,true,p,1.739,1.807+.324*power,.61*sign,.389+.172*power,cyan)
            if not pool.light and not pool.preview then
                local t=.5+.5*sin(2.31*drift+sign)
                local ankle=base+rear.LookVector*(sign*1.12)+lag*.71+up*.31
                local b=rear*V(-1.58,-2.18,sign*(1.914-.36*t))
                local c=rear*V(-2.89,-1.1+.61*t,sign*.87)
                local top=rear*V(-1.84,-.051+.593*t,sign*.632)
                beam(pool,"CrystalVapor",ankle,b,c,top,.392+.11*t,.766+.087*t,4)
                beam(pool,"HaloWisp",ankle-up*.11,b+up*.14,c,top,.084,.31+.23*t,2)
            end
        end
        if not pool.light and not pool.preview and u.iceCuts and u.iceRoots then
            local n=#u.iceCuts
            for j,tip in ipairs(u.iceCuts) do
                local root=u.iceRoots[j]
                local radial=tip-root
                local wave=(drift*.829-(j-1)/n)%1
                local flash=clamp((lift-.318)*1.86,0,1)
                local front=pulse>.04 and flash or clamp(wave*2.84,0,1)
                local strength=sin(pi*front)*(.61+.19*power+.196*pulse)
                if strength>.052 then
                    local a=root:Lerp(tip,front*.683)
                    local b=root:Lerp(tip,.116+.924*front)
                    beam(pool,"FanPulse",a,a+radial*.127,b-radial*.069,b,.107,1-strength,2)
                    if wave<.274 then
                        local near=u.iceCuts[j%n+1]
                        local k=rear.RightVector*(-.235-.121*sin(4*drift+j))
                        beam(pool,"FanArc",tip,tip+k,near+k,near,.056,1-.713*strength,4)
                    end
                end
                if wave<.29 then
                    local t=wave/.29
                    local p=tip+radial*(.09+.493*t)-up*(t*t*.724)-rear.RightVector*(.279*t)+lag*.26
                    shard(s,"FanFleck",p,p+radial*.175,.097,1-.859*sin(pi*t),cyan)
                end
            end
            if pulse>.017 then
                local p=rear*V(-1.189,-2.263+2.628*lift,0)
                haze(pool,true,p,3.611,1.808,.218,.62*pulse,cyan)
                for sign=-1,1,2 do
                    local start=base+up*.31+rear.LookVector*sign
                    local tip=rear*V(-1.33,-2.243+2.61*lift,1.068*sign)
                    beam(pool,"FullChill",start,start+up*.67,tip-rear.RightVector*.616,tip,.208,1-.791*pulse,2)
                end
            end
        end
    end
    for j=1,pool.light and 3 or 5 do
        local f=(drift*(.213+.021*j)+.382*j)%1
        local angle=2.4*j+.812*drift+.79*f
        local lift=sin(pi*f)
        local radius=r+.263+.26*sin(3.846*f+j)
        local pos=base+V(cos(angle)*radius,.18+f*(2.091+.231*power),sin(angle)*radius)+lag*(1-f)
        glass(s,"FrostShard","HaloShard",F(pos)*A(drift*2.4,angle,1.146+.337*sin(angle*2)),
            V(.193+.253*lift,.131,.119)*(.82+.23*power+.187*pulse),1-lift*.861,cyan)
    end
    if pool.light then return end
    for j=1,8 do
        local f=(drift*(.294+.048*j)+.618*j)%1
        local a=2.4*j-drift*.621+f*.914
        local k=(r+.116+.271*cos(7*f+j))*(1+.17*f)
        local p=base+V(k*cos(a),.22+f*(1.53+.54*cos(j)),k*sin(a))+lag*(1-f)+curl*.23
        local life=sin(pi*f)^.83
        if j%4==0 then
            glint(s,p,.13+.096*life,1-.792*life)
        else
            shard(s,"HaloSnow",p,p+V(.063*sin(a),.091+.114*life,.093*cos(a)),.081,1-.827*life)
        end
    end
end
-- All three mouths and crystal fans charge alike. The private mantle is
-- deliberately separate from these public shooting cues.
local function prime(s,u,t)
    local pressure=u.rimePress or 0
    local kick=u.iceKick or 0
    if not u.iceHead or not u.iceCuts or pressure+kick<.032 then return end
    local pool=s.seeds
    local head=u.iceHead
    local port=F(u.frostPort)*(head-head.Position)
    local intensity=pressure+.41*kick
    haze(pool,false,u.frostPort,1.596,1.67,0,.472*intensity,cyan)
    if pressure>.09 then
        local size=pressure*.41
        dot(s,"FrostFocus",port*F(.02,0,0),V(.219,size,size),frost,.84-.713*pressure)
        for j=1,#u.iceCuts do
            local f=ease((pressure-.071*(j-1))/.443)
            if f>.01 and (not pool.light or j%2==1) then
                local a=u.iceRoots[j]
                local tip=u.iceCuts[j]
                local radial=tip-a
                local p=a:Lerp(tip,.637)+radial*.409
                local ridge=radial:Cross(head.RightVector)
                local q=p+ridge*.154
                local r=p-ridge*.154
                beam(pool,"PrismCharge",q,q+radial*.073,r+radial*.067,r,.124,1-.832*f,2)
                if not pool.light and j%2==1 then
                    haze(pool,false,tip,1.026,1.383,.219,.294*f,cyan)
                end
            end
        end
        for sign=-1,1,2 do
            local radius=1.028-.394*pressure
            local start=head*V(-.708,-.658,sign*1.137)
            beam(pool,"ColdIntake",start,head*V(-.21,-1.23,sign*1.616),
                port*V(.298,-.61,sign*radius),port*V(.071,0,.15*sign),.084,1-pressure*.724,4)
        end
    end
end
-- Public crystals stay identical on all opposing bodies. Larger fog and
-- targeting marks are restricted to the local caster.
-- Preserve actor identity. Only the owner hears the ready and next-lance cues.
local function dressing(s,u,b,t,i,now)
    local base=u.now+up*.083
    local speed=math.sqrt((b.vx or 0)^2+(b.vy or 0)^2)
    if speed>1 then
        local f=arcFrame(base,V(b.vx,0,b.vy))
        for j=-1,1,2 do
            dot(s,"FrostSkate",f*F(-.76,0,j*.561)*A(0,.18*j,0),V(1.526,.033,.106),mode==2 and sky or frost,.48)
        end
    elseif not Display.reduce and not s.seeds.light then
        local cycle=(t+i*1.37)%5.7
        local u=ease(cycle/1.24)
        if cycle<1.24 and mode==1 then
            glass(s,"Plume","QuietFeather",F(base+V(.83+.59*sin(7*u),3.26*(1-u),.24))*A(.49,u*2,.77+u),V(.72,.304,.128),.14+.86*u^5)
        elseif cycle<1.24 then
            local dir=F(base)*A(0,.26*sin(pi*u),0)
            dot(s,"StillTwin",dir*F(0,.031,1.36),V(1.47,.047,1.66),deep,.474)
            for j=-1,1,2 do
                dot(s,"StillEye",dir*F(j*.244,.06,1.66-.45*sin(pi*u)),V(.163,.052,.288),cyan,1-.83*sin(pi*u))
            end
        end
    end
end
local function winterBreath(s,u,t,owner,b)
    local pool=s.seeds
    local base=u.now
    local charge=u.iceCharge or 0
    local dark=mode==2
    local clock=Display.reduce and .23*t or t
    local beat=sin(clock*2.38)
    local spin=clock*(dark and -1.39 or .81)
    local reflection=s.seat and s.actors[s.seat] and s.actors[s.seat]~=u
        and (s.actors[s.seat].reflection==u or s.actors[s.seat].echoRig==u)
    local f=(pool.light or reflection) and 1 or 2
    for i=1,f do
        local turn=spin+i*pi
        local rad=1.48+.096*beat
        local at=F(base)*A(0,turn,0)*F(rad,.25+.137*i+.082*beat,0)
        local p=at.Position
        glass(s,"Facet","DriftIce",at*A(0,pi/2,1.09+.21*cos(turn)),V(.297+.17*charge,.117,.096),.201+.223*sin(turn)^2)
        if not (pool.light or reflection) then
            local q=F(base)*A(0,turn,0)
            local a=q*V(-.33,.36,-rad)
            local b1=q*V(rad,.104,-rad)
            local b2=q*V(rad,.25,-.64)
            beam(pool,"IceEddy",a,b1,b2,p,dark and .083 or .121,.52-.17*charge,i)
        end
    end
    if pool.light or reflection then return end
    if owner then
        local w=1+.12*beat+.21*charge
        haze(pool,true,base+up*.164,3.56*w,1.35*w,spin*.16,.14+.118*charge,dark and blue or sky)
        if u.frostPort and u.iceHead and b and C.swapAimLeft(b,t)>.68 then
            local k=ease((C.swapAimLeft(b,t)-.68)/.32)
            local muzzle=u.frostPort
            local dir=u.iceHead.RightVector
            beam(pool,"SightGlint",muzzle,muzzle+dir*.39,muzzle+dir*.86,muzzle+dir*1.36,.106,1-.88*k,2)
        end
    end
    local k=(clock*.466+.193)%1
    local float=F(base)*A(0,spin*.97+1.76,0)*F(1.67+.092*sin(4*pi*k),.47+k*1.27,0)
    glass(s,"Plume","SnowDown",float*A(.18*sin(spin),-.41,cos(spin)*.63),V(.532,.49,.37),1-.71*sin(k*pi)^.7)
    if u.iceHead and charge>.061 and not Display.reduce then
        local chargePulse=clamp(charge*1.59-.08,0,1)
        for i=1,3 do
            local f=ease((chargePulse-(i-1)*.252)*2.04)
            if f>.02 then
                local y=.733-(i-1)*.387
                for sign=-1,1,2 do
                    local a=u.iceHead*V(-.46,y-.133,1.19*sign)
                    local q=u.iceHead*V(-1.494,y+.127,1.123*sign)
                    local b=u.iceHead*V(-.826,y+.24,1.24*sign)
                    local c=u.iceHead*V(-1.278,y-.274,1.19*sign)
                    beam(pool,"FeatherLight",a,b,c,q,.053,1-.78*f,2)
                    if i==2 and u.iceHeavy then glint(s,q,.236*f,.891-.71*f) end
                end
            end
        end
    end
    if u.iceHead and charge>.16 then
        local lip=F(u.frostPort)*(u.iceHead-u.iceHead.Position)
        for j=1,3 do
            local socket=lip*A(spin+j*2*pi/3,0,0)
            local x=1-charge
            glass(s,"Facet","SixthPrism",socket*F(-.138+.36*x,.286+.446*x,0)*A(0,0,-.56),
                V(.46,.114,.121)*charge,.135+.71*x)
        end
    end
    if not owner or not b then return end
    local aim=C.swapAimLeft(b,t)
    if aim>0 and u.frostPort then
        local enemy=pool.v.balls[3-s.seat]
        local target=enemy and C.visibleTarget(b,enemy)
        if target then
            local lock=point(s,target.x,target.y,.157)
            for j=0,3 do
                local mark=F(lock)*A(0,j*pi/2+.785+aim*.13,0)*F(-2.05-.448*aim,0,0)
                glass(s,"Facet","MirrorAim",mark,V(.662,.119,.307),.214+.777*(1-aim)^3)
            end
        end
    end
end
-- Body and wing reactions are additive to the real charge and recoil.
-- All visible rigs get the same cues unless this is the shooter's own HUD.
function Twin.feathers(s,unit,b,host,idx,seat,t,now)
    if not (unit.iceHead and unit.now) or s.seeds.v.result then return end
    local pool=s.seeds
    local own=s.seat==seat
    local short=pool.light or Display.reduce
    local head=unit.iceHead
    local night=mode==2
    local active=own and b.frostUsed and b.mirror
    local contact=pool.resonance and pool.resonance[seat]
    local delay=own and .052*idx or 0
    local pulse=contact and sin(pi*clamp((now-contact.at-delay)/.293,0,1)) or 0
    local echo=unit.iceHeavy and not b.pending and .41 or 0
    local hold=unit.iceCharge or 0
    local quiet=not Display.reduce and not b.pending and not b.frostUsed and now-(host.fire or -20)>1.34
    local idle=quiet and clamp(((t+1.3)%7.9-.42)/1.11,0,1) or 0
    local iris=sin(pi*idle)
    if iris<.001 then iris=0 end
    if pulse>.01 then
        unit.winterFan=(night and -1 or 1)*pulse*(contact.trio and 1.05 or .67)
        unit.winterNod=(night and -.37 or .33)*pulse
    end
    if active and idx<=1 and not short and not b.pending and not host.readyPose and now-(host.fire or -20)>1.26 then
        local peer=idx==0 and host.reflection or host
        if peer and peer.now then
            local target=peer.now-unit.now
            if target.Magnitude>.05 then
                local u=((t+1.3)%5.8-.186*idx)/.951
                local turn=sin(pi*clamp(u,0,1))^2
                unit.winterTurn=-.264*turn*target.Unit:Dot(head.ZVector)
                unit.twinLids=sin(pi*clamp((u-.461)/.214,0,1))
                unit.winterNod=(unit.winterNod or 0)+(night and -.456 or .393)*turn
                if turn>.03 then
                    local root=unit.now+up*.162
                    local arc=target.Unit*min(1.967,target.Magnitude*.415)*turn
                    beam(pool,"PairWake",root,root-head.ZVector*.73,root+arc*.63,root+arc,.057,1-.583*turn,2,.019)
                end
            end
        end
    end
    if iris>0 then
        unit.winterNod=iris*(night and -.47 or .63)
        unit.twinLids=night and ease(idle/.26)*(1-ease((idle-.62)/.143)) or sin(pi*clamp((idle-.58)/.18,0,1))
        if night then
            dot(s,"IdleWater",F(unit.now+up*.141),V(3.7,.054,2.9),deep,1-.58*iris)
            if not short then
                local ref=F(unit.now+up*.16)*A(1.56,0,.07)
                projection(pool,"IdleWater"..seat..idx,mode,ref,0,0,.247*iris,false,true)
                for j=-1,1,2 do
                    local blink=1-ease((idle-.09)/.22)*(1-ease((idle-.51)/.14))
                    dot(s,"IdleReflection",ref*F(.471*j,.53,0),V(.097,.147,.061),frost,1-.74*blink*iris)
                end
            end
        end
        local a=night and F(unit.now+up*(.31+3.92*ease(idle))):Lerp(head*F(-.24,1.43,0),ease(idle)) or
            head*F(-.69+.43*idle,1.08+.77*iris,-.27*iris)
        glass(s,"Pearl","IdlePearl",a,V(.307,.369,.308),1-iris)
        dot(s,"IdleCounterlight",a*F(.032,.083,.061),V(.131,.144,.167),night and rgb(255,234,184) or rgb(16,42,108),1-iris)
    end
    if active or pulse>.04 or echo>0 then
        local lum=clamp(.24+.61*pulse+.24*echo+.061*sin(t*4.64),0,.96)
        local col=night and rgb(242,245,255) or rgb(18,51,125)
        local at=head*F(-.912,1.038,.123)
        local span=unit==host and 1 or .74
        dot(s,"TwinCrown",at,V(.21,.249,.19)*span,col,1-lum)
        for side=-1,1,2 do
            local start=head*V(-.84,.34,side*.92)
            local tip=head*V(-1.58,.998+hold*.281,side*.717)
            rod(s,"TwinVein",start,tip,.047,col,1-lum)
            if not short and pulse>.035 then glint(s,tip,.39*pulse,.13) end
        end
    end
    if unit.frostPort and (echo>0 or hold>.23) and not pool.light then
        local at=F(unit.frostPort)*head.Rotation
        local k=max(hold,echo)
        glass(s,night and "Facet" or "Pearl","CapturedDew",at*F(.076,0,0),V(.261,.449,.449)*k,1-.821*k)
        for j=1,3 do
            local f=at*A(2*pi*j/3+t*.615,0,0)
            local r=(1-.83*hold)*(.58+.15*j)
            local a=f*V(.051,r,.203)
            local d=f*V(.158,.09,.13)
            beam(pool,night and "ArmingCut" or "ArmingRay",a,a+up*.13,f*V(.07,r*.39,-.14),d,.067,1-k,night and 3 or 2)
        end
    end
end

function FX.draw(s,t,now,presenting)
    s.seeds.mistN,s.seeds.glowN=0,0
    local pool=s.seeds
    pool.flowN,pool.flowMax=0,pool.light and 96 or 202
    for _,u in ipairs(s.actors) do
        u.winterFan,u.winterNod,u.twinLids,u.winterTurn=nil,nil,nil,nil
        if u.reflection then u.reflection.winterTurn=nil u.reflection.twinLids=nil u.reflection.winterFan,u.reflection.winterNod=nil,nil end
        if u.echoRig then u.echoRig.winterTurn=nil u.echoRig.twinLids=nil u.echoRig.winterFan,u.echoRig.winterNod=nil,nil end
    end
    if pool.pierce then
        for id,mark in pairs(pool.pierce) do
            if t-mark.seen>.224 or t<mark.seen then pool.pierce[id]=nil end
        end
    end
    if presenting or not pool.v.balls then
        pool.wakes,pool.mantleBase,pool.coldHistory,pool.pierce=nil,nil,nil,nil
        pool.swapEchoes,pool.resonance,pool.heirs=nil,nil,nil
        pool.haloLevel,pool.haloAt,pool.mistOld,pool.mistSwap=nil,nil,nil,nil
        pool.mistLag,pool.mistCurl,pool.mantleTime,pool.rimeTraces=nil,nil,nil,nil
        return
    end
    if pool.resonance then
        for i=1,2 do
            local hit=pool.resonance[i]
            if hit then
                if now-hit.at>.45 then pool.resonance[i]=nil else Twin.convergence(s,hit,now) end
            end
        end
    end
    for i,b in ipairs(pool.v.balls) do
        local u=s.actors[i]
        if b.kind=="Frost" then
            selectStyle(u.frostStyle)
            if mode and not pool.v.result then dressing(s,u,b,t,i,now) end
            if u.frostFive and s.seat==i and not pool.v.result then mantle(s,u,t,b) end
            if s.seat==i and b.mirror then guide(s,u,b,t) end
            if s.seat==i and u.frostStyle and b.swapped and not pool.v.result then lockFeathers(s,u,b,t) end
            local function reveal(rig,g)
                selectStyle(rig.frostStyle)
                if rig.frostStyle then
                    Twin.feathers(s,rig,b,u,rig==u and 0 or rig==u.reflection and 1 or 2,i,t,now)
                    winterBreath(s,rig,t,rig==u and s.seat==i,b)
                end
                if u.frostFive then prime(s,rig,t) end
                shimmer(s,rig,g,t)
            end
            reveal(u,b.mirror)
            if u.reflection and b.mirror then reveal(u.reflection,b.mirror) end
            if u.echoRig and b.echo then reveal(u.echoRig,b.mirror) end
        end
    end
end
-- Retain a short path of world-space samples, not a cloud parented to
-- the moving tip. No history is shared between the caster and its images.
-- A short distance-indexed path in court space. Samples include the
-- muzzle hand-off and the change in elevation on approach. On packet
-- gaps only the missing tail is extrapolated, never the leading point.
local function trailPoint(rec,distance)
    local list=rec.track
    local target=rec.mileage-distance
    for j=#list,2,-1 do
        local a,b=list[j-1],list[j]
        if a.at<=target then
            return a.p:Lerp(b.p,clamp((target-a.at)/max(.0001,b.at-a.at),0,1))
        end
    end
    return list[1].p-rec.dir*(list[1].at-target)
end
local function recordTrail(rec,cf,length,scale)
    local p=cf.Position
    local list=rec.track
    local delta=list and (p-list[#list].p).Magnitude
    rec.dir=cf.RightVector
    rec.aft=(rec.heavy and 1.41 or .78)*scale
    rec.tail=length
    if not list or delta>length+1.7 then
        rec.track,rec.mileage={{at=0,p=p}},0
    elseif delta>.018 then
        rec.mileage=rec.mileage+delta
        list[#list+1]={at=rec.mileage,p=p}
        while #list>2 and (#list>24 or list[2].at<rec.mileage-14) do table.remove(list,1) end
    end
end
local function meltingTrail(pool,v,dt)
    local night=mode==2
    local alpha=dt/(v.heavy and (night and .24 or .3) or night and .15 or .18)
    if alpha<=0 or alpha>=1 or v.tail<v.aft+.4 then return end
    local k=ease(alpha)
    local endp=v.contact or trailPoint(v,0)
    local length=v.tail*(1-k)
    local power=v.heavy and 1.34 or 1
    local normal=V(-v.dir.Z,0,v.dir.X)
    for j=-1,1,2 do
        local lead=(j==1 and k or ease((alpha-.115)/.885))
        local distance=v.tail*(1-lead)
        local off=(normal*j+up*(j==1 and .656 or -.4))*power
        local start=trailPoint(v,distance)
        local a=trailPoint(v,distance*.738)+off*.697
        local b=trailPoint(v,distance*.29)-off*.473
        local curl=sin(pi*lead)
        local pos=trailPoint(v,distance*.517)
        local width=(.168-.119*lead)*power
        if night then
            -- The wake cleaves in two, leaving moving slivers in its gap.
            local rear=pos:Lerp(start,.49*k)+off*(.171+.476*curl)
            beam(pool,"BreakingFilament",start,a,rear-off*.154,rear,width, .22+.774*k,3)
            start=pos:Lerp(endp,.41*k)-off*curl*.22
            a=start:Lerp(b,.42)
        else
            -- The long strand winds back on itself, behind the moving tip.
            local elbow=pos+off*(.447+curl*.965)
            local arc=pos:Lerp(start,.721)+up*.34*curl
            beam(pool,"AfterCurl",start,arc+off*.73,elbow+off*.491,elbow,width*1.67,.329+.67*k,4)
            start=elbow
            a=pos:Lerp(endp,.51)-off*curl
            b=b-up*.22*curl
        end
        beam(pool,"DyingRibbon",start,a,b,endp,width,.19+.805*lead,j==1 and 2 or 3)
    end
    haze(pool,false,trailPoint(v,length*.344),1.87,1.196,.43*k,.27*(1-k),sky)
end
local function traceMist(pool,id,cf,length,heavy,t,spin,spread,scale)
    if pool.light or length<.75 or Display.reduce then return end
    pool.wakes=pool.wakes or {}
    local rec=pool.wakes[id]
    local life=mode and (heavy and (mode==1 and .42 or .34) or .236) or heavy and .35 or .22
    if not rec or t<rec.stamp or t-rec.stamp>life or rec.scheme~=mode then
        rec={life=life,samples={},next=t,heavy=heavy}
        pool.wakes[id]=rec
    end
    rec.stamp,rec.spin,rec.spread,rec.scheme=t,spin,spread,mode
    if mode then recordTrail(rec,cf,length,scale) end
    if rec.next>t then return rec end
    local path=rec.samples
    local n=heavy and 6 or 4
    if #path>=n then table.remove(path,1) end
    path[#path+1]={p=cf*V(-min(length*.65,heavy and 2.08 or 1.18),0,0),at=t}
    rec.next=t+life/n-.003
    return rec
end
local function exhale(pool,t)
    if not pool.wakes then return end
    for id,v in pairs(pool.wakes) do
        local dt=t-v.stamp
        if dt<0 or dt>v.life or pool.light or Display.reduce then
            pool.wakes[id]=nil
        else
            selectStyle(v.scheme,not v.heavy)
            if v.track and not v.echo then meltingTrail(pool,v,dt) end
            for j,sample in ipairs(v.samples) do
                local f=(t-sample.at)/v.life
                if f>=0 and f<1 then
                    local a=2.61*sample.at+id
                    local size=(v.heavy and 1.28 or .91)*(.79+.651*f)
                    local p=sample.p+V(.28*cos(a),.31+.37*sin(4.3*a),.39*sin(a))*f
                    haze(pool,false,p,2.487*size,1.926*size,sin(a)+.71*f,
                        (v.echo and .129 or .297+.077*sin(a*3))*(1-f)^1.27,f>.39 and sky or cyan)
                end
            end
        end
    end
end

local heights={Nut=1.576,Melon=1.424,Husk=1.53,Torch=2.147,Frost=2.618}
-- Paired light is anchored to a confirmed volley, not to the newest
-- bullet. The three paths are driven by the actual angles when known.
function Twin.convergence(s,h,now)
    local age=now-h.at
    local v=s.seeds.v
    if age<0 or age>.443 or v.result then return end
    local target=s.actors[h.seat]
    if not target or not target.now then return end
    local night=h.style==2
    local crowded=s.seeds.light or Display.reduce
    local jolt=clamp((age-.015)/.141,0,1)
    local t=ease(jolt)
    local more=h.trio and 3 or 2
    local r=night and 2.53-1.25*t or 1.21+.21*t
    local at=target.now+up*(heights[target.kind] or 2.41)
    local m=F(at+V(0,.281,-.93))*A(-.755,0,night and -.142 or .117)
    local k=ease((age-.161)/.117)
    local f=ease((age-.243)/.195)
    local show=ease(age/.036)*(1-f)
    if show<.012 then return end
    if h.leader and (h.leader.artLimit or 1)<age and age>.162 then
        show=show*(1-ease((age-h.leader.artLimit)/.098))
    end
    if show<.016 then return end
    selectStyle(h.style)
    local angle=night and -.47*k or .43*k
    for j=1,more do
        local d=h.leader and h.leader.angles and h.leader.angles[j]
        local a=(j-1)*2*pi/more+1.42
        local heading=d and math.atan2(-d.Z,d.X) or a
        local drift=math.atan2(sin(a-heading),cos(a-heading))
        local cf=m*A(0,0,heading+t*drift+angle)
        local tip=cf*F(r*(night and 1-.924*k or 1+.609*k),.016,.22*j)
        local alt=j==2
        selectStyle(alt and 3-h.style or h.style)
        local l=1-.65*f
        if night then
            local pane=tip*A(0,k*1.46,.11)
            glass(s,"IceMirror","VeiledMirror",pane,V(.793,1.998,.102)*l,1-.76*show)
            glass(s,"Crescent","SliverMoon",pane*F(-.122,.01,.108),V(.68,1.31,.086)*l,1-.978*show)
        else
            for sign=-1,1,2 do
                local arm=tip*A(.18*sign,0,sign*(.064+.39*k))
                glass(s,"TwinQuill","DividedPlume",arm*F(.153,sign*.207*k,0),V(1.88,.51,.183)*l,1-.973*show)
            end
        end
        if not crowded then
            local a1=cf*V(.14,.096,.12)
            local endp=tip.Position
            beam(s.seeds,"ResonantArc",a1,cf*V(.457,.748,.15),cf*V(1.053,.588,.112),endp,.121,1-.88*show,2)
        end
    end
    selectStyle(h.style)
    local d=sin(pi*clamp((age-.109)/.275,0,1))
    if d>.025 then
        local c=m*A(0,0,night and -.78*t or .87*t)
        for sign=-1,1,2 do
            local q=c*A(0,0,sign>0 and pi or 0)
            selectStyle(sign>0 and 1 or 2)
            glass(s,"Crescent","JoinedMoon",q*F(.281*d,0,.421),V(.737,1.55,.19)*d,1-.91*show)
        end
        selectStyle(h.style)
        glint(s,m*V(0,0,.56),d*(h.trio and 1.14 or .75),1-show*.82)
    end
end

-- Elliptical cross sections in world studs. These affect the picture only.
local sections={Nut={1.29,1.149},Melon={1.411,1.233},Husk={1.425,1.216},
    Torch={1.201,1.13},Frost={1.302,1.219}}
local function profile(s,seat,d)
    local u=s.actors[seat]
    local kind=u and u.kind
    local h=heights[kind] or 2.462
    local radii=sections[kind]
    if not radii then return h,1.251 end
    local a,b=radii[1],radii[2]
    return h,1/sqrt((d.X/a)^2+(d.Z/b)^2)
end
local function surface(r,offset)
    local side=clamp(offset,-.834*r,.834*r)
    return side,sqrt(max(0,r*r-side*side))
end
local function incoming(e)
    local d=V(e.nx or 1,0,e.ny or 0)
    return d.Magnitude>.0001 and d.Unit or V(1,0,0)
end
local function contactPoint(s,e,d)
    local h,r=profile(s,e.seat,d)
    local side,depth=surface(r,(e.frostOffset or 0)*s.field.scale)
    local mid=point(s,e.x,e.y,h)+V(-d.Z,0,d.X)*side
    return mid-d*depth,mid+d*depth
end
-- Use the closest visible silhouette, including both images. A miss
-- follows a continuous path back out and cannot identify the real plant.
local function approach(s,q,cf,heavy,scale,lead)
    local ball=s.seeds.v.balls[3-q.owner]
    local d=cf.RightVector
    local normal=V(-d.Z,0,d.X)
    local height,r=profile(s,3-q.owner,d)
    local reach=(C.radius+(heavy and 5.58 or 4))*s.field.scale
    local dist,offset,hold,passed=math.huge,0,0,1
    local ahead=lead*s.field.scale
    local function check(z)
        if not z then return end
        local gap=cf.Position-point(s,z.x,z.y,2.691)
        local across=gap:Dot(normal)
        local along=-gap:Dot(d)
        if abs(across)>=reach+.82 or along< -4.9 then return end
        -- Clients extrapolate for up to 48 ms between snapshots. Only
        -- shorten that prediction if the path crosses a possible entry.
        -- A subsequent snapshot that travelled through a copy wins.
        local stop=0
        if abs(across)<=reach then
            local plane=sqrt(max(0,reach^2-across^2))
            if along+ahead>=plane-.0001 then
                stop=clamp(plane-along,0,ahead)
                along=along+stop
            end
        end
        local mag=sqrt(along^2+across^2)
        if mag<dist then
            dist,offset,hold,passed=mag,across,stop,1-ease(-along/4.9)
        end
    end
    check(ball)
    check(ball.mirror)
    check(ball.echo)
    local alignment=(1-ease((abs(offset)-reach)/.82))*passed
    local near=ease((5.34-dist)/(5.34-reach))*alignment
    local blend=ease((9.13-dist)/(9.13-reach))*alignment
    local side,depth=surface(r,offset)
    local nose=(heavy and 2.15 or 1.175)*scale
    local gap=sqrt(max(0,reach^2-offset^2))
    local pull=(nose+depth-gap)*blend+hold
    return cf+up*((height-2.691)*blend)+normal*((side-offset)*blend)-d*pull,near,pull
end
-- Cold on the victim follows the attacking loadout. Draw at every visible
-- silhouette so these decorations cannot identify the opposing original.
local function etched(s,base,height,n,lost,fade,t)
    local low=s.seeds.light
    if n>=1 then
        local foot=base+up*.12
        for side=-1,1,2 do
            local ray=V(.781*side,0,.625)
            local p=foot+ray*.94
            local k=.69+.042*n
            local tip=p+up*height*k
            local mid=p+ray*.381+up*height*.278
            local edge=tip+ray*.24+V(0,0,.22)
            beam(s.seeds,"ColdEtch",p,mid,edge,tip,.072+.012*n,.71-.069*n,2)
            if n>=3 and not low then
                local joint=mid:Lerp(edge,.486)
                local leaf=joint+V(.31*side,.39,.188)
                rod(s,"ChillFissure",joint,leaf,.057,cyan,.32)
                rod(s,"ChillFissure",leaf,leaf+V(-.116*side,.227,.091),.036,frost,.181)
            end
        end
        if n>=4 then
            local pulse=.62+.41*cos(t*3.313)
            haze(s.seeds,false,base+up*.348,4.102,1.917,0,.285*pulse,sky)
            if n>=5 and not low then
                local turn=Display.reduce and .28 or t*.693
                for j=1,n-2 do
                    local a=j*2*pi/(n-2)+turn
                    local ray=V(cos(a),0,sin(a))
                    local p=foot+ray*1.516+up*(.491+.133*sin(a*3.17))
                    shard(s,"FrostPetal",p,p+up*(.47+.143*(n-4))+ray*.25,.205,.188)
                end
            end
        end
    end
    if lost and fade<1 and not low then
        local a=.31+2.39996*lost
        local p=base+V(1.419*cos(a),.47,1.419*sin(a))
        for i=1,4 do
            local pos=p+V(.641*cos(i*4),1.031-1.39*fade,.573*sin(i*4))*fade
            glass(s,"FrostShard","ThawShard",F(pos)*A(.28*i,fade*3,.46+i*1.427+fade*4),
                V(.314,.13,.106)*(1-.676*fade),.158+.815*fade)
        end
    end
end
function FX.status(s,t)
    local pool=s.seeds
    exhale(pool,t)
    for i,b in ipairs(pool.v.balls) do
        local u=s.actors[i]
        local enemy=s.actors[3-i]
        selectStyle(enemy and enemy.frostStyle)
        local n=b.frost
        if mode and b.frostStep and b.frostStep>t then
            local fade=1-clamp((b.frostStep-t)/.3,0,1)
            for j=1,3 do
                glass(s,"Facet","IceFoot",F(u.now+V(j*.475-.93,.14,.61))*A(.48,t+j,.76),V(.44,.208,.25),fade)
            end
            u.skating=true
        else u.skating=nil end
        local state
        if enemy and enemy.frostFive then
            pool.coldHistory=pool.coldHistory or {}
            state=pool.coldHistory[i] or {level=0}
            pool.coldHistory[i]=state
            if (n or 0)<state.level then
                state.lost,state.at=state.level,t
            end
            state.level=n or 0
        end
        if n~=nil or state and state.at and t-state.at<.227 then
            local function show(rig)
                if not rig then return end
                if n~=nil then paintCold(s,rig.now,n,t) end
                if mode and n and n>=3 then
                    local h=heights[u.kind] or 2.462
                    local face=F(rig.now+up*(h-.383))*A(-.82,0,0)
                    local chill=(n-2)*.25
                    local flat=Display.reduce or pool.light
                    for side=-1,1,2 do
                        local root=face*V(1.18*side,-.732,.18)
                        local rise=face*V(1.432*side,.057+.417*chill,.284)
                        local tip=face*V(1.291*side,.137+.863*chill,.328)
                        beam(pool,"IcyEdge",root,face*V(1.472*side,-.29,.177),rise,tip,
                            .116+.158*chill,.661-.32*chill,4)
                        if n==6 then
                            local q=face*F(1.302*side,-.53,.19)*A(.39,0,side*(mode==2 and .91 or 1.237))
                            glass(s,"Plume","RimeTiara",q,V(1.378,.691,.272),.313,sky)
                        end
                    end
                    if not flat and n>=4 then
                        haze(pool,false,rig.now+up*.581,3.48,1.361,.024,.146+.08*chill,cyan)
                        if n<6 and pool.flowN<pool.flowMax-41 then
                            -- Unstable fifth layer folds into two opposing
                            -- currents. Clear them as soon as the crown opens.
                            local spin=t*(mode==2 and -1 or 1)*(n==5 and 4.17 or 1.86)
                            local rad=1.61+(n==5 and .192*sin(spin*3) or .072)
                            local h=n==5 and 1.266 or .87
                            for sign=-1,1,2 do
                                local c=F(rig.now)*A(0,spin+(sign==1 and 0 or pi),0)
                                local tip=c*V(rad,h+.14*sign,0)
                                beam(pool,"ColdVortex",c*V(-rad,.127,0),c*V(-rad,.271,rad*1.38),
                                    c*V(rad,h*.611,rad*1.32),tip,n==5 and .151 or .104,n==5 and .31 or .526,4)
                                if n==5 then shard(s,"RimePin",tip,tip+up*.343,.089,.21,cyan) end
                            end
                        end
                    end
                end
                if mode and n and n>0 and not pool.light then
                    local light=Display.reduce and .16 or 1
                    local angle=t*(mode==2 and -.279 or .196)*light
                    for j=1,min(6,n) do
                        local plane=F(rig.now)*A(0,j*pi/3+angle,0)
                        local lift=.156+.177*j+.081*sin(4*t*light+j)
                        local mark=plane*F(1.493,lift,0)*A(0,pi/2,1.264)
                        local w=(.357+.038*n)
                        glass(s,mode==2 and "Facet" or "Vane","FrostScale",mark,V(w,.241,.272),.183+.065*sin(t+j))
                        if j<=3 or n==6 then
                            local a=plane*V(1.276,.147,.183)
                            local b=plane*V(1.439,.284,-.188)
                            local c=plane*V(1.493,.41,0)
                            beam(pool,"LeafFrost",a,b,c,mark.Position,.083,.337,2)
                        end
                    end
                end
                if state then
                    local h=heights[u.kind] or 2.462
                    etched(s,rig.now,h,state.level,state.lost,state.at and (t-state.at)/.227 or 1,t)
                end
            end
            show(u)
            show(u.reflection)
            show(u.echoRig)
        end
    end
end
-- Only the displayed shell changes. The server owns the trajectory and
-- collision radius, and images use exactly the same crystal as their caster.
-- A spike keeps travelling after a confirmed hit to finish its ice lane.
-- Shed the wide shell at contact so the exit cannot read as a second hit.
local function piercingCore(s,cf,phase,length,scale)
    glass(s,mode and "Facet" or "RimeDart","PiercedCore",cf*A(phase,0,0),V(2.427,.487,.487)*scale,.14,cyan)
    local ray=min(4.341,length)
    if ray<.186 then return end
    glass(s,"PolarJet","PiercedJet",cf*F(-.51*ray,0,0),V(ray,.392,.433),.227,sky)
    local axis=cf*A(-phase*.796,0,0)
    for sign=-1,1,2 do
        local r=sign*.482
        stream(s,"SplitWake",axis*V(-ray,r*.35,0),axis*V(-ray*.76,r,.24*sign),
            axis*V(-ray*.37,-r,.23*sign),axis*V(.33,r*.233,0),.116,.218,sign>0)
    end
end
-- A blade rocks out around its own socket before spinning with the other
-- three. It folds back toward the central lance as a target approaches.
local function wingFrame(cf,spin,j,spread,scale)
    local q=cf*A(spin+j*pi*.5,0,0)
    local r=mode and .336+(mode==1 and .395 or .281)*spread or .484+.456*spread
    local x=-.63-.134*spread+.126*cos(3.14159*j)+.037*sin(j*2.1)
    if mode then x=x-.164-.084*spread end
    return q*F((x+(mode and .192*cos(j*pi) or 0))*scale,r*scale,0)*A(.21+.126*sin(spin+j),0,mode and -.191*spread or -.042*spread)
end
local function wings(s,cf,spin,open,scale,tail)
    local pool=s.seeds
    for j=0,3 do
        local q=wingFrame(cf,spin,j,open,scale)
        local pulse=(.5+.5*cos(spin*2+j*pi))^4
        local size=mode==1 and V(2.23,.337,.147) or mode==2 and V(2.32,.28,.162) or V(2.403,.476,.276)
        glass(s,mode==1 and "Vane" or "PrismWing","OrbitBlade",q,size*scale,mode and (.16+.13*(j%2)) or .074,sky)
        local aft=q*V(-1.19*scale,.221*scale,0)
        local leading=q*V(1.19*scale,-.226*scale,0)
        if not pool.light and not pool.preview then
            local lip=q*V(.095*scale,.252*scale,0)
            beam(pool,"FinGleam",aft,aft:Lerp(lip,.71),lip,leading,(.063+.044*pulse)*scale,.427-.356*pulse,2)
            local link=cf*V(-.347*scale,0,0)
            if not mode then beam(pool,"BladeLink",link,link:Lerp(aft,.283),q*V(.531*scale,.023,0),q.Position,.059,.412,1) end
        end
        if not pool.preview and tail>.18 and (not mode or j%2==0) then
            local reach=min(tail,2.165+.557*sin(j*3.114+spin))
            local function previous(f)
                local hinge=wingFrame(cf,spin-f*(.91+.38*open),j,open,scale)
                return hinge*V(-1.19*scale-reach*f,.221*scale,0)
            end
            local a,b,c=previous(1),previous(.68),previous(.29)
            beam(pool,"BladeSlip",a,b,c,aft,.131*scale,.32-.187*pulse,j%2==1 and 2 or 1)
            if not pool.light then
                beam(pool,"BladeEcho",a,b+q.LookVector*.076,c,aft,.358*scale,.768-.13*pulse,4)
            end
        end
        if not pool.light and pulse>.52 and j%2==0 then
            glint(s,aft,.269*scale,.92-.811*pulse)
        end
    end
end
function Twin.facets(s,cf,spin,scale,open,dark)
    local a=cf*A(spin*.617,0,0)
    local siz=1.45*scale
    local glimmer=sin(spin*2.04)^6
    local col=dark and rgb(255,235,195) or rgb(20,48,117)
    dot(s,"OppositeCore",a*F(.187*siz,.112*siz,.079*siz),V(dark and 1.94 or 1.06,.119,.134)*siz,col,.058)
    if s.seeds.light then return end
    local front=siz*1.368
    if dark then
        glass(s,"Facet","LightlessEdge",a*F(-1.134*siz,0,0),V(1.384,.542,.388)*siz,.37)
    elseif glimmer>.38 then
        glint(s,a*V(.761*front,.24*scale,.319*scale),.287*glimmer*scale,.196)
    end
    for j=-1,1,2 do
        local c=a*A(j<0 and pi or 0,0,0)
        local shoulder=c*F(-.315*siz,(.244+(dark and .169 or .37)*open)*siz,.011)
        local roll=dark and .47-.32*open or -.034-.26*open
        local len=dark and 1.72 or 1.47
        glass(s,"TwinQuill","TwinFin",shoulder*A(.264,0,roll),V(len,.44,.206)*siz,.106)
        local f=front+.17*glimmer
        local p=c*V(f,.072,0)
        local b=c*V(f-.416,.783*scale,0)
        beam(s.seeds,"BowWave",p,p+up*.069,b+up*.042,b,.043*siz,.24+.28*open,2)
    end
end

local function lanceEdges(s,cf,spin,scale,open)
    local dark=mode==2
    Twin.facets(s,cf,spin,scale,open,dark)
    local r=scale*1.04
    local l=scale*3.18
    -- Separate a dark backing and a sharp rim even at the normal play zoom.
    local lit=dark and rgb(136,222,253) or rgb(255,225,142)
    local mid=cf*F(-.025*l,.11*r,.08*r)*A(.48,0,0)
    dot(s,"PrismShadow",mid,V(.97*l,.73*r,.83*r),dark and deep or blue,.13)
    for sign=-1,1,2 do
        local tip=mid*F(.14*l,sign*r*.487,.157*r)*A(0,0,-sign*(dark and .163 or .092))
        dot(s,"PrismBevel",tip,V(.756*l,.088*r,.086*r),lit,.082)
        glass(s,dark and "Facet" or "Plume","PrismFin",tip*F(-.42*l,sign*.11*r,0),V(.493*l,.29*r,.32*r),.12)
    end
    dot(s,"PrismVein",mid*F(l*(.453*open-.27),.33*r,.318*r),V(.332*l,.164*r,.116*r),lit,.015)
end
local function winterFlight(s,cf,heavy,spin,length,scale,open,five)
    if heavy then
        lanceEdges(s,cf,spin,scale,open)
        if five then return end
    end
    local dark=mode==2
    local r=scale*(heavy and 1.04 or five and .72 or .45)
    local l=scale*(heavy and 3.18 or five and 1.91 or 1.17)
    local f=cf*A(spin*(five and (dark and .632 or .32) or dark and 1.16 or .51),0,0)
    local moving=s.seeds.preview or not s.seeds.light
    for sign=-1,1,2 do
        local frame=f*A(sign==1 and 0 or pi,0,0)
        local a=.31+.69*open
        local pitch=five and (dark and .31 or .16) or dark and .51 or .328
        local tip=frame*F(-.235*l,r*(five and .185+.138*open or .394+.31*open),0)*A(.047,0,-a*pitch)
        glass(s,"Vane","RimeVane",tip,V(.62*l,.49*r,.535*r)*a,.112+.23*(1-open))
        if moving and not five and length>l*.58 then
            local pos=tip*V(-.262*l,.14*r,0)
            local endp=frame*V(-length*.943,r*.289,.096*r)
            if dark then
                local kink=frame*V(-length*.67,1.043*r,-.488*r)
                rod(s,"NightCut",endp,kink,.044*scale,blue,.318)
                rod(s,"ColdEdge",kink,pos,.064*scale,cyan,.131)
            elseif not s.seeds.preview then
                beam(s.seeds,"SilverFold",endp,frame*V(-length*.812,-.856*r,-.629*r),
                    frame*V(-length*.62,1.691*r,.546*r),pos,.21*r,.412,2)
            end
        end
    end
end
-- The V211 crystal carries the full attack. The short, split feathers
-- start at the shoulders and flex backwards, leaving the leading facets bare.
local function shoulderFeathers(s,cf,phase,scale,open,five,echo)
    local pool=s.seeds
    if open<.035 or scale<.055 or pool.n+pool.used>=pool.cap*.87 then return end
    local quiet=pool.light or Display.reduce or echo or pool.n+pool.used>=pool.cap*.63
    local night=mode==2
    local lift=open*(night and .89 or 1)
    local size=scale*(five and 1 or .694)
    local bank=-.776*cf.RightVector.X+(Display.reduce and 0 or .174*sin(phase*.79))
    local sweep=cf*A(bank,0,0)
    for sign=-1,1,2 do
        local wave=Display.reduce and 0 or sin(.93*phase+sign*.584)
        local base=sweep*F(-.902*size,sign*(.329+.29*lift)*size,.092*sign*size)
        local roll=sign*(.142+.138*wave)
        local length=(1.198+lift*(.978+.077*wave))*size
        local spread=sign*(.054+lift*(.224+.043*wave))
        local line=base*A(roll,0,-spread)
        local angle=A(0,pi,0)
        local opacity=ease(open/.72)*(echo and .49 or .837)
        glass(s,"Pinion","LancePlume",line*F(-length*.5,0,0)*angle,
            V(length,(.174+.281*lift)*size,.311*size),1-opacity)
        if not quiet then
            local barb=base*F(-.152*size,0,-.162*size)*A(-roll-.343,0,-spread*1.881)
            glass(s,"Pinion","LanceBarb",barb*F(-length*.339,0,0)*angle,
                V(length*.678,(.124+.183*lift)*size,.217*size),1-.764*opacity)
            beam(pool,"PlumeRachis",line*V(-length,.01,.012),line*V(-length*.682,.082*sign*size,.109*size),
                line*V(-length*.241,.023*sign*size,.091*size),base.Position,.048*size,1-.859*opacity,2,.009*size)
        end
    end
end

local function winterPearl(s,cf,heavy,age,phase,length,scale,echo)
    local dark=mode==2
    local w=heavy and .662 or .492
    local size=heavy and V(3.276,1.126,1.126) or V(1.20,1.026,1.026)
    local k=ease(age/.087)
    glass(s,heavy and "Facet" or "Pearl",heavy and "IceHarpoon" or "RimePearl",cf*A(phase,0,0),size*scale,.059)
    winterFlight(s,cf,heavy,phase,length,scale,k,false)
    if heavy then shoulderFeathers(s,cf,phase,scale,k,false,echo) end
    local head=cf*V(size.X*.49*scale,0,0)
    glint(s,head,(heavy and .438 or .24)*scale,.228)
    haze(s.seeds,false,cf.Position,2.024,1.746,phase,.263,sky)
    if length<.72 then return end
    glass(s,"PolarJet","FrostComet",cf*F(-length*.524,0,0)*A(phase,0,0),V(length*.873,w*.571,w*.607),dark and .281 or .346)
    if not s.seeds.preview then
        for j=0,1 do
            local q=cf*A(j*pi+phase*.648,0,0)
            local r=w*(dark and .67 or 1.27)
            local bend=r*(dark and .672 or 1.174)
            beam(s.seeds,"RibbonWake",q*V(-length,0,.133),q*V(-.69*length,bend,r),
                q*V(-.38*length,r,-bend),q*V(-.176,.33*r,0),w*(j==1 and .246 or .337),.237+.224*j,j+1)
            if j==1 and not (Display.reduce or s.seeds.light) then
                local x=.18+.726*((age*2.74)%1)
                local pos=q*V(-length*x,.614*r*sin(pi*x),r*(.521-x))
                glint(s,pos,.271*scale,1-.69*sin(pi*x))
            end
        end
    end
end
-- Both helices leave the socket on opposite sides of the same moving
-- axis. A thin highlight travels through each fold, then separates at
-- the cool end. Reuse four centre samples across all the ribbon layers.
local function winterTrail(s,cf,rec,phase,age,length,aft,width,heavy,echo)
    local pool=s.seeds
    local night=mode==2
    local low=pool.light or Display.reduce or echo or pool.flowN>pool.flowMax*.75
    local trail=length-aft
    local function position(t)
        local distance=aft+t*trail
        return rec and rec.track and trailPoint(rec,distance) or cf*V(-distance,0,0)
    end
    local tip,mid,back,tail=position(0),position(.319),position(.713),position(1)
    local axis=cf.RightVector
    local speed=Display.reduce and .22 or 1
    local clock=age*speed
    local bend=phase*(night and .548 or .289)
    local width0=width*(heavy and 1.116 or 1.025)*(echo and .624 or 1)
    if heavy and not low and trail>1.07 then
        local hand=cf.UpVector
        if night then
            for j=-1,1,2 do
                local k=j*width0*.39
                beam(pool,"ClosingCut",tail,back+hand*k*.16,mid+hand*k,tip+hand*k*.66,.061,.184,2)
            end
            rod(s,"DeepWake",back,mid,.149*width0,rgb(6,13,36),.316)
        else
            local x=(age*2.27)%1
            local c=position(.247+.58*x)
            local h=sin(pi*x)^2
            if h>.31 then
                dot(s,"SolarKnot",F(c),V(.245,.129,.097)*h,rgb(255,224,151),.07)
                glint(s,c,.397*h,.38)
            end
        end
    end
    local run=(tip-tail).Magnitude
    if run<.028 then return end
    -- The dense part ends at a fixed distance from the shoulder. Only
    -- mist and the narrow veils stretch to the far end of a long flight.
    local coreT=min(1,(heavy and 2.984 or 1.667)/max(.01,trail))
    local endCore=position(coreT)
    local front=tip-endCore
    if front.Magnitude>.02 then
        local cf0=arcFrame((tip+endCore)*.5,front)*A(bend,0,0)
        glass(s,"PolarJet","IceComet",cf0,V(front.Magnitude,.295*width0,.338*width0),night and .19 or .31)
        beam(pool,"JetHeart",endCore,position(coreT*.65),position(coreT*.25),tip,width0*.139,.163,2)
    end
    if not low then
        local jet=arcFrame((tip+tail)*.5,tip-tail)*A(-.42*bend,0,0)
        glass(s,"AuroraSail","AuroraFold",jet,V(run,1.25*width0,1.17*width0),night and .876 or .854)
        local arch=cf.UpVector*(night and -.31 or .434)*width0
        beam(pool,"VaporThread",tail,back+arch,mid-arch*.513,tip,width0*(night and .947 or 1.361),night and .604 or .74,3)
        if run>.255 then
            local u=(clock*(night and 3.26 or 2.03)+.37)%1
            local i=.982-.641*u
            local b=position(i-.323)
            local pulse=sin(pi*u)^.82
            beam(pool,"GlacialPulse",position(i),position(i-.101),position(i-.233),b,
                width0*(night and .174 or .236),1-.881*pulse,2)
            haze(pool,false,b,width0*2.31,width0*(night and 1.04 or 1.87),bend,.286*pulse,night and sky or frost)
        end
    end
    local function radial(a)
        return (cf.UpVector*cos(a)+cf.LookVector*sin(a))*width0
    end
    for j=-1,1,2 do
        local turn=bend+(j+1)*pi*.5
        local bias=sin(8.14*clock+2.29*j)
        local lag=sin(clock*5.18-1.78*j)
        local feather=night and .36 or (j==1 and 1.14 or .76)
        local a=tail+axis*trail*(.112+.095*j)+radial(turn+3.41+.38*lag)*(.577+.348*bias)
        local b=back+radial(turn+(night and 2.766 or 3.679))*(1.29+.48*bias)
        local c=mid+radial(turn+(night and .56 or .982))*(1.246+.133*j)
        local d=tip+radial(turn)*.491
        -- Separate a translucent veil and a narrow glint; avoid the
        -- pair of equally thick white wires at the thin end of the wake.
        local volume=width0*(night and .461 or .533)*(1+.235*j)
        if not night then b=b+radial(turn+2.49+lag*.42)*(.733+.318*j) end
        if night then
            -- Long, raked edges form a split shadow. Dawn keeps a full curl.
            a=a:Lerp(tail,.29)
            b=b:Lerp(back,.57)
            c=c:Lerp(mid,.31)
        end
        if not low or j==1 then beam(pool,"PolarRibbon",a,b,c,d,volume,.558+.074*j,j==1 and 4 or 3) end
        beam(pool,"CometThread",a,b,c,d,width0*(j==1 and .103 or .056),.308-.09*j,j==1 and 2 or 1)
        if not low then
            local split=(a+3*b+3*c+d)*.125
            local e=tail+radial(turn+2.37+.586*lag)*(.96+.486*bias)*feather
            local twist=back+radial(turn+3.46)*1.189
            if j==-1 then beam(pool,"SilkFork",e,twist,(a+2*b+c)*.25,split,.083*width0,.61+.14*bias,4) end
            if night then
                local slash=back+radial(turn+2.91)*.92
                local cleave=.5+.5*sin(clock*19.73+j*.823)
                shard(s,"NightCut",e,slash,width0*(.12+.08*cleave),.221,blue)
                rod(s,"ColdEdge",slash,slash:Lerp(split,.42+.56*cleave),.062*width0,cyan,.143)
                if heavy then
                    local after=slash+radial(turn+2.91)*(.62+.27*bias)
                    beam(pool,"ShardShadow",a,after,after+axis*.42,d,.39*width0,.29+.17*lag,3)
                end
            else
                local puff=radial(turn+.48*lag)
                local join=back+puff*(.76+.31*lag)
                local sweep=tail+puff*(1.61+.379*lag)
                beam(pool,"SilverFold",e,back-puff*1.79,sweep,join,width0*.371,.714,4)
                local mist=back:Lerp(tail,.27)+puff*.51
                haze(pool,false,mist,3.39*width0,1.81*width0,turn,.214+.091*lag,sky)
                beam(pool,"SilverQuill",join,join+axis*.681,c-radial(turn+.71)*.875,d,
                    width0*(.194+.072*j),.34,4)
            end
            local travel=(clock*((night and 3.469 or 2.224)+.141*j)+.264*j)%1
            local function silk(t)
                return a*(1-t)^3+b*(3*t*(1-t)^2)+c*(3*t*t*(1-t))+d*t^3
            end
            local l=max(0,travel-.24)
            local endp=silk(travel)
            if j==1 then beam(pool,"RacingIce",silk(l),silk(l+.31*(travel-l)),silk(l+.691*(travel-l)),endp,
                width0*.139,1-.93*sin(pi*travel),2) end
            -- Thin, broken highlights follow the actual moving fold. Keep
            -- one predominantly dark edge on the night ribbon.
            if pool.flowN<pool.flowMax-32 and run>1.24 then
                local t=(travel+.349+.11*j)%1
                local weight=sin(pi*t)^2
                local front=.13+t*.811
                local tintOffset=radial(turn+.32)*(night and .196 or .28)
                local f0=front-.109
                local root=silk(f0)+tintOffset
                local tip=silk(front)+tintOffset*.27
                beam(pool,"QuillGleam",root,silk(f0+.041)+tintOffset*.76,
                    silk(front-.033)+tintOffset*.56,tip,(night and .117 or .164)*width0,1-.914*weight,2)
                if j==-1 and weight>.61 then glint(s,tip,.267*width0,.87-.78*weight) end
            end
            if travel>.34 and travel<.66 and j==1 then glint(s,endp,.197,.216) end
        end
    end
    if low then return end
    for j=1,heavy and 6 or 4 do
        local t=(clock*((night and 1.741 or 1.327)+.132*j)+.618*j)%1
        local ray=radial(2.4*j+.56*clock)
        local p=position(t)+ray*(.674+t*(1.12+.567*sin(4*j)))
        local weight=sin(pi*t)^.72*(1-.312*t)
        if not night then p=p+up*(t*t*.524) else p=p-up*(t*t*.347) end
        local v=axis*(.187+.086*cos(j*3))+ray*.091*t
        if j%3==0 then
            glass(s,night and "Facet" or "Plume","SnowStreak",arcFrame(p,v)*A(clock*3+j,0,.147*sin(11*t)),
                V(heavy and .907 or .682,.361,.244)*weight,1-.85*weight)
        else
            shard(s,"CometChip",p-v,p+v,(.071+.087*weight)*width0,1-.86*weight)
        end
    end
end
local function crystalFlight(s,cf,heavy,age,phase,length,scale,span,near,history,echo)
    if scale<.02 then return end
    local pool=s.seeds
    local low=pool.light
    local r=(mode and (heavy and (mode==1 and .631 or .529) or .416) or heavy and .701 or .61)*scale
    local body=(mode and (heavy and (mode==1 and 4.65 or 5.06) or 2.38) or heavy and 4.30 or 2.35)*scale
    local spin=phase*(heavy and 1.032 or mode==2 and 1.337 or mode==1 and .648 or .871)+.283
    local frame=cf*A(spin,0,0)
    local key=heavy and "CrownLance" or "RimeDart"
    local aft=body*(mode and .328 or .362)
    local point=cf*V(body*.497,0,0)
    local opened=ease((age-.012)/.129)*(1-.779*near)
    local flash=max(1-ease(age/.116),near^3,(.5+.5*cos(spin*(mode and 1.49 or 3.0)))^8)
    glass(s,mode and "Facet" or key,key,frame,V(body,r*2,r*2),low and .073 or mode and .189-.059*flash or .309-.042*flash,cyan)
    if mode and not echo then winterFlight(s,cf,heavy,spin,length,scale,opened,true) end
    if not low then
        if mode then
            local phase0=.5-.5*cos(phase*1.316)
            if not echo and not Display.reduce then
                -- Cool blue rim on the thick shoulder, white incidence
                -- only at the tip. Leave most of the facets unlit.
                local v=frame*V(body*.332,0,0)
                local flow=sin(pi*phase0)
                local bulb=frame*V(-body*.11,0,0)
                haze(pool,false,bulb,4.53*r,3.971*r,phase,.322+.117*flow,mode==2 and blue or sky)
                beam(pool,"IceNeedle",bulb,frame.Position,v,point,.108*scale,.272-.181*flow,2)
                local y=r*(.469+.375*flow)
                local start=frame*V(body*(.21*phase0-.226),y,.177*r)
                local centre=frame*V(.103*body,.68*y,.45*r)
                local tip=frame*V(.411*body,.24*y,.018*r)
                beam(pool,"PrismCaustic",start,centre,tip,point,(heavy and .155 or .097)*scale,
                    1-(.39+.57*flow),2)
                if heavy and flow>.43 then
                    glint(s,centre,.413*scale,.163+.547*(1-flow))
                end
            end
            local p=frame*F(body*(-.114+.129*phase0),0,0)
            glass(s,"IceHeart","PrismHeart",p*A(-spin*1.46,0,0),V(body*.818,r*.63,r*.617),mode==2 and .153 or .218,frost)
            local dart=frame*V(body*(-.28+.672*phase0),0,0)
            haze(pool,false,dart,1.61*r,2.78*r,phase0,.469*sin(phase0*pi),cyan)
            for j=0,2 do
                local a=frame*A(j*2*pi/3+.086,0,0)
                local centre=a*V(-body*.049,.935*r,0)
                local seam=a*V(-body*.164,r*.941,-.115*r)
                local p1=a*V(.379*body,r*.265,.027*r)
                local head=a*V(.482*body,.018*r,0)
                local shine=(.5+.5*cos(spin+2.094*j))^4
                local fade=.63-.549*shine
                beam(pool,"CarvedRidge",seam,centre,p1,head,.049*scale,fade,2)
                if shine>.43 then
                    local cut=centre:Lerp(p1,phase0)
                    rod(s,"PrismGlaze",cut-a.LookVector*r*.309,cut+a.LookVector*r*.111+a.RightVector*.114,
                        .044*scale,frost,1-.794*shine)
                end
                if mode==2 and not echo and shine>.15 then
                    local crack=a*V(body*.072,r*.847,.048*r)
                    rod(s,"SapphireSeam",centre,crack,.042*scale,cyan,fade)
                    rod(s,"SapphireSeam",crack,a*V(.153*body,r*.58,-.329*r),.033*scale,sky,fade+.071)
                end
            end
        else
            glass(s,"IceHeart","PrismHeart",frame*F(.021*body,0,0),V(body*.882,r*1.469,r*1.469),.048,frost)
        end
        haze(pool,false,cf*V(-.162*body,0,0),r*4.26,r*4.31,0,.235+.096*flash,sky)
        haze(pool,false,point,r*1.79,r*1.87,0,.089+.241*flash,cyan)
        for i=0,1 do
            local q=frame*A(.152+i*pi,0,0)
            local progress=(phase*.49+i*.474)%1
            local function ridge(f)
                return q*V(body*(-.261+.733*f),r*(.97+.051*sin(f*pi)-.883*f^1.94),.031*r*f)
            end
            local pos=ridge(progress)
            local weight=sin(pi*progress)^1.66
            rod(s,"CrystalEdge",ridge(max(0,progress-.244)),pos,.046*scale,cyan,1-.96*weight)
            if i==0 and weight>.46 then glint(s,pos,.213*scale,.93-.82*weight) end
        end
    end
    if heavy then
        wings(s,cf,spin,opened,scale,length-2.025*scale)
        if mode then shoulderFeathers(s,cf,phase,scale,opened,true,echo) end
    end
    if (heavy or not low) and flash>.126 then
        glint(s,point,(heavy and .427 or .23)*scale*(.74+.57*flash),.943-.896*flash)
    end
    if length<=aft+.078 then return end
    local trail=length-aft
    local width=r*span
    if mode and not pool.preview then
        return winterTrail(s,cf,history,phase,age,length,aft,width,heavy,echo)
    end
    local jet=cf*F(-aft-trail*.5,0,0)
    local clock=Display.reduce and age*.32 or age
    local bend=phase*(mode==1 and .396 or mode==2 and .894 or .693)+.17*sin(clock*8.71)
    glass(s,"PolarJet","IceComet",jet*A(bend,0,0),V(trail,width*.693,width*.643),.219,cyan)
    if not low then
        glass(s,"AuroraSail","AuroraFold",jet*A(-bend*.693+.124,0,0),
            V(trail,2.45*width,2.17*width),.675+.063*cos(phase),blue)
        rod(s,"JetHeart",cf*V(-length*.95,0,0),cf*V(-aft,0,0),width*.117,frost,.134)
    end
    local n=heavy and not low and 4 or 2
    for j=0,n-1 do
        local angle=bend*(j%2==1 and -.82 or 1.06)+j*2.392
        local run=.982-.119*j+.047*sin(phase*1.43+j)
        local function orbit(x,spread)
            local a=angle+((mode==1 and 2.41 or mode==2 and 1.57 or 3.183)+.693*j)*x+.42*sin(phase+4.649*x)
            local r=width*spread*(1+.107*sin(x*11-clock*(10+j*2)+j))
            return cf*V(-aft-trail*x*run,r*cos(a),r*sin(a))
        end
        local last=orbit(1,.493+.181*j)
        local b=orbit(.764,1.077+.237*cos(phase*1.31+j))
        local c=orbit(.346,(heavy and 1.519 or 1.261)+.287*sin(phase+j))
        local front=orbit(0,heavy and .897 or .628)
        if pool.preview then
            shard(s,"CometFeather",last,orbit(.381,.786),width*.187,.387,cyan)
            rod(s,"CometThread",orbit(.424,.802),front,width*.082,frost,.168)
        else
            if not low then
                beam(pool,"PolarRibbon",last,b,c,front,width*(.697-.068*j),.503+.069*j,j%2==0 and 4 or 1)
                local v=(clock*(3.12+.43*j)+.417*j)%1
                local a=orbit(.953-.704*v,.849)
                local tip=orbit(.716-.693*v,.895)
                beam(pool,"RacingIce",a,a:Lerp(tip,.36)+cf.UpVector*.129,a:Lerp(tip,.69),tip,width*.138,
                    1-.98*sin(pi*v),2)
                -- De Casteljau at the midpoint keeps the fork attached
                -- while the leading ribbon twists and shortens.
                local mid=(last+3*b+3*c+front)*.125
                local stem=(b+2*c+front)*.25
                local split=orbit(.96,1.191+.349*sin(clock*9.6+j))
                beam(pool,"SilkFork",split,orbit(.779,1.266),2*mid-stem,mid,width*.103,
                    .483+.243*sin(clock*(8.6+j)+j*2.08),4)
            end
            beam(pool,"CometThread",last,b,c,front,width*(.153-.023*j),.128+.124*j,j%2==1 and 1 or 2)
        end
    end
    if low then return end
    -- Different rates carry chips off the trail. Never randomize per frame.
    for j=1,heavy and 9 or 5 do
        local f=(clock*(1.977+.211*j)+j*.618)%1
        local a=2.4*j+.831*clock
        local ray=cf.UpVector*cos(a)+cf.LookVector*sin(a)
        local pos=cf*V(-aft-trail*(.052+.899*f),0,0)+ray*width*(.617+f*(1.41+.737*cos(j)))
        local v=cf.RightVector*(.25+.174*sin(7*j))+ray*(.06+.175*f)
        local weight=sin(pi*f)^.608
        if j%3==0 then
            rod(s,"SnowStreak",pos-v*1.78,pos,width*.096,frost,1-.739*weight)
        else
            shard(s,"CometChip",pos-v*.536,pos+v*.487,width*(.074+(.146+.082*cos(j*2.11))*weight),1-.927*weight)
        end
    end
end
function FX.sample(s,u,t,age,heavy)
    selectStyle(u.frostStyle)
    if u.frostFive then mantle(s,u,t) end
    if age<0 or age>=1.13 then return end
    selectStyle(u.frostStyle,not heavy)
    local w=ease(age/.464)
    local pos=u.now+V(1.629+(heavy and 2.972 or 3.139)*w,2.692,0)
    if u.frostPort and age<.144 then pos=u.frostPort:Lerp(pos,ease(age/.144)) end
    local scale=(.41+.41*ease(age/.144))*(1-ease((age-.926)/.204))
    if not u.frostFive and mode then
        return winterPearl(s,F(pos),heavy,age,age*3.59,3.17*w*scale/.82,scale)
    end
    crystalFlight(s,F(pos),heavy,age*.381,age*3.59,(heavy and 3.611 or 3.214)*w*scale/.82,scale,w*scale/.82,0)
end
function FX.shot(s,q,t)
    local u=s.actors[q.owner]
    selectStyle(styleFor(s,q.owner,q.firstMirror),q.k=="Frost")
    local m=u
    if q.image then
        m=u.reflection
        if u.echoRig and q.origin==u.echoRig.uid then m=u.echoRig end
        if m and q.origin~=m.uid then m=nil end
    end
    local age=max(0,t-q.born)
    local lead=clamp(t-s.seeds.v.time,0,.048)*q.speed
    local p=point(s,q.x+q.nx*lead,q.y+q.ny*lead,2.691)
    local port=m and m.frostPort
    if age<.064 and port and (port-p).Magnitude<3.62 then
        p=port:Lerp(p,ease(age/.064))
    end
    local cf=F(p)*A(0,-math.atan2(q.ny,q.nx),0)
    local heavy=q.k=="Spike"
    local low=s.seeds.light
    local phase=age*(Display.reduce and 3 or heavy and 12.28 or 8.62)
    local span=ease(age/(heavy and .14 or .096))
    local scale=.56+.44*ease(age/.049)
    local length=(heavy and 6.164 or 3.682)*span
    -- While the shot clears the face, constrain its wake to the visible path.
    local clear=max(.016,q.speed*s.field.scale*age-.615)
    if port and age<.134 then clear=min(clear,max(.016,(p-port):Dot(cf.RightVector))) end
    length=min(length,clear)
    if u.frostFive then
        local pool=s.seeds
        if heavy and q.struck then
            pool.pierce=pool.pierce or {}
            local mark=pool.pierce[q.id]
            if not mark then mark={at=t} pool.pierce[q.id]=mark end
            mark.seen=t
            local emerge=ease((t-mark.at-.108)/.053)
            if emerge>.018 then
                local h=profile(s,3-q.owner,cf.RightVector)
                local exit=mark.exit or p+up*(h-2.691)
                local path=max(0,(p-exit):Dot(cf.RightVector))
                local pos=exit+cf.RightVector*path*emerge
                piercingCore(s,F(pos)*(cf-cf.Position),phase,min(clear,5.71)*emerge,scale*(.581+.419*emerge))
            end
            return
        end
        local launch=(heavy and .761 or .44)*(1-ease(age/.064))
        local frame,near,pull=approach(s,q,cf,heavy,scale,lead)
        local echo=mode and s.seat==q.owner and q.image
        local cap=mode and (heavy and (mode==1 and 11.42 or 10.31) or mode==1 and 7.034 or 6.46) or (heavy and 8.5 or 5.5)
        if echo then
            cap=cap*(heavy and (q.firstMirror and .732 or .565) or (q.firstMirror and .749 or .621))
        end
        if heavy and mode and s.seeds.v.buds then
            for _,a in ipairs(s.seeds.v.buds) do
                if a~=q and a.owner==q.owner and (a.k=="Frost" or a.k=="Spike") and not a.struck then
                    local dist=(a.x-q.x)^2+(a.y-q.y)^2
                    if dist<256 then cap=cap*(echo and .617 or .882) break end
                end
            end
        end
        local trail=min(max(.016,clear-pull),cap*span)
        local spin=phase+(q.born*3.437)%(2*pi)+(Display.reduce and 0 or .59*near^2)
        frame=frame*F(launch*(1-near),0,0)
        local history=traceMist(pool,q.id,frame,trail,heavy,t,spin*1.032+.283,ease((age-.012)/.129)*(1-.779*near),scale)
        if history then history.echo=echo end
        return crystalFlight(s,frame,heavy,age,spin,trail,scale,span,near,history,echo)
    end
    if mode then return winterPearl(s,cf,heavy,age,phase,length,scale,s.seat==q.owner and q.image) end
    local radius=heavy and .571 or .432
    if heavy then
        glass(s,"QuartzBlade","QuartzBlade",cf*A(.148+phase,0,0),V(3.29,1.12,1.12)*scale,.039)
        for j=1,3 do
            local plane=cf*A(phase+j*pi*2/3,0,0)
            local a=(plane*F(-1.712*scale,.628*scale,0)).Position
            local b=(plane*F(.044,.36*scale,0)).Position
            shard(s,"QuartzFin",a,b,.311*scale,.119)
            if not low then
                rod(s,"QuartzRidge",(plane*F(-.607,.556,0)).Position,(plane*F(1.628,0,0)).Position,.059,frost,.049)
            end
        end
        glint(s,(cf*F(1.612*scale,0,0)).Position,.637,.084)
    else
        glass(s,"GlacierGlass","GlacierGlass",cf,V(1.163,1.038,1.038)*scale,.019)
        dot(s,"GlacierBloom",cf*F(-.021,0,0),V(1.212,1.112,1.112)*scale,cyan,.862)
        if not low then
            local aim=cf*A(phase*.53,0,0)
            for sign=-1,1,2 do
                local r=sign*scale
                stream(s,"GlassRim",(aim*F(-.89,.285*r,0)).Position,(aim*F(-.16,.704*r,.049)).Position,
                    (aim*F(.379,.594*r,.067)).Position,(aim*F(.572,.032*r,.064)).Position,.068,.104,sign==1)
            end
        end
    end
    if length<.085 then return end
    -- The solid core and rotating fluted envelope have different lengths.
    local r=radius*span
    local wake=cf*F(-.503*length,0,0)*A(phase*.46,0,0)
    glass(s,"FrostWake","WhiteWake",wake,V(length,2.054*r,1.922*r),.194,cyan)
    if not low then
        glass(s,"FrostWake","RefractedWake",cf*F(-.384*length,0,0)*A(-phase*.69,0,0),
            V(length*.798,2.493*r,2.496*r),.786,sky)
    end
    for j=0,1 do
        local function orbit(x,w)
            local a=phase+pi*j+x*(heavy and 5.47 or 3.58)
            return (cf*F(-length*x,sin(a)*w,cos(a)*w)).Position
        end
        stream(s,"Helix",orbit(1-.139*j,r*.32),orbit(.723,r*(1.87-.32*j)),orbit(.335,r*1.716),orbit(.064,r*.913),
            (heavy and .149 or .102)*(1-.29*j),.135+.119*j,j==1)
        if not low then
            for i=0,1 do
                local k=(.414*i+j*.319+age*(3.486+j*.901))%1
                local chip=orbit(.163+.79*k,r*(1.147+k*.893))
                local endp=chip+cf.RightVector*(.616-.498*k)
                if i==1 then
                    shard(s,"WakeShard",chip,endp,.139*(1-.638*k),.109+.841*k)
                else
                    rod(s,"VelvetTrace",chip,endp,.064*(1-.691*k),frost,.082+.83*k)
                end
            end
        end
    end
end
-- V211 fractured ice and internal streams. Only the solid plate and square rails are omitted.
function FX.path(s,z,t)
    selectStyle(styleFor(s,z.owner,z.firstMirror))
    local length=sqrt(z.dx*z.dx+z.dy*z.dy)*s.field.scale
    if length<.09 or z.ends<=t then return end
    local low=s.seeds.light or s.seeds.n+s.seeds.used>s.seeds.cap*.66
    local a=ease((z.ends-t)/.624)
    local cf=F(point(s,z.x,z.y,.059))*A(0,-math.atan2(z.ny,z.nx),0)
    local width=C.frost.width*s.field.scale*.5
    local phase=z.id*.317
    local start=cf.Position+up*.064
    local spread=ease(length/1.73)
    if mode and not low then
        local phase=(t*.713+z.id*.143)%1
        local decay=ease((z.ends-t)/.5)
        for j=1,3 do
            local u=(phase*.52+j*.317)%1
            local h=sin(u*pi)*decay
            local side=width*(j%2==0 and -.72 or .64)
            local pos=cf*F(length*u,.113,side)
            if mode==1 then
                rod(s,"SunInIce",pos*V(-.452,0,.04),pos*V(.421,0,.207),.036,rgb(255,225,160),1-.81*h)
                if decay<.8 then glass(s,"Pearl","ThawDrop",pos*F(0,.41*(1-decay),0),V(.212,.276,.214),1-h) end
            else
                glint(s,pos.Position,.207*h,.4)
                rod(s,"IceUndertow",pos.Position,pos*V(.528,-.027,-side*.62),.049,cyan,1-.697*h)
            end
        end
        for side=-1,1,2 do
            local dir=side*width*.644
            local pos=cf*V(phase*length,.17,dir*.819)
            local weight=sin(pi*phase)
            if s.seeds.n+s.seeds.used<s.seeds.cap*.63 then
                for i=1,2 do
                    local q=pos+up*(.067+.31*weight*i)+cf.RightVector*.483*i
                    local r=(.151-.039*i)*weight
                    glass(s,"Pearl","FrozenBubble",F(q),V(r,r,r),1-.693*weight)
                end
            end
            local p=cf*V(0,.102,dir*.46)
            local q=cf*V(length,.102,dir*.43)
            local d=cf*V(length*.429,.099,dir)
            if mode==1 then
                beam(s.seeds,"ThawLine",p,d,q:Lerp(d,.62),q,.153,1-.521*a,2)
            else
                rod(s,"LakeSplit",p,d,.091,blue,1-.857*a)
                rod(s,"LakeSplit",d,q,.046,cyan,1-.737*a)
            end
            glass(s,"Facet","LakeSplinter",cf*F(phase*length,.176,dir*.79)*A(.3,0,.19),
                V(.89,.168,.193),1-.811*a*sin(pi*phase))
        end
    end
    local age=max(0,t-z.ends+C.frost.duration)
    local frostLight=mode and (.667+.295*(1-ease(age/.571))) or 1
    local step=s.seeds.light and 6.39 or 3.72
    local count=min(s.seeds.light and 7 or 12,math.ceil(length/step))
    -- Each lane still covers the full frozen distance. On busy frames
    -- merge neighbouring tiles before giving up any complete segments.
    if mode then
        local spare=s.seeds.cap-s.seeds.n-s.seeds.used
        count=min(count,max(1,math.floor((spare-3)/(low and 3 or 7))))
        if low then count=min(count,4) end
    end
    step=max(step,length/count)
    -- A translucent base holds the real lane width while bevels, cracks
    -- and drifting grains mark the leading edge as it freezes.
    glass(s,"IceFloe","GlacierBed",cf*F(length*.5,0,0),V(length,.089,1.745*width*a*spread),1-(mode and .153*frostLight or .323)*a,deep)
    for j=1,count do
        local dir=j%2==0 and 1 or -1
        local v=sin(phase+j*24.251)
        local run=(j-1)*step
        local n=min(step,length-run)
        if n<.036 then break end
        local last=(cf*F(run+n,.081,dir*.217*v)).Position
        local at=a*ease(n/(step*.598))
        local spreadAt=.885+.108*sin(j*6.83+phase)
        if mode then spreadAt=spreadAt+.075*sin(j*2.871+phase) end
        local p=cf*F(run+n*.5,.039+.021*v,dir*width*.159*spreadAt)
        glass(s,"IceFloe","GlacierPlate",p*A(0,.143*v+j%2*pi,.015*dir),V(n*1.14,.114+.041*v,(1.614+.157*v)*width*at*spreadAt),1-at*(mode and .224*frostLight or .497))
        local edge=p*F(.22*n,.112,dir*width*.617*at*spreadAt)
        if not low and j%2==1 then
            local mist=(age*.826+v)%1
            local loft=edge*F(-n*.439+.237*mist,.039+.371*mist,dir*mist*.27)
            dot(s,"FrozenMist",loft,V(.53,.21,.24)*(.76+mist),cyan,1-.332*at*sin(pi*mist))
        end
        local out=edge.Position+cf.LookVector*(-dir*.237)+up*(.433+.24*v)*at
        shard(s,"FrozenEdge",edge.Position-up*.068,out,.289*at,1-at*.917)
        rod(s,"GlacierFracture",start,last,mode and .051 or .066,sky,1-.904*a*frostLight)
        if not low then
            rod(s,"GlacierFork",start:Lerp(last,.342),edge.Position,.05,frost,1-.746*at*frostLight)
            local branch=start:Lerp(last,.342):Lerp(edge.Position,.596)
            rod(s,"FrostFork",branch,(edge*F(-.264*n,0,dir*.153*spreadAt)).Position,.034,cyan,1-.842*at*frostLight)
            if mode and j%3==2 and s.seeds.n+s.seeds.used<s.seeds.cap*.81 then
                local pocket=edge*F(.076*n,.082,-.281*dir)
                glass(s,"Facet","LakeInset",pocket*A(.01,.241*v,.113),V(.614,.167,.291),1-.72*at)
                local chip=edge*V(-.284*n,.125,.193*dir)
                beam(s.seeds,"IceLace",edge.Position,chip,chip+cf.RightVector*.132,out,.083,1-.651*at,2)
            end
            if j%3==1 then glint(s,out,.333,1-at*(.478+.318*sin(j+age*4))) end
        end
        start=last
    end
    if not low and length>1.1 then
        for sign=-1,1,2 do
            local travel=(t*.433+phase+.3*sign)%1
            local tail=max(0,travel-.43)
            local function along(f,k)
                return (cf*F(f*length,.128,sign*width*k*(.39+.61*sin(f*pi)))).Position
            end
            stream(s,"RimeThread",along(tail,.67),along(.66*tail+.34*travel,.96),
                along(.26*tail+.74*travel,.49),along(travel,.76),.063,1-.74*a*sin(travel*pi),true)
        end
    end
    local p=(t*.626+phase)%1
    local w=min(length,5.61)
    local head=(cf*F(length*p,.136,0)).Position
    local foot=(cf*F(max(0,length*p-w),.136,0)).Position
    stream(s,"IceRiver",foot,foot:Lerp(head,.28)+cf.LookVector*.46,foot:Lerp(head,.76)-cf.LookVector*.52,head,.125,1-.674*a,true)
end
-- One leading accent per victim and phase. A body hit can supersede a
-- nearby decoy hit, even in the same network update. Spectators and the
-- opponent rank visible attacks only, never the identity of their source.
local function accent(pool,key,item,at,ownerView)
    local e=item.e
    local rank=(e.blocked or e.aegis) and 0 or e.full and 4
        or ownerView and e.frostCopy and 1 or e.fx=="Spike" and 5 or 2
    local prior=pool[key]
    local close=prior and at>=prior.time and at-prior.time<.117
    item.link=close and rank<=prior.rank or false
    if close and item.style then
        -- Merge only the presentation. Individual damage, first/third
        -- identity and the server's original confirmed timestamps stay intact.
        local leader=item.link and prior.item or item
        local stems=prior.item.angles or {incoming(prior.item.e)}
        if #stems<3 then stems[#stems+1]=incoming(e) end
        leader.angles=stems
        leader.trio=e.frostTrio or prior.item.trio or prior.item.e.frostTrio
        leader.paired=e.together or prior.item.paired or prior.item.e.together
    end
    if not item.link then
        if close then
            local old=prior.item
            old.link,old.lance=true,false
            old.pressAt,old.snap,old.echoAt,old.chipsAt,old.fracture=nil,nil,nil,nil,nil
            item.upgrade=true
        end
        pool[key]={time=at,rank=rank,item=item}
    end
end
function FX.event(s,e,now,audible,shake,queue)
    local k=e.fx
    local cold=k=="Chill" or k=="ColdMark"
    local shot=k=="Spike" or k=="Frost" or cold
    if e.kind~="mirror" and not shot then return false end
    if k=="PrismWall" and not styleFor(s,e.seat,false) then return true end
    local hit=e.kind=="hit"
    local fire=e.kind=="bloom"
    local big=k=="MirrorAwake"
    local swap=k=="MirrorSwap"
    local pair=big or swap or k=="MirrorRise"
    local contact=hit and not cold
    local life=big and .967 or swap and .368 or pair and .427 or e.full and .464 or cold and .322
        or fire and .149 or contact and (e.lethal and .132 or C.frost.delay) or .238
    local item=queue(s,e,now,life)
    item.frost=true
    -- Contact and delayed chill events are addressed to the victim.
    local source=(hit or cold) and 3-e.seat or e.seat
    item.source=source
    item.five=shot and s.actors[source] and s.actors[source].frostFive
    item.style=styleFor(s,source,e.firstMirror)
    if item.style and swap then
        item.life=.69
        item.style=s.actors[source].frostStyle
        item.swapSound=audible
    end
    if item.style and cold and e.full then item.life=.58 end
    if item.style and big then
        item.life=1.15
        if audible then item.iceAudio=shake end
    end
    if contact or cold then
        -- Synchronize to combat timestamps even when several shots are
        -- delivered in one snapshot. Only the visuals of close hits merge.
        local pool=s.seeds
        local key=(cold and "burst" or "seed")..e.seat
        local at=e.t or now
        accent(pool,key,item,at,s.seat==source)
        if contact then
            item.stamp=at
            if item.style and k=="Spike" then Twin.budget(s,item,at) end
            if item.style and audible and not (e.blocked or e.aegis or e.lethal or item.link) then
                item.drawBreath=true
            end
        else
            for _,prev in ipairs(pool.events) do
                if prev.stamp and prev.e.seat==e.seat and at-prev.stamp>=C.frost.delay-.009 then
                    prev.life=-1
                end
            end
        end
    end
    if fire then s.actors[e.seat].fire=now end
    item.lance=item.five and contact and k=="Spike" and not (e.blocked or e.aegis or item.link)
    if item.five and contact then
        local pool=s.seeds
        item.entry,item.exit=contactPoint(s,e,incoming(e))
        if item.style and e.frostId and pool.wakes and pool.wakes[e.frostId] then
            pool.wakes[e.frostId].contact=item.entry
        end
        if e.frostId and k=="Spike" then
            local wake=pool.wakes and pool.wakes[e.frostId]
            if wake then item.spin,item.spread=wake.spin,wake.spread end
            pool.pierce=pool.pierce or {}
            local at=e.t or pool.v.time or now
            pool.pierce[e.frostId]={at=at,seen=at,exit=item.exit}
        end
    end
    if item.style then
        if big then item.style=s.actors[source].frostStyle end
        local pool=s.seeds
        if item.lance then
            pool.heirs=pool.heirs or {}
            pool.heirs[source]={at=e.t or now,from=item.exit}
        elseif k=="MirrorRise" and pool.heirs then
            local tip=pool.heirs[source]
            if tip and math.abs((e.t or now)-tip.at)<.001 then item.inherit=tip.from end
            pool.heirs[source]=nil
        end
        pool.swapEchoes=pool.swapEchoes or {}
        if swap then
            pool.swapEchoes[source]=e.t or now
        elseif contact and not (e.blocked or e.aegis or e.lethal) then
            local q=pool.swapEchoes[source]
            if q and (e.t or now)>=q and (e.t or now)-q<=1 and (e.frostBorn or -1)>=q then
                item.returnHit=true
                pool.swapEchoes[source]=nil
            end
            if e.frostTrio or e.together then
                pool.resonance=pool.resonance or {}
                pool.resonance[source]={at=now,trio=e.frostTrio,style=s.actors[source].frostStyle,seat=e.seat,
                    leader=pool["seed"..e.seat] and pool["seed"..e.seat].item or item,owner=source}
            end
        end
    end
    -- Frozen V206 gain, pitch, timing and listener rules.
    if audible then
        local private=source==s.seat
        local light=contact and private and e.frostCopy
        local sound=cold and "freeze" or hit and "popFrost" or fire and "budFrost" or "freeze"
        local strong=k=="Spike"
        local pitch=cold and (1.171-.061*(e.frost or 0)) or hit and (light and 1.163 or strong and .807 or .992)
            or big and .76 or fire and (strong and .92 or 1)
            or swap and 1.54 or e.kind=="gather" and 1.75 or 1.28
        local gain=cold and (e.full and .714 or .25+.042*(e.frost or 0)) or hit and (strong and 1.013 or .91)
            or fire and .717 or big and .79 or swap and .38 or pair and .32 or e.kind=="gather" and .16
            or k=="PrismTouch" and .21 or .108
        local volume=item.link and .427 or light and .62 or 1
        if item.five then
            if private and e.frostCopy and cold then volume=volume*.72 end
            if strong and e.kind=="gather" then
                gain,pitch=.229,1.531
            elseif strong and fire then
                Audio.play(s,"drillGust",now,.196,1.788,"iceWind"..e.seat)
            end
            if contact and not (light or item.link) then
                pitch=pitch*(strong and .929 or 1.068)
                gain=gain*1.064
                item.snap=now+(item.lance and .094 or strong and .052 or .037)
                if item.lance then
                    item.pressAt,item.echoAt,item.chipsAt=now+.046,now+.143,now+.216
                end
            end
        end
        if item.style then
            local dark=item.style==2
            local rich=not (FX.handheld or Display.sparse or Display.reduce)
            pitch=pitch*(dark and .912 or 1.064)
            if fire then
                -- A breathy upward flick or a close, dark shear. Keep the
                -- original frost sample as the transient under both.
                gain=gain*(dark and .858 or .671)
                if strong or not item.link and rich then
                    Audio.play(s,dark and "drillZip" or "brushDouble",now,strong and .335 or .166,
                        dark and (strong and .94 or 1.28) or 1.38,"quill"..e.seat)
                end
            elseif contact and not item.link then
                gain=gain*(light and .74 or strong and .86 or dark and .776 or .683)
                if item.lance and not light then
                    Audio.play(s,dark and "drillSnap" or "aceDiamond",now,dark and .51 or .381,
                        dark and .817 or 1.256,"lanceAttack"..e.seat,nil,rich and item.style)
                end
            elseif swap then
                -- A short wing stroke at take-off. The seam and the landing
                -- play on their own visual frames, not on the input frame.
                sound=dark and "drillZip" or "brushDouble"
                gain,pitch=dark and .432 or .626,dark and .918 or 1.128
                if not (FX.handheld or Display.sparse) then
                    Audio.play(s,"drillGust",now,dark and .192 or .133,dark and 1.193 or 1.617,"wingAir"..e.seat)
                end
            elseif cold and e.full and not item.link then
                item.crownSound=true
                item.crownTail=not (FX.handheld or Display.sparse or Display.reduce)
                if item.crownTail then
                    Audio.play(s,"hit",now,dark and .401 or .341,dark and .661 or .791,"iceWeight"..e.seat)
                end
                Audio.play(s,dark and "drillBreach" or "aceDiamond",now,dark and .448 or .593,
                    dark and .874 or 1.069,"sixthFrost"..e.seat,nil,rich and item.style)
                gain,pitch=dark and .39 or .463,dark and .751 or 1.215
            end
            -- A short chip leaves the long shatter tail for the leader.
            -- The original remains indistinguishable to remote listeners.
            if hit and (item.link or light) and not e.full then
                sound=dark and "aceCut" or "aceDiamond"
                gain,pitch=dark and .368 or .531,dark and 1.051 or 1.596
            elseif cold and item.link then
                sound=dark and "aceCut" or "aceDiamond"
                gain,pitch=.131,dark and .764 or 1.538
            elseif cold and not e.full then
                local layer=min(e.frost or 0,6)
                gain=gain*(layer==6 and .421 or dark and .713 or .656)
                pitch=dark and 1.071-layer*.064 or 1.027+layer*.061
            end
            if big or not item.link and not e.full and e.together and cold then
                Audio.play(s,"drillGust",now,big and .29 or .17,dark and 1.151 or 1.71,"iceVeil"..e.seat)
                Audio.play(s,"freeze",now,big and .36 or .186,dark and .74 or 1.59,"iceTone"..e.seat)
            elseif rich and not item.link and (fire or contact and not light) then
                Audio.play(s,dark and "crack" or "freeze",now,fire and .093 or strong and .23 or .124,
                    dark and (fire and 1.32 or .88) or (fire and 1.78 or 1.384),"iceFacet"..e.seat)
            end
        end
        local slot=item.upgrade and "icePromoted" or "ice"
        if not (item.style and item.link and cold and (FX.handheld or Display.sparse)) then
            Audio.play(s,sound,now,gain*volume,pitch,slot..e.seat..sound)
        end
        if contact and not light and not item.link then
            local thud=item.lance and (item.style and .607 or .517) or strong and .43 or .293
            Audio.play(s,"hit",now,thud*(item.five and 1.29 or 1),item.five and (strong and .708 or .866) or strong and .773 or .974,(item.upgrade and "promotedThud" or "iceThud")..e.seat)
        end
        if (e.full and not item.link) or big then
            if big and item.style then
                if not Display.reduce then shake(s,now,e.nx or 0,e.ny or 1,.068,.094) end
            elseif item.style then
                local dark=item.style==2
                Audio.play(s,"crack",now,dark and .594 or .495,dark and .711 or 1.068,"sixIce"..e.seat)
                if not Display.reduce then
                    shake(s,now,e.nx or 0,e.ny or 1,dark and .254 or .228,.201,function(t)
                        local after=max(0,1-abs(t-.581)/.266)
                        return (1-t)^2*sin(17.6*t+1.17)-.446*after*after
                    end)
                end
            else
                Audio.play(s,"crack",now,big and .54 or .527,big and .83 or .747,"sixIce"..e.seat)
                shake(s,now,e.nx or 0,e.ny or 1,big and .17 or .195,.168)
            end
        elseif fire and strong then shake(s,now,e.nx,e.ny,.066,.081)
        elseif not item.link and not light and not Display.reduce and (contact or cold and (e.frost or 0)>=4) then
            local force=strong and .116 or cold and .089 or .049
            if item.lance then
                shake(s,now,e.nx,e.ny,.229,.186,function(t)
                    local second=max(0,1-abs(t-.516)/.193)
                    return (sin(13.6*t+.89)+.178*sin(28*t))*(1-t)^2+.364*second^2
                end)
            else
                shake(s,now,e.nx,e.ny,force*(item.five and 1.245 or 1),strong and .102 or .087)
            end
        end
        if cold and (e.frost or 0)>0 and not item.link then
            -- Draw-time cue is dropped when this event expires or the scene closes.
            item.fracture=now+.044
        end
    end
    return true
end
local function pieces(s,p,t,size,n)
    -- Deterministic velocities keep a fragment on the same arc between frames.
    local travel=1-(1-t)^2.64
    if mode then
        -- When several hits share the frame, shed small ballistic chips
        -- first. Keep the larger primaries on their original trajectories.
        local load=(s.seeds.n+s.seeds.used)/s.seeds.cap
        n=min(n,load>.78 and 1 or load>.57 and 2 or size>3.4 and 8 or 4)
    end
    for j=1,n do
        local a=j*2.39996+.18*sin(7.13*j)
        local r=travel*size*(.732+.274*cos(j*2.03))
        local h=size*t*(1.312+.541*sin(8.35*j)-1.789*t)
        local v=p+V(r*cos(a),h,r*sin(a))
        local w=(1-t*.84)*min(size*.526,1.49)*(.832+.227*sin(j*6.78))
        local cf=F(v)*A(a+t*(4.79+2.17*cos(j)),-a,1.07-3.81*t+t*j*.379)
        glass(s,"FrostShard","CrystalRain",cf,V(.758,.211,.222)*w,.047+.941*t*t,
            j%3==1 and cyan or j%3==2 and sky or frost)
        if not s.seeds.light and j%3==1 and t<.56 then
            local tail=V(.19*r*cos(a),.117*size*(1.27+.542*sin(8.35*j)-3.57*t),.19*r*sin(a))
            rod(s,"CrystalRay",v-tail,v,.052,frost,.21+1.4*t)
        end
    end
end
local function flare(s,u,t,heavy,five)
    if not u or not u.frostPort then return end
    local p=u.frostPort
    local cf=F(p)*(u.iceHead and u.iceHead-u.iceHead.Position or A(0,-(u.facing or 0),0))
    local power=heavy and 1.18 or .817
    local r=power*(.34+.66*sqrt(t))
    if not s.seeds.light and not Display.reduce and t<.79 then
        -- A broken pressure ring moves clear of the lip before fading.
        local ring=cf*F(.076+.925*t,0,0)*A(.47+1.79*t,0,0)
        local size=(.466+.607*sqrt(t))*power
        for sign=-1,1,2 do
            local v=sign*size
            stream(s,"ColdExhale",(ring*F(0,-v,.08*v)).Position,(ring*F(.042,-.88*v,1.26*v)).Position,
                (ring*F(.039,.824*v,1.29*v)).Position,(ring*F(0,v,.106*v)).Position,
                .077*power*(1-t),.34+.81*t,sign==1)
        end
    end
    if t<.613 then
        glass(s,"FrostWake","Vent",cf*F(.43+.31*t,0,0)*A(t*2.06,0,0),
            V(1.263,.812,.83)*power*(1-t),.321+1.095*t,frost)
    end
    for j=1,s.seeds.light and 2 or heavy and 5 or 3 do
        local q=cf*A(j*2.39996+.41*t,0,0)
        local reach=power*(.331+(.831+.269*sin(j*9))*sqrt(t))
        local endp=(q*F(reach,r*(.98+.146*sin(j*4)),.163*t)).Position
        local base=(q*F(reach-.473*(1-t),.731*r,0)).Position
        shard(s,"VentIce",base,endp,.114*power*(1-.81*t),.126+.861*t)
    end
    if heavy then glint(s,p,.907*(1-t),t) end
    if five and not s.seeds.light then
        local pos=cf*V(.165+.866*t,.203*t,0)
        haze(s.seeds,false,pos,1.693*power,1.993*power,.43*t,.47*(1-t),cyan)
        for sign=-1,1,2 do
            local mist=cf*V(.23+.661*t,.28*t,sign*(.412+.322*t))
            haze(s.seeds,false,mist,1.632+t,1.22+.607*t,.56*sign,.337*(1-t*t),frost)
        end
    end
end
local function mirror(s,p,t,scale,opacity,turn,cutGlass)
    -- Hexagonal ice with a travelling reflection and fine internal fractures.
    local cf=F(p)*A(-.55,turn,.092*sin(t*5))
    local w,h=scale*1.816,scale*2.638
    local lit=1-opacity
    glass(s,"IceMirror","IceMirror",cf,V(w*2,h*2,.476*scale),1-(cutGlass and .168 or .61)*lit)
    local function at(x,y)
        return (cf*F(w*x,h*y,.249*scale)).Position
    end
    local hex={{0,1},{1,.624},{1,-.624},{0,-1},{-1,-.624},{-1,.624}}
    for j,v in ipairs(hex) do
        local n=hex[j%6+1]
        local a,b=at(v[1],v[2]),at(n[1],n[2])
        rod(s,"MirrorEdge",a,b,.097*scale,j%2==1 and cyan or frost,opacity)
        if not s.seeds.light and j%2==0 then glint(s,a,.327*scale,opacity) end
        if not cutGlass and t>.68 then
            local split=ease((t-.68)*5.1)
            local mid=at(v[1]*.49+.113*sin(j*2),v[2]*.496-.048)
            rod(s,"MirrorCrack",at(0,0),mid,.057*scale,frost,1-split*lit)
            rod(s,"MirrorCrack",mid,a,.043*scale,cyan,1-split*lit)
        end
    end
    if not s.seeds.light then
        local dx=-.67+1.34*ease(cutGlass and (t-.24)/.51 or t)
        local a,b=at(dx-.295,-.59),at(dx+.295,.59)
        beam(s.seeds,"LookingGlass",a,a:Lerp(b,.283),a:Lerp(b,.7),b,.336*scale,1-.839*lit,2)
        if cutGlass and not Display.reduce then
            local glow=sin(pi*clamp((t-.24)/.51,0,1))
            local left=cf.RightVector*(.074*scale)
            beam(s.seeds,"PearlReflection",a-left,a:Lerp(b,.35)-left,b:Lerp(a,.33)-left,b-left,
                .826*scale,1-.539*glow*lit,4)
        end
        local shift=cf.RightVector*.211
        rod(s,"SilverEdge",a+shift,b+shift,.063*scale,frost,1-.79*lit)
    end
end
local function crown(s,p,t,scale,simple)
    local rise=ease(t/.36)
    local crack=ease((t-.47)/.46)
    local f=1-(.96-.65*crack)*rise*(1-crack^3)
    if f>.987 then return end
    for j=1,6 do
        local a=j*pi/3+.139+(Display.reduce and 0 or .241*t)
        local ray=V(cos(a),0,sin(a))
        local o=p+ray*((2.371+1.074*crack)*scale)
        local tip=o+ray*(.559+1.36*crack)*scale+up*scale*rise*(1.878+.382*cos(j*2)+.56*crack)
        shard(s,"CrownTower",o,tip,scale*(.572-.347*crack),f)
        if not simple and not s.seeds.light then
            shard(s,"CrownThorn",o,o:Lerp(tip,.571)+V(-ray.Z,0,ray.X)*(.54*scale),scale*.292,f)
            glint(s,tip,.316*scale,f)
        end
    end
end
local function bridge(s,p,q,t,w,high)
    local gap=(q-p).Magnitude
    if gap<.096 then return end
    local axis=(q-p).Unit
    local perp=V(axis.Z,0,-axis.X)
    local j=ease(t/.73)
    local fade=.074+.914*ease((t-.34)/.66)
    for sign=-1,1,2 do
        local a=(sign==1 and p or q)+up*1.394
        local d=(sign==1 and q or p)+up*1.394
        local bow=perp*(sign*min(2.59,gap*.31))
        local h=up*high
        local b=a:Lerp(d,.28)+h+bow
        local c=d:Lerp(a,.28)+h+bow
        local left=a:Lerp(b,j):Lerp(b:Lerp(c,j),j)
        local right=b:Lerp(c,j):Lerp(c:Lerp(d,j),j)
        local head=left:Lerp(right,j)
        stream(s,"RefractionArc",a,b,c,d,w,fade,sign==1)
        if j<1 then
            local v=(right-left).Unit
            if not Display.reduce then
                shard(s,"SwapImage",head-v*.813,head+v*.42,w*1.58,fade)
                beam(s.seeds,"SwapTrace",a,a:Lerp(b,j),left,head,w*1.437,fade,2)
            end
            glint(s,head,w*2.2,fade)
        end
    end
end
-- Falling plates radiate from a six-fold axis. Day opens like a frost
-- flower. Night first contracts around a dark core, then cuts outwards.
local function splinter(s,p,t,size,major)
    if t>=1 or t<0 then return end
    local dark=mode==2
    if major then
        -- Let air show between oblique shards, with a brief clear pause
        -- before the wing moves across the upper half of the shot.
        local low=s.seeds.light or Display.reduce
        local burst=1-(1-min(1,t/.609))^3
        local hold=1-ease((t-.221)/.49)
        local axis=F(p)*A(-.778,0,dark and -.198 or .136)
        if hold>.013 then
            for j=1,low and 6 or 10 do
                local a=j*2.39996+.161*sin(13.1*j)
                local ray=axis*A(0,0,a+burst*(dark and -.139 or .267))
                local gap=1+.195*sin(6.91*j)
                local r=size*gap*(.134+burst*(dark and 1.037 or .882))
                local drift=sin(a*2.39)*size*.147*burst
                local center=ray*V(r,drift,.139*cos(1.23*j))-up*(1.734*t*t)
                local cf=F(center)*(ray-ray.Position)*A(j*.371+t*3.38,.143*sin(j),.18*burst)
                local height=.734+.435*cos(j*2.1)^2
                local w=(dark and .292 or .491)*height
                local w0=height*(dark and 1.931 or 1.36)
                glass(s,dark and "Facet" or "Vane",dark and "MidnightFracture" or "SilverBloom",
                    cf,V(w0,w,.224)*(.54+.46*hold),1-.879*hold)
                if not low then
                    local tip=center+cf.RightVector*w0*.54
                    local source=ray*V(r*(.177+.649*burst),.129*drift,.033)
                    local bend=source:Lerp(tip,.463)+ray.UpVector*(dark and -.188 or .582)*burst
                    beam(s.seeds,"ShardStreak",source,bend,bend:Lerp(tip,.672),tip,.077+.056*hold,1-.807*hold,2)
                    if j%3==0 then
                        glass(s,"Plume","FrostFall",cf*F(.14,-.646,.188)*A(-t,0,1.314+2*t),
                            V(.893,.39,.2),1-.813*hold)
                        glint(s,tip,.461*hold,1-.893*hold)
                    end
                end
            end
        end
        local flash=1-ease(t/.189)
        if flash>.01 then
            haze(s.seeds,false,p,size*2.621,size*1.45,0,(low and .26 or .63)*flash,cyan)
            glint(s,p,size*.676*flash,.168+.826*(1-flash))
        end
        return
    end
    local f=dark and ease((t-.19)/.493) or 1-(1-t)^3
    local rim=dark and 1.12*(1-ease(t/.195)) or 0
    local visibility=1-ease((t-.46)/.54)
    local fade=.06+.93*(1-visibility)
    local lift=dark and .26 or .58
    local base=F(p)*A(-.61,0,(dark and .174 or .488)+(Display.reduce and 0 or f*(dark and -.172 or .337)))
    for i=1,6 do
        local q=base*A(0,0,i*pi/3)
        local reach=(rim+.128+(i%2==0 and 1.12 or .961)*f)*size
        local h=(.26+.66*visibility)*size
        local a=q*F(reach,lift*f*f*size*.217,.062*i)
        glass(s,dark and "Facet" or "Vane",dark and "MidnightFracture" or "SilverBloom",a*A(.37*t,0,.213*f),
            V(h*(dark and .916 or 1.02),h*(dark and .18 or .39),h*.203),fade)
    end
end
-- Glass cuts are camera-readable in both end courts. The pale fillet
-- stays inside the coloured edge, with a delayed second stroke.
local function crossCut(s,centre,age,size,power)
    if age<0 or age>=.24 then return end
    local frame=F(centre)*A(-.687,0,0)
    local low=s.seeds.light or Display.reduce
    for j=-1,1,2 do
        local v=clamp((age-(j+1)*.021)/.182,0,1)
        local q=frame*A(0,0,j*.687+.132)
        local start=q*V(size*(-1.221+2.21*ease((v-.324)/.676)),0,.045*j)
        local endp=q*V(size*(-1.221+2.554*ease(v/.364)),0,.045*j)
        local f=.047+.94*v^2
        rod(s,"IceScissor",start,endp,.073*power,frost,f)
        if not low then
            beam(s.seeds,"SplitLight",start,start:Lerp(endp,.23),start:Lerp(endp,.79),endp,.297*power,.18+.813*v,4)
            glint(s,endp,.371*power*sin(pi*v),f)
        end
    end
    if age<.097 then
        local pulse=sin(pi*age/.097)
        local h=frame.RightVector*size*(.6+.986*pulse)
        rod(s,"IceHorizon",centre-h,centre+h,.08*power,cyan,1-.87*pulse)
    end
end
-- One broken sixfold etching. A small line drawn into each notch gives
-- the ground a cut-glass thickness even in an oblique camera.
local function frostSigil(s,p,turn,r,light)
    if light<.016 or r<.117 then return end
    local low=s.seeds.light
    local fade=1-.864*light
    for j=1,6 do
        local q=F(p)*A(0,turn+j*pi/3,0)
        local a=q*V(.846*r,0,.379*r)
        local b=q*V(.864*r,0,-.406*r)
        local c=q*V(.592*r,0,0)
        local d=q*V(r,.036,0)
        beam(s.seeds,"EtchedSector",a,q*V(.964*r,0,.158*r),q*V(.964*r,0,-.174*r),b,.139,fade,j%2==1 and 2 or 1)
        rod(s,"SixPoint",c,d,.057,cyan,fade)
        if not low then
            glass(s,"Facet","FrozenRune",q*F(.822*r,.052,0),V(.269*r,.119,.124*r),fade+.087)
            if j%2==0 then glint(s,d,.274,fade) end
        end
    end
end
-- Only the wings appear before the finale.
-- The folded planes carry a soft wash. A single moving ridge catches
-- light, then breaks into a few flecks after the wing tip has passed.
local function iceWing(s,cf,size,amount,name,phase)
    if amount<.018 or size.Y<.015 then return end
    local pool=s.seeds
    local low=pool.light or Display.reduce
    local night=mode==2
    local reach,h=size.X,size.Y
    local rise=night and .76 or .617
    local beat=Display.reduce and 0 or sin(phase)
    local density=(night and .397 or .346)+.054*beat
    local wing=glass(s,"FlightWing",name,cf,size,1-amount*density)
    local root=cf*V(.027*reach,-.044*h,0)
    local tip=cf*V(reach*1.055,(rise+.061*beat)*h,.129*size.Z)
    local knee=cf*V(.478*reach,.184*h,.056*size.Z)
    if not wing then
        local shadow=cf*V(.693*reach,-.131*h,.137*size.Z)
        local d=shadow-root
        if d.Magnitude>.022 then
            dot(s,name,arcFrame(root+d*.52,d),V(d.Magnitude,h*.139,.101),
                night and sky or cyan,1-.265*amount)
        end
    end
    if not wing or not low and pool.flowN<pool.flowMax-11 then
        local middle=cf*V(.786*reach,(rise*.501-.162+.066*beat)*h,.143*size.Z)
        beam(pool,"RimePinion",root,knee,middle,tip,.099*h,1-(wing and .466 or .748)*amount,night and 4 or 2)
    end
    if low then return end
    haze(pool,false,knee,reach*1.143,h*.696,.192+beat*.264,.212*amount,night and sky or cyan)
    if pool.flowN<pool.flowMax-18 then
        local outer=cf*V(.964*reach,(rise-.439+.13*beat)*h,.17*size.Z)
        beam(pool,"RimeVein",outer,cf*V(.742*reach,-.082*h,.203*size.Z),knee,root,
            .089*h,1-.394*amount,2)
    end
    if pool.flowN<pool.flowMax-54 and pool.n+pool.used<pool.cap*.681 then
        -- Iridescent high edge climbs faster than the dimmer underwing.
        local f=(phase*(night and .264 or .193)+.47)%1
        local function ridge(t)
            return cf*V((.142+.846*t)*reach,(rise*t*t-.064+.076*beat*t)*h,(.091+.116*t)*size.Z)
        end
        beam(pool,"FrostPrism",ridge(f*.44),ridge(f*.628),ridge(f*.862),ridge(f),
            h*(night and .061 or .078),1-.86*sin(f*pi)*amount,2)
    end
    if amount>.118 and pool.n+pool.used<pool.cap*.79 then
        for j=1,2 do
            local v=(phase*.206+j*.513)%1
            local light=sin(pi*v)^.79*amount
            local y=(rise-.24*j+v*.334+.06*beat)*h
            local p=cf*V((1.024-.135*j+.247*v)*reach,y,(.17-.19*v)*size.Z)
            local d=cf:VectorToWorldSpace(V(.131*reach,(.067+.124*v)*h,0))
            shard(s,"SnowFilament",p,p+d,.058*h,1-.613*light,cyan)
        end
    end
end

-- Six tapered pieces share a rim and bent seams. The same vertices travel
-- out of the mirror once the cut reaches the bevel, including their edges.
local edge={{0,1},{1,.624},{1,-.624},{0,-1}}
local panes={}
for j=1,3 do
    local function corner(v)
        return V(v[1],v[2],0),V(.51*v[1]+.105*v[2],.51*v[2]-.093*v[1],0)
    end
    local a,k=corner(edge[j])
    local b,h=corner(edge[j+1])
    local lo=V(0,0,0):Min(a):Min(b):Min(k):Min(h)
    local hi=V(0,0,0):Max(a):Max(b):Max(k):Max(h)
    panes[j]={a=a,b=b,k=k,mid=(lo+hi)*.5,extent=hi-lo}
end
local lake
local function paletteTools(s,show,castSeat)
    local pool=s.seeds
    return {
        low=pool.light or Display.reduce,style=selectStyle,
        surface=function(k,cf,d,a,label)
            if a<.01 or pool.n+pool.used>=pool.cap then return true end
            local p=mesh and mesh(pool,prefix..k,cf,d,1-clamp(a,0,1))
            if p then p.Name=label or k return true end
            return false
        end,
        part=function(k,cf,d,col,a,block,hot)
            if a>.01 and d.X>.005 and d.Y>.005 and d.Z>.005 then
                dot(s,k,cf,d,col,1-clamp(a,0,1),block,hot and not Display.reduce)
            end
        end,
        beam=function(k,a,b,c,d,w,strength,color,start)
            beam(pool,k,a,b,c,d,w,1-clamp(strength,0,1),color,start)
        end,
        glass=function(m,k,cf,d,a) glass(s,m,k,cf,d,1-clamp(a,0,1)) end,
        rod=function(k,a,b,w,col,opacity) rod(s,k,a,b,w,col,1-clamp(opacity,0,1)) end,
        trace=function(cf,age,style,opacity)
            projection(pool,"DewTrace"..castSeat,style,cf,age,0,opacity,s.actors[castSeat].frostFive,true)
        end,
        image=function(j,cf,opacity,style,fan,blink,lean,lag,bend,pose)
            projection(pool,"FinalReflection"..j,style,cf,show.t,0,opacity,s.actors[show.winner].frostFive,true,fan,blink,lean,lag,bend,pose)
        end,
    }
end
local function winterRite(s,item,t)
    local owner=item.e.seat
    local host=s.actors[owner]
    local other=host.reflection
    local first=host.frostStyle
    local night=first==2
    local pulse=.53
    local low=s.seeds.light or Display.reduce
    local e,age,pitch=item.e,t,night and .826 or 1.237
    local now=item.at+t
    if item.iceAudio then
        if age>=.198 and not item.chime then
            if age<.383 then Audio.play(s,"freeze",now,.361,pitch*1.191,"mirrorRise"..e.seat) end
            item.chime=true
        end
        if age>=.391 and not item.slice then
            if age<.463 then Audio.play(s,"crack",now,.236,pitch*1.64,"mirrorSlice"..e.seat) end
            item.slice=true
        end
        if age>=.53 and not item.smash then
            if age<.726 then
                Audio.play(s,"crack",now,.654,pitch,"mirrorShatter"..e.seat,nil,not low and first)
                Audio.play(s,night and "drillBreach" or "aceDiamond",now,night and .346 or .56,
                    night and 1.237 or 1.105,"mirrorFan"..e.seat)
                Audio.play(s,"hit",now,.607,night and .683 or .782,"mirrorBass"..e.seat)
                if not Display.reduce then item.iceAudio(s,now,1,.39,.166,.151) end
            end
            item.smash=true
        end
        if age>=.738 and not item.residue then
            if age<.947 then
                Audio.play(s,night and "drillGust" or "freeze",now,night and .258 or .20,pitch*1.43,"mirrorSong"..e.seat)
                Audio.play(s,night and "drillSnap" or "aceDiamond",now,.206,night and .816 or 1.418,"mirrorSleet"..e.seat)
            end
            item.residue=true
        end
    end
    if not other or not other.now or not host.now then return end
    local gather=sin(pi*ease(t/.546))
    local spring=sin(pi*ease((t-pulse+.05)/.352))
    local settle=sin(pi*ease((t-.789)/.361))
    local private=s.seat==owner
    host.winterFan=(night and -.83 or -.54)*gather+(night and -.94 or 1.26)*spring+.26*settle
    host.winterNod=(night and -.68 or .41)*gather+(night and -.57 or .78)*spring-.26*settle
    other.winterFan=private and ((night and .67 or .42)*gather+(night and 1.326 or -1.14)*spring) or host.winterFan
    other.winterNod=private and (.55*gather+(night and .82 or -.534)*spring) or host.winterNod
    local ask=sin(pi*ease((t-.566)/.412))
    local answer=sin(pi*ease((t-.739)/.411))
    if private and not Display.reduce then
        local delta=other.now-host.now
        if delta.Magnitude>.05 and host.iceHead and other.iceHead then
            host.winterTurn=-.242*ask*delta.Unit:Dot(host.iceHead.ZVector)
            other.winterTurn=.317*answer*delta.Unit:Dot(other.iceHead.ZVector)
        end
        host.winterNod=host.winterNod-.526*answer
        other.winterNod=other.winterNod+.373*ask-.471*answer
        other.twinLids=sin(pi*ease((t-.326)/.246))
        host.twinLids=sin(pi*ease((t-.948)/.197))
    end
    if host.echoRig then
        host.echoRig.winterFan=host.winterFan
        host.echoRig.winterNod=host.winterNod
    end
    lake=lake or require(game:GetService("ReplicatedStorage"):WaitForChild("WinterLake"))
    selectStyle(first)
    lake.rite(paletteTools(s,nil,owner),t,night,host.now,other.now,styleFor(s,owner,true),first)
end
-- A brief, open crest on the sixth mark.
local function crest(s,cf,r,open,beat,opacity,phase)
    if r<.08 or opacity<.04 then return end
    local day=mode==1
    local pose=cf*F(0,.06*r,0)
    for sign=-1,1,2 do
        local lean=(day and .163 or .318)+(.74-.652*open)+.264*beat
        local length=1.124*r*(.7+.54*open)
        local axis=pose*F(.092*r*sign,-.17*r,0)*A(0,sign<0 and pi or 0,0)
            *A(.196*beat,(sign==1 and .42 or -.18),lean)
        local lift=r*(.516+.52*open)
        iceWing(s,axis,V(length,lift,.82*r),opacity,"IceFlight",phase+.417*sign)
    end
end
-- The exchange happens immediately in combat. These two world-space
-- trails use the event endpoints even if the actors move on the next tick.
local crossingTime=.21
local function exchangeMirror(s,cp,age,r,low)
    local t=clamp((age-.037)/.161,0,1)
    local crack=ease((age-.092)/.117)
    local split=clamp((age-crossingTime)/.304,0,1)
    local light=ease(t*1.85)*(1-ease((split-.325)/.675))
    if light<.015 then return end
    local face=F(cp)*A(-.836,.12*(1-t),.163*(1-t))
    local scale=(.24+.76*ease(t))*r
    local rise=1-(1-split)^3
    for i=1,6 do
        local spec=panes[1+(i-1)%3]
        local axis=face*A(0,0,i>3 and pi or 0)
        local c=spec.mid
        local drift=c.Unit*(1.473+.631*sin(3.113+i*2.74)^2)*rise
        local drop=V(0,.713*rise-1.88*split*split,.573*rise*cos(i*2.37))
        local spin=A(.84*rise*sin(i*4.25),1.76*rise*cos(i*3.89),.814*rise)
        local size=scale*(1-.444*split)
        local joint=axis*F(c*scale+(drift+drop)*r)*spin*F(-c*size)
        local function at(v) return joint*(v*size) end
        local root,tip,elbow,b=at(V(0,0,0)),at(spec.a),at(spec.k),at(spec.b)
        local part=glass(s,"Pane"..(1+(i-1)%3),"SwapPane",joint,V(size,size,.117*r),1-(.29+.58*rise)*light)
        if not part then
            local a=tip:Lerp(b,.5)
            local v=a-root
            if v.Magnitude>.033 then dot(s,"SwapPane",arcFrame(root+v*.628,v),
                V(v.Magnitude*.778,size*.166,.076),i%2==0 and sky or cyan,1-.432*light) end
        end
        rod(s,"SwapBevel",tip,b,.057*r,cyan,1-.946*light)
        if crack>0 and not low then
            rod(s,"SwapSeam",root,root:Lerp(elbow,min(1,crack*2)),.044*r,frost,1-light)
            if crack>.5 then rod(s,"SwapSeam",elbow,elbow:Lerp(tip,2*crack-1),.036*r,frost,1-light) end
        end
        if split>0 and (not low or i%2==0) then
            local e=axis*V((c.X*2.127+.318*sin(i*6.18))*r*rise,(c.Y*1.57+.851)*r*rise-2.15*split^2,
                .85*r*sin(4*i)*rise)
            glass(s,"Facet","SwapFlake",F(e)*A(7.63*split,i*2,4.108*split+i),V(.516,.188,.117)*r,1-light,cyan)
        end
    end
    local pulse=1-ease(abs(age-crossingTime)/.092)
    if not low and pulse>.057 then
        local sweep=ease((age-.12)/.09)
        for sign=-1,1,2 do
            local q=face*A(0,0,sign==1 and .41 or .41+pi)
            local a=q*V((.068+1-sweep+rise)*r,.124*rise,.167)
            local c=q*V((.44+1-sweep+rise*1.93)*r,0,.17)
            shard(s,"SeamImpact",c,a,.166*r,1-.926*pulse,frost)
            haze(s.seeds,false,a,1.79*r,.67*r,.32*sign,.29*pulse,sky)
        end
    end
    if pulse>0 then
        glint(s,cp,(Display.reduce and .384 or 1.012)*r*pulse,.112)
        if not low then
            local a=face*V(-r*2,0,.13)
            local b=face*V(r*2,0,.13)
            beam(s.seeds,"SwapStar",a,a:Lerp(cp,.35),b:Lerp(cp,.37),b,.159*r*pulse,1-pulse,2)
        end
    end
end
local function frostLanding(s,o,age,sign,low)
    local sweep=ease(age/.127)
    local land=clamp((age-.323)/.507,0,1)
    local fan=sin(pi*clamp(age/.263,0,1))
    local mist=(1-ease((age-.251)/.448))
    local frostFloor=sweep*(1-ease((land-.373)/.627))
    local size=1.65+1.73*sweep+.721*ease(land*2.46)
    if frostFloor>.02 then
        glass(s,"IceFloe","ExchangeIce",F(o)*A(0,1.04*sign,0),V(size,.091,size),1-.535*frostFloor)
        local n=low and 3 or 5
        for j=1,n do
            local a=sign*.315+j*2*pi/n
            local v=V(cos(a),0,sin(a))
            local edge=o+v*(size*.511)+up*.026
            local joint=o:Lerp(edge,.493)+V(v.Z,0,-v.X)*.206
            if low then rod(s,"FootVein",o,edge,.053,cyan,1-.93*frostFloor)
            else
                rod(s,"FootVein",o,joint,.047,cyan,1-.9*frostFloor)
                rod(s,"FootVein",joint,edge,.039,frost,1-.82*frostFloor)
            end
            if land>0 and land<.9 then
                local lift=sin(pi*land/.9)^.7
                shard(s,"FootSpire",edge,edge+(v*.48+up*(.518+.44*sin(j*4.6)^2))*lift,.214,.141+.79*land)
            end
        end
    end
    if fan>.064 then
        for j=-1,1,2 do
            local shoulder=F(o+V(j*.738,1.412,-.486))*A(-.846,0,0)
                *A(0,j<0 and pi or 0,0)*A(0,.124,.914-.802*sweep)
            glass(s,mode==2 and "Facet" or "Plume","RefractedEdge",shoulder,V(1.783+.446*sweep,.327,.136),1-.61*fan)
        end
    end
    if mist>.03 then
        haze(s.seeds,false,o+up*(.291+.623*sweep),3.38,1.733,.428*sign,.417*mist,sky)
        local x=clamp(age/.617,0,1)
        if not low then
            local cf=F(o+V(sign*(1.14+.426*sin(5*x)),.266+2.39*sin(pi*x^.728),.368))*A(.112,2.144*x,sign*.86*x)
            glass(s,mode==2 and "Facet" or "Plume","SwapDown",cf,V(1.189,.627,.376),1-.736*mist)
        end
    end
    if land>0 and land<.69 then ring(s,o,.73+2.249*sqrt(land),.095,.241+land,sign*.313) end
end
local function exchange(s,item,age)
    local e=item.e
    local a=point(s,e.ox,e.oy,.133)
    local b=point(s,e.x,e.y,.133)
    local delta=b-a
    local dist=delta.Magnitude
    local low=s.seeds.light or Display.reduce
    local own=item.style
    local second=styleFor(s,e.seat,e.firstMirror)
    local cp=(a+b)*.5+up*2.362
    local size=clamp(dist/8,.584,1)
    -- Separate the two refracted arcs even when the movement is along the view axis.
    local lane=dist>.03 and V(0,.734,.679):Cross(delta).Unit or V(0,.679,-.734)
    if age<.125 and not low then
        projection(s.seeds,"SwapTrace"..e.seat,own,F(a),age,0,.309*(1-age/.125),s.actors[e.seat].frostFive,true,-.357)
        projection(s.seeds,"SwapEcho"..e.seat,second,F(b),age,0,.309*(1-age/.125),s.actors[e.seat].frostFive,true,-.357)
    end
    local split=clamp((age-crossingTime+.064)/.153,0,1)
    if split>0 and split<1 then
        local o=sin(pi*split)
        for i=1,6 do
            selectStyle(i%2==0 and second or own)
            local cf=F(cp)*A(-.819,0,i*pi/3+.68*split)*F(.24+.873*o,0,.011*i)*A(.282,0,.71)
            glass(s,"TwinQuill","SwapSignature",cf,V(1.422,.431,.188)*size,1-.88*o)
        end
        selectStyle(own)
        glass(s,"Pearl","SwapPearl",F(cp),V(.485,.415,.417)*size,1-o)
    end
    if item.swapSound then
        local night=own==2
        local now=item.at+age
        if age>=crossingTime and not item.seam then
            item.seam=true
            if age<.344 then
                Audio.play(s,night and "drillSnap" or "aceDiamond",now,night and .684 or .762,
                    night and 1.044 or 1.296,"exchangeCut"..e.seat,nil,not low and own)
                if not low then Audio.play(s,"crack",now,night and .346 or .249,night and 1.083 or 1.617,"exchangeCrack"..e.seat) end
            end
        end
        if age>=.387 and not item.settled then
            item.settled=true
            if age<.523 then Audio.play(s,"freeze",now,night and .308 or .241,night and .868 or 1.473,"exchangeFoot"..e.seat) end
        end
    end
    -- Two ray tips travel on opposite banks of the same arc.
    if age<.693 then
        local x=clamp(age/(crossingTime*2),0,1)
        local k=x+.045*sin(2*pi*x)
        local alpha=ease(age/.064)*(1-ease((age-.366)/.211))
        local loft=Display.reduce and .69 or 1
        for sign=-1,1,2 do
            selectStyle(sign==1 and own or second)
            local start=sign==1 and a or b
            local goal=sign==1 and b or a
            local sweep=(goal-start)
            local night=mode==2
            local dir=abs(sweep.X)>.65 and (sweep.X>0 and 1 or -1) or sign
            local function path(v)
                local f=sin(pi*v)
                local curve=sin(2*pi*v)*min(dist*.177,1.69)*(.23+.77*ease(abs(v-.5)/.312))
                local sail=f*(night and -.313 or 1.278)
                return start+sweep*v+up*(1.656+sail*loft)
                    +lane*(sign*(curve+.41*f*size)*loft)
            end
            local pos=path(k)
            local roll=loft*(.17-.29*k+.132*cos(k*pi*2))+(night and -.144 or .091)
            local axis=F(pos)*A(-.849,0,0)*A(0,dir==1 and 0 or pi,0)*A(0,0,roll)
            local beat=cos(x*2*pi-.137)
            local r=size*(night and 1.362 or 1.418)*(.85+.15*sin(pi*x))
            glass(s,night and "Facet" or "Plume","PassingRay",axis*A(beat,.17,.163),V(r*1.38,r*.223,r*.185),1-.84*alpha)
            if k>.017 then
                -- The tail advances along the original arc after arrival.
                -- The fast core fades first, then the diffuse wake and down.
                local out=ease((age-.352)/.295)
                local wake=ease(age/.085)*(1-out)
                local tail=max(0,k-(night and .684 or .752)*(1-out))
                local endp=pos-axis.RightVector*(r*.24)
                local p=path(tail)
                local q=path(tail*.722+k*.278)+lane*sign*.276
                local y=path(tail*.269+k*.731)-lane*sign*.324
                local bend=lane*(sign*size*(.255+.143*sin(x*pi*2)))
                local w=size*(.689+.311*sin(pi*x))
                if not low or age<.512 then
                    beam(s.seeds,"FrostBridge",p,q+bend,y-bend,endp,(night and .337 or .459)*w,1-.49*wake,4)
                end
                if not low and s.seeds.flowN<s.seeds.flowMax-12 then
                    beam(s.seeds,"WakeFilament",p,q+bend,y-bend,endp,(night and .081 or .066)*w,1-.886*alpha,2)
                    beam(s.seeds,"WakeUndertow",p,q-bend*1.18,y+bend*1.27,endp,
                        (night and .102 or .134)*w,1-.463*wake,night and 3 or 1)
                    local curl=path(.452*tail+.548*k)+bend*.31
                    haze(s.seeds,false,curl,2.391*size,1.03*size,sign*.348,.259*wake,night and blue or sky)
                end
                if not low and s.seeds.n+s.seeds.used<s.seeds.cap*.72 then
                    for j=1,3 do
                        local v=(age-j*.058)/.49
                        if v>0 and v<1 then
                            local drift=sin(pi*v)
                            local t=min(k,.038+.142*j+.514*v)
                            local z=path(t)+lane*(sign*(.31-.163*j+.289*drift))+up*(.102-.662*v*v)
                            local d=path(min(1,t+.042))-path(max(0,t-.038))
                            if d.Magnitude>.02 then
                                glass(s,night and "Facet" or "Plume","RimeWake",arcFrame(z,d)*A(j+3.61*v,0,sign*.238),
                                    V(.704,.256,.196)*size*(.41+.59*drift),1-.725*drift,cyan)
                            end
                        end
                    end
                end
                if not low or k>.143 then
                    local back=path(max(0,k-.197))
                    local v=pos-back
                    if v.Magnitude>.04 then
                        glass(s,"Plume","SwapImage",arcFrame(back+up*(.263*sign),v)*A(2.11*x,0,-.145*sign),
                            V(1.07,.412,.239)*size,1-.503*alpha)
                    end
                end
            end
        end
    end
    selectStyle(own)
    exchangeMirror(s,cp,age,1.213*size,low)
    for i=1,2 do
        selectStyle(i==1 and second or own)
        frostLanding(s,i==1 and a or b,age,i==1 and -1 or 1,low)
    end
    selectStyle(own)
end
local function winterPass(s,e,u)
    local host=s.actors[e.seat]
    local rig=host.echoRig or host.reflection
    local from=host.now+up*.16
    local target=rig and rig.now and rig.now+up*.16 or point(s,e.x,e.y,.16)
    local d=target-from
    if d.Magnitude<.01 then return end
    local side=up:Cross(d.Unit)
    local own=host.frostStyle
    local second=styleFor(s,e.seat,e.firstMirror)
    local k=ease(u/.786)
    local fade=.087+.91*ease((u-.572)/.428)
    for j=0,1 do
        local sign=j==1 and 1 or -1
        selectStyle(j==1 and second or own)
        local a,b=from+up*.315,target+up*.315
        local spread=side*sign*1.496
        local c=a:Lerp(b,.31)+spread+up*2.216
        local h=a:Lerp(b,.69)-spread+up*1.33
        local mid=a:Lerp(c,k):Lerp(c:Lerp(h,k),k)
        local nextp=c:Lerp(h,k):Lerp(h:Lerp(b,k),k)
        local tip=mid:Lerp(nextp,k)
        beam(s.seeds,"FrostBridge",a,a:Lerp(c,k),mid,tip,.174,fade,4)
        if not s.seeds.light then
            beam(s.seeds,"BridgeFilament",a,a:Lerp(c+up*.117,k),mid+up*.096,tip,.071,fade,2)
        end
        if (nextp-mid).Magnitude>.001 then
            glass(s,"Facet","CrossingIce",arcFrame(tip,nextp-mid)*A(6.12*u,0,0),V(1.39,.314,.292),fade)
        end
        if not s.seeds.light then
            local p=tip+up*.02+side*sign*.342
            glass(s,"Plume","CrossingSnow",F(p)*A(.36,sign*u*3,.448),V(.821,.644,.621),fade)
        end
    end
    splinter(s,target+up*1.47,u,1.435,false)
    selectStyle(own)
end
local function twinCast(s,e,u,item)
    if mode then
        if e.fx=="MirrorAwake" then
            local age=u*item.life
            winterRite(s,item,age)
            return
        end
        if e.fx=="MirrorSwap" then
            local v=ease(u/.32)
            local night=mode==2
            for side=1,2 do
                local p=side==1 and point(s,e.ox,e.oy,1.882) or point(s,e.x,e.y,1.882)
                if night and v<1 then
                    local m=F(p)*A(-.51,pi*v,0)
                    dot(s,"TurningGlass",m,V(2.81,3.43,.055),deep,1-.57*sin(pi*v),true)
                    dot(s,"FlipEdge",m*F(0,0,.076),V(.052,3.45,.088),cyan,1-sin(pi*v))
                elseif v<1 then
                    for j=1,4 do
                        local f=F(p)*A(-.74,0,pi*j*.5+1.39*v)
                        glass(s,"Plume","SwapQuill",f*F(.51+1.09*sin(pi*v),0,0),V(1.264,.52,.223),1-.84*sin(pi*v))
                    end
                end
            end
            exchange(s,item,u*item.life)
            return
        end
        local z=point(s,e.x,e.y,.14)
        local build=ease(u/.44)
        if item.inherit and u<.647 then
            local v=ease(u/.647)
            local foot=z+up*.331
            local a=item.inherit
            local d=foot-a
            if d.Magnitude>.03 then
                local tip=a:Lerp(foot,v)+up*(1.078*sin(pi*v))
                local cf=arcFrame(tip,d)*A(2.34*v,0,.356)
                glass(s,"TwinQuill","MirrorInheritance",cf,V(1.569,.467,.214),1-.893*sin(pi*v))
                beam(s.seeds,"MirrorInlay",a,a+up*1.29,foot+up*.977,foot,.068,1-.678*sin(pi*v),2)
            end
        end
        dot(s,"MirrorBirth",F(z),V(3.5,.076,2.27),mode==1 and sky or deep,.24+.76*u)
        for j=1,3 do
            local m=F(z)*A(0,2*j*pi/3+1.57*build,0)*F(1.126,1.88*build,0)
            glass(s,mode==1 and "Plume" or "Facet","MirrorBirthLayer",m*A(0,0,1.38),V(3.172*build,.516,.326),.28+.72*u)
        end
        winterPass(s,e,u)
    end
    local p=point(s,e.x,e.y,.094)
    local q=point(s,e.ox,e.oy,.094)
    local swap=e.fx=="MirrorSwap"
    local big=e.fx=="MirrorAwake"
    local low=s.seeds.light
    local width=Display.reduce and .154 or big and .385 or swap and .319 or .211
    local actor=s.actors[e.seat]
    if swap then
        -- Both ends flash at once. The new owner has a second, private pulse.
        bridge(s,p,q,u,mode and width*.452 or width,.847)
        local mid=(p+q)*.5+up*1.912
        if u>.16 and u<.72 then
            local a=(u-.16)/.56
            flake(s,mid,1.137*sin(pi*a),.125+.858*a*a,false)
            glint(s,mid,.747*sin(pi*a),.261)
        end
        if s.seat==e.seat then
            local at=actor.now+up*.173
            for j=1,6 do
                local turn=F(at)*A(0,j*pi/3+.392*u,0)
                local r=1.86-.593*ease(u)
                shard(s,"SwapLanding",(turn*F(r,.038+1.437*u,0)).Position,
                    (turn*F(r+.161,1.124+1.023*u,0)).Position,.229,.079+.908*u*u)
            end
            ring(s,at,1.07+1.29*sqrt(u),.168,u,.393)
        end
    else
        local target=big and actor.reflection or actor.echoRig or actor.reflection
        if target and target.now then p=target.now+up*.092 end
        q=actor.now+up*.095
        if big then
            local t=ease(u/.318)
            local crack=ease((u-.427)/.287)
            crown(s,q,u,.978)
            flake(s,q,.53+2.934*t,.094+.882*u,true)
            if u<.738 then
                -- The surface rises behind the new image and opens into shards.
                mirror(s,p+up*(.432+1.748*t)+V(0,0,-.869),u/.62,.179+.776*t+.234*crack,
                    1-(1-crack)*t*.951,(1-t)*1.14-.27)
            end
            if u>.394 then
                local kick=clamp((u-.394)/.606,0,1)
                ring(s,p,.49+3.447*sqrt(kick),.286, kick,.51)
                pieces(s,p+up*1.623,kick,3.72,low and 6 or 13)
            end
            -- The same crest washes across every active body as the mirror breaks.
            if actor.echoRig then
                local copy=actor.echoRig.now+up*.115
                flake(s,copy,2.526*t,.158+.821*u,false)
                current(s,copy,u*5.31,1.924,.36+2.52*u,.95,.226,.061+.928*u)
            end
        else
            for j=-1,1,2 do
                local aim=p+V(j*1.283,.084,-.516)
                shard(s,"MirrorSprout",aim,aim+V(.493*j,3.184*ease(u*3.2),0),.511*(1-.68*u),.092+.873*u*u)
            end
        end
        bridge(s,p,q,u,mode and width*.418 or width,big and 3.047 or 1.1)
    end
    for _,at in ipairs({p,q}) do
        local r=big and 2.726 or swap and 1.933 or 2.053
        if not big or at==p then flake(s,at,r*(.44+.65*sqrt(u)),.13+.847*u*u,false) end
        for j=0,1 do
            current(s,at,j*pi+u*4.27,r*(.659+.391*u),.37+2.712*u,1.136,width*.744,.084+.902*u*u)
        end
        if not big and u>.337 then
            local b=(u-.337)/.663
            pieces(s,at+up*.693,b,r,low and 3 or 6)
        end
        if not low and s.seeds.n+s.seeds.used<s.seeds.cap*.61 then
            for j=1,(big and 4 or 2) do
                local a=2.399*j+u*2
                local v=at+V(r*cos(a)*.775,u*(2.903+.774*sin(j)),r*sin(a)*.775)
                glass(s,"FrostShard","RefractionChip",F(v)*A(a,u*4,1.22),V(.419,.146,.143),.065+.92*u*u)
            end
        end
    end
end
local function crescent(s,at,d,r,angle,fade,label)
    if r<.04 or fade>=.986 then return end
    local cf=arcFrame(at,d)*A(angle,0,0)
    local pool=s.seeds
    if pool.n+pool.used>=pool.cap then return end
    local p=mesh and mesh(pool,"RimeArc",cf,V(r,r,r),fade)
    if p then p.Name=label return end
    -- The fallback traces the same fork on devices without mesh baking.
    local function q(x,y,z) return (cf*F(x*r,y*r,z*r)).Position end
    stream(s,label,q(-.29,-.24,-.754),q(.207,1.174,-1.324),q(.207,1.174,1.324),q(-.29,-.24,.754),r*.116,fade,true)
end
local function splitCrystal(s,p,d,a,force,heavy)
    local low=s.seeds.light
    local cf=arcFrame(p,d)
    local r=(.27+1.31*(1-(1-a)^3))*force
    local flash=1-ease(a/.514)
    if flash>.016 and not Display.reduce then
        rod(s,"ImpactSpine",p-d*(1.18*force),p+d*(.913*force),.262*flash*force,frost,1-.946*flash)
        if not low then
            rod(s,"IceShock",p-d*(1.41*force),p+d*(.634*force),.624*flash*force,sky,1-.49*flash)
        end
    end
    -- Crystal splinters break sideways, then recoil against the shot.
    -- Each brighter filament rides the inside edge of a darker blue arc.
    for j=1,low and 3 or heavy and 7 or 5 do
        local side=cf*A(.56+j*2.4,0,0)
        local width=r*(.813+.23*cos(j*2.71))
        local tip=side*V((.36*sin(j*3.77)-.58*a)*r,width,0)
        local root=side*V(.093*r,width*(.105+.563*a),-.137*r)
        local b=side*V(.31*r,width*.41,-.148*r)
        local c=side*V(.25*r,width*.83,-.073*r)
        beam(s.seeds,"IceFracture",root,b,c,tip,.247*force*(1-.52*a),.21+.78*a*a,1)
        if not low then
            beam(s.seeds,"IceFlash",root,b,c,tip,.096*force,.053+.922*a,2)
            shard(s,"SplitTip",tip:Lerp(c,.42),tip+(tip-p)*.247,.162*force*(1-.63*a),.024+.956*a*a)
        end
    end
end
-- Pin the nose and preserve the last blade angle. The delay is entirely
-- visual. We never stop the simulation or the ice lane during a strike.
local function lanceBreak(s,item,d,age,force)
    local pool=s.seeds
    local low=pool.light
    local centre=item.entry
    local cf=arcFrame(centre,d)
    local hit=mode and ease((age-.034)/.055) or ease((age-.013)/.067)
    if mode and age<.183 then
        -- Compress the entry face, then drive a pulse along the actual chord.
        local pinch=1-ease((age-.021)/.063)
        local heat=sin(pi*clamp(age/.112,0,1))
        local lens=centre-d*(.191+.183*pinch)
        if heat>.04 then
            glass(s,"Pearl","BracedIce",F(lens)*(cf-centre),
                V(.29+.333*pinch,1.56*heat,1.56*heat),1-.638*heat)
            haze(pool,false,lens,2.375*heat,2.356*heat,0,.62*heat,frost)
            if not low and not Display.reduce then
                for j=1,3 do
                    local a=cf*A(j*2.094+.54*hit+.4,0,0)
                    local p0=a*V(-.16,1.97*pinch+.07,0)
                    local p1=a*V(-.32,.078,-.056)
                    beam(pool,"Inrush",p0,p0-d*.37,p1+a.LookVector*.42,p1,.169,1-.97*heat,2)
                end
            end
        end
        local run=ease((age-.076)/.052)
        if run>.01 then
            local k=1-ease((age-.127)/.056)
            local tip=centre:Lerp(item.exit,run)
            local back=centre:Lerp(tip,1-k)
            rod(s,"HeartFlash",back,tip,.125*k,frost,1-.967*k)
            if not low then
                local left=back-d*.141
                beam(pool,"RefractionJet",left,left+d*.079,tip-d*.107,tip,.486*k,1-.871*k,mode==1 and 2 or 4)
            end
        end
    end
    local elapsed=clamp((age-.078)/.162,0,1)
    local fly=1-(1-elapsed)^2.34
    local turn=(item.spin or .41)+hit*.228
    local length=4.30*(1-.558*hit)
    local shell=cf*F(-.5*length,0,0)
    if age<.113 then
        local fade=ease((age-.064)/.049)
        local breadth=(mode and 1.204 or 1.402)+.156*hit
        glass(s,mode and "Facet" or "CrownLance","StrikeShell",shell*A(turn,0,0),
            V(length,breadth,breadth),.192+.801*fade)
        glint(s,centre,(.773+.545*hit)*(1-fade),.083+.889*fade)
        haze(pool,false,centre,2.81+hit,2.56+hit,.133,.491*(1-fade),cyan)
        if not low and hit>.037 then
            for j=0,3 do
                local plane=cf*A(turn+j*pi*.5,0,0)
                local mid=plane*V(-.61*hit,.554*hit,.108)
                local tip=plane*V(-length*(.39+.047*j)*hit,.813*hit,-.186)
                rod(s,"LoadCrack",centre,mid,.056+.029*hit,frost,.111+.875*fade)
                rod(s,"LoadCrack",mid,tip,.047,cyan,.173+.816*fade)
                rod(s,"CrackBranch",mid,plane*V(-.84*hit,.624*hit,.373),.039,sky,.206+.78*fade)
            end
        end
    end
    if elapsed<1 then
        for j=0,3 do
            local side=cf*A(turn+j*pi*.5,0,0)
            local wing=wingFrame(shell,turn,j,(item.spread or .297)*(1-.42*hit),1)
            local reach=(1.491+.456*sin(j*4.46))*fly
            local root=wing.Position+d*(.614*hit)
            local p=root+side.UpVector*reach+side.LookVector*(.416*fly)
                -d*(.541*fly+.227*j*fly)-up*(elapsed^2*1.473)
            local size=1-.863*elapsed
            local rot=wing-wing.Position
            local w=F(p)*rot*A(.259*fly,elapsed*(2.31+j),fly*(1.893+j*.525))
            glass(s,mode==1 and "Vane" or "PrismWing","BrokenBlade",w,
                V(2.403*(1-.427*hit),mode and .369 or .476,mode and .226 or .276)*size,.061+.933*elapsed^2,cyan)
            if not low and fly>.036 then
                beam(pool,"BladeBreak",root,root+side.UpVector*.75,p+up*.126,p,.217*size,.132+.846*elapsed,4)
                for sign=-1,1,2 do
                    local axis=side.UpVector+sign*.711*side.LookVector-d*(.25+.42*sign)
                    local pos=p+axis*(fly*(.411+.131*cos(6*j+sign)))
                    shard(s,"FracturedBlade",pos,pos+axis*(.437*size),(.168+.041*sign)*size,.065+.88*elapsed)
                end
            end
        end
    end
    if age>=.068 and age<.217 then
        local travel=(age-.068)/.149
        local r=(.369+(mode and 1.926 or 2.479)*(1-(1-travel)^3))*force
        local at=centre-d*(.651*travel)
        -- A broken front with a fine core, so even at maximum expansion
        -- the target is legible through the pressure wave.
        for j=0,2 do
            local plane=arcFrame(at,d)*A(.338+travel*.481+2.0944*j,0,0)
            local k=r*(.76+.037*j)
            local a=plane*V(-.233*k,.58*k,-.811*k)
            local b=plane*V(.083*k,1.111*k,-.413*k)
            local c=plane*V(.089*k,1.153*k,.366*k)
            local edge=plane*V(-.165*k,.671*k,.738*k)
            beam(pool,"PressureFront",a,b,c,edge,.106+.071*(1-travel),.078+.885*travel,2)
            if not low then
                beam(pool,"PressureVeil",a-d*.061,b,c,edge,.321+.21*travel,.59+.393*travel,4)
            end
        end
        for sign=-1,1,2 do
            local pos=cf*V(-.328*travel,.481,r*.62*sign)
            haze(pool,false,pos,2.67,2.251,sign*.64,.442*sin(pi*travel),sky)
        end
    end
    if not low and age>.087 and age<.271 then
        local f=(age-.087)/.184
        local a=1-(1-f)^2.89
        local ground=V(centre.X,s.field.y+.092,centre.Z)
        for j=-2,2 do
            local dir=cf.RightVector*cos(j*1.013+.12)+cf.LookVector*sin(j*1.013+.12)
            local endpt=ground+dir*(a*(2.014+.37*cos(j*5.6)))
            local mid=ground:Lerp(endpt,.52)+cf.LookVector*(.28*a*sin(j*3.57+.83))
            local fade=.194+.795*f^1.71
            rod(s,"StrikeFault",ground,mid,.068,sky,fade)
            rod(s,"StrikeFault",mid,endpt,.043,cyan,fade)
            if f>.234 then
                local p=endpt+up*(.036+.192*sin(f*pi))
                shard(s,"FallingSleet",p,p+dir*.16+up*.176,.104,fade)
            end
        end
    end
    if age>.118 and age<.244 then
        local f=(age-.118)/.126
        local x=1-(1-f)^2
        local back=item.exit
        haze(pool,false,back,2.48,2.53,0,.421*(1-f),cyan)
        local tip=back+d*((mode==2 and 3.63 or mode and 3.093 or 2.647)*x)
        if mode and not low then
            for j=-1,1,2 do
                local q=cf*A(turn+.57+(j+1)*pi*.5,0,0)
                local bend=q.UpVector*(mode==1 and 1.027 or .668)
                local peak=tip+bend*x-d*(.345+.436*x)
                local tangent=d+bend*(mode==1 and .48 or .11)
                local size=sin(f*pi)^.51
                glass(s,mode==1 and "Vane" or "Facet","ExitSplinter",arcFrame(peak,tangent)*A(turn,0,0),
                    V(1.739,.413,.235)*size,.098+.871*f*f)
                beam(pool,"ExitQuill",back,back+d*.94+bend*.08,peak-d*.39,peak,.312*size,.184+.764*f,4)
            end
        end
        local fade=.058+.934*f
        rod(s,"ExitRay",back,tip,.132*(1-.721*f),frost,fade)
        glint(s,back,1.334*(1-f),fade)
        for j=1,low and 2 or 5 do
            local q=F(back)*(cf-centre)*A(2.4*j,0,0)
            local off=q.UpVector*x*(.891+.38*cos(j*3.717))
            local p=tip+off-d*(.31*j*x)
            beam(pool,"ExitSpray",back,back+d*.732,p-d*.667,p,.127*(1-.59*f),fade,2)
            if not low then shard(s,"ExitChip",p-d*.317,p+d*.122,.121,fade) end
        end
    end
end
-- Frost reaches the silhouette before the delayed cold resolves.
-- The second facet comes from the other side only on paired hits.
-- Condensation is pinned to the moving silhouette until the server's
-- delayed Chill event. The core stays on its near face, not inside the pod.
local function freezeIn(s,p,time,heavy,duet,owner,trio,level)
    local v=clamp((time-.054)/(C.frost.delay-.054),0,1)
    if v<=0 or v>=1 then return end
    local base=mode
    local night=base==2
    local low=s.seeds.light or Display.reduce
    local pull=ease((v-.342)/.658)
    local grow=ease(v/.38)
    local size=(heavy and 1.085 or 1)*(trio and 1.134 or duet and 1.08 or 1)
        *(level==5 and 1.12 or level>=4 and .864 or heavy and .814 or .582)
    local radius=(1.353+.769*grow)*(1-.936*pull)*size
    local roll=(night and -1 or 1)*(Display.reduce and .31 or 1)
    local plane=F(p)*A(-.812,0,0)
    local cf=plane*A(0,0,roll*(.347+v*(night and 3.611 or 3.115)))
    local fade=1-(level==5 and .976 or level>=3 and .829 or .562)*grow
    local count=trio and 3 or 2
    for j=0,count-1 do
        selectStyle(j==1 and (duet or trio) and s.seat==owner and 3-base or base,not heavy)
        local q=cf*A(0,0,j*2*pi/count)
        local tip=q*V(radius,.137*pull,.359+pull)
        local a=q*V(-.91*radius,.518*radius,-.343)
        local b=q*V(-.267*radius,-1.539*radius,-.486)
        local c=q*V(1.17*radius,-1.107*radius,.614+pull)
        beam(s.seeds,"Hoarfrost",a,b,c,tip,(duet and .322 or .269)*size,.043+.942*fade,4)
        if not low then
            beam(s.seeds,"RimeFiligree",a,b+up*.168,c+up*.124,tip,.081,fade,2)
            local bar=q*F(radius+.236,.014,.257+pull)*A(-.17,.06,1.07+.57*v)
            glass(s,"Plume","RimeInfall",bar,V(1.143,.634,.247)*size*grow*(1-.72*pull),fade+.086,cyan)
        end
        glass(s,"Facet",trio and "TrioSeed" or duet and "PairedSeed" or "ChillFocus",
            q*F(radius,0,.433+pull)*A(v*2.87,0,pi*.49),V(.773,.239,.224)*size*grow,fade,cyan)
        if trio and radius>.259 then
            local nextp=q*V(-.5*radius,.866*radius,.359+pull)
            rod(s,"TrioLine",tip,nextp,.062,cyan,.091+.879*fade)
        end
        if not low and (duet or level>=3) then haze(s.seeds,false,tip,1.493,1.307,v,.31*grow,sky) end
    end
    selectStyle(base,not heavy)
    if level==5 and time>C.frost.delay-.069 then
        local clampIn=ease((time-C.frost.delay+.069)/.069)
        local at=plane*F(0,0,1.396)
        local w=(1.201-.77*clampIn)*size
        dot(s,"ColdEclipse",at,V(w,w,.216),deep,1-.528*clampIn)
        if not low then
            for j=1,3 do
                local q=at*A(0,0,j*pi*2/3+roll*.462*clampIn)
                local from=q*V(w*1.36,0,.04)
                local to=q*V(w*.59,0,.196)
                shard(s,"PressureCut",from,to,.116,1-.936*clampIn,cyan)
            end
        end
    end
    if pull>.032 then
        local center=plane*F(0,0,1.273+.237*pull)
        local k=(.44+.712*pull)*size
        glass(s,"Pearl","CompressionHeart",center*A(0,0,v*2.6),V(.791,.687,.604)*k,.429-.304*pull,cyan)
        if not low then
            for i=1,3 do
                local q=center*A(0,0,roll*(i*pi*2/3+.237*v))
                local x=(1-.84*pull)*1.248
                local a=q*V(x+.63,0,0)
                local z=q*V(x,0,0)
                shard(s,"InwardNeedle",a,z,.144*pull,.413-.257*pull,cyan)
            end
            local flash=ease((pull-.577)/.423)
            glint(s,center*V(0,0,.366),(.264+.736*flash)*k,.118)
        end
        haze(s.seeds,false,center.Position,2.812-1.367*pull,2.207-pull,.14,.312*pull,sky)
    end
end
-- The initial flash points along the incoming shot. Delayed damage has
-- its own flower/cross instead of replaying that same flash twice.
-- Face the oblique court camera. A small fan opens back along the incoming
-- path. The lance blooms from two shoulders behind the victim, leaving the
-- centre open so the incoming crystal and the delayed chill stay distinct.
local function featherBloom(s,item,p,d,age,heavy)
    local e,pool=item.e,s.seeds
    if not mode or e.kind~="hit" or e.blocked or e.aegis then return end
    local link=item.link
    local low=pool.light or Display.reduce
    local night=mode==2
    local five=item.five
    local wing=heavy and not link
    local start,duration
    if heavy then
        start=wing and (item.lance and .136 or .079) or .025
        duration=link and .074 or wing and .16 or (night and .109 or .13)
    else
        start=.006
        duration=link and .075 or (night and .101 or .131)
    end
    local x=(age-start)/duration
    if x<=0 or x>=1 then return end
    local k=ease(x/(night and .319 or .409))
    local fade=1-ease((x-.484)/.516)
    local r=(five and 1 or .783)*(Display.reduce and .81 or 1)
    local tilt=clamp(d.Z,-1,1)*.132
    local surface=F(p)*A(-.691,0,tilt)
    local hit=item.entry or (p-d*1.17)
    local zAxis=surface.ZVector
    local front=hit+zAxis*.139
    local n=link and 1 or low and 2 or wing and (five and 4 or 3) or five and 3 or 2
    local function quill(root,dir,axis,len,width,phase,weight,j)
        local extension=1-(1-phase)^3
        local a=root+dir*(.111*len)
        local b=root+dir*((.278+.926*extension)*len)
        local drift=clamp((x-.46)*1.83,0,1)
        b=b+axis*(.129*len*drift)-up*(drift*drift*(night and .424 or .212))
        a=a:Lerp(b,.32*drift)
        local delta=b-a
        if delta.Magnitude<.031 then return end
        local v=delta.Unit
        local span=axis-v*v:Dot(axis)
        if span.Magnitude<.001 then return end
        local pose=CFrame.fromMatrix((a+b)*.5,v,span.Unit)*A(.19*sin(j*2.41+x*4.1),0,0)
        local w=width*(.172+.828*extension)*(.63+.37*fade)
        local alpha=1-weight*fade*ease(phase*3.41)
        glass(s,wing and night and "Facet" or "Plume",wing and "SwanFlightFeather" or link and "TwinBarb" or "SwanRosette",
            pose,V(delta.Magnitude,w,w*.749),alpha,night and blue or cyan)
        if not low and not link and j%2==1 then
            local crest=axis*w*.179
            beam(pool,"SwanRachis",a,a+delta*.21+crest,a+delta*.712+crest,b,.071*r,alpha,2)
            if five and j==1 and phase>.37 then
                glint(s,b,(wing and .441 or .241)*r,1-fade*sin(pi*phase*.698))
            end
        end
    end
    -- Keep the target's face open. Ice travels through the target on
    -- the actual shot axis instead of growing a mirrored crest on it.
    local side=V(-d.Z,0,d.X)
    if side.Magnitude<.01 then side=V(1,0,0) else side=side.Unit end
    local forward=night and .93 or .68
    if not wing then
        for j=1,n do
            local sign=j%2==0 and 1 or -1
            local root=front+d*(.37*k)+side*(.164*sign)
            local drift=(d*forward+side*(.59*sign)+up*(j==3 and -.311 or .33+.18*sign)).Unit
            quill(root,drift,up,(link and .488 or .774+.136*sign)*r,
                (link and .258 or .447)*r,clamp(x*2.16-.03*j,0,1),.71,j)
        end
        if not link and not low then
            beam(pool,"FeatherCurl",front,front+up*.526,front+d*.663+side*.438,
                front+d*(.341+k*.997)+up*.211,.083*r,1-.627*fade,4)
        end
        return
    end
    local exit=item.exit or p+d*1.04
    local push=(1-(1-k)^3)*r
    local lift=sin(pi*x)
    for sign=-1,1,2 do
        local axis=side*sign
        local origin=exit-d*.22+axis*.126+up*(sign*.094)
        local length=night and 2.91 or 2.01
        for j=1,n do
            local t=(j-1)/max(1,n-1)
            local phase=clamp((x-.202*t)*2.07,0,1)
            local rise=night and .31-.67*t or .93-.81*t+.26*lift
            local dir=(d*(forward+.38*t)+axis*(.946-.58*t)+up*rise).Unit
            local root=origin+dir*(.16+.43*k+.59*x*x)+axis*(.091*j)+d*.379*x
            quill(root,dir,up,(length-.932*t+.123*sign)*r,(night and .467 or .805)*r,
                phase,(.93-.26*t)*(1-.18*x),j)
        end
        local point=origin+d*(.21+length*push)+axis*(night and 1.23 or 1.52)*push
            +up*(night and -.624 or 1.49)*push
        local bend=origin+d*(.58*length*push)+axis*1.18*push
        local a=bend+up*(night and .374 or .842)*lift
        local b=point-d*.596+up*(night and .699 or .535)
        beam(pool,"WingSill",origin,a,b,point,.117*r,1-.76*fade,2)
        if not low then
            beam(pool,"WingFrost",origin,a,b,point,(night and .318 or .568)*r,1-.472*fade,night and 3 or 4)
            if five and x>.279 then
                local f=(x-.279)/.721
                local tip=point+d*(.694*f)+up*(.19-.61*f*f)
                shard(s,"ExitFrost",tip-d*.399,tip,.141*r,1-.88*sin(pi*f),cyan)
                haze(pool,false,tip,night and 1.337 or 1.93,1.037,sign*.47,.32*fade,sky)
            end
        end
    end
end
local function winterStrike(s,centre,d,age,force,heavy)
    local t=clamp((age-(heavy and .079 or .013))/(heavy and .111 or .121),0,1)
    local cf=arcFrame(centre,d)
    local f=1-ease(age/.073)
    if f>.01 then
        rod(s,"ContactSpark",centre-d*force*(.809+f),centre+d*.441*force,.116*force,frost,1-.939*f)
        haze(s.seeds,false,centre,force*2.61,force*1.834,.147,.48*f,cyan)
    end
    if t<=0 or t>=1 then return end
    -- A held highlight marks the entry surface. It opens on a tangent
    -- before the exit feathers cross the far edge of the silhouette.
    if not (s.seeds.light or Display.reduce) and force>.698 and s.seeds.flowN<s.seeds.flowMax-17 then
        local split=sin(pi*t)
        local open=1-(1-t)^3
        local side=V(-d.Z,0,d.X)
        local lip=centre-d*(.183+.267*(1-t))
        local tangent=(up*.69+side*(mode==1 and .73 or -.73)).Unit
        local length=force*(heavy and 1.861 or 1.327)*open
        for sign=-1,1,2 do
            local a=lip+tangent*(length*sign*t*.62)
            local b=lip+tangent*(length*sign)+d*(mode==1 and .477 or .231)*open
            local light=a:Lerp(b,.51)-d*(mode==1 and .442 or .174)*split
            beam(s.seeds,"RimeChisel",a,light,light:Lerp(b,.47),b,(heavy and .175 or .092)*force,1-.943*split,2)
            if heavy or sign==1 then shard(s,"FrostBarb",light,b,.113*force,1-.826*split,sky) end
        end
    end
    if not heavy then return end
    local phase=1-(1-t)^2.38
    for j=1,s.seeds.light and 2 or heavy and 3 or 2 do
        local q=cf*A(j*2.4+.268,0,0)
        local v=force*(.827+.233*sin(j*7.9))
        local reach=(heavy and 2.493 or 1.459)*phase*v
        local edge=q*V(reach*.886,reach*(.83+.192*cos(j*5.451)),0)
        local a=q*V(.063,.329*v,0)
        local b=q*V(.22,reach*.947,.147*v)
        local c=q*V(reach*.769,reach*.862,.087)
        beam(s.seeds,"ForwardFrost",a,b,c,edge,.128*force,.112+.879*t,2)
        if not s.seeds.light then
            local spin=F(edge)*(q-centre)*A(t*2.189,.227,.541)
            glass(s,mode==2 and "Facet" or "Vane","ForwardPetal",spin,
                V(.673,.23,.191)*v*(1-.823*t),.073+.917*t*t)
        end
    end
end
-- Only the rising 5 -> 6 edge calls this. Leave the central lane clear
-- for the defender, then let the bird disintegrate into settling ice.
local function sixthFlight(s,p,at,u,low)
    local day=mode==1
    local lift=ease(u/(day and .286 or .207))
    local turn=ease((u-(day and .284 or .21))/(day and .414 or .29))
    local fall=ease((u-.498)/.502)
    local alpha=ease((u+.037)/.128)*(1-ease((u-.456)/.377))
    local spread=lift*(1-.67*turn)
    local lean=day and -.29+.442*lift or .253-.886*turn
    local h=day and 1.037+1.33*lift+.481*turn or 2.149+.591*lift-1.773*turn
    local pos=at+V(0,h,-1.271+.328*turn)
    local pose=F(pos)*A(-.842,day and .135 or -.192,lean)
    local size=(day and 1.846 or 1.883)*(.648+.352*lift)
    if Display.reduce then size=size*.813 end
    crest(s,pose,size,spread,.705-1.335*lift+.603*turn,.79*alpha,u*6.16)
    local f=1-ease((u-.287)/.677)
    local surge=ease(u/.347)
    if f>.023 then
        local base=F(p+up*.178)
        for j=1,6 do
            local jolt=.631+.383*surge
            local q=base*A(0,.342+j*pi/3,0)
            local root=q*V(.62,0,0)
            local petal=ease((u-.026*((j-1)%3))/.284)
            local tip=q*V(.841+(day and 2.177 or 3.244)*surge,
                .168+(day and (2.184+.416*sin(j*4.81))*petal*(1-.73*turn) or .262*surge),.32*petal*sin(3.2*j))
            local v=tip-root
            glass(s,day and "Plume" or "Facet","HoarCrown",arcFrame((root+tip)*.5,v),
                V(v.Magnitude,(day and .916 or .394)*jolt,.364)*(.709+.291*f),1-(day and .692 or .823)*f,sky)
            if not low then
                local edge=q*V(1.347+2.79*surge,.139,.072)
                local elbow=q*V(.671+1.645*surge,.146,.283)
                rod(s,"RadialFault",elbow,edge,.066*f,cyan,1-.866*f)
                if j%2==1 then glint(s,tip,.296*jolt,.113+.714*fall) end
            end
        end
        local begin=ease((u-.043)/.257)
        for sign=-1,1,2 do
            local edge=at+V(sign*(1.461+1.835*begin),-.761+.34*turn,.25)
            haze(s.seeds,false,edge,1.564+1.468*begin,1.389+begin,sign*.177,.528*f*begin,sky)
        end
    end
    if u>.341 and not low then
        local x=clamp((u-.341)/.659,0,1)
        for i=1,6 do
            local dir=i%2==0 and 1 or -1
            local r=.881+.667*((i-1)%3)
            local tip=at+V(dir*r*(1.107+1.135*x),1.513+.277*i+x*.629-4.872*x*x,-.397+.236*i)
            glass(s,day and "Plume" or "Facet","MoultingIce",F(tip)*A(i+x*3.013,-.24,dir*(x*2.76-.713)),
                V(1.03,.481,.192)*(1-.56*x),1-.914*sin(pi*x)^.723,cyan)
        end
    end
end
local function iceConfluence(s,at,size,u,owner)
    local style=mode
    local v=ease(u/.408)
    local amp=1-ease((u-.327)/.659)
    local center=F(at)*A(-.871,0,.083+.811*v)
    local r=(.351+1.784*v)*size
    for j=1,3 do
        selectStyle(j==2 and s.seat==owner and 3-style or style)
        local q=center*A(0,0,j*2*pi/3)
        local p=q*V(r,0,.434)
        local edge=q*V(-.5*r,.866*r,.434)
        rod(s,"TrioRay",p,edge,.096,cyan,1-.882*amp)
        glass(s,"Facet","TrioIce",q*F(r,0,.44)*A(.39,.23,u*3),V(.884,.376,.273)*amp,1-.894*amp,cyan)
        if not s.seeds.light then
            glass(s,"Plume","TrioPetal",q*F(-r,0,.114),V(1.119,.64,.22)*amp,1-.868*amp,cyan)
        end
    end
    selectStyle(style)
end
local function winterBurst(s,p,at,age,u,size,e,low)
    local full=e.full
    -- Preserve the single 5 -> 6 accent. A refresh at six is a chip, not
    -- another shattering crown, including for an isolated delayed copy.
    if not full then
        local n=e.frost or 0
        if u>.77 then return end
        local refresh=n>=6
        if n>0 and not refresh then
            local night=mode==2
            local open=ease(u/.413)
            local k=sin(pi*u/.77)
            local m=F(at)*A(-.78,0,night and -.362 or .21)
            local r=night and 1.67-1.46*open or .26+1.23*open
            for j=1,(low and 2 or 3) do
                local q=m*A(0,0,j*2*pi/3+.29*open)
                glass(s,night and "Facet" or "TwinQuill","ChillPetal",q*F(r,0,.174)*A(.14,0,night and .934 or .15),V(.887,.39,.218)*k,1-.81*k)
            end
            if night then
                glass(s,"Crescent","AfterMoon",m*F(0,0,.212),V(.991,1.74,.149)*k,1-.84*k)
            else
                glint(s,at,.643*k,.248)
            end
        end
        local strength=refresh and .41 or .37+.09*n
        local hit=at-incoming(e)*.781+up*.223
        local glow=1-ease(u/.57)
        local turn=F(hit)*A(-.813,0,mode==1 and .47 or -.82)
        local len=(.29+1.334*ease(u/.39))*strength
        local dir=turn.RightVector
        rod(s,"RimeTick",hit-dir*len,hit+dir*len,.107*strength,cyan,1-.92*glow)
        if not low and not Display.reduce then
            haze(s.seeds,false,hit,1.643*strength,1.263*strength,0,.306*glow,sky)
            if n>=3 and not refresh then
                local a=turn*V(-1.27*len,-.215,.11)
                local b=turn*V(.773*len,.137,.15)
                beam(s.seeds,"HoarEdge",a,a+up*.563,b+up*.12,b,.12,1-.868*glow,4)
            end
        end
        return
    end
    if full then
        sixthFlight(s,p,at,u,low or Display.reduce)
        local r=sin(pi*clamp((age-.069)/.217,0,1))
        if r>.03 then
            local moon=F(at+up*.31)*A(-.76,0,u*.61)
            local night=mode==2
            dot(s,"Totality",moon,V(1.81,1.81,.13)*r,rgb(7,18,58),.125)
            glass(s,"Crescent","SixthMoon",moon*F(.16*r,0,.138),V(.971,2.04,.137)*r,.036)
            glint(s,moon*V(0,0,.239),(night and .94 or .42)*r,.141)
        end
        local night=mode==2
        local beat=clamp((age-.043)/.203,0,1)
        local peak=sin(pi*beat)^.763
        if beat>0 and beat<1 then
            local x=1-(1-beat)^3
            local ground=p+up*.163
            if s.seeds.flowN<s.seeds.flowMax-10 then
                ring(s,ground,1.451+3.396*x,.087+.139*peak,1-.831*peak,.541)
            end
            if not low and not Display.reduce and s.seeds.n+s.seeds.used<s.seeds.cap*.72 then
                for sign=-1,1,2 do
                    local c=F(at)*A(-.853,0,night and -.721 or .178)*A(0,0,sign==-1 and pi or 0)
                    local o=c*V(.23+.918*x,0,.18)
                    local z=c*V(.43+3.853*x,0,.212)
                    local lift=(night and -.49 or 1.87)*peak
                    beam(s.seeds,"CrystalRecoil",o,o:Lerp(z,.394)+up*lift,z+up*lift,z,.113+.118*peak,1-.88*peak,2)
                    shard(s,"IceWhip",z,z+(z-o)*.221,.147,1-.727*peak,frost)
                end
            end
        end
        if night and age<.207 then
            -- Shards run diagonally into the ground, followed by a brief
            -- contrasting reflection. Both are local to the one cold hit.
            local t=clamp(age/.188,0,1)
            local top=at+V(-2.339,3.78,-.811)
            local bottom=p+V(1.689,.169,.456)
            local a=top:Lerp(bottom,ease((t-.28)/.72))
            local b=top:Lerp(bottom,.254+.746*ease(t/.59))
            local v=b-a
            if v.Magnitude>.059 then
                local f=1-ease((t-.56)/.44)
                glass(s,"Facet","EclipseBlade",arcFrame(a:Lerp(b,.5),v),
                    V(v.Magnitude,.635*f,.421*f),1-.913*f,deep)
                beam(s.seeds,"EclipseEdge",a,a+v*.36,b-v*.31,b,.122,1-.961*f,2)
            end
            if t>.379 then haze(s.seeds,false,bottom,5.31,2.37,.04,.489*sin(t*pi),deep) end
        end
        if night and age>.184 and age<.33 and not Display.reduce then
            local cut=(age-.184)/.146
            local cf=F(at)*A(-.821,0,-.871)
            local w=sin(cut*pi)
            local left=cf*V(-2.892,.091,.329)
            local right=cf*V(2.746,.192,.336)
            beam(s.seeds,"NightReprise",left,at+up*.413,at-up*.643,right,.252*w,1-.92*w,4)
            glint(s,at+up*.51,.727*w,.154)
        end
    end
    if mode==2 then
        local core=1-ease(age/.101)
        if core>.022 then
            glass(s,"Pearl","AbyssIce",F(at)*A(-.61,.471,age*12.31),
                V(1.19,1.013,1.037)*size*core,.152+.74*(1-core),deep)
        end
        crossCut(s,at,age,1.616*size,full and 1.347 or .946)
    else
        local bloom=1-(1-u)^3
        if not low and s.seeds.used+s.seeds.n<s.seeds.cap*.76 then
            local petals=6
            for j=1,petals do
                local layer=F(p+up*(.19+1.153*bloom))*A(-.34,0,2*pi*j/petals+.38*bloom)
                local e=ease((u-.026*(j%2))/.361)
                local fold=e*(1-ease((u-.432)/.524))
                glass(s,"Plume","IceCorolla",layer*F((.571+e*.731)*size,.143,.16)*A(.971*(1-e),0,-.274),
                    V(1.13,.617,.321)*size*fold,1-.626*fold)
            end
        end
        local q=F(at)*A(-.587,0,.381+.697*bloom)
        for j=0,1 do
            local cf=q*A(0,0,j*pi)
            local r=(.367+.782*bloom)*size
            local o=cf*V(-r,0,0)
            local a=cf*V(-r,1.346*r,.342)
            local b=cf*V(r,1.434*r,-.26)
            local z=cf*V(r,.179,0)
            beam(s.seeds,"BloomRing",o,a,b,z,.211,.63+.41*u,4)
            beam(s.seeds,"FlowerThread",o,a,b,z,.071,.074+.915*u,2)
            if not low then
                local c=cf*F(r,.41-u,0)*A(2.32*u,0,1.39+.674*u)
                glass(s,"Plume","DewFeather",c,V(.744,.566,.416)*size,.167+.814*u*u)
            end
        end
    end
    if not full or not low then splinter(s,at,u,full and 1.147 or size,false) end
    if full then
        local k=ease(u/.283)
        frostSigil(s,p+up*.188,.194+.374*k,2.16+.867*k,.49*(1-ease((u-.337)/.663)))
    end
end
local function impact(s,hit,d,a,force,heavy,linked,five,lance)
    local centre=five and hit or hit-d*.084
    local open=1-(1-a)^3
    local size=(.309+.923*open)*force
    local low=s.seeds.light
    if a<.548 and not lance then
        local z=a/.548
        local thin=1-.767*ease(z)
        local key=mode and ((five or heavy) and "Facet" or "Pearl") or five and "RimeDart" or (heavy and "QuartzBlade" or "GlacierGlass")
        glass(s,key,"PressedIce",
            arcFrame(centre-d*.216*thin,d),V((heavy and 1.188 or .734)*thin,.82+.637*z,.85+.588*z)*force,.034+.925*z*z)
    end
    if five and not linked and (not mode or heavy) then splitCrystal(s,centre,d,a,force,heavy) end
    if not lance then glint(s,centre,1.329*force*(1-a)^1.39,a) end
    if not mode and not linked and not lance then
        crescent(s,hit-d*(.418*open),d,size,.419+.26*a,.037+.928*a*a,"RimeCrescent")
        if not low then
            crescent(s,hit-d*(.247*open),d,size*.868,3.581-.29*a,.115+.834*a,"RimeBackwash")
        end
    end
    if low then return end
    local axis=V(-d.Z,0,d.X)
    for j=1,mode and (linked and 1 or heavy and 3 or 2) or linked and 2 or lance and 4 or heavy and 7 or 5 do
        local angle=j*2.39996+.268
        local velocity=(axis*cos(angle)+up*sin(angle))*(1.051+.317*sin(7*j))-d*(.74+.36*cos(j))
        local offset=velocity*(.153+open)*force-up*(.791*a*a)
        local tip=centre+offset
        shard(s,"FrostContact",tip-velocity*(.756-.631*a)*force,tip,.177*force*(1-.677*a),.035+.926*a*a)
    end
end
-- Grow branching seams along a curved patch on the struck side of the body.
-- Their roots track the target through movement and swaps until confirmation.
local function seams(s,base,d,t,heavy,seat,off)
    if t<.121 or s.seeds.light or s.seeds.n+s.seeds.used>s.seeds.cap*.77 then return end
    local side=V(-d.Z,0,d.X)
    local radius=1.281
    if mode then
        local _,r=profile(s,seat,d)
        local drift,depth=surface(r,off)
        d=(d*depth-side*drift).Unit
        side=V(-d.Z,0,d.X)
        radius=r+.037
    end
    local g=ease((t-.119)*1.984)
    local glow=.451-.386*ease(t)+(mode and .37*ease((t-.686)/.259) or 0)
    local n=heavy and 4 or 3
    for i=1,n do
        local a=2*pi*i/n+.271
        local axis=side*cos(a)+up*sin(a)
        local cross=side*sin(a)-up*cos(a)
        local function mark(q,h)
            local k=q*g
            return base-d*(radius*cos(k))+axis*(radius*sin(k))+cross*h*g
        end
        local start=mark(0,0)
        local mid=mark(.328,.124)
        local tip=mark(.762,-.106)
        rod(s,"FrostSeam",start,mid,.079,cyan,glow)
        rod(s,"FrostSeam",mid,tip,.057,frost,glow)
        if t>.44 then
            shard(s,"FrostSplinter",mid,mark(.681,.413)-d*.051,.107,.272)
        end
    end
end
local function incubate(s,at,t,heavy,d,height,event)
    local p=at+up*(height-.213)
    seams(s,at+up*height,d,t,heavy,event.seat,(event.frostOffset or 0)*s.field.scale)
    local gather=ease((t-.307)/.693)
    local f=.293-.221*gather
    local r=(1.651+.293*sin(t*pi))*(1-.83*gather)
    local low=s.seeds.light
    local h=.174+.523*gather
    local w=mode and (heavy and .058 or .039) or heavy and .167 or .118
    for i=0,1 do
        local a=pi*i+.14+3.92*t
        local cf=F(p)*A(0,a,0)
        local d=(cf*F(r,h-.47,0)).Position
        local b=(cf*F(-r,-h,-1.216*r)).Position
        local c=(cf*F(r,0,-1.196*r)).Position
        local o=(cf*F(-r,-h,0)).Position
        stream(s,"ColdConvergence",o,b,c,d,w,f,i==1)
        if not low then glint(s,d,.24+.163*gather,f) end
    end
    if t>.111 then
        local floor=at+up*.108
        local n=low and 3 or 6
        for j=1,n do
            local a=.35+j*pi*2/n+.183*sin(j*4)
            local ray=V(cos(a),0,sin(a))
            local reach=(1.516+.191*sin(j*7))*ease((t-.111)*2.27)
            local edge=floor+ray*reach
            local start=edge+ray*.18
            rod(s,"ChillVein",floor,edge,.043,cyan,.37)
            shard(s,"ChillSeed",edge,start+up*(.173+(.542+.18*cos(j*5))*gather),.221,.143)
        end
    end
end
local function rupture(s,p,n,u,full,link,height,five)
    local low=s.seeds.light
    if mode and not full then
        if u>.72 then return end
        local small=n<3 or n>=6
        local tier=small and .55 or n==5 and 1 or .79
        local fade=1-ease(u/.72)
        local origin=p+up*.141
        local seed=.96+n*1.71
        local count=(small or low or Display.reduce) and 1 or n==5 and 4 or 3
        for j=1,count do
            local a=seed+2.4*j
            local ray=V(cos(a),0,sin(a))
            local reach=(.45+1.48*ease(u/.324))*tier
            local tip=origin+ray*reach
            local elbow=origin+ray*(reach*.57)+V(ray.Z,0,-ray.X)*.16
            if not small then
                rod(s,"RimeCrack",origin,elbow,.063,sky,1-.632*fade)
                rod(s,"RimeCrack",elbow,tip,.041,cyan,1-.917*fade)
            end
            shard(s,"ChillCrystal",tip,tip+(ray*.319+up*(.717+.123*sin(j*5.42)))*tier*fade,.199*tier,1-.927*fade)
        end
        return
    end
    local x=1-(1-u)^4
    local w=link and .634 or full and 1.348 or n==0 and .678 or .914+.065*n
    local centre=p+up*((height or 1.981)-.213)
    local r=w*(.486+1.516*x+.174*u)
    local f=.064+.93*u*u
    if five and not link and n>0 then
        local weight=n/6
        local f=ease(u/.43)
        local fade=1-(1-u)^2
        haze(s.seeds,false,centre,3.61*w,3.26*w,0,.361*(1-u),cyan)
        if not low then
            for j=1,3+math.floor(n*.5) do
                local a=2.4*j+.15*n
                local ray=V(cos(a),0,sin(a))
                local foot=p+up*.133
                local endp=foot+ray*(1.775+.83*weight+.32*sin(3.24*j))*f
                local mid=foot:Lerp(endp,.619)+V(ray.Z,0,-ray.X)*.264*f
                rod(s,"RimeCrack",foot,mid,.084,sky,fade)
                rod(s,"RimeCrack",mid,endp,.05,frost,fade)
                if j%2==0 then
                    haze(s.seeds,false,endp+up*(.227+u),2.524,1.63,0,.36*sin(pi*u),sky)
                end
            end
        end
    end
    -- The white centre breaks open at chest level, before the floor ring.
    local flash=centre+V(0,.713,.893)
    glint(s,flash,(1.884-1.807*x)*w*(five and .704 or 1),.965*x)
    if not link and u<.573 then
        local side=V(.357,.884,.317).Unit
        local grow=w*(.53+1.551*x)
        crescent(s,centre,side,grow,.257+u*.73,.102+1.52*u,"ShatterFront")
        if not low then
            crescent(s,centre,side,grow*.903,pi+.371+u*.41,.18+1.35*u,"ShatterBack")
            for j=1,full and 6 or 4 do
                local a=j*2.39996
                local dir=V(cos(a),.492*sin(3.714*j)+.177,sin(a))
                local radius=grow*(1.327+.316*cos(j*7))
                local tip=centre+dir*radius
                local tail=centre+dir*radius*(.217+1.201*u)
                shard(s,"BreakLance",tail,tip,(.261-.318*u)*w,.027+2.71*u*u)
                if full and j%2==1 then glint(s,tip,.394,.155+1.179*u) end
            end
        end
    end
    if not link then
        local mark=p+up*.097
        local wave=r*2.474
        local lift=(.194+1.074*sin(pi*min(1,u*1.71)))*(1-u)*w
        if mesh and lift>.032 then
            glass(s,"FrostWave","IceSurge",F(mark)*A(0,.413*n-.25*u,0),V(wave,lift,wave),.382+.611*u)
        elseif lift>.032 then
            ring(s,mark,r*1.126,.089*w,f,.218)
        end
        if full then
            if not mode then crown(s,p,u*.827,.838,true) end
            if not mode and u>.173 then
                local after=.73+3.718*sqrt(u-.173)
                ring(s,p+up*.273,after,.094,u,.219)
            end
        end
    end
    -- Shards thrust up in succession around the target. Their bases stay
    -- in contact with the ground until the smaller airborne splinters fall.
    local spikes=link and 2 or low and 3 or full and 8 or 5
    if mode and (low or s.seeds.n+s.seeds.used>s.seeds.cap*.59) then spikes=link and 1 or full and 5 or 3 end
    if mode and full then spikes=(low or Display.reduce) and 2 or 4 end
    for j=1,spikes do
        local az=.363*n+2.39996*j
        local ray=V(cos(az),0,sin(az))
        local t=clamp((u-.037*((j-1)%3))*1.081,0,1)
        local rise=(.19+.81*ease(t/.29))*(1-ease((t-.378)/.612))
        local root=p+ray*w*(.938+.216*sin(j*5.1)+.524*x)+up*(.093+(link and .91 or 0))
        local tip=root+(ray*(.615+.371*cos(j*7.53))+up*(1.516+.694*sin(j*2.71)))*rise*w
        shard(s,"ChillCrystal",root,tip,(.162+.272*rise)*w,f)
        if full and not low and j%2==1 then glint(s,tip,.337*(1-u),f) end
    end
    local count=link and 3 or full and (low and 7 or 13) or low and 3 or 7
    if mode and (full or s.seeds.n+s.seeds.used>s.seeds.cap*.59) then count=link and 1 or low and 2 or 4 end
    pieces(s,centre,u,full and 4.218 or 2.561*w,count)
    if not mode and not low and not link then
        current(s,centre,.36+u*2.49,r,.073-.651*u,.796,.099*w,.288+.699*u)
    end
end
-- A closing black vault or an opening two-tier frost lotus.
-- The radial cracks in the lake remain visible through both effects.
-- Ice dendrites grow from the impact. Draw the ridge before the two
-- side branches, then take it back into the reflection as the mist clears.
-- Mirror Lake uses the same short-lived resources as the live fight.
local function lakeArt(s,show)
    local art=paletteTools(s,show)
    s.seeds.cap=s.seeds.cap+(art.low and 74 or 124)
    show.stage.draw(s,show,art)
end
function FX.finale(s,show)
    local t,impact=show.t,show.frostImpact
    local lead=impact-.672
    local target=show.b
    local p=target+up*1.788
    local arm=ease((t-.142)/.361)
    local volley=ease((t-lead)/.434)
    local ready=ease((t-lead-.183)/.396)
    local freeze=ease((t-impact+.116)/.107)
    local a=s.actors[show.winner]
    selectStyle(show.lake)
    if show.lake then lakeArt(s,show) return end
    local source=a.frostPort or show.a+up*2.95
    if t<impact then
        for sign=-1,1,2 do
            local crest=show.a+show.side*(sign*1.68)+up*(.84+2.418*arm)
            local b=crest+up*(1.516*arm)+show.side*(1.492*sign)
            local c=p+up*.853+show.side*sign
            local left=crest:Lerp(b,volley):Lerp(b:Lerp(c,volley),volley)
            local right=b:Lerp(c,volley):Lerp(c:Lerp(p,volley),volley)
            local tip=left:Lerp(right,volley)
            local aim=(right-left).Unit
            if volley<1 then
                shard(s,"CrownSpear",tip-aim*1.193*arm,tip+aim*.772*arm,.614*arm,.043)
                if volley>.01 then stream(s,"TwinFinale",crest,crest:Lerp(b,volley),left,tip,.424,.106,true) end
            end
        end
        if arm>0 and volley<1 then
            local nose=source:Lerp(p,volley)
            local d=(p-source).Unit
            local k=arm*(.592+.401*volley)
            local facing=arcFrame(nose,d)*A(t*7.71,0,0)
            glass(s,mode and "Facet" or a.frostFive and "CrownLance" or "QuartzBlade","FinalBlade",facing,
                (mode and V(4.173,1.214,1.214) or V(3.74,1.41,1.41))*k,.012)
            if a.frostFive then wings(s,arcFrame(nose,d),t*7.71,1-.48*volley,k,0) end
            if a.frostFive and volley>0 then
                local axis=arcFrame(nose,d)*A(-t*8.31,0,0)
                for side=-1,1,2 do
                    stream(s,"FinalPrism",source,source:Lerp(nose,.38)+axis.UpVector*side*2.17,
                        nose:Lerp(source,.31)+axis.LookVector*side*2.39,nose,.263,.074,side==1)
                end
            end
            glint(s,nose,k,.083)
            if volley>0 then
                beam(s.seeds,"FinalFlash",source,source:Lerp(nose,.23),source:Lerp(nose,.68),nose,1.22,.197,2)
            end
        end
        if ready>0 then
            ring(s,target+up*.109,3.26-1.07*freeze,.258,.17,.136)
            flake(s,target+up*.096,3.615*ready,.169,true)
            crown(s,target,ready*.43,.916)
            mirror(s,p+V(0,.27,.792),.14+.79*ready,.27+.754*ready,1-ready*(.73+.246*freeze),.139*(1-ready))
            current(s,target,t*4.29,2.264,2.792*ready,1.233,.264,.039)
        end
    else
        local u=clamp((t-impact)/.916,0,1)
        if u<.747 then rupture(s,target,6,u/.747,true,false) end
        local mark=target+up*.074
        local f=.218+.757*u*u
        glass(s,"IceFloe","FrozenCrater",F(mark)*A(0,.38,0),V(6.88,.129,6.631),f)
        flake(s,mark+up*.079,3.046,f,true)
        for j=1,9 do
            local a=j*2.39996
            local ray=V(cos(a),0,sin(a))
            local root=mark+ray*2.498
            shard(s,"FrozenRim",root,root+ray*(.482+.243*sin(a*4))+up*(.842+.327*sin(7*j))*(1-u),.479,f)
        end
    end
end
-- World-anchored marks. At most one recent contact and one large
-- fracture per seat survive. Age them after the live effects so that
-- a residual mark cannot displace a projectile or a mirror segment.
local function remember(s,item)
    local e,pool=item.e,s.seeds
    if not mode or item.mark or item.link or e.blocked or e.aegis then return end
    local mirror=e.fx=="MirrorAwake"
    local full=e.full
    if not (mirror or full or e.kind=="hit" and (e.fx=="Spike" or e.fx=="Frost")) then return end
    if not e.x or not e.y or not e.seat then return end
    item.mark=true
    local major=full or mirror
    local key=e.seat+(major and 2 or 0)
    pool.rimeTraces=pool.rimeTraces or {}
    local at=item.at+(mirror and .38 or 0)
    local old=pool.rimeTraces[key]
    if old and old.at>at then return end
    pool.rimeTraces[key]={at=at,style=mode,ordinary=e.fx=="Frost",origin=point(s,e.x,e.y,.089),major=major,
        life=mirror and 1.5 or full and 1.2 or e.fx=="Spike" and .65 or .35,
        radius=mirror and 3.18 or full and 3.92 or e.fx=="Spike" and 2.189 or 1.46}
end
function FX.traces(s,now)
    local pool=s.seeds
    local traces=pool.rimeTraces
    if not traces then return end
    local low=pool.light or Display.reduce
    for k=4,1,-1 do
        local mark=traces[k]
        if mark then
            local t=(now-mark.at)/mark.life
            if t>=1 or t< -1 then traces[k]=nil
            elseif t>.032 and (not low or mark.major) and pool.used+pool.n<pool.cap*.78 then
                selectStyle(mark.style,mark.ordinary)
                local p=mark.origin
                local life=ease(t*5.34)*(1-ease((t-.42)/.58))
                local r=mark.radius*(.62+.38*ease(t*3.86))
                glass(s,"IceFloe","ThawPrint",F(p)*A(0,.91,0),V(1.759*r,.052,1.54*r),1-.211*life,blue)
                if mark.major then
                    local count=low and 3 or 6
                    for j=1,count do
                        local f=F(p)*A(0,.342+2*pi*j/count,0)
                        local start=f*V(r*.308,.038,0)
                        local corner=f*V(.623*r,.044,.051*r)
                        local edge=f*V((.914+.129*sin(j*7))*r,.023,-.058*r)
                        if not low then rod(s,"ThawSeam",start,corner,.048,sky,1-.627*life) end
                        rod(s,"ThawSeam",corner,edge,.039,cyan,1-.777*life)
                        if not low and j%2==1 then
                            glass(s,mode==1 and "Plume" or "Facet","ThawPetal",f*F(.789*r,.047,0)*A(pi*.5,0,0),
                                V(.572*r,.122*r,.117),1-.353*life,sky)
                        end
                    end
                end
            end
        end
    end
end
-- Fixed muzzle direction and actual contact enter the same delayed fracture.
local function cutAndSeed(s,item,p,d,age,heavy)
    local night=mode==2
    local e=item.e
    if e.blocked or e.aegis or e.lethal or item.link then return end
    local w=clamp(age/.30,0,1)
    local size=heavy and 1.22 or .93
    local base=arcFrame(p-d*(1.47-.87*ease(w/.68)),d)
    local hue=night and rgb(92,218,254) or rgb(255,229,151)
    local split=ease((w-.19)/.63)
    local peak=ease((w-.67)/.31)
    local soul=base*F(.34,.18,0)
    local f=1-ease(age/(heavy and .192 or .122))
    local returnLight=ease((age-.217)/.077)
    local rate=(night and 1.24-.821*split or .27+1.063*split)*(1-.915*returnLight)
    if f>.02 then
        local o=base*A(.69,0,night and -.91 or .71)
        dot(s,"Carve",o,V(2.48,.331,.218)*size,deep,1-.93*f)
        dot(s,"Bevel",o*F(.064,.069,.095),V(2.1,.076,.067)*size,hue,1-.98*f)
        if heavy then
            local pos=item.exit or p+d*1.453
            local along=ease((age-.029)/.09)
            rod(s,"ThroughIce",base.Position,pos,.073,cyan,1-along*f)
            glass(s,"Facet","ExitPoint",arcFrame(pos+d*.559*along,d),V(1.29*along,.31,.33),1-.83*along)
        end
    end
    local origin=soul.Position+up*.17
    orb(s,"ColdEmber",origin,.32+.147*peak-.102*returnLight,hue,.09)
    if age<.045 then glint(s,origin,(heavy and .873 or .547)*(1-ease(age/.045)),.042) end
    if night and age<.113 then
        local slip=sin(pi*clamp((age-.014)/.099,0,1))
        for j=-1,1,2 do
            local slide=soul*A(.19,0,-.83)*F(.53*j,.189*slip*j,.02)
            glass(s,"Facet","OffsetShard",slide,V(1.22,.184,.137),1-.84*slip)
        end
    end
    for j=1,3 do
        local q=soul*A(2*pi*j/3+.3,0,0)
        local knee=q*V(.027,.29*rate,.17*rate)+up*.17
        local tip=q*V(.207,.96*rate,-.13*rate)+up*.17
        rod(s,"Fissure",origin,knee,.068,night and deep or blue,.088)
        rod(s,"FissureLight",knee,tip,.049,hue,.46-.43*peak)
        if not s.seeds.light and age>.101 then
            local at=origin:Lerp(tip,clamp(split*1.07-returnLight,0,1))
            dot(s,"ReturningSpark",F(at),V(.102,.116,.129),hue,.095)
        end
    end
    if item.returnHit then
        for sign=-1,1,2 do
            local slide=ease(w/.61)
            local q=base*F(.08,sign*(1-slide),.04)*A(0,0,sign*(night and -.57 or .61))
            dot(s,"EchoAnswer",q,V(2.25,.132,.093),hue,.053+.947*slide)
        end
    end
end
local function chorus(s,item,p,age)
    local night=mode==2
    local count=(item.trio or item.e.frostTrio) and 3 or (item.paired or item.e.together) and 2
    if not count or item.link then return end
    local k=ease(age/.131)
    local release=ease((age-.157)/.135)
    local fade=.059+.941*release
    local o=F(p)*A(-.77,0,(night and -1 or 1)*.49*k)
    local radius=night and (2.22-1.83*k) or (.64+.786*k+1.57*release)
    local color=night and rgb(121,209,255) or rgb(255,219,129)
    local points={}
    for j=1,count do
        local d=item.angles and item.angles[j]
        local ang=d and math.atan2(-d.Z,d.X) or j*2*pi/count
        local angle=ang+(j*2*pi/count+pi*.5-ang)*k
        local q=o*A(0,0,angle)*F(radius,0,0)*A(.21,night and 1.87*k or .27,.28)
        points[j]=q.Position
        if night then
            dot(s,"ClosingMirror",q,V(.281,2.783,1.54),deep,fade,true)
            dot(s,"MirrorLip",q*F(.166,0,.713),V(.097,2.703,.093),color,fade)
        else
            glass(s,"Plume","CrownFeather",q,V(1.649,.84,.49),fade)
            dot(s,"GoldenRachis",q*F(.061,.046,.28),V(1.134,.068,.067),color,fade)
        end
    end
    for j=1,count do
        rod(s,"JoinedCrystal",points[j],points[1+j%count],.064,color,fade)
    end
    glass(s,"Facet",night and "MirrorLock" or "MorningCrown",o*A(0,0,1.57),V(1.71,.855,.57)*k,fade)
end
function FX.burst(s,item,age)
    local u=clamp(age/item.life,0,1)
    local e=item.e
    local k=e.fx
    selectStyle(item.style,k=="Frost")
    if item.stamp and item.style and k=="Spike" then
        Twin.budget(s,item,s.seeds.v.time)
    end
    remember(s,item)
    if k=="MirrorAwake" or k=="MirrorRise" or k=="MirrorSwap" then twinCast(s,e,u,item) return end
    local actor=s.actors[e.seat]
    if e.kind=="bloom" then
        flare(s,actor,u,k=="Spike",item.five)
        for _,rig in ipairs({actor.reflection,actor.echoRig}) do
            selectStyle(rig.frostStyle,k=="Frost")
            flare(s,rig,u,k=="Spike",item.five)
        end
        return
    end
    if e.kind=="gather" then return end
    local p=point(s,e.x,e.y,1.84)
    local low=s.seeds.light
    if k=="PrismWall" then
        -- Keep the event and its audio. Only the fourth shot scatters wall crystals.
        if not e.spike then return end
        local d=incoming(e)
        local cf=arcFrame(p,d)
        for j=1,(e.spike and 6 or 3) do
            local f=cf*A(j*2.4,0,0)*F(-.774*u,(.257+1.33*u),0)*A(0,0,mode==2 and -1.31 or -.68)
            glass(s,mode==2 and "Facet" or "Plume","EndCrystal",f,V(e.spike and 1.39 or .677,.27,.178),u)
        end
        return
    end
    if k=="MirrorFade" then
        if mode then
            local host=s.actors[item.source]
            local other=host.reflection
            local at=host.now
            if other and other.now and (other.now-p).Magnitude<(at-p).Magnitude then at=other.now end
            local d=at+up*2.073-p
            if d.Magnitude>.03 then
                local cf=arcFrame(p+d*ease(u)+up*1.087*sin(pi*u),d)
                glass(s,"TwinQuill","Farewell",cf*A(u*2,0,.31),V(1.43,.59,.18),1-.91*sin(pi*u))
            end
            if mode==2 then
                dot(s,"FallingMirror",F(p-up*1.61*u)*A(-1.51*u,0,0),V(2.01,2.96,.069),deep,.29+.71*u,true)
            else
                for j=1,5 do
                    local f=F(p)*A(0,2*pi*j/5,0)*F(1.31*u,1.03-2.51*u,0)
                    glass(s,"Plume","FadingFeather",f*A(0,.65*u,j*.51),V(.97,.518,.213),u)
                end
            end
            return
        end
        current(s,p,pi*u,1.7*(1-u),.371-u,.78,.144,u)
        pieces(s,p,u,1.756,low and 5 or 9)
        return
    end
    local height=actor and heights[actor.kind] or 2.462
    if k=="Frost" or k=="Spike" then
        local heavy=k=="Spike"
        local a=clamp((age-(item.lance and .079 or 0))/(item.lance and .136 or heavy and .178 or .153),0,1)
        local d=incoming(e)
        if mode and e.kind=="hit" then
            if heavy then
                local here=(actor and actor.now and actor.now+up*height) or point(s,e.x,e.y,height)
                cutAndSeed(s,item,here,d,age,true)
                if not (e.blocked or e.aegis or e.lethal) then chorus(s,item,here,age) end
                if not item.link then featherBloom(s,item,point(s,e.x,e.y,height),d,Twin.art(item,age),true) end
            else
                featherBloom(s,item,point(s,e.x,e.y,height),d,age,false)
            end
        end
        if item.lance or a<1 then
            p=point(s,e.x,e.y,height)
            local centre=item.entry or p-d*(e.kind=="hit" and 1.251 or .158)
            local force=(heavy and 1.239 or .956)*(item.link and (mode and .51 or .68) or 1)
            if mode and (not item.link or e.together) then
                if heavy and age<.098 and not item.link then
                    local f=ease(age/.098)
                    for j=1,4 do
                        local lock=ease((age-(j-1)*.009)/.069)
                        local q=arcFrame(centre,d)*A(j*pi*.5+f*.626,0,0)*F(-.417+.493*lock,1.244-.978*lock,0)
                        glass(s,"Facet","RimeLock",q*A(0,0,-.718+.386*lock),V(1.671,.358,.34),.116+.728*lock)
                    end
                end
                winterStrike(s,centre,d,heavy and Twin.art(item,age) or age,force,heavy)
            end
            if item.lance and age<.271 then lanceBreak(s,item,d,mode and Twin.art(item,age) or age,force) end
            if a<1 and age<(item.artLimit or 1) and (not item.lance or age>=.092) and not (mode and item.link and a>.51) then
                impact(s,centre,d,a,force,heavy,item.link,item.five,item.lance)
            end
            -- Time windows intentionally skip stale sounds on a slow frame.
            local now=item.at+age
            if item.pressAt and now>=item.pressAt and age<.091 then
                Audio.play(s,"freeze",now,.196,.739,"icePress"..e.seat)
                item.pressAt=nil
            end
            if item.snap and now>=item.snap and age<.149 then
                local bass=mode==2 and .807 or mode==1 and 1.196 or .984
                Audio.play(s,"crack",now,item.lance and .563 or heavy and .316 or mode and .144 or .187,heavy and bass or (mode==2 and 1.077 or mode==1 and 1.476 or 1.364),"iceSnap"..e.seat)
                item.snap=nil
            end
            if item.echoAt and now>=item.echoAt and age<.207 then
                Audio.play(s,mode==2 and "drillZip" or "freeze",now,mode==2 and .34 or .201,mode==2 and 1.386 or 1.743,"iceExit"..e.seat)
                item.echoAt=nil
            end
            if item.chipsAt and now>=item.chipsAt and age<.266 then
                Audio.play(s,mode==1 and "aceDiamond" or "crack",now,.167,mode==2 and 1.132 or 1.729,"iceSleet"..e.seat)
                item.chipsAt=nil
            end
        end
        if mode and e.kind=="hit" and not item.link and not (e.lethal or e.blocked or e.aegis or s.seeds.v.result) and actor then
            local level=s.seeds.v.balls[e.seat].frost or 0
            if item.drawBreath and age>=.139 then
                item.drawBreath=nil
                if age<.238 and (not low or heavy or level>=5) then
                    local dark=mode==2
                    local force=level==5 and .312 or heavy and .211 or .142
                    Audio.play(s,dark and "aceCut" or "brushDouble",item.at+age,force,
                        dark and .817 or 1.543,"iceInhale"..e.seat)
                end
            end
            local function coat(r)
                if r and r.now then
                    freezeIn(s,r.now+up*(height-.068),age,heavy,item.paired or e.together,3-e.seat,item.trio or e.frostTrio,level)
                end
            end
            coat(actor)
            coat(actor.reflection)
            coat(actor.echoRig)
        end
        if e.kind=="hit" and not (item.link or e.lethal or e.blocked or e.aegis or s.seeds.v.result) and actor and actor.now then
            if item.lance then
                if age<.119 then return end
                u=clamp((age-.119)/(C.frost.delay-.119),0,1)
            end
            incubate(s,actor.now,u,heavy,d,height,e)
            if actor.reflection then incubate(s,actor.reflection.now,u,heavy,d,height,e) end
            if actor.echoRig then incubate(s,actor.echoRig.now,u,heavy,d,height,e) end
        end
        return
    end
    if k=="Chill" or k=="ColdMark" then
        if item.fracture and item.at+age>=item.fracture then
            local level=e.frost or 0
            if not item.crownSound and age<.154 and (not mode or level>=3 and level<6) then
                local gain=e.full and .301 or .129+.032*level
                if item.five then gain=gain*(e.frostCopy and (not mode or s.seat==3-e.seat) and .76 or 1.19) end
                local material=mode==1 and "aceDiamond" or "crack"
                local pitch=mode==2 and 1.24-.055*level or 1.648-.064*level
                Audio.play(s,material,item.at+age,gain,e.full and 1.48 or pitch,"iceShiver"..e.seat)
            end
            item.fracture=nil
        end
        if item.crownSound and not item.link and age>=.071 then
            item.crownSound=nil
            if age<.171 then
                local dark=mode==2
                Audio.play(s,dark and "hit" or "freeze",item.at+age,dark and .424 or .302,
                    dark and .69 or 1.478,"iceAftershock"..e.seat)
            end
        end
        if item.crownTail and age>=.205 and not item.link then
            item.crownTail=nil
            if age<.301 and not low then
                Audio.play(s,mode==2 and "aceCut" or "aceDiamond",item.at+age,mode==2 and .294 or .214,
                    mode==2 and .912 or 1.647,"iceRelease"..e.seat)
            end
        end
        -- A four-hundredth pause in expansion only. Damage and controls
        -- are unchanged, and the leading frame still coincides with sound.
        if mode and e.full and not item.link and not Display.reduce then
            u=age<.059 and age*.31 or .019+clamp((age-.059)/.521,0,1)*.981
        end
        if mode and k=="ColdMark" then return end
        if mode and not item.link then
            local at=point(s,e.x,e.y,height-.22)
            local size=.76+.167*(e.frost or 0)
            winterBurst(s,point(s,e.x,e.y,0),at,age,u,size,e,low)
            if item.trio or e.frostTrio then
                iceConfluence(s,at,size,u,3-e.seat)
            elseif (item.paired or e.together) and not low then
                local first=mode
                for sign=-1,1,2 do
                    if sign==1 and s.seat==3-e.seat then selectStyle(3-first) end
                    local turn=F(at)*A(-.57,0,u*3.304+(sign+1)*pi*.5)
                    local r=size*(.281+1.729*ease(u/.39))
                    local start=turn*V(-r,0,0)
                    local tip=turn*V(r,0,0)
                    stream(s,"MirrorResonance",start,turn*V(-r,r*1.47,0),turn*V(r,r*1.47,0),tip,.249,.13+.86*u*u,true)
                    glass(s,"Facet","PairedIce",turn*F(r,0,0)*A(0,0,pi/2),V(.716,.296,.27),.073+.9*u*u)
                end
                selectStyle(first)
            end
        end
        if mode and item.link then
            if age<.11 then
                local p=point(s,e.x,e.y,height)
                local a=p-incoming(e)*1.36
                shard(s,"ChillEcho",a,a+up*(.397+.451*age/.11),.17,.165+.818*age/.11,cyan)
            end
        else
            rupture(s,point(s,e.x,e.y,0),e.frost or 0,u,e.full,item.link,height,item.five)
        end
        return
    end
    local r=1.912
    glint(s,p,.754*(1-u),u)
    pieces(s,p,u,r,low and 4 or 8)
    current(s,p,.37+u*2,r*sqrt(u),.022,.417,.214,.14+.85*u)
end
return FX
end
