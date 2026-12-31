-- Studio --task RunScript with localPlaceFile. Inject only into the temporary test session.
local svc=game:GetService("StudioTestService")
local report=Instance.new("RemoteEvent")
report.Name="AudioCheck"
report.Parent=game.ReplicatedStorage
local server=Instance.new("Script")
server.Source=[[
local t=game:GetService("StudioTestService")
game.ReplicatedStorage.AudioCheck.OnServerEvent:Once(function(_,msg) print("TESTSERVER",msg) t:EndTest({message=msg}) end)
task.delay(24,function() t:EndTest("TIMEOUT") end)
]]
server.Parent=game.ServerScriptService
local client=Instance.new("LocalScript")
client.Source=[[
local out={}
local function log(...) table.insert(out,table.concat({...}," ")) end
local ok,err=pcall(function()
local storage=game:GetService("ReplicatedStorage")
local effects=require(storage:WaitForChild("PlantEffects"))
local audio=require(storage:WaitForChild("CourtAudio"))
local root=Instance.new("Folder")
root.Name="CueCheck"
root.Parent=workspace
local scene={seat=1,field={x=0,y=140,z=0,scale=.1},root=root,actors={{kind="Pea"},{kind="Double"}}}
task.wait(4)
local passed=0
local ids={"fire","hit","leaf","nut","clash","brushPea","wallPea","brushDouble","wallDouble","brushNut","wallNut","freeze","burn","blueBurn"}
for i,id in ipairs(ids) do
    scene.actors[1].kind=i>=4 and "Nut" or "Pea"
    scene.actors[2].kind=i>=5 and "Nut" or "Double"
    local event={kind=({"fire","hit","contact","contact","contact"})[i] or "bounce",id=i,seat=1,t=i,x=100,y=100,nx=1,ny=0,force=.91}
    if i>11 then
        scene.actors[1].kind,scene.actors[2].kind="Double","Pea"
        event.kind,event.seat,event.amount="hit",2,8
        event.element=({freeze="ice",burn="flame",blueBurn="blue"})[id]
    elseif i>5 then
        local plant=({"Pea","Double","Nut"})[math.floor((i-6)/2)+1]
        scene.actors[1].kind=plant
        event.force=i%2==0 and .19 or plant=="Nut" and .96 or .72
    end
    if i==2 then event.seat=2 event.amount=8 end
    effects.receive(scene,{event},os.clock(),true,i)
    local s=root:FindFirstChild("Cue_"..id)
    assert(s,"missing "..id.." "..audio.source(id))
    local pos,peak=0,0
    for j=1,18 do
        task.wait()
        pos=math.max(pos,s.TimePosition)
        peak=math.max(peak,s.PlaybackLoudness)
    end
    print("DUELCHECK",id,s.SoundId,s.TimeLength,pos,peak,s.Volume,s.PlaybackSpeed)
    if s.SoundId=="rbxasset://sounds/PlantDuelV41/"..id..".wav" and pos>0 and peak>0 then passed+=1 end
    task.wait(.15)
end
assert(passed==#ids,"expected 14 live samples, got "..passed)
do
    local s=assert(audio.play(scene,"crack",os.clock(),.88,.99,"crack"))
    assert(s.SoundId=="rbxasset://sounds/PlantDuelV45/crack.wav" and math.abs(s.TimeLength-.32)<.01)
    local peak=0
    for j=1,16 do task.wait() peak=math.max(peak,s.PlaybackLoudness) end
    assert(peak>0,"silent shell fracture")
    print("CRACKCHECK PASS",s.TimeLength,peak)
end
do
    local f=Instance.new("Folder",root)
    local duel={seat=1,root=f,field=scene.field,actors={{kind="Pea"},{kind="Pea"}}}
    local both={{id=1,t=1,kind="bounce",seat=1,nx=-1,ny=0,force=.72},
        {id=2,t=1,kind="bounce",seat=2,nx=1,ny=0,force=.72}}
    local now=os.clock()
    effects.receive(duel,both,now,true,1)
    effects.receive(duel,both,now,true,1)
    effects.receive(duel,{{id=3,t=1.02,kind="bounce",seat=1,nx=0,ny=-1,force=.21}},now+.02,true,1.02)
    local n=0
    for _,s in ipairs(f:GetChildren()) do
        if s:IsA("Sound") then
            assert(s.Name=="Cue_wallPea" and s.Playing)
            n+=1
        end
    end
    assert(n==2,"two walls, one corner and repeated packet")
    task.wait(.25)
    f:Destroy()
    print("WALLCHECK PASS paired hits and corner deduplication")
end
for seat=1,2 do
    local other=3-seat
    local folder=Instance.new("Folder")
    folder.Parent=root
    local duel={seat=seat,field=scene.field,root=folder,actors={{kind="Double"},{kind="Double"}}}
    local function shots(first,owner)
        return {{id=first,kind="fire",seat=owner,t=1},
            {id=first+1,kind="hit",seat=3-owner,t=1,x=100,y=100,amount=8,element="ice"}}
    end
    local now=os.clock()
    effects.receive(duel,shots(1,other),now,true,1)
    assert(not folder:FindFirstChildOfClass("Sound"),"enemy cue on seat "..seat)
    assert(duel.actors[other].fire==now and duel.actors[seat].hit==now and #duel.bursts==1)
    effects.receive(duel,shots(3,seat),now,true,1)
    assert(folder:FindFirstChild("Cue_fire") and folder:FindFirstChild("Cue_freeze"))
    print("SEATCHECK",seat,"enemy silent, visuals intact, own cues created")
    folder:Destroy()
end
local rolling={seat=1,root=root,actors={{kind="Nut"},{kind="Pea"}}}
local rollingEvents={{id=1,t=1,kind="bowl",seat=1}}
effects.receive(rolling,rollingEvents,os.clock(),true,1)
local start=assert(root:FindFirstChild("Cue_roll"))
assert(start.SoundId=="rbxasset://sounds/PlantDuelV41/roll.wav" and math.abs(start.TimeLength-.9)<.01)
start.Name="CheckedStart"
effects.receive(rolling,rollingEvents,os.clock(),true,1)
assert(not root:FindFirstChild("Cue_roll"))
print("BOWLAUDIO PASS",start.TimeLength)
do
    local folder=Instance.new("Folder",root)
    local duel={seat=1,field=scene.field,root=folder,actors={{kind="Nut"},{kind="Pea"}}}
    local events={{id=1,t=1,kind="contact",seat=0,x=120,y=90,nx=1,ny=0,force=1},
        {id=2,t=1,kind="shell",seat=2,x=120,y=90,amount=25,element="thunder"}}
    effects.receive(duel,events,os.clock(),true,1)
    local zap=assert(folder:FindFirstChild("Cue_thunder"))
    local peak,pos=0,0
    for _=1,25 do
        task.wait()
        peak=math.max(peak,zap.PlaybackLoudness)
        pos=math.max(pos,zap.TimePosition)
    end
    assert(zap.SoundId=="rbxasset://sounds/PlantDuelV41/thunder.wav" and math.abs(zap.TimeLength-.98)<.01)
    assert(pos>0 and peak>0 and zap.PlaybackSpeed==1)
    print("ORBAUDIO PASS",zap.SoundId,zap.TimeLength,pos,peak)
end
local function strike(front)
    local folder=Instance.new("Folder",root)
    local duel={seat=1,field=scene.field,root=folder,actors={{kind="Nut"},{kind="Pea"}}}
    local events={{id=1,t=1,kind="contact",seat=0,x=120,y=90,nx=1,ny=0,force=1,front=front},
        {id=2,t=1,kind="shell",seat=2,x=120,y=90,amount=30}}
    effects.receive(duel,events,os.clock(),true,1)
    local cue=assert(folder:FindFirstChild("Cue_nut"))
    return cue.Volume,cue.PlaybackSpeed
end
local hard,deep=strike(true)
task.wait(.32)
local glance,high=strike(false)
assert(hard>glance and deep<high,"wrong shell emphasis")
print("CONTACTAUDIO PASS",hard,deep,glance,high)
task.wait(.32)
local pair=Instance.new("Folder",root)
local double={seat=1,root=pair,actors={{kind="Double"},{kind="Pea"}}}
effects.receive(double,{{id=1,t=1,kind="fire",seat=1}},os.clock(),true,1)
local first=assert(pair:FindFirstChild("Cue_fire"))
first.Name="First"
task.wait(.16)
effects.receive(double,{{id=2,t=1.16,kind="fire",seat=1}},os.clock(),true,1.16)
local second=assert(pair:FindFirstChild("Cue_fire"))
assert(second.PlaybackSpeed>first.PlaybackSpeed and second.Volume<=first.Volume,"burst mix")
print("BURSTAUDIO PASS",first.PlaybackSpeed,second.PlaybackSpeed)
for _,id in ipairs({"freeze","burn","blueBurn"}) do
    local t=os.clock()
    local scene={root=root}
    local a=assert(audio.play(scene,id,t,.96,1,"hit"))
    task.wait(8/60)
    local b=assert(audio.play(scene,"peaTick",t+8/60,.96,1,"hit"))
    assert(a.IsPlaying and a.PlaybackSpeed==1 and a.TimeLength>1.4,"recording "..id)
    assert(b.SoundId=="rbxasset://sounds/PlantDuelV41/peaTick.wav" and math.abs(b.TimeLength-.04)<.002,"follow-up tap")
    print("ELEMENTMIX PASS",id,a.TimeLength,b.TimeLength)
    task.wait(.61)
end
task.wait(.25)
do
    local folder=Instance.new("Folder",root)
    local scene={seat=1,field=scene.field,root=folder,actors={{kind="Pea"},{kind="Double"}}}
    local strike={id=1,t=1,kind="hit",seat=2,x=100,y=80,nx=1,ny=0,amount=8,burst=1,turns={{}}}
    local now=os.clock()
    effects.receive(scene,{strike},now,true,1)
    effects.receive(scene,{strike},now,true,1)
    assert(folder:FindFirstChild("Cue_hit") and not folder:FindFirstChild("Cue_wallPea"))
    task.wait(.04)
    effects.draw(scene,now+.04)
    local low=assert(folder:FindFirstChild("Cue_wallPea"))
    assert(low.PlaybackSpeed<1 and low.Volume>0 and low.Playing)
    task.wait(.08)
    effects.draw(scene,now+.12)
    local body,tail=0,0
    for _,p in ipairs(folder:GetChildren()) do
        if p.Name=="Cue_wallPea" then body+=1 end
        if p.Name=="Cue_peaTick" and p.PlaybackSpeed>1.3 then tail+=1 end
    end
    assert(body==1 and tail==1 and scene.cueTime.splashTail>scene.cueTime.splashBody)
    print("JUICE AUDIO PASS one impact, one low accent, one delayed droplet")
end
root:Destroy()
log("PASS",passed,"/14","seats 2/2")
end)
if not ok then log("CLIENT ERROR",tostring(err)) end
local text=table.concat(out," | ")
print("CourtAudioCheck",text)
game.ReplicatedStorage:WaitForChild("AudioCheck"):FireServer(text)
]]
client.Parent=game.StarterPlayer.StarterPlayerScripts
print("CourtAudioCheck START")
print("CourtAudioCheck RESULT",svc:ExecutePlayModeAsync({audio=true}))
task.wait(34)
print("DONE")
