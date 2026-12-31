-- Fixed-step camera and mesh review in an isolated, transient Studio client.
local service=game:GetService("StudioTestService")
local storage=game.ReplicatedStorage
local show=storage.PlantShow
local code,n=show.Source:gsub("workspace:GetServerTimeNow%(%)","script:GetAttribute('FrameTime')")
assert(n==1)
show.Source=code
local event=Instance.new("RemoteEvent",storage)
event.Name="DrakeResult"
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.DrakeResult.OnServerEvent:Once(function(_,msg)
    print("DRAKE SERVER",msg)
    test:EndTest(msg)
end)
task.delay(102,function() test:EndTest("TIMEOUT") end)
]=]
game.StarterPlayer.StarterPlayerScripts.DuelClient.Source=[=[
local storage=game.ReplicatedStorage
local function test()
    local Display=require(storage.DisplaySettings)
    local Rules=require(storage.Combat)
    local Show=require(storage.PlantShow)
    local clock=storage.PlantShow
    local Garden=require(storage.GardenFX)
    local Cast=require(storage.GardenCast)
    local Audio=require(storage.CourtAudio)
    local Effects=require(storage.PlantEffects)
    local V=Vector3.new
    local F,A=CFrame.new,CFrame.Angles
    local function values(...)
        local t={...}
        for j,x in ipairs(t) do t[j]=string.format("%.6g",x) end
        return table.concat(t," ")
    end
    local function dump(frame,scene,focus,distance,dir)
        local rows={}
        local count=0
        local function flush()
            print("G83",frame,table.concat(rows,";"))
            table.clear(rows)
        end
        for _,p in ipairs(scene.root:GetDescendants()) do
            if p:IsA("BasePart") then
                local fade=1-(1-p.Transparency)*(1-p.LocalTransparencyModifier)
                if fade<.994 then
                    local name=p:IsA("MeshPart") and p.Name or "Oval"
                    local size=p.Size
                    table.insert(rows,name.." "..p.Color:ToHex().." "..values(fade,size.X,size.Y,size.Z,p.CFrame:GetComponents()))
                    count+=1
                    if #rows==8 then flush() end
                end
            end
        end
        if #rows>0 then flush() end
        local a,b=scene.actors[1],scene.actors[2]
        a,b=a.showPose and a.showPose.pos or a.now,b.showPose and b.showPose.pos or b.now
        print("C83",frame,count,values(focus.X,focus.Y,focus.Z,distance,dir.X,dir.Y,dir.Z,a.X,a.Y,a.Z,b.X,b.Y,b.Z,scene.show and scene.show.exit or 0))
    end
    local field={x=0,y=0,z=0,scale=2/15}
    local function actor(b)
        local u={footprint={},model=Cast.model(b.kind,true),root=Instance.new("Folder"),light={},
            cast=Cast,life=1,rig={weight=0},
            kind=b.kind,phase=1.31,snapshot=b,facing=b.aim,angle=b.aim}
        u.model.Parent=u.root
        assert(u.model:GetAttribute("Sculpted"))
        return u
    end
    local function sceneAt(side,pass)
        local battle=Rules.new({"Torch","Husk"},{side==1 and 0 or math.pi,side==1 and math.pi or 0})
        local a,b=table.unpack(battle.balls)
        a.x,b.x=112-43*side,112+43*side
        a.y,b.y,a.vx,a.vy,b.vx,b.vy=80,80,0,0,0,0
        a.nextShot,b.nextShot,b.hp=.45,math.huge,145
        if pass==5 then
            -- Use a surviving practice target so the actual wall explosion
            -- and the complete fire-to-ash transition are visible.
            a.x,b.x,b.hp=112,194,Rules.plants.Husk.life
        end
        local scene={root=Instance.new("Folder"),actors={actor(a),actor(b)},field=field,received=0,
            garden=Garden,shots={}}
        for _,u in ipairs(scene.actors) do u.root.Parent=scene.root end
        if pass~=4 then scene.seat=1 end
        return scene,battle
    end
    local pre={root=Instance.new("Folder")}
    Garden.sync(pre,{choices={"Torch","Husk"}})
    local deadline=os.clock()+23
    repeat
        task.wait(.14)
        assert(os.clock()<deadline,"cast unavailable")
    until Cast.ready("Torch") and Cast.ready("Husk")
    -- Wait for the effect library to finish baking before sampling the first frame.
    pre.seeds.cap=8
    repeat
        task.wait(.11)
        pre.seeds.used,pre.seeds.n=0,0
        pre.seeds.emit("SunDrake",F(),1,1,1,0)
        assert(os.clock()<deadline,"effect templates unavailable")
    until pre.seeds.meshes.SunDrake
    pre.root:Destroy()
    for pass=1,5 do
        Display.reduce,Display.effects=pass==3,pass==4 and 1 or 2
        Display.apply()
        local side=pass==2 and -1 or 1
        local scene,s=sceneAt(side,pass)
        local a,b=table.unpack(s.balls)
        local won
        local cues,heard={},0
        Audio.play=function(_,id,at,gain,pitch,slot)
            assert(pass~=4,"spectator heard "..id)
            if slot and slot:sub(1,5)=="show_" then
                if cues[slot] then assert(at-cues[slot]>.25,"double cue") end
                cues[slot]=at
                heard+=1
            end
            if pass==5 then print("S83",id,at,gain,pitch) end
        end
        local crest,margin,peak,smoke,shockwave,close=0,0,0,0,0,99
        local edge
        local firstAsh,lastHot,lastBed,wall=false,0,0,false
        for frame=0,(pass==5 and 599 or 539) do
            local now=frame/60
            if not won then
                if frame>0 then Rules.step(s,1/60) end
                if pass==5 and a.series==5 and not a.manual then Rules.fireControl(s,1,"manual") end
                scene.received=now
                for j,u in ipairs(scene.actors) do
                    local q=s.balls[j]
                    local x,z=Rules.toWorld(field,q.x,q.y)
                    u.now,u.sim,u.hp,u.facing=V(x,0,z),s.time,q.hp,q.aim
                    u.due=now+q.nextShot-s.time
                    u.life=q.hp/Rules.plants[q.kind].life
                    u.to=u.now
                end
                Garden.sync(scene,s)
                Effects.receive(scene,s.events,now,pass~=4,s.time)
                if pass==5 then
                    for _,e in ipairs(s.events) do
                        if e.fx=="DragonBurst" and e.kind=="hit" then
                            assert(e.amount==6 and e.reduced,"blast falloff")
                            wall=true
                        end
                    end
                end
                if s.result then
                    assert(s.result==1 and a.series==5 and a.heat==0 and b.hp==0)
                    won=now+.09
                    Show.sync(scene,{result=1,showAt=won,balls=s.balls})
                end
            end
            clock:SetAttribute("FrameTime",now)
            local presenting=Show.sample(scene,now,s.result)
            for index,u in ipairs(scene.actors) do
                if not u.departed then
                    local p=u.showPose
                    if p then u.facing=p.yaw end
                    u.finished=s.result~=nil
                    u.opposite=scene.actors[3-index].now
                    Effects.pose(u,F(p and p.pos or u.now)*A(0,-u.facing,0),now,false)
                    if p then Show.afterPose(u) end
                end
            end
            Garden.draw(scene,now,presenting)
            Effects.draw(scene,now)
            local age=won and now-won or -1
            local dragon
            peak=math.max(peak,scene.seeds.used+scene.seeds.n)
            assert(scene.seeds.used+scene.seeds.n<scene.seeds.cap,"pool exhaustion")
            for _,p in ipairs(scene.seeds.root:GetChildren()) do
                if p.Transparency<.97 then
                    assert(p:IsA("MeshPart") and p:GetAttribute("BakedSurface") and not p.CanCollide)
                    if p.Name=="ScorchCoal" then lastHot=now end
                    if p.Name=="ScorchBed" then
                        firstAsh=firstAsh or now
                        lastBed=now
                    end
                    if p.Name=="SunDrake" then
                        assert(not dragon,"double dragon")
                        dragon=p
                        if age>.62 then
                            crest=math.max(crest,p.Position.Y)
                            if age>=1.94 and age<2.02 then
                                local nose=p.CFrame:PointToWorldSpace(V(.49*p.Size.X,0,0))
                                close=math.min(close,(nose-scene.show.b-V(0,1.53,0)).Magnitude)
                            end
                        end
                    elseif p.Name=="WarmAsh" and age>2.4 then smoke+=1
                    elseif p.Name=="FireCrown" and age>1.96 then shockwave+=1 end
                end
            end
            if age>1.984 and age<1.998 then
                assert((scene.show.hitZoom>.87)==(pass<3),"hit camera")
            end
            if age>=3.18 then
                assert(scene.show.celebrating and scene.actors[2].departed and scene.seeds.used==0,"cleanup")
            end
            for _,aspect in ipairs({16/9,9/16}) do
                local center=pass==5 and V(5.72,2.16,0) or V(0,2.01,0)
                local shock=scene.punch
                if shock and now-shock.at<shock.duration and not Display.reduce then
                    center+=V(shock.x,0,shock.z)*shock.strength*Effects.feedback.camera*shock.wave((now-shock.at)/shock.duration)
                end
                -- A closer practice view for review. Use the game's presentation camera on the result.
                local focus,distance,dir=Show.camera(scene,center,math.max(pass==5 and 21.96 or 20.1,28/aspect),aspect,1)
                if not presenting then dir=V(.099,.51,.873).Unit end
                if pass==5 and aspect>1 then dump(frame,scene,focus,distance,dir) end
                if age>.41 then
                    local cam=CFrame.lookAt(focus+dir*distance,focus)
                    local function check(p)
                        if not p then return end
                        local q=cam:PointToObjectSpace(p.Position)
                        local function extent(d)
                            return .5*(p.CFrame:VectorToObjectSpace(d)*p.Size).Magnitude
                        end
                        local h=-q.Z*math.tan(math.rad(18))
                        local ratio=math.max((math.abs(q.X)+extent(cam.RightVector))/h/aspect,(math.abs(q.Y)+extent(cam.UpVector))/h)
                        if ratio>margin then edge=string.format("%s %d %.3f",p.Name,frame,aspect) margin=ratio end
                    end
                    check(scene.actors[1].model.DragonFin)
                    if age<2.07 then check(scene.actors[2].model.CutShell) end
                    check(dragon)
                    if dragon then
                        check(scene.seeds.root.SolarWingR)
                        check(scene.seeds.root.SolarWingL)
                    end
                end
            end
            if frame%14==0 then task.wait() end
        end
        print("SAMPLE83",pass,won,crest,margin,close,peak,smoke,shockwave,heard,edge)
        if pass==5 then
            print("WALL96",firstAsh,lastHot,lastBed,wall,b.hp,scene.seeds.used)
            assert(wall and b.hp==109 and not s.result and not s.fireTrails and scene.seeds.used==0)
            assert(firstAsh and firstAsh<5.4 and lastHot>7 and lastHot<7.8 and lastBed>8.8 and lastBed<9.4)
            scene.root:Destroy()
            break
        end
        assert(won and smoke>0 and shockwave>0 and close<2.8,"dive")
        assert(margin<.99,"framing "..margin)
        if pass==3 then assert(crest<7.8) else assert(crest>8.1) end
        if pass==4 then assert(heard==0) else
            assert(heard==10 and cues.show_crash==cues.show_weight and math.abs(cues.show_crash-won-1.98)<.019,"audio")
        end
        Show.sync(scene,{})
        assert(not scene.actors[1].showPose and not scene.show)
        scene.root:Destroy()
    end
    return "PASS 4 cinematic passes and 600 near-wall frames, both directions, sparse spectator, reduced motion, dive, wall, cooling and cleanup"
end
local ok,result=pcall(test)
local message=ok and result or "CLIENT ERROR "..tostring(result)
print("DrakeCheck",message)
storage.DrakeResult:FireServer(message)
]=]
local result=service:ExecutePlayModeAsync({audio=true})
print("DRAKE RESULT",result)
if result==nil then task.wait(70) end
print("DONE")
