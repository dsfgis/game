-- Visuals for the two existing Double shots. No replication, hits or damage here.
local S=game:GetService("ReplicatedStorage")
local Art=require(S:WaitForChild("AceArt"))
local Light=require(S:WaitForChild("AceLight"))
local Flight=require(S:WaitForChild("CitronFlight"))
local Paint=require(S:WaitForChild("DoublePaint"))
local Display=require(S:WaitForChild("DisplaySettings"))
local Cfg=require(S:WaitForChild("Combat"))
local Hit=require(S:WaitForChild("AceImpact"))
local Crest=require(S:WaitForChild("AceCrest"))
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local pi,min,max,sin,cos=math.pi,math.min,math.max,math.sin,math.cos
local Cards={
    labels={"暗影梅花","猩红红桃","黄金方块","白金黑桃"},
    lightLabels={"浅蓝梅花","淡粉红桃","雪白方块","黑金黑桃"}
}
local order={"plain","flame","ice","blue"}
-- ink, front, reverse, pip, trim, highlight, aura
local king={
    plain={"120E23","211C33","100F19","E8E4FB","A08ABB","DBECFF","7276EB"},
    flame={"270D19","2E111E","80132A","FF335A","E34C39","FFD5A1","FF1830"},
    ice={"77360F","EBA32B","B26C16","653611","FFF4AF","F4FFFF","FFCA43"},
    blue={"644526","EDE7DD","A3BDE2","141731","F8BE47","E5FDFF","87AFFF"},
}
local ivory={
    plain={"36639A","BCEAFF","95D6FF","28659F","65AFEA","F0FCFF","80D9FF"},
    flame={"9F496F","FFD4E4","FFBDD5","BC426F","F78EB5","FFFBF7","FFAFD0"},
    ice={"627BA8","FCFDFF","E1ECFC","577BAB","A6BCE7","FFFFFF","DCEBFF"},
    blue={"211E30","FFDE83","F6CA63","171522","E7AB39","FFFAE5","FFDB69"},
}
local function makeKit(air,high)
    local kit={styles={},hit=Hit,crest=Crest,high=high,air=air,rank=air and "A" or "K"}
    for id,p in pairs(air and ivory or king) do
        kit.styles[id]={id=id,ace=true,twin=true,flight=Cards,air=air,rank=kit.rank,high=high,
            scale=high and (air and 1.32 or 1.386) or 1.17,
            ink=Color3.fromHex(p[1]),paper=Color3.fromHex(p[2]),back=Color3.fromHex(p[3]),
            pip=Color3.fromHex(p[4]),trim=Color3.fromHex(p[5]),light=Color3.fromHex(p[6]),
            lime=Color3.fromHex(p[7]),white=Color3.fromHex(p[6]),edge=Color3.fromHex(p[1])}
    end
    return kit
end
local normal,royal=makeKit(false,false),makeKit(false,true)
local pale,pearl=makeKit(true,false),makeKit(true,true)
local kits={royal,pearl,normal,pale}
-- Keep the large central suit and rim readable on clients without baked meshes.
-- Flat primitives also work in a ViewportFrame, unlike an in-world SurfaceGui.
local function fallback(p,k)
    local function piece(size,off,color,shape)
        local mark=Art.part(p,"CardPrint",size,off,color,shape)
        mark:SetAttribute("Bind",off)
        mark:SetAttribute("Dim",size)
    end
    piece(V(.794,1.15,.027),C(),k.trim)
    local sign=k.id=="blue" and -1 or 1
    local function dot(x,y,r)
        piece(V(r,r,.096),C(x,y*sign,0),k.pip,"oval")
    end
    if k.id=="plain" then
        dot(0,.129,.251) dot(.111,-.04,.245) dot(-.111,-.04,.245)
    else
        local diamond=k.id=="ice"
        local r=diamond and .338 or .271
        piece(V(r,r,.078),C(0,diamond and 0 or -.051*sign,0)*A(0,0,pi*.25),k.pip)
        if not diamond then dot(.09,.074,.232) dot(-.09,.074,.232) end
    end
    if k.id=="plain" or k.id=="blue" then piece(V(.071,.23,.077),C(0,-.15,0),k.pip) end
end
local function plate(k,parent,name)
    local source=k.template
    local p=source and source:Clone() or Art.part(nil,name,V(.752,1.108,.048),C(),k.paper)
    p:SetAttribute("Rank",k.rank)
    p:SetAttribute("Suit",k.id)
    p.Name,p.Parent=name,parent
    p:SetAttribute("AceFallback",not source)
    if not source and name~="AceEcho" then fallback(p,k) end
    return p
end
Cards.makeCard=plate
function Cards.setCard(p,body,d,transparency)
    p.Size=V(.752,1.108,p.Name=="KingCard" and .066 or .048)*d
    p.CFrame=body
    p.Transparency=transparency
    if p:GetAttribute("AceFallback") then
        for _,mark in ipairs(p:GetChildren()) do
            local off=mark:GetAttribute("Bind")
            if off then
                mark.Size=mark:GetAttribute("Dim")*d
                mark.CFrame=body*C(off.Position*d)*off.Rotation
                mark.Transparency=transparency
            end
        end
    end
end
local function promote(p,k)
    if p:GetAttribute("AceFallback") and k.template then
        local ready=plate(k,p.Parent,p.Name)
        p:Destroy()
        return ready
    end
    return p
end
local function attach(k,shot)
    shot.fifth=k
    shot.body.Name="AceCard_"..k.id
    for _,p in ipairs({shot.body,shot.ink,shot.glint,shot.spark}) do p.Transparency=1 end
    shot.core=plate(k,shot.part,"FlyingAce")
    if shot.shadow then
        shot.shadow.Size=V(.78,.02,.417)*shot.diameter
        shot.edge.Size=V(.99,.02,.63)*shot.diameter
        shot.shadow.Transparency,shot.edge.Transparency=.69,.87
    end
    if not shot.preview then
        shot.aura=Flight.sprite(shot.ink,"FruitVeil","ArcLight",2.1*shot.diameter,k.lime)
        shot.highlight=Flight.sprite(shot.glint,"Mist","CardEdge",.63*shot.diameter,k.light)
    end
    shot.orbit={}
    for i=1,(k.high and 2 or 1) do
        local arc={}
        if k.high and not Display.sparse then
            arc.cross=Art.beam(shot.part,"PointGlint",k.light)
        end
        for j=1,(Display.sparse and 4 or 8) do
            arc[j]=Art.beam(shot.part,"AceArc",i==1 and k.lime or k.trim)
        end
        arc.star=Art.beam(shot.part,"OrbitStar",k.light)
        shot.orbit[i]=arc
    end
    if k.high then
        shot.shine=Art.beam(shot.part,"FoilSweep",k.light)
        shot.shineEnd=Art.beam(shot.part,"FoilSweep",k.light)
        shot.knife=Art.beam(shot.part,"EdgeFlash",k.light)
        shot.foil=Art.beam(shot.part,"LeadingEdge",k.trim)
        shot.halo=Art.beam(shot.part,"FoilGem",k.trim)
        if not shot.preview and not Display.sparse then
            shot.twinkle=Light.star(shot.part,"PrismPoint",k.light)
            shot.bow=Light.arc(shot.part,"PressureEdge",2,k.lime,k.light,true)
        end
    end
end
local function phase(k,t,side)
    -- The two throws have opposite spins. Most of each turn shows a
    -- broad face. A quick turn at the end of each cycle reveals the back.
    local a=Display.reduce and 0 or t*(k.high and (k.air and 3.83 or 3.46) or 1.91)
    local f=math.floor(a)
    local t0=math.clamp((a-f-.61)/.35,0,1)
    local flip=(f+t0*t0*(3-2*t0))*pi+.18*sin(a*pi*2)
    return A(.22*sin(5*a),0,side*(.39+a*2.18))*A(0,(flip+.115)*side,0)
end
local function orbit(shot,cf,t)
    local d,k=shot.diameter,shot.fifth
    local power=Light.power(k)
    for i,arc in ipairs(shot.orbit) do
        local s=i==1 and 1 or -1
        local q=cf*A(0,0,s*(.44+.23*sin(t*11)))*A(s*(.92+.181*cos(t*7)),0,0)
        local offset=shot.direction*t*(i==1 and 16.6 or -12.8)+(i-1)*pi
        local prev
        for j=0,#arc do
            local f=j/#arc
            local u=offset+s*shot.direction*f*(k.high and (i==1 and 2.78 or 2.15) or 1.69)
            local pt=q*V((i==1 and .837 or .723)*cos(u)*d,.71*sin(u)*d,0)
            if prev then Art.line(arc[j],prev,pt,d*(.009+(k.air and .039 or .064)*f^2),power*(.11+.87*f)) end
            prev=pt
        end
        arc.star.CFrame,arc.star.Size=C(prev),V(.095,.095,.095)*d
        arc.star.Transparency=1-.93*power
        if arc.cross then
            local len=(.065+.105*math.max(0,cos(offset*1.3))^6)*d
            Art.line(arc.cross,prev-cf.UpVector*len,prev+cf.UpVector*len,.032*d,power)
        end
    end
end
local function pose(shot,cam,t,pos)
    local k,d=shot.fifth,shot.diameter
    local axis=cam:VectorToObjectSpace(shot.axis)
    local yaw=math.atan2(axis.Y,axis.X)
    local cf=C(pos)*cam.Rotation*A(0,0,yaw)
    local body=cf*phase(k,t,shot.direction)
    shot.body.CFrame=body
    shot.core=promote(shot.core,k)
    Cards.setCard(shot.core,body,d,0)
    shot.ink.CFrame=cf*C(0,0,-.19*d)
    shot.glint.CFrame=cf*C(.457*d,0,.015*d)
    local light=Light.power(k)
    local breath=.93+.07*sin(22*t)
    Flight.glow(shot.aura,2.13*d,1.67*d,yaw,light*(k.high and (k.air and .47 or .68) or .41)*breath)
    Flight.glow(shot.highlight,.94*d,.28*d,yaw,light*(k.high and .93 or .46))
    if shot.shine then
        local edge=1-math.abs(body.ZVector:Dot(cam.ZVector))
        local swing=math.max(0,1-t/.071)
        local front=.59+.176*swing
        if shot.bow then
            Light.wind(shot.bow,cf*C(-.11*d,0,0)*A(pi*.5,0,0),(.15+front)*d,
                .78*shot.direction,1.56*shot.direction,0,d*.049,light*(.64+.36*swing))
        end
        Art.line(shot.foil,cf*V(front*d,-.207*d,0),cf*V(front*d,.207*d,0),d*.037,light*(.24+.65*swing))
        Art.line(shot.knife,cf*V(-1.33*d,0,0),cf*V(1.16*d,0,0),d*.076,light*edge^4)
        -- Clip the diagonal scan at the outer frame and leave a clear
        -- oval over the ink. The tip flashes only while the card is edge-on.
        local travel=(t*3.21+shot.direction*.08)%1
        local scan=(1-2*travel)*.615
        local face=body.ZVector:Dot(cam.ZVector)>0 and 1 or -1
        local x0,x1=max(-.346,(-.525-scan)/.58),min(.346,(.525-scan)/.58)
        local half=math.sqrt(max(0,.291^2-scan^2/1.3364)/1.3364)
        local mid=-scan*.58/1.3364
        local shine=light*(.46+.37*math.abs(2*travel-1))*(1-edge)
        local function stripe(p,a,b)
            if b<=a then p.Transparency=1 return end
            Art.line(p,body*V(a*d,(scan+.58*a)*d,face*.038*d),
                body*V(b*d,(scan+.58*b)*d,face*.038*d),.021*d,shine)
        end
        stripe(shot.shine,x0,min(x1,mid-half))
        stripe(shot.shineEnd,max(x0,mid+half),x1)
        shot.halo.CFrame=body*C(.312*d,.477*d,.059*d*face)
        shot.halo.Size=V(.069,.069,.07)*d
        shot.halo.Transparency=1-light*breath
        local pulse=(k.air and .14 or .22)+.73*math.max(0,cos(24*t-1.4))^6+.41*edge
        Light.flash(shot.twinkle,shot.halo.Position,d*1.66,d*1.27,yaw+.19,light*pulse)
    end
    orbit(shot,cf,t)
    if shot.signet then Crest.lead(shot,cf,t) end
end
Cards.body=pose
for _,kit in ipairs(kits) do
    for _,k in pairs(kit.styles) do
        k.attach=function(shot) attach(k,shot) end
    end
end
function Cards.kit(high,skin)
    if skin==3 then return high and pearl or pale end
    return high and royal or normal
end
function Cards.track(shot,s)
    local k=shot.fifth
    shot.direction=s.doubleIndex==2 and -1 or 1
    if s.drone then
        shot.diameter*=1.16
        shot.core:SetAttribute("Skill",s.drone)
        if not Display.reduce then shot.signet=Light.arc(shot.part,"Signet",4,k.lime,k.light,k.high) end
    end
    shot.tail.Transparency,shot.tip.Transparency=1,1
    local w={samples={},count=0,ghosts={},bands={},owner=s.owner}
    shot.wake=w
    for i=1,42 do w.samples[i]={} end
    local count=k.high and (Display.sparse and 2 or 3) or (Display.sparse and 1 or 2)
    for i=1,count do
        local p=plate(k,shot.part,"AceEcho")
        p.Transparency=1
        w.ghosts[i]=p
    end
    if k.high and not shot.preview then
        w.ribbon=Paint.make(k,shot.tail,nil,"Wake")
    end
    if k.high and not Display.sparse then
        w.flecks={}
        if not shot.preview then w.spark=Light.star(shot.part,"TrailingStar",k.light) end
        for i=1,4 do
            w.flecks[i]=i==1 and Art.effect(shot.part,k) or Art.fragment(shot.part,k)
        end
    end
    for j=1,(k.high and 3 or 1) do
        local v=Art.beam(shot.part,"SilkTrail",j==2 and k.light or j==3 and k.trim or k.lime)
        w.bands[j]=v
    end
    if not shot.preview then w.mist=Flight.sprite(shot.tail,"Mist","SilkMist",shot.diameter*3,k.lime) end
end
-- Attenuate the rear of the leading stroke only if the second card overlaps it.
local function overlap(shot,p,axis,span,d)
    local scene=shot.court
    if shot.direction~=1 or not scene or not scene.shots then return false end
    for _,other in pairs(scene.shots) do
        local w=other.wake
        if other.direction==-1 and other.fifth==shot.fifth and w and w.owner==shot.wake.owner
            and w.count>0 and axis:Dot(other.axis)>.94 then
            local v=p-w.samples[1].p
            local back=v:Dot(axis)
            if back>0 and back<span+d*.36 and (v-axis*back).Magnitude<d*.83 then return true end
        end
    end
    return false
end
local function ribbon(shot,cam,t,span)
    local w,k,d=shot.wake,shot.fifth,shot.diameter
    local primary=w.samples[1].p
    local axis=shot.axis
    local right=cam.ZVector:Cross(axis)
    if right.Magnitude>.0001 then right=right.Unit end
    local sample=Flight.sample
    local aim=cam:VectorToObjectSpace(axis)
    local yaw=math.atan2(aim.Y,aim.X)
    local last=sample(w,t-span)
    local delta=primary-last
    local strength=Display.reduce and 0 or min(1,Display.trail*1.27)*min(1,delta.Magnitude/d)*Light.exposure(k)
    local crossed=k.high and overlap(shot,primary,axis,delta.Magnitude,d)
    for i,p in ipairs(w.ghosts) do
        p=promote(p,k)
        w.ghosts[i]=p
        local f=i/#w.ghosts
        local age=span*(k.high and (.021+.39*f^1.63+.011*sin(17*t+i*1.41)) or (.044+.956*f^1.16))
        local pt=sample(w,t-age)
        local amt=strength*(1-.79*f^1.57)*min(1,(pt-primary).Magnitude/d*2.26)
        local echo=C(pt-cam.ZVector*(.185+.16*f)*d)*cam.Rotation*A(0,0,yaw)
            *phase(k,t-age,shot.direction)
        local size=k.high and (.984-.533*f^1.55) or (.916-.36*f)
        p.Size=V(.752,1.108,.037)*d*size
        p.CFrame=echo
        p.Transparency=1-(k.high and (k.air and .478 or .68) or .43)*amt*(crossed and (.96-.46*f) or 1)
    end
    local screen=cam:VectorToObjectSpace(delta)
    local len=math.sqrt(screen.X^2+screen.Y^2)
    local angle=math.atan2(screen.Y,screen.X)
    local textured=w.ribbon and k.atlas
    shot.tail.CFrame=C(primary:Lerp(last,.5)-cam.ZVector*.39*d)
    if w.ribbon then
        local frame=math.floor(t*37*shot.direction)%8
        Paint.show(w.ribbon,len*1.026,d*(k.air and 1.12 or 1.43),angle,strength,frame+(crossed and 8 or 0))
    end
    Flight.glow(w.mist,len*1.13,d*(k.high and 1.19 or .94),angle,strength*(textured and (crossed and .19 or .29) or .78))
    for j,v in ipairs(w.bands) do
        local offset=(j==1 and 0 or j==2 and .213 or -.217)*d
        local sway=sin(t*16+shot.direction)*.28
        local a=primary+right*offset
        local b=sample(w,t-span*(1-(j-1)*.119))+right*offset*(.47+sway)
        local z=cam.ZVector*d*.19
        Art.line(v,a-z,b-z,(j==1 and .103 or .031)*d,(textured and 0 or j==1 and .38 or .56)*strength*(crossed and .65 or 1))
    end
    for i,p in ipairs(w.flecks or {}) do
        local f=(t*(2.76+i*.31)+i*.236)%1
        local point=sample(w,t-span*f)
        local side=i%2==0 and -1 or 1
        local y=side*(.18+.39*sin(f*pi))*(1-.59*f)*d
        if k.id=="flame" then y+=d*(k.air and .37 or .73)*f*f
        elseif k.id=="blue" and k.air then y+=d*.344*f*sin(4*f+i)
        elseif k.id=="ice" then y*=.88+.12*math.cos(i*pi) end
        local width=d*(1-.55*f)
        p.CFrame=C(point+right*y-cam.ZVector*.16*d)*cam.Rotation*A(0,0,angle+f*side*5.6)
        p.Size=i==1 and V(.165,.165,.029)*width or V(.123,.287+.032*i,.036)*width
        p.Transparency=1-strength*sin(f*pi)*.88
        if i==3 then Light.flash(w.spark,p.Position,.92*width,1.25*width,angle+.13,strength*sin(f*pi)^4) end
    end
end
local function fadeItem(scene,p,now,life,face,tip)
    scene.cardFades=scene.cardFades or {}
    local list=scene.cardFades
    local alpha=face and 1-face.ImageTransparency or 1-p.Transparency
    list[#list+1]={p=p,start=now,alpha=alpha,life=life,face=face,tip=tip,from=p.CFrame,
        size=face and face.Size or p.Size}
    scene.fadeCards=Cards.fade
end
local function fadeWake(shot,now)
    local scene,w=shot.court,shot.wake
    if not (scene and w.ribbon and w.ribbon.on) or Display.sparse or Display.reduce or scene.show then return end
    local anchor=shot.tail:Clone()
    anchor.Name="AceAfterlight"
    local gui=anchor:FindFirstChild("TwinWake")
    gui.Adornee=anchor
    for _,p in ipairs(anchor:GetChildren()) do
        if p:IsA("BillboardGui") and p~=gui then p:Destroy() end
    end
    anchor.Parent=scene.root
    fadeItem(scene,anchor,now,.117,gui.Wake,w.samples[1].p)
end
function Cards.trail(shot,cam,t,pos)
    local w=shot.wake
    if shot.corner and shot.sparkAt==t and w.lastBounce~=shot.crossed then
        fadeWake(shot,(shot.created or 0)+t)
        w.lastBounce,w.count=shot.crossed,0
        Flight.record(shot,t-min(.09,(pos-shot.corner).Magnitude/(Cfg.shotSpeed*Cfg.studsPerUnit)),shot.corner)
    end
    Flight.record(shot,t,pos)
    ribbon(shot,cam,t,min(t-w.samples[w.count].t,shot.fifth.high and (shot.fifth.air and .182 or .213) or .096))
end
-- Detach the last impressions only. The live card ends exactly at contact.
function Cards.release(shot,now)
    local scene,w=shot.court,shot.wake
    if not (scene and w and shot.fifth.high and now) or Display.sparse or Display.reduce or scene.show then return end
    fadeWake(shot,now)
    for i,p in ipairs(w.ghosts) do
        if p.Transparency<.985 then
            p.Parent=scene.root
            fadeItem(scene,p,now,.092-i*.008,nil,w.samples[1].p)
        end
    end
end
function Cards.fade(scene,now)
    local list=scene.cardFades
    for i=#list,1,-1 do
        local v=list[i]
        local t=math.clamp((now-v.start)/v.life,0,1)
        if t>=1 or scene.show or Display.reduce or Display.sparse then
            v.p:Destroy()
            table.remove(list,i)
        else
            local alpha=1-v.alpha*(1-t)^2
            local f=1-(1-t)^2
            v.p.CFrame=v.from+(v.tip-v.from.Position)*f
            if v.face then
                v.face.ImageTransparency=alpha
                v.face.Size=UDim2.fromScale(v.size.X.Scale*(1-f),v.size.Y.Scale*(1-.74*f))
            else
                v.p.Transparency=alpha
                v.p.Size=v.size*(1-.49*f)
            end
        end
    end
    if #list==0 then scene.fadeCards,scene.cardFades=nil,nil end
end

-- Two different stages share the actual projectile meshes, never a player preference for a suit.
function Cards.preview(window,index,high,skin)
    local kit=Cards.kit(high,skin)
    local k=kit.styles[order[index] or "plain"]
    local camera=window.CurrentCamera
    local focus=V(.82,2.12,0)
    camera.CFrame=CFrame.lookAt(focus+camera.CFrame.ZVector*8.5,focus)
    local function fit()
        camera.FieldOfView=math.deg(2*math.atan(max(2.91,3.98*window.AbsoluteSize.Y/max(1,window.AbsoluteSize.X))/8.5))
    end
    fit()
    window:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    local root=Instance.new("Folder")
    root.Name,root.Parent="AcePreview",window
    root:SetAttribute("Suit",k.id)
    root:SetAttribute("Royal",not not high)
    root:SetAttribute("Rank",kit.rank)
    local pair={}
    for i=1,2 do
        local p={part=root,preview=true,axis=camera.CFrame.RightVector,spin=i,diameter=high and .895 or .752}
        for _,key in ipairs({"body","ink","glint","spark","tail","tip"}) do
            p[key]=Art.part(root,key,V(.02,.02,.02),C(),k.trim)
        end
        attach(k,p)
        Cards.track(p,{doubleIndex=i})
        pair[i]=p
    end
    local function tick(t)
        local cam=camera.CFrame
        local q=Display.reduce and 0 or t*.268
        for i,p in ipairs(pair) do
            local pt=focus+cam.RightVector*(i==1 and 3.01 or 1.86)+cam.UpVector*((i==1 and .6 or .14)+sin(q*5)*.062)
            local w=p.wake
            w.count=2
            w.samples[1].t,w.samples[1].p=q,pt
            w.samples[2].t,w.samples[2].p=q-.139,pt-cam.RightVector*(i==1 and 1.62 or 1.86)
            ribbon(p,cam,q,.139)
            pose(p,cam,q,pt)
        end
    end
    tick(0)
    return tick
end
task.defer(function()
    -- Prioritise high tier shapes. Each colourway shares its own small suit
    -- glyphs across tiers, never the other outfit's plate or glow texture.
    for _,id in ipairs(order) do
        for _,kit in ipairs(kits) do
            local k=kit.styles[id]
            if not k.high then
                local base=(k.air and pearl or royal).styles[id]
                k.icon=base.icon
            end
            local ok,why=pcall(Art.prepare,k,k.high)
            if not ok then warn("Ace mesh fallback",id,why) end
        end
    end
    for _,id in ipairs(order) do
        for _,kit in ipairs({royal,pearl}) do
            local ok,why=pcall(Art.wake,kit.styles[id])
            if not ok then warn("Ace trail fallback",id,why) end
        end
    end
end)
return Cards
