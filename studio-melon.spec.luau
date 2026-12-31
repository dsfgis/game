-- Studio task only. Set deterministic starting positions and one real lethal
-- contact per match in the transient test server. Never saved with the place.
local svc=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent")
probe.Name="ShowProbe"
probe.Parent=game.ReplicatedStorage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
local probe=Storage.ShowProbe
local create,step=Combat.startDuel,Combat.step
Combat.startDuel=function(choices,headings)
    local s=create(choices,headings)
    local a,b=s.balls[1],s.balls[2]
    a.vx,a.vy,b.vx,b.vy=0,0,0,0
    a.x,b.x,a.nextShot,b.nextShot=74,150,.62,math.huge
    a.load="whole"
    b.hp=219
    return s
end
Combat.step=function(s,dt)
    step(s,dt)
    local a,b=s.balls[1],s.balls[2]
    if a.thrown=="giant" then s.firedGiant=true end
    if s.firedGiant then a.load="whole"
    elseif s.time>.64 and a.rounds<3 then a.load="slice" end
end
probe.OnServerEvent:Connect(function(p,key,data)
    if key=="seat" and not membership[p] and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
        outdoors[p]=true
        local c=courts[1]
        p.Character:PivotTo(CFrame.new(c.pad.Position+Vector3.new(0,4,0)))
        join(c,p,true)
    elseif key=="finish" then
        print("SHOW SERVER",data)
        test:EndTest(data)
    end
end)
task.delay(33,function() test:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[=[
local probe=Storage:WaitForChild("ShowProbe")
local api=require(Storage.Melon)
local sound=require(Storage.CourtAudio)
local draw=api.draw
local seen,shots={},{}
local function record(u,stage,index,center)
    if seen[index] then return end
    seen[index]=true
    local root=stage or u.model
    local frame=CFrame.new(center or u.now)
    local parts=root:GetDescendants()
    if index==6 then
        for _,p in ipairs(u.model:GetDescendants()) do table.insert(parts,p) end
    end
    for _,p in ipairs(parts) do
        if p:IsA("BasePart") and p.Transparency<.89 and p.LocalTransparencyModifier<.98 then
            local cf=frame:ToObjectSpace(p.CFrame)
            local v={p.Size.X,p.Size.Y,p.Size.Z,cf:GetComponents(),}
            for n,x in ipairs(v) do v[n]=string.format("%.5f",x) end
            local geom=p:IsA("MeshPart") and (p.Name:find("^Leaf%d") and "Blade" or p.Name=="Juice" and "oval" or p.Name:find("RindShard") and "Shard" or p.Name=="Spring" and "Coil" or p.Name=="Cradle" and "Basket" or p.Name=="Gourd" and "Rind" or p.Name:find("Wedge") and "Crescent" or p.Parent.Name=="Drop_slice" and "Crescent" or "Striped") or "oval"
            if p:GetAttribute("CourtFinish")=="CourtBloom" then geom="Bloom" end
            print("MPOSE",index,geom,p.Name,p.Color:ToHex(),table.concat(v," "))
        end
    end
end
api.draw=function(s,now)
    draw(s,now)
    if not s.seat then return end
    local u=s.actors[1]
    local b=s.snapshot and s.snapshot[1]
    if s.phase=="intro" then seen.intro=u.showPose~=nil end
    if not b then return end
    local t=s.sim
    if t>.04 and t<.27 then
        record(u,nil,1)
        local m=u.model
        if not seen.cradle then
            print("CRADLE CHECK",m.Cradle:GetAttribute("CourtFinish"),u.gourdParts.slots.Cradle.key,m:FindFirstChild("LoadedStem"))
            seen.cradle=m.Cradle:GetAttribute("CourtFinish")=="CourtBasket" and m:FindFirstChild("LoadedStem")~=nil
        end
        assert((m.Hinge.Position-m.HingeSocket.Position).Magnitude<.01 and (m.Catch.Position-m.CatchCollar.Position).Magnitude<.01)
        seen.spring=m:FindFirstChild("Spring") and m.Spring:IsA("MeshPart") and m.Cradle:IsA("MeshPart") and m.Loaded.Size.X>2
    end
    if s.root:FindFirstChild("HarvestSlice",true) then seen.stale=true end
    local shard=s.fruitFX.root:FindFirstChild("RindShard1")
    if shard and shard.Transparency<.95 then
        seen.shatter=true
        if t>2.80 and t<2.94 then record(u,s.fruitFX.root,5,s.actors[2].now) end
    end
    if s.root:FindFirstChild("MelonDamage",true) and s.root:FindFirstChild("FruitSpray",true) then seen.spray=true end
    local combo=View.reward()
    if combo and combo.text:find("三连击") and combo.text:find("39") then seen.combo=true end
    if b.rounds>0 then seen["round"..b.rounds]=true end
    if b.thrown=="giant" and b.thrownAt and t-b.thrownAt>=.072 and t-b.thrownAt<.24 then
        local giant=s.fruitFX.root:FindFirstChild("Drop_giant")
        if giant and giant:FindFirstChild("Pulp") then
            record(u,giant,6,u.now:Lerp(giant.Pulp.Position,.56))
            seen.large=giant.Pulp.Size.X>3.5
        end
    end
    if b.rounds==3 and charge.Text:find("3/3",1,true) then seen.full=true end
    if t>1.46 and t<1.77 then record(u,nil,2) end
    if b.raiseAt and u.mood=="launch" and u.model:FindFirstChild("OpenTop").Transparency<.08 then
        assert(u.model.Gourd:GetAttribute("CourtFinish")=="CourtBloom","missing hollow launch rind")
        if u.model:FindFirstChild("RisingFruit") and u.model.RisingFruit.Transparency<.1 then seen.emerge=true end
        seen.open=true
        seen.height=math.max(seen.height or 0,u.model.Gourd.Size.Y)
        if (t-b.raiseAt)>.33 and (t-b.raiseAt)<.46 then record(u,nil,3) end
    end
    for _,item in ipairs(s.fruit or {}) do shots[item.id]=item.fruit end
    local wet=s.root:FindFirstChild("WatermelonJuice",true)
    if wet and s.snapshot[2].inJuice then
        seen.wet=true
        assert(not wet.CanCollide and not wet.CanQuery and not wet.CanTouch and wet.Transparency<1)
        if t-s.puddles[1].at>.09 and t-s.puddles[1].at<.19 then record(u,s.fruitFX.root,4,s.actors[2].now) end
    end
    if s.result and not wet then seen.clean=true end
    if s.show and s.show.kind=="Melon" then
        local sfx=s.show.root
        local t=s.show.t
        if t>.78 and t<1.55 and u.showPose and u.showPose.spin<-1 then
            seen.flip=seen.flip or (u.showPose.pos.Y-u.to.Y>3 and sfx:FindFirstChild("SpinSpray",true))
        end
        if t>1.87 and t<2.049 then
            local m=u.model
            seen.drive=seen.drive or (m.Loaded.Transparency<.1 and m.Loaded.Size.X>3.7 and m.Cradle.CFrame.UpVector.Y<-.73)
        end
        if t>2.05 and t<2.55 then
            seen.finish=seen.finish or (sfx:FindFirstChild("FlyingRind1",true) and sfx:FindFirstChild("Juice",true))
            assert(not sfx:FindFirstChild("WatermelonJuice",true) and not sfx:FindFirstChild("Drop_whole",true))
        end
        if t>=2.7 then seen.release=not sfx:FindFirstChild("FruitCourt",true) end
    end
    if u.mood=="cheer" then seen.cheer=true end
end
local function waitFor(check,reason,seconds)
    local start=os.clock()
    repeat
        Run.RenderStepped:Wait()
        if check() then return end
    until os.clock()-start>(seconds or 6)
    error(reason.." phase "..tostring(state.phase))
end
local function phase(id) waitFor(function() return state.phase==id end,id) end
local function run()
    phase("house")
    task.wait(2)
    for j=1,12 do
        probe:FireServer("seat")
        task.wait(.3)
        if state.phase=="choose" then break end
    end
    phase("choose")
    assert(root:FindFirstChild("GardenDeck") and root.GardenDeck:FindFirstChild("Seed_Melon"),"missing card")
    emit("choose","Melon")
    phase("intro")
    phase("launch")
    assert(seen.intro,"no entry")
    local factory=require(Storage.PlantModels)
    local counts=0
    for _,kind in ipairs({"Pea","Double","Nut"}) do
        local actor=factory.clone(kind,true)
        local model=factory.clone(kind)
        for _,p in ipairs(actor:GetChildren()) do
            if p:IsA("MeshPart") and p:GetAttribute("CourtFinish") then counts+=1 end
        end
        for _,p in ipairs(model:GetChildren()) do
            assert(not p:GetAttribute("CourtFinish"),"arena finish leaked into picker")
        end
        actor:Destroy()
        model:Destroy()
    end
    local gourd=factory.clone("Melon",true)
    local card=factory.clone("Melon")
    print("MESH CHECK",counts, factory.worn(4)~=nil,factory.worn("leaf")~=nil,gourd.Gourd:GetAttribute("CourtFinish"),gourd.Leaf1:GetAttribute("CourtFinish"),gourd.Loaded:GetAttribute("CourtFinish"))
    assert(gourd.Gourd:GetAttribute("CourtFinish")=="CourtRind" and gourd.Leaf1:GetAttribute("CourtFinish")=="CourtBlade","missing arena melon")
    print("BASKET CHECK",gourd.Cradle:GetAttribute("CourtFinish"),gourd.LoadedStem.Name)
    assert(gourd.Loaded:GetAttribute("CourtFinish")=="CourtStriped" and not card.Gourd:GetAttribute("CourtFinish"),"melon surface separation")
    gourd:Destroy()
    card:Destroy()
    -- Two single-surface necks replace the six short cylinders.
    -- Both head crests now use unique court silhouettes.
    assert(counts==17 and factory.worn(4) and factory.worn("leaf"),"missing actor finishes or shell stages")
    emit("launch",0)
    phase("fight")
    local stage=workspace:WaitForChild("DuelCourt_"..state.field.id,2)
    task.wait(.17)
    assert(state.balls[1].hp==1008 and life[1].hp.Text=="1008 / 1008","melon HP "..life[1].hp.Text)
    assert(charge.Visible and charge.Text:find("0/3",1,true),"missing count")
    assert(life[1].icon:FindFirstChild("Portrait") and life[1].face:FindFirstChild("Peel"),"missing melon portrait")
    assert(not steer.Visible and modeButton.Visible and root.GardenCounter.Visible,"missing battle icons")
    assert(#root.GardenCounter:GetChildren()==3 and root.GardenCounter.Charge1:FindFirstChild("Flesh"),"three slices")
    emit("melonAim",{x=150,y=80})
    waitFor(function()return state.time>=3 end,"waiting for normal attacks")
    assert(root.GardenCounter.Charge1:FindFirstChild("Pip") and not root.GardenCounter.Charge2:FindFirstChild("Pip"),"slice lights")
    assert(View.health(2)==144,"expected normal and slice damage "..tostring(View.health(2)))
    assert(state.pieces==nil and state.balls[1].rounds==1,"one completed volley")
    waitFor(function() return state.phase=="result" end,"waiting for KO",9)
    assert(seen.cradle,"missing cradle surface or peduncle")
    assert(seen.spring and seen.full and seen.large and not seen.stale,"rig or volley HUD failed")
    assert(seen.round1 and seen.round2 and seen.round3 and seen.shatter and seen.spray and seen.combo,"missing shatter, combo or spray")
    waitFor(function() return actions.Visible and seen.cheer end,"victory")
    assert(seen.emerge,"did not see fruit rise out of crown")
    assert(seen.open and seen.height>3 and seen.wet and seen.clean,"rig, juice or cleanup "..tostring(seen.wet))
    assert(seen.flip and seen.drive and seen.finish and seen.release and state.result==1,"dunk cinematic")
    print("MELON DUNK PASS",state.result)
    local counts={slice=0,whole=0,giant=0}
    for _,kind in pairs(shots) do counts[kind]+=1 end
    assert(counts.slice==9 and counts.whole==2 and counts.giant==1,"wrong flights "..counts.whole.."/"..counts.slice.."/"..counts.giant)
    for _,id in ipairs({"melonThrow","melonLift","melonSmash","melonPop","melonCharge"}) do
        assert(sound.source(id)=="本地","audio "..id..sound.source(id))
    end
    emit("again")
    phase("choose")
    assert(not stage.Parent and not charge.Visible,"rematch leak")
    return "PASS Melon card, aerial double flip, dunk, aimed whole, 9 shards in 3 volleys, combos and damage text, 1 big launch, spring and basket, top opens, juice debuff, 5 local clips, KO, victory, cleanup"
end
local ok,res=pcall(run)
local message=ok and res or "CLIENT ERROR "..tostring(res)
print("MelonCheck",message)
probe:FireServer("finish",message)
]=]
print("MelonCheck START")
local result=svc:ExecutePlayModeAsync({audio=true})
print("MelonCheck RESULT",result)
if result==nil then task.wait(33) end
print("DONE")
