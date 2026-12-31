-- Local, unsaved Studio exercise of both player and spectator presentation.
local test=game:GetService("StudioTestService")
local store=game.ReplicatedStorage
local result=Instance.new("RemoteEvent",store)
result.Name="FrostResult"
local scripts=game.StarterPlayer.StarterPlayerScripts
for _,o in ipairs(game:GetDescendants()) do
    if o:IsA("LuaSourceContainer") and (o:IsDescendantOf(store) or o:IsDescendantOf(scripts) or o:IsDescendantOf(game.ServerScriptService)) then
        local f,why=loadstring(o.Source)
        assert(f,o.Name.." "..tostring(why))
    end
end
print("FROST compiled")
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.FrostResult.OnServerEvent:Once(function(_,msg) print("FROST SERVER",msg) test:EndTest(msg) end)
task.delay(182,function() test:EndTest("TIMEOUT") end)
]=]
-- Record the authored shape key before an effect is renamed by a shot.
store.GardenFX.Source=store.GardenFX.Source:gsub("p.Size=source.Size%*size",'p:SetAttribute("ProbeName",name) p.Size=source.Size*size')
scripts.DuelClient.Source=[=[
local function run()
    local S=game.ReplicatedStorage
    local factory=require(S.PlantModels)
    local gui=require(S.GardenUI)
    local cast=require(S.GardenCast)
    local fx=require(S.GardenFX)
    local display=require(S.DisplaySettings)
    local pane=Instance.new("Frame")
    local list={}
    for _,id in ipairs({"Pea","Double","Nut"}) do
        local win,m=gui.portrait(pane,id,true,1)
        list[id]=m
    end
    local views={}
    local function shot(form,phase)
        local v=views[form]
        local step=phase==0 and 0 or 2.09
        v.draw(step)
        v.draw(step+1.05)
        local count,actors,bullet=0,0,false
        local lines={}
        for _,slot in ipairs({v.m,v.w.CrystalPreview}) do
            for _,p in ipairs(slot:GetChildren()) do
                if p:IsA("BasePart") and p.Transparency<.99 and p.LocalTransparencyModifier<.99 then
                    local kind=(p:IsA("MeshPart") and (p:GetAttribute("ProbeName") or p.Name)) or p.Shape.Name
                    if phase==0 then assert(kind=="Ball","non-round proxy "..kind.." "..p.Name) end
                    if slot==v.m then actors+=1 else count+=1 end
                    if p.Name=="CrownLance" then bullet=true end
                    local name=table.concat({"CARD",form,phase,kind,p.Name,tostring(p.Size),tostring(p.CFrame),tostring(p.Color),p.Transparency}," ")
                    table.insert(lines,name)
                    if #lines==10 then print(table.concat(lines,"\n")) table.clear(lines) end
                end
            end
        end
        if #lines>0 then print(table.concat(lines,"\n")) end
        print("STAGE shape",form,phase,actors,count,v.m:GetAttribute("Geometry"))
        assert(actors>=18 and count>=3 and bullet,"empty volley")
    end
    display.modelMode=2
    for form=1,2 do
        local w,m=gui.portrait(pane,"Frost",false,2,form)
        views[form]={w=w,m=m,draw=fx.frostPreview(w,m,true,form,true),root=m.PrimaryPart}
        shot(form,0)
    end
    display.modelMode=1
    local deadline=os.clock()+48
    repeat task.wait(.12) until cast.winter(1) and cast.winter(2) and fx.ready("Dawn") and fx.ready("Night") and factory.baseReady("Nut") or os.clock()>deadline
    task.wait(1.33)
    for form=1,2 do
        shot(form,1)
        assert(views[form].m:GetAttribute("Sculpted") and views[form].root==views[form].m.PrimaryPart)
    end
    for id,m in pairs(list) do
        local core=m:FindFirstChild(id=="Nut" and "Hull" or "Pod")
        assert(core and core:IsA("MeshPart"),"card failed to load "..id)
        core:Destroy()
    end
    task.wait(1.58)
    for id,m in pairs(list) do
        local core=m:FindFirstChild(id=="Nut" and "Hull" or "Pod")
        assert(core and core:IsA("MeshPart") and core.MeshSize.Magnitude>0,"card failed to recover "..id)
        print("STAGE restored",id)
    end
    pane:Destroy()
    return "PASS V186 portraits, cold and restored volleys, reattach Pea Double Nut"
end
local ok,msg=xpcall(run,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
game.ReplicatedStorage.FrostResult:FireServer(msg)
]=]
local finished=false
local watch=game:GetService("LogService").MessageOut:Connect(function(message)
    if string.match(message,"^FROST SERVER ") then finished=true end
end)
local answer=test:ExecutePlayModeAsync({})
print("FROST TEST",answer)
if not answer then
    local limit=os.clock()+88
    repeat task.wait(.5) until finished or os.clock()>=limit
end
watch:Disconnect()
