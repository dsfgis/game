-- Drive real snapshots through the local client. Track successful mesh swaps in the test instance only.
local test=game:GetService("StudioTestService")
local store=game.ReplicatedStorage
local probe=Instance.new("RemoteEvent")
probe.Name="SquadResult"
probe.Parent=store
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.SquadResult.OnServerEvent:Once(function(_,msg)
    print("SQUAD SERVER",msg)
    test:EndTest(msg)
end)
task.delay(55,function() test:EndTest("TIMEOUT") end)
]=]
for _,m in ipairs({store.CourtView,store.PlantEffects}) do
    m.Source=m.Source:gsub("os%.clock%(%)","(script:GetAttribute('TestNow') or os.clock())")
end
store.CourtView.Source=store.CourtView.Source:gsub("return View%s*$",[=[
function View.capture(t,observer)
    local scene=observer and spectators[99] or active
    draw(scene,t)
    return scene
end
return View
]=])
store.PlantWear.Source=store.PlantWear.Source:gsub("part:ApplyMesh%(template%)",[[
    part:ApplyMesh(template)
    part:SetAttribute("TestApplied",template:GetAttribute("SugarPaint") or template.Name)
    part:SetAttribute("TestWear",template:GetAttribute("SugarWear")==true)
    part:SetAttribute("TestCount",(part:GetAttribute("TestCount") or 0)+1)
]])
local baseline=not store.CandyPea.Source:find("wornLeaf",1,true)
game.StarterPlayer.StarterPlayerScripts.DuelClient.Source="local baseline="..tostring(baseline).."\n"..[=[
local storage=game.ReplicatedStorage
local function run()
    local C=require(storage.Combat)
    local models=require(storage.PlantModels)
    local View=require(storage.CourtView)
    local service=game:GetService("RunService")
    service:UnbindFromRenderStep("GardenCourt")
    models.prepareCourt()
    local deadline=os.clock()+18
    while not (models.courtReady("Pea") and models.courtReady("Double")) and os.clock()<deadline do task.wait(.08) end
    assert(models.courtReady("Pea"),"models not prepared")
    local candy=require(storage.CandyPea)
    local Display=require(storage.DisplaySettings)
    local wear=require(storage.PlantWear)
    local base=Instance.new("Part")
    base.TopSurface=Enum.SurfaceType.Smooth
    base.Size=Vector3.new(70,1,68)
    base.Position=Vector3.new(0,69.5,0)
    base.Anchored=true
    base.Color=Color3.fromRGB(71,122,68)
    base.Parent=workspace
    local cam=workspace.CurrentCamera
    local function photo(label)
        cam.CameraType=Enum.CameraType.Scriptable
        cam.FieldOfView=30
        local target=Vector3.new(-9.333,71.85,-.8)
        cam.CFrame=CFrame.lookAt(target+Vector3.new(3.3,7.75,8.6),target)
        cam.Focus=CFrame.new(target)
        print("VERIFY136",label)
        task.wait(9)
    end
    local now=101
    local levels={100,81,80,61,60,41,40,21,20,7,41,59,90,19,100}
    local damaged={Rosette=4,LeafLeft=2,LeafRear=3,LeafFar=4}
    local bad,wrongToes,total,helpers,wrongSpawn=0,0,0,0,0
    local brows={0,0,0}
    local function checkBlades(u,flavor,stage)
        local n,parts,feet=0,0,0
        for _,item in ipairs(u.parts) do
            local p=item.part
            local applied=p:GetAttribute("TestApplied")
            if damaged[p.Name] then
                parts+=1
                local cut=stage>=damaged[p.Name]
                if flavor then
                    local expected="Rosette"..flavor
                    assert(p:GetAttribute("SugarPaint")==expected,"wrong palette "..p.Name)
                    if applied=="Wear" then bad+=1 end
                    if not baseline then
                        assert((applied or expected)==expected,"cross-skin swap "..p.Name.." "..tostring(applied))
                        assert((p:GetAttribute("TestWear")==true)==cut,"wear state "..stage.." "..p.Name)
                        assert(not p.CanCollide and not p.CanTouch and not p.CanQuery,"cosmetic collision")
                    end
                elseif cut then assert(applied=="Wear","stock wear missing "..p.Name) end
                if applied=="Wear" or p:GetAttribute("TestWear") then n+=1 end
            elseif p.Name=="CreamToe" or p.Name=="SugarBead" then
                feet+=1
                if applied then wrongToes+=1 end
                if not baseline then
                    assert(not applied,"overwrote cream")
                    assert(p:GetAttribute("Sculpt") and p.Transparency<1,"lost cream")
                end
            end
        end
        assert(parts==4 and (not flavor or feet>=8),"missing decoration "..feet)
        if not baseline then assert(n==({0,0,1,2,4})[stage+1],"count "..n) end
        if not baseline and flavor then
            local kit=candy.kit(flavor,false)
            for _,p in ipairs(u.faceBits) do
                if p.Transparency<1 and (p.Name=="LeafBrow" or p.Name=="SqueezeLid" or p.Name=="JoyLid" or p.Name=="DazedEye") then
                    local expected=p.Name=="LeafBrow" and kit.brow or kit.ink
                    local col=p.Color
                    assert(math.max(math.abs(col.R-expected.R),math.abs(col.G-expected.G),math.abs(col.B-expected.B))<=.004,"palette "..p.Name)
                    if p.Name=="LeafBrow" then brows[flavor]+=1 end
                end
            end
        end
        return n
    end
    for run=1,(baseline and 1 or 9) do
        local form=1+(run-1)%3
        Display.reduce=run>6
        Display.effects=run>3 and 1 or 2
        Display.apply()
        local s=C.new({"Pea","Pea"},{0,math.pi})
        local a,b=table.unpack(s.balls)
        a.x,a.y,a.vx,a.vy,a.manual=42,74,0,0,true
        b.x,b.y,b.vx,b.vy,b.manual=158,74,0,0,true
        a.aim,b.aim=0,math.pi
        a.nextShot,b.nextShot=0,0
        local other=run%3==0 and 3 or (run%3==1 and 1 or 2)
        local packet={field={id=99,x=0,y=70,z=0,scale=C.studsPerUnit},phase="fight",seat=1,
            looks={{skin=3,form=form,tier=run>6 and 1 or 5,effects=run<=3},{skin=other,form=1,tier=1,effects=true}},
            generation=run,balls=s.balls,events=s.events,shots=s.shots}
        local function render()
            now+=1/30
            s.time=now-100
            storage.CourtView:SetAttribute("TestNow",now)
            storage.PlantEffects:SetAttribute("TestNow",now)
            packet.time=s.time
            View.display(packet)
            return View.capture(now,false)
        end
        local scene=render()
        for step,hp in ipairs(levels) do
            a.hp,a.maxHP=hp,100
            b.hp,b.maxHP=hp,100
            a.iceUntil=step==8 and s.time+1 or nil
            a.aim=(step==9 and .05 or .77*step)
            scene=render()
            if step==9 and (run==1 or run==3) then
                for j=1,16 do scene=render() end
                photo(run==1 and "PINK 20" or "BLUE 20")
            end
            local stage=wear.level(hp/100)
            for seat,u in ipairs(scene.actors) do
                assert(u.stage==stage,"stage "..tostring(u.stage).." hp "..hp)
                local n=checkBlades(u,seat==1 and form or other==3 and 1 or nil,stage)
                if baseline and seat==1 then print("LEAF136",hp,n,bad,wrongToes) end
                total+=1
            end
        end
        a.hp=15
        a.fired,a.hits,s.shotId=4,2,4
        a.sprouts={{id=1,x=34,y=33},{id=2,x=104,y=37},{id=3,x=193,y=52},{id=4,x=135,y=122}}
        if run%2==1 then render() end
        assert(C.special(s,1,0))
        scene=render()
        local owner=scene.actors[1]
        assert(owner.fieldHelmet,"missing cake")
        for _,p in pairs(owner.squad.plants) do
            helpers+=1
            if not p.model:FindFirstChild("Pastry",true) or not p.candy or p.candy.form~=form then wrongSpawn+=1 end
            if not baseline then
                assert(p.model:FindFirstChild("Pod"):GetAttribute("SugarPaint")=="Pod"..form,"stock helper")
                assert(p.model:FindFirstChild("Rosette"):GetAttribute("SugarPaint")=="Rosette"..form,"helper leaf")
                local actual,expected=p.leaves[1].Color,owner.candy.light
                -- BasePart colours may be rounded to 8-bit when assigned.
                assert(math.max(math.abs(actual.R-expected.R),math.abs(actual.G-expected.G),
                    math.abs(actual.B-expected.B))<=.004,"sprout palette "..tostring(actual).." vs "..tostring(expected))
            end
        end
        a.nextSquad,a.squadSeeds,a.squadIndex=nil,nil,nil
        scene=render()
        assert(not owner.fieldHelmet and owner.model:FindFirstChild("Pastry",true).LocalTransparencyModifier==0,"hat restore")
        View.display({phase="garden"})
        assert(not workspace:FindFirstChild("DuelCourt_99"),"orphaned actors")
        print("LEAF136 RUN",run,total,bad,wrongToes,helpers,wrongSpawn)
        task.wait()
    end
    if baseline then
        assert(bad>0 and wrongToes>0 and wrongSpawn==4)
        return "BASELINE reproduced stock leaves, replaced frosting and four stock helpers"
    end
    print("BROWS136",table.unpack(brows))
    for i=1,3 do assert(brows[i]>0,"missing brow test "..i) end
    assert(bad==0 and wrongToes==0 and helpers==36 and wrongSpawn==0)
    return "PASS "..total.." health states, "..helpers.." helpers, stock, cap, dual skin, cold, heal, helmet and cleanup"
end
local ok,msg=xpcall(run,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(38) end
print("DONE")
