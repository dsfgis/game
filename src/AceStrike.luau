-- One cosmetic slash for each authoritative Double hit. No extra projectiles.
local S=game:GetService("ReplicatedStorage")
local Art=require(S:WaitForChild("AceArt"))
local Light=require(S:WaitForChild("AceLight"))
local Display=require(S:WaitForChild("DisplaySettings"))
local Sound=require(S:WaitForChild("CourtAudio"))
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local pi,sin,cos,min,max=math.pi,math.sin,math.cos,math.min,math.max
local Strike={}
local white=Color3.new(1,1,1)
local shades={plain=.95,flame=1.09,ice=1.03,blue=1.19}
-- Angle, reach and delay. Separate the printed pips from the thin metal
-- splinters. The two late sparks go behind the cut instead of piling up at its tip.
local scatter={
    {1.11,3.07,.005},{-.86,2.36,.009},{-1.49,3.23,.016},{.32,4.14,0},
    {-.31,4.29,.021},{1.98,2.65,.012},{.59,4.12,.017},{-2.21,3.15,.007},
}
-- Sample offsets are near zero crossings of the V141 mono takes. The first
-- 160 ms of the three elemental takes contain almost the same card hit.
local accents={
    plain={1397,1.46,.37},flame={7279,.92,.79},
    ice={7805,1.36,.76},blue={7422,.81,.87},
}
local voices={plain="aceClub",flame="aceHeart",ice="aceDiamond",blue="aceSpade"}
local function ease(t)
    t=math.clamp(t,0,1)
    return t*t*(3-2*t)
end
local function envelope(t,begin,crest,finish)
    return ease((t-begin)/(crest-begin))*(1-ease((t-crest)/(finish-crest)))
end

-- Keep the full suit take reserved for the later reveal. A much shorter,
-- pitched excerpt trails the edge. Do not queue timers that outlive a court.
function Strike.sound(scene,e,now,kit)
    local follow=e.doubleIndex==2
    local slot=follow and (e.boosted and "aceJoin" or "aceSecond") or "aceFirst"
    local lift=kit.air and 1.134 or 1
    local gain=(kit.high and .88 or .79)*(kit.air and .94 or 1)
    Sound.play(scene,"aceCut",now,gain,lift*(follow and 1.121 or .967),slot)
    Sound.play(scene,"aceDeal",now,kit.air and .17 or .21,lift*(follow and 1.81 or 1.59),"aceSlip")
end
local function accent(q,s,t)
    if not s.audible or t<.052 then return end
    local k=q.k
    if not s.sounded then
        s.sounded=true
        if t<.147 and not q.scene.show then
            local take=accents[k.id]
            local pitch=take[2]*(k.air and 1.168 or 1)*(s.second and 1.083 or 1)
            local gain=take[3]*(q.combo and .55 or k.high and 1 or .74)
            s.chip=Sound.play(q.scene,voices[k.id],q.stamp+(q.realAge or t),gain,pitch,"aceSplinter",take[1]/44100)
            if s.chip then
                s.chip.Name="Chip_"..voices[k.id]
                s.gain=s.chip.Volume
            end
        end
    end
    if s.chip and s.chip.Parent then
        s.chip.Volume=s.gain*(1-ease((t-.169)/.077))
        if t>=.246 then s.chip:Stop() s.chip=nil end
    end
end

local function rim(root,k,name)
    local base=Art.beam(root,name.."Edge",k.air and k.trim or k.ink:Lerp(Color3.fromRGB(13,8,25),.79))
    if not k.air then base.Material=Enum.Material.SmoothPlastic end
    return {edge=base,trim=Art.beam(root,name.."Tint",k.lime),thread=Art.beam(root,name.."Glint",k.light:Lerp(white,.67))}
end
local function line(r,a,b,z,w,p)
    Art.line(r.edge,a,b,w*1.64,p*.89)
    Art.line(r.trim,a+z*w*.51,b+z*w*.51,w,p)
    Art.line(r.thread,a+z*w*.91,b+z*w*.91,w*.356,p)
end

function Strike.new(q,e,audible)
    local k=q.k
    local root=Instance.new("Folder")
    root.Name,root.Parent="CardSlice",q.root
    local full=not Display.sparse and not Display.reduce
    local detailed=full and k.high
    local second=e.doubleIndex==2
    local s={root=root,second=second,detailed=detailed,
        sign=second and 1 or -1,scale=(k.high and 1 or .804)*shades[k.id],
        audible=audible and q.scene and q.scene.seat,scar=rim(root,k,"Incision"),
        tip=Light.star(root,"BladeTip",k.light),chips={},rays={},wings={},pins={}}
    q.strike=s
    root:SetAttribute("Suit",k.id)
    root:SetAttribute("Shot",e.doubleIndex)
    root:SetAttribute("Rank",k.rank)
    if Display.reduce then return end
    -- An unboosted follow-up can never create an X or spend another hit's mark.
    if q.combo then
        s.cross=rim(root,k,"Return")
        s.join=Light.star(root,"CrossPoint",k.light)
    end
    local count=Display.sparse and 2 or k.high and (k.id=="blue" and 8 or 6) or 3
    for i=1,count do
        local badge=i%2==1 or not k.high
        local p=badge and Art.effect(root,k) or Art.fragment(root,k)
        p.Name=badge and "SuitChip" or "BladeShard"
        s.chips[i]={p=p,badge=badge}
        if full and (i<=3 or k.high) then s.rays[i]=Art.beam(root,"Burr",i%2==1 and k.trim or k.light) end
    end
    if not full then return end
    s.jet=Light.arc(root,"ThroughEdge",5,k.lime,k.light,true)
    Light.filament(s.jet,white)
    if k.template then
        -- The final few centimetres of the same card flatten into the moving glint.
        s.print=k.template:Clone()
        s.print.Name,s.print.Transparency,s.print.Parent="EdgePrint",1,root
    end
    if not detailed then return end
    for i=1,2 do
        local wing=Light.arc(root,"SplitEdge",5,i==1 and k.lime or k.trim,k.light,true)
        s.wings[i]=wing
        s.pins[i]=Light.star(root,"EdgePin",i==1 and k.light or k.trim)
    end
    s.last=Light.star(root,"LastGlint",k.light)
    if k.id=="ice" then
        s.crystals={}
        for i=1,4 do s.crystals[i]=Art.fragment(root,k) end
    elseif k.id=="blue" then
        s.bite=Art.beam(root,"SpadeCore",k.ink:Lerp(Color3.fromRGB(12,9,25),.76))
        s.bite.Material=Enum.Material.SmoothPlastic
        s.endStar=Light.star(root,"SpadeExit",k.light)
    end
end

-- The straight edge follows the two printed diagonals. The outgoing plume
-- follows the incoming velocity, even when the victim moves across the court.
local function spill(s,k,cf,at,d,b,t,p)
    local span=s.scale
    local through=ease((t-.011)/.072)
    local fade=ease((t-.082)/(k.air and .125 or .098))
    local size=(k.air and .214 or .305)*span
    local length=3.77*span
    local arc=s.jet
    local power=p*(1-fade)*ease(t/.031)
    if arc then
        for j=0,arc.n do
            local f=j/arc.n
            local v=fade*.84+f*(1-.84*fade)
            local sweep=(k.air and .359 or .043)*sin(pi*v)*s.sign
            arc.path[j]=at+d*length*(-.43+(through+.43)*v)+b*sweep
        end
        Light.trace(arc,size*(1-.68*fade),power,25*t,true)
        local tip=arc.path[arc.n]
        Light.flash(s.tip,tip,2.13*span,1.58*span,.21,p*envelope(t,.017,.066,.127))
        if s.print then
            local f=ease(t/.062)
            local tilt=math.atan2(d:Dot(cf.UpVector),d:Dot(cf.RightVector))-pi*.5
            s.print.CFrame=C(at+d*(-1.44+2.04*f)+cf.ZVector*.11)*cf.Rotation*A(.27,s.sign*(.26+f*.89),tilt)
            s.print.Size=V(.75*(1-f*.61),1.1+.78*f,.046)*span
            s.print.Transparency=1-p*(1-f)*.92
        end
    end
    for i,wing in ipairs(s.wings) do
        local hand=i==1 and 1 or -1
        local age=math.clamp((t-.044-.01*i)/(k.air and .205 or .177),0,1)
        local open=1-(1-age)^3
        local alpha=p*envelope(age,0,.216,1)
        local wide=(k.air and .107 or .146)*span
        for j=0,wing.n do
            local f=j/wing.n
            local x=-.28+(.46+3.39*open)*f+age*.65
            local y=sin(pi*f)*(.56+.74*age)+.24*f
            if k.id=="flame" then
                -- A split tongue with a hot curling tip.
                y=.24+.51*sin(pi*f)+.29*sin(f*9.8-5.19*age)*f+.87*f*f
                x+=.36*hand*sin(pi*f)
                wide=(k.air and .19 or .26)*span
            elseif k.id=="ice" then
                x=4.19*f*open
                y=.53*(1-math.abs(2*f-1))+.39*(1-f)
            elseif k.id=="blue" then
                x=-1.17+4.64*open*f
                y=(f-.428)*2.39
                wide=(k.air and .158 or .229)*span
            end
            if k.air then
                x+=hand*.22*sin(pi*f)*open
                y+=.43*sin(pi*f)*(.84+.45*f)+.32*f*f
            end
            local rise=(k.air and .92 or 0)+(k.id=="flame" and 1.07 or 0)
            wing.path[j]=at+(d*x+b*(hand*y*open)+cf.UpVector*(rise*age*f*f))*span
        end
        Light.trace(wing,wide*(1-.66*age),alpha,31*t+hand,true)
        Light.flash(s.pins[i],wing.path[wing.n-1],1.45,.99,hand*.51,alpha*.94)
    end
    if s.crystals then
        for j,g in ipairs(s.crystals) do
            local f=math.clamp((t-.032-j*.017)/.137,0,1)
            local shine=sin(pi*f)
            local tilt=math.atan2(d:Dot(cf.UpVector),d:Dot(cf.RightVector))
            local hand=j%2==1 and 1 or -1
            local pos=at+d*(j*.74)+b*hand*(.08+.69*f*f)
            g.CFrame=C(pos)*cf.Rotation*A(.36*hand,1.62*f,tilt+hand*(.13+f*.9))
            g.Size=V(.34,.94+.11*j,.09)*(.05+shine)
            g.Transparency=1-p*shine
        end
    end
    if s.bite then
        local f=ease(t/.039)
        local radius=span*(.569-.523*f+.17*envelope(t,.041,.079,.123))
        local point=at+cf.ZVector*.27
        s.bite.Size=V(radius,radius,.067)
        s.bite.CFrame=C(point)*cf.Rotation
        s.bite.Transparency=1-p*(1-ease((t-.048)/.074))
        Light.flash(s.endStar,at+d*length,3.29,3.69,.18,p*envelope(t,.081,.111,.196))
    end
end

local function shatter(s,k,cf,at,d,b,t,p)
    for i,item in ipairs(s.chips) do
        local lane=scatter[i]
        local f=math.clamp((t-.038-lane[3])/(k.air and .238 or .207),0,1)
        local hand=lane[1]>0 and 1 or -1
        local fan=lane[1]+.11*s.sign
        local speed=1-(1-f)^2.4
        local distance=lane[2]*s.scale*(k.air and 1.08 or 1)
        local rise=k.id=="flame" and 1.53 or k.air and .815 or -.84
        local flow=k.air and .29*hand*sin(f*pi) or 0
        local travel=(d*cos(fan)+b*sin(fan))*distance
        local point=at+travel*speed+b*flow+cf.UpVector*rise*f*f+cf.ZVector*(.161+.22*sin(i*5+f*pi))
        local size=(.294+.043*(i%3))*(1-.53*f)*s.scale
        local shine=p*envelope(f,0,.187,1)
        local g=item.p
        local roll=item.badge and ((i-3)*.127+f*hand*(k.air and 1.69 or 2.35))
            or (math.atan2(travel:Dot(cf.UpVector),travel:Dot(cf.RightVector))-pi*.5+f*f*hand*3.47)
        g.CFrame=C(point)*cf.Rotation*A(.22*hand,sin(5*f+i)*(item.badge and .61 or 1.15),roll)
        g.Size=item.badge and V(size,size,.036) or V(size*.66,size*1.67,.045)
        g.Transparency=1-shine
        local ray=s.rays[i]
        if ray then
            local tail=point-travel*(.33*(1-f))
            Art.line(ray,tail,point,.064*s.scale*(1-.78*f),shine*(1-ease((f-.172)/.58)))
        end
    end
end

local function diagonal(s,cf,at,angle,age,p)
    local v=cf.RightVector*cos(angle)+cf.UpVector*sin(angle)
    local z=cf.ZVector
    local sign=s.travel
    local start=at-v*sign*1.97*s.scale
    local finish=at+v*sign*1.97*s.scale
    local head=ease((age-.003)/.061)
    local drain=ease((age-.139)/.156)
    local width=(s.detailed and .177 or .124)*s.scale
    local a=p*(1-drain)*(.65+.35*envelope(age,.027,.066,.114))
    if s.cross then
        local collapse=ease((age-.062)/.065)
        local r=(1-collapse)*1.92*s.scale
        local u=cf.RightVector*cos(s.roll-.598)+cf.UpVector*sin(s.roll-.598)
        local w=width*(1-.78*collapse)
        line(s.cross,at-u*r,at+u*r,z,w,p*(1-collapse))
        a*=1-collapse
        drain=collapse
        Light.flash(s.join,at+z*.167,3.21*s.scale,3.48*s.scale,s.roll,
            p*envelope(age,.012,.055,.116))
    end
    line(s.scar,start:Lerp(at,drain),start:Lerp(finish,head):Lerp(at,drain),z,width*(1-.76*drain),a)
    if s.last then
        local gleam=not s.cross and envelope(age,.218,.259,.302) or 0
        Light.flash(s.last,at,1.31,1.7,angle,p*gleam)
    end
end

function Strike.draw(q,cf,center,t,p)
    local k,s=q.k,q.strike
    accent(q,s,t)
    if not s.root.Parent then return end
    local z=cf.ZVector
    local at=center+z*1.69
    local projected=cf:VectorToObjectSpace(q.normal)
    local forward=cf.RightVector*projected.X+cf.UpVector*projected.Y
    local d=forward.Magnitude>.001 and forward.Unit or cf.RightVector
    local b=z:Cross(d)
    s.roll=.28*projected.X*projected.Y
    local angle=s.roll+.598*s.sign
    s.travel=(projected.X*cos(angle)+projected.Y*sin(angle))<0 and -1 or 1
    s.angle,s.center=angle,at
    local gain=p
    local hit=q.entry+z*1.22
    local point=hit:Lerp(at,ease(t/.054))
    local spark=gain*(1-ease((t-.021)/.075))
    local radius=s.scale*(.54+.64*ease(t/.029))
    for i,g in ipairs(q.star) do
        local a=angle+(i-1)*pi/#q.star
        local r=(cf.RightVector*cos(a)+cf.UpVector*sin(a))*radius*(i==1 and 1.19 or .71)
        Art.line(g,point-r,point+r,.118*s.scale,spark*(i>2 and .44 or .83))
    end
    Light.flash(q.flash,point,3.17*radius,2.51*radius,angle+.13,spark)
    if q.silk then
        Light.sweep(q.silk,point,angle,(k.high and 5.29 or 3.82)*s.scale,t/(k.high and .252 or .173),gain)
    end
    if p>0 and not Display.reduce then
        -- The paired incision is also the confirmation that both shots hit.
        -- Keep its narrow crossing edge solid under the softer pearl glow.
        -- A short opener or the cross on the return may have only one
        -- render frame before the cut recedes. Show a readable half-stroke
        -- on that frame without extending either impact's lifetime.
        local edgeTime=t
        if q.combo or q.duration<=.22 then
            if not s.drewEdge then edgeTime=min(.063,edgeTime) end
            if edgeTime<.064 then edgeTime=.038+.026*edgeTime/.064 end
            s.drewEdge=true
        end
        diagonal(s,cf,at,angle,edgeTime,s.cross and math.min(1,Display.peak) or gain)
        spill(s,k,cf,at,d,b,t,gain)
        shatter(s,k,cf,at,d,b,t,gain)
    else
        s.root:Destroy()
    end
end

return Strike
