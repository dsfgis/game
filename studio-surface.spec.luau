-- Run only on the temporary Play copy. Exercise the actual client renderer on a built court.
local svc=game:GetService("StudioTestService")
local remote=Instance.new("RemoteEvent",game.ReplicatedStorage)
remote.Name="TurfProbe"
local report=Instance.new("Script")
report.Source=[=[
local t=game:GetService("StudioTestService")
game.ReplicatedStorage.TurfProbe.OnServerEvent:Once(function(_,message)
    print("CourtSurfaceCheck",message)
    t:EndTest(message)
end)
task.delay(26,function() t:EndTest("TIMEOUT") end)
]=]
report.Parent=game.ServerScriptService
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
local source,n=client.Source:gsub("channel%.OnClientEvent:Connect%(redraw%)","local liveView=channel.OnClientEvent:Connect(redraw)")
assert(n==1)
client.Source=source.."\n"..[=[
local function probe()
    task.wait(2)
    liveView:Disconnect()
    local ground=require(Storage.CourtSurface)
    local residue={JuiceStain=true,JuiceRim=true,JuiceSpot=true,ElementPrint=true,ElementSpot=true}
    local fx=require(Storage.PlantEffects)
    local field
    for _,p in ipairs(workspace.Garden:GetChildren()) do
        if p.Name=="DuelBounds" and math.abs(p.Position.X)<.01 and math.abs(p.Position.Z+96)<.01 then
            field=Rules.field(801,p)
            break
        end
    end
    assert(field,"no field")
    local meadow,fields=nil,0
    for _,p in ipairs(workspace.Garden:GetChildren()) do
        if p.Name=="DuelBounds" then
            local layer=assert(p:WaitForChild("MeadowCover",5),"missing grass surface")
            assert(not layer.CanCollide and not layer.CanTouch and not layer.CanQuery and not layer.CastShadow)
            assert(math.abs(p.Position.Y-layer.Position.Y-.163)<.001)
            assert(p.Size.X==layer.Size.X and p.Size.Z==layer.Size.Z)
            local printImage=assert(layer.MownGrass.TextureContent.Object,"empty grass")
            assert(not meadow or meadow==printImage,"duplicate grass resource")
            meadow=printImage
            fields+=1
        end
    end
    assert(fields>0 and meadow.Size==Vector2.new(896,640))
    local core=meadow:ReadPixelsBuffer(Vector2.new(448,320),Vector2.new(1,1))
    local edge=meadow:ReadPixelsBuffer(Vector2.zero,Vector2.new(1,1))
    assert(buffer.readu8(core,1)>buffer.readu8(edge,1) and buffer.readu8(core,3)==255,"grass texture")
    local function rgb(pixel)
        return string.format("%02x%02x%02x",buffer.readu8(pixel,0),buffer.readu8(pixel,1),buffer.readu8(pixel,2))
    end
    local bloom=meadow:ReadPixelsBuffer(Vector2.new(37,42),Vector2.new(1,1))
    assert(rgb(core)=="82c455" and rgb(edge)=="378048","V85 court grass colours")
    assert(rgb(bloom)=="d69735" and buffer.readu8(bloom,3)==255,"V85 pollen swatch")
    print("MEADOWCHECK PASS",fields,meadow.Size,rgb(core),rgb(edge))
    local s={field=field,root=Instance.new("Folder",workspace),seat=1}
    local center=Vector3.new(field.x,field.y,field.z)
    local u={kind="Nut",rig={dirX=1,dirZ=0},bowling=true}
    local function has(name)
        local p=s.surface.root:FindFirstChild(name)
        return p and p.Transparency<1
    end
    for i=1,9 do
        local t=i/18
        u.rig.distance,u.rig.moved=i*1.55,t
        u.now=center+Vector3.new(i*1.55-8,.055,0)
        ground.travel(s,u,t)
        ground.draw(s,t)
    end
    assert(has("RollPrint") and has("RollSpeed") and has("RollEcho"),"roll")
    ground.wall(s,{x=Rules.radius,y=80,nx=1,ny=0,force=.9},u,.51)
    ground.draw(s,.54)
    assert(has("RimPulse") and has("GrassFan"),"wall")
    ground.draw(s,1.4)
    assert(has("RollPrint"),"imprint too short")
    ground.draw(s,1.76)
    assert(#s.surface.items==0,"uncleared trail")
    for i,element in ipairs({"ice","flame","blue","thunder"}) do
        local t=2*i
        ground.hit(s,{id=i,kind="shell",x=112,y=80,nx=1,ny=0,element=element,bowling=true},t,0,0,true)
        ground.draw(s,t+.08)
        assert(has("GrassFan") and has("BentGrass") and not has("ElementPrint") and not has("ElementSpot"),element)
        ground.draw(s,t+1.1)
        assert(#s.surface.items==0,"stale element")
    end
    for _,p in ipairs(s.surface.root:GetChildren()) do
        assert(p.Anchored and not p.CanTouch and not p.CanQuery and not p.CanCollide and not p.CastShadow and p.Transparency==1,p.Name)
    end
    local seed=fx.seed(s.root,.96,field.y)
    seed.spin,seed.now=0,center+Vector3.new(0,2.53,0)
    fx.trail(seed,{owner=1,vx=180,vy=0},1)
    local turns={}
    for i=1,3 do
        turns[i]={x=40*i,y=4,nx=1,ny=0}
        fx.rail(seed,{turns=turns},field)
        seed.now=fx.flight(seed,seed.now,seed.rails[i].point+Vector3.new(.25,0,0),1)
        fx.spin(seed,workspace.CurrentCamera,i)
        assert(seed.goldRank==i and seed.ink.Size.X>seed.diameter and math.abs(seed.body.Size.X-.96)<.001,"seed boundary")
        assert((seed.sparks~=nil)==(i>=2) and (seed.rim~=nil)==(i==3),"bank tier")
    end
    Display.reduce,Display.effects=true,1
    Display.apply()
    for i=1,20 do
        ground.hit(s,{kind="hit",id=i,x=116,y=80,nx=-1,ny=0,element="blue"},10,2,0,true)
    end
    ground.draw(s,10.08)
    assert(#s.surface.items<=34 and has("GrassFan") and not has("ElementSpot") and Display.peak==0,"sparse or reduced flash")
    ground.draw(s,12)
    assert(#s.surface.items==0)
    s.root:Destroy()
    Display.reduce,Display.effects=false,2
    Display.apply()
    -- Deliver the same hit twice just as a repeated network snapshot would.
    local sim=Rules.new({"Pea","Double"},{0,math.pi})
    local packet={field=field,generation=481,seat=1,phase="fight",balls=sim.balls,time=1,shots={},events={}}
    redraw(packet)
    task.wait(.38)
    local stage=assert(workspace:FindFirstChild("DuelCourt_801"))
    packet.time=1.1
    sim.balls[2].hp=312
    packet.events={{id=1,t=1.1,kind="hit",x=167,y=80,seat=2,amount=8,nx=1,ny=0,turns={{}},burst=1,volleyId=1,shotId=11}}
    redraw(packet)
    redraw(packet)
    local tag=assert(stage:FindFirstChild("Impact")):FindFirstChildWhichIsA("TextLabel",true)
    assert(tag and tag.Text:find("反弹") and tag.Text:find("8") and not tag.Text:find("暴击"),"bank label")
    assert(View.health(2)==312 and not stage:FindFirstChildWhichIsA("Light",true),"health or light")
    task.wait(.075)
    local juice=assert(stage:FindFirstChild("JuiceDrop",true),"missing juice")
    assert(not juice.CanQuery and (juice:IsA("MeshPart") and juice:GetAttribute("Profile")=="Pear" or juice:FindFirstChildOfClass("SpecialMesh").MeshType==Enum.MeshType.Sphere))
    for _,name in ipairs({"ImpactInk","ImpactStar","ImpactArc","JuiceStreak","WhiteCore"}) do
        assert(not stage:FindFirstChild(name,true),"line or flash "..name)
    end
    task.wait(.62)
    assert(not stage:FindFirstChild("Impact") and not stage:FindFirstChild("JuiceDrop",true),"hit cleanup")
    for name in pairs(residue) do assert(not stage:FindFirstChild(name,true),"residue after hit "..name) end
    redraw({phase="garden"})
    assert(not stage.Parent,"stage cleanup")
    -- Key poses for preview-impact.ps1. Use Studio's final world-space matrices for all moving pieces.
    local models=require(Storage.PlantModels)
    local deadline=os.clock()+6
    while not models.worn(4) and os.clock()<deadline do task.wait(.05) end
    assert(models.worn(4),"nut high detail model did not finish loading")
    local profiles={}
    local function capture(kind,times,element,banks,finish,combo)
        local model=models.clone(kind)
        model.PrimaryPart=model.Root
        model:ScaleTo(Rules.visualScale)
        local holder=Instance.new("Folder")
        model.Parent=holder
        local bind={}
        for _,p in ipairs(model:GetChildren()) do
            if p:IsA("MeshPart") then bind[p]={frame=p.CFrame,size=p.Size} end
        end
        local yaw=math.pi-.47
        local unit={model=model,root=holder,kind=kind,facing=yaw,angle=yaw,speed=0,
            life=1,matchAge=4,pool={}}
        fx.rig(unit,2,Color3.fromRGB(248,119,71))
        local test={root=holder,field=field,seat=1,actors={{kind="Pea",hp=300},unit},bursts={}}
        local cam=workspace.CurrentCamera
        local old=cam.CFrame
        local focus=Vector3.new(field.x+6,field.y+1.49,field.z+2.82)
        cam.CFrame=CFrame.lookAt(focus+Vector3.new(0,6.5,10),focus)
        local eye=cam.CFrame
        local function record(index,p)
            if not p:IsA("BasePart") or p==model.PrimaryPart or p.Transparency>.83 or p.Name=="SoftContact" then return end
            local spec=bind[p]
            local mode="oval"
            local vals
            if p:GetAttribute("Profile") then
                local shape=p:GetAttribute("Profile")
                profiles[shape]=true
                mode=shape
                vals={p.Size.X,p.Size.Y,p.Size.Z,p.CFrame:GetComponents()}
            elseif p.Name=="PeaSkin" and p:IsA("MeshPart") then
                mode="mesh"
                local d=p.Size.X
                local m={p.CFrame:GetComponents()}
                for j=4,12 do m[j]*=d end
                vals={1,1,1,table.unpack(m)}
            elseif spec then
                local scale=p.Size/spec.size
                local function at(v)
                    return p.CFrame:PointToWorldSpace(spec.frame:PointToObjectSpace(v*Rules.visualScale)*scale)
                end
                local o=at(Vector3.zero)
                local i,j,k=at(Vector3.xAxis)-o,at(Vector3.yAxis)-o,at(Vector3.zAxis)-o
                mode="mesh"
                vals={1,1,1,o.X,o.Y,o.Z,i.X,j.X,k.X,i.Y,j.Y,k.Y,i.Z,j.Z,k.Z}
            else
                local mesh=p:FindFirstChildOfClass("SpecialMesh")
                local size=mesh and p.Size*mesh.Scale or p.Size
                local cf=mesh and p.CFrame*CFrame.new(mesh.Offset) or p.CFrame
                if p:IsA("WedgePart") then mode="wedge"
                elseif not mesh and not p:IsA("MeshPart") and p.Shape~=Enum.PartType.Ball then mode="block" end
                vals={size.X,size.Y,size.Z,cf:GetComponents()}
            end
            for i,n in ipairs(vals) do vals[i]=string.format("%.5f",n) end
            print(string.format("FRAME52 %d %s %s %s %s %.3f %s",index,p.Name=="PeaSkin" and "Seed" or kind,mode,p.Name,p.Color:ToHex(),p.Transparency,table.concat(vals," ")))
        end
        local turns={}
        for _=1,banks do table.insert(turns,{}) end
        local bounced,force=false,0
        local movie=times[-10]~=nil
        local incoming
        if movie then
            incoming=fx.seed(nil,2*Rules.shotRadius*field.scale,field.y)
            incoming.spin=0
            fx.trail(incoming,{owner=1,vx=.978*Rules.shotSpeed,vy=-.21*Rules.shotSpeed,burst=1,turns=turns},1)
        end
        for i=-17,219 do
            local t=1+i/100
            local pos=Vector3.new(field.x+7,field.y+.055,field.z+2.81)
            unit.now=pos
            cam.CFrame=eye
            if i==0 or combo and i>0 and i<=56 and i%14==0 then
                if incoming then incoming.part:Destroy() incoming=nil end
                local x,z=Rules.fromWorld(field,pos.X-1.52,pos.Z+.33)
                local event={id=1,t=t,seat=2,kind="hit",burst=1,turns=turns,element=element,
                    amount=8,x=x,y=z,nx=.978,ny=-.21,lethal=finish}
                if element=="thunder" then event.kind,event.bowling="shell",true end
                if combo then
                    local n=i/14+1
                    event.id,event.shotId,event.volleyId,event.burst=n,70+n,71,({2,1,4,5,3})[n]
                end
                fx.receive(test,{event},t,true,t)
                if combo then
                    fx.receive(test,{event},t,true,t)
                    local b=test.bursts[#test.bursts]
                    assert(b.beat==event.id and unit.press.power>force and test.juiceLoad<=96,"combo order")
                    assert(b.spray.particles[1],"missing contact")
                    force=unit.press.power
                end
                if finish then unit.hp,unit.life=0,0 end
            end
            if finish and i>=0 then
                fx.finish(test,t)
                if i==14 then assert(not test.exploded) end
                if i==15 then assert(test.exploded and test.bursts[2].level==5,"late knockout") end
            end
            fx.pose(unit,CFrame.new(pos)*CFrame.Angles(0,-yaw,0),t,false)
            fx.draw(test,t)
            if i==12 then
                local b=test.bursts[1]
                if element=="thunder" then
                    assert(holder:FindFirstChild("StaticDrop",true) and not holder:FindFirstChild("Arc",true),"stun")
                end
                assert(b.spray and b.spray.dry==(kind=="Nut"),"material")
                for _,d in ipairs(b.spray.particles) do
                    local p=d.p
                    assert(p.Size.Z/p.Size.X<1.5 and p.Material==Enum.Material.SmoothPlastic)
                    assert(p.Anchored and not p.CanQuery and not p.CanTouch and not p.CanCollide and not p.CastShadow)
                end
            end
            if test.surface then
                for _,m in ipairs(test.surface.items) do
                    assert(not residue[m.part.Name],"ground residue "..m.part.Name)
                    if m.part.Transparency<1 then
                        bounced=bounced or m.part.Name=="SplashBack"
                    end
                end
            end
            local index=times[i]
            if index then
                print(string.format("ROOT52 %d %.5f %.5f %.5f",index,pos.X,pos.Y,pos.Z))
                for _,p in ipairs(holder:GetDescendants()) do record(index,p) end
            end
            if movie and i>=-16 and i<=68 and i%2==0 then
                local frame=100+(i+16)/2
                print(string.format("ROOT52 %d %.5f %.5f %.5f",frame,pos.X,pos.Y,pos.Z))
                if incoming then
                    local contact=Vector3.new(pos.X-1.52,field.y+2.53,pos.Z+.33)
                    local travel=Vector3.new(.978,0,-.21)*(i/100*Rules.shotSpeed*field.scale)
                    fx.spin(incoming,cam,.5+i/100,contact+travel)
                    for _,p in ipairs(incoming.part:GetDescendants()) do record(frame,p) end
                end
                for _,p in ipairs(holder:GetDescendants()) do record(frame,p) end
                task.wait()
            end
        end
        assert(test.juiceLoad==0 and #test.bursts==0 and #test.surface.items==0,"cleanup")
        assert(bounced==(kind~="Nut"),"airborne rebound "..kind)
        if combo then
            assert(test.reward.text:find("5 连击"))
            print("VOLLEYCHECK PASS five connected hits, duplicate snapshots, strongest last")
        end
        holder:Destroy()
        cam.CFrame=old
    end
    capture("Pea",{[-10]=1,[5]=2,[12]=3,[33]=4,[42]=5,[69]=6,[17]=14,[23]=15,[8]=16},nil,1)
    capture("Double",{[14]=7},nil,3)
    capture("Nut",{[14]=8},nil,2)
    capture("Pea",{[13]=9},"blue",1)
    capture("Pea",{[13]=10},"flame",1)
    capture("Pea",{[13]=11},"ice",1)
    capture("Double",{[13]=12},"thunder",1)
    capture("Pea",{[28]=13,[5]=17,[15]=18,[22]=19,[35]=20,[47]=21,[65]=22},nil,3,true)
    capture("Pea",{[8]=23,[22]=24,[36]=25,[50]=26,[64]=27},nil,0,false,true)
    assert(profiles.Pear and profiles.Leaf and profiles.Flake,"missing spray profile")
    print("SPRAYCHECK PASS pear drops, curled leaf, angular shell, KO after 150ms")
    return "PASS clean turf, airborne juice, pulp, rebound, nut, elements, three banks, KO, real damage, sparse, reduced flash, cleanup"
end
local ok,message=pcall(probe)
Storage.TurfProbe:FireServer(ok and message or "ERROR "..tostring(message))
]=]
local result=svc:ExecutePlayModeAsync({})
print("SURFACE RESULT",result)
if result==nil then task.wait(30) end
print("DONE")
