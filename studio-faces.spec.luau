-- Studio --task RunScript with localPlaceFile. Inject only into the temporary test session.
local svc=game:GetService("StudioTestService")
local report=Instance.new("RemoteEvent")
report.Name="PoseCheck"
report.Parent=game.ReplicatedStorage
local server=Instance.new("Script")
server.Source=[[
local t=game:GetService("StudioTestService")
game.ReplicatedStorage.PoseCheck.OnServerEvent:Once(function(_,msg) print("TESTSERVER",msg) t:EndTest({message=msg}) end)
task.delay(24,function() t:EndTest("TIMEOUT") end)
]]
server.Parent=game.ServerScriptService
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[[
local out={}
local function log(...) table.insert(out,table.concat({...}," ")) end
local ok,err=pcall(function()
local storage=game:GetService("ReplicatedStorage")
local models=require(storage.PlantModels)
local started=os.clock()
repeat
    task.wait()
    assert(os.clock()-started<18,"court skins never ready")
until models.courtReady("Double") and models.worn(4)
print("COURT SKINS READY",os.clock()-started)
-- Sample the same client rig used by a live match. Export transformed part
-- poses only. The offline renderer supplies triangles and camera lighting.
local fx=require(storage.PlantEffects)
local wear=require(storage.PlantWear)
local bind={}
local function output(index,kind,name,color,size,cf,values)
    local vals=values or {size.X,size.Y,size.Z,cf:GetComponents()}
    for j,n in ipairs(vals) do vals[j]=string.format("%.6f",n) end
    print(string.format("POSE %d %s %s %s %s",index,kind,name,color:ToHex(),table.concat(vals," ")))
end
local function emit(index,p)
    if not p:IsA("BasePart") or p.Transparency>=.98 then return end
    if p:IsA("MeshPart") then
        local data=bind[p]
        local scale=p.Size/data.size
        -- Measure the affine transform in bind axes (a rotated leaf may
        -- lengthen without changing its width, unlike a uniform model scale).
        local function at(v)
            return p.CFrame:PointToWorldSpace(data.frame:PointToObjectSpace(v*Rules.visualScale)*scale)
        end
        local o=at(Vector3.zero)
        local x,y,z=at(Vector3.xAxis)-o,at(Vector3.yAxis)-o,at(Vector3.zAxis)-o
        output(index,"surface",p.Name,p.Color,nil,nil,
            {1,1,1,o.X,o.Y,o.Z,x.X,y.X,z.X,x.Y,y.Y,z.Y,x.Z,y.Z,z.Z})
    elseif p:IsA("BasePart") then
        local mesh=p:FindFirstChildOfClass("SpecialMesh")
        if mesh then output(index,"oval",p.Name,p.Color,p.Size*mesh.Scale,p.CFrame*CFrame.new(mesh.Offset)) end
    end
end
local ids={"Pea","Double","Nut"}
for j,id in ipairs(ids) do
    local folder=Instance.new("Folder")
    local m=models.clone(id,true)
    assert(id=="Nut" and m.Hull:GetAttribute("CourtFinish") or id~="Nut" and m.Pod:GetAttribute("CourtFinish") and m.CrownLeaf:GetAttribute("CourtFinish"),"wrong court model "..id)
    m.PrimaryPart=m.Root
    m:ScaleTo(Rules.visualScale)
    m.Parent=folder
    bind={}
    for _,p in ipairs(m:GetChildren()) do
        if p:IsA("MeshPart") then bind[p]={frame=p.CFrame,size=p.Size} end
    end
    local yaw=id=="Nut" and 1.22 or .657
    local base=CFrame.Angles(0,-yaw,0)
    local u={model=m,kind=id,root=folder,facing=yaw,angle=yaw,now=Vector3.zero}
    fx.rig(u,1,Color3.new(1,1,1))
    for n=1,6 do
        local t=n*2+1
        u.life=({1,1,.91,.18,.64,0})[n]
        u.due=n==2 and t+.063 or nil
        u.primed=n==2 and id=="Nut"
        u.targetAngle=yaw+.43
        u.showPose=nil
        u.expressAt,u.guardAt,u.hit=nil,nil,nil
        u.finished=n>=5
        if n==3 then
            u.hit=t-.105
            wear.hit(u,{nx=1,ny=0,blocked=id=="Nut"},u.hit,false)
        end
        for frame=8,0,-1 do fx.pose(u,base,t-frame*.016,n==5) end
        local mood=u.mood
        if n==2 then assert(mood==(id=="Nut" and "focus" or "charge"),id.." charge "..mood) end
        if n==3 then assert(mood==(id=="Nut" and "grin" or "hurt"),id.." hit "..mood) end
        if n==4 then assert(mood=="grit") end
        if n==5 then assert(mood=="cheer") end
        if n==6 then assert(mood=="dizzy") end
        local count=0
        for _,it in ipairs(u.face.parts) do
            if it.name=="Eye" then count+=1 end
            if it.name=="Glint" and (n==6 or n==3 or n==5 and id~="Double") then
                assert(it.part.Transparency==1,"floating eye light "..id)
            end
        end
        assert(count==2,"missing eyes")
        for _,p in ipairs(u.faceBits) do
            assert(p.Anchored and not p.CanTouch and not p.CanQuery and not p.CanCollide)
        end
        local index=(j-1)*6+n
        print("FACEPOSE",index,id,mood,u.face.used)
        for _,p in ipairs(m:GetDescendants()) do emit(index,p) end
        for _,p in ipairs(u.faceBits) do emit(index,p) end
    end
    if id=="Double" then
        -- A shooter facing left must wink with the other eye. Neither the white
        -- reflection nor the smaller secondary glint can outlive a closed eye.
        u.life=1
        for side=-1,1,2 do
            u.facing=side==1 and 0 or math.pi
            local toward=CFrame.Angles(0,-u.facing,0)
            local at=16+side*.6
            fx.pose(u,toward,at,false)
            fx.pose(u,toward,at+.09,true)
            assert(u.face.wink==side,"wink on far side")
            local count=0
            for _,it in ipairs(u.face.parts) do
                if it.name=="Glint" or it.name=="Eye" then
                    assert(it.part.Transparency==(it.side==side and 1 or 0),"incorrect closed eye")
                    count+=1
                end
            end
            assert(count==6)
        end
    end
    local peak=#u.faceBits
    u.finished,u.life=false,1
    for it=1,80 do
        u.primed=it%4==1
        u.showPose={intro=(it%16)/10,pos=Vector3.zero,tilt=0,spin=0,squash=0,mouth=0,flick=0}
        fx.pose(u,base,20+it*.016,false)
    end
    assert(#u.faceBits<=math.max(peak,12),"face pool grew unbounded")
    folder:Destroy()
end
log("PASS 18 face samples, three rigs, mirrored winks, no exposed glints, non-interactive parts and bounded pool")
end)
if not ok then log("CLIENT ERROR",tostring(err)) end
local text=table.concat(out," | ")
print("FaceCheck",text)
game.ReplicatedStorage:WaitForChild("PoseCheck"):FireServer(text)
]]

print("FaceCheck START")
print("FaceCheck RESULT",svc:ExecutePlayModeAsync({audio=true}))
task.wait(24)
print("DONE")
