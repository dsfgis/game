-- Exercise the real client modules in an unsaved local Studio session.
local store=game.ReplicatedStorage
local test=game:GetService("StudioTestService")
local scripts=game.StarterPlayer.StarterPlayerScripts
for _,o in ipairs(game:GetDescendants()) do
    if o:IsA("LuaSourceContainer") and (o:IsDescendantOf(store) or o:IsDescendantOf(scripts) or o:IsDescendantOf(game.ServerScriptService)) then
        local ok,err=loadstring(o.Source)
        assert(ok,o.Name.." "..tostring(err))
    end
end
print("SOLAR compiled")
-- Only in this unsaved test. Check the built-in thuds as a separate client
-- with local files unavailable. No Studio settings or published assets change.
local backup=store.CourtAudio:Clone()
backup.Name="CheckMissingBank"
backup.Source=backup.Source:gsub('local studio=[^\n]+','local studio=false',1):gsub(
    'for id in pairs%(levels%) do task%.spawn%(preload,id%) end',
    'for id,cue in pairs(solarBank) do if cue~=true and cue[1]=="action_jump_land" then task.spawn(preload,id) end end',1)
backup.Parent=store
Instance.new("RemoteEvent",store).Name="SolarResult"
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.SolarResult.OnServerEvent:Once(function(_,msg)
    print("SOLAR SERVER",msg)
    test:EndTest(msg)
end)
task.delay(164,function() test:EndTest("TIMEOUT") end)
]=]
for _,m in ipairs({store.CourtView,store.PlantEffects}) do
    m.Source=m.Source:gsub("os%.clock%(%)","(script:GetAttribute('TestNow') or os.clock())")
end
store.CourtView.Source=store.CourtView.Source:gsub("return View%s*$",[=[
function View.capture(t,watch)
    local scene=watch and assert(spectators[99],"missing spectator") or active
    draw(scene,t)
    scene.testShake=shakeOffset(scene,t)
    return scene
end
return View
]=])
store.PlantShow.Source=store.PlantShow.Source:gsub("workspace:GetServerTimeNow%(%)","(script:GetAttribute('ShowClock') or workspace:GetServerTimeNow())")
scripts.DuelClient.Source=[=[
local function run()
    local storage=game.ReplicatedStorage
    local C=require(storage.Combat)
    local book=require(storage.PlantBook)
    local view=require(storage.CourtView)
    require(storage.PlantModels).prepareCourt()
    local display=require(storage.DisplaySettings)
    for mode=1,3 do
        local watch=mode==3
        view.display({phase="garden"})
        display.sparse=mode==2
        display.reduce=mode==2
        local s=C.startDuel({"FirePea","Frost"},{0,math.pi})
        s.field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit}
        s.phase,s.generation,s.seat=watch and "observe" or "fight",mode,not watch and mode or nil
        s.looks={{tier=1,skin=1,effects=true},{tier=5,skin=2,form=1,effects=true,skinEffects=true}}
        local a,b=table.unpack(s.balls)
        a.x,a.y,b.x,b.y=48,80,170,80
        a.vx,a.vy,b.vx,b.vy=0,0,0,0
        a.nextShot,b.nextShot=0,math.huge
        assert(C.fireControl(s,1,"manual"))
        assert(C.special(s,1,0))
        for n=1,120 do C.step(s,1/60) end
        assert(b.sunRings==3,"no mark")
        b.frostReady=true
        assert(C.startFrost(s,2))
        b.mirror.x,b.mirror.y=92,42
        local previous
        local function check(label)
            local clock=60+mode*100+s.time
            storage.CourtView:SetAttribute("TestNow",clock)
            storage.PlantEffects:SetAttribute("TestNow",clock)
            if watch then view.observe(s) else view.display(s) end
            local scene=view.capture(clock,watch)
            local pool=scene.seeds
            local actor=scene.actors[2]
            local center=actor.now
            local marks,rims=0,0
            for j=1,pool.n do
                local p=pool[j]
                if p.Transparency<1 and (p.Name=="SolarBoundary3" or p.Name=="SolarReveal") then
                    local delta=p.Position-center
                    local r=math.sqrt(delta.X^2+delta.Z^2)/s.field.scale
                    if p.Name=="SolarBoundary3" then
                        assert(math.abs(r-26)<.025,"rim offset "..r)
                        rims+=1
                    else
                        assert(r<13,"indicator detached")
                        marks+=1
                    end
                end
            end
            assert(rims>0 and marks==(mode==1 and 6 or 0),"wrong mark "..mode.." "..marks.." "..rims)
            if label=="swap" then assert((previous-center).Magnitude>7,"stale position") end
            print("SOLAR frost",mode,label,marks,rims,center)
            previous=center
        end
        check("body")
        for n=1,3 do C.step(s,1/60) end
        assert(C.swap(s,2))
        check("swap")
        for n=1,390 do C.step(s,1/60) end
        assert(b.sunRings==3 and not b.mirror.sunRings and C.visibleTarget(a,b)==b)
        check("late")
    end
    return "PASS Frost swaps and persistent ring centered on body; caster, defender and observer"
end
local ok,result=xpcall(run,debug.traceback)
game.ReplicatedStorage.SolarResult:FireServer(ok and result or "ERROR "..tostring(result))
]=]
local finished=false
local conn=game:GetService("LogService").MessageOut:Connect(function(msg)
    if msg:match("^SOLAR SERVER ") then finished=true end
end)
local answer=test:ExecutePlayModeAsync({})
print("SOLAR TEST",answer)
if not answer then
    local limit=os.clock()+186
    repeat task.wait(.4) until finished or os.clock()>limit
end
conn:Disconnect()
