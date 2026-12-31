-- Shared geometry helpers. All shapes are local cosmetic parts, outside Combat.
local S=game:GetService("ReplicatedStorage")
local Models=require(S:WaitForChild("PlantModels"))
local Art={}
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,pi=math.sin,math.cos,math.pi
function Art.part(root,name,size,cf,color,shape)
    local p=Instance.new("Part")
    p.Anchored,p.CanQuery,p.CanCollide,p.CanTouch,p.CastShadow=true,false,false,false,false
    p.Name,p.Size,p.CFrame,p.Color=name,size,cf,color
    p.Material=Enum.Material.SmoothPlastic
    if shape=="oval" then
        local mesh=Instance.new("SpecialMesh")
        mesh.MeshType=Enum.MeshType.Sphere
        mesh.Parent=p
    elseif shape=="tube" then p.Shape=Enum.PartType.Cylinder end
    p.Parent=root
    return p
end
function Art.beam(root,name,color)
    local p=Art.part(root,name,V(.02,.02,.02),C(),color,"oval")
    p.Material,p.Transparency=Enum.Material.Neon,1
    return p
end
function Art.line(p,a,b,r,alpha)
    local d=(a-b).Magnitude
    if d<.001 or alpha<=.001 then p.Transparency=1 return end
    p.CFrame=CFrame.lookAt((a+b)*.5,b)
    p.Size=V(r,r,d+r*.44)
    p.Transparency=1-math.clamp(alpha,0,1)
end
function Art.batch()
    return {points={},faces={},freeze=true}
end
function Art.point(b,p,col,n)
    local c=math.floor(col.R*255+.5)*65536+math.floor(col.G*255+.5)*256+math.floor(col.B*255+.5)
    local i=#b.points+1
    b.points[i]={p.X,p.Y,p.Z,c,n.X,n.Y,n.Z}
    return i
end
function Art.tri(b,a,c,d)
    b.faces[#b.faces+1]={a,c,d}
end
function Art.quad(b,a,c,d,e)
    Art.tri(b,a,c,d)
    Art.tri(b,a,d,e)
end
function Art.bake(b,name)
    local _,p=Models.surface(b,name)
    p.Material=Enum.Material.SmoothPlastic
    return p
end
function Art.effect(root,kit)
    local p=kit.icon and kit.icon:Clone()
    if not p then
        p=Art.part(root,"Suit",V(.3,.3,.04),C(),kit.light,"oval")
    end
    p.Parent=root
    p.Transparency=1
    return p
end

-- Separate outlines for the four suits. A raised bevel follows each curve.
-- The spade has pointed shoulders and a flared stem, even when viewed upside down.
local white=rgb(255,252,231)
local function contour(id)
    local path={}
    local function point(x,y) path[#path+1]={x,y} end
    local function arc(b,c,d,e,x,y,n)
        local a=path[#path]
        for i=1,n do
            local t=i/n
            local u=1-t
            point(u^3*a[1]+3*u*u*t*b+3*u*t*t*d+t^3*x,u^3*a[2]+3*u*u*t*c+3*u*t*t*e+t^3*y)
        end
    end
    if id=="ice" then
        point(0,.571) point(-.403,0) point(0,-.571)
    elseif id=="flame" then
        point(0,.216)
        arc(-.18,.592,-.529,.416,-.483,.129,10)
        arc(-.438,-.119,-.143,-.253,0,-.515,10)
    elseif id=="blue" then
        point(0,.562)
        arc(-.139,.335,-.463,.213,-.463,-.047,10)
        arc(-.463,-.298,-.179,-.363,0,-.176,10)
    else
        point(0,.503)
        arc(-.2,.51,-.327,.285,-.186,.119,10)
        arc(-.447,.185,-.581,-.158,-.373,-.3,10)
        arc(-.254,-.38,-.11,-.303,0,-.176,6)
    end
    for j=#path-1,2,-1 do point(-path[j][1],path[j][2]) end
    return path
end
local outlines={}
for _,id in ipairs({"plain","flame","ice","blue"}) do outlines[id]=contour(id) end
local function drawBadge(b,kind,cf,sz,color,edge)
    local normal=cf.ZVector
    local function p(x,y,z,c)
        return Art.point(b,cf*V(x*sz,y*sz,z*sz),c,normal)
    end
    local path=outlines[kind]
    local gem=kind=="ice"
    local gleam=color:Lerp(edge,gem and .49 or .115)
    local center=p(0,gem and 0 or .01,.029,color)
    local outer,inside={},{}
    for j,v in ipairs(path) do
        local x,y=v[1],v[2]
        local shine=math.clamp((y-x)*1.53,0,1)
        local rim=edge:Lerp(white,.53*shine)
        outer[j]=p(x*1.081,y*1.081,0,rim)
        inside[j]=p(x,y,.012,color:Lerp(gleam,shine))
    end
    for j=1,#path do
        local i=j%#path+1
        Art.quad(b,outer[j],outer[i],inside[i],inside[j])
        if gem then
            local x,y=path[j][1],path[j][2]
            local u,v=path[i][1],path[i][2]
            local cut=j==1 and white or j==2 and color or j==3 and edge or gleam
            local tip=p(x*.24+u*.24,y*.24+v*.24,.03,cut)
            Art.tri(b,center,inside[j],tip)
            Art.tri(b,inside[j],inside[i],tip)
            Art.tri(b,inside[i],center,tip)
        else
            Art.tri(b,center,inside[j],inside[i])
        end
    end
    if kind=="plain" or kind=="blue" then
        local last
        for j=0,6 do
            local f=j/6
            local w=.053+.165*f^3
            local y=-.109-.408*f
            local left,right=p(-w,y,.033,color),p(w,y,.033,color)
            if last then Art.quad(b,last[1],left,right,last[2]) end
            last={left,right}
        end
    end
end

-- Flat strokes on the two independently printed faces. The rear uses its
-- actual suit, including the corners, with alternating rays and fine inlays.
local function pen(b,face,z)
    local function p(x,y,c) return Art.point(b,face*V(x,y,z),c,face.ZVector) end
    local function stroke(x,y,u,v,width,c,d)
        local len=math.sqrt((x-u)^2+(y-v)^2)
        local dx,dy=(y-v)*width/(2*len),(u-x)*width/(2*len)
        Art.quad(b,p(x-dx,y-dy,c),p(u-dx,v-dy,d or c),p(u+dx,v+dy,d or c),p(x+dx,y+dy,c))
    end
    local function jewel(x,y,w,h,c,d)
        Art.quad(b,p(x+w,y,c),p(x,y+h,d),p(x-w,y,c),p(x,y-h,c))
    end
    return stroke,jewel
end
local function printFace(b,k,face,high,back)
    local tint=back and k.back or k.paper
    local ink=k.pip
    local trim,glint=k.trim,k.light
    local under=tint:Lerp(trim,back and .48 or .27)
    local line=pen(b,face,.001)
    if high or back then
        for j=0,23 do
            local a=j*pi/12
            local x,y=cos(a),sin(a)
            local r=.263+(j%2==0 and .036 or 0)
            line(.226*x,.241*y,r*x,r*1.03*y,.006,under,tint)
        end
    end
    for turn=0,1 do
        local corner=face*A(0,0,turn*pi)
        local s,gem=pen(b,corner,.005)
        local x,y=-.234,.397
        if k.rank=="K" then
            s(x-.033,y-.064,x-.033,y+.064,.026,ink)
            s(x-.034,y-.017,x+.044,y+.065,.025,ink)
            s(x-.013,y+.004,x+.045,y-.064,.027,ink)
            for _,h in ipairs({-.064,.064}) do s(x-.059,y+h,x-.009,y+h,.012,ink) end
        else
            s(x-.046,y-.067,x-.004,y+.064,.024,ink)
            s(x+.046,y-.067,x+.004,y+.064,.024,ink)
            s(x-.029,y-.016,x+.029,y-.016,.017,ink)
            for _,d in ipairs({-1,1}) do s(x+.027*d,y-.066,x+.067*d,y-.066,.01,ink) end
        end
        drawBadge(b,k.id,corner*C(x,.257,.009),.112,ink,trim)
        gem(.261,.424,.032,.047,trim,glint)
        if high or back then
            s(.14,.465,.268,.344,.011,trim,glint)
            s(.197,.464,.272,.395,.008,glint,trim)
            s(-.13,.465,.104,.465,.008,trim,glint)
            if k.air then
                -- Tapered cut silver feathers, with a star between the tips.
                gem(0,.374,.024,.063,trim,glint)
                for _,d in ipairs({-1,1}) do
                    for j=0,2 do
                        local h=.333-.019*j
                        s(.039*d,h,.158*d,h+.066-.009*j,.016-.003*j,trim,glint)
                    end
                    s(.03*d,.317,.158*d,.363,.007,ink,trim)
                end
            else
                for _,d in ipairs({-1,1}) do
                    s(0,.418,.058*d,.339,.018,glint,trim)
                    s(.058*d,.339,.128*d,.397,.017,trim,glint)
                    s(.128*d,.397,.096*d,.304,.018,glint,trim)
                    s(0,.3,.1*d,.3,.016,glint,trim)
                end
                gem(0,.35,.022,.036,trim,glint)
            end
        end
    end
    drawBadge(b,k.id,face*C(0,0,.018),back and .433 or .48,ink,trim)
end
local function card(k,high)
    local b=Art.batch()
    local w,h=.376,.554
    local edge=high and k.light or k.trim
    local function outline(d,z,col,normal)
        local ring={}
        local r=.051-.26*d
        for j=0,3 do
            local dx,dy=(j==0 or j==3) and 1 or -1,j<2 and 1 or -1
            for l=0,4 do
                local a=(j+l/4)*pi*.5
                local p=V(dx*(w-d-r)+r*cos(a),dy*(h-d-r)+r*sin(a),z)
                local q=col:Lerp(white,.14*math.max(0,dy*.5-dx*.5))
                ring[#ring+1]=Art.point(b,p,q,normal)
            end
        end
        return ring
    end
    local function connect(one,two,flip)
        if flip then one,two=two,one end
        for i,a in ipairs(one) do
            local j=i%#one+1
            Art.quad(b,a,one[j],two[j],two[i])
        end
    end
    local back
    for _,sign in ipairs({-1,1}) do
        local n=V(0,0,sign)
        local fill=sign>0 and k.paper or k.back
        local last=outline(0,.014*sign,k.ink,n)
        if back then connect(back,last,true) else back=last end
        for _,item in ipairs({{.008,.022,k.trim},{.023,.026,edge},{.032,.027,fill},{.043,.028,fill},
                {.049,.029,high and k.trim or fill},{.055,.03,fill}}) do
            local ring=outline(item[1],item[2]*sign,item[3],n)
            connect(last,ring,sign<0)
            last=ring
        end
        local center=Art.point(b,V(0,0,.032*sign),fill:Lerp(k.trim,high and .16 or .065),n)
        for i,a in ipairs(last) do
            local z=last[i%#last+1]
            if sign>0 then Art.tri(b,a,z,center) else Art.tri(b,z,a,center) end
        end
        local face=C(0,0,.036*sign)*A(0,sign>0 and 0 or pi,0)
        printFace(b,k,face,high,sign<0)
    end
    return Art.bake(b,k.rank.."_"..k.id..(high and "_Royal" or "_Classic"))
end
-- Small two-sided silhouettes shared between trails, skyward sparks
-- and the last wave of fragments. A shallow ridge catches the light.
local function fragment(k)
    local b=Art.batch()
    local function sample(t)
        local f=sin(pi*t)
        if k.air and k.id=="blue" then
            return .19*(t-.48)^2-.036,.237*f^.63*(1-.64*(math.floor(18*t)%4==1 and 1 or 0))
        elseif k.id=="ice" then
            return 0,.31*(1-math.abs(2*t-1))
        elseif k.id=="flame" then
            if k.air then return .092*f,.36*f^.65*(1.34-t) end
            return .13*sin(2*pi*t)*t,.35*f*(1-t*.9)
        elseif k.air then
            return 0,.426*(1-math.abs(2*t-1))^3.8
        elseif k.id=="blue" then
            return t<.5 and .21*t or .21*t-.214,.106*f+.038
        end
        return .39*f,.156*f
    end
    for _,side in ipairs({1,-1}) do
        local prev
        local n=V(0,0,side)
        for j=0,18 do
            local t=j/18
            local x,w=sample(t)
            local row={}
            for d=-1,1 do
                local pos=V(x+w*d*side,t-.5,(d==0 and .056 or .012)*side)
                local tint=d==0 and k.light or d==1 and k.trim or k.lime
                row[d]=Art.point(b,pos,tint,n)
            end
            if prev then
                for d=-1,0 do Art.quad(b,prev[d],prev[d+1],row[d+1],row[d]) end
            end
            prev=row
        end
    end
    return Art.bake(b,"Filigree_"..k.id)
end
function Art.fragment(root,k)
    if not k.fragment then return Art.effect(root,k) end
    local p=k.fragment:Clone()
    p.Name,p.Transparency,p.Parent="ElementShard",1,root
    return p
end
function Art.prepare(k,high)
    if not k.icon then
        local b=Art.batch()
        drawBadge(b,k.id,C(),1,k.pip,k.light)
        k.icon=Art.bake(b,"Pip_"..k.id)
    end
    k.template=card(k,high)
    k.template:SetAttribute("PipInk",k.pip)
    k.template:SetAttribute("PrintedSuit",k.id)
    if high then k.fragment=fragment(k) end
end
-- Eight frames of light, drawn once in card-local coordinates. The white ridge
-- stays narrow, with different outer falloffs on each suit. Shared by all courts.
function Art.wake(k)
    local W,H=176,50
    local img=assert(game:GetService("AssetService"):CreateEditableImage({Size=Vector2.new(2*W,8*H)}))
    local buf=buffer.create(W*H*4)
    local dim=buffer.create(W*H*4)
    local abs,max,clamp,exp=math.abs,math.max,math.clamp,math.exp
    local shadow=k.id=="plain"
    local flame=k.id=="flame"
    local crystal=k.id=="ice"
    local core=shadow and rgb(186,201,255) or flame and rgb(255,95,47) or crystal and rgb(255,207,83) or rgb(255,237,189)
    local glow=shadow and rgb(65,57,157) or flame and rgb(220,14,53) or crystal and rgb(215,147,45) or rgb(98,145,242)
    local wire=crystal and rgb(255,247,163) or k.light
    if k.air then
        core,glow,wire=k.paper,k.lime,k.light
        flame=false
    end
    for frame=0,7 do
        local a=frame*pi/4
        for x=0,W-1 do
            local u=1-(x+.5)/W
            local fade=(1-u)^.53*clamp(u*19,0,1)
            local bend=sin(8.7*u-a)
            local curl=flame and .19*sin(14*u-2*a)+.06*sin(28*u-3*a) or .067*bend
            local span=.046+.604*(1-u)^1.18
            local strand=k.id=="blue" and (k.air and .78*sin(6*u-a) or .56*math.asin(sin(24*u-a)))
                or crystal and .76*math.asin(bend) or k.air and .91*sin((k.id=="flame" and 9.2 or 7.51)*u-a) or bend
            local center=span*strand
            local y2=-center*.69+.08*cos(13*u-a)*(1-u)
            local split=1-.53*clamp((u-.42)/.18,0,1)
            for y=0,H-1 do
                local f=((y+.5)/H*2-1)-curl*u
                local r=abs(f)
                local inner=exp(-r*(12+16*u))
                local haze=exp(-1.9*(r/(span+.077))^2)
                local hair=exp(-abs(f-center)*(25+21*u))+.8*exp(-abs(f-y2)*34)
                local flicker=.74+.26*sin(24*u-2*a+r*7)
                local diamond=abs((u*6-frame*.25)%1-.5)+r*.79
                local flash=crystal and exp(-abs(diamond-.205)*46)*haze or 0
                local alpha=clamp((.51*haze*flicker+.98*inner+1.27*hair+.76*flash)*fade,0,1)
                if k.air then
                    local pearl=exp(-abs((u*5-frame*.125)%1-.5)*21-abs(f-y2)*8)
                    alpha=clamp((.27*haze+.73*inner+1.35*hair+.82*pearl)*fade,0,1)
                end
                local c=glow:Lerp(core,clamp(.19*haze+.87*inner+.37*hair,0,1)):Lerp(wire,clamp(.74*hair+.74*inner+.83*flash,0,1))
                local offset=4*(x+W*y)
                buffer.writeu8(buf,offset,c.R*255+.5)
                buffer.writeu8(buf,offset+1,c.G*255+.5)
                buffer.writeu8(buf,offset+2,c.B*255+.5)
                buffer.writeu8(buf,offset+3,alpha*255+.5)
                buffer.writeu32(dim,offset,buffer.readu32(buf,offset))
                buffer.writeu8(dim,offset+3,alpha*split*255+.5)
            end
        end
        img:WritePixelsBuffer(Vector2.new((frame%2)*W,math.floor(frame/2)*H),Vector2.new(W,H),buf)
        img:WritePixelsBuffer(Vector2.new((frame%2)*W,(4+math.floor(frame/2))*H),Vector2.new(W,H),dim)
        if frame%4==3 then task.wait() end
    end
    k.atlas={image=img,content=Content.fromObject(img),width=W,height=H}
end
return Art
