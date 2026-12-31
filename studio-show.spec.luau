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
local create,step=Combat.new,Combat.step
local roundNo=0
Combat.new=function(choices,headings)
    roundNo+=1
    local s=create(choices,headings)
    local a,b=s.balls[1],s.balls[2]
    a.vx,a.vy,b.vx,b.vy,a.nextShot,b.nextShot=0,0,0,0,math.huge,math.huge
    a.x,a.y,b.x,b.y=15,145,209,15
    if a.kind=="Nut" then
        a.x,a.y,b.x,b.y=210,39,210,9
        a.orbs={}
    elseif a.kind=="Double" then
        a.x,a.y,b.x,b.y=203,16,22,129
    end
    b.hp=1
    return s
end
Combat.step=function(s,dt)
    if not s.injected and s.time>=.4 then
        s.injected=true
        local a,b=s.balls[1],s.balls[2]
        if roundNo==4 then
            s.time=Combat.limit-.001
        elseif a.kind=="Nut" then
            a.y=28
        else
            s.shotId+=1
            table.insert(s.shots,{owner=1,id=s.shotId,x=b.x+6,y=b.y,vx=-180,vy=0,born=s.time})
        end
    end
    step(s,dt)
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
task.delay(62,function() test:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[=[
local probe=Storage:WaitForChild("ShowProbe")
local api=require(Storage.PlantShow)
local sample=api.sample
local seen={}
local latest
local afterPose=api.afterPose
api.afterPose=function(u)
    afterPose(u)
    if not latest or not u.showPose then return end
    if u==latest.actors[1] then
        if u.showPose.intro then
            seen.introFace=seen.introFace or u.mood=="surprise" or u.mood=="focus" or u.mood=="land"
        elseif u.showPose.finale then
            seen["face_"..tostring(u.mood)]=true
        end
    elseif u==latest.actors[2] and u.life<=0 and u.mood=="dizzy" then
        seen.koFace=true
    end
end
api.sample=function(s,now,result)
    local active=sample(s,now,result)
    if s.seat then
        latest=s
        if active then
            local c=s.show
            local a,b=s.actors[1],s.actors[2]
            if not result then
                seen.entry=true
                seen.lift=math.max(seen.lift or 0,a.showPose.pos.Y-a.now.Y)
            else
                seen.frames=(seen.frames or 0)+1
                seen.max=math.max(seen.max or 0,c.used)
                assert(c.used<=c.limit,"particle budget")
                if c.hitZoom>.04 then seen.shake=true end
                if c.celebrating then seen.win=true end
                local x,z=Rules.fromWorld(s.field,b.showPose.pos.X,b.showPose.pos.Z)
                if x<0 or x>Rules.width or z<0 or z>Rules.height then seen.out=true end
                local count=0
                for _,pool in pairs(c.pools) do
                    for index=1,pool.n do
                        local item=pool[index]
                        assert(item.Anchored and not item.CanCollide and not item.CanQuery and not item.CanTouch)
                        if item.Transparency<1 then
                            seen[item.Name]=true
                            if item.Name=="Spark" or item.Name=="Flame" or item.Name=="Frost" then count+=1 end
                        end
                    end
                end
                if c.kind=="Nut" and c.t>=1.16 and count>=50 then seen.combined=true end
                if next(s.shots) then error("stale live shots") end
            end
        end
    end
    return active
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
    for index,kind in ipairs({"Pea","Nut","Double","Pea"}) do
        seen={}
        emit("choose",kind)
        phase("intro")
        local stage=workspace:WaitForChild("DuelCourt_"..state.field.id,2)
        if index==4 then
            assert(state.canSkip)
            emit("skip")
        end
        phase("launch")
        assert(not stage:FindFirstChild("PlantEntrance"),"intro pool left behind")
        if index<4 then
            assert(seen.entry and seen.lift>.64,"missing entry "..kind)
            assert(seen.introFace,"missing entry face "..kind)
        end
        emit("launch",0)
        phase("fight")
        phase("result")
        if index==4 then
            assert(state.timeout and not state.showAt and not latest.show,"timeout played a KO")
            print("TIMEOUT PASS skipped rematch entry, no finale")
            emit("leave")
            phase("garden")
            assert(not stage.Parent)
            return "PASS all 3 openings, all 3 finishes, in-match facial expressions, audio, camera, HUD timing, empty orbs, victory, cleanup, skip, timeout"
        end
        assert(not note.Visible and not actions.Visible and state.result==1 and state.showAt,"premature results")
        local start=state.showAt
        waitFor(function() return actions.Visible and note.Visible end,"missing result")
        assert(workspace:GetServerTimeNow()-start>=Timing.duration[kind]-.02)
        waitFor(function() return seen.win and latest.actors[2].departed end,"victory")
        local s=latest
        local attack=({Pea="volley",Nut="rush",Double="charge"})[kind]
        assert(seen["face_"..attack],"missing finish face "..kind)
        assert(seen.face_cheer and seen.koFace,"missing winner or loser face "..kind)
        assert(View.health(2)==0 and state.balls[2].hp==0 and seen.out,"loser must leave field")
        local cues=s.show.cueTime
        assert(seen.shake and seen.max>50 and cues and (cues.show_clash or cues.show_blueBurn or cues.show_wallNut),"missing layers")
        assert(s.show.kind==kind and stage:FindFirstChild("Finale_"..kind))
        if kind=="Pea" then
            assert(seen.VolleyPea and seen.GiantPea and cues.show_hit,"pea finish")
        elseif kind=="Nut" then
            assert(seen.combined and seen.Power_thunder and seen.Power_fire and seen.Power_ice)
            assert(seen.Spark and seen.Flame and seen.Frost and #state.balls[1].orbs==0,"nut inventory")
        else
            assert(seen.IceShot and seen.IcePrison and seen.BlueShot and seen.BlueFire and seen.Frost,"second shot")
        end
        print("SHOW PASS",kind,seen.frames,seen.max,seen.lift,workspace:GetServerTimeNow()-start)
        local old=state.generation
        emit("again")
        phase("choose")
        assert(state.generation~=old and not stage.Parent,"rematch cleanup")
    end
end
local ok,res=pcall(run)
local message=ok and res or "CLIENT ERROR "..tostring(res)
print("GardenShowCheck",message)
probe:FireServer("finish",message)
]=]
print("GardenShowCheck START")
local result=svc:ExecutePlayModeAsync({audio=true})
print("GardenShowCheck RESULT",result)
if result==nil then task.wait(62) end
print("DONE")
