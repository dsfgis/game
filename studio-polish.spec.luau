-- Exercise all six production rigs inside the local Studio player. Only the
-- transient test copy samples parts. No camera or telemetry enters the place.
local service=game:GetService("StudioTestService")
local comm=Instance.new("RemoteEvent",game.ReplicatedStorage)
comm.Name="ArtReport"
local report=Instance.new("Script")
report.Source=[=[
local t=game:GetService("StudioTestService")
game.ReplicatedStorage.ArtReport.OnServerEvent:Once(function(_,message)
    print("PolishCheck",message)
    t:EndTest(message)
end)
task.delay(38,function() t:EndTest("TIMEOUT") end)
]=]
report.Parent=game.ServerScriptService
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[=[
local function polish()
    local Models=require(Storage.PlantModels)
    local Cast=require(Storage.GardenCast)
    local fx=require(Storage.PlantEffects)
    local juice=require(Storage.JuiceEffects)
    local display=require(Storage.DisplaySettings)
    local V=Vector3.new
    Models.prepareCourt()
    local stop=os.clock()+24
    repeat task.wait(.12)
    until os.clock()>stop or Models.courtReady("Double") and Cast.ready("Torch") and Cast.ready("Husk")
    assert(Models.courtReady("Double") and Cast.ready("Torch") and Cast.ready("Husk"),"mesh warmup")
    task.wait(1)
    local function export(u,frame)
        local n=0
        local rows={}
        for _,p in ipairs(u.root:GetDescendants()) do
            if not p:IsA("BasePart") or p==u.model.PrimaryPart or p.Transparency>=.995 then continue end
            local key=(p.Name=="SoftContact" or p.Name=="LeafContact") and "Shade" or "Oval"
            local cf,size=p.CFrame,p.Size
            if p:IsA("MeshPart") then
                local slot=u.gourdParts and u.gourdParts.slots[p.Name]
                key=slot and slot.key or p.Name
            else
                local mesh=p:FindFirstChildOfClass("SpecialMesh")
                if mesh then size*=mesh.Scale cf*=CFrame.new(mesh.Offset) end
            end
            local data={p.Transparency,size.X,size.Y,size.Z,cf:GetComponents()}
            for i,x in ipairs(data) do data[i]=string.format("%.6g",x) end
            local row=table.concat({u.kind,key,p.Color:ToHex(),table.concat(data," ")}," ")
            if frame then table.insert(rows,row) else print("ART85",row) end
            n+=1
        end
        if frame then return rows end
        print("COUNT85",u.kind,n)
    end
    if script:GetAttribute("V97Palette") then
        for id,colors in pairs({Pea={"91d94b","a4e65a","234c29"},PeaCap={"91d94b","a4e65a","234c29"},Double={"60c94e","79d958","193f27"}}) do
            for i,part in ipairs({"Head","BlossomRim","Mouth"}) do
                assert(Storage.DuelPlants[id][part].Color:ToHex():lower()==colors[i],id.." fallback "..part)
            end
        end
        for _,court in ipairs({false,true}) do
            local pea,dual=Models.clone("Pea",court),Models.clone("Double",court)
            for _,name in ipairs({"Pod","Bell","Stalk","Rosette","CrownLeaf"}) do
                local a,b=pea:FindFirstChild(name),dual:FindFirstChild(name)
                assert(a and b and a:IsA("MeshPart") and b:IsA("MeshPart"),"palette mesh "..name)
                assert(a:GetAttribute("BakedSurface") and b:GetAttribute("BakedSurface"),"static "..name)
                assert(a.Material==Enum.Material.Plaster and b.Material==a.Material,"finish "..name)
                if name=="Pod" or name=="Bell" then
                    assert(a.MeshContent~=b.MeshContent,"shared painted "..name)
                    assert(a.Color==Color3.new(1,1,1) and b.Color==a.Color,"unexpected tint "..name)
                end
            end
            if not court then
                for _,m in ipairs({pea,dual}) do
                    local rows=export({model=m,root=m,kind=m==pea and "Pea" or "Double"},true)
                    for _,row in ipairs(rows) do print("CARD97",row) end
                end
            end
            pea:Destroy()
            dual:Destroy()
        end
        print("PALETTE97 PASS independent head and lip meshes, matte card and court")
    end
    -- Inspect rig transforms, never step combat or write a pose into the place.
    -- The two rigid heads are measured at the snout. Other bodies squash in Y.
    local bodyName={Pea="Pod",Double="Pod",Nut="Hull",Melon="Gourd",Husk="CutShell",Torch="DragonFin"}
    local function sampleMotion(u,b,cf)
        local k=u.kind
        local rigid=k=="Husk" or k=="Torch"
        local part=assert(u.model:FindFirstChild(bodyName[k],true),k)
        local dry=k=="Husk" or k=="Nut"
        assert(part.Material==(dry and Enum.Material.Sandstone or Enum.Material.Plaster),k.." court material")
        local card=Models.clone(k)
        local old=assert(card:FindFirstChild(bodyName[k],true),k.." card")
        if script:GetAttribute("V97Palette") and (k=="Pea" or k=="Double") then
            assert(old.Material==part.Material and old.MeshContent~=part.MeshContent,k.." separate card geometry and matching finish")
        else
            assert(old.Material~=part.Material,k.." court swatch on card")
        end
        card:Destroy()
        local size=part.Size
        local low,high=math.huge,-math.huge
        local below,above,first,last
        local start=os.clock()+2
        b.hp,b.nextShot,b.vx,b.vy=b.maxHP,2.8,0,0
        u.blowAt,u.hit,u.fire,u.impact,u.press=nil,nil,nil,nil,nil
        u.phase,u.springBack,u.fatigue,u.pant=0,0,0,0
        if k=="Melon" then b.load,b.thrownAt="whole",0 end
        if k=="Torch" then b.attack="Breath" end
        for f=0,36 do
            local time=f/60
            fx.sample(u,b,time)
            u.life,u.force,u.impact=1,1,start
            u.fire=k~="Nut" and start or nil
            u.guardAt=k=="Nut" and start or nil
            u.due=start+2.8
            if u.gourd then u.sync=start+time end
            fx.pose(u,cf,start+time,false)
            assert((u.model.PrimaryPart.Position-u.now).Magnitude<.0001,k.." root drift")
            if rigid then assert((part.Size-size).Magnitude<.0001,k.." deformed rigid head") end
            local height=rigid and (part.CFrame*CFrame.new(part.Size.X*.5,0,0)).Y or part.Size.Y
            if height<low then below,first,low=export(u,true),f,height end
            if height>high then above,last,high=export(u,true),f,height end
        end
        assert(high-low>.01,k.." missing movement")
        for _,row in ipairs(below) do print("LOW88",row) end
        for _,row in ipairs(above) do print("HIGH88",row) end
        print("RANGE88",k,first,last,low,high)
        if u.swayLift==nil then return end
        -- Cross-check the actual pose dispatcher at three update rates.
        -- A reverse and a stop cover a total of six studs at every rate.
        local origin=cf.Position
        u.fire,u.guardAt,u.impact,u.force=nil,nil,nil,nil
        b.thrownAt,b.attack=nil,nil
        fx.sample(u,b,0)
        local reference={}
        for run,hz in ipairs({30,60,120}) do
            local at=start+3*run
            local startDistance=u.rig.distance or 0
            local peak,lag=0,0
            for i=0,hz*1.5 do
                local t=i/hz
                local pos=origin+V(6*math.max(0,.5-math.abs(.5-t)),0,0)
                u.now=pos
                u.due=at+3
                if u.gourd then u.sync=at+t end
                local yaw=t>1 and (t-1)*4 or 0
                fx.pose(u,CFrame.new(pos)*cf.Rotation*CFrame.Angles(0,yaw,0),at+t,false)
                assert((u.model.PrimaryPart.Position-pos).Magnitude<.0001,k.." drifting base")
                if k=="Melon" then
                    local m=u.model
                    assert((m.HingeSocket.Position-m.Hinge.Position).Magnitude<.01 and
                        (m.CatchCollar.Position-m.Catch.Position).Magnitude<.01,"moving spring detached")
                end
                peak=math.max(peak,math.abs(u.swayTip))
                lag=math.max(lag,math.abs(u.swayTip-u.swayLift))
                if t<=.5 and i%(hz/30)==0 then
                    local sample=math.round(t*30)
                    if run==1 then reference[sample]=u.swayLift end
                    assert(math.abs(reference[sample]-u.swayLift)<.001,k.." frame rate drift")
                end
            end
            local travel=u.rig.distance-startDistance
            assert(math.abs(travel-6)<.001,k.." displacement counted more than once")
            assert(u.swayLift==0 and u.swayTip==0,k.." residual sway at rest")
            if k=="Nut" then assert(peak==0 and u.rig.roll,"nut roll replaced")
            else assert(peak>.65 and lag>.45,k.." locked tip") end
            print("SWAY89",k,hz,travel,peak,lag)
            display.reduce=true
            u.now=origin+V(.17,0,0)
            fx.pose(u,CFrame.new(u.now)*cf.Rotation,at+1.52,false)
            assert(u.swayLift==0 and u.swayTip==0,k.." reduced motion")
            display.reduce=false
        end
    end
    -- Optional offline review. Snapshot actual parts after each production pose.
    -- Two substeps per output frame keep settling and leaf follow-through intact.
    local function recordSway(u,b)
        local k=u.kind
        local yaw=({Pea=.88,Double=2.25,Nut=1.28,Husk=2.38,Melon=.74,Torch=2.45})[k]
        local start=u.poseTime+1
        b.hp,b.nextShot,b.vx,b.vy=b.maxHP,5,0,0
        u.life,u.phase,u.blowAt,u.force=1,0,nil,0
        u.impact,u.hit,u.fire,u.guardAt=nil,nil,nil,nil
        if k=="Melon" then b.load,b.thrownAt="whole",nil end
        fx.sample(u,b,0)
        for i=-18,179 do
            local t=i/60
            local step=math.clamp(1-math.abs(t-.8)/.57,0,1)
            local a=yaw+.34*math.sin(2*math.pi*math.clamp((t-1.4)/1.35,0,1))
            local pos=V(2.6*(step-.5),.05,2.3*(step-.5))
            u.now,u.angle,u.facing,u.speed=pos,a,a,step>0 and .92 or 0
            u.due=start+5
            if u.gourd then u.sync=start+t end
            fx.pose(u,CFrame.new(pos)*CFrame.Angles(0,-a,0),start+t,false)
            assert((u.model.PrimaryPart.Position-pos).Magnitude<.0001,k.." film base")
            if i>=0 and i%2==0 then
                local rows=export(u,true)
                print("TAKE89",k,i/2,#rows)
                for j=1,#rows,4 do
                    print("PART89",i/2,table.concat(rows,"|",j,math.min(j+3,#rows)))
                end
            end
        end
    end
    -- Actual poses at five headings plus two expression states. Re-evaluate
    -- the rig for each heading, including the independent eye attachments.
    local function recordPortrait(u,b)
        local k=u.kind
        local eyes=k=="Husk" and "CoconutEyes" or k=="Torch" and "DragonEye"
        if eyes then
            local card=Models.clone(k)
            assert(not card[eyes]:GetAttribute("CourtEyes"),k.." portrait leaked onto card")
            assert(u.model[eyes]:GetAttribute("CourtEyes"),k.." card eyes reused in court")
            assert(card[eyes].Size~=u.model[eyes].Size,k.." same eyes")
            card:Destroy()
        end
        local t=1000
        -- Time zero is deliberately offset from a blink on every actor.
        u.life,u.phase,u.fire,u.hit,u.impact,u.expressAt=1,.72,nil,nil,nil,nil
        u.guardAt,u.force,u.press,u.fatigue,u.blowAt=nil,0,nil,0,nil
        u.now,u.speed=V(0,.05,0),0
        b.hp,b.vx,b.vy,b.nextShot=b.maxHP,0,0,5
        if k=="Melon" then b.load,b.thrownAt="whole",nil end
        if k=="Torch" then b.attack="Breath" end
        fx.sample(u,b,0)
        local pos=CFrame.new(u.now)
        for j,a in ipairs({0,.73,math.pi/2,math.pi-.73,math.pi,.73,.73}) do
            local at=t+j*.45
            u.angle,u.facing,u.targetAngle=a,a,a
            u.phase=.83-at
            u.fire,u.guardAt,u.hit,u.expressAt=nil,nil,nil,nil
            if k=="Torch" then b.attack="Flare" end
            if k=="Melon" then b.thrownAt=j==6 and 0 or nil end
            if j==6 then
                if k=="Nut" then u.guardAt=at-.16 else u.fire=at-.086 end
            elseif j==7 then
                u.hit,u.expressAt=at-.106,at-.106
            end
            for f=0,9 do
                local clock=at+(f-9)/60
                u.due=at+3
                if u.gourd then
                    u.sync=clock
                    u.clock=j==6 and .086+(f-9)/60 or 0
                end
                fx.pose(u,pos*CFrame.Angles(0,-a,0),clock,false)
                if k=="Melon" then
                    local slots=u.gourdParts.slots
                    for _,side in ipairs({-1,1}) do
                        local key="Brow"..side.."_"
                        local center=slots[key.."0"].p
                        for _,edge in ipairs({"-1","1"}) do
                            local tip=slots[key..edge].p
                            local gap=(tip.Position-center.Position).Magnitude
                            assert(gap<.155*Rules.visualScale and gap>.11*Rules.visualScale,"split melon brow")
                        end
                    end
                end
            end
            assert((u.model.PrimaryPart.Position-u.now).Magnitude<.0001,k.." portrait drift")
            assert(u.light.OutlineTransparency>=.13 and u.light.OutlineTransparency<.31,k.." outline")
            if k=="Nut" and j==7 then
                assert(u.face.nutLids,"nut hurt lid missing")
                for _,piece in ipairs(u.face.parts) do
                    if piece.name=="Eye" or piece.name=="Socket" or piece.name=="Glint" then
                        assert(piece.part.Transparency==1,"eye visible behind nut lid")
                    end
                end
            end
            if k=="Melon" and j==6 then assert(u.mood=="charge","missing throw pose") end
            for _,p in ipairs(u.faceBits or {}) do
                assert(not p.CanCollide and not p.CanQuery and not p.CanTouch,k.." active face")
            end
            local rows=export(u,true)
            print("LOOK91",k,j,#rows,u.light.OutlineColor:ToHex(),u.light.OutlineTransparency)
            for i=1,#rows,4 do
                print("POSE91",j,table.concat(rows,"|",i,math.min(i+3,#rows)))
            end
        end
    end
    local function ball(parent,name,size,color)
        local p=Instance.new("Part")
        p.Name,p.Size,p.Color,p.Parent=name,size,color,parent
        return p
    end
    local seen={}
    for i,k in ipairs(Rules.order) do
        local model=Models.clone(k,true)
        model.PrimaryPart=model:WaitForChild("Root")
        if not Rules.plants[k].custom then model:ScaleTo(Rules.visualScale) end
        local holder=Instance.new("Folder")
        model.Parent=holder
        local yaw=(i==3 or i==6) and math.pi-.76 or .72
        local u={model=model,root=holder,kind=k,facing=yaw,angle=yaw,speed=0,now=V(0,.05,0)}
        fx.rig(u,1,Color3.fromRGB(99,215,195))
        local s=Rules.startDuel({k,"Pea"},{yaw,math.pi})
        local scene={root=holder,actors={u},field={x=0,y=0,z=0,scale=Rules.studsPerUnit},bursts={},seat=1}
        local b=s.balls[1]
        if k=="Melon" then b.load="whole" end
        local cf=CFrame.new(u.now)*CFrame.Angles(0,-yaw,0)
        fx.sample(u,b,0)
        fx.health(scene)
        local t=os.clock()
        -- Keep both shooters between blinks for the idle comparison.
        if script:GetAttribute("V97Palette") and (k=="Pea" or k=="Double") then u.phase=.83-t end
        for f=1,6 do fx.pose(u,cf,t+f/60,false) end
        assert(#u.footprint==3 and u.fill.Size.X.Scale==1 and not u.loss.Visible,k.." initial health")
        assert(u.footprint[1].Size.X>u.footprint[2].Size.X and u.footprint[2].Size.X>u.footprint[3].Size.X,k.." contact")
        assert(u.footprint[1].Transparency>u.footprint[3].Transparency and u.footprint[1].Position.Y<.025,k.." shadows")
        assert((model.PrimaryPart.Position-u.now).Magnitude<.001,k.." displaced root")
        if u.pads then
            for _,pad in ipairs(u.pads) do
                local p=pad.part
                assert(p.Transparency<1 and not p.CanQuery and not p.CanCollide and not p.CanTouch,k.." leaf contact")
                assert(math.abs(p.Position.Y-u.now.Y+.044)<.001,k.." lifted contact")
            end
            print("CONTACT90",k,#u.pads)
        end
        export(u)
        b.hp=b.maxHP*.2
        fx.sample(u,b,0)
        fx.health(scene)
        assert(u.loss.Visible and math.abs(u.fill.Size.X.Scale-.2)<.001,k.." loss start")
        local stamp=u.lossAt
        u.blowAt,u.blowPower,u.blowAngle=stamp,1.23,yaw
        fx.pose(u,cf,stamp+.14,false)
        assert(u.springBack>.7 and u.loss.Size.X.Scale>.2 and u.loss.Size.X.Scale<1,k.." recoil and loss")
        for j=5,25 do fx.pose(u,cf,stamp+j/30,false) end
        local fraction=(.38-.20)/.28
        local target=fraction*fraction*(3-2*fraction)
        assert(not u.loss.Visible and u.springBack==0 and math.abs(u.fatigue-target)<.01,k.." settle")
        display.reduce=true
        b.hp=b.maxHP*.1
        fx.sample(u,b,0)
        fx.health(scene)
        u.blowAt=stamp+.8
        fx.pose(u,cf,stamp+.94,false)
        assert(u.pant==0 and u.springBack==0 and not u.loss.Visible,k.." reduced motion")
        display.reduce=false
        local spray=juice.create(scene,holder,V(0,1.7,0),stamp,{id=8,nx=1,ny=0,kind="hit"},k,2,ball)
        local col=spray.palette[1]:ToHex()
        assert(not seen[col],k.." generic hit material")
        seen[col]=true
        local counts={}
        for _,q in ipairs(spray.particles) do counts[q.p.Name]=true end
        if k=="Husk" or k=="Nut" then
            assert(counts.ShellFlake and counts.KernelBit and not counts.JuiceDrop,k.." dry material")
        else assert(counts.JuiceDrop,k.." missing juice") end
        juice.release(scene,spray)
        local tick=juice.create(scene,holder,V(0,1.7,0),stamp,{id=9,nx=1,ny=0,fx="Ember",dot=true},k,2,ball)
        assert(tick.cost==0,k.." burn duplicated splash")
        juice.release(scene,tick)
        assert(scene.juiceLoad==0,k.." leak")
        print("SURF85",k,col,u.fatigue)
        if model:FindFirstChild(bodyName[k],true).Material==Enum.Material.Sandstone or
            model:FindFirstChild(bodyName[k],true).Material==Enum.Material.Plaster then
            sampleMotion(u,b,cf)
            if script:GetAttribute("V89RecordSway") then recordSway(u,b) end
            if script:GetAttribute("V91Portrait") then recordPortrait(u,b) end
        end
        holder:Destroy()
    end
    return "PASS six rigs, grounded shadows, staged recoil, low health, reduced motion, material hits and cleanup"
end
local ok,message=pcall(polish)
Storage.ArtReport:FireServer(ok and message or "ERROR "..tostring(message))
]=]
local result=service:ExecutePlayModeAsync({})
print("POLISH RESULT",result)
if result==nil then task.wait(40) end
print("DONE")
