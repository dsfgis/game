-- Visual motion only. Shooters keep one rigid rosette at the displayed root.
local Motion={}
local vec,move,turn=Vector3.new,CFrame.new,CFrame.Angles
local pi,sqrt=math.pi,math.sqrt
local function clamp(x,lo,hi) return math.min(hi,math.max(lo,x)) end
local function smooth(t)
    t=clamp(t,0,1)
    return t*t*(3-2*t)
end

-- Time is measured from the actual launch, never accumulated per frame.
-- Only anticipation uses the predicted cooldown. Recoil needs a confirmed shot.
local function beat(t,a,b,c)
    if t<=a or t>=c then return 0 end
    if t<b then return smooth((t-a)/(b-a)) end
    return 1-smooth((t-b)/(c-b))
end
function Motion.peaStroke(s,left,age,rapid,heavy,ready,burstDue,fifth)
    if fifth then
        -- The hold belongs to cooldown. A fresh click at full ammo only
        -- plays the confirmed release, so no simulation tick is borrowed.
        local power=heavy and 1.21 or rapid and .66 or 1
        local t=age/(heavy and 1.16 or rapid and .49 or 1)
        local pre,reach,fill=0,0,0
        if not ready and left>-.048 then
            local p=-left/(burstDue and .31 or 1)
            local wait=1-smooth(p/.048)
            -- Maximum pressure from -108 to -55 ms, then a fast throw.
            local snap=smooth((p+.055)/.055)
            pre=smooth((p+.267)/.159)*(1-snap)*wait
            reach=.88*snap*wait
            fill=smooth((p+.103)/.100)*wait
            if burstDue then pre,reach,fill=pre*.46,reach*.58,fill*.65 end
        end
        local fire=(1-smooth((t-.018)/.048))*power
        local recoil=beat(t,.022,.097,.201)*power
        local back=(beat(t,.132,.216,.306)-.34*beat(t,.244,.313,.394))*power
        local forward=math.max(reach,fire)
        local whip=beat(t,.019,.092,.159)-.55*beat(t,.111,.182,.288)
        local vent=beat(t,.003,.037,.103)*power
        s.pre,s.fire,s.recoil,s.fill=pre,fire,recoil,fill
        s.push=-.404*pre+.49*forward-.42*recoil+.151*back
        s.lift=.119*pre-.102*forward+.114*recoil-.05*back
        s.pitch=.419*pre-.044*forward+.179*recoil-.09*back
        s.swell=.235*pre+.054*recoil
        s.squeeze=.49*pre
        s.stretch=.315*forward-.169*pre-.132*recoil+.049*back
        s.flare=.175*forward-s.squeeze+.141*vent+.098*recoil-.038*back
        s.crest=-.28*pre+.49*power*whip-.13*back
        s.cap=-.103*reach+power*(-.127*beat(t,-.05,.016,.08)+.102*beat(t,.046,.12,.214)-.041*beat(t,.163,.245,.34))
        s.flush=math.max(math.min(1,pre+.93*reach),power*.83*(1-smooth((t-.024)/.057)))
        s.squash=.107*forward-.069*pre-.059*recoil+.041*back
        return s
    end
    s.fill,s.cap=0,0
    local scale=heavy and 1.15 or rapid and .61 or 1
    local t=age/(heavy and 1.18 or rapid and .51 or 1)
    local pre=0
    local reach=0
    if left>-.046 and not ready then
        local p=-left/(burstDue and .34 or 1)
        local hold=1-smooth(p/.046)
        pre=smooth((p+.267)/.159)*(1-smooth((p+.073)/.076))*hold
        reach=.78*smooth((p+.066)/.066)*hold
        if burstDue then pre,reach=pre*.42,reach*.51 end
    end
    local fire=(1-smooth((t-.012)/.055))*scale
    local recoil=beat(t,.017,.092,.197)*scale
    local back=(beat(t,.126,.212,.318)-.29*beat(t,.242,.305,.39))*scale
    local forward=math.max(reach,fire)
    local whip=beat(t,.007,.068,.142)-.54*beat(t,.088,.169,.263)
    s.pre,s.fire,s.recoil=pre,fire,recoil
    s.push=-.33*pre+.39*forward-.344*recoil+.138*back
    s.lift=.115*pre-.109*forward+.092*recoil-.057*back
    s.pitch=.382*pre-.045*forward+.168*recoil-.079*back
    s.swell=.193*pre+.065*recoil
    s.squeeze=.455*pre
    s.stretch=.267*forward-.161*pre-.121*recoil+.053*back
    s.flare=.169*forward-s.squeeze+.074*recoil-.04*back
    s.crest=-.29*pre+.42*scale*whip-.098*back
    -- As the cheeks empty the bell is already filling. Keep one continuous flush.
    s.flush=math.max(math.min(1,pre+1.02*reach),scale*.80*(1-smooth(t/.066)))
    s.squash=.109*forward-.056*pre-.056*recoil+.036*back
    return s
end

local stemIndex={Stalk=1,StemMid=2,StemTip=3}
function Motion.bind(u,seat)
    u.rig={stem={},weight=0,base=turn(0,seat==2 and pi or 0,0)}
end

function Motion.attach(u,p)
    local rig=u.rig
    local n=stemIndex[p.Name]
    if not n then return end
    if p.ClassName=="MeshPart" then
        rig.stem[n]={part=p,size=p.Size}
        if n==1 and p:GetAttribute("CourtFinish")=="CourtStalk" then
            rig.spine={part=p,size=p.Size,offset=p.CFrame.X}
        end
    elseif p.ClassName=="Part" then
        rig.segments=rig.segments or {}
        table.insert(rig.segments,p)
    end
end

-- Only translation advances the phase. The soft tips lag behind the
-- supporting stem and follow through briefly after a sharp change of course.
local lengths={Pea=3.82,Double=3.28,Melon=4.84,Torch=4.35,Husk=5.19}
local lagAngle={Pea=1.06,Double=.79,Melon=1.24,Torch=1.11,Husk=1.38}
local function canopy(u,r,dist,dt,now,quiet,corner)
    local period=lengths[u.kind]
    if quiet or dt<=0 or not period then
        r.phase,r.swing,r.turnAt,r.deflection,r.stopAtSway=0,0,nil,0,nil
        u.swayLift,u.swayTip=0,0
        return
    end
    local moving=dist>.00001
    local target=moving and clamp(dist/(dt*5.2),0,1) or 0
    local previous=r.swing or 0
    if moving then
        r.stopAtSway=nil
    elseif previous>.12 and not r.stopAtSway then
        r.stopAtSway,r.brake=now,previous
    end
    local swing=previous+(target-previous)*(1-math.exp(-(moving and 24 or 19)*dt))
    if swing<.005 and not moving then swing=0 end
    r.phase=((r.phase or 0)+dist/period)%1
    r.swing=swing
    if corner>.25 and previous>.12 then
        r.deflection,r.turnAt=corner*previous,now
    end
    local age=r.turnAt and (now-r.turnAt)/.25 or 2
    local turnBack=age<1 and math.sin(2*pi*age)*(1-age)^2*r.deflection or 0
    local phase=2*pi*r.phase
    local brake=r.stopAtSway and (now-r.stopAtSway)/(.062*period) or 2
    local settle=brake<1 and r.brake*math.sin(2*pi*brake)*(1-brake)^2 or 0
    -- Quicker push off the ground, softer apex, then a little overshoot.
    u.swayLift=swing*math.sin(phase+.22*math.cos(phase))-.72*turnBack-.91*settle
    u.swayTip=swing*math.sin(phase-lagAngle[u.kind])+1.31*turnBack+.82*settle
end

function Motion.travel(u,position,now,dt,quiet)
    local r=u.rig
    local origin=r.last or position
    local dx,dz=position.X-origin.X,position.Z-origin.Z
    local dist=sqrt(dx*dx+dz*dz)
    local corner=0
    local jumped=dist>(u.bowling and 3.1 or 1.5) or (r.time and now-r.time>.22)
    if jumped then
        r.weight,r.moved,r.roll=0,nil,nil
        r.stemDrift,r.headDrift,r.leafDrift=nil,nil,nil
        dist=0
    end
    r.last,r.time=position,now
    if dist>.00001 then
        local ux,uz=dx/dist,dz/dist
        if r.moved and now-r.moved<.12 then
            corner=clamp((1-ux*r.dirX-uz*r.dirZ)*.5,0,1)
        end
        if u.kind=="Nut" then
            if u.bowling and not u.finished then
                -- Integrate the no-slip rotation about the horizontal axis
                -- perpendicular to this displacement, even through a ricochet.
                local yaw=math.atan2(uz,ux)
                local delta=turn(0,-yaw,0)*turn(0,0,-dist/1.37)*turn(0,yaw,0)
                r.spin=delta*(r.spin or turn(0,0,0))
                r.arc=(r.arc or 0)+dist/1.37
            end
            local phase=r.roll or .27
            if not r.moved or now-r.moved>.29 then
                phase=phase<.5 and .19 or .69
            elseif ux*r.dirX+uz*r.dirZ<-.74 then
                phase=(.54-phase)%1
            end
            r.roll=(phase+dist/2.58)%1
        end
        r.dirX,r.dirZ=ux,uz
        r.moved=now
        r.distance=(r.distance or 0)+dist
    end
    local idle=now-(r.moved or now-1)
    local target=(idle<.073 and not u.finished) and 1 or 0
    r.weight=r.weight+(target-r.weight)*(1-math.exp(-dt*(target==1 and 32 or 19)))
    if target==0 and r.weight<.012 then r.weight=0 end
    canopy(u,r,dist,dt,now,quiet or jumped or u.finished or u.showPose or u.stunned or u.shockSnapshot,corner)
    return (u.speed or 0)*r.weight
end

-- The head group contains the shell, face and cracks. Spin only this
-- group about its center, never the collision root or the guard pointer.
function Motion.bowling(u,head,now)
    local r=u.rig
    if not r.spin then return head end
    local spin=r.spin
    if u.bowling and not u.finished then
        r.stopAt=nil
    else
        r.stopAt=r.stopAt or now
        local alpha=smooth((now-r.stopAt)/.165)
        if alpha>=1 then
            r.spin,r.stopAt,r.arc=nil,nil,nil
            return head
        end
        spin=spin:Lerp(turn(0,0,0),alpha)
    end
    local pivot=(head*move(0,1.51,0)).Position
    local rotation=spin*head.Rotation
    -- The shell is slightly taller than it is wide. Lower the center as
    -- it passes through a sideways pose so it stays planted on the turf.
    local up=rotation:VectorToObjectSpace(vec(0,1,0))
    -- Ellipsoid support in the actual direction of the floor. The
    -- narrower face and wider cheek touch the grass at different heights.
    local support=sqrt((1.20*up.X)^2+(1.46*up.Y)^2+(1.26*up.Z)^2)
    local drop=1.46-support
    return move(pivot)*move(0,-drop,0)*rotation*move(0,-1.51,0)
end

-- Track travel in world space, independently of the player's aim. On a
-- reversal the stalk changes direction first, then the head, then the crest.
function Motion.flex(u,cf,speed,dt)
    local r=u.rig
    local k=u.kind=="Double" and 1.27 or u.kind=="Nut" and .88 or 1
    local direction=vec(r.dirX or 0,0,r.dirZ or 0)*speed
    local rest=vec(0,0,0)
    r.stemDrift=(r.stemDrift or rest):Lerp(direction,1-math.exp(-37*k*dt))
    r.headDrift=(r.headDrift or rest):Lerp(r.stemDrift,1-math.exp(-22*k*dt))
    r.leafDrift=(r.leafDrift or rest):Lerp(r.headDrift,1-math.exp(-12*k*dt))
    local stem=cf:VectorToObjectSpace(r.stemDrift)
    local head=cf:VectorToObjectSpace(r.headDrift)
    local leaf=cf:VectorToObjectSpace(r.leafDrift)
    local travel=cf:VectorToObjectSpace(direction)
    u.stemTilt,u.stemSide=stem.X,stem.Z
    u.headTilt,u.sideTilt=head.X,head.Z
    u.crestTilt,u.crestSide=leaf.X,leaf.Z
    return travel.X,travel.Z
end

function Motion.rosette(u,position)
    -- Keep the original arrangement, size and pitch of every blade. The
    -- upper stem and head can aim independently of this single pivot.
    u.groups.Base:PivotTo(move(position.X,position.Y,position.Z)*u.rig.base)
end

-- The crown rides a delayed, flexible neck. All three sections meet at
-- shared joints, including on abrupt turns and when the head pulls back.
function Motion.stem(u,cf,head,prep,shock)
    local w=u.rig
    local hip=cf.Position+vec(0,.225,0)
    local neck=(head*move(-.122,1.6,0)).Position
    local flex=.132*u.stemTilt+.093*prep-.055*shock
    local bow=cf:VectorToWorldSpace(vec(-.124-flex,0,-.136*u.stemSide+.074*u.bank))
    local a=hip:Lerp(neck,.335)+bow
    local b=hip:Lerp(neck,.668)+bow*1.09+cf:VectorToWorldSpace(vec(-.056*u.headTilt,0,.12*u.sweep))
    if w.spine then
        local s=w.spine
        local foot=cf.Position+vec(0,.18,0)
        local tip=(head*move(-.108,1.71,0)).Position
        local gap=tip-foot
        local length=math.max(.04,gap.Magnitude)
        local up=gap.Magnitude>.04 and gap.Unit or vec(0,1,0)
        local axis=up:Cross(cf.ZVector)
        if axis.Magnitude<.001 then axis=up:Cross(cf.RightVector) end
        local right=axis.Unit
        local swell=1+clamp((1.54-length)*.12+.061*shock,-.09,.135)
        s.part.Size=vec(s.size.X*swell,length,s.size.Z*swell)
        s.part.CFrame=CFrame.fromMatrix((foot+tip)*.5+right*(s.offset*swell),right,up)
        return
    end
    if w.stem[1] then
        local function place(section,p,q)
            local d=q-p
            local size=section.size
            local length=math.max(.02,d.Magnitude)
            section.part.Size=vec(size.X,length+.114,size.Z)
            if length>.021 then
                local up=d.Unit
                local right=up:Cross(cf.ZVector)
                if right.Magnitude<.001 then right=cf.RightVector end
                section.part.CFrame=CFrame.fromMatrix((p+q)*.5,right.Unit,up)
            end
        end
        place(w.stem[1],hip,a)
        place(w.stem[2],a,b)
        place(w.stem[3],b,neck)
    elseif w.segments then
        -- Small overlapping ovals on devices without editable meshes.
        for i,p in ipairs(w.segments) do
            local t=(i-.5)/#w.segments
            p.CFrame=move(hip:Lerp(neck,t)+bow*(4*t*(1-t)))
        end
    else
        u.groups.Stem:PivotTo(cf*turn(-.062*u.sideTilt,0,flex))
    end
end

-- Constrain the visible upper body to its own side of the contact plane.
-- The root, collision circle, aim and projectile simulation never move.
function Motion.clearance(u,cf,head,length,aperture)
    local other=u.opposite
    if not other then return head,length,0 end
    local x,z=other.X-cf.X,other.Z-cf.Z
    local d=sqrt(x*x+z*z)
    if d<.001 or d>5.2 then return head,length,0 end
    local normal=vec(x/d,0,z/d)
    local n=head:VectorToObjectSpace(normal)
    local side=sqrt(n.Y*n.Y+n.Z*n.Z)
    local margin=d*.5
    local nut=u.kind=="Nut"
    local double=u.kind=="Double"
    local center=(head*move(0,nut and 1.50 or 2.46,0)).Position-cf.Position
    local space=margin-center.X*normal.X-center.Z*normal.Z
    local body=nut and (1.275+.25*n.Y*n.Y) or (double and 1.23 or 1.15)-.095*n.X
    local room=body
    local fold=0
    if u.rig.spine then room=room+.09 end
    if not nut then
        local scale=double and 1.066 or 1
        local lipHeight=u.rig.spine and (double and .958 or .84) or .755*scale
        -- A flared rim reaches farther than the skull only when it faces
        -- the other player. Compress the lip, then yield at the neck.
        local rim=(1.66*scale+.99*(length-1))*n.X+lipHeight*side*aperture
        local pressure=math.max(0,rim-space)
        local retract=math.min(.31,pressure*.49)*smooth(n.X/.65)
        length=length-retract
        room=math.max(room,rim-retract*.97*n.X)
        fold=smooth(((-n.X*2.26+.51*side)-space)/1.21)
    end
    local retreat=clamp(room-space,0,.75)
    if retreat>0 then head=move(-normal.X*retreat,0,-normal.Z*retreat)*head end
    return head,length,fold
end

return Motion
