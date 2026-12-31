-- The preview and the client share these closed surfaces. The nose points
-- down local -Z, so a droplet can follow the tangent of its own flight.
local Shapes={}
local names={JuiceDrop="Pear",PulpLobe="Pear",LeafBit="Leaf",ShellFlake="Flake"}
local profiles={
    Pear={{-.50,0},{-.46,.225},{-.36,.382},{-.24,.465},{-.10,.50},{.03,.476},
        {.16,.385},{.27,.263},{.38,.137},{.47,.050},{.50,0}},
    Leaf={{-.50,0},{-.38,.29},{-.18,.46},{0,.5},{.22,.415},{.39,.227},{.50,0}},
    Flake={{-.50,0},{-.39,.37},{-.12,.49},{.24,.46},{.40,.31},{.50,0}},
}
function Shapes.build(name)
    local points,faces={},{}
    local steps=name=="Flake" and 7 or name=="Leaf" and 8 or 12
    local function add(x,y,z)
        points[#points+1]={x,y,z}
        return #points
    end
    local prev
    for row,p in ipairs(profiles[name]) do
        local z,r=p[1],p[2]
        local ring={}
        for k=1,steps do
            local a=2*math.pi*(k-1)/steps
            local x,y=r*math.cos(a),r*math.sin(a)
            if name=="Leaf" then
                y=.5*y+1.34*z*z-.60*math.abs(x)
                x=x+.32*z*z
            elseif name=="Flake" then
                x=x*(1+.21*math.sin(4*k+row))+.24*z
                y=y*(1+.15*math.cos(3*k-row))-.68*x*x
            end
            ring[k]=r==0 and ring[1] or add(x,y,z)
        end
        if prev then
            for k=1,steps do
                local j=k%steps+1
                local a,b,c,d=prev[k],prev[j],ring[j],ring[k]
                if a~=b then faces[#faces+1]={a,b,c} end
                if c~=d then faces[#faces+1]={a,c,d} end
            end
        end
        prev=ring
    end
    -- Centre and normalise all axes to the MeshPart's unit bounding box.
    for axis=1,3 do
        local lo,hi=math.huge,-math.huge
        for _,v in ipairs(points) do lo,hi=math.min(lo,v[axis]),math.max(hi,v[axis]) end
        for _,v in ipairs(points) do v[axis]=(v[axis]-(lo+hi)*.5)/(hi-lo) end
    end
    return points,faces
end

local cache={}
function Shapes.clone(name)
    local item=cache[names[name]]
    return item and item.part:Clone()
end
-- Only three templates per client. A rejected allocation leaves the existing
-- oval renderer active. No mesh creation or asset request occurs during a hit.
local function bake(name)
    local assets=game:GetService("AssetService")
    local mesh=assert(assets:CreateEditableMesh(),"mesh budget")
    local points,faces=Shapes.build(name)
    local ids,normals={},{}
    for i,v in ipairs(points) do
        ids[i]=mesh:AddVertex(Vector3.new(v[1],v[2],v[3]))
        if name~="Flake" then normals[i]=mesh:AddNormal() end
    end
    for _,tri in ipairs(faces) do
        local a,b,c=tri[1],tri[2],tri[3]
        local f=mesh:AddTriangle(ids[a],ids[b],ids[c])
        if name~="Flake" then mesh:SetFaceNormals(f,{normals[a],normals[b],normals[c]}) end
    end
    local part=assets:CreateMeshPartAsync(Content.fromObject(mesh))
    part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false
    part.Material=Enum.Material.SmoothPlastic
    part:SetAttribute("Profile",name)
    cache[name]={part=part,mesh=mesh}
end
if game then
    task.defer(function()
        for _,name in ipairs({"Pear","Leaf","Flake"}) do
            if not pcall(bake,name) then break end
            task.wait()
        end
    end)
end
return Shapes
