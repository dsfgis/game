-- Hand-authored lofts, botanical folds and faceted ice. Each batch moves as one joint.
-- In head space the gaze is +X, the crown is +Y and the near cheek is +Z.
local Skin={}
local pi,sin,cos,sqrt,abs,exp=math.pi,math.sin,math.cos,math.sqrt,math.abs,math.exp
local min,max,floor=math.min,math.max,math.floor
local function unit(x) return min(1,max(0,x)) end
local function ramp(x) x=unit(x) return x*x*(3-2*x) end
local function mix(a,b,t)
    if t<=0 then return a end
    if t>=1 then return b end
    local s=1-t
    return floor(floor(a/65536)*s+floor(b/65536)*t+.5)*65536
        +floor((floor(a/256)%256)*s+(floor(b/256)%256)*t+.5)*256
        +floor(a%256*s+b%256*t+.5)
end
local function tint(a,b,c,t)
    return mix(mix(a,b,ramp((t+.04)*1.46)),c,.91*ramp((t-.51)*1.91))
end
local function normalize(x,y,z)
    local d=sqrt(x*x+y*y+z*z)
    if d<1e-12 then return 0,1,0 end
    return x/d,y/d,z/d
end
local function cross(ax,ay,az,bx,by,bz)
    return ay*bz-az*by,az*bx-ax*bz,ax*by-ay*bx
end
local function vertex(b,x,y,z,c)
    local a=b.points
    a[#a+1]={x,y,z,c,0,0,0}
    return #a
end
local function normal(v,x,y,z)
    v[5],v[6],v[7]=v[5]+x,v[6]+y,v[7]+z
end
local function triangle(b,i,j,k)
    local p=b.points
    local a,d,e=p[i],p[j],p[k]
    local x,y,z=cross(d[1]-a[1],d[2]-a[2],d[3]-a[3],e[1]-a[1],e[2]-a[2],e[3]-a[3])
    if x*x+y*y+z*z<1e-18 then return end
    normal(a,x,y,z) normal(d,x,y,z) normal(e,x,y,z)
    b.faces[#b.faces+1]={i,j,k}
end
-- All strips meet at a single vertex at either pole. Adjacent rings share shading.
local function form(b,n,m,point)
    local last
    for i=0,n do
        local row={}
        for j=1,m do
            if j>1 and (i==0 or i==n) then row[j]=row[1]
            else row[j]=vertex(b,point(i/n,(j-1)*2*pi/m,i,j)) end
        end
        if last then
            for j=1,m do
                local k=j%m+1
                if i<n then triangle(b,last[j],row[j],row[k]) end
                if i>1 then triangle(b,last[j],row[k],last[k]) end
            end
        end
        last=row
    end
end
local function curve(a,b,c,d,t)
    return b+.5*t*(c-a+t*(2*a-5*b+4*c-d+t*(3*(b-c)+d-a)))
end
local function path(p,u)
    local k=unit(u)*(#p-1)
    local i=min(#p-1,1+floor(k))
    local a,b,c,d=p[max(1,i-1)],p[i],p[i+1],p[min(#p,i+2)]
    local t=k-i+1
    return curve(a[1],b[1],c[1],d[1],t),curve(a[2],b[2],c[2],d[2],t),
        curve(a[3],b[3],c[3],d[3],t),max(.001,curve(a[4],b[4],c[4],d[4],t)),
        max(.001,curve(a[5] or a[4],b[5] or b[4],c[5] or c[4],d[5] or d[4],t))
end
local Y,Z,X={0,1,0},{0,0,1},{1,0,0}
-- A guided section across a curved stem. The first radius points toward guide.
local function sweep(b,p,guide,n,m,paint)
    local x,y,z,dx,dy,dz,bx,by,bz,r,w
    form(b,n,m,function(t,a,i,j)
        if j==1 then
            x,y,z,r,w=path(p,t)
            local ox,oy,oz=path(p,t-.002)
            local tx,ty,tz=path(p,t+.002)
            tx,ty,tz=normalize(tx-ox,ty-oy,tz-oz)
            bx,by,bz=normalize(cross(tx,ty,tz,guide[1],guide[2],guide[3]))
            dx,dy,dz=cross(bx,by,bz,tx,ty,tz)
        end
        local f,g=sin(a),cos(a)
        local h,l=f*r,g*w
        local col
        if type(paint)=="number" then col=paint
        else
            local hh,ll
            col,hh,ll=paint(t,f,g,h,l,a)
            h,l=hh or h,ll or l
        end
        if i==0 or i==n then h,l=0,0 end
        return x+h*dx+l*bx,y+h*dy+l*by,z+h*dz+l*bz,col
    end)
end
local function tube(b,p,guide,n,m,low,high)
    sweep(b,p,guide,n,m,function(t,f,g)
        return mix(low,high,.25+.55*f+.17*t+.08*g)
    end)
end
local function oval(b,x,y,z,rx,ry,rz,c,d,n,m,tilt,yaw,power)
    local u,v=cos(tilt or 0),sin(tilt or 0)
    local l,k=cos(yaw or 0),sin(yaw or 0)
    local function bevel(t) return t>=0 and t^power or -(-t)^power end
    form(b,n or 7,m or 12,function(t,a)
        local sy,sr=-cos(t*pi),sin(t*pi)
        local sx,sz=cos(a)*sr,sin(a)*sr
        if power then sx,sy,sz=bevel(sx),bevel(sy),bevel(sz) end
        local xx,yy=sx*rx*u-sy*ry*v,sx*rx*v+sy*ry*u
        local col=d and mix(c,d,.407+.556*sy-.09*sx) or c
        return x+xx*l+sz*rz*k,y+yy,z-xx*k+sz*rz*l,col
    end)
end
local green={0x205837,0x5bb93b,0xcce952}
local deep={0x16452b,0x338941,0x7acd44}
local sun={0x52762b,0x9fca38,0xe9ee75}
local red={0x8f2926,0xe6552e,0xffb243}
local function blade(b,p,axis,pal,twist,n,m)
    sweep(b,p,axis,n or 13,m or 16,function(t,f,g,h,w)
        local side=abs(g)
        local ridge=exp(-g*g*52)
        local rib=max(0,cos(26*t-5.2*side))^6*side
        local tooth=sin(25*t+2*g)*side^5
        if b.botanical then
            -- Broad folded fronds with a narrow light edge and a darker reverse.
            local sun=ramp(.41+.94*f)
            local v=sin(t*pi)
            local vein=max(0,cos(21*t-4.7*side-1.67*side*side))^4*side
            local col=tint(pal[1],pal[2],pal[3],.187+.39*t+.237*sun+.094*g)
            col=mix(col,0x8e1b29,.33*(1-sun)+.55*(1-t)^2+.14*side)
            col=mix(col,pal[3],.46*side^12+sun*(.56*ridge*(1-.63*t)+.36*vein)+.22*t^4)
            local curl=side^22*(.55+.26*sin(5.47*t+g))
            col=mix(col,0x7b1e30,curl+.21*vein*(1-sun))
            col=mix(col,0xffca50,sun*(.57*ridge*(1-t)+.49*vein*v+.28*side^5*(1-curl)))
            h=.65*h+v*(.064*ridge-.136*side+.103*side^3+.029*vein+.089*g*sin(5*t))
            return col,h,w*(1+.054*tooth+.12*(.5-t))
        end
        local col=tint(pal[1],pal[2],pal[3],.16+.51*t+.19*f+.075*g+.07*rib)
        col=mix(col,pal[3],(.72*ridge+.21*rib)*unit(f*3)*(1-.58*t))
        col=mix(col,pal[1],.19*exp(-((side-.354)*10)^2)*unit(f*2))
        col=mix(col,pal[1],.34*side^9)
        h=h+abs(w)*(-.263*side+(twist or 0)*g*sin(4*t)+.044*tooth+.046*rib)
        if f>0 then h=h*(1+.11*ridge) end
        return col,h,w*(1+.049*tooth)
    end)
end
local function foot(b,k)
    local count=k=="Corn" and 7 or k=="Leaf" and 6 or 4
    local scale=k=="Loop" and .769 or k=="Torch" and 1.024 or 1
    for j=1,count do
        local a=2*pi*(j-.5)/count+.087*sin(j*4)
        local l=scale*(1.424+.13*sin(6.94*j))
        local w=scale*(count==4 and .69 or .57)
        local function pt(t,y,r,s,offset)
            local u=a+(offset or 0)
            return {l*t*cos(u),y,l*t*sin(u),r,w*s}
        end
        local main=j%2==1
        local palette=k=="Torch" and red or k=="Corn" and (main and green or sun) or (main and green or deep)
        local curl=k=="Corn" and .378 or k=="Leaf" and .228 or k=="Torch" and .127 or .165
        if b.botanical then
            curl=main and .355 or .237
            palette=main and {0x90272b,0xf95c22,0xffc23e} or {0x8e1f29,0xe5421e,0xff9f28}
        end
        local c=main and 1 or -1
        blade(b,{pt(-.086,.175,0,0),pt(.28,.342,.156,.658),pt(.581,.331,.204,.967,c*.035),
            pt(.835,.219,.144,.799,c*.095),pt(.992,.179,.075,.395,c*.191),pt(1.09,curl+.048,0,0,c*.247)},Y,palette,.114*c,18,20)
    end
end
local function highlight(b,x,y,z,w,h,roll)
    oval(b,x,y,z,w,h,.029,0xfffcd6,0xfffefa,5,9,roll)
end
-- Rounded eyelids and a second reflection keep both eyes readable in the overhead view.
local function eyes(b,x,y,z,r,opt)
    opt=opt or {}
    for _,s in ipairs({1,-1}) do
        local f=(s==1 and opt.squint) and .68 or 1
        local yaw=-s*(opt.yaw or .338)
        local size=r*(opt.white and .577 or 1)
        local function layer(key,d,u,v,w,h,l,col,lit,n,m)
            local q=r*d
            oval(key,x+q*cos(yaw),y+u*r,s*z+s*v*r-q*sin(yaw),w*r,h*r*f,l*r,col,lit,n,m,.144,yaw)
        end
        if opt.white then
            layer(b,-.047,0,0,.21,.399,.318,0x487037,0x729141,9,16)
            layer(b,0,0,0,.192,.35,.286,0xffeca9,0xffffec,10,16)
        else
            layer(b,-.016,-.009,0,.137,.307,.23,opt.rim or 0x567239,opt.rim or 0x567239,9,16)
        end
        local p=opt.white and .172 or .016
        local g=size/r
        layer(b,p,0,0,.134*g,.28*g,.194*g,0x413045,0x121129,10,16)
        layer(b,p+.029*g,.024*g,0,.124*g,.208*g,.176*g,0x221832,0x161023,7,12)
        layer(b,p+.136*g,.109*g,-.055*g,.04*g,.088*g,.064*g,0xfffef5,0xffffff,6,10)
        layer(b,p+.13*g,-.081*g,.057*g,.019*g,.033*g,.031*g,0xaeddfa,0xecfff7,5,8)
    end
end
local function mouth(b,x,y,w,smile,r,colour)
    local p={}
    for i=-3,3 do
        local t=i/3
        p[#p+1]={x-w*w*.435*t*t,y+smile*t*t,w*t,r*(1-.77*t*t)}
    end
    tube(b,p,X,17,7,colour or 0x3e2823,colour or 0x543129)
end
-- A rolled lip continuing down the inside of the snout.
local function bell(b,x,y,r,base,lip,throat)
    local p={{-.865,.018,base},{-.79,.49,base},{-.48,.613,base},{-.246,.709,base},
        {-.074,.908,base},{.044,.992,lip},{.176,1,lip},{.254,.933,lip},
        {.283,.809,lip},{.25,.741,throat},{.172,.685,throat},{.056,.644,0x142038},{-.368,.51,0x15122a},{-.396,0,0x151029}}
    form(b,#p-1,32,function(t,a,i)
        local f,g=sin(a),cos(a)
        local q=p[i+1]
        local c=mix(q[3],i<9 and 0xe7fffa or 0x63aab9,max(0,f*.39-g*.12))
        c=mix(c,0x132535,i<9 and max(0,-f)*.22 or 0)
        return x+r*q[1],y+r*q[2]*f,r*q[2]*g,c
    end)
end
-- The head looks along local +X. Attach a full rosette to the rear
-- hemisphere, using true azimuth around X for depth as well as height.
Skin.frostCut={}
for i=1,8 do
    local angle=.181+(i-1)*pi/4
    local major=i%2==1
    local reach=major and 1.56 or 1.409
    local root=.466
    local c,s=cos(angle),sin(angle)
    Skin.frostCut[i]={-.964,root*c,root*s,major and -1.928 or -1.717,
        reach*c,reach*s,major and .431 or .366,major and .193 or .164,
        .111*sin(angle*3)+.034*cos(5*angle),angle}
end
-- Independent hinges share a grounded base. Use the same keys for the
-- temporary renderer so that loading a baked rig never resets a pose.
Skin.frostLeaves={
    {"foot","FrostLeaves",-1,false,"LeafRear"},{"footRight","FrostLeafRight",1,false,"Rosette"},
    {"rearLeft","FrostLeafBackL",-1,true,"LeafFar"},{"rearRight","FrostLeafBackR",1,true,"LeafLeft"}}
-- Latitude above the firing axis and equal longitudes on either side.
Skin.iceLatitude,Skin.iceLongitude=.496,.828
Skin.frostEyeSign={eyes=1,lids=1,frostEye=-1,frostLid=-1}
local frostShape=script and require(script.Parent:WaitForChild("PlantShape")) or dofile("src/PlantShape.luau")
Skin.frostMouth=frostShape.frostMouth
Skin.frostCheeks={
    {"head","IcePod",0},{"breathe","IceBreathe",1/6},{"half","IceBreath",2/6},
    {"roundFace","IceRoundFace",.5},{"full","IceFull",4/6},{"fill","IceFill",5/6},{"cheeks","IceCheeks",1}}
Skin.frostFace={}
for _,p in ipairs(Skin.frostCheeks) do Skin.frostFace[p[1]]=true end
Skin.frostLip={}
for _,p in ipairs(Skin.frostMouth) do Skin.frostLip[p[1]]=true end

-- Signed seconds from the existing launch event. The stored meshes handle
-- local folds, while these smooth envelopes move the face between them.
function Skin.frostStroke(t,heavy)
    local close=ramp((t+(heavy and .376 or .294))/(heavy and .246 or .181))
        *(1-ramp((t+.104)/.103))
    local pressure=ramp((t+(heavy and .338 or .271))/(heavy and .211 or .166))
        *(1-ramp((t+.083)/.087))
    local eyes=ramp((t+.233)/.133)*(1-ramp((t+.087)/.076))
    local push=ramp((t+.064)/.078)*(1-ramp((t-.014)/.103))
    local flare=ramp((t+.023)/.051)*(1-ramp((t-.031)/.103))
    local recoil=ramp((t-.032)/.092)*(1-ramp((t-.124)/.09))
    local settle=ramp((t-.154)/.077)*(1-ramp((t-.231)/.096))
    return close,pressure,eyes,push,flare,recoil,settle
end
-- Orient every cut across the tangent of its own sector. The thicker
-- ridge and short refraction lines follow the bevels in all three axes.
local function iceBlade(b,id,winter)
    local cut=Skin.frostCut[id]
    local x,y,z=cut[1],cut[2],cut[3]
    local dx,dy,dz=cut[4]-x,cut[5]-y,cut[6]-z
    local a=cut[10]
    local c,s=cos(a),sin(a)
    local ty,tz=-s,c
    local q=sqrt(dx*dx+dy*dy+dz*dz)
    local nx,ny,nz=(dy*c+dz*s)/q,-dx*c/q,-dx*s/q
    local cu,su=cos(cut[9]),sin(cut[9])
    local function point(l,w,h)
        local across=w*cut[7]*cu-h*cut[8]*su
        local depth=h*cut[8]*cu+w*cut[7]*su
        return {x+dx*l+nx*depth,y+dy*l+ny*depth+ty*across,z+dz*l+nz*depth+tz*across}
    end
    local mid=point(.56,0,0)
    local function face(a,d,e,k1,k2,k3)
        local cx,cy,cz=cross(d[1]-a[1],d[2]-a[2],d[3]-a[3],e[1]-a[1],e[2]-a[2],e[3]-a[3])
        local function add(v,c) return vertex(b,v[1],v[2],v[3],c) end
        local i,j,k=add(a,k1),add(d,k2 or k1),add(e,k3 or k1)
        if cx*(a[1]-mid[1])+cy*(a[2]-mid[2])+cz*(a[3]-mid[3])<0 then j,k=k,j end
        triangle(b,i,j,k)
    end
    local function along(a,b,t)
        return {a[1]+t*(b[1]-a[1]),a[2]+t*(b[2]-a[2]),a[3]+t*(b[3]-a[3])}
    end
    local shift=sin(id*2.17)*.039
    local contour={{0,0},{.31,-.716},{.604+shift,-.963},{1,0},{.651-shift,.996},{.324,.775}}
    local facets={0x567fc9,0x6da8e4,0x8fd9f4,0xbaf5fd,0x6ebfec,0x4272b8}
    local outline=0x355f98
    for _,side in ipairs({-1,1}) do
        local outer,rim,tabletop={},{},{}
        local core=point(.57+shift,-.039+shift*2,side)
        for i,v in ipairs(contour) do
            local u,w=v[1],v[2]
            outer[i]=point(u,w,0)
            rim[i]=point(.56+.933*(u-.56),.913*w,.347*side)
            tabletop[i]=point(.56+.826*(u-.56),.783*w,.669*side)
        end
        for i=1,#contour do
            local n=i%#contour+1
            local col=mix(facets[i],0x9b8cec,.163*(.5+.5*sin(id*2.42+i)))
            local edge=mix(outline,0x95defb,.083+.314*contour[i][1])
            face(outer[i],outer[n],rim[i],outline,outline,edge)
            face(rim[i],outer[n],rim[n],edge,outline,edge)
            local a,d=tabletop[i],tabletop[n]
            local white=i<3 and 0xafe3fc or 0xecffff
            face(rim[i],rim[n],a,edge,edge,white)
            face(rim[n],d,a,edge,white,white)
            local near=along(a,d,i==1 and .006 or .039)
            local far=along(d,a,n==1 and .006 or .033)
            local vein=i==4 or i==5
            local line=vein and 0xdeffff or 0xabedf5
            face(core,a,near,line,white,mix(col,white,.676))
            face(core,far,d,line,mix(col,white,.716),white)
            local cap=mix(col,0xf0ffff,ramp((contour[i][1]-.26)*1.34)*.72)
            local tip=mix(col,0xf7ffff,ramp((contour[n][1]-.23)*1.31)*.84)
            if winter and (i==2 or i==4 or i==5) then
                local elbow=along(core,near,.508+.107*sin(id+i))
                local fork=along(core,far,.41+.171*cos(i+id))
                local k=along(core,near,.545+.107*sin(id+i))
                local top=along(core,far,.447+.171*cos(i+id))
                face(core,elbow,fork,col,cap,tip)
                face(elbow,fork,k,white,line,white)
                face(k,fork,top,white,line,tip)
                face(k,top,near,col,tip,cap)
                face(near,top,far,cap,col,tip)
            else
                face(core,near,far,mix(col,0xd8ffff,.328),cap,tip)
            end
        end
    end
end
-- A thin reversed shell gives each material its own silhouette. The shell
-- lives in the same animated batch, including the moving lip and stem.
local function edgeShell(b,first,faceStart,thick,ink)
    local last=#b.points
    local delta=last-first+1
    for i=first,last do
        local p=b.points[i]
        local x,y,z=normalize(p[5],p[6],p[7])
        vertex(b,p[1]+x*thick,p[2]+y*thick,p[3]+z*thick,ink)
    end
    for i=faceStart,#b.faces do
        local f=b.faces[i]
        triangle(b,f[1]+delta,f[3]+delta,f[2]+delta)
    end
end
local function frostBody(g,Shape)
    -- The custom rig skips CourtView's ScaleTo. Use the Pea court surfaces,
    -- including each blade's registration, folded midrib and rear tint.
    local pea=Shape.build("Pea",0,true)
    local scale=script and require(script.Parent:WaitForChild("Combat")).visualScale or 1.04
    local function attach(joint,name,source)
        local dst,b=g(joint,name),pea[source]
        dst.court,dst.botanical=true,true
        dst.yaw,dst.tint=b.yaw,b.tint
        dst.source="Arena"..(b.source or "Pea"..source)
        for _,p in ipairs(b.points) do vertex(dst,p[1]*scale,p[2]*scale,p[3]*scale,p[4]) end
        for _,f in ipairs(b.faces) do triangle(dst,f[1],f[2],f[3]) end
    end
    for _,spec in ipairs(Skin.frostLeaves) do attach(spec[1],spec[2],spec[5]) end
    attach("stem","MintStem","Stalk")
    local cup=g("cup","FrostCalyx")
    -- A rounded blue collar joins the green stem to the underside of the head.
    form(cup,15,36,function(t,a)
        local f=-cos(t*pi)
        local lobe=.5+.5*cos(5*a+.36)
        local r=.367*sin(t*pi)*(1+.173*f)*(.962+.092*lobe)
        local c=mix(0x285f79,0x469caa,ramp(.451+.633*f-.19*cos(a)+.22*lobe))
        c=mix(c,0x88ced2,exp(-((cos(a)+.609)^2*27+(f+.34)^2*7.3))*.53)
        return -.13+r*cos(a),-.936+.274*f+.051*lobe*sin(t*pi),r*sin(a),c
    end)
    edgeShell(cup,1,1,.013,0x275e71)
end
local builders={}
-- Only the flexible poses cost less on compact devices. Keep complete
-- eyelids, stems, swan ornaments and the full radial crown.
Skin.mobileLip={1,1,4,4,4,4,8,8,8,11,11,13,13}
Skin.mobileCheek={1,1,4,4,4,7,7}
local compactMouth={}
for _,i in ipairs({1,4,8,11,13}) do compactMouth[#compactMouth+1]=Skin.frostMouth[i] end
function builders.Frost(g,court,style,compact,warm)
    local Shape=frostShape
    local lips=compact and compactMouth or Skin.frostMouth
    local face=Shape.build("Frost",0,true,nil,lips)
    local function attach(joint,name,batch,inflation)
        local dst=g(joint,name)
        local pod=batch==face.Pod
        dst.botanical=true
        local function rounded(x,y,z,c)
            if not pod then return x,y,z,c end
            -- Leave the attachment ring and the eye seats invariant. Soft
            -- compression lowers the jaw while pressure fills the two cheeks.
            local taper=1-ramp((x-.28)/(Shape.frostJoin-.28))
            local mass=exp(-((x-.121)^2*2.951+(y+.317)^2*5.03))*(1-ramp((y+.143)*2.74))*taper
            z=z*(1+.021*mass)
            y=y-.027*mass
            if inflation and inflation>0 then
                local d=(x-.083)^2*2.91+(y+.238)^2*2.98
                local seat=ramp((x-.068)*3.76)
                local top=.484-.263*seat
                local swell=exp(-.108*d*d-.68*d)*(1-ramp((y+.17)/(top+.17)))*taper*inflation
                z=z*(1+.215*swell)
                y=y-.079*swell-.046*inflation*mass
                if c then
                    local light=exp(-((x+.111-.389*y)^2*43+(y+.017)^2*24))
                    c=mix(c,0xc5ebe8,.105*swell+.207*light*taper*inflation)
                end
            end
            return x,y,z,c
        end
        for _,p in ipairs(batch.points) do
            vertex(dst,rounded(p[1],p[2]-2.369,p[3],p[4]))
        end
        for _,f in ipairs(batch.faces) do triangle(dst,f[1],f[2],f[3]) end
        for i,p in ipairs(batch.points) do
            if p[5] and (not pod or p[2]>2.816 or p[1]>=Shape.frostJoin-.0001) then
                local v=dst.points[i]
                v[5],v[6],v[7]=p[5],p[6],p[7]
            end
        end
        if pod then
            -- Coarser back-facing shell, under 10,000 triangles per MeshPart.
            form(dst,18,36,function(t,a)
                local r=Shape.frostEquator+.025
                local x,y,z=rounded(Shape.frostCenter-r*cos(pi*t),
                    -(Shape.frostRadius+.025)*sin(pi*t)*sin(a),r*sin(pi*t)*cos(a))
                return x,y,z,0x316488
            end)
            -- Faceted pin lights sit on the cheek itself, using the same
            -- spherical coordinates and the very same inflation as the skin.
            for _,side in ipairs({-1,1}) do
                local function fleck(u,v,w,h,color)
                    local function at(dx,dy,lift,tone)
                        local z=side*(Shape.frostEquator+lift)*sqrt(1-dx*dx-dy*dy)
                        return vertex(dst,rounded(Shape.frostCenter+dx*Shape.frostEquator,
                            Shape.frostRadius*dy,z,tone))
                    end
                    local mid=at(u,v,.009,color)
                    local ring={}
                    for j=1,10 do
                        local a=j*pi/5
                        ring[j]=at(u+w*cos(a),v+h*sin(a)*side,.004,mix(color,0x6fcddd,.436))
                    end
                    for j=1,10 do triangle(dst,mid,ring[j],ring[j%10+1]) end
                end
                fleck(.416,-.151,.043,.037,0xc7f3f7)
                fleck(.295,-.198,.027,.024,0x91d8e6)
                fleck(.328,-.087,.015,.015,0xe1faf9)
            end
        else
            -- Leave the connecting edge free of outlines. The thin edge
            -- on the turned lip only starts beyond the waist.
            local n=Shape.frostSegments
            edgeShell(dst,8*n+1,16*n+1,.004,0x498699)
        end
        return dst
    end
    for i,state in ipairs(Skin.frostCheeks) do
        if not compact or Skin.mobileCheek[i]==i then attach(state[1],state[2],face.Pod,state[3]) end
    end
    for _,state in ipairs(lips) do attach(state[1],state[2],face[state[3]]) end
    if not warm then for i in ipairs(Skin.frostCut) do iceBlade(g("ice"..i,"IcePrism"..i),i,style) end end
    -- Both eyes and both eyelids share a fixed geodesic seat. Each lens
    -- has a pale lower edge, dark iris and two surface highlights.
    local lat,lon=Skin.iceLatitude,Skin.iceLongitude
    local sy,cy,sl,cl=sin(lat),cos(lat),sin(lon),cos(lon)
    for _,sign in ipairs({1,-1}) do
        local iris=g(sign==1 and "eyes" or "frostEye",sign==1 and "GlacierEyes" or "GlacierEyeR")
        local lids=g(sign==1 and "lids" or "frostLid",sign==1 and "IceLids" or "IceLidR")
        local function seat(u,v,lift)
            -- Warp the local eye patch along the sphere, including its glints.
            local height=v-.021*u
            if warm then
                local lid=ramp((v+.013)*3.28)
                height=1.068*v+.16*u-lid*(.012-.442*u)
                u=u*1.094
            end
            local q=cy-sy*height
            local dx,dy,dz=normalize(q*cl-sl*u,sy+cy*height,sign*(q*sl+u*cl))
            local r=Shape.frostEquator+lift
            return Shape.frostCenter+dx*r,(Shape.frostRadius+lift)*dy,r*dz
        end
        local function lens(h,w,a,b,offset,height,low,high,n,m)
            form(iris,n,m,function(t,angle)
                local r=sin(pi*t)
                local u,v=sign*sin(angle)*r,cos(angle)*r
                local x,y,z=seat(a+w*u,b+h*v,offset+height*cos(pi*t))
                return x,y,z,mix(low,high,ramp(.59+v*.774))
            end)
        end
        lens(.344,.272,0,-.015,-.001,.026,0xaddef1,0x3981a5,15,36)
        lens(.323,.251,0,0,.004,.046,0x0a2134,0x030914,19,40)
        lens(warm and .123 or .109,warm and .091 or .079,.05,.075,.049,.016,0xe4fafc,0xffffff,12,24)
        lens(.034,.029,-.087,-.132,.043,.009,0x88cde9,0xc0f0ff,7,12)
        if warm then
            -- A tapered upper lid is part of the iris mesh so both disappear
            -- on the release blink. Each end hugs the spherical eye socket.
            local arch={}
            for j=-9,9 do
                local f=j/9
                local x,y,z=seat(f*.343,.215+.094*(1-f*f)+.013*f,.029)
                arch[#arch+1]={x,y,z,(.042-.017*f)*(1-f^4)}
            end
            tube(iris,arch,Y,18,9,0x170f1b,0x3d1713)
        end
        local line={}
        for j=-8,8 do
            local u=j/8
            local x,y,z=seat(u*.247,.061-.118*u*u+.023*u,.028)
            line[#line+1]={x,y,z,.044*(1-u^4)}
        end
        tube(lids,line,Y,19,9,0x05192c,0x0c2637)
    end
    frostBody(g,Shape)
end

function builders.FirePea(g,court,style,compact)
    local solar=script and require(script.Parent:WaitForChild("FlameCrown")) or dofile("src/FlameCrown.luau")
    solar.build(g,builders.Frost,Skin,court,compact,form,mix)
end
function builders.Puff(g)
    local h=g("head","SporeStem")
    form(h,19,32,function(t,a)
        local x,z=cos(a),sin(a)
        local f=-cos(pi*t)
        local y=-.118+.918*f
        local r=sin(t*pi)^.782*(.801-.19*f)
        local cheek=max(0,x)^5*exp(-((y+.185)*6)^2)
        local c=tint(0x88ad74,0xd7efa1,0xfff7bf,.641+y*.45+.134*x)
        c=mix(c,0x815278,.454*ramp((y-.066)*2.8))
        return x*r-.055*y,y,r*z*(1+.108*cheek),c
    end)
    bell(h,.987,-.136,.282,0xa2cf70,0xe5ffa5,0x4d803d)
    eyes(g("eyes","SporeEyes"),.674,-.021,.317,.694,{rim=0x6c8543})
    local b=g("crown","CapSpot")
    -- Plum dome, turned-under brim and a pleated underside. The spots are painted onto the cap.
    local pattern={}
    for j=1,9 do pattern[j]={j*2*pi/9+.055*sin(j*8),.72+.084*cos(j*8),.205+.047*sin(j*2.31)} end
    local function cap(t,a,offset)
        local ang=pi*t
        local x,z=cos(a),sin(a)
        local f=-cos(ang)
        local r=sin(ang)*(1.432-.385*f)
        local y=.675+f*(f<0 and .389 or .957)
        local lip=exp(-((t-.385)*15)^2)
        local flute=cos(33*a)
        local fold=sin(5*a+.214)+.37*sin(9*a)
        local c=tint(0x632968,0xc361b3,0xfba2de,(t-.333)*1.94-.102*x)
        if t<.39 then
            c=mix(0x612254,0xe686a0,.566+.274*flute)
            y=y+.018*flute*sin(ang)
        else
            c=mix(c,0xffdef1,.72*exp(-((t-.755)*20)^2-4*(x+.27)^2)*abs(z))
        end
        c=mix(c,0xf59ab2,.61*lip)
        return x*r-.089,y-.065*x*r+.044*fold*sin(ang)+offset,z*r*(.944+.012*fold),c
    end
    form(b,32,64,function(t,a) return cap(t,a,0) end)
    -- The cap pole needs a polar patch to keep its edge sharp in the court camera.
    form(b,7,32,function(t,a,i)
        local u=1-.112*sin(t*pi*.57)
        local x,y,z=cap(u,-a,i==7 and -.097 or .011)
        return x,y,z,mix(0x7e316f,0xab479a,.83-.53*t)
    end)
    for j,p in ipairs(pattern) do
        form(b,6,22,function(t,a,i)
            local w=i==6 and 0 or sin(t*pi*.6)
            local h=p[2]+w*.337*p[3]*cos(a)
            local theta=p[1]+w*p[3]*1.058*sin(a)
            local x,y,z=cap(h,theta,i==6 and -.085 or .014+.01*(1-w))
            return x,y,z,mix(0x702365,0xb84c9f,unit((h-.444)*2.3))
        end)
    end
    for _,s in ipairs({-1,1}) do
        oval(h, .493,-.217,s*.659,.143,.057,.042,0xe89b64,0xffc380,6,10,.074,s*-.4)
    end
end

function builders.Loop(g)
    local h=g("head","Bud")
    form(h,22,28,function(t,a)
        local f=-cos(t*pi)
        local r=sin(t*pi)^.75*(.762+.272*f)
        local v=cos(a)
        local c=tint(0x39793d,0x8ed545,0xc7eb62,.617+.31*f+.123*v)
        c=mix(c,0x2d7840,.53*ramp((f-.386)*2.95))
        return r*v+.044-.144*f,.037+1.173*f,r*sin(a),c
    end)
    eyes(g("eyes","PetalEyes"),.685,-.147,.293,.84,{rim=0x4c8633})
    mouth(h,.712,-.419,.174,.062,.024,0x35482b)
    local b=g("crown","Boomerang")
    local ivory=0xfff6cd
    for j=1,10 do
        local a=j*pi/5
        local function pt(x,y,z,r,w)
            return {x*cos(a)-z*sin(a),y+.068*cos(j*4.91),x*sin(a)+z*cos(a),r,w}
        end
        local path1={pt(.29,1.354,-.018,0,0),pt(.674,1.453,0,.18,.242),pt(1.056,1.366,.075,.176,.296),
            pt(1.287,1.107,.16,.143,.248),pt(1.486,.894,.31,.111,.188),pt(1.762,.674,.532,.036,.059),pt(1.784,.677,.567,0,0)}
        sweep(b,path1,Y,19,12,function(t,f,d,v,l)
            local c=mix(0xd1a35a,ivory,.594+.466*f+.183*t)
            local band=ramp((t-.518)*32)*ramp((.716-t)*32)
            c=mix(c,mix(0xda6721,0xffbc46,.617+.38*f),band)
            return mix(c,0xfffef3,.64*max(0,f)^7*(1-band)),v-.157*abs(l),l
        end)
    end
    form(b,13,28,function(t,a)
        local f=-cos(t*pi)
        local r=.737*sin(t*pi)
        local c=tint(0x07484d,0x119693,0x83e1d3,.584+.449*f+.054*sin(7*a))
        return r*cos(a),1.329+.529*f,r*sin(a),c
    end)
    for j=1,9 do
        local a=j*2*pi/9
        oval(b,.47*cos(a),1.715,.47*sin(a),.058,.057,.055,0x219c9a,0x92e4ce,4,7)
    end
    highlight(b,.136,1.783,.273,.229,.095,-.196)
    local base=g("foot","Rosette")
    foot(base,"Loop")
    oval(base,0,.36,0,.389,.231,.388,0x775131,0xbe873d)
end

local function weaveRim(b,n,m,point)
    local rows={}
    for i=1,n do
        local row={}
        for j=1,m do row[j]=vertex(b,point((i-1)*2*pi/n,(j-1)*2*pi/m)) end
        rows[i]=row
    end
    for i=1,n do
        local u,v=rows[i],rows[i%n+1]
        for j=1,m do
            local k=j%m+1
            triangle(b,u[j],u[k],v[k])
            triangle(b,u[j],v[k],v[j])
        end
    end
end
local function basket(b,p)
    local ring={{0,-.36},{.28,-.362},{.56,-.282},{.744,-.143},{.818,.036},{.803,.158},{.746,.201},{.666,.171},{.601,.025},{.557,-.072},{.295,-.167},{0,-.176}}
    form(b,#ring-1,64,function(t,a,i)
        local q=ring[i+1]
        local wood=cos(a*16+.372*t)
        local r=q[1]*(1+(i<5 and .049 or .011)*wood)
        local c=tint(0x74391c,0xb7672a,0xffcc65,.44+q[2]+.252*wood)
        if i>6 then c=mix(0x552619,0xb95c25,.44+.23*wood) end
        return p[1]+r*cos(a),p[2]+q[2],r*sin(a),c
    end)
    for j=1,2 do
        local y=j==1 and .129 or -.181
        local r=j==1 and .786 or .705
        weaveRim(b,64,8,function(n,a)
            local w=.052+.009*sin(32*n)
            local d=r+cos(a)*w
            return p[1]+cos(n)*d,p[2]+y+sin(a)*w,sin(n)*d,mix(0xe09238,0xffda81,.5+.5*sin(a))
        end)
    end
end
local function cabbage(b,x,y,r,layers,light)
    oval(b,x,y,0,.847*r,.962*r,.848*r,0x689e2b,0xd7f66c,13,22)
    for k=1,layers do
        local count=k==1 and 6 or 5
        for j=1,count do
            local a=2*pi*(j-.5)/count+(k-1)*.534
            local off=sin(j*7.17)*.076
            local function pt(rad,h,dr,w,rot)
                local v=a+rot
                return {x+rad*r*cos(v),y+(h+off)*r,rad*r*sin(v),dr*r,w*r}
            end
            local p
            if k==1 then
                p={pt(.22,-.774,0,0,-.24),pt(.719,-.562,.223,.487,-.146),
                    pt(.841,-.143,.214,.677,-.052),pt(.794,.322,.186,.622,.044),
                    pt(.58,.72,.12,.435,.143),pt(.431,.921,.064,.182,.29),pt(.342,.997,0,0,.381)}
            else
                p={pt(.584,-.07,0,0,0),pt(.683,.388,.176,.41,.08),
                    pt(.522,.706,.209,.466,.151),pt(.291,.946,.138,.326,.252),pt(.245,1.124,0,0,.369)}
            end
            local palette=light and {0x66982d,0xb2d94c,0xf3ff9c} or k==1 and {0x457829,0x9acb38,0xe8f66d} or sun
            blade(b,p,{cos(a),0,sin(a)},palette,.094,light and 9 or 16,light and 10 or 16)
        end
    end
end
local function pitcher(g,corn)
    local h=g("head",corn and "Kernel" or "FoldTip")
    local arm=g("arm","Sling")
    local load=g("load","Payload")
    local base=g("foot","Rosette")
    foot(base,corn and "Corn" or "Leaf")
    local x
    if corn then
        -- Squared, softly bevelled kernels nest in staggered rings around a tapered cob.
        oval(h,0,.078,0,.866,1.293,.86,0xb6641c,0xf1bc33,17,24)
        for j=1,7 do
            local rad=({.69,.775,.789,.743,.648,.505,.316})[j]
            local count=j<6 and 10 or j==6 and 9 or 7
            for n=1,count do
                local a=2*pi*(n+.53)/count+.049*sin(j*1.593+n)
                local h2=(j-3.567)*.344+.02*sin(n*4.77)
                local c=mix(0xffdf37,0xffff8d,.53+.236*sin(j*3.986+n*.89)+.176*h2)
                oval(h,rad*cos(a),h2,rad*sin(a),.262,.211,rad*(pi/count)*1.289,
                    j<3 and 0xcd7a18 or 0xf3b018,c,7,12,.119*(j-3),-a,.652)
            end
        end
        oval(h,0,1.237,0,.336,.167,.33,0xde8f15,0xffeb66,8,12)
        x=.976
    else
        cabbage(h,0,.022,1.19,2,false)
        x=1.221
    end
    local eye=g("eyes","PitcherEyes")
    eyes(eye,x,.006,.283,.896,{rim=corn and 0x9e5c1d or 0x5c8420})
    local brows=g("brow","Arches")
    for _,s in ipairs({-1,1}) do
        if corn then
            tube(brows,{{.93,.355,s*.068,.008},{.974,.494,s*.158,.086},{.988,.439,s*.287,.096},
                {.946,.339,s*.468,.069},{.819,.364,s*.617,.012}},Y,17,10,0x5b4421,0xae852c)
        else
            tube(brows,{{1.125,.302,s*.026,.012},{1.128,.331,s*.121,.093},
                {1.093,.421,s*.333,.129},{.978,.414,s*.529,.091},{.862,.375,s*.688,.012}},Y,16,10,0x315d22,0x75a830)
        end
    end
    mouth(h,corn and 1.038 or 1.248,-.301,corn and .162 or .193,corn and -.042 or .048,.029)
    local q={-2.545,corn and 1.602 or 1.469}
    local path1=corn and {{-.157,1.102,0,.071},{-.223,1.421,0,.122},{-.73,1.942,0,.108},
        {-.961,2.004,0,.106},{-1.613,1.668,0,.091},{-1.969,1.553,0,.136},{-2.135,1.541,0,.019}}
        or {{-.105,.827,0,.081},{-.251,1.354,0,.144},{-.751,1.714,0,.123},{-1.314,1.736,0,.121},
            {-1.796,1.529,0,.137},{-2.042,1.442,0,.042}}
    tube(arm,path1,Z,22,14,corn and 0x796525 or 0x245a32,corn and 0xd9d24d or 0x85b83a)
    if not corn then
        blade(arm,{{-.732,1.626,0,0,0},{-.68,1.835,.065,.081,.18},{-.514,2.084,.141,.105,.276},{-.427,2.282,.252,.062,.142},{-.401,2.457,.363,0,0}},X,green,.178)
    end
    basket(arm,q)
    if corn then
        form(load,15,20,function(t,a)
            local s=sin(t*pi)^.728*(.583-.285*t)
            return q[1]+s*cos(a)-.134*t^4,q[2]-.167+1.069*t,s*sin(a),tint(0xd66c11,0xffcd17,0xfff5a0,t+.1*cos(a))
        end)
        oval(g("butter","Butter"),q[1],q[2]+.308,0,.532,.306,.483,0xffb429,0xfff4a4,10,16,-.113,.21,.34)
    else cabbage(load,q[1],q[2]+.333,.619,1,true) end
end
function builders.Leaf(g) pitcher(g,false) end
function builders.Corn(g) pitcher(g,true) end

-- A round, uneven husk trimmed into a short ivory lip. Keep the cheek mostly smooth.
-- Tapered rims and the eyebrow are built into the silhouette, including the reverse side.
local function star(b,x,y,z,r,phase,count)
    local points=count*2
    form(b,7,points,function(t,a,i,j)
        local len=j%2==1 and (1+.143*cos(j*4.211)) or .256
        local scale=({0,.29,.872,1,1,.889,.26,0})[i+1]
        local h=({-.077,-.064,-.039,-.017,.017,.04,.058,.079})[i+1]
        local col=({0xfffeed,0xfff878,0xffdf24,0x9d6515,0x8d5114,0xffe131,0xfffb83,0xfffecd})[i+1]
        -- Positive rotation about Z. The front and back have the same bevel.
        return x+r*len*scale*cos(phase-a),y+r*len*scale*sin(phase-a),z+r*h,col
    end)
end
function builders.Husk(g,court)
    local body=g("head","CutShell")
    local profile={{-1.803,0},{-1.769,.317},{-1.679,.623},{-1.54,.835},{-1.35,1.023},{-1.126,1.162},
        {-.864,1.258},{-.509,1.32},{-.164,1.335},{.218,1.302},{.556,1.24},{.906,1.15},
        {1.222,1.039},{1.499,.955},{1.683,.903},{1.738,.896},{1.789,.905},{1.808,.886},
        {1.811,.832},{1.806,.798},{1.803,.767},{1.808,.733},{1.81,.594},{1.788,.559},
        {1.739,.55},{1.537,.523},{1.391,.503},{1.303,.469},{1.288,0}}
    form(body,#profile-1,96,function(t,a,i)
        local x,r=table.unpack(profile[i+1])
        local f,d=sin(a),cos(a)
        local grain=sin(13*a+.75*x+.5*sin(4*x+9*a))
        local crack=max(0,cos(6*a+.4*sin(7*a)))^24
        local dent=crack*ramp((i-13)/3)*ramp((23-i)/2)
        local split=max(0,cos(7.7*x+2.5*a+.53*sin(3*a)))^12
        r=r*(1+.009*grain+.008*sin(6*a+x)-.018*dent)
        if i<14 then
            r=r+.037*split*ramp((i-3)/5)*max(0,f)^2
        end
        local shade=.42+.266*f+.016*grain-.044*x
        local c=tint(0x54210b,0x985009,0xd17a15,shade)
        c=mix(c,0x56200e,.253*ramp((-.41-f+.09*x)*8))
        c=mix(c,0xd8831b,.685*ramp((1-((x+.662)/.576)^2-((f-.754)/.193)^2)*1.87))
        if i==15 then c=0x7c390d
        elseif i==16 then c=0x95511b
        elseif i==17 then c=0xcd7d28
        elseif i==18 then c=0x8b420b
        elseif i==19 then c=0x492318
        elseif i>=20 and i<=22 then
            c=mix(0xfffdf4,0xdecdb2,.21-.162*f+.44*crack)
        elseif i==23 then c=0xb4c5ca
        elseif i==24 then c=0x344854
        elseif i>24 then c=mix(0x29313d,0x82929e,.49-.31*f-.09*(i-26)) end
        if court then
            -- Long fibres run from the husk to the cut. Intermittent grooves
            -- follow the taper of the shell, without moving the bore centre.
            local arc=a+.049*sin(2*x+2*a)+.039*x+.075*sin(4*a-.7*x)
            local cord=cos(9*arc+.28*sin(5*a))
            local fibre=sin(23*arc+.48*sin(3*x-4*a))
            local strand=sin(37*arc+.86*x)
            local lip=ramp((i-12)/4)
            local fleck=max(0,cos(4*x-7*a))^5
            if i<=15 then
                local socket=exp(-((x-.105)^2*4.7+(f-.14)^2*12))
                local skirt=exp(-((x+.596)^2*2.5+(f+.44)^2*10))
                local mat=ramp((f+.22+.13*cord+.095*x)*4.1)
                local shade=.419+.249*f+.165*mat-.048*x+.049*cord+.039*fibre+.019*strand
                c=tint(0x622526,0xc46021,0xf6ab40,shade)
                local fibreEnd=ramp(.52+.52*cos(3*x+5*arc)+.32*strand)
                -- Long strokes alternate between terracotta and amber. Group
                -- the fibres into larger locks rather than a uniform grain.
                local trim=sin(4*arc+1.1*sin(2*x-3*arc)+.28*x)
                local shadow=ramp((.03-f+.118*trim+.043*cord)*8)
                local dry=ramp((trim+.35)*2)*ramp((.9-x)*1.5)
                c=mix(c,0x902931,.36*shadow+.16*dry)
                c=mix(c,0x5b211b,.46*max(0,-cord)^6+.21*max(0,-fibre)^4*fibreEnd+.46*lip)
                c=mix(c,0xffcd60,.28*max(0,fibre)^3*(.25+.75*fleck)+.17*max(0,strand)*fleck)
                -- Broken amber arcs along the shoulder, with a deep leaf seat.
                local gleam=exp(-((x+.68)^2*2.4+(f-.81+.039*cord)^2*33))
                local brush=ramp(1.6-((x+.74)/.68)^2-((f-.73+.086*x+.046*cord)/.083)^2)
                local dash=ramp(1.33-((x-.22)/.26)^2-((f-.654)/.074)^2)
                c=mix(c,0xffbb46,(.54+.14*fibre)*gleam)
                c=mix(c,0xffde77,.77*brush+.63*dash)
                c=mix(c,0x411a21,.79*socket+.58*skirt+.12*max(0,-f))
                local husk=ramp((-x-.1)/1.21)
                r=r*(1+.014*cord+.009*fibre-.026*socket-.012*lip*crack+
                    husk*(.054+.024*sin(3*a+.64*x))-.028*lip)
            elseif i<20 then
                c=mix(c,0xe99a3e,.29+.19*cord+.11*fibre)
                c=mix(c,0x3b1618,.92*crack+(i==19 and .68 or i==16 and .28-.19*f or 0))
                x=x-.037*dent+.009*strand
            elseif i<=22 then
                c=mix(i==20 and 0xd19d57 or 0xffe8ac,0xfff6d6,.52+.28*f+.13*strand)
                c=mix(c,0x805235,.67*crack+(i==22 and .14 or 0))
                r=r*(1-.027*crack+.006*fibre)
            elseif i==23 then c=mix(0x875443,0xf0c482,.58-.37*f)
            elseif i==24 then c=mix(0x31151b,0x713621,.44-.39*f)
            else c=mix(0x180f1b,0x52232a,ramp((28-i)*.29)*(.51-.39*f+.09*cord)) end
        end
        return x-.032*dent+.019*sin(a*3)*ramp((i-12)/3)*r,f*r,r*d,c
    end)
    local eyeshell=g("eyes","CoconutEyes")
    local brows=g("brow","Frown")
    for _,s in ipairs({-1,1}) do
        local z=s*1.261
        if court then
            -- A plum socket wraps the upper lid. Place the pupil on the
            -- white and carry its warm glint through the same blink.
            local start=#eyeshell.points+1
            oval(eyeshell,.087,.107,z,.448,.489,.157,0x291327,0x542119,13,24,-.252)
            oval(eyeshell,.109,.109,z+s*.038,.402,.431,.169,0xe3b48e,0xfffbe5,17,32,-.237)
            oval(eyeshell,.254,.095,z+s*.184,.112,.158,.063,0x552124,0x190f21,10,17,-.282)
            oval(eyeshell,.226,.149,z+s*.235,.039,.044,.019,0xffda83,0xffffed,6,8)
            -- Turn both sockets around the shoulder, including the normals.
            -- A shared pivot keeps the glint and pupil seated in profile.
            local cy,sy,cp,sp=cos(.19),sin(.19),cos(.255),sin(.255)
            local function lean(x,y,d)
                local back=cp*d-sp*y
                return cy*x+sy*back,cp*y+sp*d,s*(cy*back-sy*x)
            end
            for j=start,#eyeshell.points do
                local v=eyeshell.points[j]
                local x,y,d=lean(v[1]-.11,v[2]-.11,s*v[3]-1.29)
                v[1],v[2],v[3]=x+.11,y+.11,d+1.29*s
                v[5],v[6],v[7]=lean(v[5],v[6],s*v[7])
            end
        else
            oval(eyeshell,.091,.112,z,.419,.468,.151,0x30131a,0x56220d,13,24,-.236)
            oval(eyeshell,.105,.125,z+s*.035,.387,.428,.17,0xe1cfc5,0xfffdfa,17,32,-.226)
            oval(eyeshell,.292,.097,z+s*.175,.064,.086,.045,0x1d0f16,0x100f18,10,17,-.393)
            oval(eyeshell,.299,.13,z+s*.214,.014,.015,.008,0xffdda7,0xfffbf6,6,8)
        end
        -- A broad, squared brow with a short hooked tip. Each side follows its own cheek.
        local points={{-.42,.577,1.078,.04,.021},{-.391,.587,1.153,.187,.071},
            {-.345,.583,1.19,.199,.106},{.021,.534,1.268,.207,.128},
            {.309,.483,1.251,.214,.128},{.469,.509,1.191,.19,.116},
            {.527,.523,1.17,.161,.082},{.554,.524,1.132,.113,.061},{.56,.515,1.11,0,0}}
        local function flat(v) return (v<0 and -1 or 1)*abs(v)^.324 end
        form(brows,24,24,function(t,a,i)
            local x,y,l,r,w=path(points,t)
            local f,d=flat(sin(a)),flat(cos(a))
            local c=mix(0x3a1821,0x663138,.61+.29*f)
            c=mix(c,0x280e1a,.846*unit((abs(f)-.894)*11+max(0,t-.895)*9+max(0,.111-t)*10))
            return x+.034*f,y+r*f,s*l+w*d,c
        end)
    end
    local wheel=g("foot","CoconutWheel")
    local skirt=g("skirt","PalmSkirt")
    for _,s in ipairs({-1,1}) do
        oval(wheel,-.714,.585,s*.875,.65,.61,.542,0x3f1916,0xa85b15,16,28)
        if court then
            form(wheel,16,32,function(t,a)
                local y=-cos(t*pi)
                local grain=sin(12*a+.41*sin(6*y))
                local r=sin(t*pi)*(1+.029*grain)
                local c=tint(0x61241b,0xb6551b,0xe59832,.54+.29*y+.084*grain)
                c=mix(c,0x351321,.43*ramp((y-.16)/.61))
                return -.741+.583*r*cos(a),.592+.57*y,s*1.146+.332*r*sin(a),c
            end)
        else
            oval(wheel,-.741,.592,s*1.146,.583,.57,.332,0x692512,0xbb6618,14,26)
        end
        for j=1,3 do
            local a=j*2*pi/3+.546
            local x,y=-.727+.166*cos(a),.71+.131*sin(a)
            local d=1.424
            oval(wheel,x,y,s*d,.102,.086,.058,0xbf6b20,0x54201b,7,12)
            oval(wheel,x,y+.008,s*(d+.033),.068,.057,.042,0x7b381b,0x381620,7,12)
        end
        local function leaf(points,colors)
            local p={}
            for i,v in ipairs(points) do p[i]={v[1],v[2],v[3]*s,v[4],v[5]} end
            sweep(skirt,p,Z,22,16,function(t,f,d,h,w)
                local rib=exp(-34*d*d)
                if court then
                    local light=ramp(.46+.84*f*s)
                    local vein=max(0,cos(21*t-6*abs(d)))^5*abs(d)
                    local c=tint(colors[1],colors[2],colors[3],.254+.34*t+.248*light+.056*d)
                    c=mix(c,0x15532c,.62*(1-t)^3+.24*(1-light))
                    c=mix(c,0xd3ef53,light*(.49*rib+.26*vein)+.38*d^12+.19*t^4)
                    c=mix(c,0x174830,d^24*(.6+.23*sin(5*t+d))+.19*(1-light))
                    c=mix(c,0xe6f775,light*(.62*rib+.41*vein)*(1-t*t))
                    return c,.71*h+s*sin(t*pi)*(.064*d^2-.043*rib+.021*vein+.054*d*sin(5*t)),w*(1.21-.18*t)
                end
                local c=tint(colors[1],colors[2],colors[3],.19+.165*cos(pi*t)+.218*t+.18*f*s+.072*rib)
                c=mix(c,0x214519,.57*abs(d)^8)
                return c,h+s*(.036*abs(d)^2-.023*rib)*sin(t*pi),w
            end)
        end
        leaf({{-.438,1.153,1.103,0,0},{-.755,1.19,1.262,.126,.135},{-1.235,1.077,1.208,.105,.183},
            {-1.424,.801,1.247,.107,.161},{-1.463,.503,1.286,.074,.134},{-1.588,.414,1.341,0,0}},
            {0x10371d,0x137635,0x5cc040})
        leaf({{-1.04,1.057,1.191,0,0},{-.592,1.212,1.292,.098,.167},{-.236,1.122,1.255,.095,.198},
            {.074,.881,1.203,.095,.194},{.194,.531,1.1,.085,.168},{.426,.322,1.13,.052,.087},
            {.598,.313,1.184,0,0}},{0x244519,0x5d991b,0xb5d942})
        leaf({{-1.006,1.108,1.209,0,0},{-.715,1.23,1.364,.095,.117},{-.399,1.084,1.391,.109,.16},
            {-.234,.801,1.35,.11,.185},{-.141,.448,1.382,.083,.163},{.054,.258,1.346,.054,.098},
            {.342,.154,1.306,0,0}},{0x325220,0x7fb62c,0xc5e451})
        leaf({{.451,.979,.153,0,0},{.754,.908,.397,.178,.239},{.841,.57,.407,.189,.219},
            {1.008,.374,.414,.172,.177},{1.365,.27,.48,0,0}},{0x284015,0x699c1b,0xbadb45})
    end
    local fuse=g("fuse","BraidedFuse")
    local p={{-.593,.981,0,.084},{-.685,1.415,0,.093},{-.894,1.671,0,.107},
        {-1.177,1.747,0,.108},{-1.584,1.764,0,.109},{-1.861,1.897,0,.107},
        {-1.983,2.054,0,.08},{-2.014,2.166,0,.025}}
    sweep(fuse,p,Z,88,12,function(t,f,d,v,w,a)
        local groove=max(0,cos(t*83+.74*f+.355*d))^3
        local c=tint(0x471a0b,0xad5617,0xffbb37,.43+.18*f-.27*d)
        if court then
            groove=max(0,cos(t*72+2*a))^3
            local cord=sin(143*t+4*a)
            c=tint(0x732c1b,0xca7a26,0xffd264,.49+.26*f-.15*d+.12*cord)
            c=mix(c,0x2a1523,.88*ramp((t-.74)/.2))
        end
        return mix(c,0x331513,.91*groove),v*(1-.1*groove),w*(1-.1*groove)
    end)
    star(g("spark","Ember"),-2.011,2.211,0,.779,-.056,6)
end

function builders.Boxer(g)
    local body=g("head","BokChoy")
    form(body,23,36,function(t,a)
        local f=-cos(t*pi)
        local r=sin(t*pi)^.798*(.982-.267*f+.083*cos(5.1*f))
        local x=cos(a)
        local crease=max(0,cos(7*a+.95*f))^5*.11*max(0,.63-x)
        local c=tint(0x629434,0xc2e77a,0xf6ffbe,.531+.244*x-.113*f-.718*crease)
        c=mix(c,0x7db13a,ramp((f-.428)*2.2))
        return r*x-.059*f,1.409*f-.039,r*sin(a)*(1.099-crease),c
    end)
    local crown=g("crown","RuffledGreens")
    -- Each fan flares from a pale stem into a scalloped, folded leaf edge.
    for j=-2,2 do
        local a=j*.618
        local scale=1-.114*abs(j)
        local z=sin(a)
        local p={{-.165,.212,z*.288,0,0},{-.092,.745,z*.503,.366,.423},
            {-.146,1.25,z*1.096,.64,.614},{-.073,.931+.965*scale,z*1.326,.645,.703},
            {-.154,1.166+scale*1.056,z*1.581,.393,.561},{-.266,1.34+scale*1.055,z*1.738,0,0}}
        sweep(crown,p,X,22,24,function(t,f,d,h,w,v)
            local lobe=sin(5*v+t*1.422)+.43*sin(9*v-.362)
            local wrinkle=max(0,cos(6*v+t*1.326))^4
            local y=.208+.656*t+.127*f-.267*wrinkle
            local c=tint(0x33752d,0x75c735,0xddf876,y)
            c=mix(0xb8dc64,c,ramp((t-.245)*1.823))
            local scallop=1+.163*lobe*t-.115*wrinkle*t
            return c,h*scallop,w*scallop
        end)
    end
    eyes(g("eyes","SparringEyes"),.924,.157,.325,1.074,{white=true,squint=true})
    local brow1=g("brow","Lid")
    tube(brow1,{{1.092,.249,.007,0},{1.168,.291,.167,.103},{1.121,.317,.362,.119},
        {.983,.34,.577,.085},{.791,.347,.758,0}},Y,17,12,0x60932d,0xc2e365)
    mouth(body,1.114,-.326,.438,-.118,.051,0x45592a)
    oval(body,1.111,-.465,-.019,.085,.128,.12,0xd2c691,0xfffee0,8,14,-.078,0,.296)
    for _,s in ipairs({-1,1}) do
        local b=g(s==1 and "armR" or "armL",s==1 and "Knuckle" or "Southpaw")
        tube(b,{{-.032,-.709,s*.459,.073},{.072,-.825,s*1.071,.163},{.211,-.732,s*1.573,.156},
            {.425,-.408,s*1.866,.178},{.73,.113,s*1.798,.183},{.831,.261,s*1.695,.119}},X,18,12,0x285f33,0x87c043)
        local function pt(x,y,z,d,w) return {x,y,s*(1.692+z),d,w} end
        local path1={pt(.506,-.217,.136,0,0),pt(.637,-.096,.136,.359,.419),
            pt(.876,.222,.079,.551,.561),pt(1.033,.496,-.009,.576,.617),pt(1.18,.732,-.079,.41,.503),
            pt(1.222,.855,-.132,.278,.326),pt(1.181,.959,-.124,0,0)}
        sweep(b,path1,X,19,24,function(t,f,q,v,w)
            local seam=max(0,cos(9*q+.899*f))^4*ramp((t-.433)*3.13)
            local c=tint(0x124324,0x29943b,0x88df4c,.096+.788*t+.124*f-.12*seam)
            return c,v*(1-.061*seam),w
        end)
        for j=0,1 do
            local p={}
            for i=-4,4 do
                local d=i/4
                p[#p+1]=pt(1.472+.104*j-.281*d*d,.121+.241*j+.037*d-.097*d*d,d*.497+.046-j*.02,.04*(1-.69*d*d),.046)
            end
            tube(b,p,Y,17,8,0x225728,0xa2e977)
        end
        oval(b,1.112,.05,s*1.347,.269,.337,.287,0x144c28,0x4cba44,9,16,.432)
    end
end

function builders.Torch(g,court)
    local h=g("head","DragonFin")
    local jaw=g("jaw","Mandible")
    local teeth=0xffeba9
    local head={{-1.258,0,0},{-1.211,.332,.044},{-1.061,.624,.084},{-.797,.868,.109},
        {-.474,1,.096},{-.115,1.042,.057},{.196,1.01,.032},{.43,.948,.009},{.659,.774,-.046},
        {.829,.585,-.046},{1.011,.393,-.061},{1.22,.337,-.01},{1.374,.401,.038},
        {1.567,.366,.087},{1.699,.247,.123},{1.731,0,.144}}
    form(h,court and 2*(#head-1) or #head-1,court and 56 or 36,function(t,a,i)
        local p=head[i+1]
        if court then
            i=i/2
            local j=floor(i)+1
            p=head[j]
            if i%1~=0 then
                local a,c,d=head[max(1,j-1)],head[j+1],head[min(#head,j+2)]
                p={curve(a[1],p[1],c[1],d[1],.5),curve(a[2],p[2],c[2],d[2],.5),
                    curve(a[3],p[3],c[3],d[3],.5)}
            end
        end
        local f,z=sin(a),cos(a)
        local socket=exp(-((p[1]-.568)^2*12+(f-.17)^2*12))
        local c=tint(0x414521,0x989f41,0xdde177,.513+.361*f-.235*socket-.13*t)
        local lower=i>7 and f<0 and .43 or 1
        local width=1.023+.84*ramp((t-.51)*4)
        if court then
            local x=p[1]
            local brow=exp(-((x-.43)^2*3.6+(f-.52)^2*16))
            local bridge=exp(-((x-1.14)^2*7+(f-.84)^2*9))
            local temple=exp(-((x+.51)^2*2.4+(f-.36)^2*2))
            local mask=ramp((-x-.49)/.65)
            local facet=cos(7*a+.49*sin(4*x))
            local freckles=max(0,cos(14*x+2*sin(a*8))*sin(11*a+.6*x))^4
            c=tint(0x425c2b,0xa4bd34,0xd9e55e,.53+.354*f-.147*t+.052*facet)
            c=mix(c,0x374928,.57*brow+.59*socket+.61*mask+.41*bridge)
            c=mix(c,0x568029,temple*(.17+.14*sin(10*x+3*f)))
            c=mix(c,0xffcd42,temple*(.55*freckles+.16*max(0,facet)))
            local hornRoot=exp(-((x+.48)^2*12+(f-.77)^2*26))
            local arch=exp(-((x+.18)^2*6.1+(f-.87-.092*x)^2*84))
            c=mix(c,0x526723,.62*hornRoot)
            c=mix(c,0xf7ed78,.62*arch)
            local cheek=ramp((.08-f+.065*facet)*5)*ramp((1.52-x)*1.35)
            c=mix(c,0x40713a,.36*cheek)
            local scale=max(0,cos(11*a+sin(4*x))*cos(6*x+sin(5*a)))^3
            -- Staggered olive scales point from the horns towards the eye.
            -- Each painted edge has a light bank and a narrow deeper return.
            local band=f+.17*x+.077*cos(9*x+2*f)
            local plate=ramp((.41-x)*2.7)*ramp((x+1.22)*4.2)
            local line=cos(13.1*band+1.6*x)
            local hi=max(0,cos(13.1*band+1.6*x-1.3))^4
            local shore=ramp((.18-band)*6)
            c=mix(c,0x2e6536,plate*(.38*shore+.34*max(0,line)^4))
            c=mix(c,0xf5d443,.46*scale*temple+.34*hi*plate)
            local swipe=ramp(1.62-((x+.23)/.48)^2-((f-.847-.103*x)/.076)^2)
            c=mix(c,0xfff289,swipe*.85)
            width=width*(1+.039*facet*temple+.025*brow-.034*socket+.043*cheek)
            lower=1-.57*ramp((i-7)/1.12)*ramp(-f*8)
        end
        return p[1],p[3]+p[2]*f*lower,p[2]*z*width*(1-.095*socket),c
    end)
    local horns=g("horns","GildedHorns")
    local fins=g("fins","FlaringFrill")
    local eyes1=g("eyes","DragonEye")
    local brows=g("brow","Scales")
    for _,s in ipairs({-1,1}) do
        local a=-.405*s
        if court then
            -- Wrap towards the snout. The card's reverse cant hid the
            -- pupil under the brow when viewed along the breath axis.
            local normal=.508*s
            oval(eyes1,.538,.242,s*.817,.448,.339,.139,0x351725,0x33281b,10,16,-.174,normal)
            oval(eyes1,.573,.237,s*.851,.389,.276,.145,0xff8118,0xfff67b,10,16,-.128,normal)
            oval(eyes1,.712,.248,s*.931,.107,.217,.065,0x6d1c15,0x230d21,9,14,-.057,normal)
            highlight(eyes1,.722,.321,.985*s,.051,.061,-.112)
        else
            oval(eyes1,.513,.231,s*.824,.434,.323,.123,0x492a1b,0x31331a,10,16,-.184,a)
            oval(eyes1,.536,.243,s*.865,.376,.274,.131,0xff9829,0xfffb7b,10,16,-.139,a)
            oval(eyes1,.642,.233,s*1.012,.079,.201,.067,0x612422,0x280f1f,9,14,-.031,a)
            highlight(eyes1,.668,.316,1.067*s,.035,.043,0)
        end
        tube(brows,{{-.186,.656,s*.834,0},{.106,.705,s*.859,.159},{.392,.674,s*.867,.204},
            {.712,.491,s*.818,.198},{.934,.41,s*.697,.143},{1.061,.433,s*.623,0}},Y,19,11,0x3c4e24,0xabae50)
        oval(h,1.518,.264,s*.442,.239,.112,.149,court and 0x717a24 or 0x637026,court and 0xcadb4e or 0xb1ac4d,8,14,-.048,-.74*s)
        oval(h,1.557,.326,s*.459,.144,.091,.108,0x4d311f,0x271b1e,8,14,-.067,-.693*s)
        local horn={{-.375,.496,s*.492,0},{-.433,.739,s*.617,.264},
            {-.57,1.042,s*.741,.174},{-.814,1.331,s*.812,.068},{-.984,1.457,s*.825,0}}
        sweep(horns,horn,Z,court and 24 or 16,14,function(t,f,d,v,w)
            if court then
                local line=max(0,cos(38*t+.69*d))^4*(1-t)
                local low=1-.095*line
                local c=tint(0x973e18,0xffb62e,0xffef8b,.205+.861*t+.112*f+.043*d)
                c=mix(c,0x823022,.63*line+.37*ramp(-f*3.2)*(1-t))
                c=mix(c,0xffed88,.61*ramp((f-.51)*4)*ramp((.97-t)*2.6))
                return c,v*low,w*low
            end
            return tint(0xbb5524,0xffd439,0xfffa85,.076+.893*t+.163*f)
        end)
        local function at(x,y,z,r) return {x,y,z*s,r} end
        tube(jaw,{at(.006,-.241,.878,0),at(.377,-.132,.942,.062),at(.729,-.119,.866,.069),
            at(1.088,-.147,.701,.057),at(1.444,-.161,.623,.056),at(1.613,-.113,.468,0)},Y,21,9,0x462822,0x371e1b)
        for j=1,3 do
            local x=.267+j*.248
            local z=.934-.103*(j-1)
            local tooth={at(x,-.263,z-.045,0),at(x,-.148,z,.098),at(x+.003,-.068,z,.061),
                at(x-.043,j==2 and .126 or .065,z+.041,0)}
            if court then
                sweep(jaw,tooth,Z,10,12,function(t,f)
                    return mix(0xb97935,teeth,ramp(.15+1.24*t+.088*f))
                end)
            else tube(jaw,tooth,Z,7,8,0xe4c273,teeth) end
        end
        for j=1,3 do
            local x=-.41+.116*j
            oval(h,x,.276+.126*(j%2),s*1.017,.063,.056,.038,court and 0xae7921 or 0x727a2e,court and 0xffde59 or 0xc2bd59,5,7)
        end
    end
    oval(jaw,.426,-.414,0,1.031,.518,.951,court and 0x6b8132 or 0x727336,court and 0xd4d552 or 0xadae4a,14,24)
    oval(jaw,1.147,-.304,0,.544,.277,.711,court and 0x879331 or 0x807630,court and 0xd4d75c or 0xb5af52,11,18,.025)
    oval(jaw,1.114,-.099,0,.521,.132,.645,0x4f241a,0x741d25,9,16)
    tube(horns,{{1.213,.166,0,0},{1.384,.362,0,.178},{1.424,.574,0,.117},{1.437,.884,0,0}},Z,13,12,0xa98133,0xf5da71)
    for j=-3,3 do
        local a=j*.528
        local function pt(x,r,w,l) return {x,-r*cos(a),r*sin(a),w,l} end
        local flare=court and (.111+.138*cos(3*j)+.044*sin(1.4*j)) or 0
        blade(fins,{pt(-.509,.529,0,0),pt(-.916,.666,.253,.329),pt(-1.191,.818,.217,.338),
            pt(-1.424,.973+flare*.56,.141,.246),pt(-1.774-flare,1.021+flare,0,0)}, {0,-cos(a),sin(a)},
            court and {0x9c152a,0xf85b16,0xffcf3d} or {0xa71321,0xff4715,0xffbc2e},.159,court and 17 or 12,court and 16 or 12)
    end
    local base=g("foot","DragonRoot")
    foot(base,"Torch")
    tube(base,{{.079,.184,0,0},{.021,.527,0,court and .19 or .145},{-.585,.863,0,court and .163 or .136},
        {-.762,1.109,0,court and .177 or .156},{-.517,1.723,0,court and .214 or .149},{-.341,1.959,0,0}},Z,21,13,0x344525,0x9ca446)
    tube(base,{{-.552,.869,.025,0},{-.84,.828,.013,.114},{-1.016,.939,0,0}},Z,7,9,0x635927,0xe5b94b)
    tube(base,{{-.502,.883,0,0},{-.683,.803,0,.087},{-.748,.585,0,0}},Z,8,9,0x504420,0xf1c35a)
    tube(base,{{-.709,1.065,0,0},{-.868,1.147,0,.105},{-.978,1.365,0,0}},Z,8,9,0x5f5727,0xefcd6c)
    oval(g("flame","Breath"),1.48,-.241,0,.347,.253,.414,0xffaf07,0xfff778,10,18)
end
-- Each instance of an effect references the same frozen geometry. The ring is
-- genuinely hollow and the rind chip has different flesh and husk surfaces.
local function finish(list)
    for _,b in ipairs(list) do
        for _,p in ipairs(b.points) do
            p[5],p[6],p[7]=normalize(p[5],p[6],p[7])
        end
    end
    return list
end
-- Unit-sized optics. The court shares one frozen template per surface.
-- Mirrored bevels keep the cuts visible when the caster is on the right.
function Skin.frostFX(fiveOnly)
    local list={}
    local function batch(name)
        local g={joint=name,name=name,source="FrostOptics_"..name,freeze=true,points={},faces={}}
        list[#list+1]=g
        return g
    end
    local function panel(g,a,b,c,tone,k,inside)
        local x,y,z=cross(b[1]-a[1],b[2]-a[2],b[3]-a[3],c[1]-a[1],c[2]-a[2],c[3]-a[3])
        local plane=inside and x*inside[1]+y*inside[2]+z*inside[3] or 0
        if x*a[1]+y*a[2]+z*a[3]<plane then b,c=c,b end
        local function at(p)
            return vertex(g,p[1],p[2],p[3],mix(p[4],tone,k))
        end
        triangle(g,at(a),at(b),at(c))
    end
    if fiveOnly then
        -- Six broad windows. Each corner has its own pair of vertices so
        -- the narrow polished bevel can catch light without bleaching a face.
        local function crystal(name,heavy)
            local g=batch(name)
            local tail,tip={-.432,.019,-.021,0x2582dc},{.5,0,0,0xf1ffff}
            local rows={}
            local palette={0x317cda,0x57d6f8,0x1661b0,0x139bbb,0x468ce3,0x27c4f6}
            local function between(a,b,f,c)
                return {a[1]+(b[1]-a[1])*f,a[2]+(b[2]-a[2])*f,a[3]+(b[3]-a[3])*f,c}
            end
            for i=1,12 do
                local j=floor((i-1)/2)+1
                local a=(j-1)*pi/3+.152+.021*sin(4.17*j)+(i%2==0 and .057 or -.057)
                local skew=.038*sin(4.387*j)
                local w=.486+.011*cos(j*4.93)
                local c=palette[j]
                local function cut(x,r,k,col)
                    return {x,r*w*cos(a+k),r*w*sin(a+k),col}
                end
                rows[i]={
                    cut(-.391+skew*.39,.46,-.056,0x2172bd),
                    cut(-.315+skew,.823,-.031,0x6adaf4),
                    cut(-.208+skew*.81,.984,-.012,0xb9f8ff),
                    cut(-.077+skew,1,0,c),
                    cut(.043-skew,.965,.011,mix(c,0x0754ad,.39)),
                    cut((heavy and .19 or .152)+skew*.7,heavy and .772 or .826,.024,0x57c7ee),
                    cut(.283+skew*.82,.557,.039,0x92efff),
                    cut(.416+skew*.36,.225,.057,0x7cdaf5)
                }
            end
            for i,row in ipairs(rows) do
                local other=rows[i%12+1]
                local bevel=i%2==1
                local c=palette[floor((i-1)/2)+1]
                panel(g,tail,row[1],other[1],bevel and 0xcbffff or c,.57)
                for j=1,#row-1 do
                    local a,b,p,q=row[j],other[j],row[j+1],other[j+1]
                    local k=.5+.5*sin(i*2.27+j*.71)
                    local tint=bevel and mix(0x75daff,0xeeffff,k) or mix(c,0x155ec3,k*.46)
                    if not bevel and (j==4 or j==5 and i%4==0) then
                        -- A thin discontinuous fissure crossing the refraction
                        -- band. Subdivide the face instead of layering decals.
                        local u=between(a,p,.17+.46*k,0x2184bf)
                        local v=between(b,q,.81-.34*k,0x44cae9)
                        local l=between(u,p,.12,0xdeffff)
                        local r=between(v,q,.055,0x7edaff)
                        panel(g,a,b,u,tint,.54)
                        panel(g,b,u,v,0x084392,.43)
                        panel(g,u,v,l,0xd2ffff,.87)
                        panel(g,v,l,r,0x7de7ff,.79)
                        panel(g,l,r,p,tint,.26)
                        panel(g,p,r,q,tint,.39)
                    else
                        panel(g,a,p,b,tint,bevel and .881 or .257)
                        panel(g,b,p,q,tint,bevel and .78 or .487)
                    end
                end
                panel(g,row[8],tip,other[8],bevel and 0xffffff or c,bevel and .84 or .38)
            end
            -- Splintered sockets at the base. Their tips point aft.
            for i=1,heavy and 3 or 2 do
                local a=2.0944*i+.361+.149*sin(i*4.64)
                local function at(x,r,v,c)
                    return {x,r*cos(a)-v*sin(a),r*sin(a)+v*cos(a),c}
                end
                local high=(heavy and .468 or .485)-.024*(i-1)
                local heel=at(-.5+.044*(i-1),high,0,0xe9ffff)
                local top=at(-.139,high*.609,0,0x2c9bfb)
                local inside=at(-.303,high*.731,0)
                local band={at(-.314,high,.02,0xbdf9ff),at(-.358,high*.738,.109,0x2fc3ea),
                    at(-.293,high*.488,0,0x1960c0),at(-.331,high*.712,-.097,0x6edaff)}
                for j,p in ipairs(band) do
                    local q=band[j%4+1]
                    panel(g,heel,p,q,j==1 and 0xdeffff or 0x328bde,.42,inside)
                    panel(g,top,p,q,j==2 and 0x0b5bb8 or 0x71e6fc,.5,inside)
                end
            end
        end
        crystal("RimeDart",false)
        crystal("CrownLance",true)

        -- A bright needle and three narrow, uneven inclusions under the glass.
        local heart=batch("IceHeart")
        form(heart,18,8,function(t,a)
            local r=(.183+.034*sin(t*18))*sin(pi*t)^.71
            return t-.5,r*sin(a),r*cos(a),tint(0x4eb9ff,0xffffff,0xabfaff,t)
        end)
        for j=1,3 do
            local start=-.452+.062*j
            local phi=j*2.399
            form(heart,10,5,function(t,a)
                local k=phi+.193*sin(t*pi*2)
                local r=(.471-.031*j)*sin(pi*(.119+.807*t))
                local w=.062*sin(pi*t)^.78
                return start+t*(.497+.047*j),r*sin(k)+w*sin(a),r*cos(k)+w*cos(a),
                    tint(0x0959be,0x75f6ff,0xe4ffff,t)
            end)
        end

        -- An independent swept blade, with a hooked trailing point, dark
        -- underside and two pale bevels. Its local Y points away from the shaft.
        local blade=batch("PrismWing")
        local outline={{-.5,.461,0,0xd6ffff},{-.124,.492,0,0x94faff},{.163,.251,0,0x4ab8ff},
            {.5,-.482,0,0xfaffff},{.087,-.31,0,0x3588df},{-.276,-.196,0,0x1651a8},
            {-.188,.066,0,0x1777b8}}
        local inside={-.041,.084,0}
        for sign=-1,1,2 do
            local ring={}
            local crest={-.062,.117,sign*.5,0xf4ffff}
            for i,p in ipairs(outline) do
                ring[i]={p[1]*.897,p[2]*.818+.021,sign*.186,i==1 and 0xfcffff or 0x55dfff}
            end
            for i,p in ipairs(outline) do
                local j=i%#outline+1
                local c=i<=3 and 0xd6ffff or 0x156ac9
                panel(blade,p,outline[j],ring[i],c,.61,inside)
                panel(blade,ring[i],outline[j],ring[j],0x88ecff,.39,inside)
                panel(blade,ring[i],ring[j],crest,i==2 and 0x46e3ff or i>=4 and 0x1150ac or 0x197ed8,.63,inside)
            end
        end
        -- Two wisps with unequal taper and open slots. The interior stays
        -- bright, the outer edge darkens to cobalt as the tail evaporates.
        local jet=batch("PolarJet")
        form(jet,23,12,function(t,a)
            local x=(1-cos(pi*t))*.5
            local r=.58*x^1.97*(1-x^13)^.61*(1+.085*sin(3*a+7*x))
            local c=tint(0x319edd,0xb2faff,0xf7ffff,t)
            return x-.5,r*sin(a)+.027*sin(x*2*pi),r*cos(a),mix(c,0xffffff,.37+.349*cos(a*3+4*x))
        end)
        local veil=batch("AuroraSail")
        for i=0,1 do
            form(veil,22,8,function(t,a)
                local x=(1-cos(pi*t))*.5
                local k=x*3.31+.53*sin(x*6.45+i)+i*3.433+.11*sin(14*x)
                local w=(.094+.065*x+.035*sin(12*x+i*2))*sin(t*pi)^1.37
                local radius=(.066+.234*x^.82+.092*sin(x*pi*1.34))+sin(a)*w
                local z=cos(a)*w*.271
                local tone=tint(0x1645bd,i==1 and 0x1974ff or 0x17b8db,0xc3ffff,x)
                local c=mix(tone,0xaffffe,(.5+.5*sin(a))^3*.66)
                return .5-(1-x)*(1-i*.241),radius*cos(k)-z*sin(k),radius*sin(k)+z*cos(k),c
            end)
        end
        return finish(list)
    end
    -- A cupped, tapered crescent swept about the shot axis. The centre
    -- caves in as the tips sweep back along the incident trajectory.
    local crescent=batch("RimeArc")
    form(crescent,26,9,function(t,a)
        local angle=(t-.5)*3.96
        local band=sin(t*pi)
        local r=.866+cos(a)*(.028+.095*band)*band
        local x=.064-.369*(1-band)^1.24+.098*sin(a)*band
        local tone=tint(0x2a7ce5,0x5cdbf9,0xf4ffff,.49+.472*cos(a-.59))
        return x,r*cos(angle),r*sin(angle),mix(tone,0xb3faff,band*.234)
    end)
    local pearl=batch("GlacierGlass")
    form(pearl,19,32,function(t,a)
        local x=-cos(pi*t)
        local r=.5*sin(pi*t)*(.935+.214*x)
        local y,z=r*sin(a),r*cos(a)
        local base=mix(0x13b5d8,0x99faff,ramp(.74+1.11*y-.111*x))
        local stripe=exp(-((y-.108-.077*x)^2*17+(x+.073)^2*1.14))
        local rim=ramp((x-.48)*2.45)
        local col=mix(base,0xf6ffff,.98*stripe)
        col=mix(col,0x40c7e9,rim*.531)
        col=mix(col,0xfcffff,.92*exp(-((y-.408)^2*126+(x-.295)^2*13)))
        return .5*x,y,z,col
    end)
    -- Three closed streams with open air between them. The centre evaporates
    -- early and the two longer wisps curl back around its sides.
    local wake=batch("FrostWake")
    form(wake,13,12,function(t,a)
        local s=(1-cos(t*pi))*.5
        local r=.355*sin(pi*t)*(.233+.884*s)
        local col=tint(0x1aa1e1,0x96f4ff,0xffffff,t)
        return -.214+.714*s,r*sin(a),r*cos(a),col
    end)
    for sign=-1,1,2 do
        form(wake,17,8,function(t,a)
            local s=(1-cos(pi*t))*.5
            local twist=3.83*s+sign*.42
            local width=(.046+.127*s)*sin(pi*t)
            local offset=sign*(.175+.178*sin(pi*s)-.131*s)
            local h=offset+width*.69*sin(a)
            local z=width*1.21*cos(a)+sign*.163*(1-s)^2
            local c,sn=cos(twist),sin(twist)
            local tone=tint(0x146cb5,sign==1 and 0x2bb6fb or 0x49def3,0xeaffff,t)
            tone=mix(tone,0xeaffff,.639*ramp(.5+.5*sign*sin(a))*sin(t*pi))
            return .471-(1-s)*(sign==1 and .971 or .789),h*c+z*sn,z*c-h*sn,tone
        end)
    end
    -- Broken heights on a thin hollow crest. The empty centre leaves the
    -- player readable as the wave expands past them, even from overhead.
    local wave=batch("FrostWave")
    local surface={}
    for i=1,40 do
        local theta=(i-1)*pi/20
        local c,s=cos(theta),sin(theta)
        local rise=.064+.059*sin(5*theta)+.154*(.5+.5*cos(11*theta))^3
        local row={}
        surface[i]=row
        for j=1,8 do
            local a=(j-1)*pi/4
            local y=rise*(1+sin(a))
            local r=.449+(.011+.115*rise)*cos(a)+.026*y+.01*sin(7*theta)
            local tone=tint(0x147ec8,0x42cdf9,0xd9ffff,.5+.5*sin(a))
            row[j]=vertex(wave,c*r,y,s*r,tone)
        end
    end
    for i=1,40 do
        local a,b=surface[i],surface[i%40+1]
        for j=1,8 do
            local k=j%8+1
            triangle(wave,a[j],a[k],b[k])
            triangle(wave,a[j],b[k],b[j])
        end
    end
    local function spear(key,nose,thin)
        local g=batch(key)
        local n=thin and 4 or 8
        local tip={.50,0,0,0xfaffff}
        local tail={-.5,0,0,0x339ada}
        local tones={0x49c6fb,0xffffff,0x87f2ff,0xccffff,0x36bcfe,0x176dca,0x1077c7,0x8bebff}
        local a,b,d={},{},{}
        for i=1,n do
            local angle=(i-1)*pi*2/n
            local y,z=sin(angle)*.5,cos(angle)*.5
            a[i]={-.408,y*.57,z*.57,0x377dc3}
            b[i]={nose-.038,y,z,tones[i]}
            d[i]={nose+.036,y*.963,z*.963,0xd6ffff}
        end
        for i=1,n do
            local j=i%n+1
            local c=tones[i]
            panel(g,tail,a[i],a[j],0xaceefe,.33)
            panel(g,a[i],b[i],a[j],c,.57)
            panel(g,b[i],b[j],a[j],i%2==1 and 0xcaffff or c,.41)
            panel(g,b[i],d[i],b[j],0xe7ffff,.55)
            panel(g,d[i],d[j],b[j],0xffffff,.63)
            panel(g,d[i],tip,d[j],c,.59)
        end
    end
    spear("QuartzBlade",-.167,false)
    spear("FrostShard",-.082,true)
    local function bevel(name,edge,flat)
        local g=batch(name)
        local function at(p,w,h,c)
            local x,y=p[1]*w,p[2]*w
            if flat then return {x,h,y,c} end
            return {x,y,h,c}
        end
        for _,sign in ipairs({-1,1}) do
            local r,b,f={},{},{}
            local centre=at({0,0},1,.5*sign,flat and 0x55aff5 or 0x2371cb)
            for i,p in ipairs(edge) do
                local pale=(i%2==0 and 0xe8ffff or 0x80e7ff)
                r[i]=at(p,1,0,0x0c5cbb)
                b[i]=at(p,.943,.279*sign,pale)
                f[i]=at(p,.824,.391*sign,flat and 0x7ebfff or 0x35c3ff)
            end
            for i=1,#edge do
                local j=i%#edge+1
                local tone=i%3==0 and 0xeaffff or i%3==2 and 0x80eaff or 0x1466be
                panel(g,r[i],r[j],b[i],0x046ccf,.39)
                panel(g,b[i],r[j],b[j],tone,.52)
                panel(g,b[i],b[j],f[i],tone,.64)
                panel(g,f[i],b[j],f[j],0xf2ffff,.49)
                panel(g,centre,f[i],f[j],tone,flat and .25 or .38)
            end
        end
    end
    bevel("IceMirror",{{0,.5},{.5,.312},{.5,-.312},{0,-.5},{-.5,-.312},{-.5,.312}},false)
    bevel("IceFloe",{{-.5,.036},{-.395,.336},{-.18,.487},{.09,.376},{.211,.494},{.47,.321},
        {.5,-.145},{.252,-.44},{.041,-.347},{-.223,-.5},{-.439,-.247}},true)
    return finish(list)
end
-- Separate jaw, plated tail sections and wings share the same authored scale.
-- The flight and the cinematic use exactly the same shoulder and hinge origins.
-- Remap the authored temperature at each vertex before freezing a blue
-- template. MeshPart.Color alone multiplies the old red channel into mud.
local spectrum={0x111633,0x1a2455,0x242c96,0x1647d3,0x0067ef,0x0999fd,0x21bcff,0x62dfff,0xbaf6ff}
local function blueSurface(list)
    for _,b in ipairs(list) do
        b.source="Azure_"..b.source
        local smoke=b.name=="DrakeSmoke" or b.name=="WarmAsh"
        local bed=b.name=="ScorchBed"
        local plume=b.name=="SerpentBlaze" or b.name=="SerpentPlume" or b.name=="SerpentSurge"
        local breath=b.name=="FlameHeart" or b.name=="BreathStream" or b.name=="FlameCurl"
        for _,p in ipairs(b.points) do
            local c=p[4]
            local r,g,h=floor(c/65536),floor(c/256)%256,c%256
            local a=unit((.32*r+.55*g+.13*h)/255)
            if plume or breath then
                -- Preserve fine ridges without turning the upper surfaces
                -- into a single white patch as the dragon rolls in sunlight.
                local channel=sin(6*p[1]+4*p[2]+7*p[3])
                a=a*(1-(plume and .083 or .058)*a)+.044*channel
            end
            local u=unit((a-.10)/.88)*(#spectrum-1)
            local i=min(#spectrum-1,1+floor(u))
            if smoke then p[4]=mix(0x233154,0xaac5db,a*a)
            elseif bed then p[4]=mix(0x14172a,0x3a4d80,a)
            else p[4]=mix(spectrum[i],spectrum[i+1],u-i+1) end
        end
    end
end

-- A forked, tapering ribbon and an open pressure crescent. Both have real
-- thickness and two fine ridges, so they still read when viewed edge-on.
local function currents(part)
    local strand=part("Ribbon")
    sweep(strand,{{-1,.18,-.22,0},{-.81,.059,-.16,.024,.044},
        {-.59,-.036,.086,.054,.12},{-.35,.062,.168,.108,.17},
        {-.164,.142,.078,.091,.122},{0,0,0,0}},Y,26,10,function(t,f,g)
        return tint(0x2636ac,0x008bff,0xb8f8ff,.21+.49*t+.33*f-.24*g*g)
    end)
    tube(strand,{{-.916,.142,-.186,0},{-.64,.02,.042,.013},{-.374,.154,.158,.024},
        {-.21,.236,.102,.02},{-.088,.196,.066,0}},Y,16,6,0x149aff,0xccfcff)
    tube(strand,{{-.8,.13,.39,0},{-.63,.072,.32,.021},{-.43,.111,.236,.043},
        {-.278,.109,.141,0}},Y,12,6,0x134eef,0x56deff)
    local crescent=part("Crescent")
    for j=1,3 do
        local arc={}
        for n=0,12 do
            local u=n/12
            local a=(u-.5)*1.96+.21*(j-1)
            local k=sin(pi*u)
            local r=1-.087*(j-1)-.083*(1-u)^2
            local y=.014+.096*k*k+.096*(1-u)^3+.038*(j-1)
            arc[n+1]={r*cos(a),y,r*sin(a),k*(j==1 and .063 or .031),k*(j==1 and .048 or .015)}
        end
        sweep(crescent,arc,Y,30,7,function(t,f,g)
            return tint(0x263bba,0x067bff,0x99efff,.39+.29*f+.26*sin(pi*t)+.11*(j-1)-.25*g*g)
        end)
    end
end

-- The thin hot streak follows the same changing cross-section as the darker
-- folds. At a grazing angle the two separate crests still have thickness.
local function blueJet(b,p,guide,n,m,heat)
    sweep(b,p,guide,n,m,function(t,f,g,h,w,a)
        local crest=sin(pi*t)
        local phase=3*a+5.1*t+.73*sin(8*t+heat)
        local roll=sin(phase)
        local inner=.5+.5*cos(2*a-4.4*t+.84*sin(pi*t))
        local curl=.55*roll+.45*sin(phase*2-2.8*t)
        local ridge=unit(.35+.33*f+.21*roll+.16*inner+heat-.28*(1-crest)^2-.14*g*g)
        local col=tint(0x112687,0x006bea,0x4ad9ff,ridge)
        col=mix(col,0xdbfcff,unit((inner-.63)*3)*unit(.31+.67*f+.27*roll)*crest)
        return col,h*(.86+.16*curl),w*(.85+.12*roll+.13*inner)
    end)
end

-- Flame folds use a cooler curling lip and a hot interior. Their cross
-- section rises into two uneven crests and pinches between them.
local function foldFire(b,p,guide,n,m,energy)
    sweep(b,p,guide,n,m,function(t,f,g,h,w,a)
        local roll=3*a+3.8*t+.73*sin(5*t)
        local fold=.5+.5*cos(roll)
        local flute=.5+.5*cos(2*a-2.15*t+.38)
        local glow=unit(energy+.12+.21*f+.23*fold+.18*flute-.26*t^3)
        local shade=tint(0x30218c,0x1553ed,0x1ddcff,glow)
        local hot=unit((flute-.52)*2.4)*unit(.49+.33*f+.57*energy)*sin(pi*t)^.58
        return mix(shade,0xd4ffff,hot),h*(.766+.32*fold+.116*sin(roll*2)),w*(.801+.224*flute+.065*sin(roll))
    end)
end

-- Model the lip of the advancing front as overlapping, torn crests. Each
-- tip reaches the old impact plane without a solid rod across the fan.
local function blueBreath(jet,crest,curl)
    -- Five staggered curls share a flared base. No row of rounded caps.
    for j=-2,2 do
        local z=j*.387
        local k=.5+.5*sin(2.37*j+.47)
        local x=-.492*z*z-.109*k
        local y=.133+.17*k
        local bias=.13*sin(4.37*j+.6)
        local z1=z+.081*bias
        foldFire(crest,{{x-1.093,.011,z*.57,0},{x-.719,.059,z*.748,.118,.103},
            {x-.427,.079,z*.943,.197,.148},{x-.219,y*.95,z1,.148,.148},
            {x-.083,y+.138,z1+bias*.347,.111,.101},{x-.043,y+.311,z1+bias,.079,.064},
            {x-.149,y+.467+.064*k,z1+bias*1.27,.049,.042},
            {x-.364,y+.608+.116*k,z1+.157*bias,0}},Z,24,13,.169)
        foldFire(crest,{{x-.711,.04,z*.802,0},{x-.362,.181,z,.084,.113},
            {x-.129,.189,z-.082,.061,.096},{x+.024,.273,z+bias*.34,.041,.043},
            {x+.116,.471,z+bias*.53,0}},Z,15,8,.484)
    end
    foldFire(curl,{{-1.138,.061,0,0},{-.862,.099,.054,.114,.107},
        {-.638,.036,.023,.183,.217},{-.414,.056,-.04,.219,.234},
        {-.193,.17,-.037,.126,.161},{-.055,.343,.039,.093,.105},
        {-.037,.536,.096,.062,.066},{-.132,.741,.084,.032,.043},
        {-.317,.92,-.079,0}},Z,27,13,.151)
    foldFire(curl,{{-.788,.025,.037,0},{-.495,.104,.068,.082,.107},
        {-.329,.296,.083,.071,.061},{-.421,.498,.137,.041,.047},
        {-.61,.728,.053,0}},Z,17,8,.431)
    -- Recessed blue folds beneath the white-hot moving filaments.
    form(jet,42,32,function(t,a)
        local f,g=sin(a),cos(a)
        local twist=3*a+9.5*t+.47*sin(8.15*t)
        local flare=.5+.5*cos(5*a-7.6*t)
        local rib=sin(twist)
        local r=(.087+.78*t^.88)*sin(pi*t)^.37*(1+.185*rib+.125*flare)
        local c=tint(0x111f89,0x074cd2,0x0dbdff,.33+.184*f+.23*rib+.27*flare-.22*g*g)
        return t-1,.081*sin(pi*t*3)+r*f,r*g,c
    end)
    for _,sign in ipairs({-1,1}) do
        for j=0,1 do
            local p={}
            for i=0,12 do
                local t=i/12
                local u=t*(.878-.078*j)
                local amp=sin(pi*t)
                p[i+1]={u-.994,(.061+.41*u)*(.81+.42*sin(7*t+sign*1.59+j*1.1)),
                    sign*(.018+u*(.59+.221*j+.097*cos(t*8+sign))),amp*.049,amp*(.024+.024*t)}
            end
            tube(jet,p,Y,26,6,0x0754ee,j==0 and 0x8deaff or 0x11bfff)
        end
    end
end

-- Short flame arcs with separated tips leave windows onto the crater.
-- All arcs live on a single template. The pressure pulse scales the height.
local function fireSkirt(b)
    for j=1,15 do
        local wick,edge={},{}
        local angle=2*pi*j/15+.043*sin(j*3.51)
        local lift=.65+.235*cos(3.79*j)+.137*sin(2.1*j)
        for k=0,10 do
            local t=k/10
            local a=angle+.58*t+.068*sin(6.28*t)
            local r=.807+.135*t+.042*sin(t*6+j*2.1)
            local reach=sin(pi*t)^.69*(1.54-t)
            local height=.043+.13*sin(pi*t)+lift*t^3
            wick[k+1]={r*cos(a),height,r*sin(a),.114*reach,.058*reach}
            edge[k+1]={(r+.033)*cos(a),height+.079*reach,(r+.033)*sin(a),.033*reach,.012*reach}
        end
        blueJet(b,wick,Y,16,9,.09)
        tube(b,edge,Y,12,6,0x0c86f3,0xb3f9ff)
    end
end

-- The muzzle has a high lip, a low bridge and a steep raised brow.
-- Both blue casts use this head in +X space. Its nose is the contact point.
local function blueHead(b)
    sweep(b,{{1.68,.103,0,0},{1.561,.164,0,.134,.282},{1.367,.162,0,.239,.437},
        {1.056,.196,0,.256,.509},{.73,.301,0,.363,.619},{.319,.435,0,.602,.844},
        {-.092,.37,0,.724,.884},{-.566,.18,0,.66,.78},{-1.08,.103,0,.451,.569},{-1.69,.18,0,0}},
        Y,44,24,function(t,f,g,h,w,a)
            local valley=cos(a*3+3.6*t)
            local lip=unit((.13-f)*4)*(1-ramp((t-.36)*3.4))
            local heat=.35+.27*f+.105*valley+.291*lip+.116*sin(pi*t)
            local c=tint(0x251469,0x1242ce,0x32d9ff,heat)
            local ridge=(1-ramp(t*2.09))*cos(a*4)
            return mix(c,0x92faff,lip*.65),h*(.884+.07*valley+.076*f+.094*ridge),w*(.949+.086*valley+.085*ridge)
        end)
    foldFire(b,{{1.666,.117,0,0},{1.38,.361,0,.083,.232},{1.023,.429,0,.061,.174},
        {.676,.687,0,.118,.203},{.333,.984,0,.132,.347},{-.123,1.098,0,.15,.326},
        {-.634,1.056,0,.114,.172},{-1.191,1.373,.02,0}},Y,28,10,.40)
    for side=-1,1,2 do
        local function p(x,y,z,r,w) return {x,y,z*side,r,w} end
        -- A curling cheek flame separates the jaw from the forked crown.
        foldFire(b,{p(1.388,.107,.297,0),p(.78,.087,.542,.127,.141),
            p(.293,.209,.785,.25,.193),p(-.29,.345,.919,.322,.244),
            p(-.671,.519,1.154,.246,.219),p(-1.036,.565,1.374,.193,.148),
            p(-1.507,.426,1.528,.091,.085),p(-1.975,.566,1.64,0)},Y,27,12,.094)
        foldFire(b,{p(.862,.384,.295,0),p(.584,.622,.476,.171,.185),
            p(.132,.81,.733,.222,.28),p(-.293,.779,.927,.155,.201),
            p(-.848,.911,1.244,.098,.12),p(-1.153,1.19,1.471,0)},Y,21,10,.33)
        foldFire(b,{p(.143,-.037,.476,0),p(-.339,-.069,.719,.302,.211),
            p(-.866,-.04,.934,.232,.207),p(-1.368,.122,1.032,.169,.141),
            p(-1.882,.128,1.239,.123,.132),p(-2.31,.338,1.447,0)},Y,21,10,.017)
        tube(b,{p(1.604,.077,.128,0),p(1.331,.033,.423,.043),p(.938,.055,.544,.045),
            p(.435,.144,.826,.065),p(-.178,.337,1.142,.066),p(-.762,.515,1.299,.051),
            p(-1.182,.558,1.511,.032),p(-1.83,.551,1.605,0)},Y,26,7,0x079aff,0xd7ffff)
    end
end

local function blueParts(part,jaw)
    -- A short S-shaped lick, with its hot inner curl visible through the cleft.
    local wick=part("DrakeWick")
    foldFire(wick,{{.191,-.076,0,0},{.013,.052,0,.13,.127},
        {-.224,.193,.018,.184,.204},{-.449,.26,.063,.122,.168},
        {-.536,.475,.122,.086,.083},{-.683,.638,.107,.064,.095},
        {-.839,.662,.081,.035,.055},{-1.046,.793,.048,0}},Z,20,10,.418)
    foldFire(wick,{{.123,-.064,0,0},{-.168,.15,-.039,.076,.098},
        {-.413,.228,-.088,.083,.101},{-.667,.244,-.173,.051,.065},
        {-.723,.408,-.192,.036,.063},{-.917,.509,-.134,0}},Z,15,8,.104)
    tube(wick,{{.1,.057,0,0},{-.178,.274,.047,.069},
        {-.32,.388,.091,.05},{-.483,.474,.111,.032},
        {-.561,.566,.099,0}},Z,12,7,0x33eaff,0xf3ffff)
    foldFire(jaw,{{1.558,-.124,0,0},{1.371,-.242,0,.098,.218},
        {1.139,-.334,0,.15,.405},{.567,-.384,0,.194,.446},{.077,-.398,0,.27,.611},
        {-.539,-.284,0,.209,.524},{-.964,-.192,0,.116,.301},{-1.529,.066,0,0}},Y,28,14,.24)
    foldFire(jaw,{{.519,-.36,0,0},{.22,-.576,0,.122,.281},{-.102,-.694,0,.115,.169},
        {-.591,-.669,0,.092,.126},{-1.283,-.864,0,0}},Y,16,9,.113)
    local horns=part("DrakeAntlers")
    for side=-1,1,2 do
        local function p(x,y,z,h,w) return {x,y,z*side,h,w} end
        -- Open forks keep a wedge of sky visible between horn and mane.
        foldFire(horns,{p(.203,.536,.335,0),p(-.038,.885,.562,.243,.232),
            p(-.349,1.27,.812,.2,.204),p(-.766,1.521,1.052,.146,.156),
            p(-1.223,1.568,1.191,.137,.13),p(-1.568,1.648,1.324,.092,.108),
            p(-1.946,1.962,1.469,.062,.057),p(-2.441,2.201,1.587,0)},Y,29,12,.327)
        foldFire(horns,{p(-.337,1.229,.809,0),p(-.625,1.469,.949,.147,.14),
            p(-.735,1.803,.933,.113,.111),p(-.944,2.086,.951,.058,.072),
            p(-1.34,2.384,1.004,0)},Z,16,9,.374)
        tube(horns,{p(.04,.91,.536,0),p(-.312,1.378,.744,.072),p(-.693,1.631,1.051,.051),
            p(-1.296,1.666,1.213,.043),p(-1.631,1.763,1.352,.034),p(-2.394,2.166,1.57,0)},
            Y,23,7,0x1cd6ff,0xecffff)
        local whisker=part(side>0 and "DrakeWhiskerR" or "DrakeWhiskerL")
        -- The filament rotates about the corner of the muzzle.
        foldFire(whisker,{p(.116,0,-.154,0),p(0,0,0,.046,.055),p(-.267,-.08,.427,.057,.066),
            p(-.881,-.291,.938,.048,.057),p(-1.616,-.32,1.18,.043,.046),
            p(-2.342,-.11,1.369,.04,.038),p(-2.973,.259,1.588,.023,.026),
            p(-3.687,.393,1.775,0)},Y,30,7,.60)
        local arm=part(side>0 and "DrakeClawR" or "DrakeClawL")
        foldFire(arm,{p(-.27,.32,-.07,0),p(-.23,.097,.077,.238,.234),
            p(-.26,-.247,.184,.212,.243),p(-.299,-.406,.341,.201,.195),
            p(-.039,-.527,.437,.142,.159),p(.28,-.546,.513,.168,.237),
            p(.422,-.611,.583,0)},Z,23,11,.131)
        for j=-1,1 do
            local d=.84-.134*abs(j)
            foldFire(arm,{p(.073,-.56,.49,0),p(.361,-.556,.553+j*.126,.11,.119),
                p(d-.169,-.571,.584+j*.224,.091,.074),p(d,-.712,.602+j*.308,.056,.055),
                p(d+.04,-.946,.621+j*.349,0)},Z,13,8,.432)
        end
    end
end

-- A thin scalloped sail under each leading flame. The tips project
-- past the membrane and the open area behind the wrist remains visible.
local function blueWing(b,veil,side)
    local function p(x,y,z,h,w) return {x,y,z*side,h,w} end
    foldFire(b,{p(-.07,-.03,-.127,0),p(-.04,.129,.29,.213,.337),
        p(.068,.394,.981,.181,.269),p(.101,.605,1.582,.129,.212),
        p(-.161,.75,2.302,.109,.221),p(-.713,.87,2.911,.094,.174),
        p(-1.374,1.038,3.4,.068,.094),p(-2.076,1.442,3.888,0)},Y,30,11,.21)
    for j=0,2 do
        local z=.39+j*.77
        local y=.181+.289*j
        local tip=-2.083-.694*j
        foldFire(b,{p(.076,y,z-.213,0),p(-.16,y+.027,z,.139,.227),
            p(-.74,y-.028,z+.25,.146,.323),p(tip*.57,y-.123,z+.411,.125,.336),
            p(tip*.766,y-.075,z+.584,.077,.19),p(tip*.91,y+.199,z+.69,.042,.114),
            p(tip,y+.254,z+.927,0)},Y,23,11,.258-.026*j)
        tube(b,{p(-.044,y+.038,z-.074,0),p(-.293,y+.161,z+.05,.038),
            p(-.748,y+.102,z+.214,.044),p(tip*.59,y+.015,z+.423,.061),
            p(tip*.777,y+.037,z+.556,.041),p(tip*.921,y+.226,z+.715,.026),
            p(tip,y+.254,z+.927,0)},Y,21,7,0x0c8cff,0xd5feff)
    end
    -- +Z and -Z wind in opposite directions, with the same upward normal.
    form(veil,52,18,function(t,a)
        local f,g=sin(a),cos(a)
        local z=t*3.52
        local hot=sin(pi*t)^.53
        local cut=.5+.5*cos(2*pi*(t*4.37-.424+.044*sin(13*t)))
        local reach=(.897+1.121*t+.641*cut^2.9)*hot
        local front=.019-.18*t-1.406*t^3.28
        local u=.5+.5*g*side
        local x=front-u*reach
        local y=.051+1.08*t+hot*(.21-.47*u+.16*sin(8*t+u*2.64)*u)
        local stripe=.5+.5*sin(6*pi*t-2.34*u)
        local c=tint(0x372193,0x1366ed,0x45eaff,.093+.57*(1-u)+.394*stripe-.165*cut)
        return x,y+.071*f*hot,z*side,c
    end)
end

-- The belly flattens into a shallow keel and turns up at the flanks.
local function blueRib(b)
    sweep(b,{{.447,0,0,0},{.246,.009,0,.393,.455},{.022,.012,0,.494,.551},
        {-.261,-.014,0,.483,.542},{-.56,-.012,0,.411,.418},
        {-.772,.048,0,.233,.292},{-.981,.152,0,0}},Y,16,20,function(t,f,g,h,w,a)
        local crease=.5+.5*cos(5*a+.36*sin(3.1*t))
        local stripe=.5+.5*cos(3*a-.78)
        local relief=.86+.20*crease+.097*stripe
        local col=tint(0x292095,0x1855e7,0x28ceff,.11+.38*crease+.24*f+.23*stripe)
        col=mix(col,0xc5ffff,unit((f-.734)*3)*.82)
        return col,h*relief*(f>0 and 1.02 or .664)+.043*g*g,w*relief
    end)
    for _,p in ipairs(b.points) do p[5]=p[5]*.085 end
end

function Skin.dragonFX(blue)
    local list={}
    local function part(name)
        local b={joint=name,name=name,source="DragonFX_"..name,freeze=true,points={},faces={}}
        list[#list+1]=b
        return b
    end
    local body=part("SunDrake")
    local jaw=part("DrakeJaw")
    local ember,scarlet,honey,lemon=0x6f1029,0xf33414,0xff8d17,0xffdb72
    -- A tapered flame in three temperatures. The leading point stays
    -- over the same contact, while the forks and whiskers sweep back.
    local function tongue(b,p,hot,n,m)
        sweep(b,p,Y,n or 16,m or 10,function(t,f,g,h,w,a)
            local ridge=.47+.32*f+.17*cos(3*a+t*5)-.33*t*t
            local c=hot and tint(0xce280c,0xff9711,0xffe879,ridge+.23)
                or tint(0x790e2c,0xdf2318,0xff8719,ridge+.07)
            return c,h*(1+.09*sin(3*a+t*6)),w*(1+.067*cos(4*a+t*9))
        end)
    end
    if not blue then
        tongue(body,{{1.69,.031,0,0},{1.34,.105,0,.33,.48},{.73,.135,0,.534,.687},
            {-.056,.196,0,.756,.806},{-.68,.053,0,.604,.772},{-1.25,.14,0,.39,.5},
            {-1.94,.401,0,0}},false,28,20)
        tongue(body,{{1.673,.053,0,0},{1.18,.489,0,.134,.318},{.31,.805,0,.248,.432},
            {-.16,.93,0,.209,.446},{-.78,1.02,0,.137,.16},{-1.55,1.41,0,0}},true,20,12)
        tongue(jaw,{{1.54,-.212,0,0},{1.13,-.303,0,.145,.266},{.482,-.433,0,.236,.49},
            {-.093,-.493,0,.246,.529},{-.881,-.324,0,.179,.327},{-1.64,-.129,0,0}},true,19,14)
        for _,sg in ipairs({-1,1}) do
            local function v(x,y,z,w,r) return {x,y,z*sg,w,r} end
            tongue(body,{v(.41,.53,.24,0),v(.138,.749,.486,.268,.284),v(-.335,1.11,.651,.191,.196),
                v(-1.01,1.22,.826,.135,.101),v(-1.45,1.6,.978,.087),v(-1.928,1.87,1.096,0)},true,21)
            tongue(body,{v(-.46,.74,.689,0),v(-.801,1.191,.739,.177),
                v(-1.017,1.564,.768,.096),v(-1.452,1.98,.857,0)},false)
            tongue(body,{v(1.42,.08,.208,0),v(.862,.113,.601,.145,.13),
                v(.175,.029,.807,.211,.202),v(-.647,.209,.883,.244,.214),
                v(-1.433,.25,1.189,.171,.139),v(-2.416,.612,1.376,0)},false,22)
            tongue(body,{v(1.29,.164,.236,0),v(.731,.375,.506,.116,.135),
                v(.109,.36,.798,.102,.116),v(-.616,.48,.941,.096,.099),v(-1.69,.757,1.272,0)},true)
            tube(body,{v(1.374,.095,.292,0),v(1.012,.04,.672,.064),v(.483,-.146,1.031,.051),
                v(-.263,-.13,1.391,.044),v(-1.115,.127,1.588,.033),v(-1.921,.126,1.834,0)},Y,20,7,0xff7611,lemon)
            tongue(jaw,{v(.913,-.254,.188,0),v(.234,-.418,.443,.132,.116),
                v(-.325,-.339,.589,.192,.13),v(-1.063,-.127,.774,.099),v(-1.679,-.18,.938,0)},false)
            -- Each forelimb pivots about its shoulder. Three curved, separated
            -- claws give the dive a readable silhouette from both directions.
            local arm=part(sg>0 and "DrakeClawR" or "DrakeClawL")
            sweep(arm,{v(-.138,.166,0,0),v(-.186,-.112,.197,.164),
                v(-.303,-.379,.293,.13),v(-.074,-.562,.409,.177),
                v(.214,-.681,.468,.108),v(.428,-.653,.517,.153,.192),
                v(.591,-.642,.524,0)},Z,18,12,function(t,f,g)
                return tint(ember,scarlet,honey,.246+.397*t+.134*f*sg+.123*g)
            end)
            for j=-1,1 do
                local d=.56-.066*abs(j)
                tube(arm,{v(.297,-.615,.505,0),v(.47,-.665,.516+j*.123,.079),
                    v(d+.141,-.736,.52+j*.164,.063),v(d+.243,-.956,.542+j*.197,0)},
                    Z,9,8,0xf6790b,lemon)
            end
            local w=part(sg>0 and "SolarWingR" or "SolarWingL")
            -- Overlapping swept lobes leave slots of air between the tips.
            -- Each pale leading edge stays attached to the moving shoulder.
            tongue(w,{v(0,0,0,0),v(.047,.21,.41,.245,.37),v(-.026,.418,1.038,.291,.623),
                v(-.338,.586,1.857,.217,.565),v(-1.113,.625,2.758,.153,.374),
                v(-1.856,.812,3.023,.078,.14),v(-2.441,1.061,3.65,0)},false,25,12)
            tube(w,{v(.076,.09,0,0),v(.266,.412,.743,.138),v(.111,.678,1.621,.131),
                v(-.628,.781,2.457,.106),v(-1.549,.893,2.884,.075),v(-2.44,1.06,3.64,0)},Y,22,9,honey,0xffffca)
            for j=0,3 do
                local u=j/3
                local z=.49+.539*j
                local x=-.08-.536*u*u
                local tip=-2.111-1.154*u-.35*sin(j*2.31)
                local h=.13+.46*u
                tongue(w,{v(x+.18,h,z-.37,0),v(x-.211,h-.053,z,.169,.48),
                    v(x-.78,h-.09,z+.181,.218,.445),v(tip+.923,h-.225,z+.369,.166,.36),
                    v(tip+.338,h-.099,z+.393,.093,.157),v(tip,h+.03+.23*u,z+.681,0)},false,15,10)
                tongue(w,{v(x+.132,h+.126,z-.431,0),v(x-.39,h+.169,z,.098,.212),
                    v(x-.971,h+.079,z+.217,.1,.212),v(tip+.61,h-.034,z+.384,.066,.104),
                    v(tip-.14,h+.187,z+.581,0)},true,13,8)
            end
        end
        tube(body,{{.46,.532,0,0},{.016,.791,0,.202},{-.283,.855,0,.139},
            {-.66,1.067,0,0}},Z,10,10,scarlet,honey)
    end
    -- Adjacent sections overlap at the joint so the belly stays closed in a turn.
    local tail=part("DrakeScale")
    if not blue then
        sweep(tail,{{-.66,.031,0,0},{-.49,0,0,.277,.289},{-.241,0,0,.368,.384},
            {.118,0,0,.412,.415},{.365,0,0,0}},Y,10,14,function(t,f,g)
            return tint(ember,scarlet,honey,.478-.264*f+.107*cos(9*t)+.18*cos(g*8))
        end)
        tube(tail,{{.104,.152,0,0},{-.038,.351,0,.18},{-.216,.513,0,.12},
            {-.477,.742,0,0}},Z,9,8,0xe4370f,0xffcd23)
        tongue(tail,{{.27,.18,0,0},{.038,.379,0,.096,.169},{-.31,.412,0,.104,.116},
            {-.62,.66,0,.069,.089},{-.987,.838,0,0}},true,9,7)
        oval(tail,-.082,-.289,0,.321,.134,.302,0xff8210,lemon,6,10,.106)
        for side=-1,1,2 do
            blade(tail,{{.293,.069,side*.199,0},{.048,.152,side*.364,.056,.162},
                {-.137,.21,side*.357,.058,.146},{-.532,.294,side*.347,0}},
                Z,{0x9a1221,0xf74b0c,0xffae13},.17,9,8)
        end
    end
    -- Low, irregular footprints. Scale the longitudinal extent separately
    -- from the hazardous width. Embers are a second surface that can go cold.
    local ash,coal=part("ScorchBed"),part("ScorchCoal")
    form(ash,24,14,function(t,a)
        local g=cos(a)
        local fray=.88+.078*sin(27*t+2*g)+.049*cos(51*t-5*g)
        local r=sin(pi*t)^.24
        local c=tint(0x392228,0x6a3721,0xb27a2e,.183+.713*abs(g)^4+.064*sin(32*t+g*5))
        return t-.5,.018*r*sin(a),.5*r*g*fray,c
    end)
    -- One meandering fissure with unequal branches and scattered live coals.
    -- Keep some black earth between them, even in the hottest part of the wake.
    local function emberTint(t,f,g)
        return tint(0xa3220c,0xff5910,honey,.413+.24*f+.223*cos(t*18+g))
    end
    sweep(coal,{{-.54,0,-.012,0},{-.21,0,.076,.012,.084},{-.139,0,-.024,.013,.055},
        {.085,0,-.087,.009,.111},{.284,0,.059,.013,.06},{.53,0,0,0}},Y,22,8,emberTint)
    sweep(coal,{{-.397,0,.292,0},{-.225,0,.164,.009,.037},{-.014,0,.193,.011,.041},
        {.235,0,-.066,0}},Y,13,8,emberTint)
    sweep(coal,{{-.464,0,-.11,0},{-.294,0,-.159,.008,.047},{-.223,0,-.269,.009,.034},
        {.076,0,-.302,0}},Y,12,8,emberTint)
    oval(coal,.351,0,-.213,.075,.014,.042,0xc32908,0xffcb23,5,7)
    oval(coal,.202,0,.27,.034,.012,.03,0xd43309,0xff990d,5,7)
    oval(part("DrakeSmoke"),0,0,0,1,.87,1,0x573834,0xd0a579,7,9)
    -- A tapered stream spans the gap between the lips and the moving wave.
    -- Width, depth and length can be scaled independently in the shot frame.
    local jet=part("BreathStream")
    if not blue then
        form(jet,32,24,function(t,a)
            local f,g=sin(a),cos(a)
            local rib=sin(4*pi*t+3*a+.63*sin(3*pi*t))
            local r=(.124+.876*t^.87)*sin(pi*t)^.33*(1+.205*rib+.098*sin(5*a-7*t))
            local c=tint(0xe63809,0xff8b04,0xffdc23,.431+.189*f+.192*rib-.25*g*g)
            return t-1,.137*sin(pi*t*3)+r*f,r*g,c
        end)
    end
    -- Three tapered branches share a throat. Recess the sides so orange folds
    -- remain visible between the hot tongues from the elevated court camera.
    local heart=part("FlameHeart")
    local function goldCore(t,f,g)
        return tint(0xff6904,0xffc50b,0xfff488,.83+.245*f-.286*g*g+.115*sin(t*12+g*4)-.1*t)
    end
    sweep(heart,{{-1,0,0,0},{-.861,.104,0,.159,.087},{-.652,.168,-.031,.233,.207},
        {-.463,.287,.046,.261,.243},{-.301,.241,.019,.187,.183},
        {-.172,.337,-.061,.082,.069},{.008,.389,.031,0}},Y,21,14,goldCore)
    for side=-1,1,2 do
        sweep(heart,{{-.817,.076,0,0},{-.613,.139,side*.099,.184,.12},
            {-.448,.239,side*.245,.142,.115},{-.352,.171,side*.384,.094,.086},
            {-.181+.058*side,.316,side*.457,.032,.04},{-.097+.069*side,.355,side*.618,0}},
            Y,15,10,goldCore)
    end
    -- A trailing hook, a hot split near its root and a long pointed flame tip.
    local curl=part("FlameCurl")
    if not blue then
        sweep(curl,{{-1.13,.367,.124,0},{-.809,.146,.052,.129,.094},{-.552,.043,-.02,.232,.183},
            {-.275,.095,-.022,.308,.229},{-.083,.225,.016,.226,.18},
            {-.061,.43,.046,.103,.096},{.042,.651,0,.044,.047},{.255,.764,-.048,0}},
            Z,23,12,function(t,f,g)
                return tint(0xea3504,0xff9903,0xffea45,.228+.482*sin(t*pi)-.245*g-.226*f*f-.091*t)
            end)
        sweep(curl,{{-.818,.116,.033,0},{-.61,.209,.081,.114,.132},
            {-.473,.35,.116,.106,.11},{-.468,.514,.072,.052,.056},
            {-.344,.694,.106,0}},Z,13,9,function(t,f,g)
                return tint(0xfc5a02,0xffc208,0xfff574,.864-.691*t-.136*g)
            end)
    end
    local petal=part("CinderLeaf")
    blade(petal,{{-.96,.271,0,0,0},{-.51,.066,0,.144,.37},{.079,0,0,.21,.418},
        {.576,.117,0,.136,.31},{.893,.28,0,0,0}},Y,{0x512627,0xa74019,0xffab23},.12,8,8)
    oval(part("WarmAsh"),0,0,0,1,1,1,0x8c5743,0xe4b884,6,9)
    -- A rippling hollow skirt of flame leaves the centre open for the victim.
    local halo=part("FireCrown")
    if not blue then
        weaveRim(halo,72,8,function(phi,a)
            local lobe=.5+.36*cos(phi*12)+.14*sin(phi*5)
            local r=.857+.114*cos(a)+.086*lobe
            local y=(.16+.43*lobe)*(.92+.9*sin(a))
            return r*cos(phi),y,r*sin(phi),tint(ember,0xff7510,lemon,.479+.356*sin(a)-.14*lobe)
        end)
    end
    -- Elliptical flame with a twisted tail and a hot core on its top and sides.
    local tongue=part("GoldTongue")
    local plume={{-1.46,.31,-.094,0},{-1.01,.039,.042,.159,.115},{-.744,.098,.04,.295,.226},
        {-.523,.058,-.032,.322,.31},{-.111,.004,0,.496,.416},{.172,0,0,.34,.288},{.341,.015,0,0}}
    sweep(tongue,plume,Y,14,14,function(t,f,g)
        return tint(0xea3411,0xffa407,0xffed5c,.004+.86*t+.129*f+.144*sin(11*t+g))
    end)
    sweep(tongue,{{-.941,.372,0,0},{-.494,.349,0,.139,.123},
        {-.244,.41,0,.151,.233},{.396,.127,0,0}},Y,10,10,function(t) return mix(0xffc318,0xfff9be,t) end)
    local crest=part("SolarCrest")
    if not blue then
        form(crest,48,14,function(t,a)
            local z=2*t-1
            local f=-sin(a)
            local fold=cos(5*pi*z+.78*sin(2*pi*z))
            local r=sin(t*pi)^.32*(.253+.078*fold+.052*sin(13*pi*t))
            local c=tint(0xf03702,0xff9807,0xffdd27,.34+.12*cos(a)+.213*f+.129*fold)
            return r*cos(a)-z*z*.41+.182*fold,r*f+.156*sin(19*t),z,c
        end)
    end
    local mote=part("FireMote")
    if not blue then oval(mote,0,0,0,1,1,1,0xfb5213,0xffea4a,5,8) end
    if blue then
        blueSurface(list)
        currents(part)
        blueBreath(jet,crest,curl)
        blueRib(tail)
        fireSkirt(halo)
        sweep(mote,{{-1.72,.38,.07,0},{-.86,.076,-.018,.177,.143},
            {-.33,.029,0,.349,.241},{.174,0,0,.581,.507},{.69,.12,0,.488,.416},{1.02,.21,0,0}},
            Y,11,8,function(t,f,g)
                return tint(0x142dbd,0x13bfff,0xd5fbff,.047+.81*t+.34*f-.17*g*g)
            end)
        blueHead(body)
        blueParts(part,jaw)
        for side=-1,1,2 do
            local suffix=side>0 and "R" or "L"
            blueWing(part("SolarWing"..suffix),part("DrakeVeil"..suffix),side)
        end
        for side=-1,1,2 do
            tube(heart,{{-.97,.096,0,0},{-.668,.366,side*.093,.044},
                {-.46,.503,side*.124,.035},{-.22,.41,side*.14,.018},{.006,.369,0,0}},
                Y,21,7,0x4fceff,0xe5fbff)
            tube(coal,{{-.36,.012,side*.14,0},{-.22,.016,side*.089,.009},
                {-.14,.017,side*.092,.007},{-.02,.013,side*.18,0}},Y,8,5,0x0086ff,0x90efff)
        end
    end
    return finish(list)
end
function Skin.coconutFX()
    local list={}
    local function group(name)
        local b={joint=name,name=name,source="CoconutFX_"..name,freeze=true,points={},faces={}}
        list[#list+1]=b
        return b
    end
    local nut=group("SunShell")
    form(nut,28,32,function(t,a)
        local x=-cos(pi*t)
        local r=sin(pi*t)
        local grain=a+.14*sin(t*6)
        local c=mix(0x59241b,0xe39840,.476+.36*x+.143*sin(9*grain)+.069*cos(13*a-3*t))
        c=mix(c,0x743319,.52*abs(sin(1.5*grain))^16)
        c=mix(c,0xffbf43,.86*ramp((x+.05)*1.93))
        c=mix(c,0xffeb97,.87*ramp((x-.42)*3.72))
        c=mix(c,0xffad23,.94*ramp((x-.841)*6))
        return x,r*sin(a),r*cos(a),c
    end)
    -- The three pits rotate with the shell and stay visible through the warm rim.
    for j=0,2 do
        local a=2*pi*j/3
        oval(nut,-.541,.826*sin(a),.826*cos(a),.121,.112,.112,0x471c16,0x994b1a,6,9)
    end
    tube(nut,{{-.781,.047,0,0},{-1.104,.093,0,.075},{-1.347,.254,0,.078},
        {-1.603,.221,0,.062},{-1.715,.151,0,0}},Z,21,9,0x49251b,0xb65c17)
    star(group("WickLight"),0,0,0,1,.185,5)
    star(group("BurstStar"),0,0,0,1,.345,10)
    tube(group("SlipCurl"),{{-.85,.824,0,0},{-.436,1.072,0,.041},{.18,1.089,0,.062},
        {.676,.851,0,.052},{.943,.481,0,0}},Z,16,7,0xf4b451,0xffedac)
    -- Curved husk flakes have no team stripe. Only live hazards use that mark.
    form(group("Pith"),7,7,function(t,a)
        local d=sin(pi*t)^.64
        local f=sin(a)
        local c=f>.31 and mix(0xf6bf73,0xffedb7,f) or mix(0x60271b,0xc07732,.71+.41*f)
        return t-.5,.134*f*d-.147*d,.318*cos(a)*d+.092*t,c
    end)
    form(group("CoconutMilk"),9,9,function(t,a)
        local d=.31*sin(pi*t)^.77*(.56+1.01*t)
        return t-.5,d*sin(a),d*cos(a),tint(0xe49e50,0xffdb8e,0xfff3c3,.58+.37*sin(a))
    end)
    local pressure=group("Pressure")
    weaveRim(pressure,48,9,function(a,b)
        local r=1+.086*cos(b)+.018*sin(6*a)
        return .116*sin(b),sin(a)*r,cos(a)*r,mix(0xb7bfc9,0xffffff,.54+.46*sin(b))
    end)
    -- One unit tip to tip. The leading cusp hooks upwards, the broken
    -- trailing point remains visible from the field when lodged in a wall.
    -- x, rise, sweep, thickness and width of each cross section
    local slices={
        {-.5, .105,-.205,0,0},
        {-.385,.057,-.174,.051,.085},
        {-.258,.002,-.085,.129,.192},
        {-.151,-.038,-.043,.171,.277},
        {-.052,-.048,-.024,.194,.267},
        {.022,-.046,-.007,.195,.308},
        {.136,-.021,.012,.166,.244},
        {.287,.036,.016,.101,.144},
        {.421,.103,-.014,.039,.052},
        {.5,.159,-.046,0,0},
    }
    -- Cream fracture, honey-coloured lip and dark fibrous back.
    local rim={
        {.09,1,0xfff4ce},{.48,.81,0xffffeb},{.86,.31,0xffe5a7},
        {.90,.235,0xd68b39},{.96,.157,0x773215},{1,-.10,0xaf4e17},
        {.79,-.55,0x904316},{.47,-.89,0x5b2918},{.07,-1,0x391911},
        {-.55,-.75,0x622614},{-.97,-.17,0x904117},{-.75,.55,0xc06920},
        {-.36,.885,0x66311c},{-.28,.91,0xffdf94},
    }
    -- Paint both faction stripes into the shared surface. Two transition
    -- rings keep the stripe tight against the uneven sides without a decal.
    local function chip(name,base,edge)
        local rings={}
        for i,p in ipairs(slices) do
            rings[#rings+1]=p
            if i==3 then
                for _,u in ipairs({.105,.912}) do
                    local band={}
                    for k=1,5 do band[k]=p[k]+u*(slices[4][k]-p[k]) end
                    band.stripe=true
                    rings[#rings+1]=band
                end
            end
        end
        form(group(name),#rings-1,#rim,function(_,_,i,j)
            local s,v=rings[i+1],rim[j]
            local nick=s==slices[5] and j<=2 and .74 or 1
            local c=mix(v[3],0xfff6d0,abs(2*s[1])^7)
            if s.stripe then c=mix(base,edge,.55+.43*v[1]) end
            return s[1],s[2]+1.10*s[4]*v[1],s[3]+s[5]*v[2]*nick,c
        end)
    end
    chip("RindChip",0x126665,0x65ffea)
    chip("RindChipHot",0xa2250b,0xff9353)
    oval(group("Mist"),0,0,0,1,1,1,0xbfaea4,0xe5e0ce,8,13)
    oval(group("Aura"),0,0,0,1,1,1,0xffb20b,0xffef5c,9,16)
    -- One twisted piece of rind per consumed trap. The pale bevel is the
    -- exposed flesh, the darker outer face carries long fibres.
    form(group("DrillPlate"),30,16,function(t,a)
        local width=sin(t*pi)^.52
        local phase=2.53*t-.47*width*cos(a)
        local r=(1.10-.82*t^3)*(.64+.36*width)+.139*width*sin(a)
        local bark=tint(0x452019,0x984018,0xe3a047,.46+.20*cos(19*a+3*t)+.18*sin(a))
        local c=mix(bark,0xfff3c7,ramp(3*(cos(a)-.49))+.72*ramp(6*t-5))
        return -1.04+2.57*t,r*sin(phase),r*cos(phase),c
    end)
    form(group("DrillAir"),38,8,function(t,a)
        local phase=t*6.88
        local taper=sin(pi*t)^.68
        local r=.73+.53*sin(2.7*t)+.055*taper*cos(a)
        return .69-3.78*t+.115*taper*sin(a),r*sin(phase),r*cos(phase),mix(0xfff9d3,0xc3fff9,t)
    end)
    -- Two separate skins let the inner white thread spin faster than the
    -- broken cyan slipstream. The heated seam follows the rind's own twist.
    form(group("SpiralWind"),36,7,function(t,a)
        local phi=5.37*t
        local w=sin(pi*t)^.72
        local r=.77+.57*sin(2.48*t)+.035*w*cos(a)
        return .46-4.02*t+.16*w*sin(a),r*sin(phi),r*cos(phi),mix(0xe9ffff,0x54dace,t^.65)
    end)
    form(group("SpiralVein"),22,7,function(t,a)
        local w=sin(pi*t)^.57
        local phi=2.53*t+.29*w+.088*w*sin(a)
        local r=(1.10-.82*t^3)*(.64+.36*w)+.12*w+.045*w*cos(a)
        return -1.04+2.57*t,r*sin(phi),r*cos(phi),mix(0xff4c13,0xffed96,.52+.48*cos(a))
    end)
    -- Each bank has a jagged edge and a rolled lip of torn sod.
    form(group("DrillSoil"),66,16,function(t,a)
        local across=cos(a)
        local edge=sin(pi*t)^.26
        local tear=.76+.18*sin(57*t)+.097*cos(138*t)+.104*sin(215*t)
        local ridges=.23*sin(38*t)+.083*cos(121*t)
        local bank=ramp((across+.04)*1.58)
        local grit=.47+.26*sin(86*t+a)+.19*cos(183*t-a)
        local c=mix(mix(0x331d14,0x91502a,grit),mix(0x774225,0xda9956,grit),bank)
        if across>.83 then c=mix(c,0x769732,.53+.36*cos(90*t)) end
        return t-.5,edge*(.07*sin(a)+bank*(.31*tear-.09)+.04*cos(t*81)),
            edge*(across*tear+ridges),c
    end)
    return finish(list)
end
-- Both sets of optics use separate vertex colours. Multiplying the stock
-- dark blue parts by a white tint would leave the silver facets blue.
function Skin.winterFX(dark)
    local list=Skin.frostFX()
    for _,b in ipairs(Skin.frostFX(true)) do list[#list+1]=b end
    local prefix=dark and "Night" or "Dawn"
    local function dye(c,ordinary)
        local r,g,b=floor(c/65536),floor(c/256)%256,c%256
        local l=unit((.22*r+.58*g+.2*b-35)/212)
        if dark then
            local tone=ordinary and mix(0x020824,0x0b1d50,ramp(l*1.55)) or mix(0x050c24,0x102453,ramp(l*1.55))
            tone=mix(tone,0x166bd9,ramp((l-.52)*2.26))
            return mix(tone,0x94efff,ramp((l-.78)*4.73))
        end
        local tone=ordinary and mix(0x526c9a,0x9bc8e0,ramp(l*1.53)) or mix(0x376d9c,0x83bde0,ramp(l*1.53))
        tone=mix(tone,0xd9eef9,ramp((l-.391)*2.22))
        return mix(tone,0xfffdf6,ramp((l-.813)*4.76))
    end
    -- Preserve the shared V219 templates. Only ordinary shots need the V206
    -- shades. Copy the seven vertex attributes before applying the current dye.
    local function make(name)
        name=prefix..name
        local b={name=name,joint=name,source="FrostOptics_"..name,freeze=true,points={},faces={}}
        list[#list+1]=b
        return b
    end
    local ordinary={FrostWake=true,FrostShard=true,IceHeart=true,PolarJet=true,AuroraSail=true,IceFloe=true}
    for i=1,#list do
        local batch=list[i]
        if ordinary[batch.name] then
            local copy=make("Basic"..batch.name)
            copy.faces=batch.faces
            for j,p in ipairs(batch.points) do
                copy.points[j]={p[1],p[2],p[3],dye(p[4],true),p[5],p[6],p[7]}
            end
        end
        batch.name=prefix..batch.name
        batch.source,batch.joint="FrostOptics_"..batch.name,batch.name
        for _,p in ipairs(batch.points) do p[4]=dye(p[4]) end
    end
    local rim=dark and 0x71e8ff or 0xffffff
    local shade=dark and 0x020621 or 0x4777a2
    local light=dark and 0x10449f or 0xadd9ef
    -- Cross-cut crystal with a polished tip, bevel, six flutes and a
    -- separate pointed root. Each plane has its own hard normals.
    local function prism(name,wide,ordinary)
        local b=make(name)
        local function plane(a,d,e,c1,c2,c3)
            local function v(p,c) return vertex(b,p[1],p[2],p[3],c) end
            triangle(b,v(a,c1),v(d,c2),v(e,c3))
        end
        local function at(x,a,r) return {x,cos(a)*r,sin(a)*r} end
        local back,front={-.50,0,0},{.50,0,0}
        local n=wide and (ordinary and 8 or 10) or dark and 6 or 8
        for i=1,n do
            local l,h=2*pi*i/n,2*pi*(i+1)/n
            -- Each meridian owns its cuts. Matching endpoints keep the facets
            -- watertight while the shoulder, root and ridge lengths vary.
            local function ridge(j)
                local theta=2*pi*(j%n)/n
                local fluting=cos(3*theta+.39)
                local radius=wide and .50 or (dark and not ordinary and .438+.062*cos(theta*3) or .468+.032*cos(theta*n*.5))
                local x=wide and (ordinary and .201 or .138) or (dark and -.207 or -.128)+.041*fluting
                local twist=wide and .07 or dark and -.102 or .129
                local cut=wide and .284 or (dark and .103 or .154)+.066*sin(2*theta-.12)
                return at(-.354+.025*fluting,theta-twist,radius*(wide and .763 or .59)),
                    at(x,theta,radius),at(cut,theta+twist*.32,radius*(wide and .771 or dark and .584 or .676))
            end
            local a,u,k=ridge(i)
            local d,v,m=ridge(i+1)
            local glaze=mix(shade,light,.48+.37*cos(l+.437))
            local fire=mix(glaze,rim,i%3==0 and .72 or .23)
            if not wide and i%4==2 then glaze=mix(glaze,rim,dark and .163 or .39) end
            local function across(p,q,t)
                return {p[1]+(q[1]-p[1])*t,p[2]+(q[2]-p[2])*t,p[3]+(q[3]-p[3])*t}
            end
            -- Closed, bevelled sections. Reserve the leading edge of each
            -- plane for a silver line, with no coplanar decal overdraw.
            plane(back,d,a,light,glaze,shade)
            plane(a,d,u,shade,glaze,fire)
            plane(u,d,v,fire,shade,glaze)
            plane(u,v,k,glaze,fire,light)
            plane(k,v,m,light,fire,glaze)
            local seam=across(k,m,wide and .048 or .087)
            local joint=across(m,front,.41+.124*cos(l))
            plane(k,seam,front,rim,light,rim)
            plane(seam,m,joint,glaze,fire,shade)
            plane(seam,joint,front,light,glaze,rim)
        end
    end
    prism("Facet",false)
    prism("Pearl",true)
    prism("BasicPearl",true,true)
    if dark then prism("BasicFacet",false,true) end
    local fin=make("Vane")
    -- A polished, bias-cut quill with a recessed silver spine. The narrow
    -- notches on the silhouette catch the light even in the small camera.
    local function carvedFeather(b,soft)
        local n=soft and 30 or 26
        local curve=dark and .349 or .257
        form(b,n,16,function(t,a,i,j)
            local f,g=sin(a),cos(a)
            local edge=abs(f)
            local bell=max(0,sin(pi*t))
            local quill=exp(-f*f*55)
            local vane=bell^.811*(.44+.143*cos(3.81*t))
            local crease=abs(f-.085*sin(5*t))
            local bite=exp(-((t-.541-.104*edge)^2)*843)+.85*exp(-((t-.724-.086*edge)^2)*847)
            local inner=exp(-((t-.29+.075*edge)^2)*610)
            local split=1-(bite*.474+inner*.217)*max(0,f)^3
            local y=vane*f*split*(soft and .762 or .919)
            local z=vane*(g*(.158+.195*quill)+.183*f*f+.423*f*(t-.29))
            local x=t-.5
            local ridge=sin(5.14*t+.17)*.094
            local path=curve*(t*t-.629*t)+(soft and .07 or .14)*sin(t*pi*1.45)
            if dark then path=path+.136*t^4-.132*bell end
            local barb=.5+.5*cos(46*t-7*edge+f*.83)
            local tone=mix(shade,light,.37+.416*g-.157*f)
            tone=mix(tone,shade,.54*exp(-((crease-.379)^2)*51)+.274*barb*edge)
            tone=mix(tone,dark and 0x48a9ff or 0xe4faff,.56*edge^6+.238*barb+.42*t^4)
            tone=mix(tone,rim,.835*quill+.681*exp(-((f+.747)^2)*99)+.631*t^9)
            if i==0 or i==n then y,z=0,0 end
            return x,path+y,ridge+z,tone
        end)
    end
    carvedFeather(fin,false)
    local feather=make("Plume")
    carvedFeather(feather,true)
    -- A separate curved filament tapers into the spine of the soft vane.
    local stem={}
    for j=0,10 do
        local t=j*.1
        local curve=(dark and .349 or .257)*(t*t-.629*t)+.07*sin(t*pi*1.45)
        if dark then curve=curve+.136*t^4-.132*sin(t*pi) end
        stem[#stem+1]={t-.5,curve,sin(5.14*t+.17)*.094+.11*sin(pi*t),.013*sin(pi*t)+.001}
    end
    tube(feather,stem,Y,20,6,light,rim)
    -- Thin curved ice sheets. Their ridges refract light and the material
    -- thins out towards the ragged tips. Only these two FX surfaces have
    -- vertex opacity, so the silver inlay on the live plant stays solid.
    local function veil(batch,spine,sections,density,phase,accent)
        batch.opacity=batch.opacity or {}
        local pale=dark and 0x78ebff or 0xffffff
        local core=dark and 0x1151ce or 0x97dcff
        local low=dark and 0x071948 or 0x529cde
        local x,y,z,tx,ty,width,depth
        form(batch,sections,10,function(t,a,i,j)
            if j==1 then
                x,y,z,width,depth=path(spine,t)
                local ax,ay=path(spine,t-.003)
                local bx,by=path(spine,t+.003)
                tx,ty=normalize(bx-ax,by-ay,0)
            end
            local u,v=-cos(a),sin(a)
            local ridge=sin(t*8.96+phase)*.42
            local flash=exp(-31*(u-ridge)^2)
            local seam=exp(-48*(u+.725)^2)
            local grain=sin(phase+23*t+u*4)*sin(9*t-2*u+phase)
            local split=exp(-((t-.66+.083*u)^2)*221)*max(0,-u)^4
            -- The same topology carries a broken line of cold glints.
            -- Fold the rear sheets further apart, keeping air between them.
            local vein=exp(-34*(u-.16-.32*sin(14.78*t+phase))^2)
            local prism=.5+.5*cos(17.33*t-5.8*u+phase)
            local chip=vein*ramp((prism-.37)*1.84)
            local pigment=mix(low,core,unit(.29+.27*u+.238*grain+.19*t+.237*prism))
            pigment=mix(pigment,pale,unit(.033+.107*accent+.698*flash+.581*seam+.136*t*t+.675*chip))
            local taper=ramp(t*5.31)*ramp((1-t)*8.22)
            local k=unit(.076+.485*abs(v)+.441*flash+.198*seam+.115*grain+.274*chip)
            local alpha=density*k*taper*(1-.411*split)
            batch.opacity[#batch.points+1]=floor(15*alpha+.5)
            local side=u*width*(1+.093*grain-.448*split)
            local fold=depth*(v*(.64+.41*flash+.206*chip)+.59*u*sin(4.628*t+phase))
            if i==0 or i==sections then side,fold=0,0 end
            return x-ty*side,y+tx*side,z+fold,pigment
        end)
    end
    local swan=make("Cygnus")
    -- Separate reflected currents. The caustic has missing spans even when
    -- photographed at the instant when the three facets line up.
    veil(swan,{{-.863,.24,0,.001},{-.47,-.043,0,.068,.041},
        {-.154,-.135,0,.115,.073},{.137,-.121,0,.076,.048},{.287,-.033,0,.001}},26,1,.395,.87)
    veil(swan,{{.266,-.076,.022,.001},{.219,.039,0,.059,.036},
        {.102,.172,0,.063,.035},{.071,.282,0,.001}},21,.89,1.13,.79)
    veil(swan,{{.074,.309,-.027,.001},{.15,.493,0,.058,.037},
        {.318,.531,0,.072,.036},{.441,.466,0,.038,.024},{.55,.356,0,.001}},20,.97,.673,.843)
    veil(swan,{{-.788,.13,-.061,.001},{-.45,-.137,-.048,.042,.02},
        {-.142,-.214,.053,.036,.016},{.021,-.152,.056,.001}},17,.82,2.56,.817)
    -- Curved splinters run in different planes and end at staggered
    -- distances. The gaps widen outboard to let the court show through.
    local wing=make("FlightWing")
    for i=0,4 do
        local f=i/4
        local reach=1.082-.484*f+.048*sin(i*4.52)
        local high=(dark and .76 or .617)-1.114*f
        local z=.146*f
        local thick=i==0 and 1.09 or 1-.34*f
        local bend=dark and .145 or .038
        veil(wing,{{.008+.147*f,-.047-.15*f,z,.001},
            {.235+.014*f,.103-.28*f,z,.087*thick,.041},
            {.48*reach,.198-.572*f,z+.043,.11*thick,.05},
            {.774*reach,.534*high-bend,z+.075,.072*thick,.031},
            {reach,high,z+.121,.001}},17,1-.167*f,1.422*i+.485,1-.56*f)
    end
    for i=1,3 do
        local t=i*.25
        local x=1.183-.426*t
        local h=(dark and .944 or .813)-1.183*t
        veil(wing,{{x*.643,h*.36-.086,-.057,.001},
            {x*.848,h*.54-.017,.04,.025,.014},{x,h,.093,.001}},9,.89,i+.61,1)
    end
    -- Three closed splinters and their half-turns tile exactly the same
    -- hexagon before and after the break. Keep the bend in sync with FX.
    local edge={{0,1},{1,.624},{1,-.624},{0,-1}}
    local function kink(v) return {.51*v[1]+.105*v[2],.51*v[2]-.093*v[1]} end
    for i=1,3 do
        local panel=make("Pane"..i)
        local a,b=edge[i],edge[i+1]
        local shape={{0,0},kink(a),a,b,kink(b)}
        local function tri(p,q,r,z,zz,zzz,c,d,e)
            triangle(panel,vertex(panel,p[1],p[2],z,c),vertex(panel,q[1],q[2],zz,d),vertex(panel,r[1],r[2],zzz,e))
        end
        for j=1,5 do
            local p,q=shape[j],shape[j%5+1]
            local c=j==3 and rim or light
            tri(p,q,q,.5,.5,-.5,c,rim,shade)
            tri(p,q,p,.5,-.5,-.5,c,shade,light)
        end
        local face={{1,2,5},{2,3,4},{2,4,5}}
        for j,idx in ipairs(face) do
            local p,q,r=shape[idx[1]],shape[idx[2]],shape[idx[3]]
            tri(p,r,q,.5,.5,.5,shade,j==1 and light or rim,light)
            tri(p,q,r,-.5,-.5,-.5,shade,light,shade)
        end
    end
    -- The two finite surfaces share a local horizon, so other courts, lighting
    -- and skyboxes never need to change. Both have a visible ice-side normal.
    for _,water in ipairs({false,true}) do
        local b=make(water and "MirrorSheet" or "Horizon")
        local count=water and 28 or 12
        local wide=24
        for i=0,count do
            local v=i/count
            local y=v-.5
            for j=0,wide do
                local x=j/wide-.5
                local r=unit((x*2.16)^2+((v-(water and .4 or .123))*1.61)^2)
                local c
                if water then
                    local shimmer=.5+.25*sin(52*x+14*i)+.25*sin(89*x-i*5)
                    local k=unit(.1+.65*v+.6*math.abs(x)+.11*shimmer)
                    c=mix(dark and 0x22509a or 0xa8dbf7,dark and 0x02061a or 0x244d88,k)
                    c=mix(c,dark and 0x84c0fb or 0xffeac2,.66*(1-r)*shimmer*ramp(1-10*math.abs(x)))
                    vertex(b,x,.024*shimmer,y,c)
                else
                    c=mix(dark and 0x365baf or 0xffeebe,dark and 0x030620 or 0x436caa,ramp(v*1.35+.18*r))
                    c=mix(c,dark and 0x788bd8 or 0xfff6dd,.57*(1-r)^4)
                    vertex(b,x,y,.038*r,c)
                end
                if i>0 and j>0 then
                    local a=#b.points
                    local prev=a-wide-1
                    if water then
                        triangle(b,prev-1,a-1,a) triangle(b,prev-1,a,prev)
                    else
                        triangle(b,prev-1,prev,a) triangle(b,prev-1,a,a-1)
                    end
                end
            end
        end
    end
    -- A cupped vane with a fluted shaft. Its maximum section sits behind the tip.
    local pinion=make("Pinion")
    pinion.opacity={}
    form(pinion,46,16,function(t,a)
        local u,v=cos(a),sin(a)
        local cut=t+.095*(1-abs(u))
        local notch=1
        if u>.1 then
            notch=1-.63*exp(-3500*(cut-.239)^2)-.42*exp(-5400*(cut-.512)^2)
        elseif u<-.1 then
            notch=1-.33*exp(-3400*(cut-.169)^2)-.66*exp(-3300*(cut-.395)^2)
                -.26*exp(-3800*(cut-.627)^2)
        end
        local f=max(0,sin(pi*t))
        local quill=exp(-43*u*u)
        local w=f^.79*(.702-.346*t)
        local vane=u*w*(u>0 and 1.064 or .929)*notch
        local arch=f*(.069+.079*cos(t*3.57))*(dark and -1 or 1)
        local fold=f*((.112+.069*quill)*v+.126*u*u+.128*u*sin(4.13*t-.244))
        local barb=.5+.5*cos(80*t-9*abs(u)+.6*sin(t*8))
        local c=mix(dark and 0x041035 or 0x346491,dark and 0x277bea or 0xf1fbff,
            unit(.524+.28*u+.16*v+.132*t+.185*barb))
        local rim=dark and 0x89f4ff or (u>0 and 0xffffff or 0x4779ad)
        c=mix(c,rim,.81*abs(u)^9)
        c=mix(c,dark and 0xcafaff or 0xfff0bb,unit(.89*quill+.64*t^6))
        pinion.opacity[#pinion.points+1]=floor(.5+15*unit(.533+.253*barb+.298*quill+.168*t+.111*v))
        return t-.5,arch+vane,fold,c
    end)
    -- Position the leading point on the real axis. Normalize across the vane
    -- without recentering it; the two banks have different barbs.
    local lo,hi=0,0
    for _,v in ipairs(pinion.points) do lo,hi=min(lo,v[2]),max(hi,v[2]) end
    for _,v in ipairs(pinion.points) do v[2]=v[2]/(hi-lo) end
    -- A banked, translucent ribbon with a bright seam and rolled edges.
    -- It curves in all three dimensions. Two orientations expose different faces.
    local silk=make("LakeSilk")
    silk.opacity={}
    form(silk,48,16,function(t,a)
        local u,v=cos(a),sin(a)
        local f=sin(pi*t)
        local twist=-.74+2.83*t+.518*sin(6.28*t)
        local side=f^1.47*(.17+.062*sin(t*6.38))*u
        local crown=.023*f*v+.065*u*u*f
        local ridge=exp(-37*(u-.761)^2)
        local flash=exp(-61*(u+.385-.31*sin(9*t))^2)
        local gloss=.5+.5*sin(21*t+u*3.4)
        local c=mix(dark and 0x092370 or 0x416eb9,dark and 0x4595ff or 0xc3e7ff,
            unit(.37+.28*gloss+.31*v+.217*u))
        c=mix(c,dark and 0xacf9ff or 0xfffff2,unit(.74*ridge+.55*flash+.29*abs(u)^9+.21*t))
        silk.opacity[#silk.points+1]=floor(.5+15*unit(f^.48*(.11+.13*gloss+.33*ridge+.22*flash+.22*abs(u)^6+.093*v)))
        return t-.5,.648*f+side*cos(twist)-crown*sin(twist),
            .222*sin(2*pi*t)+side*sin(twist)+crown*cos(twist),c
    end)
    -- Rolled, open fan of translucent ice. A single sculpted membrane
    -- carries the feather ribs; its vertex alpha runs to zero at the tips.
    local sail=make("SilkWing")
    sail.opacity={}
    form(sail,44,18,function(t,a)
        local u,v=cos(a),sin(a)
        local f=max(0,sin(pi*t))
        local x=t-.5
        local b=.5+.5*u
        local curl=.49*sin(pi*(t+.062))+.716*t^5
        local phase=29*t-4*b+1.31*sin(3*t)
        local ridge=(.5+.5*cos(phase))^6
        local edge=b^7
        local y=f^.73*(.43*u+.072*ridge*edge)+.63*curl-.074
        local z=f^.65*(.042*v+.249*u*u+.068*ridge)+.292*sin(2*pi*t-.72)+.219*x*u
        local l=unit(.18+.2*v+.24*b+.23*t+.27*ridge)
        local c=mix(dark and 0x122960 or 0x599fde,dark and 0x3eaaff or 0xf2fdff,l)
        c=mix(c,dark and 0xb0faff or 0xfff4d3,unit(.86*edge+.51*ridge))
        sail.opacity[#sail.points+1]=floor(.5+15*unit(f^.53*(.096+.166*b+.196*ridge+.392*edge+.033*v)))
        return x,y,z,c
    end)
    -- Longer turn than LakeSilk. The two strokes intentionally never join.
    local loop=make("WindTurn")
    veil(loop,{{-.51,-.074,-.26,.001},{-.468,.181,.071,.024,.03},{-.212,.563,.394,.067,.055},
        {.165,.674,.326,.096,.06},{.416,.51,.108,.071,.034},{.478,.207,-.147,.03,.021},
        {.363,.078,-.267,.001}},46,.95,1.343,.758)
    veil(loop,{{-.364,.168,.195,.001},{-.185,.444,.508,.018,.016},
        {.036,.591,.477,.034,.021},{.282,.554,.269,.001}},27,.82,3.09,.964)
    -- Thin ice lifted like a curling wave. Its ends do not share a plane.
    local lap=make("IceSurf")
    lap.opacity={}
    form(lap,30,16,function(t,a)
        local w=sin(pi*t)^.81
        local u,v=cos(a),sin(a)
        local offset=.418*w*u
        local c=mix(shade,light,unit(.18+.64*t+.28*v+.12*sin(23*t+u)))
        c=mix(c,rim,unit(.54*abs(u)^7+.51*exp(-82*(u-.15)^2)+.667*t^4))
        lap.opacity[#lap.points+1]=floor(.5+15*unit(.162+.38*t+.24*abs(u)^5+.22*abs(v)+.134*sin(8*t+u)))
        return t-.5,offset,.49*t*t+.083*w*v+.258*w*u*u+.147*offset*sin(6.2*t),c
    end)
    local crescent=make("Crescent")
    form(crescent,56,12,function(t,a)
        local u=-1.967+t*3.934
        local h=sin(pi*t)^1.19
        local cross=cos(a)
        local rad=.5-(.004+.186*h)*(.5-.5*cross)
        local vein=.5+.5*sin(31*t+1.7*sin(19*t)+.71*cross)
        local color=mix(0x74b9eb,0xf6fbff,unit(.46+.29*vein+.28*cross+.19*h))
        return cos(u)*rad,sin(u)*rad,(.002+.067*h)*sin(a),color
    end)
    -- In daylight a hollow barbed plume, at night a backward hooked blade.
    local quill=make("TwinQuill")
    form(quill,26,12,function(t,a,i,j)
        local w=.004+sin(pi*t)^(.67+.245*t)*(.52-.25*t)
        local edge=cos(a)
        local cuts=not dark and j==6 and (i==11 or i==15 or i==20) and .42 or 1
        local arch=dark and .69*t*t-.23*t or .13*sin(2.75*t)-.08*t
        local radius=w*cuts*(dark and 1.15-.28*t or 1)
        local value=unit(.29+.31*t+.20*edge+.13*sin(a))
        local col=mix(dark and 0x040a21 or 0x376d9c,dark and 0x2854a2 or 0xd8f3ff,value)
        local thread=math.max(abs(edge)^13,unit(1-abs(edge)*6))
        col=mix(col,dark and 0x91e8ff or 0xffe1a0,thread*(.32+.54*t))
        return t-.5,arch+radius*edge,radius*(.42*sin(a)+.152*edge*edge)+.085*sin(t*pi),col
    end)
    -- A thin petal cut along six ridges. Its free end rolls out of the bud.
    local petal=make("IcePetal")
    petal.opacity={}
    form(petal,26,18,function(t,a,i,j)
        local u,v=cos(a),sin(a)
        local w=(.008+sin(pi*t)^.725)*(.41+.15*t)
        local c=mix(shade,light,unit(.18+.44*t+.32*v+.14*u))
        local vein=unit(1-abs(u-.04*sin(16*t))*9)
        local rimLight=abs(u)^8+.55*abs(v)^13+.29*vein
        local grain=.5+.5*cos(42*t-10*abs(u)+1.36*sin(t*14))
        c=mix(c,0x7b9cc5,.26*(1-t)*(1-grain))
        c=mix(c,0xffe5bd,.35*grain*grain*t*abs(u)^3)
        c=mix(c,dark and 0x99ecff or 0xfff4ce,unit(.08+.24*t*t+.65*rimLight))
        petal.opacity[#petal.points+1]=floor(6+8*unit(rimLight+.23*t))
        return t-.5,u*w,.58*t*t-.27*t+w*((.346-.172*t)*v-.39*u*u+.07*vein),c
    end)
    -- Filtered vertex opacity keeps the outer edge of the caustic invisible.
    -- Moonwash is the light *around* the eddy. The water remains visible in
    -- the gap. No mask mesh, body, eye or beak is drawn in front of it.
    local function wash(name,n,m,pattern)
        local b=make(name)
        b.opacity={}
        for row=0,m do
            for col=0,n do
                local x,y=2*col/n-1,2*row/m-1
                local z,c,k=pattern(x,y)
                vertex(b,x*.5,y*.5,z,c)
                b.opacity[#b.points]=floor(15*unit(k)+.5)
                if col>0 and row>0 then
                    local i=#b.points
                    triangle(b,i-n-2,i-n-1,i) triangle(b,i-n-2,i,i-1)
                end
            end
        end
    end
    wash("SunVeil",22,18,function(x,y)
        local r=unit(1-x*x-y*y)
        return .085*r,mix(dark and 0x193c9a or 0xffbea1,dark and 0x8edaff or 0xfffbd5,r),r^2.9
    end)
    wash("Moonwash",82,42,function(x,y)
        local r=unit(1-x*x-y*y)
        local ring=sin(95*y+11*x+5*sin(8*x+y))
        local arc=.091+.178*sin(7.66*y+2.22)-.063*y
        local bend=abs(x-arc)-.043-.042*(.45-y)
        local gap=unit((y+.36)*8)*unit((.68-y)*8)*ramp((.04-bend)/.05)
        local u=abs(x-.025)
        local v=y+.291-.27*u-.91*u*u-.056*sin(x*8)
        local sweep=ramp((.222*(1-u)+.045-abs(v))/.082)
        local cut=max(gap,sweep)
        local seam=unit(1-abs(bend-.042)*15)*unit((y+.33)*7)*unit((.68-y)*8)
        local lightBand=unit(.41+.16*ring+.25*sin(23*y-3.5*x)+.67*seam+.43*exp(-98*v*v))
        local c=mix(dark and 0x153473 or 0x91acd3,dark and 0xb7f6ff or 0xfffada,lightBand)
        return .012*ring,c,unit(2.84*r)*(.24+.68*lightBand)*(1-cut)*r^.45
    end)
    -- Detached, cambered slivers catch the light as they turn.
    local primary=make("LakeFeather")
    for i=0,22 do
        local v=i/22
        local thick=(.024+sin(v*pi)^.68)*(1.1-.36*v)
        local ridge=.13*v*v-.065*sin(pi*v)
        for j=0,11 do
            local a=j*pi/6
            local y,z=cos(a),sin(a)
            local notch=j==6 and (i==12 or i==16 or i==19) and .21 or 0
            local c=mix(dark and 0x04082c or 0x799dcc,dark and 0x334da2 or 0xf5f9ff,
                ramp(v*.77+.31*y+.19*z+.19))
            c=mix(c,dark and 0x8addff or 0xfff2cf,(j==0 and .89 or j==3 and .57 or .11)*(.44+.56*v))
            vertex(primary,v-.5,ridge+(.53-notch)*thick*y,thick*z*.34+.12*sin(v*pi),c)
            if i>0 then
                local p=#primary.points
                if j>0 then
                    triangle(primary,p-13,p-1,p) triangle(primary,p-13,p,p-12)
                end
                if j==11 then
                    triangle(primary,p-12,p,p-11) triangle(primary,p-12,p-11,p-23)
                end
            end
        end
    end
    return finish(list)
end
-- Blender guide bake V188. Each row stores x, y, relief and half width in 0.0001 studs.
local winterRails={
    {
        {-2070,4260,860,4,-2404,4566,886,120,-2702,4867,910,276,-2976,5160,932,464,-3236,5446,954,673,-3492,5721,975,895,-3756,5985,996,1118,-4038,6235,1018,1333,-4349,6470,1040,1530,-4699,6689,1064,1700,-5100,6890,1090,1832,-5479,7049,1112,1934,-5841,7180,1128,2020,-6190,7283,1142,2091,-6532,7360,1154,2146,-6871,7411,1166,2188,-7214,7440,1180,2216,-7565,7445,1197,2232,-7929,7430,1218,2236,-8313,7394,1245,2228,-8720,7340,1280,2210,-9309,7203,1343,2177,-9831,6992,1412,2128,-10305,6730,1486,2063,-10745,6435,1562,1985,-11170,6128,1639,1897,-11595,5829,1714,1799,-12038,5558,1786,1696,-12516,5337,1853,1587,-13044,5184,1911,1477,-13640,5120,1960,1366,-14268,5146,1997,1244,-14837,5244,2018,1105,-15361,5401,2026,952,-15854,5607,2025,793,-16328,5850,2016,632,-16797,6119,2003,476,-17275,6403,1988,329,-17776,6690,1974,198,-18313,6970,1964,88,-18900,7230,1960,4},
        {-2830,3880,460,4,-3253,4044,487,106,-3642,4216,511,245,-4005,4392,532,412,-4352,4566,552,597,-4692,4730,572,793,-5035,4881,593,991,-5390,5011,616,1182,-5766,5115,643,1357,-6173,5186,674,1508,-6620,5220,710,1625,-7030,5211,746,1715,-7405,5166,781,1792,-7753,5090,816,1854,-8083,4988,851,1904,-8403,4868,886,1941,-8720,4734,921,1966,-9045,4592,957,1980,-9384,4449,994,1983,-9746,4310,1031,1976,-10140,4180,1070,1960,-10740,3981,1128,1931,-11291,3764,1182,1887,-11808,3539,1233,1829,-12301,3317,1282,1761,-12785,3106,1328,1682,-13272,2916,1373,1596,-13774,2758,1417,1504,-14304,2641,1461,1408,-14875,2575,1505,1310,-15500,2570,1550,1211,-16047,2622,1587,1104,-16544,2723,1617,980,-17001,2866,1642,845,-17430,3042,1663,703,-17844,3245,1682,561,-18254,3466,1699,422,-18672,3699,1716,292,-19109,3936,1735,175,-19578,4169,1755,78,-20090,4390,1780,4},
        {-5160,2420,320,3,-5440,2504,362,79,-5698,2594,402,182,-5939,2689,441,307,-6170,2782,478,445,-6396,2870,514,591,-6624,2949,549,738,-6858,3015,584,880,-7105,3063,619,1011,-7370,3089,654,1123,-7660,3090,690,1210,-8029,3055,732,1278,-8364,2988,766,1334,-8674,2895,794,1381,-8966,2781,818,1418,-9248,2651,840,1445,-9528,2511,861,1464,-9815,2365,883,1475,-10115,2220,907,1477,-10438,2079,935,1472,-10790,1950,970,1460,-11171,1816,1009,1438,-11523,1681,1046,1406,-11854,1546,1081,1363,-12170,1417,1116,1311,-12481,1296,1151,1253,-12794,1186,1187,1189,-13116,1092,1226,1120,-13456,1015,1269,1049,-13822,960,1317,976,-14220,930,1370,902,-14583,930,1420,822,-14918,956,1469,730,-15230,1005,1516,629,-15527,1071,1562,524,-15816,1152,1608,418,-16105,1242,1654,314,-16399,1337,1702,217,-16707,1433,1752,131,-17035,1525,1804,58,-17390,1610,1860,3},
        {-6180,1010,180,3,-6478,998,215,86,-6756,994,248,199,-7017,995,280,334,-7268,998,311,485,-7513,998,340,644,-7758,994,370,804,-8007,982,399,959,-8265,957,428,1101,-8538,918,459,1223,-8830,860,490,1318,-9258,745,534,1391,-9646,608,570,1453,-10003,453,602,1504,-10339,288,631,1544,-10666,116,657,1574,-10992,-55,685,1595,-11328,-221,714,1606,-11685,-376,746,1609,-12072,-514,785,1603,-12500,-630,830,1590,-12947,-731,881,1567,-13366,-821,932,1531,-13763,-897,984,1484,-14145,-958,1035,1428,-14521,-1001,1087,1365,-14897,-1025,1138,1295,-15280,-1027,1189,1220,-15679,-1005,1240,1142,-16100,-956,1290,1062,-16550,-880,1340,983,-17004,-773,1387,895,-17414,-641,1427,795,-17790,-487,1460,685,-18143,-314,1490,571,-18482,-127,1517,455,-18817,72,1542,342,-19158,280,1568,237,-19516,493,1595,142,-19900,707,1625,63,-20320,920,1660,3},
        {-1110,-6840,700,4,-1488,-6486,695,99,-1828,-6144,688,227,-2141,-5813,680,382,-2439,-5492,672,555,-2732,-5182,664,737,-3033,-4881,659,920,-3352,-4590,655,1098,-3700,-4308,655,1260,-4089,-4035,660,1400,-4530,-3770,670,1509,-4958,-3541,682,1593,-5364,-3343,693,1664,-5755,-3172,705,1722,-6138,-3028,719,1768,-6520,-2906,735,1802,-6909,-2807,756,1825,-7310,-2726,782,1838,-7731,-2663,813,1841,-8179,-2615,853,1835,-8660,-2580,900,1820,-9172,-2578,959,1793,-9643,-2627,1024,1752,-10083,-2715,1094,1699,-10501,-2828,1166,1635,-10910,-2954,1240,1562,-11318,-3079,1314,1482,-11737,-3193,1387,1396,-12177,-3281,1456,1307,-12648,-3331,1521,1216,-13160,-3330,1580,1125,-13776,-3274,1639,1025,-14341,-3183,1684,910,-14867,-3062,1719,784,-15366,-2916,1745,653,-15851,-2750,1766,521,-16334,-2571,1783,392,-16828,-2383,1799,271,-17343,-2192,1818,163,-17893,-2002,1840,72,-18490,-1820,1870,4},
        {-1610,-6300,1050,2,-1894,-6122,1084,51,-2152,-5948,1116,117,-2392,-5778,1146,197,-2622,-5613,1175,286,-2847,-5454,1204,381,-3075,-5301,1232,475,-3313,-5156,1260,567,-3569,-5018,1289,651,-3849,-4889,1319,723,-4160,-4770,1350,779,-4526,-4651,1384,823,-4870,-4554,1415,859,-5198,-4478,1442,889,-5517,-4420,1466,913,-5832,-4378,1490,931,-6149,-4349,1513,943,-6474,-4333,1536,949,-6814,-4326,1561,951,-7174,-4325,1589,948,-7560,-4330,1620,940,-7918,-4348,1650,926,-8248,-4388,1679,905,-8557,-4444,1707,877,-8852,-4511,1733,844,-9140,-4583,1759,807,-9427,-4655,1785,765,-9722,-4723,1811,721,-10031,-4779,1837,675,-10361,-4820,1863,628,-10720,-4840,1890,581,-11112,-4839,1918,529,-11474,-4822,1942,470,-11815,-4792,1964,405,-12140,-4751,1983,337,-12458,-4702,2002,269,-12776,-4646,2019,202,-13101,-4588,2037,140,-13440,-4529,2056,84,-13800,-4472,2077,37,-14190,-4420,2100,2},
    },
    {
        {-1920,3800,840,4,-2196,4042,868,120,-2450,4269,895,276,-2687,4484,919,464,-2914,4691,943,673,-3136,4893,967,895,-3360,5093,990,1118,-3591,5294,1013,1333,-3836,5501,1037,1530,-4100,5715,1063,1700,-4390,5940,1090,1832,-4760,6227,1124,1934,-5102,6498,1154,2020,-5424,6755,1182,2091,-5734,6998,1209,2146,-6043,7229,1235,2188,-6357,7450,1260,2216,-6686,7661,1287,2232,-7039,7864,1315,2236,-7424,8060,1346,2228,-7850,8250,1380,2210,-8216,8378,1409,2177,-8569,8458,1435,2128,-8911,8503,1459,2063,-9246,8526,1483,1985,-9575,8541,1506,1897,-9901,8560,1530,1799,-10229,8598,1555,1696,-10559,8666,1581,1587,-10895,8779,1609,1477,-11240,8950,1640,1366,-11706,9253,1685,1244,-12105,9576,1726,1105,-12450,9915,1765,952,-12755,10272,1801,793,-13034,10643,1837,632,-13302,11030,1872,476,-13571,11429,1908,329,-13856,11842,1946,198,-14171,12266,1986,88,-14530,12700,2030,4},
        {-3400,4530,390,4,-3759,4747,421,106,-4085,4970,448,245,-4387,5193,473,412,-4675,5411,497,597,-4958,5620,521,793,-5246,5815,545,991,-5548,5990,571,1182,-5875,6141,600,1357,-6236,6262,632,1508,-6640,6350,670,1625,-7078,6391,712,1715,-7481,6374,751,1792,-7859,6312,789,1854,-8221,6215,825,1904,-8574,6097,862,1941,-8928,5968,899,1966,-9291,5842,936,1980,-9671,5728,975,1983,-10078,5641,1016,1976,-10520,5590,1060,1960,-11052,5549,1112,1931,-11554,5499,1162,1887,-12032,5450,1209,1829,-12492,5410,1254,1761,-12940,5391,1298,1682,-13382,5401,1340,1596,-13823,5451,1382,1504,-14269,5549,1424,1408,-14726,5705,1467,1310,-15200,5930,1510,1211,-15673,6227,1552,1104,-16066,6555,1587,980,-16396,6911,1615,845,-16679,7292,1637,703,-16929,7695,1657,561,-17164,8116,1675,422,-17398,8554,1693,292,-17649,9004,1712,175,-17931,9464,1734,78,-18260,9930,1760,4},
        {-4990,2780,580,3,-5303,2887,592,79,-5591,2998,602,182,-5861,3111,611,307,-6118,3222,619,445,-6371,3328,627,591,-6625,3425,636,738,-6887,3510,646,880,-7165,3580,658,1011,-7463,3631,673,1123,-7790,3660,690,1210,-8126,3659,709,1278,-8434,3627,728,1334,-8722,3571,746,1381,-8995,3496,765,1418,-9262,3410,784,1445,-9528,3319,804,1464,-9802,3230,826,1475,-10088,3150,848,1477,-10396,3084,873,1472,-10730,3040,900,1460,-11161,2997,934,1438,-11565,2950,966,1406,-11949,2905,996,1363,-12318,2869,1026,1311,-12678,2847,1055,1253,-13035,2845,1086,1189,-13394,2869,1119,1120,-13763,2926,1155,1049,-14146,3021,1195,976,-14550,3160,1240,902,-14950,3342,1288,822,-15298,3548,1332,730,-15604,3776,1375,629,-15881,4023,1416,524,-16138,4287,1457,418,-16386,4563,1498,314,-16638,4851,1540,217,-16903,5146,1584,131,-17194,5447,1630,58,-17520,5750,1680,3},
        {-6650,1500,210,3,-6968,1352,224,86,-7261,1205,233,199,-7534,1062,240,334,-7795,922,246,485,-8051,788,253,644,-8309,659,261,804,-8575,538,274,959,-8858,426,292,1101,-9164,322,316,1223,-9500,230,350,1318,-9864,146,395,1391,-10204,81,446,1453,-10525,32,501,1504,-10834,-2,560,1544,-11137,-22,620,1574,-11442,-30,680,1595,-11754,-27,738,1606,-12080,-15,794,1609,-12427,4,845,1603,-12800,30,890,1590,-13271,63,934,1567,-13712,93,965,1531,-14129,126,985,1484,-14529,168,998,1428,-14918,223,1007,1365,-15301,296,1014,1295,-15686,394,1023,1220,-16078,520,1037,1142,-16484,680,1058,1062,-16910,880,1090,983,-17315,1106,1128,895,-17671,1345,1167,795,-17986,1596,1207,685,-18273,1859,1248,571,-18542,2133,1290,455,-18803,2418,1333,342,-19068,2713,1377,237,-19347,3017,1423,142,-19651,3329,1471,63,-19990,3650,1520,3},
        {-1270,-7060,580,4,-1630,-6699,615,99,-1954,-6354,648,227,-2253,-6022,680,382,-2538,-5702,710,555,-2819,-5391,739,737,-3105,-5087,768,920,-3409,-4789,797,1098,-3738,-4495,827,1260,-4105,-4203,858,1400,-4520,-3910,890,1509,-4871,-3682,914,1593,-5203,-3477,934,1664,-5523,-3295,951,1722,-5837,-3132,966,1768,-6151,-2987,980,1802,-6471,-2857,995,1825,-6803,-2741,1012,1838,-7155,-2635,1033,1841,-7532,-2539,1059,1835,-7940,-2450,1090,1820,-8528,-2363,1142,1793,-9077,-2337,1198,1752,-9598,-2358,1256,1699,-10100,-2409,1315,1635,-10592,-2475,1375,1562,-11085,-2539,1433,1482,-11586,-2587,1490,1396,-12106,-2602,1545,1307,-12654,-2568,1595,1216,-13240,-2470,1640,1125,-13873,-2306,1681,1025,-14446,-2113,1711,910,-14974,-1896,1733,784,-15469,-1657,1748,653,-15945,-1400,1758,521,-16417,-1129,1766,392,-16897,-847,1773,271,-17400,-557,1782,163,-17940,-264,1793,72,-18530,30,1810,4},
        {-1470,-6080,1130,2,-1770,-5879,1156,51,-2044,-5683,1180,117,-2298,-5494,1203,197,-2541,-5310,1225,286,-2779,-5132,1247,381,-3021,-4961,1268,475,-3274,-4796,1290,567,-3544,-4637,1312,651,-3840,-4485,1335,723,-4170,-4340,1360,779,-4525,-4203,1386,823,-4859,-4089,1410,859,-5178,-3994,1433,889,-5488,-3917,1454,913,-5794,-3855,1474,931,-6104,-3804,1494,943,-6422,-3763,1513,949,-6755,-3729,1532,951,-7109,-3699,1551,948,-7490,-3670,1570,940,-7908,-3655,1588,926,-8295,-3668,1601,905,-8661,-3702,1611,877,-9011,-3749,1618,844,-9354,-3801,1624,807,-9696,-3850,1632,765,-10046,-3889,1641,721,-10409,-3911,1655,675,-10795,-3907,1674,628,-11210,-3870,1700,581,-11675,-3796,1735,529,-12100,-3703,1771,470,-12495,-3593,1809,405,-12869,-3470,1849,337,-13231,-3335,1891,269,-13591,-3191,1934,202,-13959,-3041,1978,140,-14343,-2887,2024,84,-14754,-2733,2071,37,-15200,-2580,2120,2},
    },
}
-- Frosted glass and a pair of low relief silver inlays. The original
-- Cheek and Bell poses keep their registration at the moving throat.
local function winterCourt(list,group,style)
    local dark=style==2
    local shade=dark and 0x090f34 or 0x355d9a
    local lake=dark and 0x174698 or 0x65bdec
    local rim=dark and 0x40cfff or 0xe7fbff
    local snow=dark and 0xb5f6ff or 0xffffff
    local function dye(c,x,y,z,face,cut)
        local l=(floor(c/65536)*.21+floor(c/256)%256*.62+c%256*.17)/255
        local v=unit((l-.23)*1.46)
        if cut then
            local phase=unit(.57+.26*y+.18*abs(z))
            local facet=tint(dark and 0x123791 or 0x256bb7,dark and 0x1687fc or 0x55c7fc,snow,v)
            local water=exp(-((x+.41*y+.24*abs(z)+1.35)^2)*96)
            local facets=unit((v-.12)*1.25)
            local reflected=exp(-((x-.45*y+.25*abs(z)+1.49)^2)*52)
            facet=mix(facet,dark and 0x051640 or 0x1e5eab,.59*(1-facets)^2)
            facet=mix(facet,dark and 0x1671ea or 0x7bdcff,.261*reflected)
            return mix(mix(facet,lake,.224*(1-phase)),rim,.27*water+.095*phase^3+.36*facets^7)
        end
        if face then
            if c==0x316488 or c==0x498699 then return shade end
            local high=unit(.5+.43*y)
            local g=unit(.71*v+.29*high)
            local pearl=tint(0x244680,0x69bbe7,0xe0f7fc,g)
            if dark then
                pearl=mix(0x070d34,lake,ramp((g-.17)*1.42))
                pearl=mix(pearl,0x359bfa,ramp((g-.615)*2.57))
            end
            -- Preserve the old glints, subtle granulation and the dark well.
            pearl=mix(pearl,snow,ramp((l-.808)*6)*.86)
            local ripple=exp(-((y+.52-.138*(x+.2)^2)^2*124))*unit(1.13-abs(x))
            local ring=exp(-((x-1.451)^2*115))*ramp((sqrt(y*y+z*z)-.502)*7)
            local grain=sin(61*y+17*x+38*abs(z))*cos(83*x-56*y)
            local dust=ramp((.083-y)*1.89)*(.5+.5*grain)
            local stripe=exp(-((y+.331-.122*(x+.27)^2)^2*596))*abs(z)^2
            local iris=ramp((x-1.21)*5)*ramp((.59-sqrt(y*y+z*z))*13)
            pearl=mix(pearl,dark and 0x1260c7 or 0x4695d4,.52*iris)
            -- Fresnel strip and the occlusion under the silver cheek inlay follow
            -- the breath poses in object space. Keep the bell interior blue.
            local arc=exp(-((y-.77+.29*(x+.34)^2)^2*76))*ramp(-x*2.1)*abs(z)
            local shadow=exp(-((x+.694)^2*8.6+y*y*3.47))*ramp((abs(z)-.49)*3.14)
            local edge=ramp((x-1.271)*8)*exp(-((sqrt(y*y+z*z)-.477)^2*341))
            pearl=mix(pearl,shade,.39*shadow+.27*edge)
            local cap=exp(-((y-.87+.41*(x+.16)^2)^2*81))*ramp((.455-x)*1.9)
            local skirt=exp(-((y+.59-.23*(x+.25)^2)^2)*49)*abs(z)
            local grainEdge=skirt*max(0,grain)^3
            local socket=ramp((x-1.24)*6.9)*ramp((.486-sqrt(y*y+z*z))*11)
            pearl=mix(pearl,dark and 0x164084 or 0x216eae,.48*socket)
            pearl=mix(pearl,dark and 0x3c3283 or 0x70b6e2,.25*skirt)
            pearl=mix(pearl,snow,.044*dust+.119*stripe+.055*abs(z)^6+.43*arc+.49*cap+.21*grainEdge)
            -- Two unequal lobes of cool reflected light, with a narrow
            -- transmission rim. Avoid a luminous stripe through the eyes.
            local cheek=ramp((.979-x)*2.811)*ramp((x+.994)*2.613)
            local tide=y+.356-.13*(x+.251)^2+.043*sin(6*x+abs(z))+.014*grain
            local shadowBand=exp(-((tide+.148)^2)*26)
            local bounce=exp(-((tide-.023)^2)*119)
            local flash=exp(-((x+.248+.461*y)^2*17+(y-.661)^2*31))
            local sheen=exp(-((x+.252+.466*y)^2*126+(y-.702)^2*48))
            local pane=ramp((.014-y)*2.67)*ramp((.98-abs(y))*3.2)
            local needle=exp(-((y+.384-.281*x-.051*sin(4.9*x))^2)*671)
            local fracture=max(0,sin(37*x-61*y+5*abs(z))*cos(31*x+23*y))
            local mote=max(0,grain)^10*ramp((.291-y)*2.13)*cheek
            local filigree=(.108*needle+.174*fracture^8)*pane*cheek
            local stemLight=ramp((-y-.574)*2.854)*abs(z)^2
            pearl=mix(pearl,dark and 0x090b30 or 0x466cbd,.28*shadowBand*cheek+.18*stemLight)
            pearl=mix(pearl,dark and 0x298cf6 or 0xadf4ff,.393*bounce*cheek+.44*stemLight)
            pearl=mix(pearl,snow,.286*flash+.418*sheen+.211*mote+.68*filigree)
            local rad=sqrt(y*y+z*z)
            local foil=exp(-((rad-.494)^2)*553)*ramp((x-1.128)*4.1)
            local lipGlow=ramp((x-1.177)*5.8)*ramp((.447-rad)*11)
            pearl=mix(pearl,dark and 0x091b58 or 0x175797,.36*lipGlow)
            return mix(pearl,rim,.101*ripple+.041*abs(z)^6+.59*ring+.29*foil+.138*lipGlow*max(0,-y*2))
        end
        local tone=tint(shade,lake,rim,unit(l*1.17))
        local ice=unit((l-.57)*3.8)
        return mix(tone,snow,ice*.73)
    end
    -- Four low, cupped blades keep the original leaf pivots. Veins
    -- follow the curvature all the way to the thin frosted margin.
    local function winterLeaf(b,rear)
        b.points,b.faces={},{}
        local length=rear and 1.532 or 1.681
        local function sample(t,across,upper)
            local belly=max(0,sin(pi*t))^.56
            local dome=belly*sqrt(max(0,1-across^2))
            local centre=.265+.084*t+.071*sin(t*3.2)
            local fold=belly*(.058*across*sin(4.7*t)-.035*across*across)
            local x=length*t
            local z=belly*(across*(rear and .603 or .714)+.056*sin(t*4.9))
            local y=centre+fold+(upper and .303 or -.321)*dome
            if rear then y=y+.147*t end
            return x,y,z
        end
        form(b,40,40,function(t,a,i,j)
            local across=cos(a)
            local upper=sin(a)>0
            local x,y,z=sample(t,across,upper)
            local tip=ramp((t-.471)/.546)
            local edge=ramp((abs(across)-.728)*3.63)
            local cast=ramp(.56+.479*sin(a)+.271*across-.387*(1-t))
            local c=mix(shade,lake,.096+.791*cast)
            local dust=sin(35*i+49*j)*cos(3.2*i-16.43*j)
            local frost=ramp((t+.13*edge+.055*dust-.746)*4.91)
            c=mix(c,rim,(.078+.07*dust)*tip+.365*edge*tip+.49*frost)
            c=mix(c,snow,(.13+.127*dust)*frost+.15*edge^3*tip)
            c=mix(c,shade,.41*(1-t)^3+(rear and .17 or 0))
            if upper then
                local flecks=sin(79*t+22*across)*cos(27*t-31*across)
                local rake=exp(-((abs(across)-.36-.11*sin(t*6))^2)*57)
                c=mix(c,rim,.26*rake*sin(t*pi)+.28*frost*max(0,flecks))
                local border=exp(-((abs(across)-.884)^2)*123)
                local crest=exp(-((t-.762-.071*across)^2)*163)
                c=mix(c,shade,.147*crest+.235*exp(-((abs(across)-.175)^2)*41))
                c=mix(c,rim,.321*border*tip+.173*crest*max(0,flecks))
                c=mix(c,snow,.396*ramp((t+.19*edge+.041*flecks-.876)*9.1))
            end
            return x,y,z,c
        end)
        local function vein(start,stop,side,thickness)
            local nodes={}
            for j=0,10 do
                local t=j*.1
                local at=start+(stop-start)*t
                local across=.046*sin(5*at)+side*(.18*t+.666*t^1.82)
                local x,y,z=sample(at,across,true)
                local w=thickness*(.057+sin(pi*t)^.81)
                nodes[#nodes+1]={x,y+.004,z,w,w*.475}
            end
            tube(b,nodes,Z,19,7,dark and 0x448fe7 or 0xa4deff,snow)
        end
        vein(.059,.931,0,.023)
        for _,side in ipairs({1,-1}) do
            vein(.17,.56,side,.016)
            vein(.355,.76,side,.013)
            vein(.539,.84,side,.009)
        end
    end
    for _,b in ipairs(list) do
        local key=b.joint
        b.source="Winter_"..style.."_"..key
        b.tint,b.court=nil,nil
        local face=Skin.frostFace[key] or Skin.frostLip[key]
        local cut=key:sub(1,3)=="ice"
        if key=="rearLeft" or key=="rearRight" or key=="foot" or key=="footRight" then
            winterLeaf(b,key=="rearLeft" or key=="rearRight")
        elseif not Skin.frostEyeSign[key] then
            for _,p in ipairs(b.points) do p[4]=dye(p[4],p[1],p[2],p[3],face,cut) end
        elseif key=="eyes" or key=="frostEye" then
            local sign=Skin.frostEyeSign[key]
            for _,p in ipairs(b.points) do
                if p[4]>=0x88cde9 and p[4]<=0xc0f0ff and p[2]<.49 then p[4]=dark and 0x24caff or 0x3aa9eb end
            end
            if dark then
                -- Cut the upper edge of the iris along the brow on the sphere.
                -- Leaving an oval behind the brow makes a second dark eyelid.
                local function lid(lon)
                    return Skin.iceLatitude+.212+.36*(lon-Skin.iceLongitude)
                end
                for _,p in ipairs(b.points) do
                    local x,y,z=p[1]+.227,p[2],abs(p[3])
                    local len=sqrt(x*x+y*y+z*z)
                    local lon=math.acos(x/sqrt(x*x+z*z))
                    local lat=math.asin(y/len)
                    local lim=lid(lon)
                    if lat>lim-.073 then
                        lat=lim-.073+.074*(1-exp(-(lat-lim+.073)*13))
                        p[1],p[2],p[3]=-.227+len*cos(lat)*cos(lon),len*sin(lat),sign*len*cos(lat)*sin(lon)
                    end
                end
                local nodes={}
                for j=-6,6 do
                    local t=j/6
                    local lon=Skin.iceLongitude+.326*t
                    local lat=lid(lon)-.028*t*t
                    local r=1.185-.039*t*t
                    nodes[#nodes+1]={-.227+r*cos(lat)*cos(lon),r*sin(lat),sign*r*cos(lat)*sin(lon),
                        .038*(1-t*t)+.003,.022*(1-t*t)+.003}
                end
                tube(b,nodes,Y,16,8,0x020721,0x0b1b38)
            end
        end
    end
    -- Shift the entire lens, highlights and closed lid on the same sphere.
    for _,b in ipairs(list) do
        local sign=Skin.frostEyeSign[b.joint]
        if sign then
            local a=.030*sign
            local c,s=cos(a),sin(a)
            for _,v in ipairs(b.points) do
                local x,z=v[1]+.227,v[3]
                v[1],v[3]=-.227+c*x+s*z,c*z-s*x
                v[5],v[7]=c*v[5]+s*v[7],c*v[7]-s*v[5]
            end
        end
    end
    local swan=group("swan","WinterSilver")
    local wing={group("plumes","WinterPlumes"),group("plumesMid","WinterMantle"),group("plumesLow","WinterPinions")}
    local collar=group("petals","WinterPetals")
    local ink=dark and 0x030a29 or 0x5066a4
    local silk=dark and 0x1b3168 or 0xeff8ff
    local tip=dark and 0x59cfff or 0xffffff
    -- Use the cheek plane for the scroll. The binormal of a vertical
    -- tangent would flip a guided sweep at the two bends of the neck.
    local function relief(x,y)
        local dx=x+.227
        return sqrt(max(.46,1.161^2-.79*y*y-min(.34,dx*dx*.62)))
    end
    for _,sign in ipairs({1,-1}) do
        local function enamel(batch,p,n,m,paint)
            local x,y,h,r,w,nx,ny
            form(batch,n,m,function(t,a,i,j)
                if j==1 then
                    x,y,h,r,w=path(p,t)
                    local ox,oy=path(p,t-.002)
                    local tx,ty=path(p,t+.002)
                    nx,ny=normalize(oy-ty,tx-ox,0)
                end
                local f,g=sin(a)*sign,cos(a)
                local u,v=f*r,g*w
                local color,lift=paint(t,f,g)
                if i==0 or i==n then u,v,lift=0,0,0 end
                local px,py=x+u*nx,y+u*ny
                return px,py,sign*(relief(px,py)+h+v+(lift or 0)),color
            end)
        end
        -- The rising line narrows at the throat and turns into one
        -- uninterrupted crown, brow and short, downturned bill.
        local neck={{-.123,-.712,.036,.001,.001},{-.209,-.537,.083,.073,.039},
            {-.364,-.385,.108,.142,.052},{-.586,-.271,.124,.132,.064},
            {-.765,-.086,.143,.094,.051},{-.788,.149,.147,.074,.052},
            {-.714,.354,.165,.078,.058},{-.532,.493,.171,.097,.059},
            {-.347,.512,.148,.136,.078},{-.215,.447,.144,.112,.071},
            {-.159,.354,.119,.051,.033},{-.076,.249,.092,.002,.002}}
        enamel(swan,neck,62,23,function(t,f,g)
            local edge=abs(f)
            local c=dark and mix(0x06102f,0x234484,.28+.5*g-.3*f) or mix(0xa6bde9,0xfcffff,.47+.5*g-.39*f)
            local stripe=exp(-((edge-.694+.08*sin(t*5))^2)*32)
            local flare=exp(-((t-.684+.042*f)^2)*135)+.569*exp(-((t-.133-.053*f)^2)*255)
            c=mix(c,0xf3fbff,.758*stripe+.235*exp(-((f+.33)^2)*19)+.37*flare)
            c=mix(c,dark and 0x7ddfff or 0x80b5ef,.82*ramp((t-.848)*8.2))
            local bevel=exp(-((edge-.772)^2)*88)
            return mix(c,ink,.914*ramp((edge-.832)*6.61)),.011*bevel*sin(pi*t)
        end)
        local z=sign*(relief(-.253,.45)+.221)
        oval(swan,-.253,.45,z,.042,.027,.022,dark and 0x63bbff or ink,dark and snow or 0x173370,7,12,-.63)
        oval(swan,-.243,.46,z+.016*sign,.012,.011,.009,0x8acaff,snow,5,8)
        -- Short coverts are recessed behind the mobile flight feathers.
        -- They keep the fan continuous when the three outer layers separate.
        local bed={{-.471,.406,-.042,.005,.001},{-.728,.211,-.014,.249,.036},
            {-.934,.086,.006,.347,.054},{-1.157,.012,.009,.301,.044},
            {-1.377,-.074,.012,.194,.027},{-1.526,-.111,.008,.002,.001}}
        enamel(swan,bed,22,12,function(t,f,g)
            local ribs=cos(10.6*f+1.51*t)
            local shade=dark and 0x071336 or 0x92afe0
            return mix(shade,silk,.33+.237*g+.162*ribs+.19*t),.012*ribs*sin(pi*t)
        end)
        -- Two sculpted primaries per joint. The underside is darker than
        -- the pearl ridge. Both sides use exactly the same baked rail.
        for i,guide in ipairs(winterRails[style]) do
            local layer=floor((i+1)/2)
            local primary=i%2==1
            local batch=wing[layer]
            local n=#guide/4-1
            local x,y,z,r,dx,dy
            local edgeCold=dark and 0x239fff or 0xa9d7ff
            local core=dark and 0x183878 or 0xdbeaff
            local heel=dark and 0x030820 or 0x4c6caa
            form(batch,n,20,function(t,a,k,j)
                if j==1 then
                    local at=1+4*k
                    x,y,z,r=guide[at]*.0001,guide[at+1]*.0001,guide[at+2]*.0001,guide[at+3]*.0001
                    local lo,hi=max(1,at-4),min(#guide-3,at+4)
                    dx,dy=normalize(guide[hi]-guide[lo],guide[hi+1]-guide[lo+1],0)
                end
                local f=sin(a)*sign
                local g=cos(a)
                local outer=abs(f)
                local crown=sin(t*pi)
                local tilt=.22*cos(4.6*t+.384*i)+.089
                local split=.63+.075*sin(i*4.158)
                local nick=exp(-((t-split-.053*(1-outer))^2)*1451)
                    +.79*exp(-((t-split-.16-.044*(1-outer))^2)*1809)
                local flute=exp(-((f-.029)^2)*46)
                local secondary=exp(-((outer-.39-.08*cos(4.7*t))^2)*45)
                local barb=cos(t*59-5.6*outer+.64*i)
                local taper=1-.389*nick*max(0,f)^3-.112*max(0,barb)^5*outer^5*crown
                local u=f*r*taper
                local v=r*(g*(.206+.114*flute+.033*secondary)+tilt*f-.212*f*f+.034*barb*outer)
                local px,py=x-dy*u,y+dx*u
                local shade=ramp(.382+.409*g-.438*f-.387*(1-t)^3)
                local c=mix(heel,core,shade)
                local gloss=exp(-((t-.51+.146*f+.092*sin(i*1.6))^2)*56)
                c=mix(c,silk,.34*secondary+.205*gloss+.094*max(0,barb)*outer)
                c=mix(c,ink,ramp((f-.28)*2.34)*.736+.37*exp(-((outer-.263)^2)*72))
                local distal=ramp((t-.62)*2.81)
                c=mix(c,edgeCold,(.581+.088*barb)*distal+.16*flute)
                c=mix(c,tip,.59*flute+.211*outer^8+.373*distal+.174*gloss+.134*max(0,barb)^3*secondary)
                if i==6 then c=mix(c,dark and 0xc3dfff or 0xfdfbff,.18+.58*shade) end
                local high=exp(-((f+.608)^2)*58)*ramp((t-.18)*3.44)
                c=mix(c,snow,(dark and .408 or .634)*high+.416*t^8+.376*nick*outer)
                return px,py,sign*(relief(px,py)+z+v),c
            end)
        end
        for j=1,2 do
            local y=.205-.112*j
            enamel(swan,{{-.085,y,.052,.001},{.046,y-.049,.067,.013,.007},{.16,y-.156,.064,.001}},
                12,6,function(t,f) return mix(lake,snow,.54+.31*f) end)
        end
    end
    for i=1,7 do
        local a=i*2*pi/7
        local nodes={}
        for j=0,4 do
            local k=j/4
            local r=.213+.377*k+.062*sin(k*pi)
            nodes[#nodes+1]={-.128+cos(a)*r,-.903-(.398+.046*cos(3*a))*k,sin(a)*r,.175*sin(k*pi)+.001,.064*sin(k*pi)+.001}
        end
        sweep(collar,nodes,{-sin(a),0,cos(a)},12,10,function(t,f,g)
            local c=mix(shade,lake,.56+.35*g)
            return mix(c,rim,.69*t*t+.39*exp(-f*f*40)+.13*abs(f)^5)
        end)
    end
end
function Skin.build(id,court,style,compact)
    local list={}
    local function group(joint,name)
        local b={joint=joint,name=name,points={},faces={}}
        if court and (id=="Husk" or id=="Torch") then
            b.botanical=joint~="spark" and joint~="eyes" and joint~="flame" and joint~="brow"
            b.portrait=joint=="eyes"
            b.dry=id=="Husk" and (joint=="head" or joint=="foot" or joint=="fuse")
        end
        list[#list+1]=b
        return b
    end
    builders[id](group,court,style,compact)
    if id=="Frost" and style then winterCourt(list,group,style) end
    return finish(list)
end
-- The long dragon is a single stream of flame. The front has a swept
-- silhouette and a forked crest, with no solid mask or separate facial parts.
-- Small connected seams are baked together. Scaling X extends the crack,
-- never its height or the thickness of the glowing rim on either side.
local function basalt(part,lip)
    local shard=part("SerpentFault")
    local function fault(p)
        -- A guide on the vertical axis keeps sharp doglegs in the ground.
        -- Separate dark shoulders and a much thinner vein share a centerline.
        for j=0,1 do
            local pts={}
            for i,v in ipairs(p) do
                pts[i]={v[1],j*.014,v[2],.007,v[3]*(j==0 and 1 or .4)}
            end
            sweep(shard,pts,Y,(#p-1)*3,6,function(t,f,g)
                if j==0 then return mix(0x09122c,0x0849aa,.13+.68*f-.4*t) end
                return tint(0x0546da,0x05c2ff,0xd4fcff,.92-.61*t+.11*cos(t*13)-.22*g*g)
            end)
        end
    end
    fault({{.01,0,0},{.084,.008,.115},{.207,-.035,.096},{.292,.016,.088},{.42,-.052,.061},
        {.475,-.031,.072},{.552,.072,.063},{.619,.057,.054},{.711,.131,.05},
        {.765,.123,.038},{.907,.035,.029},{1,.072,0}})
    fault({{.279,.011,0},{.336,.073,.057},{.453,.141,.044},{.476,.222,.034},{.534,.265,0}})
    fault({{.476,-.035,0},{.514,-.12,.042},{.609,-.138,.028},{.672,-.246,0}})
    fault({{.716,.131,0},{.787,.213,.033},{.859,.242,0}})
    -- Broken basalt blocks separated by recessed blue seams. Vary the arc
    -- width, radial setback and height without breaking the circular profile.
    local pieces=27
    local function edge(j) return (j+.278*sin(j*2*pi*11/pieces)+.103*cos(j*2*pi*5/pieces))*2*pi/pieces end
    for j=0,pieces-1 do
        local start,finish=edge(j),edge(j+1)
        local split=(j%7==1 or j%11==5)
        local lift=split and .033 or .129+.058*sin(j*2.179)+.031*cos(j*4.21)
        local width=split and .053 or .119+.049*cos(j*3.765)
        local base=.846+.042*sin(7*j)+.022*cos(4*j)
        local gap=split and .246 or .026+.061*(.5+.5*cos(j*6.87))
        form(lip,10,12,function(t,a)
            local angle=start+(finish-start)*(gap+(1-2*gap)*t)
            local g,f=cos(a),-sin(a)
            local r=sin(pi*t)^.186
            local chip=.014*sin(3*a+5*t+2.17*j)+.008*sin(2*a-11*t+1.6*j)
            local rad=base+r*(width*g+chip)
            local h=.068+lift*(.37+r*f+.22*g)+chip+.046*(.75-t)
            local char=mix(0x080f29,0x394876,.24+.27*f+chip*12+.153*sin(j))
            local heat=unit(-1.28*g+.085+.16*sin(8*t+j))
            local col=mix(mix(char,0x054cd9,heat),0x43dcff,heat^5*(.47+.34*cos(4*t+j)))
            return rad*cos(angle),h,rad*sin(angle),col
        end)
        local line={}
        for k=0,7 do
            local t=k/7
            local a=start+(finish-start)*(gap+(1-2*gap)*t)
            local r=base-.96*width+.019*sin(t*9+j)
            line[#line+1]={r*cos(a),.137+lift*.11,r*sin(a),.021*sin(t*pi),.019*sin(t*pi)}
        end
        tube(lip,line,Y,10,6,0x0758ee,0x68edff)
    end
end

-- Three twisting petals of fire enclose a short, bright seed. The longest
-- tongue follows the incoming meteor, then turns upright on the ground.
local function pearlCore(jewel)
    blueJet(jewel,{{0,-.78,0,0},{.02,-.58,.01,.37,.41},
        {-.04,-.24,0,.54,.53},{.03,.036,0,.511,.457},
        {.12,.356,-.014,.345,.282},{.048,.695,.071,.155,.17},
        {-.18,1.134,.167,0}},X,25,16,.19)
    for j=1,3 do
        local strand,line={},{}
        for i=0,13 do
            local u=i/13
            local a=j*2*pi/3+3.68*u+.26*sin(7*u)
            local f=sin(pi*u)
            local r=.11+f*(.585-.14*u)+.35*u^4
            local y=-.667+(1.84+.19*sin(2*j))*u
            strand[i+1]={r*cos(a),y,r*sin(a),.224*f,.235*f}
            local outer=r+.183*f
            line[i+1]={outer*cos(a),y,outer*sin(a),.038*f}
        end
        blueJet(jewel,strand,X,28,10,.008)
        tube(jewel,line,X,25,7,0x0c7bff,0xd6faff)
    end
end

local function glide(b)
    -- Greyscale allows each moving stroke to carry its own team tint.
    for side=-1,1,2 do
        sweep(b,{{.61,0,side*.071,0},{.248,0,side*.118,.007,.08},
            {-.061,.004,side*.192,.008,.104},{-.36,0,side*.216,.005,.042},
            {-.77,0,side*.328,0}},Y,14,6,function(t,f,g)
            return mix(0x8aacc8,0xffffff,.28+.47*f+.21*g+.15*sin(7*t))
        end)
    end
end

function Skin.serpentFX(blue)
    local list={}
    local function part(name)
        local b={joint=name,name=name,source="Serpent_"..name,freeze=true,points={},faces={}}
        list[#list+1]=b
        return b
    end
    local red,amber,gold,white=0xe52707,0xff8509,0xffd32a,0xffffce
    -- Broad foot, a hot fold along the top, then a fine, red trailing edge.
    local function flame(b,p,hot,axis,curves,sides)
        if blue then
            curves,sides=(curves or 14)+5,(sides or 10)+3
        end
        sweep(b,p,axis or Y,curves or 14,sides or 10,function(t,f,g,h,l,a)
            local ridge=.56+.37*f+.15*sin(8*t+3*g)
            local heat=ridge-.81*t*t+.16*sin(4*a+5*t)
            if blue then
                local thread=.5+.5*cos(5*a+6*t+sin(11*t))
                heat=heat-.081+.31*thread^3+.067*sin(12*t+g*2)
            end
            local shade=hot and tint(0xff7f11,0xffe353,0xffffeb,heat+.30) or tint(0xc51708,0xff5404,0xffcd13,heat)
            return shade,h*(1+.11*cos(3*a+t*9)),l*(1+.14*sin(4*a+t*7))
        end)
    end
    -- The broad leading blaze sweeps up into a pair of long forked flames.
    -- Viewed from above the silhouette narrows in front and fans out behind.
    local front=part("SerpentBlaze")
    if not blue then
        flame(front,{{2.08,.033,0,0},{1.71,.035,0,.43,.63},{.88,.22,0,.69,.87},
            {.07,.33,0,1.02,1.17},{-.8,.22,0,1.05,1.34},{-1.62,.06,0,.75,1.01},
            {-2.77,.31,0,0}},false,Y,28,21)
        flame(front,{{2.024,.053,0,0},{1.57,.41,0,.19,.418},{.748,.776,0,.254,.49},
            {-.035,1.17,0,.344,.736},{-.784,1.39,0,.282,.609},{-1.83,1.16,0,.14,.32},
            {-2.747,1.38,0,0}},true,Y,24,14)
        for s=-1,1,2 do
            local z=s
            flame(front,{{1.67,.068,z*.17,0},{1.091,.19,z*.639,.21,.226},
                {.13,.073,z*1.11,.291,.32},{-.71,.3,z*1.32,.34,.289},
                {-1.654,.48,z*1.603,.23,.191},{-2.302,.31,z*1.716,.17,.136},
                {-3.35,.595,z*1.877,0}},false,Y,22,12)
            flame(front,{{1.657,.246,z*.201,0},{.796,.48,z*.671,.109,.161},
                {-.342,.701,z*1.097,.253,.226},{-1.38,.717,z*1.521,.111,.135},
                {-2.274,.47,z*1.67,0}},true)
            -- The forks are continuous with the crest and curl into points.
            flame(front,{{.411,.678,z*.278,0},{-.05,1.067,z*.596,.287,.391},
                {-.743,1.518,z*.816,.281,.351},{-1.518,1.69,z*1.172,.212,.211},
                {-2.21,1.684,z*1.431,.14,.136},{-3.121,2.137,z*1.632,0}},true,Y,21,11)
            flame(front,{{-.631,1.41,z*.765,0},{-1.052,1.699,z*.955,.154,.18},
                {-1.395,2.145,z*.974,.106,.102},{-2.027,2.479,z*1.083,0}},true)
            flame(front,{{-.077,.135,z*.56,0},{-.538,.076,z*1.03,.185,.343},
                {-1.199,-.215,z*1.189,.212,.358},{-2.062,-.138,z*1.347,.154,.238},
                {-2.895,.106,z*1.167,0}},false)
        end
    end
    -- Only the warm serpent uses individual segments. Blue uses FlameSpine.
    if not blue then
        for i=1,2 do
            local b=part(i==1 and "SerpentFlow" or "SerpentSurge")
            sweep(b,{{1.709,0,0,0},{1.141,.013,0,.595,.758},{.52,0,0,.851,.977},
                {-.37,.034,0,.868,1.042},{-1.039,.079,0,.7,.923},{-1.695,.101,0,.486,.49},
                {-2.219,.244,.039,0}},Y,16,18,function(t,f,g,h,l,a)
                local stripe=.5+.5*sin(4*a+t*5.35)
                local glow=.248+.392*f+.418*stripe-.314*t*t
                local c=i==1 and tint(0xae1208,0xff4804,0xffbc0c,glow) or tint(0xf43d03,0xff8b04,0xffed43,glow)
                return c,h*(.89+.154*stripe),l*(.89+.142*stripe)
            end)
            for s=-1,1,2 do
                flame(b,{{.741,.164,s*.538,0},{.189,.233,s*.894,.211,.147},
                    {-.483,.456,s*.944,.209,.156},{-1.171,.392,s*1.198,.11,.101},
                    {-1.695,.47,s*1.323,0}},false,Y,10,7)
            end
        end
    end
    local band=part("SerpentCurrent")
    flame(band,{{1.526,.29,0,0},{.869,.649,.077,.18,.385},{.314,.794,.162,.228,.463},
        {-.473,.845,.111,.231,.489},{-1.218,.762,-.111,.183,.33},{-2.339,.851,-.286,0}},true,Y,16,11)
    -- Animated independently along the outside of each bend.
    local wisp=part("SerpentWisp")
    flame(wisp,{{.689,.021,0,0},{.214,.183,0,.237,.286},{-.446,.477,0,.297,.296},
        {-.953,.776,.021,.197,.16},{-1.394,.797,.053,.12,.129},{-1.942,.759,.12,.087,.079},
        {-2.594,1.14,.074,0}},false,Y,14,8)
    flame(wisp,{{.547,.153,0,0},{.03,.435,0,.125,.193},{-.527,.781,0,.094,.153},
        {-.932,.982,0,.061,.068},{-1.572,.909,.029,0}},true,Y,9,7)
    local tail=part("SerpentPlume")
    if not blue then
        flame(tail,{{1.552,0,0,0},{.994,0,0,.489,.556},{.058,.163,0,.591,.639},
            {-.859,.034,.23,.384,.413},{-1.828,.27,.426,.291,.351},
            {-2.706,.676,.358,.191,.234},{-3.831,.756,0,0}},true,Y,17,12)
        for s=-1,1,2 do
            flame(tail,{{1.158,.034,0,0},{.641,.068,s*.357,.261,.32},
                {-.117,.26,s*.651,.379,.35},{-1.213,.171,s*.874,.23,.226},
                {-2.882+s*.34,.604,s*1.151,0}},false)
            flame(tail,{{.794,.159,0,0},{.066,.422,s*.276,.17,.215},{-.793,.721,s*.486,.144,.144},
                {-1.736,1.363,s*.59,0}},true)
        end
    end
    local jewel=part("SerpentPearl")
    if not blue then
        oval(jewel,0,0,0,.8,.8,.8,0xa31221,0xff7a16,11,20)
        for j=1,3 do
            local pts={}
            for k=0,10 do
                local u=k/10
                local a=j*2*pi/3+u*3.6
                local rad=.798*sin(u*pi)
                pts[#pts+1]={cos(a)*rad,.793*cos(u*pi),sin(a)*rad,.014+.082*sin(pi*u)}
            end
            tube(jewel,pts,X,22,7,amber,white)
        end
    end
    -- Round, raised volcanic lip. The inside glows beneath a dark crust.
    local lip=part("SerpentRim")
    if not blue then
        weaveRim(lip,88,12,function(phi,a)
            local f,g=sin(a),cos(a)
            local chip=.53*sin(19*phi)+.29*cos(35*phi)+.18*sin(7*phi)
            local r=.85+.127*g+.025*chip+.009*sin(13*phi+a*2)
            local h=(.154+.051*chip)*(.98+f)
            local heat=unit(-.94*g+.09+.077*chip+.09*sin(24*phi))
            local col=mix(mix(0x281921,0x7a3221,.32+.32*f+.22*chip),0xff4610,heat)
            return r*cos(phi),h,r*sin(phi),mix(col,0xffc146,heat^5)
        end)
    end
    -- A short-lived pressure wave built from tapered, overlapping crests.
    -- This surface only appears after contact, never during targeting.
    local shock=part("SerpentWave")
    for j=1,9 do
        local crest={}
        for k=0,8 do
            local u=k/8
            local a=(j+u*1.25)*2*pi/9
            local r=.85+.153*u+.019*sin(3*j+u*7)
            local h=sin(pi*u)
            crest[#crest+1]={r*cos(a),.055+.132*h*h,.97*r*sin(a),.084*h,(blue and .057 or .092)*h*(1.3-u)}
        end
        sweep(shock,crest,Y,14,8,function(t,f,g)
            return tint(0xfd3906,0xff9d16,0xfffaab,.43+.31*f-.32*g+.12*sin(5*t))
        end)
    end
    if blue then
        blueSurface(list)
        basalt(part,lip)
        pearlCore(jewel)
        -- An off-centre strand and a much finer filament ride the broad
        -- crest. Each strand reaches past its neighbours in tight turns.
        blueJet(band,{{1.18,.534,.08,0},{.624,.851,.274,.11,.105},
            {.125,.984,.273,.136,.226},{-.69,1.036,.057,.172,.19},
            {-1.358,1.109,-.265,.11,.12},{-2.097,1.16,-.377,.079,.062},
            {-2.773,1.226,-.206,0}},Y,18,9,.047)
        tube(band,{{1.061,.712,.118,0},{.297,1.038,.166,.048},
            {-.601,1.19,.071,.042},{-1.27,1.245,-.198,.022},{-2.56,1.291,-.164,0}},
            Y,17,6,0x166fff,0xbdfaff)
        -- A shallow, fractured bed with a dark center and an uneven hot rim.
        -- The live cracks run just above it, then cool back into this relief.
        local basin=part("SerpentBasin")
        form(basin,44,104,function(u,a)
            local r=sin(pi*u)
            local chips=.38*cos(7*a+8*r)+.34*sin(12*a-6*r)+.28*sin(29*a+22*r)
            local band=sin(r*23+1.63*chips+sin(a*3))
            local radius=r*(.86+.036*chips)
            local vein=max(0,cos(11*a+2.3*r+1.2*chips))^5
            local edge=ramp((r-.49)*1.94)
            local col=mix(0x070b22,0x203673,.08+.24*band+.15*chips+.36*r)
            col=mix(col,0x0866d8,edge*(.36+.28*chips)+.28*vein*r)
            local y=.058+.01*(u>.5 and 1 or -1)+r*(.014*chips+.009*band)+.041*edge
            return radius*cos(a),y,radius*sin(a),col
        end)
        blueHead(front)
        -- One taper with a fork which unravels, rather than a thick terminal bulb.
        foldFire(tail,{{1.397,0,0,0},{.79,0,0,.224,.259},{.332,.053,0,.403,.454},
            {-.153,.021,0,.386,.473},{-.853,-.037,.233,.288,.32},
            {-1.484,.211,.331,.227,.252},{-2.142,.366,.146,.163,.181},
            {-2.873,.182,-.162,.084,.117},{-3.819,.412,-.265,0}},Y,31,13,.321)
        for side=-1,1,2 do
            foldFire(tail,{{.867,0,0,0},{.242,.164,.218*side,.196,.216},
                {-.337,.171,.426*side,.173,.237},{-1.033,.256,.713*side,.122,.141},
                {-1.867,.539,side*.63,.087,.101},{-2.73+.21*side,.592,side*.889,0}},Y,19,9,.157)
        end
        glide(part("SerpentGlide"))
    end
    return finish(list)
end
return Skin
