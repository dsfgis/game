-- Bake once per client. The original templates remain available if mesh creation is restricted.
local storage=game:GetService("ReplicatedStorage")
local assets=game:GetService("AssetService")
local shapes=require(storage:WaitForChild("PlantShape"))
local templates=storage:WaitForChild("DuelPlants")
local ready={}
local models={}
local Display=require(storage:WaitForChild("DisplaySettings"))
function models.compat()
    return Display.modelMode==2
end
-- A mesh instance can exist with no geometry. Check the actual source
-- extent, not the Size property (which can be resized even on an empty part).
function models.usable(part)
    if not part or part.Archivable==false then return false end
    local bounds=part.MeshSize
    return bounds==nil or bounds.Magnitude>1e-5 and bounds.Magnitude<math.huge
end
local input=game:GetService("UserInputService")
models.light=input and input.TouchEnabled and not input.KeyboardEnabled or false
local damage={}
local arena={}
local courtBuffers={Pod=true,Bell=true,Rosette=true}
function models.worn(index)
    return damage[index] and damage[index].part
end
-- All rigs animate rigid joints. Only the source used during creation needs to be editable.
local staticAvailable,staticFailures=nil,0
local probeAt
-- A temporary conversion or memory failure must not disable static
-- geometry for the rest of this client session. Never spin on a denial.
function models.denied(reason)
    local msg=string.lower(tostring(reason))
    return string.find(msg,"permission",1,true) or string.find(msg,"not allowed",1,true)
        or string.find(msg,"not authorized",1,true)
end
-- A cached surface owns its vertex colours as well as its geometry.
local shared={}
local reusable={Stalk=true,DoubleStalk=true,Rosette=true,Pod=true,Bell=true}
-- Older clients keep editable meshes alive. Keep their eight essential
-- templates within the original budget so the seed and the nut still load.
local legacyCard={
    DoublePod={"Pod",{174,236,255}},
    DoubleBell={"Bell",{187,240,255}},
    DoubleStalk={"Stalk",{189,233,255}},
}
-- Let the leaf and fruit palettes carry the daylight. Leave a small cool
-- bounce under the canopy, with one shared height for cheek and muzzle.
-- The swatches on cards and the baked surface normals are kept intact.
local function gardenShade(color,h)
    local low=math.max(0,math.min(1,(.52-h)/.37))
    local high=math.max(0,math.min(1,(h-.54)/.39))
    low,high=low*low*(3-2*low),high*high*(3-2*high)
    local r,g,b=math.floor(color/65536),math.floor(color/256)%256,color%256
    -- Preserve ink, dry cracks and the existing bright catchlights.
    local pigment=math.min(1,math.max(r,g)/86,(255-math.max(r,g))/44)
    local shadow,sun=low*pigment,high*pigment
    r=math.floor(r*(1-.115*shadow)+sun*(249-r)*.111+.5)
    g=math.floor(g*(1-.051*shadow)+sun*(238-g)*.069+.5)
    b=math.floor(b+(90-b)*.153*shadow+sun*(104-b)*.043+.5)
    return r*65536+g*256+b
end
local function makeSurface(batch,name,owner,tmp)
    local vertices,normals,colors={},{},{}
    local uv=batch.uv and {}
    local lo,hi=Vector3.new(9,9,9),Vector3.new(-9,-9,-9)
    for i,p in ipairs(batch.points) do
        local v=Vector3.new(p[1],p[2],p[3])
        lo,hi=lo:Min(v),hi:Max(v)
    end
    local center=(lo+hi)*.5
    local source=batch.source or name
    if probeAt and os.clock()>=probeAt then
        staticAvailable,staticFailures,probeAt=nil,0,nil
    end
    local fallback=staticAvailable==false and legacyCard[source]
    local tint=batch.tint
    if fallback and shared[fallback[1]] then
        source,tint=fallback[1],fallback[2]
    end
    local cf=CFrame.new(center)
    if batch.yaw then cf=CFrame.Angles(0,-batch.yaw,0)*cf end
    if batch.pitch then cf=CFrame.new(batch.cx,batch.cy,0)*CFrame.Angles(0,0,batch.pitch) end
    if shared[source] and not models.usable(shared[source].part) then shared[source]=nil end
    if shared[source] then
        local part=shared[source].part:Clone()
        tmp.part=part
        part.Name=name
        part.Size=hi-lo
        part.CFrame=cf
        if tint then part.Color=Color3.fromRGB(table.unpack(tint)) end
        part.Parent=owner
        return shared[source].mesh,part
    end
    if batch.freeze and staticAvailable==false then error("static meshes unavailable") end
    local mesh=assert(assets:CreateEditableMesh(),"mesh budget")
    tmp.mesh=mesh
    local palette={}
    local paint=batch.court or name=="Wear" or name:sub(1,5)=="Court"
    local face=batch.court and (name=="Pod" or name=="Bell")
    local base=face and 1.24 or lo.Y
    local span=face and 2.26 or math.max(.01,hi.Y-lo.Y)
    for i,p in ipairs(batch.points) do
        vertices[i]=mesh:AddVertex(Vector3.new(p[1],p[2],p[3])-center)
        normals[i]=p[5] and mesh:AddNormal(Vector3.new(p[5],p[6],p[7])) or mesh:AddNormal()
        local c=paint and gardenShade(p[4],(p[2]-base)/span) or p[4]
        -- Ice veils can have several densities of the same pigment. Unmarked
        -- batches keep their original opaque colours and cache keys.
        local level=batch.opacity and batch.opacity[i] or 15
        local key=c+(15-level)*16777216
        palette[key]=palette[key] or mesh:AddColor(Color3.fromRGB(math.floor(c/65536),math.floor(c/256)%256,c%256),level/15)
        colors[i]=palette[key]
        if uv then uv[i]=mesh:AddUV(batch.uv[i]) end
    end
    for _,f in ipairs(batch.faces) do
        local i,j,k=table.unpack(f)
        local face=mesh:AddTriangle(vertices[i],vertices[j],vertices[k])
        mesh:SetFaceNormals(face,{normals[i],normals[j],normals[k]})
        mesh:SetFaceColors(face,{colors[i],colors[j],colors[k]})
        if uv then mesh:SetFaceUVs(face,{uv[i],uv[j],uv[k]}) end
    end
    local p
    if staticAvailable~=false then
        -- Keep the session-scoped MeshContent on the template. Clones share it.
        local ok,result=pcall(function()
            local status,content=assets:CreateDataModelContentAsync(Content.fromObject(mesh))
            assert(status==Enum.CreateContentResult.Success,tostring(status))
            return assets:CreateMeshPartAsync(content)
        end)
        if ok then
            staticAvailable,staticFailures=true,0
            tmp.mesh=nil
            mesh:Destroy()
            p,mesh=result,nil
            tmp.part=p
            p:SetAttribute("BakedSurface",true)
        else
            -- Older clients can still use the original fixed-size skins. Never keep
            -- another 42 editable meshes in that budget.
            staticFailures=staticFailures+1
            if staticAvailable==nil and staticFailures>=3 then
                staticAvailable=false
                if not models.denied(result) then probeAt=os.clock()+1.4 end
            end
            if batch.freeze then error(result) end
        end
    end
    if not p and assets.CreateEditableMeshAsync then
        local ok,fixed=pcall(function()
            return assets:CreateEditableMeshAsync(Content.fromObject(mesh),{FixedSize=true})
        end)
        if ok and fixed then mesh:Destroy() mesh=fixed tmp.mesh=fixed
        else warn("PlantDuel: fixed mesh unavailable",name,fixed) end
    end
    p=p or assets:CreateMeshPartAsync(Content.fromObject(mesh))
    tmp.part=p
    if not models.usable(p) then
        for frame=1,3 do
            task.wait()
            if models.usable(p) then break end
        end
        assert(models.usable(p),"empty plant surface "..name)
    end
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
    p.Name,p.Color=name,Color3.new(1,1,1)
    -- Organic parts use a diffuse finish. Eyes, embers and FX keep their gloss.
    p.Material=Enum.Material.Plastic
    if paint or batch.botanical then
        if name=="Hull" or name=="CutShell" or batch.dry then
            p.Material=Enum.Material.Sandstone or Enum.Material.Sand
        else
            p.Material=Enum.Material.Plaster or Enum.Material.Plastic
        end
    end
    if tint then p.Color=Color3.fromRGB(table.unpack(tint)) end
    p.Reflectance=0
    p.CastShadow=false
    p.CFrame=cf
    p.Parent=owner
    if reusable[source] or courtBuffers[name] and batch.court then shared[source]={part=p,mesh=mesh} end
    return mesh,p
end
-- Serialize the temporary editable buffers across *all* producers, including
-- the seed, card faces and battle effects. Release failed builds before retry.
local refining=false
-- Clients have a single scratch mesh. Let the visible pair cut ahead of
-- optional wardrobe and arena work between surfaces, never mid-conversion.
-- A request only competes while its coroutine is actually waiting to bake.
local focus,untilTime={},0
local pending=setmetatable({},{__mode="k"})
function models.prioritize(choices,looks,seat)
    local order={}
    local function prefer(key,rank)
        order[key]=math.max(rank,order[key] or 0)
    end
    for i=1,2 do
        local id=choices[i]
        if id then
            local look=looks and looks[i]
            local rank=seat==i and 6 or 4
            if id=="Frost" and look and look.skin==2 then
                local form=look.form or 1
                prefer("FrostSwan"..form,rank+1)
                if i==seat then prefer("FrostSwan"..(3-form),3) end
                if look.skinEffects~=false then
                    prefer(form==2 and "Night" or "Dawn",rank)
                    if i==seat then prefer(form==2 and "Dawn" or "Night",2) end
                else
                    prefer("Frost",rank)
                    prefer("FrostFive",rank)
                end
            else
                prefer(id,rank)
                if id=="Husk" or id=="Torch" then prefer(id.."Court",rank) end
                if id=="Frost" then prefer("FrostFive",rank) end
                if id=="Torch" then
                    prefer("AzureTorch",rank)
                    prefer("Serpent",rank-1)
                    prefer("AzureSerpent",rank-1)
                end
            end
        end
    end
    focus,untilTime=order,os.clock()+11
end
local function precedes(job)
    if untilTime==0 or os.clock()>=untilTime then return false end
    local rank=focus[job.loadAs] or 0
    for other in pairs(pending) do
        if (focus[other.loadAs] or 0)>rank then return true end
    end
    return false
end
local function dispose(value)
    if value and value.Destroy then value:Destroy() end
end
local function surface(batch,name,owner)
    local why
    for attempt=1,3 do
        pending[batch]=true
        while refining or precedes(batch) do task.wait() end
        pending[batch]=nil
        refining=true
        local tmp={}
        local ok,mesh,p=pcall(makeSurface,batch,name,owner,tmp)
        refining=false
        if ok then return mesh,p end
        why=tostring(mesh)
        dispose(tmp.part)
        dispose(tmp.mesh)
        if attempt==3 or staticAvailable==false and batch.freeze
            or models.denied(why) then break end
        task.wait(.092*attempt)
    end
    error(why,0)
end
models.surface=surface
local function bake(id,model)
    for _,p in ipairs(model:GetChildren()) do
        if shapes.replaces(p.Name) then p:Destroy() end
    end
    local refs={}
    for name,batch in pairs(shapes.build(id)) do
        if id~="Nut" and name~="Cap" then batch.botanical=true end
        local cached=shared[batch.source or name]
        batch.loadAs=id
        refs[name]=surface(batch,name,model)
        -- Static conversion already yields to the engine. Pace the legacy
        -- path separately so it never monopolises a frame on a small client.
        if not cached and not staticAvailable then task.wait() end
    end
    ready[id]={model=model,meshes=refs}
end
local function prepareBase(id)
    local m
    local ok,why=pcall(function()
        if id=="Seed" then
            local mesh,part=surface(shapes.build(id).PeaSkin,"PeaSkin",nil)
            ready.Seed={model=part,meshes={mesh}}
        else
            m=templates:WaitForChild(id):Clone()
            bake(id,m)
        end
    end)
    if not ok then
        dispose(m)
        warn("PlantDuel: using local plant parts for "..id.." ("..tostring(why)..")")
    end
    return ok,why
end
local starting=true
function models.starting() return starting end
task.spawn(function()
    local retry={}
    for _,id in ipairs({"Pea","Double","Nut","Seed"}) do
        local ok,why=prepareBase(id)
        if not ok then
            if models.denied(why) and not next(ready) then break end
            if not models.denied(why) then retry[#retry+1]=id end
        end
    end
    if #retry>0 and task.delay then
        task.wait(1.5)
        for _,id in ipairs(retry) do prepareBase(id) end
    end
    -- Optional shared stages come after the eight essentials. A denied mesh
    -- falls back to the breakaway shell in the local template.
    if ready.Nut then
        for _,key in ipairs({1,2,3,4,"leaf"}) do
            local ok,why=pcall(function()
                local batch=key=="leaf" and shapes.build("Pea",1,true).Rosette or shapes.build("Nut",key,true).Hull
                batch.loadAs="Nut"
                batch.dry=key~="leaf"
                batch.source=nil
                local mesh,part=surface(batch,"Wear",nil)
                damage[key]={mesh=mesh,part=part}
            end)
            if not ok then warn("PlantDuel: no wear mesh",key,why) break end
            if not staticAvailable then task.wait() end
        end
    end
    starting=false
    -- The original cap shares the baked plant. Only its brim and cloth need a new surface.
    -- Keep the local part version on legacy clients and during the optional bake.
    if ready.Pea and staticAvailable then
        local ok,mesh,part=pcall(function()
            return surface(shapes.build("PeaCap").Cap,"Cap",nil)
        end)
        if ok then ready.Cap={model=part,mesh=mesh} end
        -- Optional static surface shared by the dressing room and all fifth-rank shots.
        local baked,buffer,seed=pcall(function()
            return surface(shapes.build("Citron").CitronPea,"CitronPea",nil)
        end)
        if baked then ready.Citron={model=seed,meshes={buffer}} end
    end
end)
-- Keep the original shared templates available to the picker. Optional arena
-- surfaces are created once after essential geometry and never during a draw.
local warming=false
function models.prepareCourt()
    if warming then return end
    warming=true
    task.spawn(function()
        while starting do task.wait(.1) end
        if not damage.leaf then return end
        for _,id in ipairs({"Nut","Pea","Double"}) do
            local parts=shapes.build(id,0,true)
            local set={}
            for _,name in ipairs({"Pod","Bell","Stalk","CrownLeaf","Rosette","LeafLeft","LeafRear","LeafFar","Hull"}) do
                local batch=parts[name]
                if batch then
                    -- Only scaled variants share a buffer. The two crowns
                    -- and the tapered stems have different silhouettes.
                    batch.court=true
                    batch.source="Arena"..(batch.source or (courtBuffers[name] and name or id..name))
                    local cached=shared[batch.source]
                    local ok,mesh,part=pcall(surface,batch,name,nil)
                    if not ok and string.find(tostring(mesh),"mesh budget",1,true) then
                        -- A fixed mesh conversion in the other renderer can
                        -- briefly hold both versions of its buffer.
                        task.wait(.18)
                        ok,mesh,part=pcall(surface,batch,name,nil)
                    end
                    if not ok then
                        warn("PlantDuel: court mesh unavailable",id,name,mesh)
                        break
                    end
                    part:SetAttribute("CourtFinish","Court"..name)
                    set[name]={part=part,mesh=mesh}
                    if not cached and not staticAvailable then task.wait() end
                end
            end
            arena[id]=set
        end
    end)
end
function models.baseReady(id)
    if id=="PeaCap" then id="Pea" end
    return ready[id]~=nil and (id~="Nut" or damage[4]~=nil)
end
function models.courtReady(id)
    return arena[id=="PeaCap" and "Pea" or id]~=nil
end
local function dress(model,id)
    local set=arena[id=="PeaCap" and "Pea" or id]
    if not set then model:SetAttribute("AwaitCourt",true) end
    for _,p in ipairs(model:GetChildren()) do
        local name=p.Name
        local ref=set and set[name]
        if ref and p:IsA("MeshPart") and models.usable(ref.part) then
            -- Keep the authored scale, pivot and tint of each court mesh.
            -- Never resize the shared card variants in place.
            local replacement=ref.part:Clone()
            p:Destroy()
            replacement.Parent=model
        elseif set and set.Stalk and models.usable(set.Stalk.part) and (name=="StemMid" or name=="StemTip") then
            p:Destroy()
        elseif id=="Nut" and (name=="Leaf" or name=="Rosette" or name=="LeafTip" or name=="CrownLeaf") then
            p.Color=p.Color:Lerp(Color3.fromRGB(127,213,59),.29)
        elseif id=="Nut" and (name=="Head" or name=="Cheeks" or name=="BlossomRim") then
            p.Color=p.Color:Lerp(Color3.fromRGB(187,237,71),.22)
        elseif name=="Shell" or name=="LowerHull" or name=="UpperHull" then
            p.Color=p.Color:Lerp(Color3.fromRGB(244,172,79),.26)
        end
    end
end
local hatParts={HatBill=true,HatLining=true,CapBand=true,CapTop=true}
-- The compatibility cap used the name CrownLeaf for its fabric dome.
-- Keep the dome rigid on the head and put the real leaf on the flexible crest.
local function capped(plain)
    local original=templates:WaitForChild("PeaCap")
    local m=not plain and ready.Pea and ready.Pea.model:Clone() or original:Clone()
    m.Name="PeaCap"
    if plain or not ready.Pea then
        for _,part in ipairs(m:GetChildren()) do
            if part.Name=="CrownLeaf" then part.Name="CapDome" end
        end
        for _,part in ipairs(templates:WaitForChild("Pea"):GetChildren()) do
            if part.Name=="CrownLeaf" or part.Name=="Curl" or part.Name=="CurlTip" then
                part:Clone().Parent=m
            end
        end
        return m
    end
    for _,part in ipairs(original:GetChildren()) do
        if part.Name=="CrownLeaf" and not ready.Cap then
            local dome=part:Clone()
            dome.Name,dome.Parent="CapDome",m
        elseif part.Name=="CapBadge" or part.Name=="CapButton" or (not ready.Cap and hatParts[part.Name]) then
            part:Clone().Parent=m
        end
    end
    if ready.Cap then ready.Cap.model:Clone().Parent=m end
    return m
end
local function freeCrest(model)
    -- Apply after the court mesh swap, so a late bake keeps the same silhouette.
    local at=CFrame.new(-.84,2.54,0)
    -- Lift the back brim as one piece so the curled blade reads underneath it.
    local hat=CFrame.new(-.06,2.952,0)*CFrame.Angles(0,0,-.122)*CFrame.new(0,-2.93,0)
    for _,p in ipairs(model:GetChildren()) do
        if p.Name=="CrownLeaf" or p.Name=="Curl" or p.Name=="CurlTip" then
            local factor=p:IsA("MeshPart") and 1.24 or 1.16
            local offset=at:ToObjectSpace(p.CFrame)
            local origin=offset.Position
            local spread=CFrame.new(origin.X*factor,origin.Y-.13,origin.Z+.04)*offset.Rotation
            p.Size=Vector3.new(p.Size.X*factor,p.Size.Y,p.Size.Z*1.09)
            p.CFrame=at*CFrame.Angles(0,.31,.39)*spread
        elseif p:IsA("BasePart") and (hatParts[p.Name] or p.Name:sub(1,3)=="Cap") then
            p.CFrame=hat*p.CFrame
        end
    end
end
function models.clone(id,court,skin,form,mini,emergency)
    if id=="Pea" and skin==3 then return require(storage:WaitForChild("CandyPea")).model(form,mini,emergency) end
    if id~="Pea" and id~="Double" and id~="Nut" and id~="Melon" and id~="PeaCap" and id~="Seed" then
        return require(storage:WaitForChild("GardenCast")).model(id,court,id=="Frost" and skin==2 and (form or 1) or nil)
    end
    if id=="Melon" then return require(storage:WaitForChild("Melon")).model(court) end
    if id=="Pea" and skin==2 then id="PeaCap" end
    local plain=emergency or models.compat()
    local cached=not plain and ready[id]
    -- If the budget stopped midway, keep all four breakaway layers available.
    if id=="Nut" and not damage[4] then cached=nil end
    local m=id=="PeaCap" and capped(plain) or (cached and cached.model or templates:WaitForChild(id)):Clone()
    if court and not plain then
        if cached or id=="PeaCap" and ready.Pea then
            dress(m,id)
        elseif not arena[id=="PeaCap" and "Pea" or id] then
            m:SetAttribute("AwaitCourt",true)
        end
    end
    if id=="PeaCap" then freeCrest(m) end
    if id=="Double" and (skin==2 or skin==3) then require(storage:WaitForChild("AceWear")).dress(m,skin) end
    return m
end
-- Static picker and backpack cards do not run the actor animation loop.
-- Preserve the model identity, framing and pivot when a late bake arrives.
function models.watchCard(m,id,skin,form,changed)
    if id~="Pea" and id~="Double" and id~="Nut" then return end
    local mode=Display.modelMode
    local function readyNow()
        return not models.compat() and models.baseReady(id)
    end
    local wasReady=readyNow()
    local list=m:GetChildren()
    local function watch()
        if not m.Parent then return end
        local current=readyNow()
        local lost=false
        for _,p in ipairs(list) do
            if p.Parent~=m or p:IsA("MeshPart") and not models.usable(p) then lost=true break end
        end
        if current~=wasReady or mode~=Display.modelMode or lost then
            local fresh=models.clone(id,false,skin,form)
            local old=m:GetChildren()
            local center=m:GetPivot()
            fresh:PivotTo(center)
            for _,child in ipairs(fresh:GetChildren()) do child.Parent=m end
            for _,child in ipairs(old) do child:Destroy() end
            fresh:Destroy()
            m.PrimaryPart=m:FindFirstChild("Root")
            list=m:GetChildren()
            wasReady,mode=current,Display.modelMode
            if changed then changed() end
        end
        task.delay(current and 1.25 or .68,watch)
    end
    task.delay(.54,watch)
end
function models.citron()
    if ready.Citron and models.usable(ready.Citron.model) then return ready.Citron.model:Clone() end
end
function models.seed()
    if ready.Seed and models.usable(ready.Seed.model) then return ready.Seed.model:Clone() end
end
return models
