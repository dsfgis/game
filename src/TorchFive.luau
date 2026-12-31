-- Tier-five fire is owned by the casting seat. Everything here is sampled
-- from an existing pose or event age and uses GardenFX's bounded part pool.
local Display=require(game:GetService("ReplicatedStorage"):WaitForChild("DisplaySettings"))
local F,A,V,rgb=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromRGB
local sin,cos,pi,min,max=math.sin,math.cos,math.pi,math.min,math.max
local Flight=require(game:GetService("ReplicatedStorage"):WaitForChild("CitronFlight"))
local Five={skin=require(game:GetService("ReplicatedStorage"):WaitForChild("FlameSpine"))}
local function ease(v)
    v=math.clamp(v,0,1)
    return v*v*(3-2*v)
end
local deep,body,edge,hot=rgb(45,57,184),rgb(22,111,251),rgb(34,191,255),rgb(163,241,255)
local basic={SolarCrest=edge,GoldTongue=edge,SunDrake=body,DrakeHorn=hot,DrakeJaw=edge,DrakeScale=body,
    DrakeClawL=edge,DrakeClawR=edge,ScorchBed=rgb(34,41,68),ScorchCoal=body,DrakeSmoke=rgb(98,122,159),
    BreathStream=body,FlameHeart=hot,FlameCurl=body,CinderLeaf=deep,FireCrown=body,WarmAsh=rgb(140,175,207),
    FireMote=edge,SolarWingR=deep,SolarWingL=deep,Ribbon=edge,Crescent=edge}
-- Reuse the game's cubic stroke renderer. Curves are sampled from the live
-- rig, not stored in screen space, so they follow banking and camera changes.
local Stroke=require(game:GetService("ReplicatedStorage"):WaitForChild("AceLight"))
local steps=6
local function curve(pool)
    if pool.preview or pool.light or Display.reduce or Display.peak<=0 or pool.curveCount>=7 then return end
    local i=pool.curveCount+1
    pool.curves=pool.curves or {}
    local q=pool.curves[i]
    if not q then
        q=Stroke.arc(pool.root,"AzureCurrent",steps,rgb(25,82,242),rgb(25,207,255),true)
        Stroke.filament(q,rgb(163,242,255))
        pool.curves[i]=q
    end
    pool.curveCount=i
    return q
end

local function flow(q,width,gain,t)
    -- The stroke renderer uses 40 opacity levels. Retire the whole curve
    -- when its fine line would quantize to zero on isolated segments.
    local opacity=gain*min(1,Display.peak)
    Stroke.trace(q,width,opacity>=.027 and opacity or 0,t,true)
end

-- Each half of the fan carries a travelling seam from the mouth toward
-- the leading edge. The last two knots turn over the crest with the jet.
function Five.spray(pool,tip,len,h,span,fade)
    if len<.4 or fade>.91 then return end
    for side=-1,1,2 do
        local q=curve(pool)
        if not q then return end
        local t=pool.clock*9.1+side*1.75
        for j=0,steps do
            local u=j/steps
            local roll=t-6.1*u
            local z=side*span*u*(.55+.118*sin(roll))
            local y=h*(.1+.55*u+.163*u*cos(roll)+.12*sin(pi*u))
            q.path[j]=tip*V(-len*(1-.97*u),y,z)
        end
        flow(q,.086+.068*h,.83*(1-fade)*ease(len*.62),t*1.58)
    end
end

local function featherTrail(pool,wing,sign,sx,sy,sz,phase,fade)
    local q=curve(pool)
    if not q then return end
    for j=0,steps do
        local u=1-j/steps
        local wave=sin(phase-u*5)
        q.path[j]=wing*V(sx*(-1.35-3.16*u),sy*(.914+.405*u+.32*wave*u),
            sign*sz*(2.93+.764*u+.29*sin(phase-.37-6*u)*u))
    end
    flow(q,.079*sz,.86*(1-fade),-phase)
end

-- The two long lines bridge the individual moving body sections. Drawing
-- from tail to head also gives priority to the hotter end of each stroke.
function Five.beginSpine(pool)
    local a=curve(pool)
    if not a then return end
    local b=curve(pool)
    a.filled=0
    return a,b
end
function Five.link(a,b,cf,j,links,r,t)
    -- Pick equally spaced links, including the two end sockets.
    local i=math.floor(.5+steps*j/links)
    if math.floor(.5+links*i/steps)~=j then return end
    a.filled=a.filled+1
    local angle=.696*j-4.17*t+.284*sin(.37*j-2.34*t)
    local spread=(j==0 and 1.161 or j==links and .807 or 1.109)*r
    local y=spread*.787*cos(angle)
    local z=spread*sin(angle)
    a.path[steps-i]=cf*V(.093,.293*spread+y,z)
    if b then
        b.path[steps-i]=cf*V(-.173,.293*spread-y,-z)
    end
end
function Five.finishSpine(a,b,t,opacity,boost,level)
    if a.filled~=steps+1 then opacity=0 end
    local heat=level>=1 and 1 or .46
    flow(a,.112+.059*boost,opacity*heat,-(9.3+3.8*boost)*t)
    if b then
        local sheen=level>=3 and .93 or .239
        flow(b,.071+.051*boost,opacity*sheen,-(7.8+2.9*boost)*t+1.64)
    end
end

function Five.comet(pool,axis,t,weight)
    local q=curve(pool)
    if not q then return end
    for j=0,steps do
        local u=1-j/steps
        local a=t*5.16+5.78*u
        local r=.97*(1-.92*u)
        q.path[j]=axis*V(.37-5.69*u,r*cos(a),r*sin(a))
    end
    flow(q,.127,.87*weight,-9*t)
end

function Five.finishCurves(pool)
    for i=pool.curveCount+1,#pool.curves do Stroke.trace(pool.curves[i],0,0,0,true) end
end

-- A soft, occluded halo outside selected silhouettes. Never cover the
-- whole court, spawn light sources or keep updating a hidden billboard.
function Five.glow(pool,pos,w,h,weight)
    if pool.light or Display.peak<=0 or weight<.01 or pool.haloCount>=9 then return end
    local k=pool.haloCount+1
    pool.halos=pool.halos or {}
    local q=pool.halos[k]
    if not q then
        local p=Instance.new("Part")
        p.Name,p.Size,p.Transparency="AzureAura",V(.03,.03,.03),1
        p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
        p.Parent=pool.root
        q={part=p,image=Flight.sprite(p,"Mist","EmberLight",1,rgb(37,147,255))}
        pool.halos[k]=q
    end
    pool.haloCount=k
    q.part.CFrame=F(pos)
    Flight.glow(q.image,w,h,0,weight*min(1,Display.peak))
end
function Five.finishGlow(pool)
    for j=pool.haloCount+1,#pool.halos do Flight.glow(pool.halos[j].image,1,1,0,0) end
end

-- No editable meshes on this device, or a template is still being baked.
function Five.fallback(dot)
    return function(s,name,cf,size,_,fade)
        local color=basic[name] or body
        if name=="DrakeScale" or name=="SunDrake" or name=="DrakeJaw" or name=="DrakeHorn"
            or name=="DrakeClawR" or name=="DrakeClawL" or name=="SolarWingR" or name=="SolarWingL"
            or name=="FlameHeart" or name=="FlameCurl"
            or name=="BreathStream" or name=="GoldTongue" or name=="Ribbon" or name=="FireCrown" then
            -- Animated, tapered blades keep a pointed profile even before
            -- the authored mesh arrives. The wider end faces the mouth.
            local reverse=name=="SunDrake" or name=="DrakeScale"
            local axis=cf*A(0,reverse and -pi/2 or pi/2,0)
            dot(s,"Azure"..name,axis,V(size.Z,size.Y,size.X),color,fade,"wedge")
            return
        end
        dot(s,"Azure"..name,cf,size,color,fade)
    end
end

-- Continuous, low fire at the corners of the mouth. The inner tongue tracks
-- the animated jaw, even through recoil, wind-up and the victory pose.
function Five.pilot(emit,u,t,heat,light)
    local head,lips=u.torchHead,u.torchLips
    if not head or not lips or u.exitParts then return end
    local speed=Display.reduce and 3 or 9
    local f=.5+.5*sin(speed*t)
    local size=(u.torchOpen or .42)+.0016*heat
    local mouth=head*F(head:PointToObjectSpace(lips))
    emit("GoldTongue",mouth*A(0,pi,-.24),(.23+.12*f)*size,.37*size,.57*size,.096)
    if light then return end
    for side=-1,1,2 do
        local v=(speed*t*.218+side*.248)%1
        local a=.38+.55*heat/100
        local shell=u.torchFins*F(-1.39,.007,side*1.049)*A(.38*side,side*.28,-.61-.13*f)
        emit("Ribbon",shell,a*(.93+.23*f),.76,.73,.21)
        if not Display.reduce and heat>0 then
            local spark=shell*F(-v*.78,.33*v,side*.21)*A(.24,0,-.6)
            emit("FireMote",spark,.109*(1-.65*v),.044,.047,1-.84*sin(pi*v))
        end
    end
end

-- The rolling edge remains at the exact hit plane. Strands use the same
-- muzzle interpolation as the main stream and narrow as it detaches.
function Five.breath(emit,tip,len,span,h,t,fade,sparse,reduce)
    if len<.34 or fade>.94 then return end
    for sign=-1,1,2 do
        local wave=sin(t*.49+sign)
        if not sparse and len>1 then
            local throat=tip*F(-.41*len,.115*h,.13*sign*span)
            emit("Ribbon",throat*A(sign*.56,-sign*math.atan2(.12*span,len),.01),len*.69,.73*h,.33*span,.17+.83*fade)
        end
        local m=tip*F(-len*.035,.37*h,sign*.54*span)*A(sign*.37,0,0)
        emit("Ribbon",m*A(0,-sign*math.atan2(span*.51,len),-.02),len*.92,.94*h,.65*span,.095+.905*fade)
        if not sparse and not reduce then
            local k=.54+.41*wave
            local slash=tip*F(-(.47-.41*k)*len,(.49+.12*k)*h,sign*(.47+.23*k)*span)
            emit("Ribbon",slash*A(.33*sign,-sign*math.atan2(.28*span,len),-.11),
                (.27+.19*k)*len,.68*h,.35*span,1-(1-fade)*(.27+.59*k))
        end
    end
end

-- Hinge at the throat. The antlers grow backwards as the serpent feeds.
-- Each whisker has a separate pivot, so none of these gestures move the nose.
function Five.crown(emit,head,x,y,z,t,flare,fold,roar,fade,light,reduce)
    local slowed=reduce and .19 or 1
    local beat=sin(t*9.52)*slowed
    local jaw=head*F(-.073*x,-.31*y,0)*A(0,0,-.012-.197*roar-.028*beat)*F(.073*x,.31*y,0)
    emit("DrakeJaw",jaw,x,y,z,fade)
    local length=.669+.331*flare
    local horn=head*F(-.11*x,.76*y,0)*A(0,0,.064*fold+.026*beat)*F(.11*x*length,-.76*y*length,0)
    emit("DrakeAntlers",horn,x*length,y*length,z*(.79+.21*flare),fade)
    for side=-1,1,2 do
        local wave=sin(t*6.43+side*1.22)*slowed
        local curl=cos(t*4.17+.38*side)*slowed
        local base=head*F(1.349*x,.048*y,.402*z*side)
        if not light then
            local axis=base*A(.136*side*curl,side*(.056*wave-.093*fold),.092*curl+.054*fold)
            emit(side==1 and "DrakeWhiskerR" or "DrakeWhiskerL",axis,
                x*(.81+.156*flare),y*(1+.217*wave),z*(.811+.182*flare),.069+.931*fade)
        end
        local mane=head*F(-.582*x,.328*y,.783*side*z)*A(.316*side,side*(.169-.1*fold+.071*wave),-.097-.151*curl)
        emit("Ribbon",mane,x*(1.89+.588*flare+.206*wave),y*(.82+.226*curl),.91*z,.18+.82*fade)
    end
end

-- Two thin flames at the jaw hinge and a separate crest. The cheek fire
-- stretches backwards on acceleration, leaving the forked horns in silhouette.
function Five.mane(pool,head,x,y,z,t,grow,fold,surge,fade)
    local emit=pool.azure
    local drive=.52*fold+.38*surge
    local flick=sin(8.43*t)
    local hinge=head*F(.13*x,.62*y,0)*A(.14*flick,0,-.16+.17*drive)
    emit("DrakeWick",hinge,x*(1.42+.67*drive),y*(.86+.21*flick)*(1-.36*fold),.81*z,.11+.89*fade)
    for sign=-1,1,2 do
        local phase=t*7.93+1.76*sign
        local k=.5+.5*sin(phase)
        local cheek=head*F(.28*x,-.159*y,.59*z*sign)*A(sign*.38,sign*(.29-.17*fold+.047*k),.04+.08*flick)
        emit("FlameHeart",cheek,x*(1.74+.42*grow+.43*drive),.235*y,.194*z,.18+.82*fade)
        if not pool.light and not Display.reduce then
            local curl=cheek*F(-1.06*x,.147*y,.18*z*sign)*A(.41*sign,sign*.091,-.17-.12*k)
            emit("FlameCurl",curl,x*(1.23+.51*drive),y*(.36+.47*k),.43*z,.17+.83*fade)
            local f=(t*2.43+sign*.24)%1
            local tip=curl*F(-x*(.56+2.2*f),y*(.72+f*f),z*sign*(.33+.16*k))*A(0,.12*sign,-.28)
            emit("FireMote",tip,x*(.23+.11*f),y*.056,z*.042,1-.86*sin(pi*f)*(1-fade))
        end
    end
end

-- Bending, tapered filaments outlive the broader central plume. They share
-- the pooled curves, so they release on the frame the tip enters the crater.
function Five.tail(pool,tip,t,w,fade,fold,level)
    for sign=-1,1,2 do
        local q=curve(pool)
        if not q then return end
        local phase=5.13*t+1.82*sign
        local reach=(4.36+.24*level+.32*sin(phase))*(1-.28*fold)
        for j=0,steps do
            local u=1-j/steps
            local lift=sin(phase-6.63*u)
            local drift=sin(phase*.78-5.84*u)
            q.path[j]=tip*V(.53-reach*u,w*(.15+u*(.93+lift*.89)),sign*w*(.14+u*(.91+drift*.68)))
        end
        flow(q,.14*w,(1-fade)*(.49+.078*level),-phase*1.6)
    end
end

-- The winged projectile and the victory shot share the same rig. The
-- shoulder follows the neck, and every joint follows a tangent of the
-- centerline instead of accumulating yaw from the previous section.
function Five.drake(m,t,size,open,drive,roar,fade,sparse,reduce,emit,growth,impact,pool,passed)
    if fade>=1 then return end
    local bend=reduce and .28 or 1
    local beat=sin(t*14.86)*bend
    local air=(1-drive)*bend
    local lift=cos(t*14.86-.62)*air
    local squeeze=1-.09*drive
    local function at(x,y,z) return m*F(size*x,size*y,size*z) end
    -- A narrow band of translucency travels down the spine as each part
    -- passes the target. Only the separate victory shot burns away.
    local function burnt(u)
        if passed then
            local dt=passed-.306*u
            return .53*ease((dt+.024)/.072)*(1-ease((dt-.061)/.092))
        end
        if not impact then return 0 end
        return ease((impact+.009-.079*u)/.079)
    end
    local function put(name,frame,x,y,z,dissolve,u)
        local alpha=fade+(1-fade)*max(dissolve or 0,burnt(u or 0))
        if alpha<.998 then emit(name,frame,x*size,y*size,z*size,alpha) end
    end
    local phase=t*7.34
    local headY=.033*lift+.061*air*sin(phase)
    -- Move the hinge with the smaller crown so the nose reaches the same
    -- location with the jaws either open or shut.
    local head=at(.097,headY,0)*A(0,.035*air*sin(phase),.054*lift-.043*drive)
    local sy,sz=.733*squeeze,.587*squeeze
    put("SunDrake",head,.996,sy,sz)
    -- Tie the throat into the leading two joints while the folded wings
    -- clear the target. Keep it inside the existing neck silhouette.
    put("FlameHeart",head*F(-.173*size,-.141*size,0)*A(0,0,.063),
        2.04,.834,.732,max(.118,1-ease((growth-.055)/.34)),.079)
    if burnt(0)<1 then
        Five.crown(emit,head,.996*size,sy*size,sz*size,t,.843,drive,roar,fade+(1-fade)*burnt(0),sparse,reduce)
    end
    put("GoldTongue",head*F(1.243*size,(-.124-.113*roar)*size,0)*A(0,pi,.18),
        .134+.122*roar,.062+.061*roar,.122+.053*roar,.183)
    local function knot(u)
        local n=ease(u/.34)
        local tail=ease((u-.34)/.66)
        local x=-.498-(6.23+.54*drive)*u
        local neck=sin(pi*min(1,u/.34))
        local arc=drive*bend*sin(4.91*u)*n
        local y=headY*(1-n)-(.261-.116*drive)*neck+.131*lift*n*(1-tail)
            +n*(.305+.433*tail)*sin(phase-7.59*u)*air-.181*tail*(1-open)+.534*arc
        local z=n*(.412+.511*tail)*sin(phase*.91-6.92*u)*air+.459*arc
        return x,y,z
    end
    local count=sparse and 9 or 14
    local function joint(u,step)
        local x,y,z=knot(u)
        local bx,by,bz=knot(u+step)
        local dx,dy,dz=x-bx,by-y,bz-z
        local flat=math.sqrt(dx*dx+dz*dz)
        local tangent=A(0,math.atan2(dz,dx),0)*A(0,0,-math.atan2(dy,flat))
        return at(x,y,z)*tangent,math.sqrt(flat*flat+dy*dy)
    end
    local shoulder=joint(.236,.052)
    local flap=.119+(.546-.343*drive)*beat+.39*(1-open)
    local sweep=1.05*(1-open)+.117+.623*drive
    local wingFade=1-ease((growth-.193)/.308)
    for side=-1,1,2 do
        local wing=shoulder*F(.041*size,.121*size,.217*side*size)*A(-side*flap,-side*sweep,.074*beat)
        local span=(.43+.575*open)*(1-.312*drive)
        local arm=shoulder*F((.281+.164*drive)*size,-.117*size,(.244-.064*drive)*side*size)
            *A(.183*side,-.118*side,-.293+.58*drive+.091*beat)
        put(side==1 and "DrakeClawR" or "DrakeClawL",arm,.886,.928,.782,max(.05,wingFade),.236)
        put(side==1 and "SolarWingR" or "SolarWingL",wing,.978,.78,span,
            max(.089+.23*drive,wingFade),.236)
        local sail=wing*A(.044*side*lift,0,.046*beat)
        put(side==1 and "DrakeVeilR" or "DrakeVeilL",sail,.978,.78,span,
            max(.457+.216*drive+.062*beat,wingFade),.264)
    end
    local function girth(u)
        local rib=ease((u-.04)/.206)
        local abdomen=ease((u-.242)/.333)
        local taper=ease((u-.435)/.565)
        local radius=(.614+.371*rib-.252*abdomen-.505*taper)*squeeze
        return radius,1+.054*lift*rib*(1-abdomen)
    end
    for j=0,count-1 do
        local u=j/count
        local reveal=ease((growth*1.21-u)/.265)
        if reveal<=0 then return end
        local jointFrame,d=joint(u,1/count)
        local radius,heave=girth(u)
        put("DrakeScale",jointFrame,d/.484,radius*heave,radius,1-reveal,u)
        if not sparse and (j==3 or j==8) then
            for sign=-1,1,2 do
                local jet=jointFrame*F(0,.274*size*radius,sign*.469*size*radius)
                    *A(.54*sign,sign*(.069+.059*sin(phase-7*u)),.048*beat)
                put("Ribbon",jet,2.34+.28*sign*beat,.727*radius,.594*radius,1-.74*reveal,u)
            end
        end
        if j%3==1 then
            local curl=sin(phase-6.11*u)
            local flick=jointFrame*F(0,.314*radius*size,0)*A(.37*sin(j)+.234*curl,.071*cos(phase-j),.057+.127*curl)
            put("DrakeWick",flick,1.86+.327*curl,(.89+.28*curl)*radius,1.176*radius,1-.886*reveal,u)
            if pool and not sparse and j==4 then
                Five.glow(pool,flick.Position,4.32*size,2.18*size,.124*reveal*(1-fade)*(1-burnt(u)))
            end
        end
    end
    -- Continuous filaments follow the same muscle cross sections as the
    -- solid skin. Reuse the wing trail pool and keep the tip off the face.
    if pool and not sparse and not reduce and growth>.78 and fade<.96 and (not impact or impact<.066) then
        for sign=-1,1,2 do
            local q=curve(pool)
            if not q then break end
            for j=0,steps do
                local u=.038+.923*(1-j/steps)
                local x,y,z=knot(u)
                local r=girth(u)
                local phi=.78+.57*sin(phase*.811-u*5.58+sign*.739)
                q.path[j]=m*V(x*size,(y+.599*r*cos(phi))*size,(z+sign*.637*r*sin(phi))*size)
            end
            local alpha=(1-fade)*(1-burnt(0))*ease((growth-.78)/.22)
            flow(q,.092*size,.89*alpha,-phase*1.32+sign*.54)
        end
    end
    local spine=joint(1,.026)
    local show=ease((growth-.827)/.173)
    local whip=spine*A(0,.154*sin(phase)*air,-.143)
    put("FlameHeart",whip,2.37+.14*beat,.496,.423,1-show,1)
    for side=-1,1,2 do
        local fork=spine*F(.299*size,0,.111*side*size)*A(.18*side,.23*side,.13*side+.09*beat)
        put("Ribbon",fork,2.43+.26*side+.151*beat,.481,.38,1-.84*show,1)
    end
    if not sparse and not reduce then
        for j=1,3 do
            local v=(t*2.83+j*.31)%1
            local p=whip*F(-size*(1.47+1.71*v),size*(.04+.51*v),.39*size*sin(j*4.18))
            put("FireMote",p,.117,.064,.05,1-show*sin(pi*v),1)
        end
    end
end

-- A brief echo of the forked crown carries the last momentum beyond
-- the target. End it before the outer pressure wave reaches its peak.
function Five.depart(emit,cf,age,light)
    if Display.reduce or age<.075 or age>=.354 then return end
    local u=(age-.075)/.279
    local k=1-(1-u)^2
    local p=cf*F(.81+3.63*k,.341+.99*(1-k)+.35*u*u,0)*A(0,0,-.21+.43*u)
    local fade=1-.52*sin(u*pi)^.65
    for sign=-1,1,2 do
        local ray=p*F(0,.027,sign*.145)*A(.15*sign,sign*(.291+.097*k),-.158)
        emit("Ribbon",ray,1.55+2.36*k,1-u*.45,.72,fade)
    end
    if not light then
        emit("SunDrake",p,.591-.25*u,.362-.161*u,.331-.121*u,.71+.29*fade)
    end
end

-- After contact the damaging flight still continues to the wall. Leave
-- the struck plant visible between the two narrow wakes.
function Five.pierce(emit,m,age,reduce)
    local burst=sin(pi*math.clamp(age/.143,0,1))
    local split=(reduce and .47 or 1)*(.44+1.21*burst)
    local scale=.58+.42*ease(age/.062)
    local strength=1-ease((age-.063)/.143)
    for side=-1,1,2 do
        local wake=m*F(1.08,.13*side,side*split)*A(side*.14,-side*.15*burst,-.03)
        emit("Ribbon",wake,(3.89+.63*side)*scale,.85,.662,1-strength*(.883-.09*side))
    end
    emit("FlameHeart",m*F(1.388,0,0),2.02*scale,.62,.53,1-strength*(.83-.41*burst))
end

-- Sockets are sampled from the dragon as it flaps, rolls and dives.
function Five.wings(emit,wing,sign,sx,sy,sz,fade,t,pool)
    local speed=Display.reduce and 4 or 13
    local phase=t*speed+sign*.55
    if fade<.92 then featherTrail(pool,wing,sign,sx,sy,sz,phase,fade) end
    local m=wing*F(-1.65*sx,1.137*sy,sign*3.54*sz)
    emit("Ribbon",m*A(.21*sign,.152*sign,-.131+.097*cos(phase)),
        sx*(1.95+.32*sin(phase)),.72*sy,.673*sz,.32+.68*fade)
end

-- Cross the foreground on the first contact, then peel away in the
-- attack direction. A graze never gets the second high-pressure arc.
function Five.impact(emit,cf,age,life,scale,direct,light)
    if age<0 or age>=life then return end
    local u=age/life
    local small=Display.reduce or light
    local speed=Display.reduce and .44 or 1
    for sign=-1,1,2 do
        local k=math.clamp((u-(sign==1 and .07 or 0))*1.19,0,1)
        local rush=1-(1-k)^3
        local r=(.42+.73*rush)*scale*speed
        local q=cf*F(-.78+.62*rush,.04+.54*k*speed,0)*A(sign*.24,sign*(2.63-1.91*rush),sign*.09)
        emit("Crescent",q,r,1.49*scale*(1-.87*k),r,1-.89*(1-k*k))
        if not small and direct and k>.12 then
            local f=(k-.12)/.88
            local trail=q*A(0,.35*sign,-.11)
            emit("Crescent",trail,r*.84,scale*.63,r*.84,1-.64*sin(pi*f))
        end
    end
    if small or u>.74 then return end
    for j=1,(direct and 7 or 4) do
        local v=math.clamp((u-.042*(j%3))/.61,0,1)
        local pulse=sin(pi*v)
        if pulse>.01 then
            local a=j*2.4
            local streak=cf*F(-.59,.08,0)*A(0,a,.27+.41*(j%3)-v*.93)*F(scale*(.26+1.49*(1-(1-v)^3)),0,0)
            emit("Ribbon",streak,scale*(.12+.62*pulse),.45*scale,.33*scale,1-.86*pulse)
        end
    end
end

-- The center of a wall hit opens in the normal of the wall. A short bright
-- flame is followed by two outward curling sheets with smaller hot tips.
function Five.wall(emit,center,t,radius,light,move)
    local u=t/.276
    local v=1-(1-u)^3
    local power=(.61+1.23*ease(t/.081))*move
    local flash=1-ease((t-.037)/.129)
    local fade=ease((t-.074)/.202)
    local r=radius*(.14+.58*v)*move
    emit("FlameHeart",center*F(.21+.89*power,.093,0),1.34*power,1.28*power,1.15*power,.14+.86*fade)
    emit("Crescent",center*A(0,0,.28),r,2.79*(1-u)+.44,r,.14+.86*fade)
    for sign=-1,1,2 do
        local m=center*F(.17+.26*v,.145+.65*v,sign*.32*r)*A(.188*sign,.57*sign,-1.23)
        emit("Ribbon",m,(1.97+.46*sign)*power,2.63*move,1.82*power,fade)
        emit("FlameCurl",m*F(0,.06,.011),power*(1.1+.16*sign),1.34,1.06*power,.06+.94*fade)
        if not light then
            local wave=center*F(0,.47,sign*.25)*A(0,.92*sign,.39-.53*u)
            emit("Crescent",wave,r*.83,1.57+1.18*flash,r*.84,.18+.82*fade)
            local flare=center*F(.82*power,.11,.42*r*sign)*A(sign*.44,-sign*.54,.69)
            emit("FlameHeart",flare,1.32*power,1.43,1.11,1-.88*flash)
        end
    end
end

function Five.pearl(emit,pos,size,t,side,falling,fade,light,pool)
    local speed=Display.reduce and 1.6 or 6.7
    local ball=F(pos)
    if falling then
        -- Tangent to the diagonal descent, with a pair of rolling forks.
        local axis=ball*A(0,math.atan2(-3.6,-side*5.9),-math.atan2(12.3,math.sqrt(5.9^2+3.6^2)))
        Five.comet(pool,axis,t,1-fade)
        emit("FlameHeart",axis*F(-.19,0,0),3.86,.93,1.17,.14)
        emit("BreathStream",axis*F(-.13,0,0)*A(.47*t,0,0),4.57,.83,.87,.46)
        for n=-1,1,2 do
            local jet=axis*A(speed*t*.77,0,0)*F(-.06,.22,n*.36)*A(.36*n,.096*n,.018*n)
            emit("Ribbon",jet,4.63+.52*sin(t*speed+n),1.64,1.47,.09)
            if not light and not Display.reduce then
                local u=(t*2.62+n*.21)%1
                local ember=jet*F(-.91-3.07*u,.45*sin(t*speed+n),n*(.36+.53*u))
                emit("FlameCurl",ember*A(0,.18*n,0),.94-.33*u,.45,.38,1-.87*sin(pi*u))
            end
        end
    end
    if not light then
        for n=0,1 do
            local orbit=ball*A(.63+.175*sin(t*speed*.63),t*speed+pi*n,.24+n*.6)
            local r=size*(1.12+.11*sin(t*speed+n))
            emit("Crescent",orbit,r,.91*size,r,.11+.89*fade)
        end
    end
end

function Five.spine(emit,cf,j,size,spacing,t,fade,level)
    local sign=j%4==0 and 1 or -1
    local k=.5+.5*cos(5.63*t-j*.84)
    local wind=cf*F(.19,.42*size,sign*size*(.81+.14*k))*A(sign*.52,sign*.16,-.02-.15*k)
    emit("Ribbon",wind,spacing*(1.11+.28*k+.051*level),.69*size,.78*size,.23+.77*fade)
end

-- An aftershock opens from the embedded tail, never before the head hit.
-- The broken outline leaves the center and the health bar unobstructed.
function Five.aftershock(emit,ring,r,age,sign,light,slim)
    if age<0 or age>.58 or Display.reduce then return end
    local u=age/.58
    local k=1-(1-u)^3
    local n=(light or slim) and 2 or 3
    local thin=slim and .61 or 1
    for j=1,n do
        local arc=ring*A(0,sign*(2*pi*j/n+.99*k),0)*F(0,.22+.43*sin(pi*u),0)
        local radius=r*(.39+1.18*k)
        emit("Crescent",arc,radius,thin*(1.36+3.19*(1-u)),radius,.12+.88*u*u)
        if not light then
            local tip=arc*A(0,sign*.97,0)*F(radius,.091,0)*A(0,sign*1.09,-.4)
            emit("Ribbon",tip,r*(.41+.32*(1-u)),2.6*thin,2.14*thin,.19+.81*u)
        end
    end
end
return Five
