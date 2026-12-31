-- Fifth-rank Pea visuals. All geometry is local to an actor, viewport, shot or impact.
-- Visual size never feeds back into the combat sweep or ricochet logic.
local storage=game:GetService("ReplicatedStorage")
local Display=require(storage:WaitForChild("DisplaySettings"))
local Models=require(storage:WaitForChild("PlantModels"))
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local pi,sin,cos,min,max=math.pi,math.sin,math.cos,math.min,math.max
local Five={
    scale=1.20,
    flight=require(storage:WaitForChild("CitronFlight")),
    edge=rgb(157,201,41),lime=rgb(210,229,54),light=rgb(241,237,109),white=rgb(252,248,200),
}
local edge,lime,light,white=Five.edge,Five.lime,Five.light,Five.white
local function part(parent,name,size,color,shape)
    local p=Instance.new(shape=="wedge" and "WedgePart" or "Part")
    p.Name,p.Size,p.Color=name,size,color
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Material=Enum.Material.SmoothPlastic
    if not shape then
        local mesh=Instance.new("SpecialMesh")
        mesh.MeshType=Enum.MeshType.Sphere
        mesh.Parent=p
    end
    p.Parent=parent
    return p
end
local function glow(p)
    p.Material=Enum.Material.Neon
    return p
end
local function folder(parent,name)
    local f=Instance.new("Folder")
    f.Name,f.Parent=name,parent
    return f
end
local function fixed(kit,p,offset)
    kit[#kit+1]={part=p,cf=offset}
end
local function place(kit,frame)
    for _,piece in ipairs(kit) do piece.part.CFrame=frame*piece.cf end
end

-- Clip the real hat and crest only while the squad is firing. A surface upgrade
-- can rebind the moving head in the middle of a volley.
local cover={Pastry=true,CrownLeaf=true,Curl=true,CurlTip=true,CrownTip=true,LeafRib=true,
    Cap=true,CapDome=true,CapBadge=true,CapButton=true,CapBand=true,CapTop=true,HatBill=true,HatLining=true}
local function conceal(helmet,model,preview)
    for _,p in ipairs(model:GetDescendants()) do
        if cover[p.Name] and p:IsA("BasePart") then
            if preview then
                p.Transparency=1
            else
                helmet.hidden[p]=p.LocalTransparencyModifier
                p.LocalTransparencyModifier=1
            end
        end
    end
end
local function insignia(kit,at)
    -- Five points made of mirrored triangles. Local +Y is up, local +Z faces out.
    local radius=.32
    local half=radius*.382*sin(pi/5)
    local base=radius*.382*cos(pi/5)
    for j=0,4 do
        local tip=at*A(0,0,2*pi*j/5)
        for _,sign in ipairs({-1,1}) do
            local cf=tip*C(sign*half*.5,(base+radius)*.5,0)*CFrame.fromMatrix(
                V(),V(0,0,sign),V(0,1,0),V(-sign,0,0))
            fixed(kit,part(kit.root,"WhiteStar",V(.036,radius-base,half+.006),rgb(255,255,238),"wedge"),cf)
        end
    end
    fixed(kit,part(kit.root,"StarCenter",V(.249,.249,.045),rgb(255,255,238)),at)
end
local function helmet(parent)
    local kit={root=folder(parent,"FieldHelmet"),hidden={}}
    local function pin(name,cf,col,x,y,z,shape)
        fixed(kit,part(kit.root,name,V(x,y,z),col,shape),cf)
    end
    -- The broad dark lower edge sits above the eyes. The dome has a forward cant.
    local shell=C(-.22,2.94,0)*A(0,0,.135)
    pin("RolledEdge",shell*C(0,-.049,0),rgb(48,54,27),2.97,.211,2.74)
    pin("OliveRim",shell*C(0,.023,0),rgb(104,111,50),2.94,.182,2.70)
    pin("HelmetBand",shell*C(-.035,.135,0),rgb(70,76,32),2.72,.493,2.49)
    pin("SteelDome",shell*C(-.04,.36,0),rgb(96,105,46),2.68,1.676,2.425)
    pin("DomeTop",shell*C(-.13,.667,0),rgb(110,120,56),2.37,1.17,2.13)
    pin("SkyGlint",shell*C(-.24,1.209,-.091)*A(-.12,0,.08),rgb(152,163,86),.78,.096,.57)
    local normal=V(.845,.534,0).Unit
    insignia(kit,shell*CFrame.fromMatrix(V(1.215,.724,0),V(0,0,-1),normal:Cross(V(0,0,-1)),normal))
    for _,s in ipairs({-1,1}) do
        local strap=C(-.34,2.26,s*1.007)*A(-s*.28,0,-.17)
        pin("Strap",strap,rgb(53,59,31),.152,1.297,.083,"block")
        pin("Buckle",strap*C(0,-.33,s*.042),rgb(164,161,103),.191,.173,.064,"block")
        pin("BuckleSlot",strap*C(0,-.33,s*.082),rgb(56,54,32),.126,.076,.026,"block")
        pin("Rivet",shell*C(-.238,.166,s*1.21),rgb(52,58,25),.17,.17,.098)
        pin("Stud",shell*C(-.236,.175,s*1.254),rgb(170,174,104),.094,.094,.051)
        pin("Seam",shell*C(-.15,.342,s*1.175),rgb(70,75,34),.72,.047,.042)
    end
    return kit
end
local function restore(unit)
    local kit=unit.fieldHelmet
    if not kit then return end
    for p,alpha in pairs(kit.hidden) do
        if p.Parent then p.LocalTransparencyModifier=alpha end
    end
    kit.root:Destroy()
    unit.fieldHelmet=nil
end
function Five.uniform(unit,now,show)
    local head=unit.groups and unit.groups.Head
    local replay=show and show.goldImpact and show.peaFive and show.t>=.17 and show.t<show.goldImpact+.14
    local live=not unit.finished and not unit.showPose and unit.life>0 and
        ((unit.squad and unit.squad.fx) or (unit.cannonAt and now-unit.cannonAt<.23))
    if not (unit.fifth or unit.candy) or unit.departed or not head or not (live or replay) then restore(unit) return end
    local kit=unit.fieldHelmet
    if not kit then
        kit=unit.candy and unit.candy.helmet(unit.root) or helmet(unit.root)
        local light,edge=unit.candy and unit.candy.light or light,unit.candy and unit.candy.edge or edge
        kit.start=now
        unit.fieldHelmet=kit
        kit.floor=part(kit.root,"StarPool",V(3.34,.066,3.34),light)
        kit.rays={}
        if not Display.sparse and Display.peak>0 then
            for i=1,8 do
                kit.rays[i]=part(kit.root,"PoolRay",V(2.95,.054,.23),i%2==0 and white or edge)
            end
        end
    end
    if head~=kit.head then
        kit.head=head
        conceal(kit,unit.model,false)
    end
    local age=now-kit.start
    local drop=Display.reduce and 0 or max(0,1-age/.145)
    local snap=Display.reduce and 0 or max(0,1-math.abs(age-.161)/.068)
    local lag=not Display.reduce and unit.rig and unit.rig.stroke and unit.rig.stroke.cap or 0
    if not live then lag=0 end
    place(kit,head:GetPivot()*C(lag,.132+.61*drop^2-.076*snap+.38*math.abs(lag),0)*A(0,0,-.13*drop-.46*lag))
    local base=unit.model.PrimaryPart.CFrame
    if kit.swirl then kit.swirl(base,age) end
    local steady=Display.peak<=0
    local pulse=steady and 0 or .5+.5*sin(age*13)
    kit.floor.CFrame=base*C(0,.105,0)
    kit.floor.Transparency=steady and .88 or .72-.07*pulse
    for i,p in ipairs(kit.rays) do
        p.CFrame=base*C(0,.131,0)*A(0,i*pi/8,0)
        p.Size=V(3.68+.24*cos(i*pi)+.34*pulse,.043,.146+.088*pulse)
        p.Transparency=steady and 1 or .56+.08*cos(age*10+i)
    end
end

-- Soft, offset core and a faint lime edge. The optional vertex-coloured mesh
-- supplies the falloff on capable devices, with a layered matte fallback.
function Five.attach(shot,final,sphere)
    local d=shot.diameter
    local function layer(name,x,y,z,c,alpha)
        local p=sphere(shot.part,name,V(x,y,z)*d,c)
        p.Transparency=alpha
        return p
    end
    shot.fifth=Five
    shot.sculpt=shot.body:IsA("MeshPart")
    if not shot.sculpt then shot.body.Color=lime end
    shot.body.Material=Enum.Material.SmoothPlastic
    shot.ink.Size=V(1.055,1.055,.074)*d
    shot.ink.Color,shot.ink.Transparency=rgb(220,246,55),.74
    shot.lumen=layer("LimeCore",.39,.37,.16,white,shot.sculpt and .77 or .44)
    if not shot.sculpt then shot.inner=layer("LimeMantle",.79,.76,.30,light,.24) end
    shot.halo=layer("LimeHalo",1.17,1.17,.18,lime,.82)
    if not Display.sparse then shot.aura=layer("LimeAura",1.38,1.38,.16,edge,.92) end
    if final then shot.heart=shot.lumen end
    shot.glint=shot.glint or layer("SunGlint",.196,.067,.047,white,.12)
    shot.spark=shot.spark or layer("PinLight",.052,.052,.046,white,.22)
    shot.glint.Color,shot.spark.Color=white,white
    shot.glint.Size,shot.spark.Size=V(.214,.051,.044)*d,V(.056,.045,.041)*d
    shot.glint.Transparency,shot.spark.Transparency=.16,.29
end
function Five.spin(shot,cf,d,t,x,y)
    local rush=shot.heart and 1 or 0
    local n=shot.goldRank or 0
    local drift=Display.reduce and 0 or .028*sin(t*5)
    local w,h=(x or 1)*d,(y or 1)*d
    local fade=shot.flare and .43 or 1
    -- The shell stretches around a compact centre, including at a rail.
    shot.lumen.Size=V(.385*min(d,w),.36*min(d,h),.151*h)
    shot.lumen.CFrame=cf*C(-.054*w,.023*h,.484*h)
    shot.lumen.Transparency=shot.flare and .85 or shot.sculpt and .57 or .32
    if shot.inner then
        shot.inner.CFrame=cf*C(-.023*w,.016*h,.387*h)
        shot.inner.Size=V(.79*w,.76*h,.30*h)
    end
    shot.halo.Size=V(1.16*w,1.16*h,.15*h)
    shot.halo.CFrame=cf*C(0,0,-.113*h)
    shot.halo.Transparency=1-fade*(Display.reduce and .07 or .166+.018*rush+.005*n)
    if shot.aura then
        shot.aura.Size=V(1.42*w,1.42*h,.14*h)
        shot.aura.CFrame=cf*C(0,0,-.15*h)
        shot.aura.Transparency=1-fade*(Display.reduce and 0 or .075+.011*rush)
    end
    local tilt=cf*A(0,-.36+drift,0)*A(-.57,0,0)
    shot.glint.CFrame=tilt*C(0,0,.501*h)*A(0,0,.38)
    shot.spark.CFrame=tilt*C(.124*w,.027*h,.49*h)
    shot.glint.Transparency,shot.spark.Transparency=.70,.68
end

-- A short, hollow star flash expands through the actual contact, then sheds sparks.
-- The court's shared burst lifetime owns all the pieces.
function Five.impact(root,heavy,sphere)
    if Display.peak<=0 then return end
    local flash={rays={},rim={},heavy=heavy}
    flash.center=glow(sphere(root,"CitronFlash",V(1,1,1),white))
    local n=Display.sparse and 5 or heavy and 12 or 8
    for i=1,n do
        flash.rays[i]=glow(sphere(root,"CitronSpike",V(.1,.1,.1),i%2==0 and white or light))
        flash.rim[i]=glow(sphere(root,"CitronRing",V(.1,.1,.1),i%2==1 and edge or lime))
    end
    return flash
end
function Five.flash(f,center,age,peak)
    if f.done then return end
    local t=min(1,max(0,age)/(f.heavy and .34 or .224))
    f.done=t>=1
    local k=f.heavy and 1.64 or 1
    local p=workspace.CurrentCamera
    local plane=C(center)*(p and p.CFrame.Rotation or C())
    local force=min(1,peak)*(f.heavy and .79 or .65)
    local radius=k*(.23+1.25*t*(2-t))
    local d=k*max(.04,1.26*(1-t*2.8))
    f.center.CFrame=plane
    f.center.Size=V(d,d,d*.48)
    f.center.Transparency=1-max(0,1-t*3.1)*force
    local n=#f.rays
    for i,ray in ipairs(f.rays) do
        local theta=2*pi*i/n+.195
        local rise=t*(2-t)
        local len=k*(.13+(i%2==0 and 1.01 or .62)*(1-t))
        local cf=plane*A(0,0,theta+.164*rise)
        ray.Size=V(k*(.26-.19*t),len,.072)
        ray.CFrame=cf*C(0,radius+len*.38+.184*k*rise*(i%3),.043)
        ray.Transparency=1-(1-t*t)*force
        local rim=f.rim[i]
        rim.Size=V(2.43*radius*sin(pi/n),k*(.35-.28*t),.11)
        rim.CFrame=cf*A(0,0,pi/n)*C(0,radius*cos(pi/n),0)
        rim.Transparency=1-max(0,(1-t*1.38))*.93*force
    end
end

-- The dressing room uses the same helmet and ball geometry as the court.
function Five.preview(window,model,salvo)
    if salvo then
        conceal({},model,true)
        place(helmet(window),C())
    end
    local d=(salvo and 1.02 or .62)*Five.scale
    local root=folder(window,"RankFivePreview")
    local shot={part=root,diameter=d,body=Models.citron() or part(root,"CitronPea",V(d,d,d),lime),
        ink=part(root,"CitronEdge",V(d,d,.065*d)*1.12,edge)}
    shot.body.Size,shot.body.Parent=V(d,d,d),root
    Five.attach(shot,salvo,part)
    local camera=window.CurrentCamera
    local eye=camera.CFrame
    -- Reframe the whole pose, including the larger steel helmet and leading shot.
    local focus=V(.36,1.98,0)
    camera.CFrame=CFrame.lookAt(focus+eye.ZVector*8.5,focus)
    local function fit()
        local ratio=window.AbsoluteSize.Y/max(1,window.AbsoluteSize.X)
        camera.FieldOfView=math.deg(2*math.atan(max(2.56,3.12*ratio)/8.5))
    end
    fit()
    window:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    local function tick(t)
        local amt=Display.reduce and 0 or .5-.5*cos(t*3.4)
        -- The case can open before the optional surface finishes baking.
        if not shot.sculpt then
            local mesh=Models.citron()
            if mesh then
                shot.body:Destroy()
                shot.inner:Destroy()
                shot.inner,shot.body,shot.sculpt=nil,mesh,true
                mesh.Size,mesh.Material,mesh.Parent=V(d,d,d),Enum.Material.SmoothPlastic,root
                shot.lumen.Transparency=.77
            end
        end
        local cf=C(2.64+.31*amt,2.36,0)*camera.CFrame.Rotation
        shot.body.CFrame=cf
        shot.ink.CFrame=cf*C(0,0,-.1*d)
        Five.spin(shot,cf,d,t)
    end
    tick(0)
    return tick
end
return Five
