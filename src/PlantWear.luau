-- Presentation consumes the displayed health, never the unconfirmed snapshot.
local storage=game:GetService("ReplicatedStorage")
local Display=require(storage:WaitForChild("DisplaySettings"))
local Models=require(storage:WaitForChild("PlantModels"))
local Audio=require(storage:WaitForChild("CourtAudio"))
local Face=require(storage:WaitForChild("PlantFace"))
local Wear={}
local vec,move,turn,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos=math.sin,math.cos

function Wear.level(f)
    return f<=.2 and 4 or f<=.4 and 3 or f<=.6 and 2 or f<=.8 and 1 or 0
end

-- Keep collision, bind pose, and rosette transforms intact when replacing mesh data.
local function reskin(part,template)
    local size,cf,tint=part.Size,part.CFrame,part.Color
    part:ApplyMesh(template)
    part.Size,part.CFrame,part.Color=size,cf,tint
    part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=false,false,false,false
end

local function shell(u,stage)
    local body=u.body
    local real=body and body.Name=="Hull"
    local template=real and Models.worn and Models.worn(stage)
    if real and stage==0 and u.cleanHull then template=u.cleanHull end
    if template and not u.noSwap then
        if not u.cleanHull then u.cleanHull=body:Clone() end
        if not pcall(reskin,body,template) then u.noSwap=true end
    end
    u.sculpt=template and not u.noSwap and stage or nil
    for _,item in ipairs(u.parts) do
        local p=item.part
        local n=p.Name
        if n=="Chip" or n=="Split" then
            p.Transparency=not u.sculpt and stage>=(n=="Chip" and 1 or 2) and 0 or 1
        elseif n=="SideKernel" or n=="InnerKernel" then
            p.Transparency=stage>=(n=="SideKernel" and 3 or 2) and 0 or 1
        elseif not real and (n=="Seam" or n=="ShellRidge" or n=="Kernel" or n=="KernelShine") then
            local pt=item.bind
            local lost=stage>=2 and pt.Y>2.36 and pt.Z>-.2 or stage>=3 and pt.Z<-.66
                or stage==4 and (pt.Y>1.97 or pt.Z>.65)
            p.Transparency=lost and 1 or 0
        elseif not real and (n=="Shell" or n=="Husk" or n=="UpperHull" or n=="LowerHull") then
            local m=p:FindFirstChildOfClass("SpecialMesh")
            if m then
                local cut=math.max(0,stage-1)
                m.Scale=vec(1-.046*cut,1-.062*cut,1-.05*cut)
                m.Offset=vec(0,-.048*cut,0)
            end
        end
    end
end

local function leafTemplate(u)
    -- If its custom mesh could not bake, keep the original skin intact.
    if u.kind=="Pea" and u.skin==3 then return u.candyWear and u.candyWear.wornLeaf end
    return Models.worn and Models.worn("leaf")
end
local function leaves(u,stage,torn)
    u.wearLeaf=torn
    for _,item in ipairs(u.parts) do
        if item.leaf then
            local p=item.part
            local damaged=stage>=2 and (item.leaf==2 or stage>=3 and item.leaf==3 or stage==4)
            if p.ClassName=="MeshPart" then
                local target=damaged and torn or nil
                if target~=item.torn and not item.swapFailed then
                    if target and not item.pristine then item.pristine=p:Clone() end
                    if pcall(reskin,p,target or item.pristine) then
                        item.torn=target
                    else
                        item.swapFailed=true
                    end
                end
            elseif p.Name=="LeafTip" or p.Name=="LeafVein" then
                p.Transparency=damaged and 1 or 0
            end
        end
    end
end

local function chips(u,now,stage,large)
    if u.debris then
        for _,p in ipairs(u.debris) do p:Destroy() end
    end
    local n=Display.count(large and (Models.light and 4 or 8) or (Models.light and 1 or 3))
    local origin=u.model.PrimaryPart.CFrame.Position
    local dir=u.chipYaw or 0
    local pieces={at=now,origin=origin,yaw=dir,big=large}
    u.debris=pieces
    for i=1,n do
        local p=Instance.new(large and i%3~=0 and "WedgePart" or "Part")
        p.Name=large and "ShellShard" or "ShellDust"
        p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
        p.Material=Enum.Material.Plastic
        p.Color=i%3==0 and rgb(247,219,158) or i%2==0 and rgb(185,112,51) or rgb(232,165,83)
        p.Size=vec(.21,.070+.016*(i%3),.13+.047*(i%2))*(large and (.68+stage*.09+.13*(i%3)) or .36)
        p.Transparency=1
        p.Parent=u.root
        pieces[i]=p
    end
end

local function drawChips(u,now)
    local d=u.debris
    if not d then return end
    local age=now-d.at
    local life=d.big and .64 or .33
    if age>=life then
        for _,p in ipairs(d) do p:Destroy() end
        u.debris=nil
    elseif age>=0 then
        for i,p in ipairs(d) do
            local a=d.yaw+(i%2==0 and 1 or -1)*(.24+.27*i)
            local r=.55+age*(2.3+.67*(i%4))
            local h=1.38+age*(2.7+.89*(i%4))-16*age*age
            local y=math.max(.046,h)
            p.CFrame=move(d.origin+vec(r*cos(a),y,r*sin(a)))*turn(6*age+i,9*age,i*age*3)
            p.Transparency=math.max(0,(age/life-.55)/.45)
        end
    end
end

function Wear.hit(u,e,now,audible,scene)
    u.expressAt=now
    if u.kind~="Nut" then return end
    u.chipYaw=math.atan2(e.ny or 0,e.nx or 1)
    u.guardAt=e.blocked and now or nil
    u.audible=audible
    u.soundOwner=scene
    u.dustAt=not e.blocked and not e.lethal and now or nil
end

function Wear.draw(u,head,cf,now,win,sphere)
    local stage=Wear.level(u.life)
    local nut=u.kind=="Nut"
    local old=u.stage
    if nut then
        local first=old==nil
        local crossing=not first and stage>old and u.expressAt and now-u.expressAt<.4
        if crossing and not u.crackPending then
            u.breakAt=now
            u.dustAt=nil
            u.crackPending=true
        end
        local t=now-(u.breakAt or -10)
        local shown=t<.09 and not first and u.shown or stage
        if u.shown~=shown or (shown>0 and u.sculpt~=shown and not u.noSwap and Models.worn and Models.worn(shown)) then
            shell(u,shown)
            u.shown=shown
        end
        if u.crackPending and t>=.09 then
            u.crackPending=nil
            local owner=u.soundOwner or u
            if u.audible and now-(owner.lastCrack or -1)>.14 then
                Audio.play(owner,"crack",now,.88,1.12-.055*stage,"crack")
                owner.lastCrack=now
            end
            chips(u,u.breakAt+.16,stage,true)
        elseif u.dustAt and now-u.dustAt>.036 and not u.crackPending then
            if not u.debris then chips(u,now,stage,u.heavyHit) end
            u.dustAt=nil
        elseif u.life<=0 and u.finishAt and not u.shattered and now-u.finishAt>=.15 then
            u.shattered=true
            -- Give the final loss its own breakaway even when the last HP
            -- was already inside the critical band.
            if u.body and u.body.Name=="Hull" then
                u.bodySize=vec(u.bodySize.X*.96,u.bodySize.Y*.92,u.bodySize.Z*.93)
            end
            chips(u,now,4,true)
        elseif stage>=3 and u.bowling and not u.debris and now>(u.nextChip or 0) then
            chips(u,now,stage,false)
            u.nextChip=now+.68
        end
        drawChips(u,now)
    elseif u.kind=="Pea" or u.kind=="Double" then
        local torn=stage>=2 and leafTemplate(u) or nil
        -- A fast join may display a damaged actor before the wear mesh is ready.
        if old~=stage or u.wearLeaf~=torn then leaves(u,stage,torn) end
    end
    Face.draw(u,head,now,stage,win,sphere)
    return stage
end
return Wear
