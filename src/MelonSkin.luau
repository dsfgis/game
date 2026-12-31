-- Closed, vertex-painted fruit surfaces in local space. No uploaded textures.
local sin,cos,pi,abs=math.sin,math.cos,math.pi,math.abs
local function mesh()
    local t={points={},faces={}}
    local function point(x,y,z,c)
        t.points[#t.points+1]={x,y,z,c}
        return #t.points
    end
    local function quad(a,b,c,d)
        t.faces[#t.faces+1]={a,b,c}
        t.faces[#t.faces+1]={a,c,d}
    end
    return t,point,quad
end
local function mix(lo,hi,t)
    local function channel(n)
        local a,b=math.floor(lo/n)%256,math.floor(hi/n)%256
        return math.floor(a+(b-a)*t+.5)
    end
    return channel(65536)*65536+channel(256)*256+channel(1)
end
local function smooth(t)
    t=math.max(0,math.min(1,t))
    return t*t*(3-2*t)
end
local function rind(y,x,z,pattern,face)
    local h=y+.083*z-.055*x
    local base=mix(0x238649,0x9be341,smooth((h+1)/1.14))
    base=mix(base,0xbded55,smooth((h-.09)/.91))
    local dark=mix(0x10513f,0x23853d,smooth((h+.61)/1.45))
    local edge=mix(base,0x78ca35,.59*smooth((pattern+.57)/.69))
    local band=mix(edge,dark,smooth((pattern+.022)/.36))
    -- Break up the two edges of each stripe differently, following its
    -- growing direction around the fruit. Keep the face peach and lime.
    local fleck=smooth(.47+.43*sin(9*x-6*z+3*y)+.18*sin(17*z-4*x))
    band=mix(band,0x0e6441,.46*smooth((pattern-.49)*2.4)*fleck)
    band=mix(band,0xe0f969,(.26+.29*fleck)*smooth((h+.66)/1.44)*math.exp(-((pattern+.37)^2*12)))
    return mix(band,base,face)
end
-- The torso and the open rind share the same equator. A continuous
-- profile turns over the pale pith into the deep red launch cavity.
local function paintedMelon(body,open)
    local out,point,quad=mesh()
    local n=body and 56 or 64
    local prev
    local function ring(h,r,paint)
        local row={}
        local cap=r<.00001
        for i=0,n-1 do
            if cap and i>0 then row[i]=row[0] else
                local a=i*2*pi/n
                local ca,sa=cos(a),sin(a)
                local u,v=ca*r,sa*r
                local bend=sin(3*a+4*h)+.24*sin(9*a-5*h)
                local path=body and 12.26*h+r*(.91*bend+.93*cos(2*a+.38)+.19*sin(11*a+7*h))
                    or 8*a+.53*sin(6*h+2*a)+.34*sin(12*h+3*a)
                local fork=math.max(0,cos(3*a+5*h))^5
                local f=cos(path)+.46*fork*cos(2*path+.62)+.13*sin(6*a-19*h)
                -- Keep the profile ripple (f) independent of the painted stripes.
                local x,y,z=u,h,v
                if not body then x,y,z=h,u,v end
                local wave=body and 10.48*h+r*(.75*sin(3*a+3*h)+.81*cos(2*a+.36)+.15*sin(7*a+5*h))+.27
                    or 8*a+.46*sin(6*h+2*a)+.19*sin(11*h+3*a)
                if body then
                    -- Curve the stripes over the dome. Keep the far pole
                    -- single-valued where all longitudes share one vertex.
                    wave=wave+1.64*smooth((h-.48)/.47)+r*1.64*smooth((h-.24)/.6)*cos(4*a+.5*h)
                end
                local mottling=sin(13*a+9*h+.64*sin(7*a))*sin(15*h-5*a)
                wave=wave+.21*r*mottling+.11*r*sin(12*a-4*h)
                local mark=cos(wave)+r*(.57*fork*cos(2*wave+.44)+.21*mottling)
                local face=body and .91*smooth((x-.29)/.51)*smooth((.83-abs(y))/.53) or 0
                local c=rind(y,x,z,mark,face)
                local side=math.exp(-((x+.42)^2*7.4+(y-.72+.245*x)^2*63))
                local spot=math.exp(-((x-.056)^2*69+(y-.80)^2*92))
                c=mix(c,0xd6ed7b,.49*side+.53*spot+.13*r*math.max(0,mottling)^3)
                if body then
                    local socket=math.exp(-((x-.84)^2*17+(y-.30)^2*15+(abs(z)-.42)^2*11))
                    c=mix(c,0x236735,.55*socket+.34*smooth((-x-.68)/.30))
                    c=mix(c,0x0e6d49,.28*(1-smooth((y+.52+.052*sin(5*a))/.19)))
                    if y>.7 then
                        -- A curved band of light rides across the rind. Fade
                        -- the mottling before the rings converge at the pole.
                        local cap=mix(0x6cba3c,0xb3e845,smooth(.54+.52*z+.43*x))
                        c=mix(c,cap,.38*smooth((y-.79)/.20))
                        local arc=abs(z)-.38+.275*x+.94*(x+.18)^2
                        local stroke=smooth(1.63-(arc/.093)^2-((x+.25)/.30)^2)
                        local dab=smooth(1.5-((abs(z)-.235)/.072)^2-((x-.105)/.071)^2)
                        c=mix(c,0xe9fb8f,.78*stroke+.67*dab)
                    end
                    local cheek=math.exp(-((x-.83)^2*16+(y+.021)^2*28+(abs(z)-.547)^2*25))
                    c=mix(c,0xffb33f,.53*cheek)
                    c=mix(c,0x104f37,.34*smooth((-y-.51+.067*cos(4*a))/.165))
                else
                    local brush=smooth(1.53-((abs(z)-.515+.45*x*x)/.115)^2-((x+.17)/.46)^2)
                    c=mix(c,0xeaff95,.82*brush*smooth((y-.33)/.34))
                    c=mix(c,0x378237,smooth((abs(h)-.86)/.13))
                    c=mix(c,0x165235,.57*smooth((-y-.26)/.39))
                end
                if open and h>.66 then c=mix(c,0x5eac36,smooth((h-.66)/.31)*.84) end
                if paint then c=mix(paint,0xffd0a3,.064*math.max(0,cos(a*8+7*h))*math.max(0,r-.19)) end
                local across=1+r*r*(.021*f-.008*math.max(0,mark))
                if body then across=across*(1-.049*y*r+.021*r*sin(3*a+2*y)) end
                local py=body and y or y*across
                if open and h>.52 then py=py+(h-.52)*(.021*sin(3*a)+.009*sin(8*a))*r end
                row[i]=point(body and x*across or x,py,z*across,c)
            end
        end
        if prev then
            for i=0,n-1 do
                local j=(i+1)%n
                local a,b,c,d=prev[i],row[i],row[j],prev[j]
                if not body then b,d=d,b end
                if a~=b and b~=c then out.faces[#out.faces+1]={a,b,c} end
                if c~=d and d~=a then out.faces[#out.faces+1]={a,c,d} end
            end
        end
        prev=row
    end
    local bands=open and 18 or body and 34 or 24
    for j=0,bands do
        local latitude=-pi*.5+(open and 2.077 or pi)*j/bands
        local h,r=sin(latitude),math.max(0,cos(latitude))^(body and .83 or .974)
        ring(h,r)
    end
    if open then
        for _,row in ipairs({
            {.595,.862},{.688,.836},{.802,.853},{.9,.916},{.955,.939,0x76b944},
            {.99,.918,0xb6de68},{1,.875,0xedf5ad},{.991,.79,0xfff4cc},
            {.966,.749,0xff9773},{.933,.727,0xfe465a},{.902,.639,0xf62f4b},
            {.879,.551,0xe42444},{.838,.51,0xbe1838},{.748,.483,0x911539},
            {.608,.398,0x69112f},{.559,.28,0x531332},{.54,0,0x441127}
        }) do ring(row[1],row[2],row[3]) end
    end
    return out
end

-- Use the same arc for all three layers of the cut. Each pip is a closed
-- teardrop with its back embedded into the flesh, visible on either face.
local function juicySlice()
    local t,point,quad=mesh()
    local n=24
    local rims={}
    for _,side in ipairs({1,-1}) do
        local prev
        local top={}
        local core=point(0,.49,.183*side,0xff5365)
        for k,p in ipairs({{.28,0xff485d,.184},{.51,0xf93650,.187},{.685,0xff6971,.183},
            {.735,0xffb29a,.181},{.765,0xfff5d1,.18},{.842,0xe5f1a3,.18},
            {.881,0x95d34c,.177},{.953,0x5ba843,.164},{1,0x36883e,.127}}) do
            local row={}
            for i=0,n do
                local a=pi*i/n
                local c=p[2]
                if k<4 then
                    c=mix(c,0xe82343,.11*math.max(0,cos(6*a+.3*k)))
                    c=mix(c,0xffb7a4,.39*math.exp(-((a-.836)^2*29+(k-1.9)^2)))
                elseif k>=7 then c=mix(c,0xa4d64e,.42*math.max(0,cos(9*a))) end
                row[i]=point(p[1]*cos(a),.49-p[1]*sin(a),side*p[3],c)
                if i>0 then
                    if not prev then
                        t.faces[#t.faces+1]=side==1 and {core,row[i],row[i-1]} or {core,row[i-1],row[i]}
                    elseif side==1 then quad(prev[i-1],prev[i],row[i],row[i-1])
                    else quad(prev[i-1],row[i-1],row[i],prev[i]) end
                end
            end
            top[k],top[-k]=row[0],row[n]
            prev=row
        end
        top[0]=core
        rims[side]={arc=prev,top=top}
        for i=1,5 do
            local a=i*pi/6+.041*sin(i*7)
            local radius=.488+.065*cos(i*11+side)
            local x,y=radius*cos(a),.49-radius*sin(a)
            local hi=point(x-.067*cos(a),y+.067*sin(a),side*.185,0x64313b)
            local lo=point(x+.051*cos(a),y-.051*sin(a),side*.185,0x341929)
            local row={}
            for j=1,6 do
                local v=pi*j/3
                row[j]=point(x+.04*sin(a)*cos(v),y+.04*cos(a)*cos(v),side*.185+.025*sin(v),
                    j==2 and 0x683838 or 0x251629)
            end
            for j=1,6 do
                local k=j%6+1
                t.faces[#t.faces+1]={hi,row[k],row[j]}
                t.faces[#t.faces+1]={lo,row[j],row[k]}
            end
        end
    end
    local a,b=rims[1],rims[-1]
    for i=1,n do quad(a.arc[i-1],a.arc[i],b.arc[i],b.arc[i-1]) end
    for i=-8,9 do quad(a.top[i-1],a.top[i],b.top[i],b.top[i-1]) end
    return t
end

local function stripes(body)
    local t,point,quad=mesh()
    local n,m=72,body and 52 or 26
    local function ring(j,i) return j*n+(i%n)+1 end
    for j=0,m do
        local lat=(j/m-.5)*pi
        local h=sin(lat)
        local radius=math.max(.001,cos(lat))^(body and .72 or 1)
        for i=0,n-1 do
            local a=i*2*pi/n
            local f=body and cos(12.8*h+.46*sin(3*a+7*h)+.19*sin(10*a-6*h))
                or cos(a*9+.38*sin(h*9+a*3)+.16*sin(23*h))
            local ridge=f>.46
            local r=radius*(1+.011*f)
            local x,y,z
            local color
            if body then
                x,y,z=r*cos(a),h,r*sin(a)
                local fade=math.min(1,math.max(0,(x-.38)*3.6))*math.max(0,1-h*h*3.7)
                local band=math.min(1,math.max(0,(f-.13)*1.8))*(1-.66*fade)
                local sunlight=math.min(1,math.max(0,(h+.86)*.59))
                local flesh=mix(0x8fbe38,0xd4ef55,sunlight)
                color=mix(flesh,mix(0x4d812b,0x8ebc3d,sunlight),band)
            else
                x,y,z=h,r*cos(a),r*sin(a)
                color=abs(h)>.98 and 0x448331 or ridge and (y>0 and 0x328836 or 0x226d32)
                    or f>-.06 and 0x5eae32 or y>.12 and 0xb7e84d or 0x8bc639
            end
            point(x,y,z,color)
            if j>0 and i>0 then
                local a0,b,c,d=ring(j-1,i-1),ring(j-1,i),ring(j,i),ring(j,i-1)
                if body then quad(a0,d,c,b) else quad(a0,b,c,d) end
            end
        end
        if j>0 then
            local a,b,c,d=ring(j-1,n-1),ring(j-1,0),ring(j,0),ring(j,n-1)
            if body then quad(a,d,c,b) else quad(a,b,c,d) end
        end
    end
    return t
end
local function slice()
    local t,point,quad=mesh()
    local n=28
    local edge={}
    for _,side in ipairs({-1,1}) do
        local prev
        for k,p in ipairs({{.001,0xff9080},{.72,0xff4654},{.76,0xff5961},{.81,0xffedbd},
            {.88,0xe1f593},{.9,0x8cc73c},{1,0x267334}}) do
            local row={}
            for i=0,n do
                local a=pi*i/n
                local c=p[2]
                row[i]=point(p[1]*cos(a),.5-p[1]*sin(a),side*.18,c)
                if i>0 and prev then
                    if side==1 then quad(prev[i-1],prev[i],row[i],row[i-1])
                    else quad(prev[i-1],row[i-1],row[i],prev[i]) end
                end
            end
            prev=row
        end
        edge[side]=prev
    end
    for i=1,n do quad(edge[1][i-1],edge[1][i],edge[-1][i],edge[-1][i-1]) end
    quad(edge[1][n],edge[1][0],edge[-1][0],edge[-1][n])
    for _,side in ipairs({-1,1}) do
        for i=1,5 do
            local a=i*pi/6
            local radius=.55
            local x,y=radius*cos(a),.51-radius*sin(a)
            local z=side*.185
            local p,q=point(x-.045,y,z,0x492633),point(x,y+.081,z,0x402335)
            local r,s=point(x+.045,y,z,0x402335),point(x,y-.058,z,0x251923)
            if side==1 then quad(p,s,r,q) else quad(p,q,r,s) end
        end
    end
    return t
end
-- Revolve the outside of a rind through its cream lip into a concave red bowl.
local function basket(court)
    local t,point,quad=mesh()
    local last
    local n=court and 40 or 52
    for layer,p in ipairs({
        {.001,-.5,0x405f21},{.48,-.46,0x496923},{.75,-.35,0x537722},
        {.91,-.15,0x668922},{.995,.12,0x7b9b25},{1,.245,0x769326},
        {.994,.28,0x476321},{.976,.315,0xffec98},{.929,.326,0xfff6ab},
        {.9,.304,0xffe482},{.878,.27,0xab482b},{.858,.17,0xd44e32},
        {.79,-.06,0xe45f3f},{.58,-.24,0xad3028},{.001,-.31,0x9e3124}
    }) do
        local row={}
        for i=0,n-1 do
            local a=i*2*pi/n
            local radius,y,c=p[1],p[2],p[3]
            if court then
                local stripe=cos(10*a+1.28*sin(y*5+2*a)+.21*sin(21*a))
                if layer<=7 then
                    local band=cos(8*a+.73*sin(y*4+2*a))
                    c=mix(rind(y*1.2-.23,cos(a),sin(a),band,0),0x519635,.17)
                    if layer==7 then c=mix(c,0x19452d,.75+.19*cos(3*a+.3)) end
                    radius=radius*(1+.013*stripe)
                elseif layer<=10 then c=layer==8 and 0xdcf39d or layer==9 and 0xfff4c5 or 0xffdbac
                else c=mix(0x871835,0xfa5161,smooth((y+.28)/.6)) end
                y=y+.021*radius*sin(3*a+.3)+.008*radius*cos(a*6)
            end
            row[i]=point(radius*cos(a),y,radius*sin(a),c)
        end
        if last then
            for i=0,n-1 do
                local j=(i+1)%n
                quad(last[i],row[i],row[j],last[j])
            end
        end
        if court and p[1]==.001 then
            for i=1,n-2 do
                t.faces[#t.faces+1]=last and {row[0],row[i+1],row[i]} or {row[0],row[i],row[i+1]}
            end
        end
        last=row
    end
    return t
end
-- Two and a half turns with the ends drawn into the two sockets.
local function coil()
    local t,point,quad=mesh()
    local last
    local n=12
    for j=0,84 do
        local f=j/84
        local a=5*pi*f
        local r=.197*math.min(1,f*12,(1-f)*12)
        local row={}
        for i=0,n-1 do
            local v=2*pi*i/n
            local rho=r+.068*cos(v)
            row[i]=point(rho*cos(a),rho*sin(a),1.31*(f-.5)+.068*sin(v),
                cos(v)>.3 and 0xebce68 or cos(v)>-.57 and 0xd0ac4c or 0x947434)
        end
        if last then
            for i=0,n-1 do
                local k=(i+1)%n
                quad(last[i],row[i],row[k],last[k])
            end
        end
        last=row
    end
    return t
end
-- Tapered chipped wedge with distinct rind, pith and cut flesh.
local function shard()
    local t,point,quad=mesh()
    local prev
    for _,p in ipairs({{0,.51,0x348631},{.14,.5,0x72bf33},{.19,.47,0xffeda3},
        {.25,.43,0xffae75},{.31,.41,0xf13d4f},{.97,.073,0xff7770}}) do
        local y,w,c=p[1],p[2],p[3]
        local dx=y*.18
        local row={point(dx-w,y,-.27,c),point(dx+w,y,-.21,c),
            point(dx+.83*w,y,.23,c),point(dx-.81*w,y,.25,c)}
        if prev then
            for i=1,4 do
                local j=i%4+1
                quad(prev[i],row[i],row[j],prev[j])
            end
        else quad(row[1],row[2],row[3],row[4]) end
        prev=row
    end
    quad(prev[4],prev[3],prev[2],prev[1])
    return t
end
-- Closed, curled blade with a raised rib. One part is reused for all six leaves.
-- The spring passes through two small five-lobed sockets. Their axes are
-- local Z so the leaves stay attached while the distance changes.
local function socket()
    local t,point,quad=mesh()
    local last
    local n=40
    for j=0,12 do
        local row={}
        local u=j/12
        for k=0,n-1 do
            if k>0 and (j==0 or j==12) then row[k]=row[0] else
                local a=2*pi*k/n
                local lobe=(.5+.5*cos(5*a+.74*u))^1.4
                local r=sin(pi*u)^.8*(.36+.149*lobe+.05*u)
                local c=mix(0x287639,0xb4e433,.17+.37*lobe+.42*u)
                c=mix(c,0xdad765,.74*lobe^3*smooth(3*u))
                row[k]=point(r*cos(a),r*sin(a),u-.5+.154*lobe*sin(pi*u),c)
            end
        end
        if last then
            for k=0,n-1 do
                local i=(k+1)%n
                if j>1 then t.faces[#t.faces+1]={last[k],last[i],row[i]} end
                if j<12 then t.faces[#t.faces+1]={last[k],row[i],row[k]} end
            end
        end
        last=row
    end
    return t
end
local function blade(court)
    local t,point,quad=mesh()
    local last
    for j=0,20 do
        local u=j/20
        local row={}
        local width=math.max(.001,sin(pi*u))^.76
        for k=0,15 do
            local a=k*pi/8
            local cross=cos(a)
            local rib=math.exp(-cross^2*42)
            local y=.17*sin(5*u)+.25*u^6+width*(.114*sin(a)-.12*cross^2+.063*rib)
            local c=mix(0x388e45,0x85c94a,.45+.32*sin(a)+.17*u)
            c=mix(c,0xd8df60,.75*rib*(1-u))
            c=mix(c,0x20583a,.38*math.max(0,cos(21*u-6*abs(cross)))^5*abs(cross))
            local veins=math.max(0,cos(17*u-5*abs(cross)))^5
            y=y+.116*u^5+.052*width*cross*sin(6*u)+.036*width*veins*abs(cross)
            c=mix(c,0x89d843,.28*math.max(0,sin(a)))
            c=mix(c,0xbdee65,.39*veins*abs(cross))
            if court then
                local side=abs(cross)
                local sun=smooth(.4+1.4*sin(a))
                local stripe=side*math.max(0,cos(21*u-4*side-2.2*side^2))^4
                y=.19*sin(4.72*u)+.39*u^6+width*(.071*sin(a)+.063*rib
                    -.18*side+.162*side^3+.046*stripe+.12*cross*sin(5.9*u))
                c=mix(0x17663c,0x82d535,smooth(.29*sun+.38*u+.23*cross+.18))
                c=mix(c,0xd6f24b,.54*side^12+sun*(.69*rib*(1-u)+.32*stripe)+.35*u^4)
                c=mix(c,0x10593e,.43*(1-sun)+.69*(1-u)^2+.31*smooth(-2.2*cross))
                c=mix(c,0xdffe65,sun*(.43*stripe+.3*side^14))
                c=mix(c,0x104e37,side^23*(.62+.21*sin(5*u+cross))+.16*(1-sun))
                c=mix(c,0xe2f676,sun*(.45*side^4*(1-side^12)+.4*rib)*(1-u*u))
                y=y+width*(.048*stripe-.053*side+.046*sin(7*u)*cross)
            end
            row[k]=point(u-.5,y,width*(.5*cross+.067*sin(6*u)),c)
        end
        if last then
            for k=0,15 do
                local nextIndex=(k+1)%16
                quad(last[k],row[k],row[nextIndex],last[nextIndex])
            end
        end
        if j==0 or j==20 then
            for k=1,14 do
                t.faces[#t.faces+1]=j==0 and {row[0],row[k],row[k+1]} or {row[0],row[k+1],row[k]}
            end
        end
        last=row
    end
    return t
end
return function(name,court)
    if court then
        if name=="Socket" then return socket() end
        if name=="Rind" then return paintedMelon(true,false) end
        if name=="Bloom" then return paintedMelon(true,true) end
        if name=="Striped" then return paintedMelon(false,false) end
        if name=="Crescent" then return juicySlice() end
    end
    if name=="Blade" then return blade(court) end
    if name=="Shard" then return shard() end
    if name=="Basket" then return basket(court) end
    if name=="Coil" then return coil() end
    if name=="Crescent" then return slice() end
    return stripes(name=="Rind")
end
