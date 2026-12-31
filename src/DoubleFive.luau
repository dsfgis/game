-- Client-only artwork for rank-five Double pairs and independent drone leads.
local S=game:GetService("ReplicatedStorage")
local prepare=require(S:WaitForChild("DoubleSurface"))
local Paint=require(S:WaitForChild("DoublePaint"))
local Flight=require(S:WaitForChild("CitronFlight"))
local Display=require(S:WaitForChild("DisplaySettings"))
local Combat=require(S:WaitForChild("Combat"))
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,min,max,clamp=math.sin,math.cos,math.min,math.max,math.clamp
local Double={styles={},labels={"青绿豌豆","火焰豌豆","寒冰豌豆","蓝火豌豆"}}
local order={"plain","flame","ice","blue"}
local styles=Double.styles
local function ease(f)
    f=clamp(f,0,1)
    return f*f*(3-2*f)
end
local function palette(id,base,edge,mid,vein,hot,outer,span)
    styles[id]={id=id,twin=true,flight=Double,scale=id=="ice" and 1.37 or id=="plain" and 1.46 or 1.39,
        base=base,edge=edge,mid=mid,vein=vein,white=hot,light=hot,lime=outer,
        flame=id=="flame" or id=="blue",ice=id=="ice",span=span}
end
palette("plain",rgb(101,166,25),rgb(59,104,12),rgb(178,221,64),rgb(253,255,196),
    rgb(252,255,207),rgb(181,237,61),2.42)
palette("flame",rgb(151,90,34),rgb(75,37,16),rgb(240,189,100),rgb(255,211,91),
    rgb(255,246,175),rgb(255,137,10),2.81)
palette("ice",rgb(60,186,220),rgb(18,79,155),rgb(98,221,241),rgb(201,253,255),
    rgb(217,255,255),rgb(104,229,253),1.91)
palette("blue",rgb(49,111,162),rgb(14,45,96),rgb(128,200,242),rgb(101,207,255),
    rgb(215,249,255),rgb(20,118,255),3.04)

-- Prepare once, outside the renderer. The two resources fail independently.
task.defer(function()
    for _,id in ipairs(order) do
        local ok,why=pcall(prepare,styles[id])
        if not ok then warn("Double five using simple shell",id,why) end
    end
end)
task.defer(function()
    for _,id in ipairs(order) do
        local ok,why=pcall(Paint.bake,styles[id])
        if not ok then
            task.wait(.19)
            ok,why=pcall(Paint.bake,styles[id],true)
            if not ok then warn("Double five using simple wake",id,why) end
        end
    end
end)
local function piece(parent,name,size,col)
    local p=Instance.new("Part")
    p.Name,p.Color,p.Size=name,col,size
    p.Material=Enum.Material.SmoothPlastic
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    local m=Instance.new("SpecialMesh")
    m.MeshType=Enum.MeshType.Sphere
    m.Parent=p
    p.Parent=parent
    return p
end
local function attach(k,shot,sphere)
    shot.fifth=k
    shot.body.Name="DoubleFive_"..k.id
    shot.body.Color=k.base
    shot.ink.Color=k.edge
    shot.glint.Color,shot.spark.Color=k.white,k.vein
    shot.glint.Material=Enum.Material.Neon
    shot.shellGlow=sphere(shot.part,"DoubleGlow",V(.1,.1,.1),k.lime)
    shot.shellGlow.Material=Enum.Material.Neon
    shot.shellGlow.Transparency=1
    shot.aura=Paint.make(k,shot.shellGlow,shot.preview,"Halo")
    shot.ring=Paint.make(k,shot.shellGlow,shot.preview,"Rim")
    if shot.shadow then
        local d=shot.diameter
        shot.shadow.Size=V(.71,.023,.51)*d
        shot.edge.Size=V(.94,.018,.69)*d
        shot.shadow.Transparency,shot.edge.Transparency=.64,.86
    end
end
local function glow(shot,light,wave)
    local k,d=shot.fifth,shot.diameter
    local x,y=shot.px,shot.py
    local sx,sy=shot.sx or 1,shot.sy or 1
    local power=light*(1-.18*(shot.wake and shot.wake.blend or 0))
    local soft=d*(k.flame and 2.36+.054*wave or k.ice and 1.92 or 1.93)
    local rim=d*(k.flame and 1.56 or 1.46)
    Paint.show(shot.aura,soft*sx,soft*sy,0,power*(k.flame and 1.20 or k.ice and .73 or .43),nil,x,y)
    Paint.show(shot.ring,rim*sx,rim*sy,0,power*(k.flame and .90 or k.ice and .44 or .26),nil,x,y)
end
local function spin(shot,cf,d,t)
    local k=shot.fifth
    if k.template and not shot.core then
        shot.core=k.template:Clone()
        shot.core.Parent=shot.part
        shot.body.Transparency=1
    end
    local size=(k.ice and V(1.26,.986,.79) or V(1,1,1))*d
    local speed=Display.reduce and 0 or t
    local phase=shot.spin or 0
    local wave=Display.reduce and 0 or sin(speed*23+phase)
    local light=min(1,Display.peak)
    shot.body.CFrame,shot.body.Size=cf,size
    if shot.core then
        local tilt
        if k.ice then tilt=A(.085*wave,0,.018*wave)
        elseif k.flame then
            tilt=A(.14*sin(speed*7+phase),speed*3.7+phase*.32,-4.7*speed+phase*.47)
        else
            tilt=A(.094*sin(speed*3+phase),.62*sin(speed*2+phase),.43*sin(speed*2.6+phase))
        end
        shot.core.Size,shot.core.CFrame=size,cf*tilt
    end
    local rim=k.ice and V(1.13,.79,.15) or V(1.045,1.045,.126)
    shot.ink.Size,shot.ink.CFrame=rim*d,cf*C(0,0,-.081*d)
    shot.ink.Transparency=k.ice and .93 or k.flame and .45 or .04
    shot.shellGlow.Size=rim*d*(k.flame and 1.18 or 1.09)
    shot.shellGlow.CFrame=cf*C(0,0,-.159*d)
    shot.shellGlow.Transparency=1-light*(k.atlas and .085 or .35)
    glow(shot,light,wave)
    if shot.reflection then
        local axis=shot.axis and cf:VectorToObjectSpace(shot.axis) or nil
        local angle=axis and math.atan2(axis.Y,axis.X) or 0
        if k.atlas then shot.tip.CFrame=cf*C(0,0,.526*d) end
        Paint.show(shot.reflection,d*(shot.sx or 1),d*(shot.sy or 1),angle,
            .79+.16*light+.05*wave*light,nil,shot.px,shot.py)
    end
    -- The broad reflection stays on the upper left while the inlaid seams roll.
    if k.ice then
        shot.glint.Size,shot.spark.Size=V(.43,.039,.052)*d,V(.238,.049,.052)*d
        shot.glint.CFrame=cf*C(-.154*d,.223*d,.377*d)*A(0,0,.07)
        shot.spark.CFrame=cf*C(.252*d,-.126*d,.348*d)*A(0,0,.43)
        shot.glint.Transparency,shot.spark.Transparency=.45-.23*wave*light,.31
    else
        local y=k.flame and .195 or .281
        shot.glint.Size=V(k.flame and .183 or .221,.087,.048)*d
        shot.glint.CFrame=cf*C(-.205*d,y*d,(k.flame and .393 or .361)*d)*A(-.55,-.41,.6)
        shot.spark.Size=V(.083,.081,.057)*d
        shot.spark.CFrame=cf*C(-.357*d,.129*d,.332*d)
        shot.glint.Transparency=k.flame and .66 or .33
        shot.spark.Transparency=k.flame and .59 or .24
    end
end
for _,k in pairs(styles) do
    k.spin=spin
    k.attach=function(shot,_,sphere) attach(k,shot,sphere) end
end

function Double.track(shot,s)
    local k=shot.fifth
    local w={samples={},count=0,role=s.doubleIndex,owner=s.owner,born=s.born,blend=0}
    shot.wake=w
    for i=1,42 do w.samples[i]={} end
    shot.tail.Transparency,shot.tip.Transparency=1,1
    shot.tail.Color,shot.tip.Color=k.lime,k.white
    w.ribbon=Paint.make(k,shot.tail,shot.preview,"Wake")
    if k.flame then
        shot.reflection=Paint.make(k,shot.tip,shot.overlay,"Reflection")
    end
    -- Match the later muzzle release to its own live lead, never the enemy's
    -- shot, a drone, or a returning projectile from a previous volley.
    local court=shot.court
    if not court or not s.doubleIndex then return end
    for _,other in pairs(court.shots) do
        local q=other.wake
        if q and other.fifth==k and q.role==3-s.doubleIndex and s.owner==q.owner and not q.mate then
            local front,back=w,q
            if w.role==2 then front,back=q,w end
            local delta=front.born and back.born and back.born-front.born
            if delta and delta>0 and delta<=Combat.double.gap*1.65 then
                w.mate,q.mate=other,shot
                break
            end
        end
    end
end
local function blend(shot,pos)
    local w=shot.wake
    local mate=w.mate
    if not mate or not mate.axis or not shot.axis or not mate.part.Parent then return 0 end
    local there=mate.display or mate.now
    if not there then return 0 end
    local axis=shot.axis
    local parallel=ease((axis:Dot(mate.axis)-.92)/.077)
    if parallel<=0 then return 0 end
    local delta=(pos-there)*(w.role==1 and 1 or -1)
    local along=axis:Dot(delta)
    local across=(delta-axis*along).Magnitude/shot.diameter
    local gap=along/shot.diameter
    return parallel*ease((1.08-across)/.83)*ease((3.81-gap)/.86)*ease(gap/.77)
end
local function frameOf(k,t,phase)
    local rate=k.flame and 23 or k.ice and 14 or 12
    if Display.sparse then return math.floor(t*rate*.5+phase)*2%8 end
    return math.floor(t*rate+phase)%8
end

-- Retain only an empty, non-queryable textured anchor. It has no shell,
-- shadow, damage, emitter or separate movement after contact.
local function linger(shot,now)
    local scene=shot.court
    local ribbon=shot.wake.ribbon
    if not scene or Display.reduce or Display.sparse or not ribbon.on or not ribbon.gui then return end
    local p=shot.tail:Clone()
    p.Name="FadingTwinWake"
    local gui=p:FindFirstChild("TwinWake")
    gui.Adornee=p
    local face=gui:FindFirstChild("Wake")
    p.Parent=scene.root
    scene.twinFades=scene.twinFades or {}
    local group=scene.twinFades
    group[#group+1]={anchor=p,face=face,start=now,alpha=1-face.ImageTransparency,
        w=face.Size.X.Scale,h=face.Size.Y.Scale}
    scene.fadeTwin=Double.fade
end
function Double.fade(scene,now)
    local group=scene.twinFades
    for i=#group,1,-1 do
        local s=group[i]
        local f=clamp((now-s.start)/.103,0,1)
        if f>=1 or Display.reduce or scene.show then
            s.anchor:Destroy()
            table.remove(group,i)
        else
            s.face.ImageTransparency=1-s.alpha*(1-f)^2
            s.face.Size=UDim2.fromScale(s.w,s.h*(1-.62*ease(f)))
        end
    end
    if #group==0 then scene.twinFades,scene.fadeTwin=nil,nil end
end
function Double.release(shot,now)
    local w=shot.wake
    if not w then return end
    if w.mate then w.mate.wake.mate=nil w.mate=nil end
    linger(shot,now)
end
local function simpleTail(shot,head,back,d,power)
    -- Budget fallback for clients where EditableImage creation is disabled.
    local delta=head-back
    local len=delta.Magnitude
    if len<.005 or power<=.002 then
        shot.tail.Transparency,shot.tip.Transparency=1,1
        return
    end
    local cf=CFrame.lookAt(head,head+delta)
    shot.tail.CFrame,shot.tip.CFrame=cf*C(0,0,len*.49),cf*C(0,0,len*.393)
    shot.tail.Size,shot.tip.Size=V(.79*d,.79*d,len),V(.39*d,.4*d,len*.72)
    shot.tail.Transparency=1-.47*power
    shot.tip.Transparency=1-(shot.fifth.flame and .82 or .27)*power
end
local function sizeFactors(k,w)
    local lead=w.role==1
    local fade=lead and w.blend or 0
    local span=k.span+(k.ice and 1.09 or k.flame and .19 or .58)*fade
    local width=k.flame and 2.11 or k.ice and 1.80 or 2.02
    return span,width,1-(lead and .23 or .048)*w.blend
end
function Double.trail(shot,cam,t,pos)
    local w,k,d=shot.wake,shot.fifth,shot.diameter
    local speed=Combat.shotSpeed*(shot.court and shot.court.field and shot.court.field.scale or Combat.studsPerUnit)
    -- Split on the actual reflection. The old strip fades in place instead
    -- of cutting diagonally through the turn, even for an oblique bank.
    if shot.corner and shot.sparkAt==t and w.count>0 and w.lastCorner~=shot.crossed then
        w.lastCorner=shot.crossed
        linger(shot,shot.displayTime or ((shot.created or 0)+t))
        w.count=0
        Flight.record(shot,t-min(.11,(pos-shot.corner).Magnitude/speed),shot.corner)
    end
    Flight.record(shot,t,pos)
    local dt=clamp(t-(w.lastDraw or t-.016),0,.08)
    w.lastDraw=t
    w.blend+=(blend(shot,pos)-w.blend)*(1-math.exp(-31*dt))
    local span,width,power=sizeFactors(k,w)
    local life=min(t-w.samples[w.count].t,d*span/speed)
    local back=Flight.sample(w,t-life)
    local delta=pos-back
    local dist=delta.Magnitude
    local rise=ease(dist/(.84*d))
    power=Display.reduce and 0 or min(1,1.38*Display.trail)*rise*power
    if not k.atlas then simpleTail(shot,pos,back,d,power) return end
    shot.tail.Transparency,shot.tip.Transparency=1,1
    local axis=cam:VectorToObjectSpace(delta)
    local length=math.sqrt(axis.X*axis.X+axis.Y*axis.Y)
    local angle=math.atan2(axis.Y,axis.X)
    -- A single continuous strip per straight leg. Shrink only its rear when
    -- the nose is close to the muzzle. Keep the bright part behind the shell.
    shot.tail.CFrame=C((pos+back)*.5-cam.ZVector*(.14*d))
    local flutter=k.flame and .032*sin(t*27+shot.spin) or 0
    Paint.show(w.ribbon,length,width*d*(.72+.28*rise+flutter),angle,power,
        frameOf(k,t,shot.spin))
end
function Double.body(shot,cam,t,pos)
    local cf=C(pos)*cam.Rotation
    if shot.fifth.ice then
        local v=cam:VectorToObjectSpace(shot.axis)
        cf*=A(0,0,math.atan2(v.Y,v.X))
    end
    spin(shot,cf,shot.diameter,t)
end

-- The viewport contains the same two meshes. Its transparent backdrop uses
-- the same atlas, projected into the specimen's local coordinates.
function Double.preview(window,index)
    local k=styles[order[index] or "plain"]
    local camera=window.CurrentCamera
    local focus=V(.72,2.03,0)
    camera.CFrame=CFrame.lookAt(focus+camera.CFrame.ZVector*8.5,focus)
    local function fit()
        camera.FieldOfView=math.deg(2*math.atan(max(2.63,3.92*window.AbsoluteSize.Y/max(1,window.AbsoluteSize.X))/8.5))
    end
    fit()
    window:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    local root=Instance.new("Folder")
    root.Name,root.Parent="DoubleFivePreview",window
    root:SetAttribute("Sample",k.id)
    local panel=Instance.new("Frame")
    panel.Name,panel.Size,panel.Position="ElementPreview",window.Size,window.Position
    panel.ClipsDescendants,panel.BackgroundTransparency=true,1
    panel.Parent=window.Parent
    window.ZIndex=panel.ZIndex+1
    local overlay
    if k.flame then
        overlay=panel:Clone()
        overlay.Name,overlay.ZIndex,overlay.Parent="ElementReflection",window.ZIndex+1,window.Parent
    end
    local shots={}
    for i=1,2 do
        local shot={part=root,spin=.79*i,diameter=k.id=="plain" and .855 or .805,preview=panel,overlay=overlay}
        for _,key in ipairs({"body","ink","glint","spark","tail","tip"}) do
            shot[key]=piece(root,key,V(.1,.1,.1),k.base)
        end
        attach(k,shot,piece)
        Double.track(shot,{doubleIndex=i})
        shot.wake.blend=1
        shots[i]=shot
    end
    local function tick(t)
        local cam=camera.CFrame
        local sy=1/(17*math.tan(math.rad(camera.FieldOfView)*.5))
        local sx=sy*window.AbsoluteSize.Y/max(1,window.AbsoluteSize.X)
        for i,shot in ipairs(shots) do
            local x=3.13-1.078*(i-1)+(Display.reduce and 0 or .083*sin(t*3.1))
            local y=.56
            local pos=focus+cam.RightVector*x+cam.UpVector*y
            local w,d=shot.wake,shot.diameter
            local _,width,power=sizeFactors(k,w)
            local len=(i==1 and 1.33 or k.ice and 1.62 or 2.26)*d
            shot.px,shot.py=.5+x*sx,.5-y*sy
            shot.sx,shot.sy=sx,sy
            power=Display.reduce and 0 or power*min(1,1.36*Display.trail)
            if not k.atlas then
                simpleTail(shot,pos,pos-cam.RightVector*len,d,power)
            else
                shot.tail.Transparency,shot.tip.Transparency=1,1
                Paint.show(w.ribbon,len*sx,width*d*sy,0,power,frameOf(k,t,shot.spin),
                    shot.px-.5*len*sx,shot.py)
            end
            spin(shot,C(pos)*cam.Rotation,d,t)
        end
    end
    tick(0)
    return tick
end
return Double
