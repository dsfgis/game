-- UV paint for a single deforming pod. Bake it into static vertex colours once per flavour.
-- The sphere, mouth, stem and leaf all carry their paint through squash and recoil.
local S=game:GetService("ReplicatedStorage")
local Models=require(S:WaitForChild("PlantModels"))
local Paint={}
local V=Vector2.new
local pi,cos,sin,abs,exp,sqrt=math.pi,math.cos,math.sin,math.abs,math.exp,math.sqrt
local clamp=math.clamp
local rgb=Color3.fromRGB
local cream=rgb(255,247,223)
local white=rgb(255,254,252)
local palettes={
    {rgb(255,140,178),rgb(249,64,121),rgb(171,15,74),rgb(65,10,47),rgb(255,206,218)},
    {rgb(115,250,172),rgb(27,208,117),rgb(3,128,79),rgb(8,56,55),rgb(206,255,218)},
    {rgb(137,209,255),rgb(69,150,254),rgb(41,65,183),rgb(28,25,85),rgb(215,239,255)}
}
local function ease(x)
    x=clamp(x,0,1)
    return x*x*(3-2*x)
end
local function spot(x,y,cx,cy,w,h)
    return exp(-((x-cx)/w)^2-((y-cy)/h)^2)
end
local function cheek(p,x,y)
    local c=p[2]:Lerp(p[1],.17+.71*ease(y))
    -- Two sweeping syrup veins and a translucent chin, mirrored on both sides.
    local mask=ease((x-.16)*5)*ease((.94-x)*7)
    local f=y+.41*x-.32*(x-.61)^2
    local line=f-.582
    c=c:Lerp(p[3],mask*(.724*exp(-(line/.052)^2)+.68*exp(-((line-.119)/.046)^2)))
    c=c:Lerp(p[5],.735*mask*exp(-((line+.068)/.039)^2))
    c=c:Lerp(p[5],.51*mask*exp(-((line-.064)/.018)^2))
    c=c:Lerp(p[3],.58*ease((.215-y)*6))
    local curve=.127+1.09*(x-.56)^2
    c=c:Lerp(p[5],.862*exp(-((y-curve)/.036)^2)*mask)
    c=c:Lerp(p[3],.34*spot(x,y,.672,.546,.113,.081))
    for i=0,2 do
        local r=spot(x,y,.604+.048*i,.526-.029*i+.021*(i%2),.012,.014)
        c=c:Lerp(p[3],.74*r)
    end
    local s=y-.836+.71*(x-.558)^2
    c=c:Lerp(p[5],.813*exp(-(s/.049)^2)*exp(-((x-.542)/.204)^2))
    c=c:Lerp(white,.94*spot(x,y,.468,.732,.047,.035)+.81*spot(x,y,.539,.752,.018,.021))
    return c
end
local function bell(p,u,v)
    local c=p[2]:Lerp(p[1],.37+.53*v)
    c=c:Lerp(p[3],.55*exp(-((u-.26)/.129)^2))
    c=c:Lerp(p[5],(.50+.29*v)*exp(-((u-.486)/.044)^2))
    c=c:Lerp(white,.82*spot(u,v,.505,.761,.019,.141))
    c=c:Lerp(p[5],.66*exp(-((u-.542)/.018)^2))
    c=c:Lerp(p[3],ease((u-.538)/.11))
    return c:Lerp(p[4],ease((u-.633)/.145))
end
local function stalk(p,x,y)
    local k=sin(2*pi*(y*4.23-x))
    return p[2]:Lerp(cream,ease((k+.2)*3)):Lerp(white,.37*exp(-((k-.21)/.16)^2))
end
local function leaf(p,x,y,chip)
    local h=abs(y-.5)
    local c=p[3]:Lerp(p[2],.38+.58*ease(x+.2-h*1.71))
    -- The icing follows the changing width of the folded blade. A pale
    -- midrib, short veins and one narrow reflection keep the leaf readable.
    local vein=sin(8*pi*(x-h*.58-.11*h*h))
    c=c:Lerp(p[1],.45*ease((vein-.54)*2)*ease((.43-h)*4))
    c=c:Lerp(p[5],.88*exp(-(h/.029)^2))
    c=c:Lerp(p[1],.84*spot(x,y,.48,.626,.237,.073))
    c=c:Lerp(white,.68*spot(x,y,.494,.643,.118,.027)+.43*spot(x,y,.657,.636,.025,.028))
    local drip=x-.802+.051*cos(25*y)+.024*sin(49*y)
    c=c:Lerp(p[3],.59*exp(-((drip+.014)/.031)^2))
    c=c:Lerp(cream,ease(drip*21))
    c=c:Lerp(p[3],.31*spot(x,y,.871,.50,.071,.275))
    if chip and chip>0 then
        c=c:Lerp(p[3],math.min(1,chip*1.41))
        c=c:Lerp(p[5]:Lerp(cream,.54),ease((chip-.25)*1.28))
    end
    return c
end
-- Rounded ribbons follow the meridians of a sphere, including the
-- shoulder visible when it rolls. Return the lacquer tint AND the relief
-- used by the mesh, so the dark seam sits below the cream even at a bank.
local function candy(p,t,a,big)
    local r=sin(t)
    local face=math.min(t,pi-t)
    local z=math.abs(cos(t))
    local wrap=big and 5*(a-.738*t-.083*sin(2.2*t))
        or a-11.36*t-.39*sin(3.56*t)
    local k=(wrap/(2*pi)+.5)%1-.5
    local w=big and (.063+.130*math.max(0,sin(2.63*face))^.78)
        or (.205+.046*sin(2.73*t)+.025*cos(5.16*t))
    local d=abs(k)-w
    local curve=ease(.5-d*(big and 13 or 14))
    local hub=1-ease((r-(big and .071 or .044))/.074)
    local edge=ease((r-(big and .753 or .862))/(big and .164 or .114))
    local fondant=math.max(hub,curve*(1-edge))
    local bevel=exp(-((d-.032)/.041)^2)*(1-edge)*(1-hub)
    local body=p[2]:Lerp(p[1],(.08+.29*z+.14*sin(wrap))*(big and .71 or 1))
    body=body:Lerp(p[3],.14+.40*(1-z)+.18*math.max(0,cos(wrap)))
    body=body:Lerp(p[4],.61*bevel)
    local milk=p[5]:Lerp(white,.24+.69*ease(1-abs(k)/w)+.07*z)
    local col=body:Lerp(milk,fondant)
    col=col:Lerp(white,hub*.92)
    -- A coloured layer is visible over the spiral, especially around
    -- the receding side. Keep the white cream clear of specular clipping.
    col=col:Lerp(p[2],fondant*(big and .16 or (.22+.13*(1-z))))
    if big then col=col:Lerp(p[3],.166*(1-fondant)) end
    -- A light returned through the shoulder, then a deep, uninterrupted
    -- fruit-coloured border. Keep the pinwheel bold at gameplay size.
    col=col:Lerp(p[1],.40*exp(-((r-.808)/.064)^2))
    col=col:Lerp(p[3],edge*(big and .91 or .46))
    col=col:Lerp(p[5],(big and .22 or .57)*exp(-((r-.918)/.029)^2))
    col=col:Lerp(p[4],(big and .41 or .16)*ease((r-.958)*27))
    local rise=(.014*fondant+.008*math.max(0,cos(wrap))-.007*bevel)*ease(r*6)*(1-edge)
    return col,.486+rise
end
local painters={Pod=cheek,Bell=bell,Stalk=stalk,Rosette=leaf}
local orb={}
local function tint(col,v)
    return math.floor(clamp(col.R*v+.5,0,255))*65536+
        math.floor(clamp(col.G*v+.5,0,255))*256+math.floor(clamp(col.B*v+.5,0,255))
end
-- Add one sample along each edge of the face, preserving its animation rig,
-- silhouette and smooth normals. The smaller freckles survive the bake.
local function refine(b)
    local edges,faces={},{}
    local points=b.points
    local function mid(i,j)
        if i>j then i,j=j,i end
        local key=i*65536+j
        if edges[key] then return edges[key] end
        local a,d=points[i],points[j]
        local g=math.floor((math.floor(a[4]/256)%256+math.floor(d[4]/256)%256)*.5)
        local p={(a[1]+d[1])*.5,(a[2]+d[2])*.5,(a[3]+d[3])*.5,g*65793}
        if a[8] or d[8] then p[8]=((a[8] or 0)+(d[8] or 0))*.5 end
        if a[5] and d[5] then
            local n=Vector3.new(a[5]+d[5],a[6]+d[6],a[7]+d[7]).Unit
            p[5],p[6],p[7]=n.X,n.Y,n.Z
        end
        points[#points+1]=p
        edges[key]=#points
        return #points
    end
    for _,f in ipairs(b.faces) do
        local i,j,k=f[1],f[2],f[3]
        local x,y,z=mid(i,j),mid(j,k),mid(k,i)
        faces[#faces+1]={i,x,z}
        faces[#faces+1]={x,j,y}
        faces[#faces+1]={y,k,z}
        faces[#faces+1]={x,y,z}
    end
    b.faces=faces
end
local function texcoords(b,key,i,v)
    local x,y,z=v[1],v[2],v[3]
    if key=="Pod" then return (x+1.296)/2.293,(y-1.029)/2.623 end
    if key=="Bell" then return math.ceil((i-1)/36)/28,(y-1.52)/1.81 end
    if key=="Stalk" then
        return ((i-2)%12)/12,(y-.19)/1.51
    end
    return x/1.741,.5+z/1.37
end
local function mapkey(name)
    return name:sub(1,4)=="Leaf" and "Rosette" or name
end
function Paint.map(b,name,form)
    local key=mapkey(name)
    local paint=painters[key]
    if b.cuts then
        for i in pairs(b.cuts) do b.points[i][8]=1 end
    end
    if key=="Pod" or name=="Rosette" and not Models.light then refine(b) end
    b.uv={}
    for i,v in ipairs(b.points) do
        local u,h=texcoords(b,key,i,v)
        b.uv[i]=V(clamp(u,.004,.996),1-clamp(h,.004,.996))
        local g=math.floor(v[4]/256)%256
        local shade=clamp(math.floor(173+.436*g),161,255)
        if key=="Bell" and u>.65 then shade=math.max(98,shade-38) end
        v[4]=tint(paint(palettes[form],clamp(u,0,1),clamp(h,0,1),v[8]),shade)
    end
end
local function shell(big,form)
    local name=big and "Peppermint" or "SugarCurl"
    local front,steps=big and 36 or 68,big and 90 or 52
    local rows=front+13
    local b={freeze=true,uv={},points={},faces={}}
    local prev
    for i=0,rows do
        local t=pi*.5*(i<=front and i/front or 1+(i-front)/(rows-front))
        local ring={}
        for j=0,steps-1 do
            -- Rotate each row into the ribbon. Reserve extra rows around the edge.
            local a=2*pi*j/steps+(big and .738*t+.083*sin(2.2*t) or 0)
            if j>0 and (i==0 or i==rows) then ring[j]=ring[0]
            else
                local x,y,z=sin(t)*cos(a),sin(t)*sin(a),cos(t)
                local col,r=candy(palettes[form],t,a,big)
                local v=#b.points+1
                -- Perturb the normals across each ridge, not the silhouette.
                local slope=(select(2,candy(palettes[form],t,a+.018,big))-r)*-56
                local tangent=clamp(slope,-.19,.19)*sin(2*t)
                local normal=Vector3.new(x-sin(a)*tangent,y+cos(a)*tangent,z).Unit
                b.points[v]={x*r,y*r,z*r,tint(col,255),normal.X,normal.Y,normal.Z}
                b.uv[v]=V(.5+x/2.03,.5-y/2.03)
                ring[j]=v
            end
        end
        if prev then
            for j=0,steps-1 do
                local k=(j+1)%steps
                if i<rows then table.insert(b.faces,{prev[j],ring[j],ring[k]}) end
                if i>1 then table.insert(b.faces,{prev[j],ring[k],prev[k]}) end
            end
        end
        prev=ring
    end
    local _,p=Models.surface(b,name)
    p.Material=Enum.Material.SmoothPlastic
    p.Reflectance=.034
    p:SetAttribute("SugarPaint",name..form)
    p:SetAttribute("PinwheelBlades",big and 5 or 0)
    return p
end
-- Bake one curved segment of the large hard candy per flavour. Use the
-- same five-fold twist as the pinwheel, with a pale broken interior.
local function slice(form)
    local p=palettes[form]
    local b={freeze=true,points={},faces={}}
    local last
    for i=0,14 do
        local f=i/14
        local row={}
        local t=.045+1.385*f
        local turn=.738*t+.083*sin(2.2*t)
        for j=0,15 do
            local v=j*pi/8
            local a=turn+.617*cos(v)
            local r=sin(t)*.50
            local z=cos(t)*.29+.128*sin(v)*sin(f*pi)^.51
            local col=candy(p,t,a,true)
            if j>8 then col=p[5]:Lerp(p[2],.48+.21*sin(f*14)) end
            row[j]=#b.points+1
            b.points[row[j]]={r*cos(a),r*sin(a),z,tint(col,255)}
        end
        if last then
            for j=0,15 do
                local k=(j+1)%16
                table.insert(b.faces,{last[j],row[k],row[j]})
                table.insert(b.faces,{last[j],last[k],row[k]})
            end
        end
        last=row
    end
    local _,q=Models.surface(b,"CandyShard")
    q.Material=Enum.Material.SmoothPlastic
    return q
end
function Paint.bake()
    for form=1,3 do
        orb[form]={}
        for _,big in ipairs({true,false}) do
            local ok,p=pcall(shell,big,form)
            if ok then orb[form][big]=p end
        end
        local ok,p=pcall(slice,form)
        if ok then orb[form].fragment=p end
    end
end
function Paint.fragment(form)
    local p=orb[form].fragment
    return p and p:Clone()
end
function Paint.ball(big,form)
    local p=orb[form] and orb[form][big]
    return p and p:Clone()
end
return Paint
