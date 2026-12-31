-- Studio only. Exercise actual sound objects in a local, disposable match.
local test=game:GetService("StudioTestService")
local store=game.ReplicatedStorage
local probe=Instance.new("RemoteEvent")
probe.Name="SquadResult"
probe.Parent=store
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.SquadResult.OnServerEvent:Once(function(_,msg)
    print("SQUAD SERVER",msg)
    test:EndTest(msg)
end)
task.delay(55,function() test:EndTest("TIMEOUT") end)
]=]
game.StarterPlayer.StarterPlayerScripts.DuelClient.Source=[=[
local storage=game.ReplicatedStorage
local function run()
    local audio=require(storage.CourtAudio)
    local effects=require(storage.PlantEffects)
    local five=require(storage.PeaFive)
    local rules=require(storage.Combat)
    local deadline=os.clock()+12
    while (audio.source("peaFive")=="加载中" or audio.source("fire")=="加载中" or audio.source("hit")=="加载中") and os.clock()<deadline do
        task.wait(.05)
    end
    assert(audio.source("peaFive")=="本地","unexpected source: "..audio.source("peaFive"))
    local uri="rbxasset://sounds/PlantDuelV132/peaFive.wav"
    local template=game.SoundService:FindFirstChild("Template_peaFive")
    assert(template and template.IsLoaded and template.SoundId==uri and math.abs(template.TimeLength-.16)<.002,"wrong cue")
    local function scene(seat)
        local root=Instance.new("Folder",workspace)
        root.Name="ShotTest"
        return {root=root,seat=seat,actors={{kind="Pea",root=root,fifth=five},{kind="Pea",root=root,fifth=five}}}
    end
    local id=0
    local function fire(s,seat,now,burst,squad,expected,volume)
        id+=1
        local f={id=id,kind="fire",seat=seat,t=now,nx=1,ny=0,x=25,y=80,shotId=id,burst=burst,squad=squad}
        local existing={}
        for _,v in ipairs(s.root:GetChildren()) do existing[v]=true end
        for i=1,2 do effects.receive(s,{f},now,s.seat~=nil,now) end
        local n,cue=0,nil
        for _,v in ipairs(s.root:GetChildren()) do
            if v:IsA("Sound") and not existing[v] then
                n+=1
                cue=v
                assert(v.Name==expected,"unexpected extra sound "..v.Name)
            end
        end
        assert(n==(expected and 1 or 0),"wrong count "..n.." at "..id)
        if volume then
            volume*=.90
            assert(cue and cue.SoundId==uri and not cue.Looped and cue.PlaybackSpeed==1,"not single take")
            assert(math.abs(cue.Volume-volume)<.002,"wrong level "..cue.Volume.." expecting "..volume)
        end
        return cue
    end
    local s=scene(1)
    local a=fire(s,1,1,nil,nil,"Cue_peaFive",1)
    local peak,position=0,0
    local clock=os.clock()
    repeat
        task.wait()
        peak=math.max(peak,a.PlaybackLoudness)
        position=math.max(position,a.TimePosition)
    until os.clock()-clock>.235
    print("LIVE133",a.SoundId,a.TimeLength,position,peak,a.Volume)
    assert(position>0 and peak>0,"silent sample")
    assert(audio.source("hit")=="本地","impact missing")
    audio.peaImpact(s,"Pea",1.4,0,false)
    local hit=assert(s.root:FindFirstChild("Cue_hit"))
    assert(hit.SoundId=="rbxasset://sounds/PlantDuelV41/hit.wav","impact file")
    assert(math.abs(hit.TimeLength-.108)<.001 and math.abs(hit.Volume-1.38*.96)<.001 and math.abs(hit.PlaybackSpeed-1.04)<.001,"impact levels")
    peak,position,clock=0,0,os.clock()
    repeat
        task.wait()
        peak=math.max(peak,hit.PlaybackLoudness)
        position=math.max(position,hit.TimePosition)
    until os.clock()-clock>.2
    print("HIT133",hit.SoundId,hit.TimeLength,hit.Volume,hit.PlaybackSpeed,position,peak)
    assert(position>0 and peak>0,"silent hit")
    for i=1,5 do
        fire(s,1,2+(i-1)*rules.peaBurst.gap,i,nil,"Cue_peaFive",.76*(i==1 and 1 or .89))
        task.wait(rules.peaBurst.gap)
    end
    print("BURST133",5)
    local t=3.5
    for n=1,9 do
        fire(s,1,t,nil,n,"Cue_peaFive",n==9 and 1.18 or n<=4 and .52 or .68)
        local gap=n==4 and rules.peaSquad.waveGap or n==8 and rules.peaSquad.finishGap or rules.peaSquad.gap
        t+=gap
        task.wait(gap)
    end
    assert(s.punch,"finale lost camera impulse")
    print("SQUAD133",9)
    fire(s,2,6)
    s.actors[1].fifth=nil
    fire(s,1,7,nil,nil,"Cue_fire")
    s.actors[1].kind="Double"
    fire(s,1,8,nil,nil,"Cue_fire")
    local other=scene(2)
    fire(other,2,9,nil,nil,"Cue_peaFive",1)
    local observer=scene(nil)
    fire(observer,2,10)
    task.wait(.75)
    for _,q in ipairs({s,other,observer}) do
        assert(not q.root:FindFirstChild("Cue_peaFive"),"unreleased sound")
        q.root:Destroy()
    end
    return "PASS V133 local WAV, nonzero playback, one cue per event, 1/5/9, both seats, repeated packets, spectator, base and Double, cleanup"
end
local ok,msg=pcall(run)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(36) end
print("DONE")
