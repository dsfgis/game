-- Studio --task RunScript with localPlaceFile. Inject only into the temporary test session.
local svc=game:GetService("StudioTestService")
local report=Instance.new("RemoteEvent")
report.Name="VisualCheck"
report.Parent=game.ReplicatedStorage
local server=Instance.new("Script")
server.Source=[[
local t=game:GetService("StudioTestService")
game.ReplicatedStorage.VisualCheck.OnServerEvent:Once(function(_,msg) print("TESTSERVER",msg) t:EndTest({message=msg}) end)
task.delay(24,function() t:EndTest("TIMEOUT") end)
]]
server.Parent=game.ServerScriptService
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
-- Studio task output can omit client warnings. Mirror them to the test
-- log so a fixed-mesh failure cannot silently pass as a delayed load.
for _,name in ipairs({"PlantModels","MelonRig"}) do
    local source=game.ReplicatedStorage[name]
    source.Source="local function warn(...) print(...) end\n"..source.Source
end
-- Isolate the scripted duel from the real character's delayed spawn message
-- in this temporary Play session. The packaged client stays unchanged.
local testSource,n=client.Source:gsub("channel%.OnClientEvent:Connect%(redraw%)",
    "local liveView=channel.OnClientEvent:Connect(redraw)")
assert(n==1,"expected one live update connection")
client.Source=testSource.."\n"..[[
local out={}
local function log(...) table.insert(out,table.concat({...}," ")) end
local ok,err=pcall(function()
local storage=game:GetService("ReplicatedStorage")
task.wait(4)
local models=require(storage.PlantModels)
local untilReady=os.clock()+3
while not (models.courtReady("Nut") and models.courtReady("Pea") and models.courtReady("Double")) and os.clock()<untilReady do
    task.wait(.04)
end
assert(models.courtReady("Nut") and models.courtReady("Pea") and models.courtReady("Double"),"arena did not warm")
assert(models.worn(4) and models.worn("leaf"),"missing wear surfaces")
for _,id in ipairs({"Pea","Double","Nut","Seed"}) do
    local m
    if id=="Seed" then m=models.seed() else m=models.clone(id) end
    local count=0
    if m then
        if id=="Double" then
            local pod=assert(m:FindFirstChild("Pod"),"missing cheek mesh")
            assert(pod:IsA("MeshPart") and math.abs(pod.Color.R-211/255)<.005 and pod.Size.X>2.3,"double pod appearance")
            assert(#require(storage.PlantShape).build(id).Pod.points==818,"wrong pod resolution")
            print("CHEEKCHECK PASS",pod.Size,pod.Color)
        end
        if m:IsA("MeshPart") then count=1 end
        for _,p in ipairs(m:GetChildren()) do
            if p:IsA("MeshPart") then count+=1 end
            if p:IsA("BasePart") then assert(not p.CastShadow,"plant cast shadow "..p.Name) end
        end
        m:Destroy()
    end
    print("VISUALCHECK",id,count)
    assert(count==((id=="Nut" or id=="Seed") and 1 or 10),id.." mesh missing")
end
local bounds
for _,part in ipairs(workspace.Garden:GetChildren()) do
    if part.Name=="DuelBounds" and math.abs(part.Position.X)<.01 and math.abs(part.Position.Z+96)<.01 then
        bounds=part
        break
    end
end
local field=Rules.field(101,assert(bounds,"north court missing"))
assert(math.abs(field.scale-Rules.studsPerUnit)<.0001,"visual and simulation scale")
-- Use the packaged skill and actual release schedule. Fire away from the rival.
do
    local state=Rules.new({"Pea","Double"},{math.pi,0})
    local a,b=state.balls[1],state.balls[2]
    a.x,a.y,a.vx,a.vy=Rules.radius,32,0,0
    a.hits,a.nextShot=5,math.huge
    b.vx,b.nextShot=0,math.huge
    local seen={}
    for step=1,285 do
        Rules.step(state,1/60)
        for _,s in ipairs(state.shots) do
            assert(s.burst and s.burst<=5 and s.owner==1)
            local count=s.turns and #s.turns or 0
            assert(count<=3 and math.abs(math.abs(s.vx)-Rules.shotSpeed)<.001)
            seen[s.burst]=count
        end
    end
    for i=1,5 do assert(seen[i]==3,"skill pea missed third bounce") end
    assert(#state.shots==0 and b.hp==Rules.plants.Double.life,"fourth wall did not clear volley")
    print("RICOCHETCHECK PASS all five peas turned three times and expired at wall four")
end
local speed=Rules.speed*field.scale
print("COURTCHECK",bounds.Size.X,bounds.Size.Z,field.scale,speed,Rules.meleeSpeed*field.scale)
do
    local count=0
    for _,k in ipairs({"Pea","Double","Nut"}) do
        -- With angular variation, a second meeting is not guaranteed.
        -- Exercise two separate launches per species against the same opponent.
        for trial=1,2 do
            local state=Rules.new({k,"Nut"},{0,math.pi})
            state.balls[1].orbs,state.balls[2].orbs={},{} -- start empty, allow guard rewards
            local a,b=state.balls[1],state.balls[2]
            local function checkSpeed(u,seat)
                local base=(u.kind=="Nut" and Rules.meleeSpeed or Rules.speed)*field.scale
                local expected=base*(u.iceUntil and Rules.double.moveRate or 1)
                if u.stunUntil then
                    assert(u.vx==0 and u.vy==0,"moving while stunned")
                    assert(math.abs(math.sqrt(u.stunVX^2+u.stunVY^2)*field.scale-expected)<.0001,"stun resume speed")
                else
                    assert(math.abs(math.sqrt(u.vx*u.vx+u.vy*u.vy)*field.scale-expected)<.0001,"seat "..seat.." lost speed")
                end
            end
            for i=1,720 do
                local touching=state.contact
                Rules.step(state,1/60)
                if not touching and state.contact then count+=1 end
                checkSpeed(a,1)
                checkSpeed(b,2)
                if state.result then break end
            end
        end
    end
    assert(count>=6,"expected multiple impacts")
    print("SPEEDCHECK PASS",count,"contacts at expected speed including chill and shock")
    local low,high=90,0
    for _,k in ipairs({"Pea","Double","Nut"}) do
        for wall=1,4 do
            for trial=1,32 do
                local state=Rules.new({k,"Pea"},{0,0})
                local a=state.balls[1]
                local speed=a.vx
                local sign=wall%2==0 and 1 or -1
                if wall<=2 then
                    a.x,a.vx=sign<0 and Rules.radius or Rules.width-Rules.radius,sign*speed
                else
                    a.y,a.vx,a.vy=sign<0 and Rules.radius or Rules.height-Rules.radius,0,sign*speed
                end
                Rules.step(state,1/60)
                local normal=wall<=2 and a.vx or a.vy
                local tangent=wall<=2 and a.vy or a.vx
                local angle=math.deg(math.atan2(math.abs(tangent),math.abs(normal)))
                assert(normal*sign<0 and math.abs(math.sqrt(normal^2+tangent^2)-speed)<.00001,"wall speed or direction")
                assert(angle<.001 and a.aim==0,"first impact must mirror")
                low,high=math.min(low,angle),math.max(high,angle)
            end
        end
    end
    print("ANGLECHECK PASS",384,"normal impacts on four walls",low,high)
end
-- Replay the same server packet from each viewer's seat using real cloned
-- MeshParts. Compare the upper body against the uninvolved viewer at equal time.
local fx=require(storage.PlantEffects)
local function checkSway(owner,shooter,victim,nx,nz)
    local target=3-owner
    local axis=Vector3.new(nx,0,nz)
    local events={{id=1,kind="fire",seat=owner,t=1,nx=nx,ny=nz},
        {id=2,kind="hit",seat=target,t=1,nx=nx,ny=nz,x=126,y=90,amount=8}}
    local scenes={}
    for viewer=1,3 do
        local scene={actors={},field=field,root=Instance.new("Folder"),seat=viewer<3 and viewer or nil}
        for seat=1,2 do
            local kind=seat==owner and shooter or victim
            local m=models.clone(kind)
            m.PrimaryPart=m.Root
            m:ScaleTo(Rules.visualScale)
            m.Parent=scene.root
            local actor={kind=kind,model=m,root=scene.root,facing=seat*1.73}
            fx.rig(actor,seat,Color3.new(1,1,1))
            scene.actors[seat]=actor
        end
        fx.receive(scene,events,1,viewer<3,1)
        fx.receive(scene,events,1,viewer<3,1)
        scenes[viewer]=scene
    end
    for seat=1,2 do
        local actor=scenes[owner].actors[seat]
        assert(#actor.sways==1 and not scenes[target].actors[seat].sways and not scenes[3].actors[seat].sways,"viewer gate")
        assert(not actor.impact,"projectile must not invoke physical contact effect")
        for _,age in ipairs({0,.045,.126,.26}) do
            local positions={}
            for viewer,scene in ipairs(scenes) do
                local u=scene.actors[seat]
                u.facing=seat*1.73-age*11
                local base=CFrame.new(2,8,-4)*CFrame.Angles(0,-u.facing,0)
                fx.pose(u,base,1+age,false)
                if age==.045 and seat==target then
                    local received=viewer==target
                    assert(u.receivedHit==received,"local feedback viewer")
                    assert((u.light.FillColor.G<.8)==received,"wrong impact tint")
                end
                local rootCF=u.model.PrimaryPart.CFrame
                assert((rootCF.Position-base.Position).Magnitude<.0001 and rootCF.LookVector:Dot(base.LookVector)>.99999,"root moved")
                positions[viewer]=u.body.Position
            end
            local diff=positions[owner]-positions[3]
            assert((positions[target]-positions[3]).Magnitude<.0001,"defender sees sway")
            if age==.045 then
                assert(diff:Dot(axis)>.07,"did not lean along flight")
                print("SWAY",owner,actor.kind,seat==owner and "fire" or "hit",diff:Dot(axis))
            elseif age==0 or age==.26 then
                assert(diff.Magnitude<.0001,"pose did not reset")
            end
        end
    end
    for _,scene in ipairs(scenes) do scene.root:Destroy() end
end
checkSway(1,"Pea","Nut",.6,.8)
checkSway(2,"Double","Pea",-.8,.6)
print("SWAYCHECK PASS owner only, two seats, no root shift, independent of aim, settled")

-- Reproduce a fast join with the original model already moving on the
-- court. Completion must not recreate the actor, its root or its health bar.
for _,id in ipairs({"Pea","Double","Nut"}) do
    local folder=Instance.new("Folder",workspace)
    local m=models.clone(id)
    m.PrimaryPart=m.Root
    m:ScaleTo(Rules.visualScale)
    m.Parent=folder
    local cf=CFrame.new(-5,4,-96)*CFrame.Angles(0,-.47,0)
    local u={model=m,kind=id,root=folder,facing=.47,angle=.47}
    fx.rig(u,1,Color3.new(1,1,1))
    local primary,bar=m.PrimaryPart,u.bar
    u.life=.37
    u.hit=1.02
    fx.pose(u,cf,1.076,false)
    local old=u.body
    local face=u.faceBits
    local previous=u.face.changed
    m:SetAttribute("AwaitCourt",true)
    u.awaitCourt=true
    fx.pose(u,cf,1.08,false)
    assert(u.life==.37 and u.stage==3 and u.hit==1.02 and not u.awaitCourt,"lost combat state")
    assert(u.face.changed==previous and u.mood=="hurt","same expression restarted on rebind")
    assert(u.bar==bar and u.bar.Adornee==primary and m.PrimaryPart==primary,"lost root or UI")
    assert(old.Parent==nil and u.body:GetAttribute("CourtFinish") and (primary.Position-cf.Position).Magnitude<.001,"late court bind failed")
    assert(id~="Nut" or u.sculpt==3,"late shell missed wear")
    for _,p in ipairs(face) do assert(not p.Parent,"old face orphaned") end
    folder:Destroy()
end
print("LATECHECK PASS upgrade all three active rigs with damage, same root and bar")
-- Measure the actual bound leaf geometry in the rendered client.
local function actor(kind,seat,folder)
    local m=models.clone(kind,true)
    if kind=="Nut" then
        assert(m.Hull:GetAttribute("CourtFinish")=="CourtHull","missing relief shell")
    else
        assert(m.Stalk:GetAttribute("CourtFinish")=="CourtStalk" and m.Bell:GetAttribute("CourtFinish")=="CourtBell","missing court surfaces")
    end
    m.PrimaryPart=m.Root
    m:ScaleTo(Rules.visualScale)
    m.Parent=folder
    local u={model=m,root=folder,facing=0,kind=kind}
    fx.rig(u,seat,Color3.new(1,1,1))
    return u
end
do
    local wear=require(storage.PlantWear)
    local folder=Instance.new("Folder",workspace)
    local u=actor("Nut",1,folder)
    local fresh=actor("Nut",2,folder)
    local base=CFrame.new(0,5,-96)
    fx.pose(fresh,base,1,false)
    local audio=require(storage.CourtAudio)
    assert(audio.source("crack")=="本地","missing crack.wav")
    for i,life in ipairs({1,.8,.6,.4,.2}) do
        u.life=life
        if i>1 then wear.hit(u,{nx=1,ny=0},i,true) end
        fx.pose(u,base,i,false)
        assert(u.stage==i-1 and (i==1 or u.shown==i-2),"threshold or timing")
        fx.pose(u,base,i+.102,false)
        assert(u.shown==i-1 and (i==1 or u.sculpt==i-1),"sculpt "..i.." "..tostring(u.noSwap))
        if i>1 then
            fx.pose(u,base,i+.228,false)
            assert(u.debris and u.debris[1].Transparency<1 and not u.debris[1].CanQuery)
            assert(folder:FindFirstChild("Cue_crack"),"missing fracture cue")
        end
        fx.pose(u,base,i+.85,false)
        assert(not u.debris and fresh.stage==0 and not fresh.sculpt,"stage leak")
    end
    assert(u.mood=="grit" and folder:FindFirstChild("Tear"),"critical expression")
    assert(models.worn("leaf"),"missing torn blade")
    local a=actor("Double",2,folder)
    a.life=.18
    fx.pose(a,base,6,false)
    assert(a.stage==4 and not a.noSwap,"failed to apply torn leaves")
    local seenTear=false
    for _,item in ipairs(a.parts) do
        if item.leaf and item.pristine then seenTear=true end
    end
    assert(seenTear,"no torn leaf applied")
    u.life=0
    u.finishAt=6
    fx.pose(u,base,6.21,false)
    assert(u.shattered and folder:FindFirstChild("DizzyStar") and folder:FindFirstChild("Spiral"))
    local m=storage.DuelPlants.Nut:Clone()
    m.PrimaryPart=m.Root
    m:ScaleTo(Rules.visualScale)
    m.Parent=folder
    local fallback={kind="Nut",root=folder,model=m,facing=0}
    fx.rig(fallback,1,Color3.new(1,1,1))
    fallback.life=.18
    fx.pose(fallback,base,1,false)
    assert(m:FindFirstChild("InnerKernel",true).Transparency==0 and m:FindFirstChild("Split",true).Transparency==0)
    print("WEARCHECK PASS 5 hulls, chips, face, sound, KO, fallback and isolation")
    folder:Destroy()
end
local function baseCheck(kind,hz,seat,fallback)
    local folder=Instance.new("Folder")
    local u
    if fallback then
        local m=storage.DuelPlants[kind]:Clone()
        m.PrimaryPart=m.Root
        m:ScaleTo(Rules.visualScale)
        m.Parent=folder
        u={model=m,root=folder,kind=kind,facing=0}
        fx.rig(u,seat,Color3.new(1,1,1))
    else
        u=actor(kind,seat,folder)
        assert(#u.rig.stem==1 and u.rig.spine and #u.groups.Stem:GetChildren()==1,"expected one continuous neck")
    end
    local base=assert(u.groups.Base)
    local leaves=base:GetChildren()
    assert(#leaves>=4 and not u.groups.Leaf1,"expected a single rosette")
    local bind={}
    for _,p in ipairs(leaves) do
        bind[p]={frame=base:GetPivot():ToObjectSpace(p.CFrame),size=p.Size}
    end
    local maxDrift=0
    for i=0,hz*2 do
        local t=i/hz
        local x=math.min(t,.63)-math.clamp(t-.63,0,.39)
        local z=math.clamp(t-1.26,0,.47)
        local pos=Vector3.new(-8+x*speed,4.055,12+z*speed)
        u.facing=t*8
        u.speed=((t>1.02 and t<1.26) or t>1.73) and 0 or .75
        u.motion=t<.63 and 0 or t<1.26 and math.pi or math.pi/2
        if i==hz then u.fire=3+t end
        if t>1.65 then u.life=.25 end
        fx.pose(u,CFrame.new(pos)*CFrame.Angles(0,-u.facing,0),3+t,false)
        assert((u.model.Root.Position-pos).Magnitude<.0001,"root drift")
        if not fallback then
            local s=u.rig.spine
            local p=s.part
            local x=-s.offset*p.Size.X/s.size.X
            local bottom=p.CFrame:PointToWorldSpace(Vector3.new(x,-p.Size.Y*.5,0))
            local top=p.CFrame:PointToWorldSpace(Vector3.new(x,p.Size.Y*.5,0))
            local neck=u.groups.Head:GetPivot():PointToWorldSpace(Vector3.new(-.108,1.71,0))
            assert((bottom-pos-Vector3.new(0,.18,0)).Magnitude<.002,"stem detached at base")
            assert((top-neck).Magnitude<.002,"stem detached at head")
        end
        local expected=CFrame.new(pos)*CFrame.Angles(0,seat==2 and math.pi or 0,0)
        for part,initial in pairs(bind) do
            local desired=expected*initial.frame
            maxDrift=math.max(maxDrift,(part.Position-desired.Position).Magnitude)
            assert((initial.size-part.Size).Magnitude<.0001,"leaf stretched")
            assert(part.CFrame.UpVector:Dot(desired.UpVector)>.99999 and
                part.CFrame.RightVector:Dot(desired.RightVector)>.99999,"leaf tilted with travel or aim")
        end
    end
    assert(maxDrift<.001,"leaf moved relative to root")
    assert(u.stage==3,"low health missing")
    print("ROSETTE",kind,hz,seat,fallback,#leaves,maxDrift)
    folder:Destroy()
end
baseCheck("Pea",60,1,false)
baseCheck("Double",30,2,false)
baseCheck("Pea",60,2,true)
baseCheck("Double",30,1,true)
print("BASECHECK PASS no steps, twisting, stretching or lift on either rig")

local function closeCheck()
    local folder=Instance.new("Folder")
    local a,b=actor("Pea",1,folder),actor("Double",2,folder)
    b.facing=math.pi
    local ca=CFrame.new(-1.10,4.055,-96)
    local cb=CFrame.new(1.10,4.055,-96)*CFrame.Angles(0,-math.pi,0)
    a.opposite,b.opposite=cb.Position,ca.Position
    local scene={root=folder,seat=1,actors={a,b},field=field,shots={}}
    local events={{id=1,shotId=5,t=1,kind="fire",seat=1,nx=1,ny=0,x=130,y=90},
                  {id=2,shotId=5,t=1,kind="hit",seat=2,nx=1,ny=0,x=132,y=90,amount=8}}
    fx.receive(scene,events,1,true,1)
    fx.receive(scene,events,1,true,1)
    assert(#scene.bridges==1 and #scene.bursts==0,"missing short shot")
    for i=0,19 do
        local t=1+i/60
        fx.pose(a,ca,t,false)
        fx.pose(b,cb,t,false)
        fx.draw(scene,t)
        local tipA=a.muzzle.CFrame:PointToWorldSpace(Vector3.new(a.muzzle.Size.X*.50,0,0))
        local tipB=b.muzzle.CFrame:PointToWorldSpace(Vector3.new(b.muzzle.Size.X*.50,0,0))
        if i==0 then print("CONTACT",tipA.X,tipB.X) end
        assert(tipA.X<=tipB.X+.035,"mouth overlap at contact")
        if i==2 then assert(folder:FindFirstChild("ShortFlight",true) and not b.hit,"early pop") end
    end
    assert(#scene.bridges==0 and #scene.bursts==1 and b.hit,"short shot did not resolve once")
    fx.draw(scene,1.81)
    assert(#scene.bursts==0 and not folder:FindFirstChild("ShortFlight",true),"short shot leak")
    folder:Destroy()
end
closeCheck()
print("CLOSECHECK PASS front contact, visible pellet before impact, deduplication and cleanup")

-- Sample the real rig at deterministic instants, independent of frame rate.
for _,kind in ipairs({"Pea","Double"}) do
    local model=models.clone(kind,true)
    model.PrimaryPart=model.Root
    model:ScaleTo(Rules.visualScale)
    local u={kind=kind,model=model,facing=0,due=1,root=Instance.new("Folder")}
    model.Parent=u.root
    fx.rig(u,1,Color3.new(1,1,1))
    local cf=CFrame.new(0,4,0)
    local scene={root=u.root,actors={u},seat=1,field=field}
    local h=u.muzzle.Size.Y
    for i=1,kind=="Pea" and 1 or 2 do
        local when=1+(i-1)*Rules.double.gap
        u.secondDue=i==2
        local intake=kind=="Pea" and .081 or i==1 and .056 or .043
        u.due=when
        fx.pose(u,cf,when-intake,false)
        local narrow=u.muzzle.Size.Y
        assert(narrow<h*.85,"no intake "..kind)
        fx.pose(u,cf,when-.005,false)
        assert(u.muzzle.Size.Y>h,"did not open before release")
        u.due=when+.8
        fx.receive(scene,{{id=i,t=when,kind="fire",seat=1,nx=1,ny=0}},when,true,when)
        fx.pose(u,cf,when,false)
        local opened=u.muzzle.Size.Y
        assert(opened>h*1.055,"closed mouth at spawn")
        print("RELEASECHECK",kind,i,narrow,opened)
        assert(#u.groups.Base:GetChildren()==4,"missing rosette at release")
    end
    u.root:Destroy()
end
print("RELEASECHECK PASS anticipatory opening, both shots, intact rosette")

liveView:Disconnect()
do
    local light=game:GetService("Lighting")
    local sun=light.Brightness
    assert(light.Spring.Brightness==0 and light.ExposureCompensation<=0,"white lift")
    assert(math.abs(sun-2.6)<.001 and Display.mode==2 and Display.peak==1 and Display.trail==.72)
    displayMenu.open()
    Run.RenderStepped:Wait()
    local panel=displayMenu.backdrop.Preferences
    assert(displayMenu.backdrop.Visible and panel.mode2.Text=="标准" and panel.mode2.BackgroundColor3.G>panel.mode1.BackgroundColor3.G)
    local function bounds()
        local lo=panel.AbsolutePosition
        local hi=lo+panel.AbsoluteSize
        local buttons={}
        for _,obj in ipairs(panel:GetChildren()) do
            if obj:IsA("TextButton") then
                local p=obj.AbsolutePosition
                local q=p+obj.AbsoluteSize
                assert(p.X>=lo.X and p.Y>=lo.Y and q.X<=hi.X and q.Y<=hi.Y,obj.Name.." outside")
                for _,b in ipairs(buttons) do
                    assert(p.X>=b.hi.X or p.Y>=b.hi.Y or q.X<=b.lo.X or q.Y<=b.lo.Y,"overlapping "..obj.Name)
                end
                table.insert(buttons,{lo=p,hi=q})
            end
        end
        assert(#buttons==16,"incomplete settings")
    end
    bounds()
    displayMenu.select("mode",1)
    local soft=light.Brightness
    assert(math.abs(soft-2.444)<.001 and light.MorningSky.Glare<.004 and light.Sunbeams.Intensity<.003)
    displayMenu.select("shadows",1)
    displayMenu.select("shake",1)
    displayMenu.select("effects",1)
    displayMenu.select("flash",2)
    displayMenu.select("reduce",2)
    displayMenu.select("mode",3)
    local bright=light.Brightness
    assert(light.Spring.Brightness==0 and light.ExposureCompensation<=0,"bright mode white lift")
    assert(math.abs(bright-2.704)<.001 and Display.peak==0 and Display.sparse and not light.GlobalShadows and camLevel==0)
    local folder=Instance.new("Folder",workspace)
    local target=actor("Nut",2,folder)
    local duel={actors={actor("Pea",1,folder),target},field=field,root=folder}
    local cf=CFrame.new(0,5,-96)
    local function strike(at,id)
        fx.receive(duel,{{kind="hit",t=at,id=id,seat=2,x=126,y=90,nx=1,ny=0,amount=8}},at,false,at)
        fx.pose(target,cf,at,false)
        fx.draw(duel,at)
        return duel.bursts[#duel.bursts]
    end
    local b=strike(1,1)
    assert(target.light.FillTransparency==1 and b.pop.Transparency==1 and not b.spray.glint and b.spray.dry)
    assert(#b.spray.particles==5 and b.label.Text~="" and target.press,"impact lost")
    displayMenu.select("reduce",1)
    displayMenu.select("mode",2)
    assert(Display.peak==.5 and math.abs(light.Brightness-sun)<.001)
    displayMenu.select("shadows",2)
    displayMenu.select("effects",2)
    displayMenu.select("flash",3)
    displayMenu.select("shake",2)
    local first=strike(2,2)
    assert(math.abs(target.light.FillTransparency-.475)<.001 and first.pop.Transparency<1)
    local second=strike(2.11,3)
    assert(second.pop.Transparency==1 and target.light.FillTransparency==1 and target.press.at==2.11)
    assert(camLevel==1 and light.GlobalShadows and not Display.sparse)
    folder:Destroy()
    displayMenu.close()
    assert(not displayMenu.backdrop.Visible)
    print("DISPLAYCHECK PASS",soft,sun,bright,"16 buttons, reduced flash, motion, sparse, repeated hits, restore")
end
local v={generation=101,phase="choose",seat=1,field=field,locked=false}
redraw(v)
task.wait(.15)
assert(#actions:GetChildren()>=4,"selection")
local function show(phase)
    v=table.clone(v)
    v.phase=phase
    redraw(v)
end
v.choices={"Pea","Double"}
show("launch")
-- Watch the four flower boxes for a complete breeze cycle, without advancing the match.
if game:GetService("Lighting"):FindFirstChild("MorningSky") then
    local petals,blades,verge={},{},{}
    local function rootOf(p) return p.Position-p.CFrame.RightVector*(p.Size.X*.42) end
    for _,p in ipairs(workspace.Garden:GetChildren()) do
        if p.Name=="VergeBlade" and math.abs(p.Position.Z-field.z)<12 and math.abs(p.Position.X-field.x)<16 then
            table.insert(verge,{p,p.CFrame.UpVector,rootOf(p)})
        end
        if p.Name=="SpringBlade" and math.abs(p.Position.Z-field.z)<12 and math.abs(p.Position.X-field.x)<16 then
            table.insert(blades,{p,p.CFrame.UpVector})
        end
        if p.Name=="MorningPetal" and math.abs(p.Position.Z-field.z)<12 and math.abs(p.Position.X-field.x)<19 then
            table.insert(petals,p)
        end
    end
    assert(#petals==4,"four petal emitters")
    assert(#blades==16,"eight paired shoots")
    local moving={}
    local started=os.clock()
    repeat
        task.wait(.08)
        for _,pair in ipairs(verge) do
            local p=pair[1]
            assert((rootOf(p)-pair[3]).Magnitude<.003,"grass root drifting")
            if (p.CFrame.UpVector-pair[2]).Magnitude>.003 then moving.verge=true end
        end
        for _,pair in ipairs(blades) do
            local p=pair[1]
            assert(math.abs(p.Position.Z-field.z)>9 and not p.CanQuery and not p.CanCollide)
            if (pair[2]-p.CFrame.UpVector).Magnitude>.003 then moving.breeze=true end
        end
        for _,p in ipairs(petals) do
            if p.Transparency<.9 then
                assert(math.abs(p.Position.X-field.x)>bounds.Size.X/2+1,"petal over firing lane")
                local last=moving[p]
                if last and (p.Position-last).Magnitude>.04 then moving.done=true end
                moving[p]=p.Position
            end
        end
    until (moving.done and moving.breeze) or os.clock()-started>8.7
    assert(moving.done,"missing petal motion")
    assert(moving.breeze,"missing spring leaf motion")
    if game.ReplicatedStorage:FindFirstChild("Meadow") then
        assert(#verge==42 and moving.verge,"moving perimeter blades "..#verge)
        print("VERGECHECK PASS 42 fixed roots and local wind")
    end
    print("BREEZECHECK PASS",#blades)
    print("PETALCHECK PASS visible motion, outside court")
end
task.wait(.5)
local stage=assert(workspace:FindFirstChild("DuelCourt_101"),"synthetic launch lost to "..tostring(state.phase))
assert(stage:FindFirstChild("Aim"),"launch dots")
for _,x in ipairs({0,Rules.width}) do
    for _,y in ipairs({0,Rules.height}) do
        local wx,wz=Rules.toWorld(field,x,y)
        local _,onScreen=workspace.CurrentCamera:WorldToViewportPoint(Vector3.new(wx,field.y,wz))
        assert(onScreen,"corner offscreen")
    end
end
print("FRAMINGCHECK PASS four playing corners inside launch viewport")
v.balls=Rules.new(v.choices,{0,math.pi}).balls
v.time=.669
show("fight")
-- Observe the rendered intake, including on a busy Studio frame. A fixed
-- wait can wake before the first court render or after the lip reopened.
local bell=stage.Seat1:FindFirstChild("Bell",true)
local started=os.clock()
local narrow=math.huge
repeat
    game:GetService("RunService").RenderStepped:Wait()
    narrow=math.min(narrow,bell.Size.Y)
until narrow<1.35 or os.clock()-started>.095
assert(narrow<1.35 and not stage:FindFirstChild("Purse",true),"actual bell closes")
v.balls[1].nextShot=1.60
v.time=.8
v.events={{id=1,t=.8,kind="fire",seat=1,nx=1,ny=0}}
v.shots={{id=1,owner=1,x=70,y=90,vx=180,vy=0,born=.8}}
show("fight")
task.wait(.06)
assert(bell.Size.Y>narrow and stage:FindFirstChild("Seed",true),"bell release")
print("MOUTHCHECK PASS",narrow,bell.Size.Y)
v.time=1
v.shots={{id=1,owner=1,x=103,y=90,vx=180,vy=0,born=.75},{id=2,owner=2,x=161,y=90,vx=-180,vy=0,born=.8}}
show("fight")
task.wait(.18)
assert(stage:FindFirstChild("Sight") and not stage:FindFirstChild("Aim"),"aim markers")
assert(stage:FindFirstChild("FriendlyWake",true) and stage:FindFirstChild("OtherWake",true),"trails")
for _,n in ipairs({"GroundShade","Soil","Team"}) do
    assert(not stage:FindFirstChild(n,true),"remaining floor layer "..n)
end
local layers,inks=0,0
local footprints={}
for _,p in ipairs(stage:GetDescendants()) do
    if p.Name=="SoftContact" then
        layers+=1
        assert(not p.CanCollide and not p.CanQuery and not p.CanTouch and not p.CastShadow)
        assert(math.abs(p.Size.Y-.016)<.001,"contact thickness")
        footprints[p.Parent]=footprints[p.Parent] or {}
        table.insert(footprints[p.Parent],p)
    elseif p.Name=="HitLight" then
        inks+=1
        assert(p.Enabled and p.OutlineTransparency<.2 and p.DepthMode==Enum.HighlightDepthMode.Occluded)
    end
end
assert(layers==6 and inks==2,"contact patch or outlines")
local actors=0
for root,parts in pairs(footprints) do
    actors+=1
    assert(#parts==3,"missing contact layer on "..root.Name)
    table.sort(parts,function(a,b) return a.Size.X>b.Size.X end)
    print("CONTACT ALPHAS",root.Name,parts[1].Transparency,parts[2].Transparency,parts[3].Transparency)
    for i,target in ipairs({.926,.877,.828}) do
        assert(math.abs(parts[i].Transparency-target)<.018,"contact fade "..i.." "..parts[i].Transparency)
        if i>1 then assert(parts[i].Size.X<parts[i-1].Size.X and parts[i].Size.Z<parts[i-1].Size.Z,"contact width") end
    end
end
assert(actors==2,"expected contact shading for both plants")
print("ARTCHECK PASS",layers,inks)
assert(stage:FindFirstChild("SeedShadow",true),"projectile shadow missing")
assert(clockPanel.Visible and clockPanel.Text=="1:29" and life[1].plaque.Visible,"fight hud")
v.balls[2].hp-=8
v.events={{id=2,t=1,kind="hit",seat=2,x=190,y=90,nx=1,ny=0,amount=8}}
v.shots={}
show("fight")
assert(life[2].loss.Size.X.Scale>life[2].fill.Size.X.Scale,"damage strip start")
local first=assert(stage:FindFirstChild("PeaSpray",true))
assert(#first:GetChildren()==14 and not stage:FindFirstChild("SeedShadow",true))
task.wait(.055)
local streak=assert(first:FindFirstChild("JuiceDrop"))
assert(streak.Size.Z/streak.Size.X<1.5 and not first:FindFirstChild("JuiceStreak"))
assert(streak.Position.X<Rules.toWorld(field,190,90) and streak.Transparency<1,"back spray")
task.wait(.1)
assert(not life[1].flash and not life[2].flash,"attack flashed a plaque")
v.time=1.16
v.balls[1].hp-=7
v.events={{id=3,t=1.16,kind="hit",seat=1,x=70,y=90,nx=-1,ny=0,amount=7}}
show("fight")
assert(life[1].flash and life[1].hp.Text=="293 / 300" and life[1].plaque.BackgroundColor3.R>.42,"local hit plaque")
local fade=life[1].flash
show("fight")
assert(life[1].flash==fade and not life[2].flash,"replayed hit")
local seen=false
for _,obj in ipairs(stage:GetChildren()) do
    local spray=obj:FindFirstChild("PeaSpray")
    if spray and spray~=first then seen=true end
end
assert(seen,"second spray")
task.wait(.56)
assert(not stage:FindFirstChild("PeaSpray",true),"spray cleanup")
local finalColor=life[1].plaque.BackgroundColor3
print("DEFENDCOLOR",finalColor,ink,fade.PlaybackState)
local err=math.max(math.abs(finalColor.R-ink.R),math.abs(finalColor.G-ink.G),math.abs(finalColor.B-ink.B))
assert(err<1/255 and fade.PlaybackState==Enum.PlaybackState.Completed,"local feedback did not settle")
print("DEFENDCHECK PASS local tint and plaque synchronous with HP, no replay, fade finished")
task.wait(.32)
assert(not stage:FindFirstChild("Impact"),"damage label cleanup")
print("IMPACTCHECK PASS soft foot shadows, seed shadow, reverse streak, repeat hits, cleanup")
assert(life[2].loss.Size==life[2].fill.Size and not stage:FindFirstChild("Seed"),"damage strip end")
-- Check held screen coordinates against an actual moving root and camera.
local cam=workspace.CurrentCamera
local x,z=Rules.toWorld(field,v.balls[1].x,v.balls[1].y)
local mark=Vector3.new(x,field.y+2.21,z+6)
local screen,onScreen=cam:WorldToViewportPoint(mark)
assert(onScreen and View.aim(screen,true),"invalid test aim")
v.balls[1].x+=15
v.time=1.25
v.events={}
show("fight")
task.wait(.11)
local expected=math.atan2(6,-15*field.scale)
assert(math.abs(View.direction()-expected)<.003,"held point drift")
View.release()
local angle=View.direction()
v.balls[1].x+=8
v.time=1.34
show("fight")
task.wait(.11)
assert(View.direction()==angle,"released aim drift")
print("AIMCHECK PASS",math.deg(angle))
-- A visible pellet is nearly two studs from the hit. It keeps its
-- original part until its final flight, even across repeated packets.
local oldHP=v.balls[2].hp
v.time=1.44
v.shots={{id=8,owner=1,x=174,y=90,vx=180,vy=0,born=1.04}}
show("fight")
task.wait(.09)
local seed=assert(stage:FindFirstChild("Seed"))
v.time=1.51
v.shots={}
v.events={{id=4,shotId=8,t=1.51,kind="hit",seat=2,x=187,y=90,nx=1,ny=0,amount=8}}
v.balls[2].hp-=8
show("fight")
show("fight")
assert(seed.Parent and View.health(2)==oldHP and not stage:FindFirstChild("Impact"),"ordinary hit too early")
local function paired(was,after)
    local start=os.clock()
    repeat
        Run.RenderStepped:Wait()
        local hp=View.health(2)
        local pop=stage:FindFirstChild("JuiceFlash",true)
        assert((hp==was and not pop) or (hp==after and pop),"HP out of step with impact")
        assert(life[2].hp.Text==string.format("%d / %d",hp,Rules.plants.Double.life),"top HUD mismatch")
        local bar=stage.Seat2.Health:FindFirstChildOfClass("Frame"):FindFirstChildOfClass("Frame")
        assert(math.abs(bar.Size.X.Scale-hp/Rules.plants.Double.life)<.001,"world bar mismatch")
        if hp==after then return end
    until os.clock()-start>.4
    error("no impact")
end
paired(oldHP,oldHP-8)
assert(not seed.Parent and not stage:FindFirstChild("ShortFlight"),"ordinary flight replay")
print("FLIGHTCHECK PASS reused seed, two health displays and flash aligned")
task.wait(.59)
-- Hit and release in the same packet, with an overkill on the last HP.
v.balls[2].x=v.balls[1].x+22.5
v.balls[2].hp=5
v.time=1.55
v.events={}
show("fight")
task.wait(.09)
local origin=v.balls[1].x+Rules.muzzle
v.events={{id=5,shotId=9,t=1.60,kind="fire",seat=1,x=origin,y=90,nx=1,ny=0},
          {id=6,shotId=9,t=1.60,kind="hit",seat=2,x=origin+1.5,y=90,nx=1,ny=0,amount=8}}
v.time=1.60
v.balls[2].hp=0
v.result=1
show("result")
assert(View.health(2)==5 and not note.Visible and not actions.Visible,"early result")
paired(5,0)
assert(actions.Visible and note.Visible and not stage:FindFirstChild("ShortFlight"),"late result")
print("FINISHCHECK PASS short flight, last HP and result aligned")
task.wait(.12)
assert(not stage:FindFirstChild("Sight"),"end cleanup")
redraw({phase="garden"})
assert(not root.Visible and not stage.Parent,"exit")
log("PASS mesh, selection, aim, trails, hit, HUD and cleanup")
end)
if not ok then log("CLIENT ERROR",tostring(err)) end
local text=table.concat(out," | ")
print("CourtVisualCheck",text)
game.ReplicatedStorage:WaitForChild("VisualCheck"):FireServer(text)
]]

print("CourtVisualCheck START")
local result=svc:ExecutePlayModeAsync({audio=true})
print("CourtVisualCheck RESULT",result)
-- Some Studio builds return before the test server reports its result.
if result==nil then task.wait(32) end
print("DONE")
