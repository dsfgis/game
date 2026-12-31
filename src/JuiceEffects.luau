-- Local cosmetic particles. Contact time and velocity come from the existing
-- hit event. Never sample random() here, even during a deterministic replay.
local storage=game:GetService("ReplicatedStorage")
local Display=require(storage:WaitForChild("DisplaySettings"))
local Surface=require(storage:WaitForChild("CourtSurface"))
local Shapes=require(storage:WaitForChild("SprayShapes"))
local Juice={}
local vec,move,turn,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos=math.sin,math.cos
-- Body, flesh, reflected colour, leaf or shell.
local colors={
    fruit={rgb(243,54,72),rgb(255,116,120),rgb(255,211,130),rgb(64,35,38)},
    Pea={rgb(119,192,32),rgb(206,238,60),rgb(244,248,133),rgb(29,116,54)},
    Double={rgb(34,163,76),rgb(135,231,65),rgb(214,249,116),rgb(23,109,68)},
    Melon={rgb(232,49,72),rgb(255,115,93),rgb(255,212,117),rgb(21,118,65)},
    Torch={rgb(201,63,27),rgb(254,146,34),rgb(255,219,90),rgb(149,42,35)},
    Husk={rgb(157,67,28),rgb(234,149,68),rgb(253,220,143),rgb(87,42,29)},
    Nut={rgb(156,77,34),rgb(237,156,61),rgb(255,225,132),rgb(111,53,26)},
    ice={rgb(42,165,226),rgb(114,227,249),rgb(196,249,253),rgb(63,133,202)},
    flame={rgb(239,91,30),rgb(255,154,36),rgb(255,223,98),rgb(183,57,28)},
    blue={rgb(59,117,239),rgb(69,203,251),rgb(173,236,254),rgb(48,66,189)},
    thunder={rgb(131,76,227),rgb(190,125,255),rgb(232,196,255),rgb(85,68,205)}
}
-- Number of large, fine and solid pieces. Short-lived lobes connect the
-- largest drops to the core while they separate.
local tiers={{1,2,1},{2,5,2},{4,9,3},{5,12,5},{7,16,7}}
local scales={.64,.85,1.07,1.19,1.36}
-- Primary lobes separate on different arcs (back, up, side). Vary each
-- arc per hit while keeping clear negative space between the large drops.
local arcs={{12,8.8,-9},{9,-1,6},{5.4,10,-.6},{14.6,2.4,-1.1},{6,-2.9,-7}}
function Juice.level(e,bank,count)
    if e.kind=="finish" then return 5 end
    if e.kind=="contact" then return 1 end
    if e.fruit then
        if not e.direct then return e.chain==3 and 3 or 2 end
        if e.fruit=="giant" or e.chain==3 then return 4 end
        return (e.fruit=="whole" or e.chain==2) and 3 or 2
    end
    if bank>=2 or count==5 then return 4 end
    if bank>0 or count==4 or e.bowling or e.boosted or e.element=="blue" then return 3 end
    return 2
end

-- The drop and any airborne rebound share the same analytic touchdown.
local function position(o,d,t)
    local reach=t*(1-.86*t)+d.kick*(1-math.exp(-22*t))
    return o+d.horizontal*reach+vec(0,t*(d.up-d.gravity*t),0)
end

function Juice.create(scene,root,center,now,e,kind,level,sphere,muted,count,bank,sugar)
    count,bank=count or 0,bank or 0
    local sparse=Display.sparse or not scene.seat
    local dry=kind=="Nut" and not e.fruit
    -- Preserve the projectile palette for elemental attacks and melon throws.
    -- Ordinary hits pick up the material of the plant actually struck.
    local plain=not e.element and not e.fruit and not e.fx
    local coconut=plain and kind=="Husk"
    local palette=sugar or e.fruit and colors.fruit or colors[e.element] or colors[kind] or colors.Pea
    local nx,nz=e.nx or 1,e.ny or 0
    if nx*nx+nz*nz<.0001 then nx,nz=1,0 end
    local back=vec(-nx,0,-nz).Unit
    local side=vec(back.Z,0,-back.X)
    local seed=(e.id or 0)*2.17
    local origin=center+back*.13
    local folder=Instance.new("Folder")
    folder.Name=e.fruit and "FruitSpray" or level==5 and "FinishSpray" or dry and "ShellSpray" or "PeaSpray"
    folder.Parent=root
    local fx={folder=folder,origin=origin,palette=palette,dry=dry,level=level,
        particles={},duration=0,cost=0}
    local limit=sparse and 32 or 96
    if level<5 then limit=limit-(sparse and 10 or 25) end
    -- Leave capacity for the last connected pea even if all arrive together.
    if count>0 and count<5 and level<5 then limit=limit-(sparse and 7 or 18) end
    -- GardenFX owns the break-up of shells and flames. Keep their damage
    -- labels and recoil without mixing a second plant-coloured splash into them.
    local custom=e.fx=="Husk" or e.fx=="Shard" or e.fx=="Flare" or e.fx=="Wyrm" or e.fx=="DragonBurst"
    local budget=(custom or e.dot) and 0 or math.max(0,limit-(scene.juiceLoad or 0))
    local function blob(name,color)
        fx.cost=fx.cost+1
        local p=not sparse and Shapes.clone(name)
        if p then
            p.Name,p.Color,p.Parent=name,color,folder
        else
            p=sphere(folder,name,vec(.1,.1,.1),color)
        end
        p.CFrame=move(origin)
        p.Transparency=1
        return p
    end
    local scale=scales[level]*(kind=="Double" and 1.09 or 1)
    local rhythm=math.max(0,count-1)
    scale=scale*(1+.042*rhythm+.025*math.min(3,bank))
    fx.scale=scale
    if level>1 and not dry and not coconut and not muted and budget>=4 then
        fx.glint=blob("JuiceFlash",palette[3])
    end
    local counts=tiers[level]
    local factor=sparse and .5 or 1
    if muted and level<4 then factor=factor*.72 end
    -- Element samples already carry their own ice chips or embers.
    if level~=5 and e.element and e.element~="thunder" then factor=factor*.7 end
    local large=math.ceil(counts[1]*factor)
    local solids=math.ceil(counts[3]*factor)
    local total=math.min(budget-fx.cost,large+solids+math.ceil(counts[2]*factor))
    local extra=budget-fx.cost-total
    local floor=scene.field.y-.078
    local spread=level==5 and 1.57 or (.91+.046*rhythm+.04*bank)
    for i=1,total do
        local big=i<=large
        local chip=not big and i<=large+solids
        local a=i*2.4+.32*sin(seed+i)
        local r=sin(seed+4.82*i)
        local w=cos(seed*.7+2.86*i)
        local up=3.2+11.8*sin(a+seed)
        local speed=13.4+8.5*w
        local lateral=14.3*cos(a+seed)
        if level==5 then
            -- Two offset crowns: pulp and fine beads escape between the
            -- heavy lobes, rather than following identical radial spokes.
            local ring=big and i*2*math.pi/large+.24*seed or a
            speed=(big and 10.2 or 13.6)*cos(ring)+2.7
            lateral=(big and 7.6 or 10.4)*sin(ring)
            up=big and 6.8+3.4*r or 3.5+10*w
        elseif big then
            local arc=arcs[i]
            speed,up,lateral=arc[1]+r,arc[2]+.92*w,arc[3]+1.3*r
        end
        if level==1 then
            speed=(i%2==0 and 1 or -1)*speed*.53
            up=up*.69
        end
        if level~=5 and not big then
            -- Keep the spray on the struck side. Slower mist frames the
            -- point of contact as the heavier pieces climb away.
            speed=speed*(i%4==0 and .31 or .77)
            lateral=lateral*(chip and .72 or .84)
            if chip then up=6.8+5.6*r end
        end
        local h=(back*speed+side*(lateral*spread))*(.66+.31*scale)
        if big and level>=3 and level~=5 then h=h*1.12 end
        local diameter=scale*(big and (.394+.092*w) or chip and .26+.054*r or .111+.056*r)
        local shade=big and (i%2==0 and 1 or 2) or chip and (i%2==0 and 4 or 2) or i%3+1
        local name=big and "JuiceDrop" or chip and (i%2==0 and "LeafBit" or "Pulp") or "JuiceBead"
        if coconut then
            -- Coconut flesh breaks into pale pieces with a rind on one side.
            name=i%3==1 and "KernelBit" or "ShellFlake"
            diameter=diameter*(big and .92 or .81)
            shade=i%3==1 and 3 or i%2==0 and 4 or 1
        elseif plain and kind=="Torch" and chip then
            name,shade="LeafBit",i%2==0 and 4 or 2
        elseif plain and kind=="Melon" and chip then
            name,shade="LeafBit",4
        elseif dry then
            name=i%3==0 and "KernelBit" or "ShellFlake"
            diameter=diameter*.76
            shade=i%3==0 and 3 or i%2==0 and 4 or 2
        end
        local d={p=blob(name,palette[shade]),leaf=name=="LeafBit",flake=name=="ShellFlake",horizontal=h,up=up,gravity=(big and level>=3 and 51 or 47)+4*r,kick=level==1 and .014 or big and .069 or .077,
            diameter=diameter,angle=a,big=big,chip=chip or dry or coconut,
            start=big and .023+.003*(i%3) or .036+.009*(i%4)}
        if level==5 then
            d.start=big and .008+.004*(i%3) or .061+.012*(i%4)
        end
        local height=math.max(.01,origin.Y-floor)
        -- Thin leaf fragments linger and turn in the updraft. Dry shell
        -- flakes drop more decisively. Keep the drop pool and hit time fixed.
        if d.leaf then
            d.gravity=d.gravity*.78
            d.diameter=d.diameter*1.14
        elseif d.flake then
            d.gravity=d.gravity*1.09
            d.diameter=d.diameter*1.11
        end
        d.land=(up+math.sqrt(up*up+4*d.gravity*height))/(2*d.gravity)
        if big and not dry and not coconut then
            if extra>0 and level>1 and (not sparse or i==1) then
                d.lobe=blob("PulpLobe",palette[shade])
                d.pinch=.048+.017*(i%3)
                d.split=side*((i%2==0 and 1 or -1)*(3.3+.86*w))+vec(0,1.6+.7*r,0)-h*.28
                -- The daughter starts behind the parent, then takes a
                -- slower, slightly higher arc. Both vanish by touchdown.
                d.splitLife=math.min(.163,d.land-d.pinch)
                extra=extra-1
            end
            if extra>0 and not sparse then
                d.shine=blob("DropGlint",palette[3])
                extra=extra-1
            end
            if level>=3 and i<=2 and not sparse then
                local pos=position(origin,d,d.land)
                Surface.rebound(scene,now+d.start+d.land,pos,math.atan2(h.Z,h.X),palette[2],diameter*1.92)
            end
        end
        d.life=math.min(.539-d.start,d.land+(d.chip and .103 or 0))
        if not big and not d.chip then d.life=math.min(d.life,.213+.061*w) end
        fx.duration=math.max(fx.duration,d.start+d.life)
        fx.particles[i]=d
    end
    scene.juiceLoad=(scene.juiceLoad or 0)+fx.cost
    return fx
end

function Juice.release(scene,fx)
    scene.juiceLoad=scene.juiceLoad-fx.cost
    fx.folder:Destroy()
end

local function rise(t)
    t=math.max(0,math.min(1,t))
    return t*t*(3-2*t)
end

function Juice.draw(fx,pop,age,peak)
    local o,c=fx.origin,fx.palette
    local swell=rise(age/.038)
    local w=fx.scale*(.94+.13*swell)
    pop.Size=vec(w,w*(1+.13*swell),fx.scale*(.89-.25*swell))
    pop.Color=c[1]:Lerp(c[2],.77*swell)
    pop.Transparency=1-(fx.dry and .42 or .94)*peak*(1-rise((age-.037)/.094))
    if fx.glint then
        local g=fx.glint
        g.Size=vec(.35,.24,.18)*w
        g.CFrame=pop.CFrame*move(-w*.18,w*.22,-pop.Size.Z*.41)
        g.Transparency=1-.74*peak*(1-rise(age/.079))
    end
    local camera=workspace.CurrentCamera
    local face=camera and camera.CFrame.Rotation or turn(0,0,0)
    for _,d in ipairs(fx.particles) do
        local t=age-d.start
        local p=d.p
        if t<0 or t>=d.life then
            p.Transparency=1
            if d.shine then d.shine.Transparency=1 end
            if d.lobe then d.lobe.Transparency=1 end
        else
            local u=t/d.life
            local pos=position(o,d,math.min(t,d.land))
            local diameter=d.diameter*(1-(d.big and .27 or .53)*u*u)*(1-.45*rise((u-.75)/.25))
            local vel
            if d.chip then
                if t>d.land then
                    local bounce=(t-d.land)/(d.life-d.land)
                    pos=pos+d.horizontal*(.018*bounce)+vec(0,.65*bounce*(1-bounce),0)
                end
                p.Size=(d.leaf and vec(.99,.34,1.43) or d.flake and vec(1.15,.53,.98) or vec(1,.76,.87))*diameter
                p.CFrame=move(pos)*turn(t*13,d.angle+t*8,d.angle+11*t)
            else
                vel=d.horizontal*(1-1.72*t+d.kick*22*math.exp(-22*t))+vec(0,d.up-2*d.gravity*t,0)
                local vertical=d.up-2*d.gravity*t
                local stretch=d.big and 1.025+.49*(1-rise(t/.12))+.34*rise(-vertical/18)
                    or 1+.26*(1-u)^2+.12*u^3
                local radius=diameter/math.sqrt(stretch)
                p.Size=vec(radius,radius,radius*stretch)
                p.CFrame=CFrame.lookAt(pos,pos+vel)
                if d.lobe then
                    local pinch=rise(t/d.pinch)
                    local age2=math.max(0,t-d.pinch)
                    local f=age2/d.splitLife
                    local width=(1-pinch)*.56*fx.scale+pinch*diameter*(.52-.22*f)
                    if f<1 then
                        local tip=pos-vel.Unit*(diameter*(.23+.31*pinch))
                        local child=tip+d.split*age2
                        d.lobe.Size=vec(width,width,width*(1+.30*(1-pinch)))
                        d.lobe.CFrame=CFrame.lookAt(child,child+vel+d.split)
                        d.lobe.Transparency=.07+.93*rise((f-.59)/.41)
                    else d.lobe.Transparency=1 end
                end
            end
            local clear=d.chip and .032 or d.big and .118 or .067
            p.Transparency=clear+(1-clear)*(d.big and rise((u-.88)/.12) or u^3)
            if d.shine then
                d.shine.Size=vec(.29,.155,.11)*diameter
                d.shine.CFrame=move(pos+vel.Unit*(.11*diameter))*face*move(-.155*diameter,.18*diameter,.397*diameter)*turn(0,0,.62)
                d.shine.Transparency=1-(1-p.Transparency)*.91*math.min(1,Display.peak)
            end
        end
    end
end
return Juice
