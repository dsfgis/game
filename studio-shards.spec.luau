-- Real RemoteEvent transport, input, hit, persistent wall geometry and scene teardown.
-- Arrange fixed positions and isolate scripted inputs from desktop clicks.
local svc=game:GetService("StudioTestService")
local probe=Instance.new("RemoteEvent")
probe.Name="ShowProbe"
probe.Parent=game.ReplicatedStorage
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[=[
local test=game:GetService("StudioTestService")
local probe=Storage.ShowProbe
probe.OnServerEvent:Connect(function(p,key,data)
    if key=="seat" and not membership[p] and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
        outdoors[p]=true
        local c=courts[1]
        p.Character:PivotTo(CFrame.new(c.pad.Position+Vector3.new(0,4,0)))
        join(c,p,true)
    elseif key=="arrange" then
        local c=membership[p]
        c.level,c.nextAim=nil,math.huge
        local a,b=table.unpack(c.battle.balls)
        a.x,a.y,b.x,b.y=60,80,Combat.width-Combat.radius,Combat.height-Combat.radius
        a.vx,a.vy,b.vx,b.vy=0,0,0,0
        b.nextShot=100
    elseif key=="collect" then
        local s=membership[p].battle
        local b=s.balls[2]
        for _,v in ipairs(s.rinds) do
            for _,q in ipairs(v.chips) do
                local x=math.clamp(q.tx,Combat.radius,Combat.width-Combat.radius)
                local y=math.clamp(q.ty,Combat.radius,Combat.height-Combat.radius)
                local clear=true
                for _,p in ipairs(v.chips) do
                    if p~=q and (x-p.tx)^2+(y-p.ty)^2<=(Combat.radius+Combat.rind.radius)^2 then clear=false end
                end
                if clear then b.x,b.y=x,y return end
            end
        end
        error("no clear pin")
    elseif key=="finish" then
        print("SHOW SERVER",data)
        test:EndTest(data)
    end
end)
task.delay(70,function() test:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[=[
local probe=Storage:WaitForChild("ShowProbe")
local submit=emit
emit=function(action,value)
    if action=="trigger" or action=="aim" or action=="fireMode" or action=="launch" then return end
    submit(action,value)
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
    emit("team",{quick=true,player="Husk",bot="Pea",level=3})
    phase("intro")
    emit("skip")
    phase("launch")
    assert(status.Text==Rules.plants.Husk.name.."  对阵  "..Rules.plants.Pea.name,"unexpected match title")
    submit("launch",{heading=0,manual=true})
    phase("fight")
    local stage=workspace:WaitForChild("DuelCourt_"..state.field.id,2)
    probe:FireServer("arrange")
    waitFor(function()return state.time>2.82 and state.balls[1].x==60 end,"initial wait")
    local a=state.balls[1]
    print("SHARD FIRST",state.time,a.manual,a.nextShot,a.series)
    assert(a.manual and a.series==0 and math.abs(a.nextShot-2.8)<.001,"first cooldown")
    submit("trigger",{angle=0,down=true})
    submit("trigger",{angle=0,down=false})
    waitFor(function()return state.rindWire and #state.rindWire==8 end,"receive burst")
    a=state.balls[1]
    assert(math.abs(a.nextShot-a.firedAt-2.45)<.002 and a.series==1,"fire clock")
    local parts=stage:WaitForChild("GardenSkills")
    local function count()
        local n=0
        for _,p in ipairs(parts:GetChildren()) do
            if p.Name=="RindChip" then
                assert(p.Anchored and not p.CanTouch and not p.CanQuery and not p.CanCollide)
                n+=1
            end
        end
        return n
    end
    local seen=parts:FindFirstChild("RindChip")
    assert(count()==5 and seen,"flying chips")
    assert(seen:IsA("MeshPart") and seen:GetAttribute("BakedSurface"),"missing sharp mesh")
    local span=2*Rules.rind.radius*state.field.scale
    assert(math.abs(seen.Size.X-span)<.001 and seen.Size.Y>.41*span and seen.Size.Z>.6*span,"chip dimensions")
    print("SHARD SIZE",seen.Size,span)
    local origin=seen.Position
    waitFor(function()return (seen.Position-origin).Magnitude>.35 end,"moving")
    local wire=state.rindWire
    local paths=Rules.rind.decode(wire)
    local last=0
    for _,p in pairs(paths) do
        assert(p.owner==1 and p.x==224 and p.y==80 and p.nx<0,"wall fan")
        assert(#p.legs==3,"two banks missing")
        for j,leg in ipairs(p.legs) do
            local length=Vector2.new(leg.tx-leg.x,leg.ty-leg.y).Magnitude
            assert(math.abs(length/(leg.stop-leg.start)-640)<.001,"speed")
            local _,_,fixed=Rules.rind.position(p,leg.stop)
            assert(fixed==(j==3),"wrong pin time")
        end
        last=math.max(last,p.land)
    end
    waitFor(function()return state.time>last+1 end,"pin")
    assert(wire==state.rindWire and count()==5 and state.balls[2].hp==840,"early damage or expiration")
    assert(state.balls[1].hp==910 and state.balls[1].series==1,"self damage or retrigger")
    for _,chip in ipairs(parts:GetChildren()) do
        if chip.Name=="RindChip" then
            local x,y=Rules.fromWorld(state.field,chip.Position.X,chip.Position.Z)
            local turf=state.field.y-.11
            local low=chip.Position.Y-chip.Size.Y*.5
            assert(low<turf and chip.Position.Y>turf,"floating or buried chip")
            local found=false
            for _,p in pairs(paths) do
                if math.abs(x-p.tx)<.01 and math.abs(y-p.ty)<.01 then
                    local axis=chip.CFrame.RightVector
                    local leg=p.legs[3]
                    assert(axis.X*leg.nx+axis.Z*leg.ny>.92 and axis.Y<-.3,"chip points away from last leg")
                    found=true break
                end
            end
            assert(found,"client endpoint mismatch")
        end
    end
    assert(not parts:FindFirstChild("RindMark"),"unnecessary part per mesh")
    -- Replay the network snapshot as the other seat.
    local fx=require(Storage.GardenFX)
    local other={root=Instance.new("Folder"),seat=2,field=state.field,received=os.clock(),actors={{},{}}}
    fx.sync(other,{balls=state.balls,time=state.time,rindWire=wire})
    fx.draw(other,os.clock(),false)
    local enemyCount=0
    for _,item in pairs(other.seeds.rinds) do
        assert(item.fixed and not item.band and item.shell:IsA("MeshPart"))
        assert(item.shell.MeshContent~=seen.MeshContent,"wrong enemy marker")
        assert((item.shell.Size-seen.Size).Magnitude<.001)
        enemyCount+=1
    end
    assert(enemyCount==5)
    assert(not other.cueTime,"late join replayed pin sounds")
    local options=require(Storage.DisplaySettings)
    local sparse,reduce=options.sparse,options.reduce
    options.sparse,options.reduce=true,true
    local quiet={root=Instance.new("Folder"),field=state.field,received=0,actors={{},{}}}
    local function drawQuiet(time)
        fx.sync(quiet,{balls=state.balls,time=time,rindWire=wire})
        fx.draw(quiet,0,false)
        local n=0
        for _,p in ipairs(quiet.seeds.root:GetChildren()) do
            if p.Transparency<1 then
                assert(p.Name=="RindChip","unnecessary motion "..p.Name)
                n+=1
            end
        end
        assert(n==5 and not quiet.cueTime,"quiet hazards")
    end
    local _,first=next(paths)
    drawQuiet(first.born+.014)
    drawQuiet(first.legs[1].stop+.008)
    drawQuiet(last+.04)
    options.sparse,options.reduce=sparse,reduce
    quiet.root:Destroy()
    -- Several shard hits share one snapshot. The actual client renderer must
    -- keep the strongest tick bounded, avoid sound spam and release every flake.
    local observed=0
    local function tap(_,_,_,_,strength,_,_,channel)
        assert(channel=="shardPulse" and strength<=.19)
        if observed==0 then assert(strength==.134) end
        observed=strength
    end
    local now=os.clock()
    for i=1,5 do
        fx.event(other,{id=i,kind="hit",fx="Shard",pinned=i==1,banks=2,amount=8,seat=1,nx=1,ny=0,x=125,y=112},now,true,tap)
    end
    assert(observed==.19 and other.actors[1].rindStreak.count==5 and other.actors[1].rindStreak.total==40)
    fx.draw(other,now+.036,false)
    local sounds,flakes,body=0,0,0
    for _,p in ipairs(other.root:GetDescendants()) do
        if p.Name=="Cue_crack" then sounds+=1 end
        if p.Name=="Cue_hit" then body+=1 end
        if p.Name=="CoconutMilk" and p.Transparency<1 then flakes+=1 end
    end
    assert(sounds==1 and body==1 and flakes>=6,"unmerged shards or missing shatter")
    fx.draw(other,now+.31,false)
    assert(#other.seeds.events==0)
    for _,p in ipairs(other.seeds.root:GetChildren()) do
        assert(p.Name=="RindChip" or p.Transparency==1,"stale "..p.Name)
    end
    print("SHARD QUIET AND COMBO PASS",observed,sounds,body,flakes)
    other.root:Destroy()
    print("SHARD TEAMS PASS",count(),enemyCount)
    probe:FireServer("collect")
    waitFor(function()return state.balls[2].hp<840 end,"wall contact")
    local hit=false
    for _,e in ipairs(state.events) do
        if e.fx=="Shard" and e.pinned and e.amount==8 and e.seat==2 then hit=true end
    end
    assert(hit and state.rindWire~=wire,"missing wall event")
    local thenTime=state.time
    waitFor(function()return state.time>thenTime+.7 end,"consumption")
    assert(state.balls[2].hp==832 and state.balls[1].dealt==8 and count()==4,"repeat damage or wrong credit")
    print("SHARDS LIVE",state.time,state.balls[1].series,state.balls[2].hp,count())
    emit("leave")
    phase("garden")
    assert(not stage.Parent,"scene leak")
    return "PASS manual 2.8s CD, network fan, five paths at 640 units/s, two banks, third-wall pins, one 8 HP trap, no repeat and teardown"
end
local ok,res=pcall(run)
local message=ok and res or "CLIENT ERROR "..tostring(res)
print("ShardCheck",message)
probe:FireServer("finish",message)
]=]
print("ShardCheck START")
local result=svc:ExecutePlayModeAsync({audio=true})
print("ShardCheck RESULT",result)
if result==nil then task.wait(72) end
print("DONE")
