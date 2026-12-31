-- Only the Studio test copy is instrumented. The shipping startup is exercised.
local store=game.ReplicatedStorage
local test=game:GetService("StudioTestService")
local scripts=game.StarterPlayer.StarterPlayerScripts
-- Only in this unsaved test. Check the built-in thuds as a separate client
-- with local files unavailable. No Studio settings or published assets change.
local backup=store.CourtAudio:Clone()
backup.Name="CheckMissingBank"
backup.Source=backup.Source:gsub('local studio=[^\n]+','local studio=false',1):gsub(
    'for id in pairs%(levels%) do task%.spawn%(preload,id%) end',
    'for id,cue in pairs(solarBank) do if cue~=true and cue[1]=="action_jump_land" then task.spawn(preload,id) end end',1)
backup.Parent=store
Instance.new("RemoteEvent",store).Name="SolarResult"
local server=game.ServerScriptService.Duel
server.Source..=[=[

local solarTest=game:GetService("StudioTestService")
game.ReplicatedStorage.SolarResult.OnServerEvent:Once(function(_,msg)
    print("SOLAR SERVER",msg)
    solarTest:EndTest(msg)
end)
task.delay(74,function() solarTest:EndTest("TIMEOUT") end)
]=]
scripts.DuelClient.Source..=[=[

task.defer(function()
    local function runTest()
    local storage=game.ReplicatedStorage
    local C=require(storage.Combat)
    local audio=require(storage.CourtAudio)
    local takes={"sunDraw","sunLatch","sunFire1","sunFire2","sunFire3","sunRush","sunFlight","sunBank1","sunBank2","sunBank3","sunHit1","sunHit2","sunHit3","sunBreach","sunSalvo","sunSeal","sunSpring1","sunSpring2","sunSpring3","sunStep","sunHold","sunPyre","sunGraze","sunGuard","sunBrake","sunCinder","sunSeal2","sunSeal3","sunPierce"}
    local folder=Instance.new("Folder")
    folder.Parent=game:GetService("SoundService")
    local check={root=folder}
    local timeout=os.clock()+19
    for i,id in ipairs(takes) do
        while audio.source(id)=="加载中" and os.clock()<timeout do task.wait(.06) end
        assert(audio.source(id)=="本地","missing local sound "..id.." "..audio.source(id))
        audio.play(check,id,i*.4,0,1)
        local live=folder:FindFirstChild("Cue_"..id)
        assert(live and live.SoundId:find("PlantDuelV222/"..id..".wav",1,true) and live.IsPlaying,id)
    end
    -- Real instances for the differentiated takes and positional cleanup.
    do
        local root=Instance.new("Folder")
        root.Name="SolarSoundTest"
        root.Parent=workspace
        local scene={root=root,seat=1,field={x=7,y=5,z=-12,scale=C.studsPerUnit}}
        local addresses={}
        local function route(source,id,slot,event,t)
            local sound=audio.play(scene,source,t,.01,1,slot,nil,nil,event)
            assert(sound and sound.SoundId:find("PlantDuelV222/"..id..".wav",1,true),id)
            local p=sound.Parent
            local u,v=C.toWorld(scene.field,event.x,event.y)
            assert(p:IsA("Part") and p.Parent==root and p.Anchored and p.Transparency==1)
            assert(not p.CanQuery and not p.CanCollide and not p.CanTouch)
            assert(math.abs(p.Position.X-u)<.0001 and math.abs(p.Position.Z-v)<.0001)
            assert(sound.RollOffMinDistance>=50 and sound.IsPlaying)
            addresses[#addresses+1]=p
            return sound
        end
        local ring={x=66,y=73,kind="hit",solar=true}
        for layer,name in ipairs({"sunSeal","sunSeal2","sunSeal3"}) do
            ring.rings=layer
            local at=7+.192*layer
            route("sunSeal",name,"solarSeal",ring,at)
            assert(not audio.play(scene,"sunSeal",at+.007,0,1,"solarSeal",nil,nil,ring))
        end
        local shot={x=211,y=34,kind="hit",contact="pierce"}
        local body=route("sunHit3","sunHit3","solarImpact",shot,9)
        local sharp=route("sunBreach","sunPierce","heavy",shot,9)
        assert(math.abs(body.Volume-.0019)<.0001 and math.abs(sharp.Volume-.0149)<.0001)
        assert(not audio.play(scene,"sunBreach",9.02,.01,1,"heavy",nil,nil,shot))
        route("sunBreach","sunPierce","solarIncoming",shot,9)
        shot.contact="body"
        local regular=route("sunHit3","sunHit3","solarImpact",shot,9.39)
        assert(math.abs(regular.Volume-.01)<.0001)
        route("sunBreach","sunBreach","heavy",shot,9.39)
        route("sunCinder","sunCinder","solarLastWall",{kind="cinder",x=2,y=75},10)
        route("sunBank3","sunBank3","solarPing",{kind="bank",x=4,y=67},11)
        local untilTime=os.clock()+2.85
        repeat task.wait(.048) until #root:GetChildren()==0 or os.clock()>untilTime
        assert(#root:GetChildren()==0,"spatial sounds retained")
        root:Destroy()
        print("SOLAR V222 ten positional sounds including attack levels, both seats, three blooms, duplicate suppression, cleanup passed")
    end
    check.seat=1
    local pair={root=folder,seat=1}
    local graze=audio.play(pair,"sunGraze",20,0,1,"solarBrush")
    local guard=audio.play(pair,"sunGuard",20.004,0,1,"solarGuard")
    local solid=audio.play(pair,"sunHit3",20.011,0,1,"solarImpact")
    assert(graze and guard and solid and solid.IsPlaying and not audio.play(pair,"sunHit3",20.014,0,1,"solarImpact"))
    print("SOLAR direct hit preserved after brush and guard, duplicate suppressed")
    -- Keep the diagnostic silent while probing real, nonzero channel gain.
    local bus=Instance.new("SoundGroup")
    bus.Volume=0
    bus.Parent=game:GetService("SoundService")
    local compat=require(storage.CheckMissingBank)
    timeout=os.clock()+12
    local n=0
    for i,id in ipairs(takes) do
        if i>=23 or (i>=3 and i<=16 and i~=6 and i~=7) then
            while compat.source(id)=="加载中" and os.clock()<timeout do task.wait(.03) end
            assert(compat.source(id)=="兼容","missing fallback "..id)
            local cue=compat.play({root=folder},id,i*.4,0,1)
            assert(cue and cue.IsPlaying and cue.SoundId=="rbxasset://sounds/action_jump_land.mp3",id)
            n=n+1
        end
    end
    assert(n==19)
    print("SOLAR local clips 29, fallback impacts",n)
    for i,lead in ipairs({.045,.065,.085}) do
        local clip=audio.play({root=folder},"sunSpring"..i,0,0,1,"solarRelease"..i,lead-.010)
        assert(clip and clip.IsPlaying and math.abs(clip.TimePosition-(lead-.010))<.004,"untrimmed release "..i.." "..tostring(clip and clip.TimePosition))
        audio.endSpring(clip,.004,.010)
        assert(not clip.IsPlaying,"deferred release escaped cancellation")
    end
    print("SOLAR 3 short-rail seeks and immediate cancellations passed")
    local first=audio.flight(check,101,1,0,.88)
    local other=audio.flight(check,102,1,0,.97)
    first.SoundGroup,other.SoundGroup=bus,bus
    first.Volume,other.Volume=.13,.17
    assert(first and first.IsPlaying and first.Looped and other~=first,"flight startup")
    assert(audio.flight(check,101,2,.13,1.39)==first and first.PlaybackSpeed>1.38,"pitch lost")
    local endedAt=os.clock()
    audio.endFlights(check,2)
    assert(check.solarAir[101] and not check.solarAir[102],"unexpected active track")
    -- Debris is scheduled by frame. Check the fade and disposal separately.
    local frames,mute,removed=0,nil,nil
    repeat
        game:GetService("RunService").Heartbeat:Wait()
        frames=frames+1
        local dt=os.clock()-endedAt
        if other.Volume<.001 and not mute then mute=dt end
        if not other.Parent then removed=dt end
        assert(first.Parent and first.IsPlaying and math.abs(first.Volume-.13)<.001,"live shot lost at "..dt)
        if frames>=6 and dt>.09 then
            assert(mute or removed,"flight sustained gain "..other.Volume)
        end
    until (removed and os.clock()-endedAt>=.09) or os.clock()-endedAt>.65
    print("SOLAR release",mute,removed,frames,other.Volume,first.IsPlaying)
    assert(removed and not other.Parent,"flight retained after cleanup")
    audio.endFlights(check)
    check.seat=nil
    assert(not first.Parent and not next(check.solarAir) and not audio.flight(check,100,1,.1,1),"spectator cleanup")
    -- Recheck with a running render loop, separating first-load stalls
    -- from normal frame-scheduled TweenService and Debris callbacks.
    for pass=1,4 do
        for i=1,16 do game:GetService("RunService").Heartbeat:Wait() end
        check.seat=1
        local a=audio.flight(check,200,4,0,.97)
        local b=audio.flight(check,201,4,0,1.13)
        a.SoundGroup,b.SoundGroup=bus,bus
        audio.flight(check,200,5,.113,1.49)
        b.Volume=.19
        audio.endFlights(check,5)
        local start=os.clock()
        local silent,removed,frames=nil,nil,0
        repeat
            game:GetService("RunService").Heartbeat:Wait()
            frames=frames+1
            local dt=os.clock()-start
            if b.Volume<.001 and not silent then silent=dt end
            if not b.Parent then removed=dt end
            assert(a.Parent and a.IsPlaying and math.abs(a.Volume-.113)<.001)
        until removed or os.clock()-start>.7
        print("SOLAR warm",pass,silent,removed,frames,b.Volume)
        assert(removed and not b.Parent,"still attached")
        audio.endFlights(check)
        assert(not a.Parent and not next(check.solarAir))
    end
    -- Verify the actual audio instances, including a missed tier and a lost seat.
    do
        local stub={root=folder,seat=1}
        local original=audio.play
        local history={}
        audio.play=function(scene,id,...)
            local snd=original(scene,id,...)
            if snd then snd.SoundGroup=bus end
            table.insert(history,id)
            return snd
        end
        audio.charge(stub,9,.032,9.032,1,C.firePea.hold[3])
        assert(#history==0,"tap incorrectly started draw")
        audio.endCharge(stub)
        audio.charge(stub,10,.16,10.16,1,C.firePea.hold[3])
        local draw=stub.solarPressure.draw
        assert(draw and draw.IsPlaying and math.abs(draw.TimePosition-.16)<.06 and math.abs(draw.PlaybackSpeed-1)<.002)
        audio.charge(stub,10,1,11,2,C.firePea.hold[3])
        assert(draw==stub.solarPressure.draw)
        audio.charge(stub,10,2,12,3,C.firePea.hold[3])
        local loop=stub.solarPressure.hold
        assert(loop and loop.Looped and loop.IsPlaying and loop.Volume<.001 and not stub.solarPressure.draw)
        assert(math.abs(loop.TimeLength-3.22)<.025, "old hold installed")
        local started,prev,wrapped=os.clock(),loop.TimePosition,false
        repeat
            game:GetService("RunService").Heartbeat:Wait()
            local dt=os.clock()-started
            audio.charge(stub,10,2+dt,12+dt,3,C.firePea.hold[3])
            assert(loop.IsPlaying and loop==stub.solarPressure.hold,"hold restarted")
            local pos=loop.TimePosition
            if prev-pos>1 then wrapped=true end
            prev=pos
        until wrapped or os.clock()-started>5
        assert(wrapped,"full hold never looped")
        print("SOLAR hold loop observed on the same voice",loop.TimeLength)
        for step=1,145 do audio.charge(stub,10,7+step/30,17+step/30,3,C.firePea.hold[3]) end
        assert(loop.Volume>.15 and loop.Volume<=.266,"no pressure sustain")
        assert(table.concat(history,",")=="sunDraw,sunStep,sunLatch,sunHold" and loop==stub.solarPressure.hold)
        audio.play(stub,"sunFire3",16.9,0,1,"solarFire")
        assert(loop.Parent and loop.IsPlaying,"sustain cut without release")
        task.wait(.28)
        assert(not stub.solarPressure and not loop.Parent,"held voice leaked on release")
        audio.charge(stub,17,2.13,19.13,3,C.firePea.hold[3])
        assert(#history==7 and history[6]=="sunLatch" and history[7]=="sunHold")
        loop=stub.solarPressure.hold
        stub.seat=nil
        audio.endFlights(stub,nil)
        assert(not stub.solarPressure and not loop.Parent,"charge on observer")
        stub.seat=1
        audio.charge(stub,21,.22,21.22,1,C.firePea.hold[3])
        local aborted=stub.solarPressure.draw
        local began=os.clock()
        audio.endCharge(stub,.012)
        assert(stub.solarPressure==nil, "charge ownership outlived cancellation")
        local frames,quiet,removed=0,nil,nil
        repeat
            game:GetService("RunService").Heartbeat:Wait()
            frames+=1
            local elapsed=os.clock()-began
            if not quiet and (not aborted.IsPlaying or aborted.Volume<.001 or not aborted.Parent) then quiet=elapsed end
            if not aborted.Parent then removed=elapsed end
        until removed or os.clock()-began>.65
        print("SOLAR charge cancel seconds to quiet, removed, frames",quiet,removed,frames)
        assert(quiet and removed and quiet<.126 and removed<.126, "charge cleanup took too long")
        audio.play=original
        print("SOLAR continuous draw, two thresholds, 145 hold samples, release, skip and interrupt passed")
    end
    bus:Destroy()
    print("SOLAR flight independent starts, continuous pitch, fade, stop, spectator passed")
    folder:Destroy()
    assert(audio.source("budFirePea")=="本地" and audio.source("popFirePea")=="本地","solar aliases")
    print("SOLAR audio loaded and started",#takes)
    return "29 local cues, 19 fallback impacts, flight, hold and shorter rebounds"
    end
    local ok,msg=xpcall(runTest,debug.traceback)
    game.ReplicatedStorage.SolarResult:FireServer((ok and "PASS " or "ERROR ")..tostring(msg))
end)
]=]
local finished=false
local conn=game:GetService("LogService").MessageOut:Connect(function(msg)
    if msg:match("^SOLAR SERVER ") then finished=true end
end)
local answer=test:ExecutePlayModeAsync({})
print("SOLAR TEST",answer)
if not answer then
    local limit=os.clock()+58
    repeat task.wait(.4) until finished or os.clock()>limit
end
conn:Disconnect()
