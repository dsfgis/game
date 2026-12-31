-- Local +X faces the opponent. The renderer and the offline preview use the same surfaces.
local Shape={frostRadius=1.142,frostEquator=1.144,frostCenter=-.227,frostJoin=.644,frostSegments=72}
-- Joint, mesh, surface, lip closure and overshoot. Keep the extremes stable
-- across the card, reduced-detail rig and all actors on the court.
Shape.frostMouth={
    {"lip","IceBell","Bell",0},{"soft","IceSoft","Soft",.10},
    {"gather","IceGather","Gather",.20},{"purse","IcePurse","Purse",.30},
    {"curlLip","IceCurl","Curl",.40},{"round","IceRound","Round",.50},
    {"drawLip","IceDraw","Draw",.60},{"tight","IceTight","Tight",.70},
    {"foldLip","IceFold","Fold",.80},{"seal","IceSeal","Seal",.90},
    {"closed","IceClosed","Closed",1},{"openLip","IceOpen","Open",0,.5},
    {"burst","IceBurst","Burst",0,1}}
function Shape.frostLipY(press) return -.04+.034*press end
local sin,cos,pi,sqrt=math.sin,math.cos,math.pi,math.sqrt
local function mix(a,b,t)
    t=math.min(1,math.max(0,t))
    local function ch(m)
        local x,y=math.floor(a/m)%256,math.floor(b/m)%256
        return math.floor(x+(y-x)*t+.5)
    end
    return ch(65536)*65536+ch(256)*256+ch(1)
end

-- Flat colour bands with narrow transitions to keep the terminators soft in motion.
local function band(value,edge)
    return math.max(0,math.min(1,(value-edge)*10+.5))
end

-- Court anatomy is expressed in local units. Each of the two shooters
-- can reuse the same buffers by scaling about the face, not the world origin.
local function unit(x) return math.max(0,math.min(1,x)) end
local function podScale(double)
    if double then return 1.166,.991,1.192 end
    return 1.105,1.116,1.109
end
local function jaw(x,y)
    local cheek=math.exp(-((x-.39)^2*8+(y+.24)^2*10))
    local socket=math.exp(-((x-.59)^2*24+(y-.49)^2*17))
    return 1+.207*cheek+.081*math.max(0,-y)-.056*socket
end
-- Front cheek radius as a function of the longitudinal position. Kept
-- shared with the eye attachment, including the shallow eye recess.
local headProfile={
    {-1.181,0},{-1.151,.235},{-1.066,.465},{-.935,.652},{-.765,.80},
    {-.594,.89},{-.432,.941},{-.26,.973},{-.063,.984},{.145,.958},
    {.343,.895},{.52,.796},{.652,.688},{.759,.584},{.838,.517},
    {.907,.453},{.962,.302},{1.012,.15},{1.034,0}}
function Shape.cheek(double,x,y)
    local sx,sy,sz=podScale(double)
    local u=x/sx
    local j=u<.343 and 10 or u<.52 and 11 or u<.652 and 12 or u<.759 and 13 or 14
    local a,b=headProfile[j],headProfile[j+1]
    local r=a[2]+(b[2]-a[2])*unit((u-a[1])/(b[1]-a[1]))
    local v=((y-2.369)/sy-.038*u)/.98
    return sqrt(math.max(.002,r*r-v*v))*jaw(u,v)*sz
end
function Shape.build(kind,wear,court,bright,lipStates)
    wear=wear or 0
    local batches={}
    local function skin(name,rows,n,sample,openFirst,openLast)
        local batch=batches[name] or {points={},faces={}}
        batches[name]=batch
        local points,faces=batch.points,batch.faces
        local prev
        for i=0,rows do
            local ring={}
            for j=0,n-1 do
                if j>0 and (i==0 and not openFirst or i==rows and not openLast) then ring[j]=ring[0]
                else
                    points[#points+1]={sample(i/rows,2*pi*j/n,i)}
                    ring[j]=#points
                end
            end
            if prev then
                for j=0,n-1 do
                    local k=(j+1)%n
                    if i<rows or openLast then faces[#faces+1]={prev[j],ring[j],ring[k]} end
                    if i>1 or openFirst then faces[#faces+1]={prev[j],ring[k],prev[k]} end
                end
            end
            prev=ring
        end
    end
    if kind=="Citron" then
        -- Colour the sphere itself. In camera space +Z is the near face.
        -- The yellow flesh rolls through chartreuse to a cool, narrow underside.
        skin("CitronPea",20,32,function(t,a)
            local y=-cos(pi*t)
            local x,z=-sin(pi*t)*sin(a),sin(pi*t)*cos(a)
            -- A hot interior, a thin lime rind and a cooler lower crescent.
            -- Keep this gradient on the actual mesh even without image memory.
            local depth=unit(z+.071*y-.026*x)
            local c=mix(0xb6df30,0xd2f626,unit(.25+depth*2.17+.19*y))
            c=mix(c,0xfff64a,unit((depth-.25)*1.63))
            local heart=math.exp(-((x+.114)^2*3.32+(y-.049)^2*3.04))
            c=mix(c,0xfffddf,unit(1.10*heart*depth))
            local arc=math.exp(-((x+.38)^2*17+(y-.50-.26*x)^2*97))
            c=mix(c,0xfffca3,.36*arc*unit(depth*2))
            return x*.5,y*.5,z*.5,c
        end)
        return batches
    end
    if kind=="Seed" then
        -- Camera-local colour gradient. Lower bounce light blends into the lit cap.
        skin("PeaSkin",14,24,function(t,a)
            local y=-cos(pi*t)
            local x,z=-sin(pi*t)*sin(a),sin(pi*t)*cos(a)
            local c=mix(0x53b32a,0xaef334,band(y-.18*x,-.36))
            c=mix(c,0xdcfa8d,band(y-.33*x,.49))
            c=mix(c,0xe5f9ae,math.exp(-((x+.54)^2*14+(y-.59)^2*19))*.47)
            return x*.5,y*.5,z*.5,c
        end)
        return batches
    end
    if kind=="Nut" then
        -- Broad honey-coloured cheeks meet a darker, ribbed back. Concentrate
        -- the rings around the crooked seam so its lip survives a fast roll.
        local function hull(u,a)
            local edge=sqrt(math.max(0,1-u*u))
            local lobe=sin(12*a+.74*sin(5*a)+2*u)
            local grain=sin(7*a-3*u+.8*sin(13*a))
            local cut=u+.116+.026*sin(8*a)+.014*lobe+(court and .024*sin(3*a+.9) or 0)
            local line=math.exp(-cut*cut*1050)
            local lip=math.exp(-((math.abs(cut)-.083)^2)*412)
            -- Split each outer lobe into a broad, rounded kernel and a
            -- shorter pinched fold. Leave the front clear around the eyes.
            local ridge=cos(11*a+.92*sin(5*u)+.32*grain)
            local fold=math.max(0,ridge)^5*edge^2
            local crease=math.max(0,cos(15*a+3.1*u+.91*grain))^4
            local pocket=crease*math.exp(-((math.abs(u)-.55)^2)*18)
            local r=edge*(1+(.027*lobe+.013*grain+.015*sin(4*a))*edge^2
                +.036*lip-.064*line-.024*fold-.019*pocket)
            local y,z=r*sin(a),r*cos(a)
            local back=math.max(0,-u)^3
            local curl=sin(17*z+2.4*sin(y*6)+1.3*z)
            local c
            if not court then
                local light=y+.32*u+.045*lobe*edge^2
                c=mix(0xbc7136,0xdc9045,band(light,-.67))
                c=mix(c,0xe9ab5e,band(light,-.26))
                c=mix(c,0xf4cc89,band(light,.71)*.75)
                c=mix(c,0xa45d2a,fold*(.29+.31*math.max(0,-u))+.055*(1-grain)*edge+.23*pocket)
                c=mix(c,0xf8cd85,lip*(.38+.17*y)+.2*math.max(0,-ridge)^3*edge^2)
                -- A second, broken ring of warm reflected light around the chin.
                local scallop=math.exp(-((u-.74-.052*lobe)^2)*78)
                c=mix(c,0xf4b763,scallop*math.max(0,-y)*(.46+.36*grain))
                c=mix(c,0x713b20,line*.96)
                c=mix(c,0xf8dca2,.54*band(math.exp(-((u-.39)^2*24+(y-.84)^2*28+(z-.29)^2*16)),.61))
                local sheen=math.exp(-((u-.68)^2*98+(y-.58)^2*56+(z-.41)^2*73))
                c=mix(c,0xfbe3ad,.48*sheen)
                c=mix(c,0x813615,back*.49*math.max(0,curl)^5)
                c=mix(c,0xf1c465,back*.26*math.max(0,-curl)^2)
            else
                -- A split runs down each side of an irregular, warm ochre shell.
                -- Keep the face clear while the flanks catch alternating light.
                local side=unit((.88-u)*1.42)*edge
                local sweep=15*u+2.1*sin(4*y+u)+1.39*sin(7*z+.86*y)+.53*grain
                local valley=math.max(0,cos(sweep))^5
                local shoulder=math.max(0,cos(sweep+1.44))^3
                local pocket2=valley*side*(.46+.54*math.abs(sin(3*a+2*u)))
                -- Large honey and caramel planes. Small value changes follow
                -- real depressions and leave the eyes and cheeks undisturbed.
                local height=unit(.48+.46*y+.093*z+.056*u)
                c=mix(0xa35025,0xdb8436,unit(height*3))
                c=mix(c,0xf4b24b,unit((height-.19)*2.18))
                c=mix(c,0xffda83,unit((height-.62)*2.63))
                local sheen=math.exp(-((u-.46)^2*14+(y-.75)^2*61+(z-.34)^2*9))
                -- Each fold has a lit bank and a pinched, shaded bank.
                -- Fade them out under the moving eyes.
                local fibre=sin(34*u+4*sin(3*a+u)+1.2*grain)
                local flank=side*(.53+.47*math.abs(z))
                local cheek=math.exp(-((u-.84)^2*10+(math.abs(z)-.48)^2*24+(y+.18)^2*23))
                c=mix(c,0xffea9b,.51*sheen)
                c=mix(c,0xf47c38,.41*cheek)
                c=mix(c,0x73341c,.41*side*fold+.49*pocket2+.22*side*pocket)
                c=mix(c,0x8e4524,flank*(.105+.098*fibre+.23*crease))
                c=mix(c,0xffe88a,side*(.37*shoulder+.61*lip))
                local plane=unit((y+.41+.094*sin(4*a+u))/.16)
                c=mix(c,0x9b4328,.23*(1-plane)*(.54+.46*side))
                c=mix(c,0xffde79,side*unit(2.9*shoulder-.63)*(.18+.17*plane))
                -- Broken amber banks pick out the crooked shell seam. Keep the
                -- front warm and plain enough for an eye or a damage crack.
                local cutEdge=math.abs(cut+.011*grain)
                local arc=unit((.112-cutEdge)*14)*(.65+.32*sin(3*a-.45))
                local split=unit((.072-cutEdge)*28)*(.78+.17*sin(5*a+1.2))
                local curlLight=unit(1.26-((u-.31)^2*16+(y-.773-.083*z)^2*64))
                local band=unit((.018-y+.055*lobe-.04*z)*8)
                c=mix(c,0xb25027,.29*band*(.53+.47*side))
                c=mix(c,0xffb947,.29*unit(1.1-(y-.32-.12*u)^2*6)*(1-side))
                c=mix(c,0xffea98,.58*curlLight+.37*arc)
                c=mix(c,0x893c22,.27*flank*valley+.49*split)
                c=mix(c,0x57251e,.96*line)
                local bulge=.056*sin(4*a+1.4*u)+.044*shoulder-.068*pocket2-.023*fold
                z=z*(1+side*bulge+.046*unit(-2*y))
                y=y*(1+.51*side*bulge)
            end
            -- Carve the closed shell radially. Each jagged lip drops into a pale kernel.
            local depth=0
            if wear>=2 then
                local function cavity(x0,y0,z0,radius)
                    local d=sqrt((u-x0)^2+(y-y0)^2+(z-z0)^2)
                    return radius-d+.033*sin(23*u+9*z)+.019*sin(24*z-17*y)
                end
                local cut=cavity(-.31,.90,.27,.30+.074*(wear-2))
                if wear>=3 then cut=math.max(cut,cavity(.17,.22,-.95,.32+.07*(wear-3))) end
                if wear>=4 then cut=math.max(cut,cavity(.27,-.21,.91,.34),cavity(-.86,.22,-.40,.39)) end
                if cut>-.06 then
                    depth=unit(cut*8)*(.18+.028*wear+.018*lobe)
                    c=cut<0 and 0xe9a14c or cut<.066 and 0x63351e or cut<.13 and 0xd99a50 or 0xfff0bb
                    if court then
                        -- The narrow dark shell wall gives way to a pale,
                        -- scalloped kernel. Share the same gouges at all levels.
                        local kernel=math.sin(27*z+11*u+3*grain)*math.sin(16*y-7*u)
                        depth=unit((cut+.012)*9.6)*(.175+.028*wear+.019*lobe+.036*kernel)
                        if cut<-.014 then c=0xfac578
                        elseif cut<.037 then c=0x754126
                        elseif cut<.098 then c=mix(0xa45930,0xf5bf70,cut*9)
                        else c=mix(0xfff0bb,0xe5ac68,unit(.57*kernel)) end
                    end
                end
            end
            local k=1-depth
            if court then
                local crown=unit((y-.49)*1.9)
                local heel=unit((-y-.46)*1.82)
                local topCut=math.exp(-((u+.13)^2*58+z*z*7))
                local v=1.422*y*(1.095-.095*y*y)-.142*crown*topCut+.072*z*crown
                if v< -1.258 then v=-1.258-(1-math.exp((v+1.258)*6))*.277 end
                local width=(1-.157*y+.032*heel)*(1+.019*sin(5*y+1.24*u))
                return k*(1.196*u-.052*back*math.max(0,curl)^5-.037*crown+.029*heel),
                    1.51+k*v,k*1.241*z*width+.028*crown*edge,c
            end
            return k*(1.196*u-.045*back*math.max(0,curl)^5),1.51+k*1.422*y*(1.095-.095*y*y),k*1.241*z*(1-.136*y),c
        end
        -- Preserve the detailed outline on the card. The court needs five shells
        -- resident simultaneously. Keep the seam-biased rings and the original
        -- chip paths, using fewer samples on the smooth cheeks.
        local rows,steps=58,80
        if court then
            rows=wear==0 and 40 or 36
            steps=wear==0 and 56 or 48
        end
        skin("Hull",rows,steps,function(t,a)
            local q=2*t-1
            return hull(sin((.49*q+.51*q^3)*pi/2),a)
        end)
        -- Short, intersecting dark ridges follow the actual surface in shell coordinates.
        local function crack(level,path)
            if wear<level then return end
            for j=1,#path-2,2 do
                local x,y,z=hull(path[j],path[j+1])
                local ex,ey,ez=hull(path[j+2],path[j+3])
                local dx,dy,dz=ex-x,ey-y,ez-z
                local len=sqrt(dx*dx+dy*dy+dz*dz)
                local span=sqrt(dx*dx+dy*dy)
                if span>.0001 then
                    local ax,ay=-dy/span,dx/span
                    local bx,by,bz=-dz*ay/len,dz*ax/len,span/len
                    skin("Hull",3,5,function(t,a,i)
                        local width=(.023+.007*wear)*(i==0 and 0 or i==3 and 0 or 1)
                        local f=({-.08,.025,.975,1.08})[i+1]
                        local s,b=width*cos(a),-width*sin(a)
                        return x+dx*f+s*ax+b*bx,y+dy*f+s*ay+b*by,z+dz*f+b*bz,court and (wear==1 and 0xa66134 or 0x754126) or wear==1 and 0xa45d2a or 0x63351e
                    end)
                end
            end
        end
        crack(1,{.08,1.41,.28,1.55,.34,1.33,.53,1.39,.61,1.21})
        crack(1,{.34,1.33,.31,1.17,.42,1.04})
        crack(2,{.01,1.09,.14,.89,.07,.74,.19,.59,.12,.42,.29,.29})
        crack(2,{.19,.59,.36,.67,.45,.55})
        crack(3,{.09,1.44,.19,1.74,.12,1.93,.31,2.08,.23,2.35,.35,2.53,.24,2.77})
        crack(3,{.31,2.08,.47,1.97,.56,2.11})
        crack(3,{-.53,.98,-.48,.76,-.64,.63,-.58,.39,-.74,.14})
        crack(4,{-.52,1.77,-.68,1.91,-.67,2.19,-.82,2.39,-.79,2.65})
        crack(4,{.29,.29,.48,.16,.42,-.02,.61,-.14,.56,-.32,.68,-.49})
        crack(4,{-.48,.76,-.32,.58,-.35,.41,-.24,.24})
        return batches
    end
    local double=kind=="Double"
    -- The double keeps the eye sockets in place as the lower cheek swells.
    local function ramp(v)
        v=math.max(0,math.min(1,v))
        return v*v*(3-2*v)
    end
    -- Both views sample these colours in unscaled head space. The lip uses
    -- the cheek colours at its base so opening the mouth never exposes a ring.
    -- The white suit keeps Double's silhouette with the original yellow-green
    -- shooter's pigments, including the gradient inside the bell.
    local paint=double and not bright and {
        skin=0x60c94e,sun=0x91e66a,shade=0x42a947,jaw=0x2f8245,
        cheek=0x82d95a,glow=0xb9f493,crease=0x28743c,
        rim=0x79d958,inside=0x377b39,throat=0x193f27,
        stem=0x51ad45,stemLight=0x76ca58,stemShade=0x2d7a3d,
        crown=0x348f3e,crownTip=0x6cc653,crownShade=0x215d35,vein=0xa0dc69,
    } or {
        skin=0x91d94b,sun=0xb9ea70,shade=0x64b83e,jaw=0x43963d,
        cheek=0xb1df59,glow=0xd8f89c,crease=0x398336,
        rim=0xa4e65a,inside=0x518f36,throat=0x234c29,
        stem=0x72bd46,stemLight=0x92d258,stemShade=0x448e37,
        crown=0x57ac3c,crownTip=0x92d654,crownShade=0x316f35,vein=0xb4e473,
    }
    -- Head space is symmetric across Z. All colour lives on the vertices
    -- so it follows the cheek deformation in the eight mouth poses.
    local function frostPaint(x,y,z)
        local abs,exp=math.abs,math.exp
        -- Match Pea's jaw, cheek, sunlit crown and short brushed highlight.
        -- Mirror the painted light across the muzzle so the two seats agree.
        local side=abs(z)
        local h=y-.047*x+.018*side+.016*sin(5*x+side)
        local wash=.02*sin(13*x+4*y)*cos(17*y-5*side)+.013*sin(23*side+7*y)
        local c=mix(0x306186,0x4a93b0,ramp((h+1.01+wash)/.55))
        c=mix(c,0x68c2d4,ramp((h+.59+wash)/.73))
        c=mix(c,0x9fe2e3,ramp((h-.24+wash)/.74))
        local cheek=exp(-((x-.32)^2*7.8+(y+.19)^2*14))
        local socket=exp(-((x-.59)^2*22+(y-.47)^2*19))
        local crown=exp(-((x+1.03)^2*14+(y-.12)^2*6))
        local neck=exp(-((x-.85)^2*14+(y+.35)^2*6))
        c=mix(c,0x8bdadf,.407*cheek)
        c=mix(c,0x27597e,.315*socket+.54*crown+.118*neck)
        local edge=y+.32+.145*x+.054*sin(4*x-1.2*side)
        c=mix(c,0x3b74a2,.278*ramp((.19-edge)/.43)*ramp((.18-x)/.77))
        -- Frost beneath the surface collects by the shaded lower arc.
        local bounce=y+.71-.299*x*x+.064*sin(5*x+side)
        local bloom=exp(-bounce^2*24)*ramp((side-.14)*2.3)
        local grain=.5+.25*sin(27*x+12*y+5*side)+.25*cos(13*x-31*y)
        c=mix(c,0x9bdce5,(.16+.189*grain)*bloom)
        c=mix(c,0xade6ed,.17*exp(-(bounce+.069)^2*119)*ramp(.6+.81*side))
        local back=ramp((-x-.35)*1.96)
        local twice=(side*side-y*y)/math.max(.00001,side*side+y*y)
        local facet=2*(2*twice*twice-1)^2-1
        c=mix(c,0x5575af,back*(.253+.225*ramp(.37-y)+.09*facet))
        c=mix(c,0xa9e4eb,back*.42*ramp((facet-.43)*2)*ramp((1+x)*4))
        local arc=y-.58+.64*(x+.32)^2+.034*side
        local glint=ramp(1.4-(arc/.127)^2-((x+.52)/.338)^2)
        local haze=exp(-(arc^2*22+(x+.52)^2*6))
        local fleck=exp(-((y-.67)^2*110+(x+.105)^2*81))
        c=mix(c,0xb8e7ef,.28*haze*ramp((side-.11)*3.3))
        return mix(c,0xdef6f7,(.446*glint+.329*fleck)*ramp((side-.21)/.37))
    end
    local function facePaint(x,y,z)
        if kind=="Frost" then return frostPaint(x,y,z) end
        local height=y-.047*x+.018*z+.016*sin(5*x+z)
        local c=mix(paint.jaw,paint.shade,ramp((height+1.01)/.55))
        c=mix(c,paint.skin,ramp((height+.59)/.73))
        c=mix(c,paint.sun,ramp((height-.24)/.74))
        -- Soft transitions leave room for the moving eyes and freckles.
        local cheek=math.exp(-((x-.32)^2*7.8+(y+.19)^2*14))
        local socket=math.exp(-((x-.5)^2*23+(y-.37)^2*19))
        local crown=math.exp(-((x+1.09)^2*14+(y-.19)^2*6))
        local neck=math.exp(-((x-.94)^2*17+(y+.13)^2*4))
        c=mix(c,paint.cheek,.43*cheek)
        c=mix(c,paint.crease,.39*socket+.57*crown+.29*neck)
        -- Short, leaf-coloured brush stroke, with a wider soft penumbra.
        local side=math.abs(z)
        local edge=y+.32+.145*x+.054*sin(4*x-1.2*side)
        c=mix(c,paint.shade,.22*ramp((.18-edge)/.42)*ramp((.1-x)/.73))
        local arc=y-.58+.64*(x+.32)^2+.034*z
        local glint=ramp(1.4-(arc/.126)^2-((x+.52)/.305)^2)
        local fleck=math.exp(-((y-.67)^2*85+(x+.105)^2*77))
        return mix(c,paint.glow,((double and .58 or .66)*glint+.31*fleck)*ramp((side-.21)/.37))
    end
    local function lipPaint(x,y,z,i)
        local c=facePaint(x,y,z)
        if i<=7 then return c end
        local top=ramp((y+.47)/1.04)
        local roll=ramp((i-8)/5.62)
        local crease=math.exp(-((i-9.2)^2*.69))
        c=mix(c,paint.crease,crease*(.29-.16*top))
        c=mix(c,mix(paint.shade,paint.rim,.16+.84*top),roll*.78)
        local highlight=math.exp(-((i-13.4)^2*.85+(y-.57)^2*24))
        c=mix(c,paint.glow,.43*highlight)
        -- A broad bevel and reflected green just inside the lower edge.
        local reflected=mix(paint.inside,paint.shade,.59*(1-top))
        c=mix(c,reflected,ramp((i-13.45)/3.47))
        return mix(c,paint.throat,ramp((i-15.52)/4.55))
    end
    -- Match the shading normals on the two sides of the moving collar.
    -- Automatic normals still describe the rolled rim and inner throat.
    local function collarNormal(x,y,z)
        local slope=.38+.41*ramp((x-.34)/.36)-1.09*ramp((x-.69)/.39)
        local r=sqrt(y*y+z*z)
        local k=1/sqrt(1+slope*slope)
        return slope*k,k*y/r,k*z/r
    end
    -- Cubic interpolation softens the silhouette at the lip and rear of
    -- the pod. Only the arena uses these rings. Card meshes use the old knots.
    local function refine(nodes,extra)
        if not court then return nodes end
        local out={}
        for k,b in ipairs(nodes) do
            out[#out+1]={b[1],b[2],k-1}
            if extra[k] then
                local a=nodes[k-1]
                local c,d=nodes[k+1],nodes[k+2]
                out[#out+1]={(9*(b[1]+c[1])-a[1]-d[1])/16,
                    (9*(b[2]+c[2])-a[2]-d[2])/16,k-.5}
            end
        end
        return out
    end
    local head=headProfile
    local frost=kind=="Frost"
    local extra={[4]=true,[6]=true,[7]=true,[10]=true,[12]=true}
    head=refine(head,extra)
    local joinAngle=frost and math.acos((Shape.frostCenter-Shape.frostJoin)/Shape.frostEquator)
    local function pole(angle,a)
        local dx,dy,dz=-cos(angle),sin(angle)*sin(a),sin(angle)*cos(a)
        local r,h=Shape.frostEquator,Shape.frostRadius
        local l=math.sqrt(dx*dx+dz*dz+(dy*r/h)^2)
        return Shape.frostCenter+r*dx,2.369+h*dy,r*dz,facePaint(dx,dy,dz),dx/l,dy*r/h/l,dz/l
    end
    skin("Pod",frost and 36 or #head-1,frost and Shape.frostSegments or court and 40 or 48,function(t,a,i)
        if frost then return pole(t*joinAngle,a) end
        local x,r=table.unpack(head[i+1])
        local y=r*sin(a)
        local chin=math.max(0,-y)
        local cheek=math.exp(-((x-.39)^2*8+(y+.24)^2*10))
        local bulge=.089*cheek+.071*chin
        local z=r*cos(a)*(1+bulge+.011*math.sin(3*a))
        if court then
            local ax,ay,az=podScale(double)
            local nose=x-.76*math.max(0,x-.734)
            local px=nose+.096*chin*cheek
            local py=y*(.98+.07*chin)+.038*x
            local pz=r*cos(a)*jaw(x,y)
            -- Shape the free rear of the head only. Leave the eye seats,
            -- cap and the two sides of the articulated mouth seam untouched.
            local free=ramp((-.12-x)/.82)*ramp((.18-y)/.38)
            px=px-.084*free*(1+.47*y)
            py=py+.067*free*(.4+cos(a))*r
            pz=pz*(1+.074*free)
            local color=facePaint(px,py,pz)
            if x>.3 and r>.1 then
                return px*ax,2.369+py*ay,pz*az,color,collarNormal(px,py-.04*px,pz)
            end
            return px*ax,2.369+py*ay,pz*az,color
        end
        local c=facePaint(x,y,z)
        local socket=math.exp(-((x-.59)^2*24+(y-.49)^2*17))
        z=z*(1+.032*cheek-.021*socket)
        local sx,sy,sz=1.052,1.056,1.06
        if double then sx,sy,sz=1.12,.957,1.128 end
        return (x+.064*chin*cheek)*sx,2.369+(y*(.98+.053*chin)+.038*x)*sy,z*sz,c
    end,false,frost)
    if frost then
        -- The first section is a Hermite continuation of the cheek, with the
        -- same position, derivative and colour as the pod at every azimuth.
        local r0=Shape.frostEquator*sin(joinAngle)
        local slope=(Shape.frostJoin-Shape.frostCenter)/r0
        local profile={
            -- Radius in the outer curl, then a folded blue return and the bowl.
            {.969,.554},{1.033,.559},{1.096,.579},{1.168,.624},
            {1.246,.679},{1.326,.721},{1.401,.750},{1.469,.761},
            {1.525,.751},{1.571,.727},{1.604,.687},{1.619,.635},
            {1.615,.581},{1.597,.535},{1.568,.501},{1.526,.468},
            {1.471,.446},{1.404,.417},{1.327,.374},{1.251,.306},
            {1.196,.216},{1.165,.113},{1.151,0}}
        local function color(i,s,d,press,flare,base)
            local sun=ramp(.55+.46*s-.095*d*d)
            -- Keep the cheek wash through the waist. Occlusion is mostly
            -- under the lip, never a dark circular stripe around the whole root.
            local c=mix(base,0x397b9a,.21*(1-sun)*ramp((i-2)/7))
            local rim=mix(0x4d96b4,0x9be0e2,sun)
            c=mix(c,rim,ramp((i-6)/9))
            local arc=math.exp(-((i-16.7)^2*.42+(s-.78)^2*12))
            c=mix(c,0xd1f3ef,(.46+.14*flare)*arc)
            c=mix(c,0x7ecbd8,.31*ramp(-s)*math.exp(-((i-14)^2*.32)))
            local inside=mix(0x5bb6c5,0x2c80a3,sun)
            c=mix(c,inside,ramp((i-18)/3))
            c=mix(c,0xa9e3ec,ramp((-s-.28)/.56)*math.exp(-((i-20)^2*.84))*.63)
            c=mix(c,mix(0x3287ae,0x205e93,sun),ramp((i-20)/4))
            c=mix(c,0x185787,ramp((i-23)/3))
            c=mix(c,0x3387b0,ramp((i-26)/4))
            local seam=press^2*ramp((i-15)/5)*(1-ramp((i-20)/3))
            c=mix(c,mix(0x4a97b1,0x8ed6dc,sun),seam)
            local bounce=math.exp(-((i-24)^2*.39+(s+.59)^2*4+1.4*d*d))
            return mix(c,0x98e3ee,(.44*flare+.27*press+.19*bounce)*ramp((i-21)/6))
        end
        for _,pose in ipairs(lipStates or Shape.frostMouth) do
            local press,flare=pose[4],pose[5] or 0
            skin(pose[3],30,Shape.frostSegments,function(_,a,i)
                if i==0 then return pole(joinAngle,a) end
                local s,d=sin(a),cos(a)
                local x,r
                if i<8 then
                    local t=i/8
                    local dx=profile[1][1]-Shape.frostJoin
                    x=Shape.frostJoin+dx*t
                    r=r0+(profile[1][2]-r0)*ramp(t)-slope*dx*t*(1-t)^2
                else x,r=table.unpack(profile[i-7]) end
                local grow=ramp(i/9)
                local roll=ramp((i-8)/8)
                local fold=ramp((i-13)/9)
                local inner=ramp((i-20)/7)
                local curl=roll*(1-inner)
                -- The collar widens as the cheeks fill. The upper and lower
                -- lips meet vertically, leaving two soft lobes and a curved slit.
                local spread=press*grow*(1-roll)
                local z=r*d*(1+.121*spread-.072*press*roll+.08*flare*roll)
                local upper=1-.062*s*roll
                local pinch=press*(.508*roll+.465*fold)
                local y=r*s*upper*(1-pinch+flare*(.087*roll+.086*fold))
                y=y+Shape.frostLipY(press)*grow+.049*press*fold*(1-4.9*z*z)
                y=y-.014*roll*inner+.012*flare*curl
                x=x+(.029*flare-.091*press)*roll+.036*press*inner
                local crease=math.exp(-((i-21)^2*.36))
                x=x+curl*(.026*s-.021*d*d+.044*press*(s*s-.23)-.081*press*crease)
                local base=facePaint((x-Shape.frostCenter)/Shape.frostEquator,
                    y/Shape.frostRadius,z/Shape.frostEquator)
                return x,2.369+y,z,color(i,s,d,press,flare,base)
            end,true,false)
        end
        return batches
    end
    -- The shallow upper lip rolls over a deeper lower lip. Several rings
    -- continue behind the rim to give the opening a real, shaded interior.
    local bell={
        {.456,0},{.485,.42},{.592,.624},{.676,.629},{.766,.576},{.87,.544},
        {.958,.492},{1.046,.495},{1.14,.53},{1.216,.592},{1.279,.671},
        {1.349,.75},{1.43,.775},{1.50,.746},{1.551,.672},{1.566,.609},
        {1.54,.557},{1.488,.517},{1.407,.484},{1.296,.443},{1.213,.37},
        {1.149,.234},{1.133,.13},{1.13,0}}
    local fillet={[11]=true,[13]=true,[14]=true,[16]=true}
    bell=refine(bell,fillet)
    skin("Bell",#bell-1,36,function(t,a,i)
        local x,r,index=table.unpack(bell[i+1])
        i=index or i
        local roll=ramp((x-1)/.49)
        local inner=ramp((i-13)/4)
        local y=r*sin(a)
        local z=r*cos(a)
        if court then
            local w=double and 1.145 or 1
            local flare=1+.024*roll-.072*inner+.037*roll*(1-inner)*cos(3*a-.44)
            local u=x-.103*roll*y+.029*roll*z-.029*inner+.089*ramp((i-19)/4)
            local v=y*flare+.123*inner-.062*y*y*roll+.026*roll*z
            local vy=.056*x+v
            local vz=z*(.973-.081*y)*flare
            local px,py,pz=u*(double and 1.064 or 1),2.354+vy*w,vz*w
            local c=lipPaint(u,vy-.015,vz,i)
            if i>0 and i<=7 then
                return px,py,pz,c,collarNormal(u,vy-.015-.04*u,vz)
            end
            return px,py,pz,c
        end
        local c=lipPaint(x,y+.053*x-.015,z,i)
        local w=double and 1.061 or 1
        local h=y+.061*inner-.059*y*y*roll+.039*z*roll
        return x*(double and 1.064 or 1)-.063*y+.02*z*roll,2.354+(.053*x+h)*w,z*(.954-.047*y)*w,c
    end)
    -- A mesh includes vertex colours. Sharing these two with Pea would also
    -- copy its cheek, lip and throat colours onto Double.
    if double then
        batches.Pod.source="DoublePod"
        batches.Bell.source="DoubleBell"
    end
    -- Three overlapping sections. The same rounded cross section is reused;
    -- each segment is aimed between two successive points on the stem curve.
    local function segment(name,x0,y0,x1,y1,radius)
        local dx,dy=x1-x0,y1-y0
        local length=sqrt(dx*dx+dy*dy)+.114
        skin(name,8,12,function(t,a,i)
            local r=radius*(double and 1.46 or 1.07)
            if i==0 or i==8 then r=0 elseif i==1 or i==7 then r=r*.84 end
            local y=i==1 and .052 or i==7 and .948 or t
            local c=mix(paint.stemShade,paint.stem,ramp(.54+.41*cos(a)))
            return -r*sin(a),length*(y-.5),r*cos(a),c
        end)
        local b=batches[name]
        b.source=double and "DoubleStalk" or "Stalk"
        b.pitch,b.cx,b.cy=-math.atan(dx/dy),(x0+x1)*.5,(y0+y1)*.5
    end
    if court then
        -- Both ends lie on the local Y axis. A single taper keeps the
        -- silhouette continuous when the actor bends and changes direction.
        skin("Stalk",22,12,function(t,a,i)
            local rim=math.min(1,i/2,(22-i)/2)
            local r=(.188-.079*t+.049*t^6)*sqrt(rim)*(double and 1.32 or 1)
            local bow=-.145*sin(pi*t)-.061*sin(2*pi*t)
            local light=.5+.5*cos(a+.41)
            local flute=cos(5*a+.64*sin(3*t))
            r=r*(1+.033*flute)
            local c=mix(paint.stemShade,paint.stem,.23+.51*light+.26*ramp(t*1.32))
            c=mix(c,paint.stemLight,.42*light^2+.11*light*math.max(0,flute)^2)
            c=mix(c,paint.stemShade,.66*ramp((t-.52)/.37)+.53*(1-t)^3)
            return bow-r*sin(a),.19+1.51*t,r*cos(a),c
        end)
    else
        segment("Stalk",0,.225,-.181,.701,.116)
        segment("StemMid",-.181,.701,-.22,1.131,.115)
        segment("StemTip",-.22,1.131,-.112,1.575,.118)
    end

    -- Four copies of one rolled blade. The individual pivots are animated
    -- independently, while length, pitch and colouring break up the pinwheel.
    -- Each side of a folded lamina has a different exposure. The same
    -- midrib, lateral folds and thin margin drive relief and colour.
    local function lamina(t,a,crown)
        local s=cos(a)
        local d=math.abs(s)
        local top=ramp((sin(a)+.2)/.65)
        local rib=math.exp(-s*s*64)
        local phase=crown and 22*t-5*d-1.8*d*d+.55*sin(6*t)+.43*s or 12*pi*t+.33*s
        local vein=math.max(0,cos(phase))^4*(.37+.63*d)*(1-d^6)*sin(pi*t)
        local rim=d^14
        local fold=.092*rib-.166*d+.201*d^3+.046*vein+.041*s*sin(6*t)
        -- Keep a single readable midrib. The side folds are already in the
        -- silhouette. Broad colour planes survive at the normal play distance.
        local dark=crown and paint.crownShade or 0x205c35
        local middle=crown and paint.crown or 0x56ad3c
        local tip=crown and paint.crownTip or 0x9bda56
        local hilite=crown and paint.vein or 0xb8e877
        local face=ramp(.44+.62*s+.14*sin(5*t))
        local c=mix(dark,middle,.14+.67*top+.19*t)
        c=mix(c,tip,top*ramp((t-.08)/.91)*(.49+.51*face))
        c=mix(c,dark,.72*(1-t)^2+.46*d^16+.39*(1-face)*top)
        local ridge=sin(pi*t)*ramp((s+.04)/.4)*ramp((.98-d)/.24)
        local rimLight=math.max(0,s)^10*ramp((t-.18)/.57)
        c=mix(c,hilite,top*(.73*rib*(1-.55*t)+.31*vein+.23*ridge)+.43*rimLight)
        return fold,c
    end
    local function blade(name,yaw,length,width,lift)
        -- Keep the tear boundary independent of the original leaf pigment.
        local cuts=court and wear>0 and {} or nil
        skin(name,court and 24 or 22,20,function(t,a)
            local across=cos(a)
            if court then
                -- Bias two samples towards the midrib, then bend each row
                -- along a secondary vein. The topology stays closed at the tip.
                across=across*(.41+.59*math.abs(across))
                local fold,c=lamina(t,a,false)
                local side=math.abs(across)
                t=t+.137*sin(pi*t)*side*(.57+.43*side)
                local env=sin(pi*t)^.78*(1.20-.41*t)*(1+.075*sin(13*t+1.4*across))
                local liftTip=ramp((t-.68)/.32)
                local damage=0
                if wear>0 then
                    damage=5.2*math.max(0,1-math.abs(t-.55)*10)*math.max(0,across)^4
                        +3.8*math.max(0,1-math.abs(t-.76)*12)*math.max(0,-across)^4
                    if damage>.94 then
                        c=0xce9644
                        cuts[#batches[name].points+1]=true
                    end
                end
                local bend=env*(.072*sin(a)+fold+.136*across*sin(5*t-.54))
                local x=length*(.996*t-.039*liftTip^2-.017*damage)
                local h=.174+.228*sin(4.3*t)+.389*liftTip^2+bend+.036*sin(8*t)*side
                local z=width*env*(1.097+.077*sin(t*6))*(across*(1-.148*damage)+.171*sin(5*t))
                return x,h*lift,z,c
            end
            local envelope=sin(pi*t)^.70
            local rib=math.exp(-across^2*61)
            local cut=math.exp(-((t-.72)^2)*410)*math.max(0,across)^6
            if wear>0 then
                cut=cut+5.2*math.max(0,1-math.abs(t-.55)*10)*math.max(0,across)^4
                    +3.8*math.max(0,1-math.abs(t-.76)*12)*math.max(0,-across)^4
            end
            local curl=ramp((t-.827)/.173)
            local z=1.07*envelope*width*(across*(1-.146*cut)+.092*sin(t*5.6)*(1-ramp((t-.58)/.20)))
            local x=length*(.905*t-.059*curl^2-.023*cut)
            local arch=.245+.228*sin(t*4.67)-.026*t+.207*curl^2
            local h=arch+envelope*(.093*sin(a)+.044*rib*math.max(0,sin(a))-.079*across^2+.047*across*sin(t*5))
            local _,c=lamina(t,a,false)
            if cut>1.3 then c=0xd5ab43 end
            return x,h*lift,z,c
        end)
        local b=batches[name]
        local rear=name=="LeafRear" or name=="LeafFar"
        local tint=double and (rear and {157,215,247} or {179,235,255})
            or (rear and {224,239,237} or {255,255,255})
        b.source,b.yaw,b.tint,b.cuts="Rosette",yaw,tint,cuts
    end
    local span=double and 1.116 or 1
    blade("Rosette",.63,1.819*span,.607,1)
    blade("LeafLeft",-.814,1.702*span,.59,.877)
    blade("LeafRear",2.303,1.596*span,.523,1.21)
    blade("LeafFar",-2.466,1.527*span,.551,1.275)
    if not double then
        if kind=="Pea" then
            -- The leading edge curves off centre to show the hook from above.
            skin("CrownLeaf",23,20,function(t,a)
                local w=sin(pi*t)^.666
                local roll=-2.24*t^3
                local rib=math.exp(-cos(a)^2*44)
                local x=-.882-1.757*t+.60*t^6
                local y=2.58+.328*sin(t*3.21)-.411*t^4
                local h=w*(.108*sin(a)+.038*rib-.115*cos(a)^2+.093*cos(a)*sin(t*4.28))
                local fold,c=lamina(t,a,true)
                if court then
                    x=-.92-2.02*t+.849*t^6
                    y=2.63+.562*sin(3.47*t)-.55*t^4
                    h=w*(.071*sin(a)+fold+.162*cos(a)*sin(t*5.3))
                end
                return x+h*sin(roll),y+h*cos(roll),-.572*w*cos(a)+.335*t^2-.109*sin(t*4.1),c
            end)
            return batches
        end
        -- Tilted jade-and-ivory cap. Local -X points towards the brim.
        local profile={{0,0},{.84,.002},{.948,.023},{.967,.088},{.97,.148},
            {.962,.18},{.93,.295},{.863,.433},{.74,.565},{.587,.675},{.35,.764},{.12,.792},{0,.798}}
        skin("Cap",#profile-1,40,function(t,a,i)
            local r,h=table.unpack(profile[i+1])
            local u,z=-sin(a)*r,cos(a)*r
            local c=mix(0x92d2b7,0xfffdeb,.44+h)
            local panel=math.cos(6*a)
            if math.cos(3*a+.4)>.12 then c=mix(0x147b65,0x79d355,.5+h*.6+.15*panel) end
            if i<=3 then c=i==3 and 0x75cf90 or 0x195849
            elseif i==4 then c=0xeaffdc
            elseif h<.6 and math.cos(12*a+5*h)>.64 then c=mix(c,0x29934d,.71)
            elseif h>.74 then c=0xb8eb7e end
            return -.22+u*.992,2.846+h+.137*u,z*.937,c
        end)
        skin("Cap",10,24,function(t,a)
            local w=sin(pi*t)^.48
            local z=-.793*cos(a)*w
            local x=-.652-1.024*t
            local y=2.904-.531*t-.116*z*z+.061*w*sin(a)+.062*math.sin(t*4)
            local c=sin(a)<0 and 0x246849 or (math.abs(z)>.51 and 0x87dcb6 or 0xe1f6ed)
            if t>.84 then c=0x6ebc96 end
            return x,y,z,c
        end)
        return batches
    end
    -- A three-point fan with space between the tips in the overhead view.
    for i=-1,1 do
        skin("CrownLeaf",18,20,function(t,a)
            local span=i==0 and 1.591 or 1.421
            local across=-cos(a)
            local w=sin(pi*t)^.71*(1-.21*t)
            local rib=math.exp(-across*across*48)
            -- Tilt each blade so both side and overhead views show the vein.
            local curl=ramp((t-.73)/.27)
            local splay=(i==0 and .66 or -.65*i)*t^1.18
            local twist=(i==1 and -.70 or .73*i+.31)+.19*sin(4*t+i)
            local half=w*(.63+.09*i)*across
            local ribs=math.max(0,cos(26*t-5.4*math.abs(across)))^5*math.abs(across)
            local h=w*(.148*sin(a)+.071*rib-.127*across^2+.026*ribs)
            local z=half*cos(twist)-h*sin(twist)-.058*i+splay
            local y=2.54+.20*i+(.13+.63*i)*t+.16*sin(3.6*t)
                +h*cos(twist)+half*sin(twist)+(.17*i+.045)*curl
            local fold,c=lamina(t,a,true)
            c=mix(c,paint.crownShade,.071*(1-i))
            if court then
                -- Different tip heights and side sweep keep three separate
                -- peaks visible from the overhead match camera.
                span=i==0 and 2.04 or (i==1 and 1.91 or 1.86)
                h=w*(.081*sin(a)+fold+.117*across*sin(5*t+i))
                local sweep=i==0 and .82 or (i==1 and -.841 or .024)
                local lift=.294*sin(t*3.17)+(.055+.67*i)*t+.171*i-.04-.093*t^4
                z=.86*half*cos(twist)-h*sin(twist)+sweep*t^1.18
                y=2.58+lift+h*cos(twist)+.81*half*sin(twist)+(.19*i-.026)*curl
                return -.88-span*t-.066*w*across*i+.031*curl,y,z,c
            end
            return -.795-span*t-.105*w*across*i+.108*curl,y,z,c
        end)
    end
    return batches
end

local keep={CapButton=true,CapBadge=true,Root=true,Eye=true,Glint=true,Brow=true,BrowTip=true,Freckle=true,
    Chip=true,Split=true,Socket=true,Pupil=true,Smile=true,Dimple=true,SmileCrease=true,Calyx=true}
function Shape.replaces(name) return not keep[name] end
return Shape
