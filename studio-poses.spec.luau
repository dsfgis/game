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
task.wait(4)
local models=require(storage.PlantModels)
-- Sample the same client rig used by a live match. Export transformed part
-- poses only. The offline renderer supplies triangles and camera lighting.
local fx=require(storage.PlantEffects)
local folder=Instance.new("Folder")
local m=models.clone("Pea")
m.PrimaryPart=m.Root
m:ScaleTo(Rules.visualScale)
m.Parent=folder
local bind={}
for _,p in ipairs(m:GetChildren()) do
    if p:IsA("MeshPart") then bind[p]={frame=p.CFrame,size=p.Size} end
end
local yaw=.61
local base=CFrame.Angles(0,-yaw,0)
local u={model=m,kind="Pea",root=folder,facing=yaw,due=1}
fx.rig(u,1,Color3.new(1,1,1))
local scene={actors={u},seat=1,root=folder}
local function output(index,kind,name,color,size,cf,values)
    local vals=values or {size.X,size.Y,size.Z,cf:GetComponents()}
    for j,n in ipairs(vals) do vals[j]=string.format("%.6f",n) end
    print(string.format("POSE %d %s %s %s %s",index,kind,name,color:ToHex(),table.concat(vals," ")))
end
local function emit(index,p)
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
local shots={[-22]=1,[-8]=2,[0]=3,[5]=4,[21]=5}
local exit
for i=-23,21 do
    local now=1+i/100
    if i==0 then
        u.due=1.8
        fx.receive(scene,{{id=1,kind="fire",seat=1,nx=math.cos(yaw),ny=math.sin(yaw),t=1}},now,true,now)
    end
    fx.pose(u,base,now,false)
    local n=shots[i]
    if n then
        for _,p in ipairs(m:GetDescendants()) do emit(n,p) end
        if i==0 then exit=(u.muzzle.CFrame*CFrame.new(.47*u.muzzle.Size.X,0,0)).Position end
        if i==0 or i==5 then
            -- Stationary shooter and ideal flight, before snapshot interpolation.
            local origin=base*Vector3.new(Rules.muzzle*Rules.studsPerUnit,2.53,0)
            local pos=origin+base.RightVector*(i/100*Rules.shotSpeed*Rules.studsPerUnit)+(exit-origin)*(1-i/6.5)^2
            local cam={CFrame=CFrame.lookAt(Vector3.new(.36,5.85,13),Vector3.new(.36,1.78,0))}
            local shot=fx.seed(folder,2*Rules.shotRadius*Rules.studsPerUnit,0)
            shot.spin=.79
            fx.spin(shot,cam,i/100,pos)
            output(n,"surface","PeaSkin",shot.body.Color,shot.body.Size,shot.body.CFrame)
            emit(n,shot.glint)
            emit(n,shot.spark)
        end
    end
end
-- A fixed camera watches the same two movement passes. Use 60 Hz for
-- the simulated poses, sample every other pose, and pause to change aim.
u.fire,u.charged,u.due,u.sways=nil,nil,nil,nil
for i=0,167 do
    local j=i%84
    local dir=i<84 and 1 or -1
    local x=dir*(math.min(j,56)-28)*Rules.speed*Rules.studsPerUnit/60
    local turn=math.clamp((j-58)/20,0,1)
    local sweep=turn*turn*(3-2*turn)
    u.facing=math.pi*.5+dir*(2*sweep-1)*(math.pi*.5-.36)
    u.speed=j<56 and .75 or 0
    u.motion=dir==1 and 0 or math.pi
    u.turnLoad=dir*math.sin(sweep*math.pi)
    local cf=CFrame.new(x,.055,0)*CFrame.Angles(0,-u.facing,0)
    fx.pose(u,cf,4+i/60,false)
    if i%2==0 then
        for _,p in ipairs(m:GetDescendants()) do emit(100+i/2,p) end
    end
end
folder:Destroy()
log("PASS five launch samples and 84 movement frames")
end)
if not ok then log("CLIENT ERROR",tostring(err)) end
local text=table.concat(out," | ")
print("CourtPoseCheck",text)
game.ReplicatedStorage:WaitForChild("PoseCheck"):FireServer(text)
]]

print("CourtPoseCheck START")
print("CourtPoseCheck RESULT",svc:ExecutePlayModeAsync({audio=true}))
task.wait(21)
print("DONE")
