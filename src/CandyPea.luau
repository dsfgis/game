-- Candy Party. The three flavours share geometry, the firing rig and the battle rules.
local S=game:GetService("ReplicatedStorage")
local Models=require(S:WaitForChild("PlantModels"))
local Shape=require(S:WaitForChild("PlantShape"))
local Combat=require(S:WaitForChild("Combat"))
local Book=require(S:WaitForChild("PlantBook"))
local Display=require(S:WaitForChild("DisplaySettings"))
local Flight=require(S:WaitForChild("CitronFlight"))
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local pi,cos,sin,min,max=math.pi,math.cos,math.sin,math.min,math.max
local white,cream,cocoa,crust=rgb(255,252,244),rgb(255,236,199),rgb(108,49,43),rgb(225,139,57)
local cherry,blueberry,mint=rgb(238,40,69),rgb(58,65,170),rgb(72,179,68)
local syrup={rgb(246,36,88),rgb(15,197,105),rgb(35,128,233)}
local mist={rgb(255,128,178),rgb(145,255,157),rgb(116,207,255)}
local glow={rgb(255,222,231),rgb(235,255,188),rgb(220,249,255)}
local Sweets=require(S:WaitForChild("SweetModels"))
local Paint=require(S:WaitForChild("SweetPaint"))
local FX=require(S:WaitForChild("SweetFX"))
local Candy={}
local function part(parent,name,size,color,cylinder)
    local p=Instance.new("Part")
    p.Name,p.Size,p.Color=name,size,color
    p.Anchored,p.CastShadow,p.CanCollide,p.CanQuery,p.CanTouch=true,false,false,false,false
    p.Material=Enum.Material.SmoothPlastic
    if cylinder then p.Shape=Enum.PartType.Cylinder
    else
        local mesh=Instance.new("SpecialMesh")
        mesh.MeshType=Enum.MeshType.Sphere
        mesh.Parent=p
    end
    p.Parent=parent
    return p
end
local function group(parent,name)
    local f=Instance.new("Folder")
    f.Name,f.Parent=name,parent
    return f
end

-- Preserve the original mouth cavity, folded blades and articulated stalk.
-- Keep each flavour in the static mesh cache for both world and UI.
local original=S:WaitForChild("DuelPlants"):WaitForChild("Pea")
local base,wornLeaves={},{}
-- One immutable, palette-matched damaged blade per flavour, shared between all
-- four leaf sockets and all actors. Never build or recolour meshes on impact.
local function bakeWear(form)
    local b=Shape.build("Pea",1,true).Rosette
    b.court,b.freeze,b.tint,b.source=true,true,nil,"SugarCut"..form
    Paint.map(b,"Rosette",form)
    local _,p=Models.surface(b,"TornSugarLeaf")
    p:SetAttribute("SugarPaint","Rosette"..form)
    p:SetAttribute("SugarWear",true)
    p.Material=Enum.Material.SmoothPlastic
    wornLeaves[form]=p
end
local function bake(form)
    local m=original:Clone()
    for _,p in ipairs(m:GetChildren()) do
        if Shape.replaces(p.Name) then p:Destroy() end
    end
    local batches=Shape.build("Pea",0,true)
    for _,name in ipairs({"Pod","Bell","Stalk","Rosette","LeafLeft","LeafRear","LeafFar"}) do
        local b=batches[name]
        b.court,b.freeze,b.tint=true,true,nil
        b.source="Sugar"..form..(b.source or name)
        Paint.map(b,name,form)
        local _,p=Models.surface(b,name,m)
        p:SetAttribute("CourtFinish","Court"..name)
        p:SetAttribute("SugarPaint",(name:sub(1,4)=="Leaf" and "Rosette" or name)..form)
        p.Material=Enum.Material.SmoothPlastic
    end
    base[form]=m
end
local library={}
local function sculpts()
    for _,key in ipairs({"Whip","Crust","Strawberry","Blueberry","Glaze","Mint","Cake"}) do
        local b=Sweets.batch(key)
        local ok,_,p=pcall(Models.surface,b,key)
        if not ok then break end
        p.Material=Enum.Material.SmoothPlastic
        p:SetAttribute("Sculpt",key)
        library[key]=p
    end
end
-- Local Blender geometry is instanced across flavours, seedlings and replays.
local function piece(parent,name,key,size,color)
    if library[key] then
        local p=library[key]:Clone()
        p.Name,p.Size,p.Color=name,size,color or (key=="Whip" and rgb(241,217,199) or Color3.new(1,1,1))
        p.Parent=parent
        return p
    end
    local tint=color or ({Whip=cream,Crust=crust,Strawberry=cherry,Blueberry=blueberry,Mint=mint,Cake=crust})[key] or white
    return part(parent,name,size,tint)
end
local function fruit(pin,kit,cf,d,choice)
    local flavor=choice or kit.form
    if flavor==1 then
        pin("Strawberry",cf,V(.86,1.13,.857)*d)
        for j=0,3 do
            pin("Mint",cf*C(0,.446*d,0)*A(0,j*pi/2,0)*A(.99,0,0)*C(0,d*.136,0),V(.208,.393,.12)*d)
        end
    elseif flavor==3 then
        pin("Blueberry",cf,V(1,.938,1)*d)
    else
        pin("Glaze",cf,V(.974,1.056,.945)*d,rgb(143,243,87))
    end
    pin("Glaze",cf*C(-d*.151,d*.224,d*.383),V(.171,.093,.118)*d,white)
end
local stem={Stalk=true,StemMid=true,StemTip=true}
local omit={CrownLeaf=true,Curl=true,CurlTip=true,CrownTip=true,LeafRib=true}
function Candy.model(form,mini,emergency)
    local kit=Candy.kit(form,false)
    local m=(not emergency and not Models.compat() and base[kit.form] or original):Clone()
    m.Name="PeaCandy"
    local col=kit.lime:Lerp(white,.14)
    for _,p in ipairs(m:GetChildren()) do
        local n=p.Name
        if omit[n] then p:Destroy()
        elseif p:IsA("BasePart") then
            if n=="Freckle" then p.Color=kit.edge
            elseif n=="Eye" then p.Color=kit.ink
            elseif n=="Calyx" then p.Color=kit.lime
            elseif n=="Mouth" then p.Color=kit.edge:Lerp(cocoa,.72)
            elseif Shape.replaces(n) and not p:GetAttribute("SugarPaint") then
                p.Color=stem[n] and kit.light or col
            end
        end
    end
    local rim=C(-.80,2.998,0)*A(0,0,.888)
    local function pin(key,cf,size,color)
        local p=piece(m,"Pastry",key,size,color)
        p.CFrame=rim*cf
        p:SetAttribute("Wobble",key=="Crust" and 0 or key=="Whip" and .52 or key=="Mint" and 1.16 or 1)
    end
    pin("Crust",C(0,.022,0),V(2.16,.285,2.119))
    pin("Glaze",C(0,.17,0),V(2.043,.176,2.04),kit.edge)
    local n=mini and 6 or Models.light and 9 or 12
    for j=1,n do
        local a=j*2*pi/n
        -- Roll the ruffles over the biscuit edge, visible from the firing side.
        local s=(mini and .741 or .602)+.063*sin(4.87*j)
        local cf=A(0,a,0)*C(.998,.019+.044*cos(j*2.65),0)*A(.18*sin(j),0,-.765)*A(0,j*.63,0)
        pin("Whip",cf,V(s*1.15,s*1.31,s*1.152))
        if not mini and j%3==1 and not Models.light then
            pin("Glaze",A(0,a,0)*C(1.264,.091,.214),V(.108,.113,.111),kit.lime)
        end
    end
    -- Offset the fruit cluster towards the back so the silhouette reads from the court camera.
    fruit(pin,kit,C(.021,.582,.501)*A(.26,.3,-.531),.819)
    if not mini then
        fruit(pin,kit,C(.481,.525,-.283)*A(.172,.57,-.36),.554,kit.form==3 and 3 or 2)
        fruit(pin,kit,C(-.562,.472,.246)*A(.14,1.23,.56),.565,kit.form==1 and 1 or 3)
    end
    for _,side in ipairs({1,-1}) do
        pin("Mint",C(.332,.788,side*.284)*A(.55*side,.245,-.87),V(.385,.855,.178))
        if not mini then pin("Mint",C(-.448,.743,side*.203)*A(.63*side,-.345,.738),V(.32,.725,.166)) end
    end
    -- Match the four real blade lengths, curls and tilts. They share the
    -- rosette pivot. Neither the cream nor its beads count as leaves.
    if not mini then
        for i,seat in ipairs({{.63,1.442,.315},{-.814,1.352,.284},{2.303,1.261,.352},{-2.466,1.21,.387}}) do
            local at=A(0,-seat[1],0)*C(seat[2],seat[3],0)
            local k=i<=2 and 1 or .88
            local toe=piece(m,"CreamToe","Whip",V(.579,.407,.729)*k)
            toe.CFrame=at*A(.08,i*1.21,-.39)
            local color=(i==1 or i==4) and kit.lime or kit.edge:Lerp(kit.lime,.52)
            local dot=piece(m,"SugarBead","Glaze",V(.152,.146,.15)*k,color)
            dot.CFrame=at*C(-.018*k,.148*k,.159*k)
            if not Models.light and i<=2 then
                local pearl=piece(m,"SugarBead","Glaze",V(.085,.083,.084),kit.light)
                pearl.CFrame=at*C(-.14,.079,-.161)
            end
        end
    end
    return m
end

-- Mounted in the moving head frame by the same spring as the field helmet.
-- The whipped cream unwinds in three short, staggered arcs while the cake
-- drops onto the head. Keep the centre clear throughout the transformation.
local function ribbons(kit,rig)
    if Display.reduce or Display.peak<=0 then return end
    local root=group(rig.root,"SugarRibbons")
    local count=Display.sparse and 5 or 9
    local arcs={}
    for j=1,3 do
        local color=({kit.lime,white,kit.light})[j]
        arcs[j]={}
        for i=1,count do
            local p=part(root,"Ribbon",V(.1,.1,.1),color)
            p.Transparency=1
            arcs[j][i]=p
        end
    end
    rig.swirl=function(cf,age)
        if age>.48 or Display.reduce or Display.peak<=0 then
            root:Destroy()
            rig.swirl=nil
            return
        end
        for j,row in ipairs(arcs) do
            local t=math.clamp((age-.033*(j-1))/.41,0,1)
            local fade=sin(t*pi)^.6*min(1,Display.trail)
            local prev
            for i=0,count do
                local u=i/count
                local a=2*pi*(j/3+1.14*t-.373*u)
                local h=.27+3.64*t-.77*u
                local r=1.23+.52*sin(t*pi)+.22*u
                local pos=cf:PointToWorldSpace(V(r*cos(a),max(.13,h),r*sin(a)))
                if prev then
                    local p=row[i]
                    local w=(.22-.174*u)*(.6+.4*fade)
                    p.Size=V(w,w*1.36,(pos-prev).Magnitude*1.56)
                    p.CFrame=CFrame.lookAt((pos+prev)*.5,pos)
                    p.Transparency=1-(.9-.48*u)*fade
                end
                prev=pos
            end
        end
    end
end
local function cake(kit,parent,live)
    local rig={root=group(parent,"CakeCrown"),hidden={}}
    local origin=C(-.487,3.694,0)*A(0,0,-.034)
    local function add(key,cf,size,color)
        local p=piece(rig.root,"Cake"..key,key,size,color)
        table.insert(rig,{part=p,cf=origin*cf})
    end
    local function filling(cf,d,h)
        local p=part(rig.root,"FruitJelly",V(h,d,d*.975),kit.edge,true)
        table.insert(rig,{part=p,cf=origin*cf*A(0,0,pi/2)})
    end
    add("Cake",C(),V(2.767,1.109,2.625))
    filling(C(0,-.095,0),2.78,.098)
    -- A second slice descends behind the cheek and leaves the firing lip free.
    add("Cake",C(-.984,-.427,0)*A(0,0,.297),V(1.205,1.41,1.97))
    for j=1,13 do
        local a=2*pi*j/13
        local cf=A(0,a,0)*C(1.033,.523-.079*cos(a),0)
        local d=.52+.064*cos(4*j)
        add("Whip",cf*A(.09,j*.65,-.13),V(d*1.16,d,d*1.1))
        if j%4==1 then fruit(add,kit,cf*C(-.118,.204,0),.32,j==5 and 1 or 3) end
    end
    add("Whip",C(-.057,.818,0),V(1.196,.966,1.188))
    fruit(add,kit,C(-.084,1.226,.037)*A(.19,0,.19),.596)
    for _,side in ipairs({1,-1}) do
        add("Mint",C(-.27,1.012,.275*side)*A(.567*side,0,.684),V(.339,.758,.168))
        add("Glaze",C(.141,-.856,side*.935)*A(-side*.36,0,.303),V(.186,1.214,.111),cocoa)
        add("Whip",C(-1.248,.351,side*.546)*A(.295*side,0,.163),V(.628,.628,.643))
    end
    if live then ribbons(kit,rig) end
    return rig
end
-- Bake shared visual assets once. A denied static mesh falls back to local parts.
for form=1,3 do
    local ok,why=pcall(bake,form)
    if not ok then warn("Candy Party using local plant",why) break end
end
sculpts()
Paint.bake()
for form=1,3 do
    if base[form] then
        local ok,why=pcall(bakeWear,form)
        if not ok then warn("Candy Party keeps its intact leaves",form,why) end
    end
end
local function attach(kit,shot,big,sphere)
    local d=shot.diameter
    shot.fifth=kit
    shot.body.Name=big and "PinwheelCandy" or kit.powered and "SwirlCandy" or "SugarPearl"
    shot.body.Color=(big or kit.powered) and syrup[kit.form] or kit.lime
    shot.body.Material=Enum.Material.SmoothPlastic
    shot.ink.Color=kit.edge
    shot.ink.Size=V(1.058,1.058,.076)*d
    shot.ink.Transparency=.12
    if big then shot.heart=shot.body end
    if big or kit.powered then
        shot.pattern=Paint.ball(big,kit.form)
        if shot.pattern then
            shot.pattern.Parent=shot.part
            shot.body.Transparency=1
            shot.crescent=sphere(shot.part,"GlazeCrescent",V(.1,.1,.1),white)
            shot.crescent.Transparency=.34
            shot.coat=sphere(shot.part,"HardCandyGlaze",V(.1,.1,.1),kit.glow)
            shot.coat.Material=Enum.Material.SmoothPlastic
            shot.coat.Reflectance=.064
            shot.coat.Transparency=big and .95 or .932
            shot.dew=sphere(shot.part,"SugarDew",V(.1,.1,.1),white)
            shot.dew.Transparency=.126
        else
            shot.stripes={}
            local n=big and 15 or 14
            for i=0,n-1 do
                local f=big and (i%3+.45)/3 or (i+.5)/n
                local a=big and 2*pi*math.floor(i/3)/5+1.12*f or f*7.9
                local r=.464*f
                local pt=V(cos(a)*r,sin(a)*r,math.sqrt(.251-r*r))
                local p=sphere(shot.part,"SugarStripe",V(.265,.087+.076*f,.079),white)
                shot.stripes[i+1]={p=p,size=p.Size,bind=C(pt)*A(0,0,a+(big and .6 or 1.32))}
            end
        end
        shot.halo=sphere(shot.part,"Sherbet",V(1.1,1.1,.126)*d,kit.glow)
        shot.halo.Material=Enum.Material.Neon
        shot.halo.Transparency=.84
    end
    shot.glint=shot.glint or sphere(shot.part,"Glaze",V(.1,.1,.1),white)
    shot.spark=shot.spark or sphere(shot.part,"Drop",V(.1,.1,.1),white)
    shot.glint.Color,shot.spark.Color=white,white
    shot.glint.Transparency,shot.spark.Transparency=.14,.104
end
local function spin(shot,cf,d,t,x,y)
    local big=shot.heart~=nil
    local full=big or shot.pattern or shot.stripes
    local view=cf
    -- Stretch on the travel axis only for a very brief launch/ricochet.
    -- Let the painted centre roll off axis while keeping the coating in
    -- the camera's light. A turn at the wall cannot rotate the light.
    if x and full then
        local k=(x+y*2)/3
        d=d*k
        if workspace.CurrentCamera then view=C(cf.Position)*workspace.CurrentCamera.CFrame.Rotation end
    end
    if not x or full then
        shot.body.Size=V(d,d,d)
        shot.ink.CFrame=view*C(0,0,-.074*d)
        shot.ink.Size=V(1.023,1.023,.060)*d
    end
    local angle=Display.reduce and .3 or -(big and 3.83 or 7.74)*t
    local pitch,yaw=0,0
    if not Display.reduce and full then
        local impulse=t>0 and 1-math.exp(-t*24) or 0
        angle-=impulse*(big and .22 or .41)
        local roll=t*(big and 5.2 or 10.67)
        local excursion=big and .086 or .407
        pitch=sin(roll)*excursion
        yaw=cos(roll*.92)*excursion
        if shot.sparkAt then
            local bank=math.clamp((t-shot.sparkAt)/.118,0,1)
            pitch+=.17*sin(bank*pi)
            angle+=.49*sin(bank*pi)
        end
    end
    local rot=view*A(pitch,yaw,angle)
    if shot.pattern then
        shot.pattern.Size=V(d,d,d)
        shot.pattern.CFrame=rot
        local q=shot.crescent
        q.CFrame=view*C(.082*d,-.383*d,.307*d)*A(.829,.178,.212)
        q.Size=V(.346,.035,.051)*d
        shot.coat.Size=V(1.018,1.018,1.018)*d
        shot.coat.CFrame=view
        shot.dew.CFrame=view*C(-.112*d,.403*d,.288*d)
        shot.dew.Size=V(.043,.039,.042)*d
    elseif shot.stripes then
        for _,stripe in ipairs(shot.stripes) do
            stripe.p.CFrame=rot*C(stripe.bind.Position*d)*stripe.bind.Rotation
            stripe.p.Size=stripe.size*d
        end
    end
    if shot.halo then
        shot.halo.CFrame=view*C(0,0,-.128*d)
        local edge=shot.flare and 1.071 or 1.128
        shot.halo.Size=V(edge,edge,.116)*d
        shot.halo.Transparency=1-min(1,Display.peak)*(shot.flare and .22 or .33)
    end
    if full then
        shot.glint.Size,shot.spark.Size=V(.284,.081,.063)*d,V(.079,.082,.064)*d
        shot.glint.CFrame=view*C(-.226*d,.318*d,.312*d)*A(-.664,-.627,.47)
        shot.spark.CFrame=view*C(-.354*d,.164*d,.318*d)
    else
        shot.glint.Size,shot.spark.Size=V(.215,.092,.061)*d,V(.068,.069,.063)*d
        shot.glint.CFrame=cf*C(-.185*d,.311*d,.356*d)*A(-.58,-.45,.54)
        shot.spark.CFrame=cf*C(-.302*d,.175*d,.383*d)
    end
end
local function impact(kit,root,big,sphere,e)
    if Display.peak<=0 then return end
    local f={star={},bits={},big=big}
    if (kit.powered or big) and not Display.sparse and not Display.reduce then
        local base=sphere(root,"Fizz",V(.1,.1,.1),kit.glow)
        base.Transparency=1
        f.anchor=base
        f.cloud=Flight.sprite(base,"Mist","CandyCloud",big and 6 or 3.5,kit.mist)
        f.disk=Flight.sprite(base,big and "MintPrint" or "SwirlPrint","CrushedCandy",big and 3 or 1.65,kit.glow)
        f.normal=V(e and e.nx or 1,0,e and e.ny or 0)
    end
    for i=1,4 do
        local ray=sphere(root,"SugarSpark",V(.1,.1,.1),i<=2 and white or kit.light)
        ray.Material=Enum.Material.Neon
        f.star[i]=ray
    end
    for i=1,Display.sparse and 5 or big and 16 or 9 do
        local c=i%3==0 and white or i%3==1 and kit.lime or syrup[kit.form]
        f.bits[i]=sphere(root,"SugarChip",V(.1,.1,.1),c)
    end
    return f
end
local function flash(f,center,age,peak)
    if f.done then return end
    local t=math.clamp(age/(f.big and .371 or .246),0,1)
    f.done=t>=1
    local k=f.big and 1.64 or 1
    local cam=workspace.CurrentCamera
    local plane=C(center)*(cam and cam.CFrame.Rotation or C())
    local power=min(1,peak)
    if f.anchor then
        local n=plane:VectorToObjectSpace(f.normal)
        local a=math.atan2(n.Y,n.X)
        f.anchor.CFrame=plane*C(0,0,.63*k)
        local pulse=math.clamp(age/.058,0,1)
        local mist=(1.77+3.68*t*(2-t))*k
        Flight.glow(f.cloud,mist,mist,0,(1-t)^2*power*.96)
        Flight.glow(f.disk,(1.7-.94*pulse)*k,(1.41+.742*pulse)*k,a,power*(1-pulse))
    end
    for i,p in ipairs(f.star) do
        local a=(i%2)*pi*.5+(i>2 and pi*.25 or 0)
        local w=(i<=2 and 2.36 or 1.54)*k
        local d=.03+w*(.54+sin(min(1,t*1.85)*pi)*.84)
        p.CFrame=plane*A(0,0,a+.22)
        p.Size=V(d,d*.081,.073)
        p.Transparency=1-max(0,1-t*1.93)*power
    end
    for i,p in ipairs(f.bits) do
        local a=2*pi*i/#f.bits+.172*sin(i*11)
        local r=k*(.172+(.94+.54*(i%4))*t*(2-t))*(Display.reduce and .53 or 1)
        p.CFrame=plane*C(cos(a)*r,sin(a)*r+.55*k*t-1.04*k*t*t,.04*i)*A(0,0,a+t*3)
        p.Size=V(.326,.167,.143)*((1-.71*t)*k)
        p.Transparency=1-max(0,min(1,1.85-1.85*t))*power
    end
end
local variants={}
function Candy.kit(form,powered)
    form=Book.forms[form] and form or 1
    local i=form+(powered and 3 or 0)
    if not variants[i] then
        local c=Book.forms[form]
        local lime=Color3.fromHex(c.color)
        local kit={candy=true,form=form,powered=powered==true,flight=Flight,scale=powered and 1.32 or 1,bigScale=1.347,
            edge=Color3.fromHex(c.edge),lime=lime,light=lime:Lerp(white,.51),white=white,spin=spin,flash=flash}
        kit.fx=FX
        kit.glow,kit.mist=glow[form],mist[form]
        kit.finishDiameter=2*Combat.peaRadius(Combat.peaSquad.count)*Combat.studsPerUnit*kit.bigScale
        kit.sizeRatio=kit.finishDiameter/(2*Combat.peaRadius()*Combat.studsPerUnit*kit.scale)
        kit.ink=rgb(32,14,29):Lerp(kit.edge,.106)
        kit.brow=kit.edge:Lerp(kit.ink,.56)
        kit.wornLeaf=wornLeaves[form]
        kit.palette={kit.edge,kit.lime,kit.white,kit.light}
        kit.attach=function(shot,big,sphere) attach(kit,shot,big,sphere) end
        kit.sugar={kit.lime,kit.light,white,kit.edge}
        kit.fragment=function() return Paint.fragment(form) end
        kit.helmet=function(parent) return cake(kit,parent,true) end
        kit.charge=function(parent) return Candy.display(parent,kit,true) end
        kit.impact=function(root,big,sphere,e) return impact(kit,root,big,sphere,e) end
        variants[i]=kit
    end
    return variants[i]
end
function Candy.display(parent,kit,big)
    local root=group(parent,"CandySample")
    local shot={part=root,diameter=1,body=part(root,"Candy",V(1,1,1),kit.lime),
        ink=part(root,"CandyEdge",V(1,1,.1),kit.edge)}
    attach(kit,shot,big,part)
    return function(cf,d,t,focus)
        if focus and shot.pattern then
            local f=math.clamp((focus-.17)/.48,0,1)
            local u=f*f*(3-2*f)
            shot.pattern.Transparency=1-u
            shot.body.Color=kit.glow:Lerp(kit.lime,u)
            shot.body.Transparency=u
            shot.coat.Transparency=1-.08*math.clamp((focus-.57)*3,0,1)
            shot.ink.Transparency=1-u*.88
        end
        shot.body.CFrame=cf
        shot.ink.CFrame=cf*C(0,0,-.1*d)
        spin(shot,cf,d,t)
    end,root
end
function Candy.preview(window,model,form,powered,salvo,switch)
    local kit=Candy.kit(form,powered)
    if salvo then
        for _,p in ipairs(model:GetChildren()) do if p.Name=="Pastry" then p.Transparency=1 end end
        for _,piece in ipairs(cake(kit,window)) do piece.part.CFrame=piece.cf end
    end
    local draw=Candy.display(window,kit,salvo==true)
    local d=.615*kit.scale*(salvo and kit.sizeRatio or 1)
    local camera=window.CurrentCamera
    local target=V(salvo and .615 or .49,salvo and 2.343 or 2.074,0)
    camera.CFrame=CFrame.lookAt(target+camera.CFrame.ZVector*8.5,target)
    local function fit()
        local ratio=window.AbsoluteSize.Y/max(1,window.AbsoluteSize.X)
        camera.FieldOfView=math.deg(2*math.atan(max(salvo and 3.02 or 2.712,(salvo and 3.94 or 3.33)*ratio)/8.5))
    end
    fit()
    window:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    local refresh=FX.preview(window,model,kit,salvo,switch)
    local function tick(t)
        refresh(t)
        local x=(salvo and 3.618 or 3.016)+(Display.reduce and 0 or .174*sin(3*t))
        draw(C(x,2.445,0)*camera.CFrame.Rotation,d,t*.56)
    end
    tick(0)
    return tick
end
return Candy
