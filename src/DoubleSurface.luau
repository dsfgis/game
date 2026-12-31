-- Geometry is built once per element, then frozen and shared by the court and the bag.
local Models=require(script.Parent:WaitForChild("PlantModels"))
local V,rgb=Vector3.new,Color3.fromRGB
local sin,cos,abs,clamp=math.sin,math.cos,math.abs,math.clamp
local function add(b,p,n,c)
    local colour=math.floor(c.R*255+.5)*65536+math.floor(c.G*255+.5)*256+math.floor(c.B*255+.5)
    local i=#b.points+1
    b.points[i]={p.X,p.Y,p.Z,colour,n.X,n.Y,n.Z}
    return i
end
local function tri(b,i,j,k)
    b.faces[#b.faces+1]={i,j,k}
end

-- Intersect three bisector planes on the sphere. Both neighbouring plates
-- use the very same corners so the narrow luminous seams never open up.
local function shellCells(count)
    local sites,corners={},{}
    for i=1,count do
        local y=1-(i-.5)*2/count
        local r=math.sqrt(1-y*y)
        local t=i*2.39996+(count==14 and .298 or .17)*sin(i*4.91)
        sites[i]=V(r*cos(t),y,r*sin(t))
        corners[i]={}
    end
    for i,a in ipairs(sites) do
        for j=i+1,count do
            for k=j+1,count do
                local axis=(a-sites[j]):Cross(a-sites[k]).Unit
                if axis:Dot(a)<0 then axis=-axis end
                local height=axis:Dot(a)+.00001
                local keep=true
                for _,s in ipairs(sites) do
                    if s:Dot(axis)>height then keep=false break end
                end
                if keep then
                    table.insert(corners[i],axis)
                    table.insert(corners[j],axis)
                    table.insert(corners[k],axis)
                end
            end
        end
    end
    for i,list in ipairs(corners) do
        local u=sites[i]:Cross(V(0,1,0)).Unit
        local v=sites[i]:Cross(u)
        local function angle(p) return math.atan2(p:Dot(v),p:Dot(u)) end
        table.sort(list,function(a,b) return angle(a)<angle(b) end)
    end
    return sites,corners
end
local plates,edges=shellCells(14)
local seeds,ribs=shellCells(23)
local function surface(b,k)
    local flame=k.flame
    local sites=flame and plates or seeds
    local corners=flame and edges or ribs
    local rings=flame and {0,.037,.079,.15,.32,.64} or {0,.041,.089,.157,.33,.58,.81}
    local light=V(-.38,.63,.67).Unit
    local function point(n,site,id,row)
        local x,y,z=n.X,n.Y,n.Z
        local lamp=clamp(.48+.49*n:Dot(light),0,1)
        local normal,radius,col=n,.5,nil
        if flame then
            -- A sloped bevel and a warmer recess around each differently tilted plate.
            n=(n+V(.055*sin(7*y+3*z)+.019*cos(15*z),.064*sin(6*z-5*x),
                .045*cos(9*x+y*3)+.022*sin(12*y))).Unit
            local lift=.5+.5*sin(id*7.91)
            local q=clamp(.21+.42*lamp+.24*site:Dot(light)+.17*lift,0,1)
            col=k.edge:Lerp(k.mid,q)
            local broad=clamp(n:Dot(site),.78,1)
            radius=.478+.033*lift+.012*sin(x*7+z*5)-.068*(broad-.86)
            normal=n:Lerp(site,.69).Unit
            if row==1 then
                col=k.vein
                radius=.448
                normal=n
            elseif row==2 then
                col=k.white:Lerp(k.vein,.58)
                radius=.467
                normal=n
            elseif row==3 then
                col=k.edge:Lerp(col,.71)
                radius-=.013
                normal=(n*2-site).Unit
            elseif row==4 then
                col=col:Lerp(k.vein,.11+.29*math.max(0,(n-site).Y*2))
                normal=(n*1.63-site*.63).Unit
            else
                col=col:Lerp(k.vein,.21*math.max(0,site.Y+.35))
            end
        else
            -- Warp continuous lines across the whole fruit. Most of the bright
            -- veins are on the crown, leaving a clear green translucent foot.
            n=(n+V(.049*sin(y*11+z*3),.044*cos(z*12+x*4),.028*sin(x*12-y*7))).Unit
            normal=n
            col=k.base:Lerp(k.mid,clamp(.17+.83*lamp+.046*sin(id*4.2),0,1))
            col=col:Lerp(rgb(242,255,155),.24*math.max(0,n.Z)^4)
            local line=clamp(.46+.29*y+.23*sin(x*7+z*6)+.13*cos(y*9+z*5),.03,1)
            if row<=4 then
                local strength=row==1 and .98 or row==2 and .84 or row==3 and .41 or .1
                col=col:Lerp(k.vein,clamp(strength*(line+.14),0,1))
            end
            col=col:Lerp(rgb(196,241,65),.34*math.max(0,-y)^4)
        end
        return add(b,n*radius,normal,col)
    end
    for id,site in ipairs(sites) do
        local face=corners[id]
        local boundary={}
        local cuts=flame and 4 or 5
        for j,a in ipairs(face) do
            local c=face[j%#face+1]
            for m=0,cuts-1 do
                local p=a:Lerp(c,m/cuts).Unit
                boundary[#boundary+1]=p
            end
        end
        local prev
        for row,f in ipairs(rings) do
            local ring={}
            for j,p in ipairs(boundary) do
                ring[j]=point(p:Lerp(site,f).Unit,site,id,row)
            end
            if prev then
                for j=1,#ring do
                    local l=j%#ring+1
                    tri(b,prev[j],prev[l],ring[l])
                    tri(b,prev[j],ring[l],ring[j])
                end
            end
            prev=ring
        end
        local center=point(site,site,id,10)
        for j=1,#prev do tri(b,prev[j],prev[j%#prev+1],center) end
    end
end

-- Short, blunt glacier with a broken crown. Local +X is always forward.
-- The two end faces and the sides meet along the same serrated outline.
local function glacier(b,k)
    local rim={
        V(.64,-.035,0),V(.51,.14,0),V(.53,.28,0),V(.32,.31,0),
        V(.24,.427,0),V(-.15,.403,0),V(-.50,.44,0),V(-.407,.235,0),
        V(-.52,.073,0),V(-.46,-.099,0),V(-.53,-.337,0),V(-.25,-.322,0),
        V(-.132,-.386,0),V(.164,-.369,0),V(.376,-.406,0),V(.433,-.221,0)
    }
    local ridge={
        V(.316,-.056,.358),V(.19,.077,.391),V(.241,.229,.324),V(.1,.226,.37),
        V(.016,.298,.325),V(-.19,.272,.348),V(-.308,.29,.288),V(-.298,.136,.365),
        V(-.384,.033,.25),V(-.291,-.058,.315),V(-.317,-.212,.247),V(-.19,-.225,.284),
        V(-.117,-.323,.315),V(.068,-.242,.337),V(.185,-.224,.303),V(.175,-.136,.361)
    }
    local ocean,azure,teal,cyan=rgb(25,82,164),rgb(38,127,192),rgb(53,182,215),rgb(110,224,239)
    local cols={ocean,azure,azure,ocean,cyan,teal,cyan,teal,azure,cyan,teal,azure,ocean,azure,azure,ocean}
    local function facet(a,p,q,c,line)
        local n=(p-a):Cross(q-a).Unit
        local l,r,u=add(b,a,n,line and k.white or c),add(b,p,n,line and k.white or c),add(b,q,n,line and k.vein or c)
        if not line then tri(b,l,r,u) return end
        local i=add(b,a:Lerp(q,.143),n,c)
        local j=add(b,p:Lerp(q,.143),n,c:Lerp(cyan,.19))
        local m=add(b,q:Lerp(a:Lerp(p,.5),.179),n,c:Lerp(k.edge,.24))
        tri(b,l,r,j) tri(b,l,j,i) tri(b,i,j,m) tri(b,i,m,u) tri(b,m,j,u)
    end
    for _,sign in ipairs({1,-1}) do
        local mirror=V(1,1,sign)
        local center=V(-.078,.012,.454*sign)
        for i,r in ipairs(rim) do
            local j=i%#rim+1
            local a,p,q,h=r,rim[j],ridge[j]*mirror,ridge[i]*mirror
            if sign<0 then a,p,q,h=p,a,h,q end
            facet(a,p,q,cols[i],true)
            facet(a,q,h,cols[i]:Lerp(teal,.15),i==2 or i==4 or i==14)
            local n=(q-h):Cross(center-h).Unit
            local id=add(b,center,n,teal:Lerp(cyan,.57))
            local outer=i<=4 or i>=12
            local t=outer and cyan or teal:Lerp(cyan,.72)
            local s=outer and k.white or cyan
            local o=add(b,h,n,s)
            local f=add(b,q,n,s)
            local u=add(b,h:Lerp(center,.089),n,t)
            local v=add(b,q:Lerp(center,.089),n,t:Lerp(teal,.24))
            tri(b,o,f,v) tri(b,o,v,u) tri(b,u,v,id)
        end
    end
end
return function(k)
    local batch={freeze=true,points={},faces={}}
    if k.ice then glacier(batch,k) else surface(batch,k) end
    local _,p=Models.surface(batch,"DoubleCore_"..k.id)
    p.Material=Enum.Material.SmoothPlastic
    k.template=p
end
