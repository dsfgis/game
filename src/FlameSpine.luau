-- One deforming skin for each blue serpent. Only the render path is sampled.
-- The authoritative trail, head, hit volumes and dive clock never move here.
local assets=game:GetService("AssetService")
local Stroke=require(game:GetService("ReplicatedStorage"):WaitForChild("AceLight"))
local Flight=require(game:GetService("ReplicatedStorage"):WaitForChild("CitronFlight"))
local Display=require(game:GetService("ReplicatedStorage"):WaitForChild("DisplaySettings"))
local V,F,rgb=Vector3.new,CFrame.new,Color3.fromRGB
local cos,sin,pi,min,max=math.cos,math.sin,math.pi,math.min,math.max
local Spine={}
-- Traversed from the top to the near flank, under the belly and back.
-- The deep folds between the five main tongues are actual recesses.
-- Columns are height, lateral offset, colour and optional burning edge.
local section={
    {1.19,0,0x65eeff,true},{.583,.186,0x1043ce},{.824,.551,0x26c8ff},
    {.391,.496,0x1d229e},{.438,.969,0x22b4ff,true},{.119,.661,0x123eb5},
    {-.096,1.013,0x276bfa},{-.265,.573,0x3522a7},{-.511,.693,0x08aeff,true},
    {-.354,.19,0x124cd4},{-.609,.017,0x479dff},{-.342,-.23,0x1930a1},
    {-.484,-.608,0x29caff,true},{-.277,-.549,0x1739c5},{-.107,-.943,0x2963fb},
    {.125,-.681,0x29199a},{.407,-1.014,0x28baff,true},{.431,-.482,0x182dc1},
    {.794,-.492,0x289aff},{.608,-.201,0x1a5ee4},
}
local sides,sub=#section,3
local white=rgb(213,255,255)
local arcSteps=8
-- A single shared, feathered edge for the hot gas just outside the solid
-- ridges. The moving 3D skin supplies all of the positions and tangents.
local mist,requested
local function paintMist()
    local w,h=144,72
    local image=assert(assets:CreateEditableImage({Size=Vector2.new(w,h)}))
    local pixels=buffer.create(w*h*4)
    local abs,exp=math.abs,math.exp
    for x=0,w-1 do
        local u=1-(x+.5)/w
        local tip=sin(pi*u)^.65
        local curl=u*(.24*sin(8*u)+.082*cos(14*u)-.22)
        local width=.025+.32*(1-u)*tip
        for y=0,h-1 do
            local v=2*(y+.5)/h-1
            local offset=v-curl-.047*sin(19*u+v*5)*tip
            local core=exp(-.76*(offset/width)^2)
            local split=exp(-((offset+.38*tip+.087*sin(13*u))/(width*.52))^2)
            local lip=exp(-abs(offset-width*.57)*26)
            local power=tip*(.73*core+.53*split+.34*lip)
            local alpha=min(1,power+.24*tip*exp(-4.7*offset*offset))*min(1,(1-abs(v))*8)
            local hot=min(1,core*.77+lip*.46+split*.39)
            local at=(y*w+x)*4
            buffer.writeu8(pixels,at,12+196*hot^2)
            buffer.writeu8(pixels,at+1,77+177*hot)
            buffer.writeu8(pixels,at+2,255)
            buffer.writeu8(pixels,at+3,255*alpha)
        end
    end
    image:WritePixelsBuffer(Vector2.zero,Vector2.new(w,h),pixels)
    mist={image=image,content=Content.fromObject(image)}
end

local function veil(rig,t,fold,light)
    local camera=workspace.CurrentCamera
    if light or Display.peak<=0 or Display.reduce or not camera then
        for _,v in ipairs(rig.veils or {}) do Flight.glow(v.sprite,1,1,0,0) end
        return
    end
    if not requested then
        requested=true
        task.defer(function() pcall(paintMist) end)
    end
    if not mist then return end
    local rows=rig.rows
    rig.veils=rig.veils or {}
    for i=1,6 do
        local v=rig.veils[i]
        if not v then
            local knot=Instance.new("Attachment")
            knot.Name,knot.Parent="FlameLip",rig.shell
            local image=Flight.sprite(knot,"Mist","FlameVeil",1)
            if image then image.face.ImageContent=mist.content end
            v={sprite=image,knot=knot}
            rig.veils[i]=v
        end
        local j=i*5-2
        local row=rows[j]
        local phase=t*(6.14+.64*cos(i))-j*.47
        local side=i%2==1 and 1 or -1
        local rim=row.side*(side*(.86+.16*sin(phase)))+row.up*(.73+.12*cos(phase))
        v.knot.Position=row.mid+rim*row.radius
        local axis=camera.CFrame:VectorToObjectSpace(rows[j-2].mid-rows[j+2].mid)
        local flat=math.sqrt(axis.X^2+axis.Y^2)/max(.01,axis.Magnitude)
        local angle=math.atan2(axis.Y,axis.X)+.117*sin(phase)*side
        local size=row.radius*(1-.29*fold)
        local weight=min(1,Display.peak)*(.56+.11*sin(phase-.7)+.27*row.heat)*min(1,flat*2)
        Flight.glow(v.sprite,size*(3.82+.58*cos(phase))*flat,size*(2.37+.51*sin(phase)),angle,
            size>.04 and weight or 0)
    end
end
-- Stagger the roots on both flanks. A third, shorter row rolls over
-- the crest. Each tongue has a thin closed triangular cross section.
local function addPlumes(mesh,rows,triangle)
    local plumes={}
    local function tongue(first,last,angle,seed)
        local item={angle=angle,seed=seed,first=first,reach=last-first}
        plumes[#plumes+1]=item
        for j=0,arcSteps do
            local u=j/arcSteps
            local x=first+(last-first)*u
            local knots={u=u,bell=sin(pi*u)^.76*(1-.49*u)}
            item[j]=knots
            for k=1,3 do
                local ink=k==1 and rgb(80,239,255) or k==2 and rgb(44,31,184) or rgb(6,110,255)
                knots[k]={id=mesh:AddVertex(V((.5-x/#rows)*20,.33+.16*cos(k*2.094),.19*sin(k*2.094))),
                    normal=mesh:AddNormal(Vector3.yAxis),color=mesh:AddColor(ink,1),ink=ink}
            end
            if j>0 then
                local prev=item[j-1]
                for k=1,3 do
                    local b=k%3+1
                    triangle(prev[k],knots[k],prev[b])
                    triangle(prev[b],knots[k],knots[b])
                end
            end
        end
    end
    for j=0,11 do
        local root=1.6+j*2.28
        local side=j%2==0 and 1 or -1
        tongue(root,root+5.19+1.3*cos(j*2.4),side*(1.121+.32*sin(j*1.71)),j*2.4)
    end
    for j=0,3 do
        local root=3.3+6.8*j
        tongue(root,root+4.87,.28*cos(2.7*j),j*1.83+.95)
    end
    return plumes
end
local function planar(row,k)
    return row[(k-1)%sides+1]
end
local function release(rig)
    rig.closed=true
    if rig.shell then rig.shell:Destroy() rig.shell=nil end
    if rig.mesh then rig.mesh:Destroy() rig.mesh=nil end
    if rig.strip then rig.strip.part:Destroy() rig.strip=nil end
end

-- Cross sections share vertices and normals all the way around the bend.
-- The flutes and the narrow streaks under the crest run along the body.
local function build(rig)
    local mesh,shell
    local ok,reason=pcall(function()
        mesh=assert(assets:CreateEditableMesh(),"mesh budget")
        local function triangle(a,b,c)
            local f=mesh:AddTriangle(a.id,b.id,c.id)
            mesh:SetFaceNormals(f,{a.normal,b.normal,c.normal})
            mesh:SetFaceColors(f,{a.color,b.color,c.color})
        end
        local rows={}
        local n=rig.links*sub
        for j=0,n do
            local row={}
            rows[j]=row
            local f=j/n
            for k,key in ipairs(section) do
                local y,z=key[1],key[2]
                local code=key[3]
                local ink=rgb(math.floor(code/65536),math.floor(code/256)%256,code%256)
                local current=.5+.5*cos(.69*k+f*9.6)
                local c=ink:Lerp(rgb(64,24,171),.33*f^2+.092*current)
                row[k]={id=mesh:AddVertex(V((.5-f)*20,y,z)),normal=mesh:AddNormal(V(0,y,z).Unit),
                    color=mesh:AddColor(c,1),base=c,hot=key[4],y=y,z=z,
                    wave=cos(2*pi*(k-1)/sides),shear=sin(2*pi*(k-1)/sides)}
            end
            if j>0 then
                local prev=rows[j-1]
                for k=1,sides do
                    local next=k%sides+1
                    triangle(prev[k],row[k],prev[next])
                    triangle(prev[next],row[k],row[next])
                end
            end
        end
        local plumes=addPlumes(mesh,rows,triangle)
        shell=assets:CreateMeshPartAsync(Content.fromObject(mesh))
        if rig.closed or not rig.root.Parent then return end
        shell.Name,shell.Transparency="AzureFlameSpine",1
        shell.Anchored,shell.CanCollide,shell.CanTouch,shell.CanQuery,shell.CastShadow=true,false,false,false,false
        shell.Material=Enum.Material.SmoothPlastic
        shell.Parent=rig.root
        rig.mesh,rig.shell,rig.rows,rig.plumes=mesh,shell,rows,plumes
    end)
    if not rig.shell then
        if shell then shell:Destroy() end
        if mesh then mesh:Destroy() end
        if not ok and not rig.closed then warn("Serpent using curved flame ribbons",reason) end
    end
end

local function sample(path,links,j)
    local i=min(links-1,math.floor(j))
    local t=j-i
    local b,c=path[i],path[i+1]
    local a,d=path[i-1] or b*2-c,path[i+2] or c*2-b
    local v,w,x=c-a,2*a-5*b+4*c-d,3*(b-c)+d-a
    return b+(v+(w+x*t)*t)*(.5*t),v+(w*2+x*(3*t))*t
end

-- Reuse the cubic strokes on clients without editable surfaces, during
-- loading, and on distant courts. Even the first frame has a continuous core.
local function ribbon(rig,path,width,t)
    local q=rig.strip
    local n=rig.links
    if not q then
        q=Stroke.arc(rig.root,"AzureFireStream",n,rgb(15,62,203),rgb(0,148,255),false)
        Stroke.filament(q,rgb(104,229,255))
        rig.strip=q
    end
    for j=0,n do q.path[n-j]=path[j] end
    Stroke.trace(q,1,.99,t*4,true)
    local last=0
    for j=1,n do
        local w=j==n and 0 or width(n-j)*1.83
        local s=q[j]
        s.line.Width0,s.line.Width1=last,w
        s.wire.Width0,s.wire.Width1=last*.19,w*.19
        last=w
    end
end

-- The stream bends with the same transported frames as the core. Its hot lip
-- peels away, curls inward and then escapes at a different rate on each side.
local function fireEdges(rig,t,level,fold,charge,paint)
    local mesh,rows=rig.mesh,rig.rows
    local air=(1-.57*fold)*(.77+.055*level+.19*charge)
    for _,strand in ipairs(rig.plumes) do
        local seed=strand.seed
        local phase=t*(6.41+1.21*sin(seed))-seed
        local reach=strand.reach*(.91+.088*sin(phase*.74))
        local angle=strand.angle+.143*cos(phase*.51)
        local swell=.81+.19*cos(phase)
        for j=0,arcSteps do
            local knot=strand[j]
            local u=knot.u
            local x=strand.first+reach*u
            local k=min(#rows-1,math.floor(x))
            local a,b=rows[k],rows[k+1]
            local f=x-k
            local r=a.radius+(b.radius-a.radius)*f
            local y,z=a.up:Lerp(b.up,f),a.side:Lerp(b.side,f)
            local twist=angle+u*(.276*sin(phase-6.84*u)+.093*sin(2*phase-11*u))
            local radial=y*cos(twist)+z*sin(twist)
            local lateral=z*cos(twist)-y*sin(twist)
            local lift=u*(1.33+.32*sin(phase-7.73*u)+.31*cos(phase-3.83*u))
            local span=air*swell*(1-.59*max(0,radial:Dot(a.bend)))
            local root=a.mid:Lerp(b.mid,f)
            local pos=root+radial*(r*(.641+span*lift))+y*(r*span*u*u*.42)
            local w=r*knot.bell*(.48+.12*cos(phase*1.29-10*u))*span
            local hot,lip,base=knot[1],knot[2],knot[3]
            mesh:SetPosition(hot.id,pos+radial*(w*.39))
            mesh:SetPosition(lip.id,pos+(lateral-radial*.33)*w)
            mesh:SetPosition(base.id,pos-(lateral+radial*.48)*w)
            mesh:SetNormal(hot.normal,radial)
            mesh:SetNormal(lip.normal,lateral)
            mesh:SetNormal(base.normal,-lateral)
            if paint then
                local flow=(.5+.5*cos(phase-5.7*u))^2
                local glow=min(1,.16+.59*flow+.6*a.heat+.26*charge)
                mesh:SetColor(hot.color,hot.ink:Lerp(white,glow))
                mesh:SetColor(base.color,base.ink:Lerp(hot.ink,glow*(1-u*.53)))
            end
        end
    end
end

function Spine.draw(pool,seat,path,width,t,level,fold,charge,burn)
    local links=#path
    pool.spines=pool.spines or {}
    local rig=pool.spines[seat]
    if not rig then
        rig={root=pool.root,links=links}
        pool.spines[seat]=rig
        rig.cleanup=pool.root.Destroying:Once(function() release(rig) end)
    end
    rig.drawn=true
    if not rig.requested and not pool.light then
        rig.requested=true
        task.defer(build,rig)
    end
    if not rig.shell then
        ribbon(rig,path,width,t)
        return
    end
    if rig.strip then rig.strip.part:Destroy() rig.strip=nil end
    local center=path[math.floor(links*.5)]
    local mesh=rig.mesh
    local right
    local tick=math.floor(t*24)
    local paint=tick~=rig.tick
    rig.tick=tick
    for j=0,links*sub do
        local u=j/sub
        local p,axis=sample(path,links,u)
        local forward=axis.Magnitude>.0001 and -axis.Unit or V(1,0,0)
        -- Carry the previous cross-section through near-vertical tangents.
        -- Choosing world up afresh here would flip the belly on a steep dive.
        local side=right and right-forward*forward:Dot(right) or forward:Cross(Vector3.yAxis)
        if side.Magnitude<.001 then
            side=forward:Cross(math.abs(forward.Z)<.9 and Vector3.zAxis or Vector3.xAxis)
        end
        right=side.Unit
        local up=right:Cross(forward)
        -- A travelling twist exposes a different hot ridge on each bend.
        -- Collapse the inner folds of a tight turn before they can pile up.
        local s=path[math.max(0,math.floor(u)-1)]
        local e=path[math.min(links,math.ceil(u)+1)]
        local axisA,axisB=p-s,e-p
        local curve=V(0,0,0)
        if axisA.Magnitude>.001 and axisB.Magnitude>.001 then
            curve=axisB.Unit-axisA.Unit
        end
        local roll=.344*sin(4.83*t-1.25*u)+.208*sin(.91*u-2.71*t)
        local y=up*cos(roll)+right*sin(roll)
        local z=right*cos(roll)-up*sin(roll)
        local bentY,bentZ=curve:Dot(y),curve:Dot(z)
        local r=width(u)*min(1,u*1.96,(links-u)*1.37)
        local base=p-center
        local row=rig.rows[j]
        row.mid,row.side,row.up,row.radius,row.bend=base,z,y,r,curve
        -- Swallowing a pearl sends a narrow pulse from the nape to the tip.
        row.heat=max(0,1-math.abs((burn or 10)-u*.047)/.147)^2
        local phase=1.829*u-t*(6.27+.38*level)
        local sweep,swing=sin(phase),cos(phase)
        local cascade=(.5+.5*cos(2.378*u-9.036*t))^4
        for _,v in ipairs(row) do
            local inner=math.clamp(v.y*bentY+v.z*bentZ,-.64,.81)
            local flick=sweep*v.wave+swing*v.shear
            local lick=v.hot and (.162+.027*level)*(1-.57*fold) or .071
            local span=(1+lick*flick)*(1-.381*max(inner,0)-.114*min(inner,0))
            v.h=v.y*span+.056*swing*v.z
            v.w=v.z*(span+.068*swing*v.wave)+.081*sweep*v.y
            if paint and v.hot then
                local heat=.105+.179*(1+flick)+(.236+.057*level)*cascade+.287*charge+.48*row.heat
                mesh:SetColor(v.color,v.base:Lerp(white,min(.94,heat)))
            end
        end
        for k,v in ipairs(row) do
            local a,b=planar(row,k-1),planar(row,k+1)
            local normal=y*(b.w-a.w)+z*(a.h-b.h)
            mesh:SetPosition(v.id,base+(y*v.h+z*v.w)*r)
            mesh:SetNormal(v.normal,normal.Magnitude>.001 and normal.Unit or y)
        end
    end
    fireEdges(rig,t,level,fold,charge,paint)
    rig.shell.CFrame=F(center)
    rig.shell.Color=rgb(205+level*10,220+level*7,255)
    rig.shell.Transparency=0
    veil(rig,t,fold,pool.light)
end

function Spine.finish(pool)
    for seat,rig in pairs(pool.spines) do
        if rig.drawn then
            rig.drawn=false
        else
            rig.cleanup:Disconnect()
            release(rig)
            pool.spines[seat]=nil
        end
    end
    if not next(pool.spines) then pool.spines=nil end
end
return Spine
