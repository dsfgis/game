-- Client-only turf and impact marks. All ages are measured from visible contact,
-- including short flights that did not survive an entire network snapshot.
local storage=game:GetService("ReplicatedStorage")
local Combat=require(storage:WaitForChild("Combat"))
local Display=require(storage:WaitForChild("DisplaySettings"))
local Shapes=require(storage:WaitForChild("SprayShapes"))
local Surface={}
local vec,rgb,move,turn=Vector3.new,Color3.fromRGB,CFrame.new,CFrame.Angles
local pi=math.pi
local grass,leaf,sprout=rgb(49,115,45),rgb(109,178,46),rgb(198,223,89)
local honey=rgb(255,217,79)
local function sparse(s) return Display.sparse or not s.seat end
local function inside(f,x,z,margin)
    return math.abs(x-f.x)<Combat.width*f.scale*.5-margin and math.abs(z-f.z)<Combat.height*f.scale*.5-margin
end

-- Use the existing folded leaf surface. Only the local player's court runs
-- this layer. Its lifetime is exactly that of the court's client folder.
local tufts=36
local tones={rgb(42,129,71),rgb(93,172,70),rgb(141,198,74)}
local function sproutAt(s,plot,i)
    local field=s.field
    local a,b=Combat.width*field.scale*.5,Combat.height*field.scale*.5
    local edge=i<=28
    local side=(i-1)%4
    local along=((math.floor((i-1)/4)+.52+.24*math.sin(i*7.03))/7)*2-1
    local inset=.65+.71*(.5+.5*math.sin(2.31*i))
    local x,z
    if not edge then
        -- Leave the centre, spawn marks and the firing lanes clear.
        x=(side<2 and -1 or 1)*a*(i<=32 and .36 or .71)
        z=(side%2==0 and -1 or 1)*b*(.52+.129*math.sin(i*3.59))
    elseif side<2 then
        x,z=along*a,(b-inset)*(side==0 and -1 or 1)
    else
        x,z=(a-inset)*(side==2 and -1 or 1),along*b
    end
    x,z=field.x+x,field.z+z
    local origin=move(x,field.y-.145,z)
    local patch={x=x,z=z,phase=i*1.17,load=0,blades={}}
    local height=(edge and .435 or .254)*(.93+.17*math.cos(i*5.31))
    for j=-1,1 do
        local p=Shapes.clone("LeafBit")
        if not p then return false end
        local length=height*(j==0 and 1.15 or .86+.08*j)
        local root=origin*turn(0,i*2.4+.88*j,0)
        local angle=(j==0 and .91 or .602)+.17*math.sin(i+2*j)
        local seat=move(0,0,-length*.46)
        p.Name,p.Color,p.Material="LawnBlade",tones[2+j],Enum.Material.Plaster
        p:SetAttribute("Profile",nil)
        p.Size=vec(length*.48,length*.19,length)
        p.CFrame=root*turn(angle,0,0)*seat
        p.Parent=plot.root
        patch.blades[#patch.blades+1]={part=p,root=root,seat=seat,angle=angle}
    end
    plot[i]=patch
    return true
end

local function tend(s,t)
    local plot=s.tufts
    if sparse(s) or not s.actors or not s.field then
        if plot then plot.root:Destroy() s.tufts=nil end
        return
    end
    if not plot then
        if t<(s.nextSprout or 0) then return end
        plot={root=Instance.new("Folder"),time=t-.04}
        plot.root.Name,plot.root.Parent="LivingTurf",s.root
        s.tufts=plot
    end
    local dt=t-plot.time
    if dt<.039 then return end
    plot.time=t
    for i=#plot+1,math.min(tufts,#plot+4) do
        if not sproutAt(s,plot,i) then
            -- The optional mesh cache may still be warming up.
            plot.root:Destroy()
            s.tufts,s.nextSprout=nil,t+1.5
            return
        end
    end
    local calm=Display.reduce
    if calm and plot.still then return end
    plot.still=calm and #plot==tufts
    local wave=s.turfWave
    local age=wave and t-wave.at or 1
    if age>.48 then s.turfWave=nil wave=nil end
    for _,patch in ipairs(plot) do
        local load=0
        if not calm then
            for _,actor in ipairs(s.actors) do
                local p=actor.now
                if p then
                    local d=(p.X-patch.x)^2+(p.Z-patch.z)^2
                    load=math.max(load,1-d/3.65)
                end
            end
            if wave then
                local d=math.sqrt((patch.x-wave.x)^2+(patch.z-wave.z)^2)
                load=math.max(load,math.max(0,1-math.abs(d-age*13)/1.68)*(1-age/.48))
            end
        end
        patch.load=calm and 0 or math.max(load,patch.load*math.exp(-dt*7))
        local phase=1.97*t+.45*patch.x+.29*patch.z
        local wind=calm and 0 or .088*math.sin(phase)+.037*math.sin(phase*1.72+patch.phase)
        for _,blade in ipairs(patch.blades) do
            local tilt=blade.angle*(1-.82*patch.load)+wind
            blade.part.CFrame=blade.root*turn(tilt,0,wind*.54)*blade.seat
        end
    end
end

-- A pool per court, with separate slots for splashes and travel so a long roll
-- cannot crowd out a hit. The parent is destroyed with the court generation.
local function mark(s,name,t,span,cf,size,tint,opacity,shape)
    if not s.surface then
        local root=Instance.new("Folder")
        root.Name,root.Parent="TurfMotion",s.root
        s.surface={root=root,items={},free={}}
    end
    local fx=s.surface
    local limit=sparse(s) and 34 or 94
    if #fx.items>=limit or (name=="RollPrint" or name=="StepPrint") and #fx.items>limit*.70 then return end
    local kind=shape or "oval"
    local pool=fx.free[kind]
    if not pool then pool={} fx.free[kind]=pool end
    local p=table.remove(pool)
    if not p then
        p=Instance.new("Part")
        p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
        p.Material=Enum.Material.SmoothPlastic
        if kind=="oval" then
            local mesh=Instance.new("SpecialMesh")
            mesh.MeshType=Enum.MeshType.Sphere
            mesh.Parent=p
        end
    end
    p.Name,p.Size,p.Color,p.CFrame,p.Transparency=name,size,tint,cf,1
    p.Parent=fx.root
    local m={part=p,at=t,span=span,cf=cf,size=size,alpha=opacity,pool=pool}
    fx.items[#fx.items+1]=m
    return m
end

local function blades(s,t,pos,direction,force,radial)
    local n=radial and 8 or 5
    if sparse(s) then n=radial and 4 or 2 end
    for i=1,n do
        local theta=direction+(radial and i*2.4+.19*math.sin(i*1.21) or (i/(n+1)-.5)*2.35)
        local length=(radial and 1.94 or 1.1)*force*(.89+.24*math.sin(i*2.8))
        local pivot=move(pos)*turn(0,-theta,0)
        local endpoint=pivot*move(length,0,0)
        if inside(s.field,endpoint.X,endpoint.Z,.19) then
            local m=mark(s,"GrassFan",t+(radial and .042+.009*(i%4) or 0),.275+.027*(i%3),pivot,
                vec(.32+.075*(i%3),.085,.195),i%2==0 and sprout or leaf,.84)
            if m then m.travel,m.height=length,(.39+.103*(i%4))*force end
            if radial and not sparse(s) and i%2==0 then
                local stem=mark(s,"BentGrass",t+.012,.39,pivot*move(length*.82,-.079,0),
                    vec(.39,.094,.185),leaf,.84)
                if stem then stem.bend=true end
            end
        end
    end
end

-- Distance sampling keeps the ground trail equally spaced at 30, 60 and 120 Hz.
function Surface.travel(s,u,now)
    local r=u.rig
    if u.finished or not r or not r.distance or r.moved~=now or not r.dirX then return end
    local rush=u.bowling
    local roll=u.kind=="Nut"
    local spacing=(rush and 1.32 or roll and 1.52 or 2.46)*(sparse(s) and 1.55 or 1)
    local yaw=math.atan2(r.dirZ,r.dirX)
    if rush and not r.trailRush then
        r.nextStamp=r.distance
        blades(s,now,u.now,yaw+pi,1.19,false)
    end
    r.trailRush=rush
    local delta=r.distance-(r.nextStamp or spacing)
    if delta>=0 then
        r.nextStamp=r.distance+spacing-math.min(delta,spacing*.75)
        local cf=move(u.now.X,s.field.y-.103,u.now.Z)*turn(0,-yaw,0)*move(-.48,0,0)
        if inside(s.field,cf.X,cf.Z,roll and 1 or .58) then
            if roll then
                mark(s,"RollPrint",now,rush and 1.25 or .89,cf,vec(rush and 2.22 or 1.85,.022,rush and 1.36 or 1.06),grass,rush and .31 or .19)
            elseif not sparse(s) then
                mark(s,"StepPrint",now,.37,cf,vec(1.03,.021,.64),grass,.155)
            end
        end
    end
    if r.lastYaw and math.cos(r.lastYaw-yaw)<.43 and now-(u.wallAt or -1)>.09 and now-(r.pivotAt or -1)>.16 then
        blades(s,now,u.now,yaw+pi,.78,false)
        r.pivotAt=now
    end
    r.lastYaw=yaw
    if rush and now>=(r.nextStreak or 0) then
        r.nextStreak=now+(sparse(s) and .145 or .078)
        local pivot=move(u.now)*turn(0,-yaw,0)
        for side=-1,1,2 do
            local line=pivot*move(-.55,.93+side*.23,side*.92)
            local streak=mark(s,"RollSpeed",now,.119,line,vec(1.85,.075,.066),side==1 and honey or sprout,.65)
            if streak then streak.streak=true end
        end
        if not sparse(s) then
            mark(s,"RollEcho",now,.116,pivot*move(-.38,1.15,0),vec(2.07,2.27,1.82),rgb(196,132,56),.145)
        end
    end
end

-- Follow the exact wall normal. Bend a short strip of edging, never the physical rail.
function Surface.wall(s,e,u,t)
    if not s.field or not e.x or not e.y or t-(u.wallAt or -1)<.095 then return end
    u.wallAt=t
    local x,z=Combat.toWorld(s.field,e.x,e.y)
    local yaw=math.atan2(e.ny or 0,e.nx or 1)
    local strength=math.min(1,e.force or .45)
    local pivot=move(x,s.field.y,z)*turn(0,-yaw,0)
    blades(s,t,pivot.Position,yaw,.68+.5*strength,false)
    local edge=pivot*move(-Combat.radius*s.field.scale,.035,0)
    local m=mark(s,"RimPulse",t,.19,edge,vec(.115,.11,1.9+strength),honey,.73,"edge")
    if m then m.wall=true end
end

-- A heavy drop can kick up two short-lived beads. Never project liquid or
-- elemental decals onto the turf. Keep the bead centres above the grass.
function Surface.rebound(s,at,point,yaw,tint,size)
    if sparse(s) or not inside(s.field,point.X,point.Z,size*.86) then return end
    local pivot=move(point.X,s.field.y+.023,point.Z)*turn(0,-yaw,0)
    for i=-1,1,2 do
        local m=mark(s,"SplashBack",at,.14+.02*i,pivot*turn(0,.95*i,0),vec(.13,.155,.13)*size,tint,.93)
        if m then m.travel,m.height=.47*size,(.24+.05*i)*size end
    end
end

-- Brief kick behind the feet and airborne beads at the mouth. Both use
-- the existing bounded court pool and never become decals on the grass.
function Surface.launch(s,u,e,t)
    if not s.field or not s.root or not s.seat or not u.now or Display.reduce then return end
    if e.burst and e.burst~=1 and e.burst~=5 then return end
    local yaw=math.atan2(e.ny or 0,e.nx or 1)
    local golden=e.squad==Combat.peaSquad.count
    local heavy=golden or e.doubleIndex==2 or e.burst==5 or e.kind=="bowl" or e.fruit=="giant"
    local foot=vec(u.now.X,s.field.y+.06,u.now.Z)
    if not e.index or e.index==1 then
        blades(s,t,foot,yaw+pi,heavy and .91 or .57,false)
    end
    if e.kind~="fire" or not e.x or not e.y then return end
    local x,z=Combat.toWorld(s.field,e.x,e.y)
    local tint=golden and honey or e.element=="ice" and rgb(124,216,242) or e.element=="flame" and honey
        or e.element=="blue" and rgb(106,181,242) or sprout
    if u.aceKit and e.drone then tint=u.aceKit.crest.style(u.aceKit,e.drone).lime end
    local n=sparse(s) and 2 or heavy and 5 or 3
    for i=1,n do
        local side=i/(n+1)-.5
        local cf=move(x,s.field.y+2.50+.08*(i%2),z)*turn(0,-yaw+side*1.64,0)
        local r=.098+.037*(i%3)
        local m=mark(s,"MuzzleBead",t,.115+.012*i,cf,vec(r*1.28,r,r),tint,.85)
        if m then m.travel,m.height=.78+.12*i,.12+(i%3)*.14 end
    end
end
function Surface.hit(s,e,t,bank,count,first)
    if not s.field or not e.x or not e.y then return end
    local x,z=Combat.toWorld(s.field,e.x,e.y)
    local base=vec(x,s.field.y,z)
    local yaw=math.atan2(e.ny or 0,e.nx or 1)
    local slam=e.kind=="finish" or e.squad==Combat.peaSquad.count or e.bowling or e.fruit=="giant" and e.direct
    local major=slam or e.fruit=="whole" and e.direct or bank>0 or count==5 or e.boosted or e.element=="blue"
    if major and (first or slam or count==5 or bank>=2) and t-(s.grassWaveAt or -1)>.102 then
        s.grassWaveAt=t
        if not sparse(s) and not Display.reduce then s.turfWave={at=t,x=x,z=z} end
        blades(s,t,base,yaw,slam and 1.36 or .97,true)
    end
end

function Surface.draw(s,t)
    tend(s,t)
    local fx=s.surface
    if not fx then return end
    for i=#fx.items,1,-1 do
        local m=fx.items[i]
        local p=m.part
        local a=(t-m.at)/m.span
        if a>=1 then
            p.Transparency=1
            p.Name="IdleMark"
            m.pool[#m.pool+1]=p
            fx.items[i]=fx.items[#fx.items]
            fx.items[#fx.items]=nil
        elseif a>=0 then
            local alpha=m.alpha*(1-a*a)
            if m.bend then
                local tilt=.84-.72*math.sin(math.pi*a^.54)
                p.CFrame=m.cf*turn(0,0,tilt)*move(m.size.X*.46,0,0)
            elseif m.travel then
                p.CFrame=m.cf*move(m.travel*(.23+.77*a),m.height*4*a*(1-a),0)*turn(0,.21,.35+3.6*a)
            elseif m.streak then
                p.CFrame=m.cf*move(-a*.91,0,0)
                p.Size=vec(m.size.X*(1-a*.91),.071,.067)
                alpha=alpha*Display.trail
            elseif m.wall then
                p.CFrame=m.cf*move(.21*math.sin(a*pi*2)*(1-a),0,0)
                alpha=alpha*Display.trail
            else
                alpha=alpha*(1-a)
            end
            p.Transparency=1-alpha
        end
    end
end
return Surface
