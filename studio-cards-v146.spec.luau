-- Inspect the four main projectile pairs in the Studio client at two camera distances.
local test=game:GetService("StudioTestService")
local store=game.ReplicatedStorage
-- Check the vertex buffers supplied to Models.surface, not just palette metadata.
store.AceArt.Source=store.AceArt.Source:gsub("function Art.bake%(b,name%)",[=[
function Art.bake(b,name)
    if name:match("^[AK]_") then
        local suit=name:split("_")[2]
        local inks=if name:sub(1,1)=="A" then {plain=0x28659F,flame=0xBC426F,ice=0x577BAB,blue=0x171522}
            else {plain=0xE8E4FB,flame=0xFF335A,ice=0x653611,blue=0x141731}
        local ink=assert(inks[suit])
        local center,corners,feet={0,0},{0,0,0,0},{0,0}
        for _,p in ipairs(b.points) do
            local x,y,z,c=p[1],p[2],p[3],p[4]
            if suit=="blue" then assert(c~=0x914511,"old brown spade") end
            if c==ink then
                local side=z>0 and 1 or 2
                if math.abs(z)>.053 and math.abs(x)<.235 and math.abs(y)<.28 then
                    center[side]+=1
                    if y<-.21 and math.abs(x)<.118 then feet[side]+=1 end
                elseif math.abs(x)>.164 and math.abs(y)>.197 and math.abs(y)<.318 then
                    corners[(side-1)*2+(y>0 and 1 or 2)]+=1
                end
            end
        end
        assert(math.min(unpack(center))>=2 and math.min(unpack(corners))>=2,"missing print "..name)
        if suit=="blue" then assert(math.min(unpack(feet))>=2,"missing spade base "..name) end
        script:SetAttribute("Test_"..name,true)
        print("PRINT146",name,string.format("0x%%06X",ink),center[1],center[2])
    end
]=])
local probe=Instance.new("RemoteEvent")
probe.Name="SquadResult"
probe.Parent=store
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.SquadResult.OnServerEvent:Once(function(_,msg)
    print("SQUAD SERVER",msg)
    test:EndTest(msg)
end)
task.delay(94,function() test:EndTest("TIMEOUT") end)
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
game.StarterPlayer.StarterPlayerScripts.DuelClient.Source=[=[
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
    local Fx=require(storage.PlantEffects)
    local cards=require(storage.AceCards)
    local clothes=require(storage.AceWear)
    clothes.warm()
    local untilTime=os.clock()+12
    while not (clothes.ready and cards.kit(false).styles.blue.template and cards.kit(true,3).styles.blue.atlas) and os.clock()<untilTime do task.wait(.08) end
    assert(cards.kit(true).styles.blue.template and clothes.ready,"art not ready")
    local ids={"plain","flame","ice","blue"}
    local display=require(storage.DisplaySettings)
    display.apply()
    local v,cf=Vector3.new,CFrame.new
    local root=Instance.new("Folder",workspace)
    local camera=workspace.CurrentCamera
    local center=v(0,74,0)
    camera.CameraType=Enum.CameraType.Scriptable
    camera.FieldOfView=28
    camera.CFrame=CFrame.lookAt(center+v(0,11.25,25),center)
    camera.Focus=cf(center)
    local floor=Instance.new("Part",root)
    floor.Anchored=true
    floor.Material=Enum.Material.SmoothPlastic
    floor.Size=v(90,70,.15)
    floor.CFrame=camera.CFrame*cf(0,0,-35)
    floor.Color=Color3.fromRGB(53,85,94)
    local palette={"BCEAFF","FFD4E4","FCFDFF","FFDE83"}
    for outfit=2,3 do
    local model=models.clone("Double",true,outfit)
    model.PrimaryPart=model.Root
    model.Parent=root
    model:ScaleTo(2.02)
    model:PivotTo(cf(-7.21,69.6,0)*CFrame.Angles(0,-.5,0))
    for _,name in ipairs({"SilkTop","CrystalGlass","VelvetTails","VelvetLeft","GiltLens","FobChain",outfit==2 and "BowTie" or "BlueKnot","CrownLeaf"}) do
        assert(model:FindFirstChild(name),"missing "..name)
    end
    assert(model:GetAttribute("AceRank")== (outfit==2 and "K" or "A"))
    if outfit==3 then
        assert(model.PearlCape:IsA("MeshPart") and model.SapphireTie:IsA("MeshPart"))
        assert(model.BlueKnot.Color.B>model.BlueKnot.Color.R and model.SilverClover)
    end
    local all={}
    for i,id in ipairs(ids) do
        local k=cards.kit(false,outfit).styles[id]
        local royal=cards.kit(true,outfit).styles[id]
        assert(k.paper==royal.paper and k.rank==royal.rank)
        if outfit==3 then assert(k.paper==Color3.fromHex(palette[i])) end
        for _,style in ipairs({k,royal}) do
            local mesh=assert(style.template,"no art")
            assert(mesh:IsA("MeshPart") and not style.square)
            assert(math.abs(mesh.Size.X/mesh.Size.Y-.752/1.108)<.003,"nonstandard aspect")
            assert(mesh:GetAttribute("PrintedSuit")==id and mesh:GetAttribute("PipInk")==style.pip)
            assert(storage.AceArt:GetAttribute("Test_"..style.rank.."_"..id..(style.high and "_Royal" or "_Classic")))
            if id=="blue" then assert(style.pip==Color3.fromHex(outfit==3 and "171522" or "141731")) end
        end
        assert(royal.fragment and royal.atlas and royal.icon,"missing fifth art")
        local template=k.template
        k.template=nil
        local dummy=Fx.seed(root,1,3,id,nil,k)
        Fx.trail(dummy,{owner=1,vx=C.shotSpeed,vy=0,doubleIndex=1},1)
        dummy.spin=1
        Fx.spin(dummy,camera,.1,center)
        assert(dummy.core:GetAttribute("AceFallback") and dummy.core:FindFirstChild("CardPrint"))
        for _,mark in ipairs(dummy.core:GetChildren()) do
            assert(not mark.CanQuery and (mark.Position-center).Magnitude<1,"fallback warp")
        end
        k.template=template
        Fx.spin(dummy,camera,.15,center)
        assert(dummy.core:IsA("MeshPart") and not dummy.core:FindFirstChild("CardPrint"),"fallback conversion")
        Fx.retire(dummy,os.clock())
        for n=1,2 do
            local kit=cards.kit(true,outfit).styles[id]
            local shot=Fx.seed(root,1.13,3,id,nil,kit)
            shot.spin=n*.79
            Fx.trail(shot,{owner=1,vx=C.shotSpeed,vy=0,doubleIndex=n},1)
            for j=0,23 do
                local pos=center+camera.CFrame.RightVector*(10.04-(n-1)*2.33-(23-j)*C.shotSpeed*C.studsPerUnit/90)+camera.CFrame.UpVector*((2.5-i)*3.11)
                Fx.spin(shot,camera,j/90+.071*(n-1),pos)
            end
            assert(shot.core and not shot.core.CanCollide and not shot.core:GetAttribute("AceFallback"))
            assert(#shot.orbit==2 and #shot.wake.ghosts==3 and shot.wake.ribbon.on and shot.bow[2].line.Enabled)
            assert(shot.shineEnd and #shot.wake.bands==3 and #shot.wake.flecks==4)
            all[#all+1]=shot
        end
    end
    print("ACE146 study")
    local ratio=model:GetScale()
    print("ACE146 width",model.SilkTop.Size.X/ratio,model.VelvetTails.Size.Z/ratio)
    assert(model.SilkTop.Size.X/ratio<1.99 and model.VelvetTails.Size.Z/ratio<.90,"broad garment")
    local cloak=assert(model:FindFirstChild(outfit==2 and "CrimsonCape" or "PearlCape"))
    assert(cloak:GetAttribute("CapeSections")==12 and cloak.Size.X/ratio>2.77,"cape profile")
    assert(model.Tailcoat.Size.X/ratio<.69 and model.Tailcoat.Size.Z/ratio<.62 and model.SilkLapel:IsA("MeshPart"))
    local actor={skin=outfit,parts={{part=cloak,bind=cloak.CFrame}},bank=.4,headTilt=0,life=1,firstDeal=.32,secondDeal=.44}
    clothes.bind(actor)
    clothes.pose(actor,cf(),0,0,0,0)
    local st=actor.mantle
    local untilCape=os.clock()+4
    while not st.mesh and os.clock()<untilCape do task.wait(.05) end
    assert(st.mesh and cloak:GetAttribute("ClothLive"),"no live cloak")
    local function read(i)
        local node=st.design.rows[i][8]
        return st.mesh:GetPosition(st.ids[node.front])+st.design.center
    end
    local shoulder,mid,hem=read(1),read(7),read(15)
    local drift,swing,opposed=0,0,false
    for tick=0,59 do
        local t=tick/60
        if tick==19 then actor.bank=-.81 actor.turnLoad=-.69 end
        if tick==33 then actor.blowAt=t actor.drones={} end
        clothes.pose(actor,cf(),t,0,.87,0)
        assert((shoulder-read(1)).Magnitude<.0001,"collar drift")
        drift=math.max(drift,(read(15)-hem).Magnitude)
        swing=math.max(swing,((read(15)-hem)-2*(read(7)-mid)).Magnitude)
        if (read(7).Y-mid.Y)*(read(15).Y-hem.Y)<0 then opposed=true end
    end
    assert(drift>.31 and swing>.21,"rigid cape")
    display.reduce=true display.apply()
    clothes.pose(actor,cf(),1.1,0,1,0)
    assert((read(15)-hem).Magnitude<.0001,"reduce cape")
    display.reduce=false display.apply()
    print("CLOTH146",outfit,"pinned, hem travel",drift,"differential",swing,"opposed",opposed)
    assert(#all==8)
    for _,p in ipairs(all) do Fx.retire(p,os.clock()) end
    model:Destroy()
    end
    -- Inspect the eight fifth-tier plates without a flash over the ink.
    for outfit=2,3 do
        for i,id in ipairs(ids) do
            local kit=cards.kit(true,outfit).styles[id]
            local card=cards.makeCard(kit,root,"OriginalPrint")
            local p=camera.CFrame*cf((i-2.5)*4.44,(2.5-outfit)*5.96,-27)
            cards.setCard(card,p,4.82,0)
        end
    end
    print("ACE146 PLATES")
    task.wait(.12)
    root:Destroy()
    return "PASS V146 12-section K and A capes, pinned collars, air and turning response, reduced mode, separate K and A fits, 16 double-sided rectangular prints and actual corner, center and spade inks, split tails, four suits, two cards in each pair, textured wakes and three near echoes and tip arc, fallback marks and live mesh swap"
end
local ok,msg=xpcall(run,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(42) end
print("DONE")
