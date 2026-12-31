-- Offline Roblox primitives used by the squad playback fixture. Keep these
-- separate from the live game. Coordinates come from the court's own meshes.
local lines={}
math.clamp=function(v,a,b) return math.max(a,math.min(v,b)) end
local function print(...)
    lines[#lines+1]=table.concat({...}," ")
end
table.clear=function(t) for k in pairs(t) do t[k]=nil end end
local function matrix(pos,x,y,z)
    z=z or x:Cross(y)
    return frame(pos.X,pos.Y,pos.Z,{x.X,y.X,z.X,x.Y,y.Y,z.Y,x.Z,y.Z,z.Z})
end
local function lookAt(p,target)
    local d=p-target
    if d.Magnitude<1e-7 then return frame(p) end
    local z=d.Unit
    local x=vec(0,1,0):Cross(z)
    if x.Magnitude<.001 then x=vec(1,0,0) else x=x.Unit end
    return matrix(p,x,z:Cross(x),z)
end
local function inverse(self)
    local a=self.r
    local v=self:VectorToObjectSpace(-self.Position)
    return frame(v.X,v.Y,v.Z,{a[1],a[4],a[7],a[2],a[5],a[8],a[3],a[6],a[9]})
end
local function components(self)
    return self.X,self.Y,self.Z,table.unpack(self.r)
end
local function hex(self)
    local function c(v) return math.max(0,math.min(255,math.floor(v+.5))) end
    return string.format("%02x%02x%02x",c(self.X),c(self.Y),c(self.Z))
end
local methods={}
local meta={__index=function(self,k)
    if k=="Position" then return self.CFrame.Position end
    if k=="SquadShade" then return self:FindFirstChild(k) end
    return methods[k]
end}
local function object(name,parent)
    local p=setmetatable({Name=name,ClassName=name,Parent=parent,Transparency=0,ZIndex=1,
        Size=vec(1,1,1),Color=vec(255,255,255),CFrame=frame(0,0,0)},meta)
    objects[#objects+1]=p
    return p
end
function methods:IsA(id)
    return id==self.ClassName or id=="BasePart" and (self.ClassName=="Part"
        or self.ClassName=="WedgePart" or self.ClassName=="MeshPart")
end
function methods:GetAttribute(k) return rawget(self,k) end
function methods:Destroy() self.Parent=nil self.dead=true end
function methods:Clone()
    local p=object(self.ClassName)
    p.Name,p.SoundId,p.TimeLength=self.Name,self.SoundId,self.TimeLength
    return p
end
function methods:Play()
    if clock>=100 and clock<104 then
        print("CUE101",math.floor((clock-100)*30+.5),self.Name,self.PlaybackSpeed,self.Volume)
    elseif clock>=400+55.99/30 and clock<406 then
        print("ENDCUE101",math.floor((clock-400)*30+.5)-56,self.Name,self.PlaybackSpeed,self.Volume)
    end
    plays=plays+1
end
function methods:IsDescendantOf(root)
    local p=self.Parent
    while p and not p.dead do
        if p==root then return true end
        p=p.Parent
    end
    return false
end
function methods:GetChildren()
    local list={}
    for _,p in ipairs(objects) do if p.Parent==self then list[#list+1]=p end end
    return list
end
function methods:GetDescendants()
    local list={}
    for _,p in ipairs(objects) do if p:IsDescendantOf(self) then list[#list+1]=p end end
    return list
end
function methods:FindFirstChild(id,recursive)
    for _,p in ipairs(objects) do
        if p.Name==id and (p.Parent==self or recursive and p:IsDescendantOf(self)) then return p end
    end
end
function methods:WaitForChild(id) return assert(self:FindFirstChild(id),id) end
function methods:FindFirstChildOfClass(id)
    if id=="SpecialMesh" then return self.special end
end
function methods:ScaleTo(k)
    for _,p in ipairs(self:GetChildren()) do
        if p:IsA("BasePart") then
            p.Size=p.Size*k
            p.CFrame=frame(p.CFrame.Position*k)*p.CFrame.Rotation
            p.bind=p.CFrame
        end
    end
end
function methods:PivotTo(cf)
    if self.PrimaryPart and self.Name~="SquadPea" and self.Name~="VictorySprout" then
        local delta=cf*self.PrimaryPart.CFrame:Inverse()
        for _,p in ipairs(self:GetDescendants()) do if p:IsA("BasePart") then p.CFrame=delta*p.CFrame end end
        return
    end
    if not self.rigid then self.rigid=self:GetChildren() end
    for _,p in ipairs(self.rigid) do if p.bind then p.CFrame=cf*p.bind end end
end
local shapes=dofile("src/PlantShape.luau")
local models,cache={},{}
function models.seed()
    local p=object("MeshPart")
    p.Name="PeaSkin"
    return p
end
function models.clone(id)
    local model=object("Model")
    model.Name=id
    for _,row in ipairs(authored[id]) do
        if not shapes.replaces(row[1]) then
            local p=object("Part",model)
            p.Name,p.Color=row[1],vec(row[2],row[3],row[4])
            p.Size=vec(row[5],row[6],row[7])
            p.CFrame=frame(row[8],row[9],row[10],{table.unpack(row,11,19)})
            if p.Name=="Root" then p.Transparency=1 else p.special={Scale=vec(1,1,1)} end
        end
    end
    cache[id]=cache[id] or shapes.build(id,0,true)
    for name,batch in pairs(cache[id]) do
        local lo,hi={9,9,9},{-9,-9,-9}
        for _,v in ipairs(batch.points) do
            for j=1,3 do lo[j],hi[j]=math.min(lo[j],v[j]),math.max(hi[j],v[j]) end
        end
        lo,hi=vec(table.unpack(lo)),vec(table.unpack(hi))
        local p=object("MeshPart",model)
        p.Name,p.CourtFinish,p.Size=name,"Court"..name,hi-lo
        p.CFrame=frame((lo+hi)*.5)
        if batch.yaw then p.CFrame=angles(0,-batch.yaw,0)*p.CFrame end
        if batch.pitch then p.CFrame=frame(batch.cx,batch.cy,0)*angles(0,0,batch.pitch) end
        if batch.tint then p.Color=vec(table.unpack(batch.tint)) end
    end
    return model
end
