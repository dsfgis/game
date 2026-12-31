-- Integration check for the model factory with and without editable mesh access.
local Shape=dofile("src/PlantShape.luau")
local function trial(access,cap,limit)
    local function v(x,y,z)
        return setmetatable({x=x,y=y,z=z,X=x,Y=y,Z=z,Min=function(self,b)return v(math.min(self.x,b.x),math.min(self.y,b.y),math.min(self.z,b.z)) end,
            Max=function(self,b)return v(math.max(self.x,b.x),math.max(self.y,b.y),math.max(self.z,b.z)) end},
            {__add=function(a,b)return v(a.x+b.x,a.y+b.y,a.z+b.z) end,
            __sub=function(a,b)return v(a.x-b.x,a.y-b.y,a.z-b.z) end,
            __mul=function(a,b)if type(b)=="table" then return a end return v(a.x*b,a.y*b,a.z*b) end})
    end
    local templates={WaitForChild=function(_,id)
        local p={kind=id,legacy=true}
        function p:Clone()return self end
        function p:GetChildren()
            local function isPart(_,class) return class=="BasePart" or class=="Part" end
            return {{Name="Head",IsA=isPart,Destroy=function()p.legacy=false end},
                {Name="Root",IsA=isPart,Destroy=function()error("root missing") end}}
        end
        return p
    end}
    local outfit={dress=function(m)m.aceSuit=true end}
    local storage={WaitForChild=function(_,n)
        if n=="PlantShape" then return Shape end
        if n=="AceWear" then return outfit end
        return templates
    end}
    local assets={}
    local count=0
    function assets:CreateEditableMesh()
        if not access or count>=(limit or 13) then return nil end
        local i=0
        local function add()i=i+1 return i end
        local function check(self,f,values)assert(f and #values==3)end
        return {AddVertex=add,AddColor=add,AddNormal=add,AddTriangle=add,SetFaceNormals=check,SetFaceColors=check}
    end
    function assets:CreateMeshPartAsync(mesh)assert(mesh)count=count+1 return {Clone=function(self)return self end} end
    local warned=false
    local env=setmetatable({script={GetAttribute=function(_,key)return key=="UseCap" and cap end},game={GetService=function(_,id)return id=="AssetService" and assets or storage end},
        Vector3={new=v},CFrame={new=v,Angles=function()return setmetatable({},{__mul=function(_,cf)return cf end})end},Color3={new=v,fromRGB=v},Content={fromObject=function(m)return m end},
        Enum={Material={Sand=1,Plastic=2,SmoothPlastic=3}},warn=function()warned=true end,
        task={spawn=function(f)f()end,wait=function()end},require=function(m)return m end},{__index=_G})
    local factory=assert(loadfile("src/PlantModels.luau","t",env))()
    for _,id in ipairs({"Pea","Nut","Double"}) do
        local model=factory.clone(id,false,cap and 2 or 1)
        local expected=id=="Pea" and cap and "PeaCap" or id
        assert((model.aceSuit==true)==(id=="Double" and cap==true),"suit applied to wrong plant")
        assert((model.Name or model.kind)==expected and model.legacy==(not access or id=="Nut" and limit==8))
        if cap and id=="Pea" and not access then assert(factory.clone(id).kind=="Pea") end
    end
    assert((factory.seed()~=nil)==access)
    assert(warned==(not access or limit==8) and count==(access and (limit or 13) or 0))
    assert((factory.worn(4)~=nil)==(access and limit~=8))
end
trial(true)
trial(true,false,8)
trial(false)
trial(true,true)
trial(false,true)
for _,court in ipairs({false,true}) do
    local pea,double=Shape.build("Pea",0,court),Shape.build("Double",0,court)
    for _,name in ipairs({"Pod","Bell"}) do
        local a,b=pea[name],double[name]
        assert(not a.tint and not b.tint and a.source~=b.source and #a.points==#b.points)
        local different=0
        for i,pt in ipairs(a.points) do
            local other=b.points[i]
            if pt[4]~=other[4] then different=different+1 end
            if name=="Pod" then
                for _,p in ipairs({pt,other}) do
                    local c=p[4]
                    assert(math.floor(c/256)%256>math.floor(c/65536),"orange cheek")
                end
                if not court then
                    assert(#a.points==818 and math.abs(pt[1]*1.12/1.052-other[1])<.00001)
                    assert(math.abs(pt[3]*1.128/1.06-other[3])<.00001)
                end
            end
        end
        assert(different>#a.points*.98,name.." palette")
    end
    assert(pea.Bell.points[#pea.Bell.points][4]==0x234c29)
    assert(double.Bell.points[#double.Bell.points][4]==0x193f27)
end
print("PASS: 8 essential legacy meshes, 5 shared damage meshes, independent card and court colours, restricted budget and fallback models")
