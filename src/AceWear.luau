-- Formal outfit. The wardrobe and the duel share the same fitted pieces.
local S=game:GetService("ReplicatedStorage")
local Art=require(S:WaitForChild("AceArt"))
local Display=require(S:WaitForChild("DisplaySettings"))
local scale=require(S:WaitForChild("Combat")).visualScale
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,pi=math.sin,math.cos,math.pi
local Wear={}
local lens=C(.784,2.813,1.009)*A(-.121,.579,.021)
-- The two patterns own separate baked geometry. Baking may yield in Studio.
-- Bake the original bright cheek and muzzle on Double's own geometry.
-- These parts must not reuse (or recolour) the green Double/K mesh cache.
local bright={}
local function bakeGreen(court)
    local shapes=require(S:WaitForChild("PlantShape"))
    local models=require(S:WaitForChild("PlantModels"))
    local parts=shapes.build("Double",0,court,true)
    local set={}
    for _,name in ipairs({"Pod","Bell","CrownLeaf","Stalk"}) do
        local b=parts[name]
        b.court,b.botanical,b.freeze=court,true,true
        b.source=(court and "SilverCourt" or "SilverPicker")..name
        local _,p=models.surface(b,name)
        p:SetAttribute("BrightGreen",true)
        set[name]=p
    end
    bright[court]=set
end
local leafTint={Rosette=rgb(255,255,255),LeafLeft=rgb(255,255,255),LeafRear=rgb(224,239,237),LeafFar=rgb(224,239,237)}
local simple={Head=rgb(168,225,70),Cheeks=rgb(178,226,82),BlossomBack=rgb(136,204,62),BlossomRim=rgb(175,232,82),
    BlossomShade=rgb(99,169,54),Leaf=rgb(110,188,57),CrownLeaf=rgb(91,174,55),LeafTip=rgb(148,212,73),
    Stem=rgb(109,181,62),Curl=rgb(100,180,58),CurlTip=rgb(147,215,75)}
local function dressGreen(m)
    local fallback
    for _,p in ipairs(m:GetChildren()) do
        if not p:IsA("BasePart") then continue end
        local name=p.Name
        if p:IsA("MeshPart") then
            local court=p:GetAttribute("CourtFinish")~=nil
            local key=(name=="StemMid" or name=="StemTip") and "Stalk" or name
            if key=="Pod" or key=="Bell" or key=="Stalk" or key=="CrownLeaf" then
                local source=bright[court] and bright[court][key]
                if not source and (key=="Pod" or key=="Bell") then
                    -- Older clients may only have the shared set of plant meshes.
                    fallback=fallback or require(S.PlantModels).clone("Pea",court)
                    source=fallback:FindFirstChild(name)
                end
                if source and source:IsA("MeshPart") then
                    local copy=source:Clone()
                    copy.Name,copy.CFrame,copy.Size=name,p.CFrame,p.Size
                    copy:SetAttribute("CourtFinish",p:GetAttribute("CourtFinish"))
                    copy.Parent=m
                    p:Destroy()
                end
            elseif leafTint[name] then p.Color=leafTint[name] end
        elseif simple[name] then
            p.Color=simple[name]
        end
    end
    if fallback then fallback:Destroy() end
end
local function pattern(air)
    local black,coal,velvet=rgb(21,18,28),rgb(50,44,56),rgb(36,28,44)
    local silk,red,wine=rgb(212,46,73),rgb(153,21,52),rgb(74,9,29)
    local gold,light,ivory=rgb(241,164,40),rgb(255,226,118),rgb(255,241,212)
    if air then
        black,coal,velvet=rgb(190,202,231),rgb(253,252,255),rgb(232,238,255)
        silk,red,wine=rgb(51,127,253),rgb(20,67,163),rgb(98,131,202)
        gold,light,ivory=rgb(144,167,202),rgb(246,254,255),rgb(251,252,255)
    end
    local pieces={}
    -- A curved brim, shallow crease in the crown and contrasting ribbon are
    -- made as a single surface. The coat uses a separate rippled, open profile.
    local function lathe(name,rows,fn)
        local b=Art.batch()
        local prev
        local slices=52
        for i,a in ipairs(rows) do
            local ring={}
            for j=0,slices do
                local t=2*pi*j/slices
                local p,n,col=fn(a,t,i)
                ring[j]=Art.point(b,p,col,n)
                if j>0 and prev then Art.quad(b,prev[j-1],ring[j-1],ring[j],prev[j]) end
            end
            prev=ring
        end
        pieces[name]=Art.bake(b,name)
    end
    local tilt=C(-.254,3.206,0)*A(.04,-.054,.235)
    local function hat()
        lathe("SilkTop",{
            {.004,-.04,black,-1},{.96,-.043,black,-1},{1.249,-.009,black,-.38},
            {1.281,.046,black,0},{1.264,.087,coal,.38},{1.225,.105,velvet,1},
            {.846,.086,black,1},{.834,.118,wine,0},{.824,.147,red,0},
            {.817,.308,silk,0},{.815,.373,red,0},{.803,.383,black,0},
            {.803,.431,velvet,0},{.818,.746,coal,0},{.857,1.039,velvet,0},
            {.856,1.095,black,0},{.823,1.123,coal,1},{.693,1.111,velvet,1},
            {.45,1.086,black,1},{.001,1.099,velvet,1},
        },function(a,t)
            local r,h,c=a[1]*(a[2]<.11 and .763 or .833),a[2]*.848,a[3]
            local bevel=a[4]
            local brim=h<.11 and .1*math.max(0,r-.74)*sin(2*t+.48) or 0
            local sheen=math.max(0,cos(t-1.53))^34+.35*math.max(0,cos(t+.84))^22
            return tilt*V(r*cos(t),h+brim,.91*r*sin(t)),
                tilt:VectorToWorldSpace(V((1-math.abs(bevel))*cos(t),bevel,(1-math.abs(bevel))*sin(t)).Unit),
                c:Lerp(h<.38 and h>.114 and silk or air and ivory or rgb(133,117,136),.33*sheen)
        end)
    end
    -- Two fitted panels, each open at the chest and split down the back.
    -- Sample in the collar-to-hem direction, then turn under to expose the lining.
    local function coat()
        for _,side in ipairs({1,-1}) do
            local b=Art.batch()
            local prev
            for _,row in ipairs({
                {0,coal},{.16,black},{.38,velvet},{.61,coal},{.84,black},{.893,velvet},
                {.907,gold},{.929,light},{.94,black},{.965,wine},{.994,red},
                {1,silk},{.98,red,true},{.83,wine,true},{.53,red,true},{.21,wine,true},{0,black,true}
            }) do
                local f,inside=row[1],row[3]
                local strip={}
                for j=0,36 do
                    local u=j/36
                    local curve=sin(pi*u)
                    local fold=sin(5*pi*u+.82*f)*curve
                    local flare=f^2.6
                    local waist=1-.246*sin(pi*f)^2
                    local x=-.014+(.307+.087*f)*waist*cos(pi*u)-.828*flare*u^1.72
                    local z=.161*(1-u)+(.233*waist+.397*flare)*curve+(.031+.096*f)*u+.043*fold*flare
                    local y=1.465-(.542+.464*u)*f+.074*flare*fold+.112*flare*u^7
                    local n=V(.65*cos(pi*u),.22+.48*f,side*(.28+curve)).Unit
                    local p=V(x,y,z*side)
                    if inside then p-=n*.024 n=-n end
                    local c=row[2]
                    if f<.9 and not inside then
                        c=c:Lerp(air and rgb(153,180,229) or rgb(92,73,103),.36*math.max(0,fold))
                        if j==0 or j==36 then c=gold end
                    end
                    strip[j]=Art.point(b,p,c,n)
                    if j>0 and prev then
                        if side==1 then Art.quad(b,prev[j-1],prev[j],strip[j],strip[j-1])
                        else Art.quad(b,prev[j],prev[j-1],strip[j-1],strip[j]) end
                    end
                end
                prev=strip
            end
            local name=side==1 and "VelvetTails" or "VelvetLeft"
            pieces[name]=Art.bake(b,name)
            pieces[name]:SetAttribute("LapSide",side)
        end
    end
    local function monocle()
        local b=Art.batch()
        for ring=1,2 do
            local r=ring==1 and .366 or .344
            local prev
            for i=0,44 do
                local a=i*pi/22
                local row={}
                local radial=V(cos(a),sin(a),0)
                for j=0,8 do
                    local u=j*pi/4
                    local n=radial*cos(u)+V(0,0,sin(u))
                    local p=radial*r+n*(ring==1 and .027 or .012)
                    local c=ring==1 and gold:Lerp(light,.5+.5*cos(2*a+1.4)) or ivory
                    if ring==1 and sin(u)<.1 then c=air and rgb(69,88,123) or rgb(110,61,21) end
                    row[j]=Art.point(b,lens*p,c,lens:VectorToWorldSpace(n))
                    if prev and j>0 then Art.quad(b,prev[j-1],row[j-1],row[j],prev[j]) end
                end
                prev=row
            end
        end
        pieces.GiltLens=Art.bake(b,"GiltLens")
    end
    -- A continuous shoulder mantle. The two sides have different dyes but
    -- share their cloth vertices, including the narrow trim around the hem.
    local capeName=air and "PearlCape" or "CrimsonCape"
    local cloth={air=air,rows={},name=capeName}
    local function cape()
        local b=Art.batch()
        local across={-1,-.967,-.914,-.76,-.58,-.37,-.18,0,.18,.37,.58,.76,.914,.967,1}
        local previous
        for i=0,14 do
            local f=i<=11 and i/12 or i==12 and .963 or i==13 and .987 or 1
            local row={f=f}
            cloth.rows[i+1]=row
            local spread=.333+.486*sin(f*pi*.72)+.078*f
            local high=air and (.394*f+.196*sin(f*8.36-2.22)*f)
                or (-.153*f+.252*sin(f*6.41-1.99)*f)
            for j,g in ipairs(across) do
                local u=math.abs(g)
                local crease=cos(g*9.42-.95*f)
                local scallop=cos(g*pi*2.16+.31)
                local x=-.136-(air and 3.207 or 2.959)*f+(.177*scallop-.23*u)*f^4
                local y=1.548+high-.192*sin(f*pi*1.8)
                    -(.193+(air and .651 or .688)*sin(f*pi*.84))*u^1.63
                    +.081*crease*f+.194*scallop*f^5
                local z=spread*g+.094*sin(g*pi*3-.95*f)*f
                local p=V(x,y,z)
                local edge=math.max(f,u)
                local top=(air and ivory or black):Lerp(air and rgb(122,149,216) or rgb(86,74,100),
                    math.clamp(.086+u*.29+.213*crease+.124*sin(f*9-g*3),0,.76))
                local under=wine:Lerp(air and rgb(200,221,255) or silk,.402+.286*crease)
                if edge>=.986 then
                    top,under=air and rgb(98,130,199) or velvet,black
                elseif edge>.955 then
                    top=gold:Lerp(light,.58+.42*sin(f*6+g))
                    under=top
                end
                local n=V(.2*cos(5*f),.91,1.21*g+.412*sin(9.42*g-.95*f)).Unit
                local front=Art.point(b,p,top,n)
                local back=Art.point(b,p,under,-n)
                row[j]={p=p,g=g,u=u,front=front,back=back}
                if previous and j>1 then
                    Art.quad(b,previous[j-1].front,row[j-1].front,front,previous[j].front)
                    Art.quad(b,previous[j-1].back,previous[j].back,back,row[j-1].back)
                end
            end
            previous=row
        end
        local p=Art.bake(b,capeName)
        cloth.center,cloth.batch=p.Position,b
        p:SetAttribute("CapeSections",12)
        pieces[capeName]=p
    end
    -- Thin, pointed, tailored lapels follow the narrowing front of the vest.
    local function lapels()
        local b=Art.batch()
        for _,d in ipairs({1,-1}) do
            local n=V(.94,.17,d*.229).Unit
            local profile={{.26,1.47,.214},{.293,1.302,.435},{.386,1.219,.237},
                {.354,1.158,.366},{.406,.862,.019},{.405,1.133,.087}}
            local a={}
            for i,v in ipairs(profile) do
                local col=air and (i==3 and black or ivory) or (i%2==1 and coal or rgb(97,84,91))
                a[i]=Art.point(b,V(v[1],v[2],d*v[3]),col,n)
            end
            for _,triple in ipairs({{1,2,3},{1,3,6},{6,3,5},{3,4,5}}) do
                local x,y,z=table.unpack(triple)
                Art.tri(b,a[x],a[d>0 and y or z],a[d>0 and z or y])
            end
        end
        pieces.SilkLapel=Art.bake(b,"SilkLapel")
    end
    local function necktie()
        local b=Art.batch()
        local last
        for _,v in ipairs({{1.309,.07,.488},{1.211,.044,.492},{.953,.088,.453},{.814,.002,.422}}) do
            local row={}
            for i=-1,1 do
                local n=V(1,-.07,i*.36).Unit
                row[i]=Art.point(b,V(v[3]+(i==0 and .046 or 0),v[1],v[2]*i),i==0 and silk or red,n)
            end
            if last then
                for i=-1,0 do Art.quad(b,last[i],last[i+1],row[i+1],row[i]) end
            end
            last=row
        end
        pieces.SapphireTie=Art.bake(b,"SapphireTie")
    end
    local function chain(t)
        return V(.512-.158*sin(t*pi)-.091*t,2.767-1.554*t,1.224+.057*sin(pi*t)-.929*t^3.74)
    end
    local function dress(m)
        m:SetAttribute("AceRank",air and "A" or "K")
        m:SetAttribute("AceSuit",true)
        if air then dressGreen(m) end
        local function oval(name,p,s,c,alpha)
            local o=Art.part(m,name,s,p,c,"oval")
            if alpha then o.Transparency=alpha end
            return o
        end
        local lip={Bell=true,Mouth=true,BlossomBack=true,BlossomRim=true,BlossomShade=true,RimGlint=true}
        for _,p in ipairs(m:GetChildren()) do
            if p:IsA("BasePart") then
                if lip[p.Name] then
                    p.Size*=V(1.052,.912,.913)
                    p.CFrame=C(.044,.013,0)*p.CFrame
                elseif p.Name=="CrownLeaf" or p.Name=="Curl" or p.Name=="CurlTip" then
                    p.CFrame=C(-.071,.054,0)*p.CFrame
                elseif p.Name=="Pod" and not p:GetAttribute("CourtFinish") then
                    p.Size*=V(.996,.967,.956)
                end
            end
        end
        for _,p in pairs(pieces) do p:Clone().Parent=m end
        if not pieces.SilkTop then
            local function band(r,y,h,c)
                Art.part(m,"SilkTop",V(h,r*1.86,r*2),tilt*C(0,y,0)*A(0,0,pi/2),c,"tube")
            end
            band(.978,0,.078,black) band(.682,.485,.909,velvet) band(.691,.18,.201,red)
        end
        if not pieces.VelvetTails then
            for _,s in ipairs({1,-1}) do
                oval("VelvetTails",C(-.432,.941,.302*s)*A(.42*s,0,.414),V(1.54,.308,.63),velvet)
                oval("VelvetTails",C(-.432,.897,.302*s)*A(.42*s,0,.414),V(1.53,.283,.658),wine)
            end
        end
        if not pieces[capeName] then
            oval(capeName,C(-1.45,1.315,.153)*A(.07,0,air and -.156 or .112),V(2.77,.32,.97),air and ivory or black)
            oval(capeName,C(-1.56,1.215,.151)*A(.06,0,air and -.139 or .123),V(2.53,.244,.94),wine)
        end
        if not pieces.GiltLens then
            for i=0,19 do
                oval("GiltLens",lens*A(0,0,i*pi/10)*C(.375,0,0),V(.062,.177,.052),light)
            end
        end
        oval("CrystalGlass",lens,V(.711,.711,.034),rgb(198,237,255),.84)
        oval("CrystalLine",lens*C(-.113,.131,.04)*A(0,0,-.69),V(.034,.27,.027),ivory,.21)
        oval("LensClasp",lens*C(-.341,-.047,.026),V(.148,.156,.134),gold)
        oval("CuffGem",lens*C(-.341,-.047,.089),V(.069,.069,.054),light)
        local links=19
        for i=0,links do
            local t=i/links
            local pos=chain(t)
            if i>0 then
                local a=chain((i-1)/links)
                local thread=oval("GoldThread",CFrame.lookAt((a+pos)*.5,pos),V(.022,.022,(pos-a).Magnitude+.024),gold)
                thread:SetAttribute("AceLink",(i-.5)/links)
            end
            local q=oval("FobChain",C(pos),V(.051,.074,.053),i%2==1 and gold or light)
            q:SetAttribute("AceLink",t)
        end
        oval("Tailcoat",C(-.013,.941,0),V(.66,.908,.598),air and coal or black)
        oval("IvoryBib",C(.304,1.151,0),V(.17,.542,.392),air and rgb(28,51,105) or ivory)
        for _,s in ipairs({1,-1}) do
            oval("SatinCollar",C(.206,1.327,s*.234)*A(.58*s,0,-.25),V(.322,.274,.144),ivory)
            oval("GiltSeam",C(.327,.951,.182*s)*A(.43*s,0,.19),V(.047,.604,.051),gold)
            if not pieces.SilkLapel then oval("SilkLapel",C(.327,1.128,s*.213)*A(.597*s,0,.17),V(.099,.557,.141),coal) end
            if not air then
                oval("BowTie",C(.451,1.323,.136*s)*A(.19*s,0,-.1),V(.12,.18,.212),wine)
                oval("BowTie",C(.474,1.34,.142*s)*A(.28*s,0,-.12),V(.125,.15,.198),silk)
            end
        end
        if air then
            local knot=Art.part(m,"BlueKnot",V(.118,.144,.144),C(.49,1.349,0)*A(pi/4,0,0),red)
            knot.Reflectance=.07
            if not pieces.SapphireTie then
                oval("SapphireTie",C(.456,1.079,0),V(.092,.509,.161),silk)
            end
            for i=1,4 do
                local pin=oval("SilverClover",C(chain(1))*A(0,0,pi*i/2)*C(.067,0,.061),V(.143,.127,.055),light)
                pin:SetAttribute("AceLink",1)
            end
        else
            oval("BowTie",C(.535,1.323,0),V(.121,.148,.128),red)
        end
        for i=0,1 do
            local y=air and .648+.164*i or .792+.209*i
            oval("Stud",C(.348,y,0),V(.068,.082,.084),air and gold or light)
        end
    end
    return {dress=dress,cloth=cloth,bakes=air and {hat,coat,monocle,necktie,lapels,cape} or {hat,coat,monocle,lapels,cape}}
end
local outfits={[2]=pattern(false),[3]=pattern(true)}
function Wear.warm()
    if Wear.started then return end
    Wear.started=true
    task.defer(function()
        for i=2,3 do
            for _,build in ipairs(outfits[i].bakes) do
                local ok,err=pcall(build)
                if not ok then warn("Formal wear fallback",err) end
            end
            if i==3 then
                for _,court in ipairs({true,false}) do
                    local ok,err=pcall(bakeGreen,court)
                    if not ok then warn("White suit uses shared bright mesh",err) end
                end
            end
            outfits[i].ready=true
        end
        Wear.ready=true
    end)
end
function Wear.dress(m,skin)
    Wear.warm()
    local outfit=outfits[skin==3 and 3 or 2]
    if not outfit.ready then m:SetAttribute("AwaitSuit",true) end
    outfit.dress(m)
end
function Wear.readyFor(skin)
    return outfits[skin==3 and 3 or 2].ready==true
end
-- The baked shape is also the no-motion / low-memory version. Give an
-- active wearer a private vertex buffer, never shared with the other seat.
local assets=game:GetService("AssetService")
local activeCloths=0
local function makeCloth(state)
    local p,design=state.part,state.design
    if state.requested or not design.batch or not p:IsA("MeshPart") or activeCloths>=4 then return end
    state.requested=true
    activeCloths+=1
    task.defer(function()
        local mesh,proxy
        local function discard()
            if mesh then mesh:Destroy() mesh=nil end
            activeCloths-=1
        end
        if not p.Parent then discard() return end
        local ok,err=pcall(function()
            mesh=assert(assets:CreateEditableMesh(),"cloth budget")
            local verts,normals,colors,palette={},{},{},{}
            for _,row in ipairs(design.rows) do
                for _,node in ipairs(row) do
                    local id=mesh:AddVertex(node.p-design.center)
                    verts[node.front],verts[node.back]=id,id
                end
            end
            for i,v in ipairs(design.batch.points) do
                normals[i]=mesh:AddNormal()
                local c=v[4]
                if not palette[c] then
                    palette[c]=mesh:AddColor(rgb(math.floor(c/65536),math.floor(c/256)%256,c%256),1)
                end
                colors[i]=palette[c]
            end
            for _,f in ipairs(design.batch.faces) do
                local i,j,k=f[1],f[2],f[3]
                local id=mesh:AddTriangle(verts[i],verts[j],verts[k])
                mesh:SetFaceColors(id,{colors[i],colors[j],colors[k]})
                mesh:SetFaceNormals(id,{normals[i],normals[j],normals[k]})
            end
            proxy=assets:CreateMeshPartAsync(Content.fromObject(mesh))
            if not p.Parent then return end
            local size=p.Size
            p:ApplyMesh(proxy)
            p.Size=size
            state.mesh,state.ids=mesh,verts
            p:SetAttribute("ClothLive",true)
            p.Destroying:Once(function() state.mesh=nil discard() end)
        end)
        if proxy then proxy:Destroy() end
        if not state.mesh then
            discard()
            if not ok and p.Parent and not Wear.warned then
                Wear.warned=true
                warn("Ace using fixed mantle",err)
            end
        end
    end)
end
local function gust(t,at,span)
    if not at then return 0 end
    local x=(t-at)/span
    if x<=0 or x>=1 then return 0 end
    return sin(pi*x)^2
end
-- Drive the hem with a delayed, damped wave. The first cross-section is
-- pinned. A returns to rest faster and has more lift than the velvet suit.
local function drape(state,u,t,wind,bank)
    local off=Display.reduce or Display.sparse
    if not state.mesh then
        if not off then makeCloth(state) end
        return
    end
    if off and state.resting then return end
    if not off and state.last and t>=state.last and t-state.last<1/65 then return end
    local dt=math.clamp(t-(state.last or t-.016),.001,.06)
    state.last,state.resting=t,off
    local air=state.design.air
    local function damp(x,goal,rate) return x+(goal-x)*(1-math.exp(-rate*dt)) end
    local turn=math.clamp((u.turnLoad or 0)*.82+bank*.81,-1,1)
    state.flow=damp(state.flow or 0,wind,10)
    state.turn=damp(state.turn or 0,turn,12)
    state.lift=damp(state.lift or 0,(u.drones or u.showPose and u.life and u.life>0) and 1 or 0,7)
    local velocity=state.flow
    local phase=t*(air and 5.06 or 3.76)+(u.phase or .45)
    local soft=air and 1.14 or .88
    local mesh,center=state.mesh,state.design.center
    for _,row in ipairs(state.design.rows) do
        local f=row.f
        if f>0 then
            local delay=f*(air and .129 or .181)
            local at=t-delay
            local blast=gust(at,u.firstDeal,.137)*.79+gust(at,u.secondDeal,.162)
            local rebound=gust(at,u.blowAt,.151)-.71*gust(at,u.blowAt and u.blowAt+.132,.205)
            local flutter=sin(phase-6.9*f)+.37*sin(phase*1.76-10.33*f)
            local force=soft*f^1.34
            local lift=force*(flutter*(.152+velocity*.125)+velocity*.266+.35*blast+.31*state.lift-.238*rebound)
            local drift=force*(.16*sin(phase*.81-5*f)-.83*state.turn)
            local lag=force*(.325*rebound-.163*blast-.173*velocity+.086*math.abs(state.turn))
            local roll=force*(.19*cos(phase*1.13-7.3*f)-.22*state.turn)
            local width=1+f*(.24*state.lift-.117*velocity+.11*blast)
            for _,node in ipairs(row) do
                local g=node.g
                local ripple=sin(phase*1.23-7.8*f+g*2.1)*.109*f^2
                local pt=node.p
                if not off then
                    pt=V(pt.X+lag+.057*f*f*sin(phase+g*4),
                        math.max(.215,pt.Y+lift+g*roll+ripple),pt.Z*width+drift+.6*ripple)
                end
                mesh:SetPosition(state.ids[node.front],pt-center)
            end
        end
    end
end
function Wear.preview(model,skin)
    local cloth=outfits[skin].cloth
    local p=model:FindFirstChild(cloth.name)
    if not p then return end
    local state={part=p,design=cloth}
    local pose={}
    return function(t)
        if p.Parent then drape(state,pose,t,0,0) end
    end
end
local lensParts={GiltLens=true,CrystalLine=true,CrystalGlass=true,LensClasp=true,CuffGem=true}
function Wear.bind(unit)
    local links={}
    local cloth=outfits[unit.skin].cloth
    unit.mantle=nil
    for _,piece in ipairs(unit.parts) do
        local p=piece.part
        local name=p.Name
        if name=="SilkTop" or name=="VelvetTails" or name=="VelvetLeft" or name=="FobChain" or name=="GoldThread" or name=="SilverClover" or name==cloth.name or lensParts[name] then
            if name==cloth.name then unit.mantle={part=p,design=cloth} end
            piece.link=p:GetAttribute("AceLink")
            piece.side=p:GetAttribute("LapSide") or (piece.bind.Z>=0 and 1 or -1)
            links[#links+1]=piece
        end
    end
    unit.aceWear=links
end
function Wear.pose(u,head,t,kick,speed,prep)
    local low=Display.reduce
    local wind=low and 0 or math.clamp(speed or 0,0,1)
    local bank=low and 0 or math.clamp(u.bank or 0,-1,1)
    local sway=low and 0 or .021*sin(4*t)+.047*wind*sin(7*t)+kick*.123+bank*.057
    if u.mantle then drape(u.mantle,u,t,wind,bank) end
    local blink=low and 0 or math.max(0,1-((t*1.8)%6-.34)^2*10)
    local eye=u.face and u.face.socket and u.face.socket[1]
    local offset=V(0,0,0)
    if eye then
        local ref=eye*V(0,0,.226)
        offset=ref-lens.Position*scale
    end
    for _,v in ipairs(u.aceWear) do
        local p=v.part
        if v.link then
            local f=sin(pi*v.link)
            p.CFrame=head*C(offset*(1-v.link)+V(-sway*f,0,sway*.53*f))*v.bind
        elseif lensParts[p.Name] then
            local shine=p.Name=="CrystalLine"
            if shine then p.Transparency=low and .44 or .65-.62*math.max(blink,kick,prep*.72) end
            p.CFrame=head*C(offset+V(0,shine and .083*blink or 0,0))*v.bind
        elseif p.Name=="PearlCape" or p.Name=="CrimsonCape" then
            local live=u.mantle and u.mantle.mesh and not Display.sparse
            local curl=(low or live) and 0 or .041*sin(4.11*t)+.074*wind+.089*kick
            local pivot=C(-.136*scale,1.548*scale,0)
            p.CFrame=head*pivot*A(.48*sway,.33*sway,-curl)*pivot:Inverse()*v.bind
        elseif p.Name=="SilkTop" then
            local tilt=low and 0 or .064*kick-.037*prep-.025*u.headTilt
            p.CFrame=head*C(-.24,3.31,0)*A(.2*sway,0,tilt)*C(.24,-3.31,0)*v.bind
        else
            local wave=low and 0 or sin(t*5.1+v.side)*(.018+wind*.047)
            local lift=low and 0 or .11*wind+.073*kick+.15*(u.springBack or 0)
            p.CFrame=head*C(0,1.43,0)*A(wave+.42*sway,.37*sway+v.side*wind*.058,-lift+wave)*C(0,-1.43,0)*v.bind
        end
    end
end
return Wear
