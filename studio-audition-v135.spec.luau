-- Run the Studio button itself, including the real inter-clip delays.
local service=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent",game.ReplicatedStorage)
probe.Name="ListenProbe"
local server=game.ServerScriptService.Duel
server.Source=server.Source..[=[

Storage.ListenProbe.OnServerEvent:Once(function(player,msg)
    print("LISTEN135 SERVER",msg)
    game:GetService("StudioTestService"):EndTest(msg)
end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
assert(client.Source:find("audition.Activated:Connect",1,true),"Use the main or backpack place")
client.Source="local playBank\n"..client.Source:gsub("audition%.Activated:Connect%(function%(%)","playBank=function()")
    :gsub("busy=false%s+end%)%s+end%s+local cancel","busy=false end end\nlocal cancel")
client.Source=client.Source..[=[

local function listen()
    while state.phase~="house" or not audition.Visible do Run.Heartbeat:Wait() end
    local audio=require(Storage.CourtAudio)
    local captures={}
    local original=audio.play
    local seen={}
    audio.play=function(scene,id,...)
        local v=original(scene,id,...)
        if v and v.Parent==gui then
            assert(audio.source(id)=="本地" and v.Volume>0 and v.IsLoaded,id)
            seen[id]=(seen[id] or 0)+1
            local key={id=id,length=v.TimeLength,time=0,peak=0}
            table.insert(captures,key)
            task.spawn(function()
                while v.Parent and v.Playing do
                    key.time=math.max(key.time,v.TimePosition)
                    key.peak=math.max(key.peak,v.PlaybackLoudness)
                    Run.Heartbeat:Wait()
                end
            end)
        end
        return v
    end
    task.defer(function() playBank() end)
    playBank()
    task.wait(.15)
    assert(audition.Text=="试听战斗音效")
    local count,advanced,peak=0,0,0
    for id in pairs(seen) do count+=1 end
    for _,k in ipairs(captures) do
        if k.time>0 then advanced+=1 end
        if k.peak>0 then peak+=1 end
        print("LISTEN135 SOUND",k.id,k.length,k.time,k.peak)
    end
    for _,id in ipairs({"droneBlast","droneIce","candyFire","candyBig","candyHit","peaFive","fire","freeze"}) do
        assert(seen[id]==1,id.." expected one, got "..tostring(seen[id]))
    end
    assert(count>=22 and advanced>=22)
    return "PASS "..count.." cues, "..advanced.." advanced, "..peak.." measured output"
end
local ok,result=xpcall(listen,debug.traceback)
Storage.ListenProbe:FireServer(ok and result or "CLIENT ERROR "..result)
]=]
local result=service:ExecutePlayModeAsync({})
print("LISTEN135 RESULT",result)
if result==nil then task.wait(49) end
print("DONE")
