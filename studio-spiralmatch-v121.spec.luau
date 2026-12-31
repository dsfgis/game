-- Loaded only by the local Studio test runner. Pin the training positions so
-- this exercises real input, snapshots, contact and release on every run.
local test=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent",game.ReplicatedStorage)
probe.Name="SpiralCheck"
local server=game.ServerScriptService.Duel
local source,n=server.Source:gsub("Combat%.step%(b,1/60%)",[=[
if b.time==0 then
    local a,z=table.unpack(b.balls)
    a.x,a.y,z.x,z.y=40,80,215.75,80
    a.vx,a.vy,z.vx,z.vy=0,0,0,0
end
Combat.step(b,1/60)
]=])
assert(n==1)
server.Source=source.."\n"..[=[
local test=game:GetService("StudioTestService")
Storage.SpiralCheck.OnServerEvent:Once(function(_,msg)
    print("SPIRAL MATCH SERVER",msg)
    test:EndTest(msg)
end)
task.delay(46,function() test:EndTest("TIMEOUT") end)
]=]
local view=game.ReplicatedStorage.CourtView
view.Source=view.Source:gsub("return View%s*$","View.sampleFit=fitRails\nreturn View")
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source:gsub("league%.sync%(v%)",[=[
if v.phase=="fight" then
    v.season={stage="battle",round=2,game=3,sides={{sun=215,life=3,wins=2},{sun=90,life=1,wins=0}}}
end
league.sync(v)
]=])
client.Source=client.Source.."\n"..[=[
local function check()
    local function waitFor(f)
        local start=os.clock()
        while not f() do
            if os.clock()-start>11 then error("timeout "..state.phase) end
            Run.Heartbeat:Wait()
        end
    end
    waitFor(function() return state.phase=="choose" end)
    emit("choose","Husk")
    waitFor(function() return state.phase=="launch" end)
    emit("launch",{heading=0,manual=true})
    waitFor(function() return state.phase=="fight" and spiralPanel.button.Visible end)
    local stage=assert(workspace:FindFirstChild("DuelCourt_"..state.field.id))
    waitFor(function() return root.AbsoluteSize.X>0 and root.GardenScore.Visible end)
    local board=root.GardenScore
    assert(board.Position.Y.Scale>=.91 and board.Round.Title.Text:find("2"),"round placement")
    assert(not root:FindFirstChild("ImpactOptions") and not root:FindFirstChild("Sensitivity"))
    assert(modeButton.Position.Y.Scale+modeButton.Size.Y.Scale<.16,"fire mode overlaps field")
    assert(displayMenu.button.Position.Y.Scale<.02,"setting toggle")
    displayMenu.open()
    local prefs=displayMenu.backdrop.Preferences
    assert(prefs:FindFirstChild("Sensitivity") and prefs:FindFirstChild("motor1") and prefs:FindFirstChild("AimUp"),"options missing")
    displayMenu.select("shake",3)
    assert(camLevel==2)
    displayMenu.close()
    assert(not displayMenu.backdrop.Visible)
    local f=state.field
    local halfX,halfZ=Rules.width*f.scale*.5,Rules.height*f.scale*.5
    local lens=math.tan(math.rad(18))
    local dir=Vector3.new(0,.726,.69).Unit
    local cases=0
    local function corners(check)
        for _,x in ipairs({-halfX-.22,halfX+.22}) do
            for _,z in ipairs({-halfZ-.22,halfZ+.22}) do
                for _,y in ipairs({0,1.85}) do
                    check(Vector3.new(f.x+x,f.y+y,f.z+z))
                end
            end
        end
    end
    for _,res in ipairs({{1920,1080,58},{1366,768,58},{1024,768,58},{2400,1080,82},{844,390,50},{640,360,56},{390,844,60},{1280,720,0}}) do
        local w,h,inset=table.unpack(res)
        local top=(inset+(h-inset)*.163)/h
        local bottom=(inset+(h-inset)*.841)/h
        for _,kick in ipairs({Vector3.zero,Vector3.new(.52,0,0),Vector3.new(-.52,0,0),Vector3.new(0,0,.52),Vector3.new(0,0,-.52)}) do
            for _,lift in ipairs({0,1}) do
                local c,d=View.sampleFit(Vector3.new(f.x,f.y+1.2+lift*3.5,f.z+1.6),34*(1+.135*lift),f,halfX,halfZ,w/h,lens,top,bottom)
                local cc=CFrame.lookAt(c+kick+dir*d,c+kick)
                corners(function(p)
                    local q=cc:PointToObjectSpace(p)
                    local sx,sy=.5-q.X*h/(2*lens*q.Z*w),.5+q.Y/(2*lens*q.Z)
                    assert(sx>=0 and sx<=1 and sy>=top and sy<=bottom,"rail occlusion "..w.." "..sx.." "..sy)
                    cases+=1
                end)
            end
        end
    end
    print("RAIL121",cases,board.Round.Title.Text,board.Resource1.Text,board.Resource2.Text)
    local cam=workspace.CurrentCamera
    task.wait(.45)
    local inset=game.GuiService:GetGuiInset()
    local rootY=root.AbsoluteSize.Y
    local function liveCheck()
        local high,low=inset.Y+rootY*.163,inset.Y+rootY*.841
        corners(function(p)
            local q,inside=cam:WorldToViewportPoint(p)
            assert(inside and q.Y>=high-1 and q.Y<=low+1,"live wall outside HUD bounds "..q.Y.." "..high.." "..low)
        end)
    end
    print("HUD121",cam.ViewportSize,inset,root.AbsoluteSize,board.AbsolutePosition,board.AbsoluteSize)
    liveCheck()
    local cast,held,slow,done=0,false,false,false
    local top,drawn,mid=0,false,false
    local at,span,heard,peak= nil,nil,false,0
    local press=function()
        beginInput({KeyCode=Enum.KeyCode.E,UserInputType=Enum.UserInputType.Keyboard},false)
    end
    press()
    waitFor(function()
        local a,z=table.unpack(state.balls)
        if a.drillUsed and not done then
            done=true
            assert(not spiralPanel.button.AutoButtonColor)
            press()
            emit("special",0)
        end
        if z.drawIn and z.x<215 then drawn=true end
        if a.drill and z.x<121 then mid=true end
        if z.drillSlow then slow=true end
        if z.drillHeld then
            assert(spiralPanel.button.Phase1.Visible and board.Visible,"armour or scoreboard")
            liveCheck()
            held=true at=a.drill.at
            local drive=stage:FindFirstChild("Cue_drillRotor")
            local soil=stage:FindFirstChild("Cue_drillGrind")
            local wind=stage:FindFirstChild("Cue_drillWind")
            if drive and soil and wind and wind.IsPlaying and drive.IsPlaying and soil.IsPlaying then
                assert(wind.SoundId:find("PlantDuelV120",1,true),"wind fallback")
                assert(drive.SoundId:find("PlantDuelV119",1,true) and soil.SoundId:find("PlantDuelV119",1,true),"fallback")
                heard=true
                peak=math.max(peak,drive.PlaybackSpeed)
            end
        end
        for _,e in ipairs(state.events or {}) do
            if e.id>top then
                top=e.id
                if e.fx=="Drill" and e.kind=="bloom" then cast+=1 end
                if e.fx=="DrillCrash" then
                    liveCheck()
                    assert(e.amount==110 and e.direct)
                    span=e.t-at
                    assert(span>=2.8-1e-6 and span<=3.2+1e-6)
                    print("PRESSURE121",span)
                end
            end
        end
        return span and state.time>at+span+.28
    end)
    print("SPIRALMATCH",cast,held,slow,done,drawn,mid)
    print("MOTORS121",heard,peak)
    assert(heard and peak>1 and not stage:FindFirstChild("Cue_drillRotor") and not stage:FindFirstChild("Cue_drillGrind") and not stage:FindFirstChild("Cue_drillWind"),"spin playback and cleanup")
    assert(cast==1 and held and slow and done and drawn and mid)
    assert(not state.balls[2].drillHeld and stage:FindFirstChild("CrushDent",true))
    emit("leave")
    waitFor(function() return not stage.Parent end)
    return "PASS frame bounds, menu, live walls, E, wind with cleanup, timed push, wall to mid, duplicate rejection, snapshots, pressure, wall damage, scar and exit"
end
local ok,msg=pcall(check)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SpiralMatch",msg)
Storage.SpiralCheck:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("V121 MATCH RESULT",result)
if result==nil then task.wait(48) end
print("DONE")
