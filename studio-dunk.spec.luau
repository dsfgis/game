-- Sample real client geometry against the presentation clock in a transient Studio session.
local service=game:GetService("StudioTestService")
local storage=game.ReplicatedStorage
local show=storage.PlantShow
local code,n=show.Source:gsub("workspace:GetServerTimeNow%(%)","script:GetAttribute('DunkTime')")
assert(n==1)
show.Source=code
local event=Instance.new("RemoteEvent",storage)
event.Name="DunkResult"
local server=game.ServerScriptService.Duel
server.Source=[=[
local service=game:GetService("StudioTestService")
game.ReplicatedStorage.DunkResult.OnServerEvent:Once(function(_,msg)
    print("DUNK SERVER",msg)
    service:EndTest(msg)
end)
task.delay(90,function() service:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=[=[
local storage=game.ReplicatedStorage
local function test()
    local D=require(storage.DisplaySettings)
    local Models=require(storage.PlantModels)
    Models.prepareCourt()
    local Show=require(storage.PlantShow)
    local rig=require(storage.Melon)
    local audio=require(storage.CourtAudio)
    local clock=storage.PlantShow
    local v=Vector3.new
    local function actor(at,hp,facing)
        local u={footprint={},model=rig.model(true),root=Instance.new("Folder"),light={},now=at,to=at,kind="Melon",
            phase=1.31,hp=hp,life=hp/360,finished=true,facing=facing,angle=facing}
        u.model.Parent=u.root
        return u
    end
    local deadline=os.clock()+15
    repeat
        task.wait(.16)
        local m=rig.model(true)
        local ok=m.Gourd:GetAttribute("CourtFinish")=="CourtRind" and m.Loaded:GetAttribute("CourtFinish")=="CourtStriped"
        m:Destroy()
        if ok then break end
        assert(os.clock()<deadline,"missing baked skin")
    until false
    local function values(...)
        local t={...}
        for j,x in ipairs(t) do t[j]=string.format("%.5g",x) end
        return table.concat(t," ")
    end
    local function dump(frame,scene,focus,distance,dir)
        local partList={}
        local count=0
        local function flush()
            print("G82",frame,table.concat(partList,";"))
            table.clear(partList)
        end
        for _,p in ipairs(scene.root:GetDescendants()) do
            if p:IsA("BasePart") then
                local f=1-(1-p.Transparency)*(1-p.LocalTransparencyModifier)
                if f<.994 then
                    local mesh=p:GetAttribute("CourtFinish")
                    local id=mesh and mesh:sub(6) or (p.Name=="Spring" and "Coil" or p.Name:find("^FlyingRind") and "Shard" or "Oval")
                    local dim=p.Size
                    table.insert(partList,id.." "..p.Color:ToHex().." "..values(f,dim.X,dim.Y,dim.Z,p.CFrame:GetComponents()))
                    count+=1
                    if #partList==9 then flush() end
                end
            end
        end
        if #partList>0 then flush() end
        local a,b=scene.actors[1].showPose.pos,scene.actors[2].showPose.pos
        print("C82",frame,count,values(focus.X,focus.Y,focus.Z,distance,dir.X,dir.Y,dir.Z,a.X,a.Y,a.Z,b.X,b.Y,b.Z,scene.show.exit))
    end
    for pass=1,4 do
        D.reduce,D.sparse=pass==3,pass==4
        D.apply()
        local side=pass==2 and -1 or 1
        local a=actor(v(-5.06*side,0,0),279,side==1 and 0 or math.pi)
        local b=actor(v(5.06*side,0,0),0,side==1 and math.pi or 0)
        local scene={root=Instance.new("Folder"),actors={a,b},field={x=0,y=0,z=0,scale=2/15}}
        if pass~=4 then scene.seat=1 end
        a.root.Parent=scene.root
        b.root.Parent=scene.root
        Show.sync(scene,{result=1,showAt=0,balls={a,b}})
        local count=0
        local cues={}
        audio.play=function(_,id,at,gain,pitch,slot)
            assert(not cues[slot],"cue repeated "..slot)
            cues[slot]=at
            count+=1
            if pass==1 then print("S82",id,at,gain,pitch) end
        end
        local peak,spin,margin,closest,lowest=0,0,0,99,99
        local edge
        for frame=0,203 do
            local t=frame/60
            if pass==4 and t<1.83 then continue end
            clock:SetAttribute("DunkTime",t)
            assert(Show.sample(scene,t,1))
            local s=scene.show
            for i,u in ipairs(scene.actors) do
                if not u.departed then
                    local p=u.showPose
                    u.facing=p.yaw
                    rig.pose(u,CFrame.new(p.pos)*CFrame.Angles(0,-p.yaw,0),t,i==1 and s.celebrating)
                    Show.afterPose(u)
                end
            end
            local m=a.model
            peak=math.max(peak,a.showPose.pos.Y)
            spin=math.max(spin,math.abs(a.showPose.spin))
            assert((m.HingeSocket.Position-m.Hinge.Position).Magnitude<.01 and (m.CatchCollar.Position-m.Catch.Position).Magnitude<.01)
            assert(m.Spring.Size.Z>.10 and m.Spring.Size.Z<6,"spring")
            if frame==113 then
                local dir=m.Cradle.CFrame.UpVector
                assert(dir.Y<-.4 and dir.Y>-.76 and dir.X*side>.5,"swing passing forward")
            end
            if t>1.94 and t<2.05 then
                assert(m.Loaded.Size.X>3.7 and m.Cradle.CFrame.UpVector.Y<-.76 and m.Loaded.Transparency==0,"slam arm")
                closest=math.min(closest,(m.Loaded.Position-(s.b+v(0,1.55,0))).Magnitude)
            end
            if t>=2.05 and t<2.28 then
                assert(m.Loaded.Transparency==1 and s.root:FindFirstChild("FlyingRind1",true) and s.root:FindFirstChild("Juice",true),"splash")
                assert(not s.root:FindFirstChild("WatermelonJuice",true) and not s.root:FindFirstChild("Drop_whole",true))
            end
            if frame==123 then
                assert((s.hitZoom>.95)==(pass<3),"shake")
                assert(a.showPose.pos.Y>1 and b.showPose.squash>.26)
            end
            if t>=2.7 then
                assert(s.celebrating and b.departed and not s.fruitFX and m.Loaded.Transparency==0 and a.mood=="cheer","cleanup")
            end
            for _,aspect in ipairs({16/9,9/16}) do
                -- Match the camera that CourtView actually hands to Show.camera before
                -- the opening blend. Include the maximum 4.6% residual gameplay zoom.
                local rule=require(storage.Combat)
                local halfX,halfZ=rule.width*scene.field.scale*.5,rule.height*scene.field.scale*.5
                local tan=math.tan(math.rad(18))
                local far=math.max((halfZ+1.5)/tan,(halfX+2)/aspect/tan+halfZ*.69+1.25)
                local target,distance,dir=Show.camera(scene,v(0,1.2,1.6),far*.954,aspect,1)
                if pass==1 and aspect>1 then dump(frame,scene,target,distance,dir) end
                local cam=CFrame.lookAt(target+dir*distance,target)
                for _,part in ipairs({m.Loaded,m.Gourd,m.Cradle,b.model.Gourd}) do
                    if part.Transparency<.9 and not (part==b.model.Gourd and t>2.14) then
                        local q=cam:PointToObjectSpace(part.Position)
                        local r=part.Size
                        local function extent(d)
                            local v=part.CFrame:VectorToObjectSpace(d)
                            return .5*(v*r).Magnitude
                        end
                        local h=-q.Z*math.tan(math.rad(18))
                        local coverage=math.max((math.abs(q.X)+extent(cam.RightVector))/h/aspect,(math.abs(q.Y)+extent(cam.UpVector))/h)
                        if coverage>margin then
                            edge=string.format("%s %d %.3f",part.Name,frame,aspect)
                            margin=coverage
                        end
                        if part~=b.model.Gourd then lowest=math.min(lowest,part.Position.Y-extent(Vector3.yAxis)) end
                    end
                end
            end
            if frame%8==0 then task.wait() end
        end
        print("SAMPLE82",pass,peak,spin,closest,margin,lowest,count,edge)
        assert(closest<.49,"aim")
        if pass==3 then assert(peak<2.5 and spin==0) elseif pass~=4 then assert(peak>5.4 and spin>12.54) end
        if pass==4 then assert(count==0) else assert(count==10 and cues.show_pulp==cues.show_weight and math.abs(cues.show_pulp-2.05)<.001) end
        assert(margin<.99,"framing "..margin)
        assert(lowest>-.01,"below turf "..lowest)
        Show.sync(scene,{})
        assert(not a.showPose and not scene.show)
        scene.root:Destroy()
    end
    return "PASS two flips, 60 Hz, slam contact, 10 cues, framing, opposite sides, reduced motion, spectator and cleanup"
end
local ok,result=pcall(test)
local message=ok and result or "CLIENT ERROR "..tostring(result)
print("DunkCheck",message)
storage.DunkResult:FireServer(message)
]=]
local result=service:ExecutePlayModeAsync({audio=true})
print("DUNK RESULT",result)
if result==nil then task.wait(44) end
print("DONE")
