-- Exercise all active matchups, both seat positions, switching courts and finish timelines.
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
task.delay(100,function() test:EndTest("TIMEOUT") end)
]=]
for _,m in ipairs({store.CourtView,store.PlantEffects}) do
    m.Source=m.Source:gsub("os%.clock%(%)","(script:GetAttribute('TestNow') or os.clock())")
end
store.CourtView.Source=store.CourtView.Source:gsub("return View%s*$",[=[
function View.capture(t,observer)
    local scene=observer and spectators[99] or active
    draw(scene,t)
    return scene
end
return View
]=])
-- Simulate devices without editable mesh/image support for the effects.
store.GardenFX.Source=store.GardenFX.Source:gsub("task.defer%(buildFX,id%)","-- no dynamic templates")
store.FlameSpine.Source=store.FlameSpine.Source:gsub("task.defer%(build,rig%)","-- no editable mesh")
store.CitronFlight.Source=store.CitronFlight.Source:gsub('if not pcall%(paint,k,.-then break end','break')
game.StarterPlayer.StarterPlayerScripts.DuelClient.Source=[=[
local storage=game.ReplicatedStorage
local function run()
    local C=require(storage.Combat)
    local models=require(storage.PlantModels)
    local View=require(storage.CourtView)
    local service=game:GetService("RunService")
    service:UnbindFromRenderStep("GardenCourt")
    local cast=require(storage.GardenCast)
    local fx=require(storage.GardenFX)
    local hud=require(storage.DuelHud)
    local display=require(storage.DisplaySettings)
    local timing=require(storage.ShowTiming)
    local audio=require(storage.CourtAudio)
    audio.play=function() end
    local clock=101
    local function stamp()
        storage.CourtView:SetAttribute("TestNow",clock)
        storage.PlantEffects:SetAttribute("TestNow",clock)
    end
    local function render(s,observer)
        stamp()
        if observer then View.observe(s) else View.display(s) end
        return View.capture(clock,observer)
    end
    local function new(plants,gen)
        local s=C.new(plants,{0,math.pi})
        s.field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit}
        s.phase,s.generation,s.seat="fight",gen,1
        s.looks={{tier=5,skin=1,effects=true},{tier=1,skin=1,effects=true}}
        return s
    end

    local under=0
    for mode=1,3 do
        display.reduce=mode==3
        display.effects=mode==2 and 1 or 2
        display.flash=mode==1 and 3 or 1
        display.apply()
        local s=new({"Torch","Pea"},mode)
        local a,b=table.unpack(s.balls)
        a.x,a.y,b.x,b.y=52,84,146,92
        a.vx,a.vy,b.vx,b.vy=32,26,-28,-32
        a.nextShot,b.nextShot,b.manual=.41,math.huge,true
        b.hp=630
        assert(C.special(s,1,a.aim))
        local seen,peak={},0
        for tick=1,1070 do
            if tick==810 then a.manual,a.nextShot=true,math.huge end
            if tick==872 then b.vx,b.vy=0,0 end
            a.aim=math.atan2(b.y-a.y,b.x-a.x)
            C.step(s,1/60)
            clock+=1/60
            if tick%4==0 then
                local scene=render(s)
                local pool=scene.seeds
                peak=math.max(peak,pool.n+pool.used)
                assert(pool.used==0,"mesh fallback failed")
                if pool.spines then
                    local rig=pool.spines[1]
                    assert(rig.strip and not rig.shell and rig.strip[4].line.Enabled,"missing curved fallback")
                    seen.AzureFireStream=true
                end
                if mode>1 then assert(pool.haloCount==0,"flash disabled") end
                for j=1,pool.n do
                    local p=pool[j]
                    local c=p.Color
                    if p.Name=="AzureSunDrake" or p.Name=="AzureDrakeScale" or p.Name=="AzureFlameHeart" or p.Name=="AzureSolarWingL" or p.Name=="AzureDrakeJaw" then
                        assert(p.Shape==Enum.PartType.Wedge,"round primitive in flame "..p.Name)
                    end
                    assert(p.Name~="SwallowWave" and p.Name~="Blaze" and p.Name~="DragonFlash")
                    assert(c.B+.03>=c.R,"leaked orange "..p.Name)
                    assert(p.Position.Magnitude<300 and p.Size.Magnitude<75,"bad draw "..p.Name)
                    if p.Transparency<.96 then seen[p.Name]=true end
                end
                if tick%140==0 then task.wait() end
            end
        end
        local missing={}
        for _,label in ipairs({"AzureBreathStream","AzureFlameCurl","AzureSunDrake","AzureSolarWingR","AzureScorchBed","DragonCrater","DragonPulse","AzureFlameHeart","AzureFireStream"}) do
            if not seen[label] then table.insert(missing,label) end
        end
        print("BASIC156",mode,peak,#missing,table.concat(missing,","))
        assert(#missing==0,"missing fallback "..table.concat(missing,","))
        View.display({phase="garden"})
    end
    return "PASS no effect templates, blue-only colors, three modes, charge, wall and dive"

end
local ok,msg=xpcall(run,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(65) end
print("DONE")
