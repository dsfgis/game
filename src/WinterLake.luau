-- Winterlight. Absolute times are relative to the confirmed skill or result.
-- All optics are local to this court. Even the silhouettes have no physics.
local Lake={}
local V,F,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,pi,max,min,abs=math.sin,math.cos,math.pi,math.max,math.min,math.abs
local up=V(0,1,0)
local silver,cream,amber=rgb(180,229,255),rgb(249,253,255),rgb(255,228,169)
local ink,moon,blue=rgb(6,13,42),rgb(102,205,255),rgb(30,72,148)
local function e(t,a,b)
    local u=math.clamp((t-a)/(b-a),0,1)
    return u*u*(3-2*u)
end
local function gate(t,a,b,c,d) return e(t,a,b)*(1-e(t,c,d)) end
local function wave(t,a,b) return sin(pi*math.clamp((t-a)/(b-a),0,1)) end
local function axis(p,v)
    return CFrame.lookAt(p,p+v,abs(v.Y)>.94*v.Magnitude and V(0,0,1) or up)*A(0,pi/2,0)
end
local function gleam(g,at,c,size,amount)
    if amount<.03 then return end
    g.part("PrismFlare",at,V(size,.035,.035),c,amount,false,true)
    g.part("PrismFlare",at,V(.037,size*1.43,.036),cream,amount,false,true)
end
local function dew(g,m,size,a,n)
    if a<.016 then return end
    g.part("DropOfLight",m,V(.91,1.16,.94)*size,n and ink or silver,.81*a)
    g.part("DropCatch",m*F(-size*.18,size*.21,size*.37),V(.31,.47,.19)*size,cream,.96*a,false,true)
    g.glass("Pearl","DewCore",m*A(0,0,1.38),V(1.23,.72,.69)*size,.59*a)
end
-- Trim a cubic at its moving leading and trailing ends. Both the cap and
-- the flare are evaluated on the same curve as the beam.
local function cubic(a,b,c,d,u)
    local v=1-u
    return a*(v*v*v)+b*(3*u*v*v)+c*(3*u*u*v)+d*(u*u*u),
        (b-a)*(v*v)+(c-b)*(2*u*v)+(d-c)*(u*u)
end
local function strand(g,name,nodes,head,tail,w,alpha,style,hot)
    if head<=tail or alpha<.02 then return end
    local count=(#nodes-1)/3
    local function radius(u)
        local z=math.clamp((u-tail)/(head-tail),0,1)
        local spread=.03+.21*e(z,0,.12)+.38*e(z,.12,.29)+.38*e(z,.29,.461)
        local taper=.22*e(z,.461,.612)+.32*e(z,.612,.755)+.3*e(z,.755,.889)+.16*e(z,.889,1)
        return w*max(.014,spread-taper)*(.87+.13*cos(u*10.88-head*3.14))
    end
    for j=0,count-1 do
        local s=j*3
        local a,b,c,d=nodes[s+1],nodes[s+2],nodes[s+3],nodes[s+4]
        local l,r=max(0,count*tail-j),min(1,count*head-j)
        if r-l>.004 then
            local y=cubic(a,b,c,d,r)
            local width0,width1=radius((j+l)/count),radius((j+r)/count)
            local function segment(f,h,m,n)
                local p,v=cubic(a,b,c,d,f)
                local q,z=cubic(a,b,c,d,h)
                local c1,c2=p+v*(h-f),q-z*(h-f)
                g.beam(name,p,c1,c2,q,max(.006,n),alpha,style,max(.004,m))
                if hot and not g.low then
                    g.beam("SoftBloom",p,c1,c2,q,n*3.81,alpha*.178,4,m*3.81)
                end
            end
            local mid=(l+r)*.5
            local centre=radius((j+mid)/count)
            if centre>max(width0,width1)*1.19 or not g.low and r-l>.72 then
                segment(l,mid,width0,centre)
                segment(mid,r,centre,width1)
            else
                segment(l,r,width0,width1)
            end
            if hot and abs((j+r)/count-head)<.001 and head<.987 then
                gleam(g,F(y)*A(-.342,0,.195),cream,.31+.189*alpha,.894*alpha)
            end
        end
    end
end

-- A pair of unclosed, travelling curves. The lower strand comes towards
-- the lens, passes the opposite one at a different depth and curls back.
-- The near overlap is brief. Neither arc draws a head or a complete bird.
local function sweep(g,p,t,night,light,compact,own,second)
    if t<=0 or t>=1 or light<.01 then return end
    for j=-1,1,2 do
        local late=j>0 and .044 or 0
        local u=math.clamp((t-late)/(1-late),0,1)
        local k=e(u,0,.762)
        local alpha=gate(u,0,.147,.771,1)*light
        local start=e(u,.321,1)
        local height=(j==1 and .839 or 1.019)*(night and .921 or 1)
        local drift=sin(pi*u)
        local function at(x,y,z)
            return p*V(x*j*(1+.069*j*drift),y*height+.33*drift,z+.424*j*sin(4.12*u))
        end
        local points={
            at(.319,4.134,-1.937),at(.014,5.187,-2.711),at(1.831,6.74,-3.48),at(3.674,5.922,-2.923),
            at(5.517,5.104,-2.366),at(6.142,2.791,-.377),at(3.028,1.643,1.516),
            at(-.086,.495,3.409),at(-3.81,.423,3.847),at(-5.978,1.104,2.445),
            at(-8.146,1.785,1.043),at(-7.148,3.268,-.861),at(-6.277,3.764,-1.799)}
        g.style(j<0 and own or second)
        strand(g,"TwinCurrent",points,k,start,compact and .104 or .146,.967*alpha,2,true)
        if not g.low and u>.183 then
            local from=math.clamp(k-.19,0,1)
            local i=min(3,math.floor(4*from))
            local idx=i*3+1
            local point,d=cubic(points[idx],points[idx+1],points[idx+2],points[idx+3],4*from-i)
            if d.Magnitude>.03 then
                g.glass("Pinion","CurrentPlume",axis(point,d)*A(u*3.3,0,j*.125),
                    V(1.397,.339,.218),alpha*.821)
            end
            for i=1,7 do
                local s=(i*.13+.116*u+.014*j)%1
                local f=math.clamp(k-s,0,1)
                if f>.006 and s>start then
                    local m=math.floor(s*4)*3+1
                    local loc=cubic(points[m],points[m+1],points[m+2],points[m+3],s*4%1)
                    local pos=loc+p.UpVector*(.391*sin(i*17)*f)
                    local size=.053+.047*sin(17.62*u+i*4.18)
                    g.part("FineStar",F(pos),V(size,size,size),j<0 and silver or cream,alpha*.789,false,true)
                end
            end
        end
        local build=gate(u,.19,.527,.721,.956)
        local side=p*F(j*(2.871+.514*drift),1.011+.152*j,-1.997+.377*j)
            *A(.241*j,j*(.457-.173*drift),j*(.151+.088*drift))
        g.surface("WindTurn",side,V(5.544,(5.996+.676*j)*build+.061,3.594),.63*build*alpha,"SilkTurn")
        local foam=p*F(j*(3.69+.743*drift),.464+.218*drift,1.14+j*.491)
            *A(.294+.446*u,j*.449,j*(.138+.098*drift))
        g.surface("LakeSilk",foam,V(6.88,1.7+.716*drift,3.21),.81*alpha*drift,"CrossSilk")
    end
    g.style(own)
end

-- The lit fold turns away just as the opposite crescent catches the
-- light. The viewer sees two discontinuous contours through a curved sail.
local function wings(g,p,t,night,short,own,second)
    if t<=0 or t>=1 then return end
    local k=short and .66 or 1
    for j=-1,1,2 do
        local u=math.clamp((t-(j==1 and .071 or 0))/.929,0,1)
        local open=e(u,0,.573)
        local fall=e(u,.548,1)
        local beat=gate(u,0,.334,.621,1)
        local roll=sin(pi*u)
        local high=(night and -.23 or .31)*roll+.182*j
        local extent=2.36+4.31*open-1.75*fall
        local hinge=p*F(j*1.047*k,k*(1.27+high+.399*roll),k*(-2.406+j*.739*roll))
            *A(0,j<0 and pi or 0,0)*A(.153+.358*fall,.447-.844*open+.579*fall,.021+.432*open-.633*fall)
        local centre=hinge*F(extent*k*.487,0,0)
        g.style(j==1 and own or second)
        g.surface("SilkWing",centre,V(extent,1.327+2.302*roll,2.327+.993*roll)*k,beat*(short and .57 or .842),"IceSail")
        if not g.low and beat>.03 then
            for i=1,3 do
                local function at(x,y,z) return hinge*V(extent*x*k,y*roll*k,z*k) end
                g.beam("SilkRib",at(.039,.175,.017),at(.379,.974+i*.839,1.62),
                    at(.703,.718+i*.29,-.61),at(.957-.063*i,.348+i*.617,-.174),
                    .013,.336*beat,2,.075*k)
            end
        end
        local glint=gate(u,.117,.427,.482,.827)
        if glint>.02 then
            local function at(x,y,z)
                return p*V(j*k*x,(y+high+.473*open)*k,(z+.754*j*roll)*k)
            end
            local nodes={at(3.54,1.126,-2.681),at(1.353,1.736,-3.423),at(.793,2.735,-2.265),
                at(1.336,3.984,-1.963),at(1.879,5.233,-1.661),at(.762,6.631,-1.734),at(.316,5.88,-1.331)}
            strand(g,"VeilCrescent",nodes,e(u,.119,.493),e(u,.322,.803),.141*k,glint*.713,2,false)
        end
    end
    g.style(own)
end
local function ripple(g,m,r,k,w,c,phase)
    if k<.02 or r<.11 then return end
    for j=1,g.low and 3 or 6 do
        local b=m*A(0,j*pi/(g.low and 1.5 or 3)+phase,0)
        local d=g.low and 1.04 or .502
        local q=math.cos(d)
        local l=math.sin(d)
        local u=1.333*math.tan(.5*d)
        g.beam("WaterRipple",b*V(-l*r,0,q*r),b*V((-l+u*q)*r,0,(q+u*l)*r),
            b*V((l-u*q)*r,0,(q+u*l)*r),b*V(l*r,0,q*r),w,k,2)
        local d2=.211+.06*sin(phase+3.98*j)
        local h=r*(.816+.047*sin(phase+2*j))
        if not g.low then
            g.beam("RippleEdge",b*V(-d2*h,.03,.98*h),b*V(-.063*h,.039,h),b*V(.071*h,.034,h),
                b*V(d2*h,.021,.98*h),w*.416,k*.66,2)
        end
    end
end

-- Only coincident light can suggest a bird. The daytime trace is a
-- translucent S current among irregular reflections. At night it is
-- the unlit gap between ripples. No closed contour survives the pulse.
local function caustic(g,m,r,u,night,short)
    if u<=0 or u>=1 then return end
    -- Three glints. Only the last has enough overlap to imply a figure.
    local first,second=wave(u,0,.301)^2,wave(u,.249,.571)^2
    local pulse=gate(u,.559,.729,.787,.967)
    local drift=2*u-1
    local f=m*A(0,.087*drift,.042*drift)*F(r*drift*.151,0,0)
    local function pt(x,y,z) return f*V(x*r,y*r,z*r) end
    local opacity=(.33*first+.51*second+.94*pulse)*(short and .82 or 1)
    if pulse>.027 then
        if night then
            g.surface("Moonwash",f*F(0,.19*r,0),V(3.28,1.54,.64)*r,(short and .31 or .378)*pulse)
        else
            g.glass("Cygnus","IceCurrent",f*F(.04*r,.084*r,.064*r),V(1.18,1.41,.84)*r,(short and .322 or .342)*pulse)
        end
    end
    local glimmer=night and moon or cream
    local width=short and .058 or .086
    if not night then
        g.beam("BentLight",pt(.29,-.046,.04),pt(.43,.143,.043),pt(.24,.291,.031),pt(.176,.396,.044),
            width,.43*(pulse+.44*second),2)
    end
    g.beam("BrokenLight",pt(.137,.577,.043),pt(.154,.752,.04),pt(.302,.871,.03),pt(.45,.779,.01),
        width*.71,.51*wave(u,.65,.931),2)
    for side=-1,1,2 do
        local span=(side==-1 and 1.61 or 1.44)+(.18*side)*drift
        local y=(side==-1 and .70 or .82)+(night and -.24 or .21)*drift
        local base=pt(side*.081,-.089,0)
        local edge=pt(side*span,y,.028)
        g.beam("PrismWake",base,pt(side*.54,.24,0),pt(side*.91,.004,.031),edge,
            r*.043,opacity*(side==1 and .43 or .58),2)
        for i=1,g.low and 3 or 6 do
            local x=i/6
            local roll=.016*sin(22*i+u*6.28)+drift*(i%2==1 and .06 or -.11)
            local a=pt(side*(.11+.087*i),-.114+.21*x+.047*sin(i*6.1),.009*i)
            local b=pt(side*(span-.12*i+.24*sin(5.51*i)+roll),y-.155*i+.11*sin(i*5.6)+roll,-.03*i)
            local v=b-a
            local cf=axis(a:Lerp(b,.63),v)*A(.92*drift-.36*i,0,roll)
            local glint=.19+.77*abs(sin(u*9.7-.49*i+.61*side))
            local size=V(v.Magnitude*(.66+.075*sin(i)),r*(.043+.053*x),r*.069)
            if night then
                g.rod("BrokenMoon",a:Lerp(b,.28),b,r*.021,moon,.71*opacity*glint)
            elseif not g.surface("LakeFeather",cf,size,.69*glint*opacity) then
                g.rod("ShardLight",a,b,r*.032,cream,.63*opacity)
            end
            if i%2==0 then gleam(g,F(b)*m.Rotation,glimmer,r*.084,opacity*glint) end
        end
    end
end

-- Both paths are sampled from the two real bodies, even after a swap.
-- No identification of the controlled body is sent to other viewers.
local function duet(g,t,n,q,p,side,own,second)
    if t<.718 or t>1.133 then return end
    local scale=math.clamp((p-q).Magnitude/8,.57,1)
    for i=1,2 do
        local sign=i==1 and 1 or -1
        local left,right=i==1 and q or p,i==1 and p or q
        local u=e(t,i==1 and .738 or .827,i==1 and .99 or 1.123)
        local strength=wave(u,0,1)^.6
        local style=i==1 and own or second
        g.style(style)
        local function at(v)
            local h=sin(pi*v)
            return left:Lerp(right,v)+up*(1.94+.63*h+.44*sign*sin(2*pi*v))
                +side*(1.186*sign*h*scale)
        end
        local a,b=at(max(0,u-.26)),at(u)
        if (b-a).Magnitude>.02 and strength>.018 then
            local cf=axis(b,b-a)*A(1.71*u,0,sign*.22)
            g.glass("TwinQuill","ReplyFeather",cf,V(1.958,.596,.266)*scale,.97*strength)
            g.beam("ReplyThread",a,at(max(0,u-.166)),at(max(0,u-.079)),b,.066,.77*strength,2)
            if not g.low then dew(g,F(b),.128,strength,style==2) end
        end
    end
    g.style(own)
    gleam(g,F((q+p)*.5+up*2.57)*A(-.82,0,.42),n and amber or silver,1.579,wave(t,.837,.988))
end

-- A cast is already playable at zero. No artificial body exists between the
-- two positions. Each sample follows the current mirror, even across Q.
function Lake.rite(g,t,n,q,p,second,own)
    local low=g.low
    local edge=n and moon or cream
    local v=p-q
    local length=v.Magnitude
    local tangent=up:Cross(v)
    local side=tangent.Magnitude>.02 and tangent.Unit or V(1,0,0)
    local travel=e(t,n and .103 or .198,.391)
    local k=gate(t,0,.137,.81,1.15)
    local charge=e(t,.07,.453)
    local pop=.53
    local open=e(t,pop,pop+.26)
    local floor=q+up*.095
    local foot=p+up*.095
    local centre=foot+up*2.19
    local scale=math.clamp(length/6.61,.68,1)
    local rise=wave(t,.031,.456)
    for _,at in ipairs({floor,foot}) do
        g.part("StillPool",F(at),V(4.52,.062,3.58)*(.61+.39*k),n and ink or silver,.38*k)
        ripple(g,F(at),1.19+.58*rise+.87*open,k*.76,.072,edge,t)
    end
    local tilt=n and 1.18*e(t,.311,.415)+pi*e(t,.476,.62) or 1.05*e(t,.18,.41)
    local freeze=gate(t,.28,.439,pop,pop+.127)
    local base=F(centre)*A(-pi*.5+tilt,n and -.29 or .11,-.08*sin(t*5))
    if n then
        local bend=side*min(1.42,length*.18)
        local offset=floor:Lerp(foot,travel)+bend*sin(pi*travel)
        local shadow=F(offset)*A(-1.54,0,.17+.55*travel)
        local trailing=gate(t,.008,.121,.39,.567)
        if not low and trailing>.12 then
            g.trace(F(offset+up*.157)*A(1.55,-.43+.91*travel,0),t,own,.25*trailing)
        end
        -- A lightless, distorted face and two drifting reflections on water.
        g.part("LooseShadow",shadow*F(0,-.394,0),V(2.44,2.98,.092),ink,.86*trailing)
        for i=-1,1,2 do
            g.part("FalseGlint",shadow*F(i*.327+.42*e(t,.084,.203),-.392,.11),V(.14,.262,.05),moon,.77*trailing)
        end
        if travel>0 then
            g.beam("NightFault",floor,floor:Lerp(offset,.27)+bend*.51,offset-bend*.47,offset,.137,trailing,3)
            for i=1,low and 3 or 8 do
                local f=travel*(1-i*.079)
                local pos=floor:Lerp(foot,f)+bend*sin(pi*f)
                g.part("NightGlint",F(pos),V(.086,.077,.094),silver,trailing*(.43+.49*cos(29*t-i)),false,true)
            end
        end
        local tuck=e(t,.475,.602)
        g.surface("IceSurf",base,V(3.84,4.11*(1-.961*tuck),1.128),freeze*.768,"MoonFold")
        g.part("MoonSeam",base*F(0,0,.103),V(3.68,.095,.054),silver,gate(t,.41,.59,.656,.774),false,true)
    else
        local drop=floor+up*(3.57-3.342*e(t,.027,.198))
        dew(g,F(drop),.35,gate(t,.016,.13,.28,.429),false)
        local target=drop:Lerp(centre,travel)+up*(1.08*sin(pi*travel))
        if t>.198 then ripple(g,F(floor+up*.096),.142+travel*1.894,wave(t,.198,.491),.083,cream,t) end
        local ray=gate(t,.133,.211,.379,.547)
        g.beam("MorningSplit",drop+V(-1.3,1.79,-1),drop+up*.35,drop,drop+up*.052,.117,ray,2)
        if travel>0 then
            g.beam("RefractedPath",drop,drop+up*.56,target+up*.73,target,.18,ray,2)
            local total=low and 3 or 6
            for i=1,total do
                local u=i/(total+1)
                local a=drop:Lerp(centre,u)+up*sin(pi*u)
                local light=ray*e(travel,u-.23,u)
                g.glass("Facet","DewPrism",F(a)*A(.7*i,t*5+i,.92),V(.91,.344,.227)*scale,light)
                if not low then gleam(g,F(a)*A(-.7,0,.2),amber,.49,light) end
            end
        end
        g.glass("IceMirror","MorningGlass",base,V(3.2,4.34,.201),.47*freeze)
        g.surface("SunVeil",base,V(5.65,6.79,.27),.28*freeze)
        for i=1,low and 4 or 9 do
            local a=i*2.4+t*4
            local s=drop+V(cos(a),sin(a),sin(a*1.4))*2.094*(1-e(t,.017,.193))
            g.glass("Pearl","MorningSeed",F(s),V(.19,.11,.127),rise)
        end
    end
    if not low and freeze>.05 and (not n or t>=.39) then
        -- An optical slice of the same rig, pinned to the live pane.
        g.trace(base*F(0,-1.98,-.22)*A(0,-.77+.68*charge,0),t,second,freeze*.235)
    end
    -- The short glint is aligned with the second figure. The surface opens
    -- out in the dawn pass and folds back through itself in the night pass.
    local crack=gate(t,.421,.472,pop,pop+.092)
    if crack>.01 then
        g.rod("FirstSplit",base*V(-.24,1.91,.14),base*V(.145,.073,.15),.051,edge,crack)
        g.rod("FirstSplit",base*V(.145,.073,.15),base*V(-.55,-1.31,.23),.047,edge,crack)
    end
    duet(g,t,n,q,p,side,own,second)
    local halo=F(centre:Lerp(q+up*2.12,.411)+V(0,-.614,-.991))*A(-.615,0,.038)
    sweep(g,halo,(t-(n and .273 or .196))/.835,n,.777*scale,true,own,second)
    wings(g,halo,(t-.397)/.612,n,true,own,second)
    local t0=n and .406 or .335
    caustic(g,F(centre:Lerp(q+up*2.19,.264)+V(0,2.26,-1.935))*A(-.761,0,.036),2.216*scale,(t-t0)/(n and .436 or .445),n,true)
    g.style(second)
    local flash=wave(t,pop-.015,pop+.201)
    if flash>.021 then
        g.surface("SunVeil",F(centre)*A(-.822,0,0),V(7.42,6.36,.32),.62*flash)
        gleam(g,F(centre)*A(-.822,0,0),edge,2.91,.87*flash)
    end
    local count=low and 5 or 10
    for i=1,count do
        local a=i*2*pi/count+t*.52
        local orbit=V(cos(a),sin(a),.23*sin(i))
        local f=n and e(t,.547,.718) or open
        local r=n and 2.83*(1-f) or 1.52+2.46*f
        local cf=base*F(orbit*r+V(0,n and -.62*f or 1.72*f*f,.08*i))*A(f*2,i+f*3,a+.66)
        local alpha=gate(t,.317,.448,.699,1.01)
        g.glass(n and "Facet" or "Vane","MirrorChip",cf,V(1.82,.691,.23)*scale,alpha*(.96-.16*f))
        if not low then
            local dest=cf*V(.82,0,0)
            g.rod("ShiftingGlass",cf*V(-.79,0,.034),dest,.052,edge,alpha*.83)
            g.beam("BreakingRay",centre,centre+orbit*.74,cf.Position+orbit*.15,dest,.082,alpha*flash,2)
        end
        if not low and i%3==0 then gleam(g,cf,edge,.516,alpha) end
    end
    g.style(own)
    for _,at in ipairs({floor,foot}) do
        local close=gate(t,pop,pop+.082,.759,1.09)
        local root=F(at+up*.135)
        if n then
            g.part("SilverSlit",root*F(0,1.75,0),V(.072,4.18,.069),moon,close*(1-open),false,true)
        else
            for i=1,low and 3 or 6 do
                local cf=root*A(0,i*pi/(low and 1.5 or 3),.123+.552*(1-open))*F(1.36,.23,0)*A(1.32,0,0)
                g.glass("IcePetal","WakingLotus",cf,V(2.23,1.04,.45),close*.68)
            end
        end
        if t>.79 then dew(g,root*F(0,3.16*(1-e(t,.79,1.097)),0),.224,k,n) end
    end
end
-- Keep V206 timing, listener gates and per-surviving-image accents.
local function soundtrack(s,fx,night)
    local count,at=s.frostImages,s.impact
    local fire=at-.288
    s.frostCast=at-(night and .756 or .773)
    s.frostGap=night and .159 or .177
    for j=1,count do
        local shot=s.frostCast+(j-1)*s.frostGap
        fx.sound(s,shot,night and "drillZip" or "budFrost",.414,night and 1.08+.125*j or 1.166+.126*j,"mirrorShot"..j)
        fx.sound(s,shot+.175,night and "crack" or "aceDiamond",.321,night and .91+.09*j or 1.38-.17*j,"mirrorPin"..j)
    end
    fx.sound(s,at-.495,"drillGust",night and .384 or .244,night and 1.023 or 1.538)
    if night then
        fx.sound(s,fire,"drillSnap",.581,.88)
        fx.sound(s,at-.171,"drillZip",.405,.922)
        fx.sound(s,at,"crack",.917,.714)
        fx.sound(s,at+.019,"popFrost",.71,.675)
        fx.sound(s,at+.253,"drillGust",.394,1.098,"nightDescent")
        fx.sound(s,at+.487,"drillBreach",.461,1.24,"nightFracture")
        fx.sound(s,at+.503,"crack",.51,1.093,"nightFloor")
        fx.sound(s,at+.487,"hit",.73,.701,"nightThud")
    else
        fx.sound(s,fire,"budFrost",.751,1.045)
        fx.sound(s,at-.195,"freeze",.314,1.337)
        fx.sound(s,at,"popFrost",.811,.938)
        fx.sound(s,at+.024,"crack",.754,1.114)
        fx.sound(s,at+.129,"aceDiamond",.457,.926,"bloomOpen")
        fx.sound(s,at+.306,"freeze",.198,1.369,"bloomRise")
        fx.sound(s,at+.501,"aceDiamond",.238,1.351,"bloomFall")
    end
end
-- Time, distance along the court, elevation, depth towards the audience,
-- and the lead body's turn in radians. Hermite spans share world velocities.
-- The plants pass on different sides of the lake before opening out.
local leadTrack={
    {0,-9.90,0,0,0},{.175,-9.31,.034,.311,.145},{.341,-7.02,.114,.932,.368},
    {.566,-4.218,.315,1.583,.241},{.747,-1.97,.534,2.046,.086},
    {.953,2.698,.473,1.354,.512},{1.146,4.615,1.104,.359,1.678},
    {1.361,4.084,.327,-.532,2.436},{1.526,3.457,.103,-.62,2.724},
    {1.753,2.983,.175,.286,2.47},{1.976,2.357,.097,1.043,2.383},
    {2.151,1.971,.142,.932,2.558},{2.317,1.807,.058,.831,2.519},
    {2.576,1.443,.067,.721,1.984},{2.799,1.148,0,.681,1.795}}
local replyTrack={
    {0,-1.115,.012,-2.963,.229},{.233,-1.45,.034,-2.653,.363},
    {.369,-1.586,.18,-2.154,.886},{.557,-1.232,.302,-1.527,1.892},
    {.747,-1.97,.124,-1.51,2.753},{.977,-3.971,.208,-1.522,2.529},
    {1.184,-4.556,.717,-1.196,1.374},{1.382,-4.087,.308,-.21,.572},
    {1.561,-3.483,.108,.361,.194},{1.806,-2.963,.058,-.217,.351},
    {2.024,-2.281,.219,-.318,.54},{2.206,-1.861,.14,.067,.588},
    {2.348,-1.856,.071,.172,.686},{2.573,-2.322,.163,-.215,1.267},
    {2.798,-2.926,.042,-.624,.388}}
local function samplePath(path,t)
    local i=1
    while i<#path-1 and t>path[i+1][1] do i=i+1 end
    local a,b,c,d=path[max(i-1,1)],path[i],path[i+1],path[min(i+2,#path)]
    local dt=c[1]-b[1]
    local u=math.clamp((t-b[1])/dt,0,1)
    local smooth=u*u*(3-2*u)
    local start=i>1 and u*(1-u)^2*dt/(c[1]-a[1]) or 0
    local finish=i<#path-1 and u*u*(u-1)*dt/(d[1]-b[1]) or 0
    local function at(j) return b[j]+smooth*(c[j]-b[j])+start*(c[j]-a[j])+finish*(d[j]-b[j]) end
    return at(2),at(3),at(4),at(5)
end
local function arch(t,a,b) return sin(pi*e(t,a,b)) end
-- Ease in to a shared compression, then release over a much shorter
-- interval. All offsets are sampled by absolute time, including late entry.
local function accent(t,night)
    local hold=gate(t,.872,1.064,1.084,1.154)
    local kick=gate(t,1.087,1.171,1.18,1.456)
    if night then
        hold=hold+.863*gate(t,1.297,1.541,1.559,1.625)
        kick=.731*kick+gate(t,1.573,1.643,1.671,1.939)
    end
    return hold,kick
end
local function glide(s,t,reply)
    local n=s.lake==2
    local dark=n~=reply
    local x,y,z,yaw=samplePath(reply and replyTrack or leadTrack,t)
    local amount=s.drift
    local side=s.side
    local dir=s.axis
    local mirror=dir:Dot(up:Cross(side))<0 and -1 or 1
    local pass=arch(t,.528,1.31)
    local reach=arch(t,1.201,1.816)
    if n then
        z=-z*(1-.74*e(t,1.13,1.665))+e(t,1.513,2.118)*.875
        x=x+(reply and .77 or -.74)*reach
        y=y*(reply and 1.187 or .42)+(reply and .692 or .065)*pass
        yaw=yaw+(reply and -.233 or .26)*pass
    end
    if not reply and s.frostImages==0 then
        x=x-2.53*arch(t,.301,.919)
    end
    -- The reduced pass keeps the near/far spacing at the actual crossing.
    local gather,recoil=accent(t,n)
    local action=(reply and .844 or 1)*amount
    x=x+(reply and -1 or 1)*action*(.54*recoil-.368*gather)
    y=y+(dark and .214*gather-.174*recoil or .323*recoil-.138*gather)
    z=z+(reply and -.121 or .176)*recoil*amount
    local span=1-(1-amount)*.51*gate(t,.113,.517,1.877,2.312)
    local depth=amount+(1-amount)*gate(t,.318,.621,.918,1.335)
    local p=s.b+dir*(x*span)+side*(z*depth)+up*max(0,y*amount)
    return p,yaw*mirror,dark
end
local function phrasing(s,t,reply)
    local n=s.lake==2
    local dark=n~=reply
    local delay=reply and (n and -.027 or .069) or 0
    local u=t-delay
    local function stroke(v)
        local gather=arch(v,.278,.798)
        local turn=arch(v,.558,1.039)
        local spread=arch(v,.884,1.534)
        local answer=arch(v,1.276,1.935)
        local leave=arch(v,1.865,2.512)
        local coil,burst=accent(v,n)
        return -.547*coil+.513*burst-.98*gather+.667*turn+(dark and 1.55 or 1.876)*spread
            -(dark and 1.128 or .516)*answer+.814*leave-.29*arch(v,2.382,2.732)
    end
    local hold,kick=accent(t-(reply and .024 or 0),n)
    local snap=(dark and -1 or 1)*(.138*kick-.095*hold)
    local foot=stroke(u)
    local bend=stroke(u-.036)
    local h=u-.057
    local c=arch(h,.431,.875)
    local lift=arch(h,.931,1.351)
    local settle=arch(h,1.159,1.651)
    local close=gate(u,1.728,2.178,2.309,2.621)
    local response=arch(h,1.393,1.961)
    local look=arch(h,2.109,2.612)
    local rest=arch(t,2.375,2.73)
    local m=s.drift
    return {frostWing=foot,frostLag={stroke(u-.074),stroke(u-.112),stroke(u-.162)},
        frostBend=m*(.196*bend-.126*response),frostRise=m*(snap+.138*lift-.127*c-.125*settle+(dark and -.092 or .067)*response),
        frostLeaf=m*(.088*(hold-kick)+.096*foot-.068*settle),frostLean=m*(.108*bend-.116*settle-.089*c),
        tintPulse=(s.frostImages>0 and (.754*arch(t,.511,.961)+.927*close) or 0),
        frostBlink=max(arch(h,.246,.422),dark and gate(h,1.426,1.534,1.604,1.763) or 0,
            reply and gate(t,2.242,2.404,2.65,2.733) or gate(t,2.439,2.5,2.611,2.736)),
        tilt=m*(snap-.177*c+(dark and .098 or .264)*lift-.163*settle+(dark and -.208 or .161)*response+.133*look-.099*rest),
        squash=m*(.087*hold+.119*c+.173*settle+.074*arch(t,2.207,2.582))}
end
function Lake.sample(s,scene,w,l,fx,reduce)
    local t,n=s.t,s.lake==2
    local actor=scene.actors[3-s.winner]
    local snap=scene.snapshot and scene.snapshot[s.winner] or scene.actors[s.winner].snapshot
    local hit=actor.lastBlow or {}
    s.frostImpact=s.impact
    s.frostImages=math.clamp(snap and snap.frostImages or 0,0,2)
    s.rite=hit.frostTrio and 3 or hit.together and 2 or hit.frostCopy and 1 or 0
    s.spear=hit.fx=="Spike" or hit.strong
    s.bloom=hit.full or hit.fx=="Chill"
    s.turn=snap and snap.swapped and scene.seeds and scene.seeds.v and (scene.seeds.v.time or 0)-snap.swapped<=1
    s.drift=reduce and .34 or 1
    local m=s.drift
    local brace,punch=accent(t,n)
    local pressure=gate(t,1.027,1.124,1.235,1.469)
    local lock=e(t,.371,1.061)
    local pull=n and e(t,1.236,1.625) or 0
    local sink=n and e(t,1.587,2.025) or 0
    l.pos=l.pos+up*m*(n and -.289*pull-1.56*sink or .659*gate(t,.928,1.538,1.781,2.052))
    l.pos=l.pos+up*m*((n and .068 or -.103)*brace+(n and -.228 or .202)*punch)
    l.yaw=l.yaw+m*((n and .24 or -.232)*lock+.109*arch(t,.813,1.756))
    l.tilt=m*(.076*arch(t,.38,.864)-.057*lock-.107*sink)
    l.squash=.081*lock+.128*pressure+.107*pull+.38*sink+.154*punch*m
    l.crystal=(reduce and .46 or .78)*lock
    l.iceTint=n and rgb(13,24,72) or rgb(153,222,255)
    l.edgeTint=n and moon or amber
    l.fade=n and .17*pull+.83*sink or e(t,1.57,2.012)
    local at,turn=glide(s,t,false)
    w.pos=w.pos+(at-s.a)
    w.yaw=w.yaw+turn
    for k,v in pairs(phrasing(s,t,false)) do w[k]=v end
    s.victim,s.winnerPos=l.pos,w.pos
    s.exit,s.separation,s.target=e(t,2.08,2.795),10,s.b+up*2
    s.celebrating=t>=s.duration
    soundtrack(s,fx,n)
    fx.beat(s,scene,s.impact,n and .927 or .998,.182)
    if n then fx.beat(s,scene,s.impact+.487,.961,.196) end
end
function Lake.camera(s,aspect,reduce)
    local t,n=s.t,s.lake==2
    local enter=e(t,.123,.638)
    local open=gate(t,.646,1.187,1.647,2.122)
    local sink=n and arch(t,1.277,2.324) or 0
    local close=e(t,2.079,2.783)
    local bank=(n and -1 or 1)*(.139-.281*e(t,.486,1.086)+.144*e(t,1.624,2.58))
    local tilt=reduce and .397 or .36-.162*open+.258*sink+.053*close
    local dir=(s.side+up*tilt+s.axis*(reduce and 0 or bank)).Unit
    local focus=s.b+s.axis*(-2.136+2.136*e(t,.38,.986))+up*(2.36+.79*open-.67*sink)
    local aim=((s.a+s.b)*.5+up*2):Lerp(focus,enter):Lerp(s.winnerPos+up*2.051,close)
    local span=7.62+1.079*open-3.28*close
    local d=(reduce and 23.55 or 23.28+3.38*open-1.54*arch(t,.23,.883))
    if not reduce then
        local hold,kick=accent(t,n)
        d=d-1.284*hold+1.42*kick
        aim=aim+up*((n and -.189 or .174)*kick)
    end
    return dir,max(d,span/max(.166,aspect*.302)+2.14),aim,close
end

local function sky(g,p,t,n,light)
    local deep=n and ink or rgb(69,130,179)
    if not g.surface("MirrorSheet",p,V(50,.584,36),.995*light) then
        g.part("MirrorLake",p,V(50,.055,36),deep,light,true)
    end
    if not g.surface("Horizon",p*F(0,8,-10.3),V(55,22,.749),light*.995) then
        g.part("LakeSky",p*F(0,8,-10.3),V(55,22,.067),deep,light,true)
    end
    local sun=e(t,.774,1.865)
    local spot=p*F(n and 4.88 or -3.13,n and 5.57 or -.56+3.36*sun,-8.75)
    local glow=light*(n and 1 or sun)
    if not n then
        g.part("MorningFlare",spot*F(0,0,.12),V(2.28,1.393,.115),cream,.27*glow,false,true)
        g.beam("DawnHorizon",spot*V(-7.33,.093,.19),spot*V(-3.19,.025,.216),spot*V(3.51,-.125,.25),spot*V(7.56,.079,.31),.074,.762*glow,2)
    end
    g.surface("SunVeil",spot*F(0,0,-.314),V(17,12,.49),glow*.82)
    if n then
        local limb=spot*A(.08,.17,-.466)
        local slip=wave(t,1.692,2.43)
        if not g.surface("Crescent",limb,V(2.823,4.662,.237),glow*(.927-.39*slip),"LunarCrescent") then
            for i=1,10 do
                local a=1.21-i*.223
                local m=limb*F(1.94*cos(a)-.816,2.12*sin(a),0)*A(0,0,a)
                g.part("LunarCrescent",m,V(.59*cos(a),.668,.077),silver,.86*glow)
            end
        end
        for j=1,3 do
            local at=spot*F(2.63*sin(j*4.44)+t*.513,j*.86-2.02,.421)*A(0,0,-.06)
            g.surface("SunVeil",at,V(5.82+1.83*j,.267+.18*j,.12),(.18+.08*sin(j+2*t))*glow)
        end
    else
        -- Broken bands of warm mist instead of a hard disc in the sky.
        g.surface("SunVeil",spot*F(0,0,.076),V(6.95,5.96,.28),glow*.94)
        gleam(g,spot*F(0,0,.246),amber,2.84,.83*glow)
        for i=1,g.low and 4 or 9 do
            local x=sin(i*11)*9.34+t*.27
            g.surface("SunVeil",p*F(x,.386+.733*(i%5),-8.15+i*.13)*A(0,0,.041*sin(i)),
                V(14+4*cos(i),.43+.52*abs(cos(i)),.4),(.23+.16*sin(i*.93))*light)
        end
    end
    local breath=gate(t,.413,1.124,2.213,2.671)
    for i=-1,1 do
        local dx=i*1.437+.861*sin(.67*t+i)
        local veil=p*F(dx,4.27,-4.19+.479*i)*A(.036*i,0,.073*(i+1)+.131*cos(.93*t+i))
        g.surface("SunVeil",veil,V(2.96+1.69*(i%2),16.3,.614),breath*(i==0 and .469 or .314),"WaterLight")
    end
    for j=1,g.low and 10 or n and 47 or 26 do
        local d=.026+.046*(j%3)/2
        local m=p*F(13.2*sin(j*8.57),.239+(3.17*j%10)+.48*sin(j+t),-6.87+.38*cos(j))
        local a=light*(.55+.35*cos(t*3.68+j))
        if j%9==0 then gleam(g,m,silver,.23,a) else g.part("Haze",m,V(d,d,d),cream,a,false,true) end
    end
    for j=1,g.low and 5 or 16 do
        local x=n and 4.41 or -2.96
        local f=sin(j*8.82+t*2.02)
        local k=abs(cos(j*3.767-t*1.172))
        local m=p*F(x+.767*f,.087,-4+j*.61+.261*k)*A(0,.268*f,0)
        g.surface("LakeSilk",m,V(.641+1.542*k,.118,.432+.41*k),(.311+.391*k)*glow,"WakeLight")
    end
end

-- Capture at most a few of the plant's already-visible surfaces, including
-- the stalk and leaves. The reflected image has no scripts, contacts, HUD
-- or victim rig. Its parts are disposed with ShowEffects.clear.
local function stencil(s,actor,frame,low)
    if s.print or not actor.model then return end
    local list={}
    for _,p in ipairs(actor.model:GetDescendants()) do
        if p:IsA("BasePart") and p.Transparency<.56 and p.Size.Magnitude>.192 then
            local cf=frame:ToObjectSpace(p.CFrame)
            local size=p.Size
            if cf.Position.Magnitude<6 and size.Magnitude<8 then
                local score=size.X*size.Y*size.Z
                if p.Name:find("Eye") or p.Name:find("Stem") or p.Name:find("Stalk") then score=score+.39 end
                list[#list+1]={size,cf,score,p.Color,p}
            end
        end
    end
    table.sort(list,function(a,b) return a[3]>b[3] end)
    s.print={}
    for i=1,min(#list,low and 10 or 22) do
        local data=list[i]
        local p=data[5]
        local stamp=p.Archivable and p:Clone()
        if stamp then
            stamp:ClearAllChildren()
            stamp.Anchored,stamp.CanCollide,stamp.CanQuery,stamp.CanTouch,stamp.CastShadow=true,false,false,false,false
            stamp.LocalTransparencyModifier,stamp.Transparency=0,1
            stamp.Name="Mirror_"..p.Name
            stamp.Parent=s.root
            data[5]=stamp
            s.print[#s.print+1]=data
        end
    end
end
local function reflection(g,s,p,t,night)
    local fade=night and gate(t,.33,.561,2.1,2.27) or gate(t,.31,.473,.805,1.06)
    if not s.print then return end
    if fade<.002 then
        if t>(night and 2.26 or 1.05) then
            for _,v in ipairs(s.print) do v[5]:Destroy() end
            s.print={}
        end
        return
    end
    local swap=night and e(t,.855,1.319) or 0
    local slip=night and wave(t,.43,1.08) or 0
    local tide=night and gate(t,.425,.671,1.377,1.863) or 0
    local fall=night and e(t,2.09,2.28) or 0
    local surface=p*F(.45*slip,.244,.161+.59*slip)*A(0,.55*slip+.113*swap,0)
    local depth=.166+.128*swap
    for i,v in ipairs(s.print) do
        local cf,stamp=v[2],v[5]
        local a=cf.Position
        local bend=sin(4.1*a.Y-16.7*t)*tide
        local offset=V(a.X+.184*bend,-a.Z*depth,a.Y+.111*bend-.292*swap)
        local pos=surface*F(offset*(1-.86*fall)+V(.35*fall*sin(i),.004*i,.16*fall*cos(i)))*A(pi/2,0,0)*cf.Rotation
        local scale=V(abs(cf.XVector.Z),abs(cf.YVector.Z),abs(cf.ZVector.Z))
        stamp.Size=v[1]*(V(1,1,1)-scale*(1-depth))*(1-.773*fall)
        stamp.CFrame=pos
        stamp.Color=(night and rgb(49,94,147) or rgb(98,154,181)):Lerp(v[4],.44*swap)
        stamp.Transparency=1-(night and .44+.35*swap or .361)*fade
    end
    -- Thin, fractured caustics drift across the inverted image.
    for i=1,g.low and 3 or 7 do
        local x=.5*sin(i*2.45+t*3.27)
        g.part("UnderGlass",surface*F(x,.381+.022*i,i*.51),V(1.424+sin(t*4+i),.027,.057),silver,.517*fade)
    end
    if night then
        g.rod("ShadowThread",p*V(0,.164,0),surface*V(0,.16,2.38),.052,silver,.76*slip)
        local wipe=gate(t,.803,.947,1.158,1.324)
        local y=4.91*e(t,.798,1.282)
        g.surface("LakeSilk",p*F(0,y-.531,.12)*A(-.427,.072,.051),V(7.32,1.311,3.742),wipe,"TideLine")
        g.beam("TideCut",p*V(-3.861,y-.431,.36),p*V(-2.121,y+.572,1.277),
            p*V(1.884,y+.429,1.784),p*V(3.862,y-.27,.24),.087,wipe,2)
        ripple(g,p*F(0,y,0),2.75,wipe,.099,silver,t)
        for j=1,g.low and 3 or 11 do
            local h=(.88*t+j*3.58)%1
            local d=.047+.029*(j%4)
            g.part("DeepBubbles",p*F(1.74*sin(j*12),.192+2.71*h,.518+1.08*cos(j)),
                V(d,d,d),moon,.719*swap*fade*sin(pi*h))
        end
    end
end
-- Lift each petal from its root along the curved centreline of IceSurf.
-- Successive whorls follow its angular motion rather than rotating a cage.
local function blossom(g,s,p,t)
    local hold,kick=accent(s.t,false)
    local spring=(kick-.669*hold)*s.drift
    local open=e(t,1.92,2.19)
    local fade=1-e(t,2.02,2.362)
    local rise=e(t,.269,.806)
    ripple(g,p,1.034+3.852*rise,.743*wave(t,.268,.913),.083,silver,.3)
    local breath=sin(pi*e(t,.69,1.932))
    local wind=.71*e(t,.329,1.78)+.421*open
    for i=1,g.low and 6 or 18 do
        local outer=i>6
        local turn=i*2*pi/(outer and 12 or 6)+.288+(outer and -.469 or .781)*wind
        local a=sin(turn)
        local front=max(0,-a)
        local start=(outer and .48 or .314)+.105*((i-1)%3)+.048*sin(3.363*i)
        local u=e(t,start,start+(outer and .433 or .497))
        local bloom=e(t,(outer and 2.029 or 1.912)+.027*sin(i*3.02),2.242+.037*cos(i))
        local level=u*fade*(.643-.46*front)*(outer and .78 or 1)*(1+.407*kick-.236*hold)
        if level>.011 then
            local spin=(outer and -.069 or .126)*sin(i+3.07*t)
            local pitch=.131+(outer and -.174 or .116)*spring+(outer and .449 or .878)*u-.661*bloom+.073*breath+spin
            local stem=p*A(0,turn,0)*F(outer and 1.26 or .426,.081,0)*A(0,0,pitch)*A(-pi/2+.261*sin(i+t),0,0)
            local length=((outer and 3.139 or 4.037)+.32*cos(i*4.19)+spring*(outer and 1.371 or 1.056))*u*(1-.262*front)
            local depth=(outer and 1.61 or 2.48)*u*(1-.416*bloom)
            local width=(outer and 1.494 or 2.17)*(.719+.281*u)
            local centre=stem*F(length*.5,0,0)
            if not g.surface("IceSurf",centre,V(length,width,depth),level,"DawnPetal") then
                g.glass("Pinion","DawnPetal",centre,V(length,.42*width,.22*depth),level)
            end
            local root,tip=stem.Position,stem*V(length,0,.49*depth)
            local hinge=stem*V(.678*length,.148*width,.156*depth)
            g.beam("PetalRidge",root,stem*V(.337*length,0,0),hinge,tip,.074,level,2)
            if not outer then
                for sign=-1,1,2 do
                    local side=sign*.481*width
                    g.beam("LotusCurl",root,stem*V(.119*length,side,.163*depth),
                        stem*V(.738*length,side,.287*depth),tip,.051,level*.942,2)
                end
                local spark=sin(pi*e(t,start+.22,start+.623))+.68*wave(t,1.73,2.193)
                gleam(g,F(tip)*p.Rotation,amber,.457,level*spark)
            end
        end
    end
    -- Separate tilted orbits. Petals on the near side stay below the face.
    for band=1,3 do
        local count=(band+2)*(g.low and 1 or 2)
        local wake=.796+.178*(band-1)
        local slope=(band==2 and -.218 or .213)+.06*sin(t*3.171+band)
        local turn=(band==2 and -1 or 1)*(1.865*e(t,.42,1.839)+.866*open)
        local radius=2.627+.924*band+open*2.382
        for j=1,count do
            local d=(j-1)/count
            local u=e(t,wake+.189*d,wake+.374+.206*d)
            local a=2*pi*d+.73*band+turn
            local front=max(0,cos(a))
            local opacity=(1-.786*front)*u*(1-e(t,1.96+.034*band,2.31+.043*d))
            if opacity>.02 then
                local function at(theta)
                    local h=(1.296+.727*band+radius*slope*sin(theta)-1.196*cos(theta)+.132*sin(2*theta+t))*u
                    return p*V(radius*sin(theta),max(.19,h)+open*(1.355+.33*sin(j*4)),radius*cos(theta))
                end
                local v=at(a)
                local r=at(a-.086)
                local roll=.371*cos(a)+t*(.476+.227*band)+.327*j+open*.743
                local plane=axis(v,v-r)*A(roll,.171*sin(t+j),.178+.179*sin(j*.642))
                local blink=sin(pi*e(t,wake+.21+.24*d,wake+.677+.24*d))
                g.surface("IceSurf",plane,V(1.08+.233*band,.566,.607),.713*opacity,"OrbitGlass")
                if not g.low then
                    g.beam("MirrorTrace",at(a-.68),at(a-.456),at(a-.223),v,.062,opacity*(.39+.32*blink),2)
                end
                if blink>.064 and j%2==0 then
                    gleam(g,plane,amber,.42,opacity*blink)
                end
            end
        end
    end
    local flash=gate(t,1.782,1.933,1.978,2.241)
    local centre=p*F(0,2.374,0)
    caustic(g,p*F(.093,4.378,-2.388)*A(-.081,-.074,.044),3.997,(t-1.09)/.698,false,false)
    if flash>.011 then
        g.surface("SunVeil",centre*F(0,0,1.213),V(7.16+open*6.73,6.85+4.41*open,.33),flash*.94)
        gleam(g,centre*F(0,0,1.52),amber,2.25+open*1.37,flash)
        ripple(g,p,1.01+open*6.29,flash,.126,amber,t)
    end
    if t>1.885 and t<2.71 then
        for j=1,g.low and 13 or 35 do
            local a=j*2.39996
            local v=math.clamp((t-1.905-.028*(j%5))/(.531+.027*(j%6)),0,1)
            local w=1-(1-v)^2.43
            local r=w*(2.25+4.68*abs(cos(j*7.524)))
            local theta=a+(j%2==1 and 1 or -1)*(1.264*w+.19*v)
            local d=V(cos(theta)*r,1.466*sin(pi*v)+w*(1.746+sin(5*a)*2.031)-1.97*v*v,.773*sin(theta)*r)
            local o=centre*F(d)*A(.83*j+v*5,j+v*2.3,theta+1.29+.159*sin(12*v))
            local amount=wave(v,0,1)^.71
            local size=V(.874+.246*(j%4),.238,.144)
            if v<.152 then g.glass("IceSurf","Splinter",o,size,amount)
            else g.glass("Pinion","SnowQuill",o,size,amount) end
            if j%5==1 then gleam(g,o,cream,.263,amount) end
        end
    end
end
local function eclipse(g,s,p,t)
    local hold,kick=accent(s.t,true)
    local squeeze=s.drift*(.155*hold-.194*kick)
    local endAt=e(t,2.1,2.348)
    local stars=gate(t,.862,1.483,2.137,2.367)
    local pull=e(t,1.632,2.036)
    local still=t<1.489 and t or 1.489+.519*(1-(1-math.clamp((t-1.489)/.906,0,1))^1.83)
    local water=p*F(.41,.165,-3.118)
    local floor=water*A(-pi/2,0,0)
    if t>.612 then
        local shine=gate(t,.619,1.353,1.788,2.028)
        g.surface("SunVeil",floor,V(11.31,8.417,.168),shine*.743)
        local moonBase=floor*F(1.61*pull,.311,.089)*A(0,.19,.63+.48*pull)
        g.surface("Crescent",moonBase,V(3.938*(1-.982*pull),5.193,.146),shine*.784,"SunkenMoon")
        for i=1,g.low and 4 or 9 do
            local u=i/(g.low and 4 or 9)
            local w=3.613*sin(pi*u)*(1-pull)
            local origin=floor*F(.379*cos(i+still*3.43),3.45*u-.616,.176)
            g.beam("ReflectedMoon",origin*V(-w,.29,.124),origin*V(-w*.63,-.183,.16),
                origin*V(.453*w,-.127,.154),origin*V(w,.118,.042),.092,.742*shine,2)
        end
        local seal=gate(t,1.948,2.036,2.09,2.171)
        local span=3.06*(1-endAt)
        g.beam("LastSilver",floor*V(-span,.341,.089),floor*V(-span*.44,.113,.094),
            floor*V(span*.41,.116,.103),floor*V(span,.342,.094),.104,seal,2)
        caustic(g,p*F(0,3.774,-2.117)*A(-.387+.214*pull,0,.054),3.678,(t-1.37)/.64,true,false)
    end
    if stars<.008 then return end
    local root=p*F(0,.224,-.138)
    for band=1,3 do
        local count=g.low and 5 or band==3 and 24 or 8
        local inward=e(t,2.10+(3-band)*.028,2.257+(3-band)*.037)
        local kindle=e(t,.744+.143*band,1.079+.143*band)
        local angle=(band==2 and -1.173 or 1.079)*still+.859*inward
        for j=1,count do
            local a=j*pi*2/count+.047*cos(j*7+band)+angle
            local r=(1.17+band*1.739+.214*sin(j*6.827)-.44*pull)*(1-.973*inward)*(1+squeeze)
            local function at(theta)
                local elevation=(1-cos(theta))*(.37+.366*band)+(.38+.27*band)*sin(2*theta+.977*band+still*.489)
                local h=.243+max(0,elevation)*kindle*(1-.623*pull)+1.183*sin(pi*inward)-.537*inward
                return root*V(r*sin(theta),h,r*cos(theta))
            end
            local x=at(a)
            local cf=axis(x,x-at(a-.14))
            local level=(.726+.218*sin(4.21*still+j))*stars*kindle*(1-inward)*(1+.224*kick)
            if band==1 then
                local mid=x:Lerp(root.Position,.53)
                g.beam("DeepFracture",mid,mid+cf.RightVector*.416,x-cf.RightVector*.287,x,.073,level,2)
                g.glass("Pinion","StormQuill",cf*A(.61,.317,.318),V(1.39,.265,.098),level*.741)
            elseif band==2 then
                local m=cf*A(-.842+.45*sin(j),0,.268*cos(still*3+j))
                g.glass("Pinion","LunarArc",m,V(2.269,.323,.174),level)
                g.beam("OrbitalSilver",at(a-.689),at(a-.424),at(a-.236),x,.083,level*.897,2)
            else
                if j%4==0 then gleam(g,F(x)*p.Rotation,silver,.32,level)
                else g.part("OrbitStar",cf,V(.076,.073,.084),silver,level,false,true) end
                if not g.low or j%2==1 then
                    g.beam("StarTrail",at(a-.316),at(a-.211),at(a-.104),x,.054,level*.814,2)
                end
            end
        end
    end
    if t>=2.1 then
        for j=1,g.low and 9 or 21 do
            local a=j*2.39996
            local r=(4.67+1.59*sin(j))*((1-endAt)^1.52)
            local d=root*A(0,a+1.239*endAt,0)*F(0,.46+(.73+.33*cos(j))*sin(pi*endAt)-.964*endAt,r)
            g.glass("IceSurf","SinkingShard",d*A(1.22,0,j),V(1.448,.387,.363),stars)
            g.beam("TidalCut",d*V(.559,.86,.361*r),d*V(.041,.271,.177*r),d.Position,d*V(-.358,-.14,-r*.43),.062,stars,2)
        end
    end
end
-- A real surviving reflection takes the light. If the mirror has already
-- expired the last glint simply travels across the water, with no new rig.
local function relay(g,s,p,hero,n,t)
    local count=s.frostImages
    local main=n and 2 or 1
    local facing=s.axis:Dot(p.XVector)<0 and -1 or 1
    local light=gate(t,.158,.526,2.294,2.647)
    local waking=arch(t,.801,1.338)
    local left=hero*V(.12,3.068,0)
    -- A missing partner has a reflection on the lake only.
    local right=s.b-s.axis*2.87+s.side*(-1.16)+up*.26
    local centre=p*V(.137,n and .263 or 2.616,n and .263 or 0)
    local wake=gate(t,.198,.422,1.162,1.631)
    for i=0,min(1,count) do
        local reply=i==1
        local tint=reply and 3-main or main
        local here,turn=glide(s,t,reply)
        local base=F(here)*p.Rotation*A(0,-turn-(facing<0 and pi or 0),0)
        g.style(tint)
        if reply then
            local pose=phrasing(s,t,true)
            g.image(1,base,.877*light,tint,pose.frostWing,pose.frostBlink,pose.tilt,pose.frostLag,pose.frostBend,pose)
            right=base*V(.164,2.987+pose.frostRise,0)
            g.glass("Pinion","EchoWing",base*F(-1.19,2.419,-.187)*A(.87,0,1.148-.558*pose.frostWing),
                V(2.24,.482,.217),light*(.362+.49*waking))
            local foot=here-up*(here.Y-p.Position.Y)
            g.surface("SunVeil",F(foot+up*.057)*A(-pi/2,0,0),V(4.37,2.97,.137),light*.476)
        end
        if wake>.023 then
            local function sample(d)
                local v=glide(s,max(0,t-d),reply)
                return v+up*(2.22+1.09*sin(pi*d/.365))
            end
            local a,b,c,d=sample(.365),sample(.226),sample(.097),sample(0)
            g.beam("EchoSlip",a,b,c,d,.126,wake*.776,2,.011)
            if not g.low then
                local v=s.side*.152
                g.beam("TrailingSilk",a+v,b+v,c-v,d-v,.578,wake*.189,4,.027)
            end
        end
    end
    g.style(main)
    if count==2 and t<1.183 then
        local dissolve=e(t,.566,1.098)
        local opacity=gate(t,.217,.479,.625,1.049)
        local at=s.b+s.axis*(3.234-1.372*dissolve)-s.side*(3.14+.413*dissolve)
        local frame=F(at+up*(.153-.642*dissolve))*p.Rotation*A(0,facing*(pi-.522+.316*dissolve),0)
        g.image(2,frame,.448*opacity,main,-.518*dissolve,dissolve,-.254*dissolve,nil,.109)
        g.beam("EchoRay",frame*V(0,2.14,0),at+up*.682,centre-s.side,centre,.069,.526*opacity,2)
        if dissolve>0 then ripple(g,F(at+up*.197),.372+dissolve*2.4,arch(t,.679,1.18)*.775,.081,silver,t) end
    end
    if count==0 then
        g.style(3-main)
        ripple(g,F(right),.48+1.647*light,light*.641,.072,silver,t)
        dew(g,F(right),.27,.793*light,not n)
        g.style(main)
    end
    local near=arch(t,.591,.898)
    if near>.02 and count>0 then
        local point=(left+right)*.5+up*.593
        gleam(g,F(point)*p.Rotation,cream,1.247,near)
        g.style(3-main)
        g.surface("LakeSilk",F(point)*p.Rotation*A(.42,.74,1.18),V(3.762,1.169,2.476),.624*near,"HandOff")
        g.style(main)
    end
    -- The prism folds light across the lake. At night the last ray runs
    -- backwards to the dawn twin, leaving only the silver slit.
    local function send(a,b,start,stop,style,arch)
        if t<=start or t>=stop then return end
        local u=e(t,start,stop)
        local rise=wave(u,0,1)^.63
        local function at(x)
            local f=sin(pi*x)
            return a:Lerp(b,x)+up*(f*arch+.381*sin(2*pi*x))+p.ZVector*((style==2 and 1.18 or -1.637)*f)
        end
        local tip=at(u)
        local prev=at(max(0,u-.31))
        g.style(style)
        g.beam("RelayRay",prev,at(max(0,u-.216)),at(max(0,u-.072)),tip,.088,.92*rise,2)
        if not g.low then
            local q=a:Lerp(b,.5)+up*arch
            local d=b-a
            if d.Magnitude>.05 then
                g.surface("LakeSilk",axis(q-up*.66*arch,d)*A(.416,0,0),
                    V(d.Magnitude,arch*1.16,1.856),rise*.67,"RelaySilk")
            end
        end
        if (tip-prev).Magnitude>.016 then
            g.glass("Pinion","RelayQuill",axis(tip,tip-prev)*A(1.36*u,0,-.102),V(1.724,.582,.264),rise)
        end
        gleam(g,F(tip)*p.Rotation,style==2 and moon or amber,.768,rise)
        g.style(main)
    end
    if n then
        send(right,centre,.504,.812,1,1.479)
        send(centre,left,.812,1.10,2,1.238)
        send(left,right,1.222,1.587,2,1.14)
    else
        send(left,right,.327,.789,1,1.111)
        send(right,centre,.789,1.10,2,.927)
        send(centre,left,1.229,1.601,1,1.668)
    end
    g.style(3-main)
    g.surface("IceSurf",F(right)*p.Rotation*A(.596,waking*.887,1.36),
        V(2.927,1.467,1.91),.657*waking,"RelayMirror")
    g.style(main)
    local peak=1.10
    local seal=wave(t,peak-.193,peak+.195)
    if seal>.018 then
        local num=s.bloom and 6 or s.spear and 2 or max(1,s.rite)
        for i=1,num do
            local mat=p*F(0,n and .219 or 2.536,0)*A(0,i*2*pi/num+(s.turn and t*4 or .739),0)*F(1.15,0,0)
            g.glass(s.spear and "Facet" or "TwinQuill","FinalSignature",mat*A(.618,0,n and -.317 or .826),
                V(s.spear and 3.312 or 1.872,.345,.157),seal)
        end
    end
    return right
end
-- A low, broken wave front. Its leading edge travels across the ice,
-- while the spray follows independent parabolas behind it.
local function breaker(g,p,t,night,second,weight)
    local life=second and .493 or night and .377 or .537
    if t<0 or t>=life then return end
    local u=t/life
    local push=1-(1-u)^3
    local alpha=gate(u,0,.059,.368,1)*weight
    local r=.457+(second and 7.23 or night and 5.87 or 7.88)*push
    local k=(g.low and .57 or 1)*alpha
    local count=g.low and 4 or 8
    local curl=(second and -.309 or .281)*push
    local flare=gate(t,0,.028,.046,.183)*weight
    if flare>.01 then
        local point=p*F(0,.291+.619*push,0)
        gleam(g,point*A(-.61,0,.213),night and silver or cream,3.176,.883*flare)
        g.surface("SunVeil",point*A(-.454,0,0),V(7.1,3.161,1.433),.836*flare,"ImpactLight")
    end
    for i=1,count do
        local angle=i*2*pi/count+curl+.061*sin(3.78*i)
        local rim=p*A(0,angle,0)
        local side=cos(angle)
        local front=max(0,side)
        local height=(.534+.525*(1-front)+.292*cos(i*7.53))*sin(pi*u)^.72
        local d=pi/count*(.911+.064*sin(i*1.913))
        local w=r*sin(d)
        local z=r*cos(d)
        local rise=(r-z)*1.34
        local foot=rim*F(0,.179+.063*sin(7*i+4*u),0)
        local a=foot*V(-w,0,z)
        local b=foot*V(-.384*w,height*.47,z+rise)
        local c=foot*V(.438*w,height*.32,z+rise)
        local tip=foot*V(w,.071,z)
        g.beam("PressureCrest",a,b,c,tip,(.176+.076*cos(i))*weight,k*.955,2,.031)
        if not g.low then
            local turn=rim*F(0,.153,r-.285)*A(.316+.41*u,0,-.051)
            g.surface("LakeSilk",turn,V(2.217*w,.153+1.326*height,.833+.494*height),k*.932,"WaveLip")
            g.beam("FrostFoam",a-up*.064,b-up*.059,c-up*.061,tip-up*.064,.469,k*.233,4,.088)
            local f=(u-.021*(i%4))/(.667+.087*(i%3))
            if f>0 and f<1 then
                local lift=(night and 2.56 or 3.116)*(1-.67*front)*(.716+.277*sin(2.55*i))
                local path=4*f*(1-f)
                local j=foot*F(.44*sin(i*5.33)*f,lift*path,.59+f*(4.04+.739*cos(3.29*i)))
                local cf=j*A(-1.231*(1-2*f),angle+3.177*f,.38+.53*sin(i))
                g.glass("Facet","RisingShard",cf,V(.985+.381*cos(i*4),.223,.191)*weight,path^.64*.945)
                if i%2==0 then dew(g,j*F(.327,.262,.311),.132,path,night) end
            end
        end
    end
end

local function impactWater(g,p,s,t,n)
    local age=t-s.impact
    if age<-.224 or age>.99 then return end
    local strength=g.low and .69 or 1
    local function gather(dt,span,r)
        if dt< -span or dt>=0 then return end
        local u=(dt+span)/span
        local a=gate(u,0,.359,.845,1)
        ripple(g,p*F(0,.174,0),.573+r*(1-u*u),strength*a,.079+.108*u,n and silver or cream,u*.317)
    end
    gather(age,.224,4.773)
    breaker(g,p,age,n,false,n and .874 or 1)
    if n then
        gather(age-.487,.349,6.067)
        breaker(g,p,age-.487,true,true,1)
    end
end

function Lake.draw(scene,s,g)
    local t,n=s.t,s.lake==2
    if t>=s.duration then
        if s.print then for _,r in ipairs(s.print) do r[5]:Destroy() end s.print=nil end
        return
    end
    local plane=CFrame.fromMatrix(s.b,up:Cross(s.side),up,s.side)
    local p=plane*F(0,.114,0)
    local _,yaw=glide(s,t,false)
    local hero=F(s.winnerPos)*plane.Rotation*A(0,-yaw-(s.axis:Dot(plane.XVector)<0 and pi or 0),0)
    -- Retime the ice optics only. The cast, contact and score are absolute.
    local optics=t+(n and .513*e(t,.78,1.55) or .31*e(t,.63,1.50))
    local light=gate(t,.02,.367,2.434,2.797)
    local edge=n and moon or cream
    sky(g,p,t,n,light)
    if t>=.356 and t<2.29 then
        stencil(s,scene.actors[3-s.winner],F(s.victim)*plane.Rotation,g.low)
        reflection(g,s,p,optics,n)
    end
    if t<.91 then
        local f=e(t,.088,.317)
        dew(g,hero*F(.43,3.77*(1-f)+.16,0),.36,gate(t,.04,.111,.31,.42),n)
        ripple(g,hero*F(0,.18,0),3.33*e(t,.31,.793),wave(t,.31,.82),.074,edge,t)
    end
    local foot=hero.Position-up*(hero.Position.Y-p.Position.Y)
    local skating=wave(t,.212,2.645)
    g.surface("SunVeil",F(foot+up*.114)*A(-pi/2,0,0),V(4.57,2.97,.138),skating*.482)
    if skating>.034 then
        local dir=s.axis
        local z=foot+up*.072
        g.beam("WakeTurn",z-dir*3.756-s.side*1.143,z-dir*2.41+s.side*.24,z-dir*.671+s.side*1.079,z,.126,skating*.77,2)
    end
    impactWater(g,p,s,t,n)
    local hand=relay(g,s,p,hero,n,t)
    wings(g,p,(t-(n and .964 or .886))/1.008,n,false,n and 2 or 1,n and 1 or 2)
    sweep(g,p,(t-(n and .755 or .697))/1.346,n,light*.892,false,n and 2 or 1,n and 1 or 2)
    local first=wave(t,.083,.82)
    if first>.012 then
        local N=max(s.rite,s.bloom and 6 or s.spear and 2 or 1)
        for j=1,N do
            local angle=(j-1)*pi*2/N+(s.turn and t*5.16 or s.rite==1 and -1.19 or .37)
            local cf=p*A(0,angle,0)
            if s.spear then g.glass("Facet","FinalInlay",cf*A(0,.46,.81),V(3.72,.348,.174),.77*first) end
            if s.bloom then g.glass("Vane","RimeOrigin",cf*F(0,1.21,.932)*A(0,.33,1.3),V(2.27,.57,.18),first) end
            g.beam("LastTrace",cf*V(.27,.064,0),cf*V(-.614,.117,.867),cf*V(-.436,.173,2.813),cf*V(.046,.142,3.44),.061,first,2)
        end
        if not s.spear and not s.bloom then dew(g,p*F(0,1.88,0),.47,first,n) end
    end
    if s.print and #s.print>0 and t>=2.29 then
        for _,r in ipairs(s.print) do r[5]:Destroy() end
        s.print={}
    end
    if n then eclipse(g,s,p,optics) else blossom(g,s,p,optics) end
    if t>2.13 then
        local drop=e(t,2.231,n and 2.60 or 2.653)
        local endAlpha=gate(t,2.144,2.341,2.639,2.786)
        if n then
            local at=F(hand:Lerp(hero.Position,.26+.376*drop))*plane.Rotation
            at=at-up*(at.Position.Y-p.Position.Y)
            g.style(1)
            g.glass("Pinion","LastDawn",at*F(0,3.198-2.93*drop,0)*A(.617,drop*2,-.63+1.71*drop),V(1.877,.334,.161),endAlpha*(1-drop))
            g.style(2)
            dew(g,at*F(0,2.87*(1-drop)+.18,0),.413,endAlpha,true)
            ripple(g,at*F(0,.13,0),2.91*e(t,2.6,2.807),wave(t,2.594,2.802),.061,silver,t)
        else
            local at=F((hand+up*(s.frostImages>0 and .379 or .12)):Lerp(s.winnerPos+up*3.743,drop)+s.side*sin(pi*drop)*1.156+up*wave(drop,0,1)*.631)*plane.Rotation
            local soften=e(t,2.521,2.674)
            g.style(2)
            g.glass("Pinion","FirstFeather",at*A(.24,drop*2,1.81+drop*2),V(2.19,.375,.189),endAlpha*(1-soften))
            g.style(1)
            dew(g,at,.34,endAlpha*soften,false)
        end
    end
end
return Lake
