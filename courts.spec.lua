-- Exercise the actual server callbacks with twenty synthetic players.
local combat = dofile("src/Combat.luau")
local function signal()
    return {Connect=function(self,cb) self.fire=cb end}
end
math.atan2=math.atan2 or math.atan
local pads, prompts, players = {}, {}, {}
for i=1,10 do pads[i]={Name="JoinTombstone",Position=0} end
local function point(x)
    return setmetatable({x=x,X=x,Y=4,Z=-96},{__sub=function(a,b)return {Magnitude=math.abs(a.x-b.x)} end})
end
for i=1,10 do
    pads[i].Position=point(100*i)
    pads[10+i]={Name="CourtBeacon",Position=point(100*i+11)}
end
for i=10,1,-1 do
    table.insert(pads,{Name="DuelBounds",Position=point(100*i+2),Size={X=224*2/15,Z=160*2/15}})
end
for _,name in ipairs({"风车","莲池","果园","营地","温室"}) do
    table.insert(pads,{Name="Stamp_"..name,Position=0})
end
assert(loadfile("src/GardenLife.client.luau"))
local exit={Touched=signal(),Size={X=32,Y=22,Z=19},CFrame={PointToObjectSpace=function() return {X=0,Y=0,Z=0} end}}
local arrival={CFrame=setmetatable({},{__mul=function(_,v)return v end})}
local north, south = {Name="NorthboundLane"}, {Name="SouthboundLane"}
table.insert(pads,north)
table.insert(pads,south)
local lanes = {}
for i=1,10 do
    for _,direction in ipairs({-1,1}) do
        local part={Name=direction == 1 and "EastboundLane" or "WestboundLane"}
        table.insert(pads,part)
        lanes[part]=direction
    end
end
local fixed={{Name="CrossStop"},{Name="CrossEnd"},{Name="NorthCrossVerge"},{Name="CrossArrow"}}
for _,part in ipairs(fixed) do table.insert(pads,part) end
local array={}
local Players={PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function()return array end,
    GetPlayerFromCharacter=function(_,c)return c.player end}
local heartbeat=signal()
local remote={OnServerEvent=signal(),FireClient=function(_,p,v) if v.phase=="observe" then
    p.seen=v
    p.byField=p.byField or {}
    p.byField[v.field.id]=v
elseif v.phase=="bag" then p.bag=v
else p.view=v end end}
local function folder(children)
    return {WaitForChild=function(_,name)return assert(children[name]) end,GetChildren=function()return pads end}
end
local services={ReplicatedStorage=folder({PlantBook=dofile("src/PlantBook.luau"),Combat=combat,SunLeague=dofile("src/SunLeague.luau"),GardenBot=dofile("src/GardenBot.luau"),ShowTiming=dofile("src/ShowTiming.luau")}),RunService={Heartbeat=heartbeat},Players=Players}
local env=setmetatable({
    game={GetService=function(_,name)return services[name] end},
    workspace=folder({Garden=folder({EstateDoor={Position=0},Arrival=arrival,NorthboundLane=north,SouthboundLane=south}),SpawnHouse=folder({HouseReturn=arrival,ExitTrigger=exit})}),
    Instance={new=function(name)
        if name=="RemoteEvent" then return remote end
        local prompt={Triggered=signal()}; table.insert(prompts,prompt);return prompt
    end},
    Enum={KeyCode={E="E",F="F",ButtonX="X",ButtonY="Y"}},
    Color3={fromRGB=function(r,g,b)return r end},
    Vector2={new=function(x,y)return {X=x,Y=y} end},
    Vector3={new=function(x,y,z)return {X=x,Y=y,Z=z}end},
    CFrame={new=function(x,y,z)return setmetatable({x=x,y=y,z=z},{__mul=function(a)return a end}) end,Angles=function()return {}end},
    require=function(m)return m end, typeof=type,
},{__index=_G})
local archive=assert(loadfile("src/PlantArchive.luau","t",env))()
env.script={Parent=folder({PlantArchive=archive})}
local serverClock=252
env.workspace.GetServerTimeNow=function() return serverClock end
local function finishIntro(p)
    assert(p.view.phase=="intro" and not p.view.balls and p.view.showAt)
    serverClock=serverClock+1.45
    heartbeat.fire(.1)
    assert(p.view.phase=="intro" and not p.view.balls)
    serverClock=serverClock+.28
    heartbeat.fire(.1)
    assert(p.view.phase=="launch" and not p.view.showAt)
end
table.find=function(t,v)for i,n in ipairs(t) do if n==v then return i end end end
assert(loadfile("src/Duel.server.luau","t",env))()
assert(north.AssemblyLinearVelocity.Z == -44 and south.AssemblyLinearVelocity.Z == 44)
for lane,direction in pairs(lanes) do
    local velocity=lane.AssemblyLinearVelocity
    assert(velocity.X==44*direction and velocity.Y==0 and velocity.Z==0)
end
for _,part in ipairs(fixed) do assert(part.AssemblyLinearVelocity==nil) end
print("PASS: all horizontal segments drive along X, stops stay static, both vertical lanes preserved")
for i=1,20,2 do
    local two,one=prompts[i],prompts[i+1]
    assert(two.MaxActivationDistance==13 and one.MaxActivationDistance==13)
    assert(two.Name=="DuelJoin" and one.Name=="PracticeJoin" and two.UIOffset.Y<one.UIOffset.Y)
end
assert(#prompts==26 and prompts[21].ActionText=="进入宅邸")
assert(pads[11].Color==144)
local entrance=prompts[21]
local arrivals={}
local distance=0
for i=1,20 do
    local court=math.ceil(i/2)
    local p={CharacterAdded=signal(),CharacterRemoving=signal()}
    local pos=setmetatable({},{__sub=function()return {Magnitude=distance}end})
    p.root={Position=pos,Size={Y=2},Parent=true,Anchored=false}
    p.Character={player=p,FindFirstChild=function()return p.root end,
        GetPivot=function()return p.last end,
        FindFirstChildOfClass=function()return {Health=100,HipHeight=2}end,
        PivotTo=function(_,cf)
            p.last=cf
            if not p.arrived then
                assert(math.abs(cf.x)<=11.5 and math.abs(cf.z)<=3.3)
                for _,prior in ipairs(arrivals) do
                    assert((cf.x-prior.x)^2+(cf.z-prior.z)^2>=3.72^2)
                end
                table.insert(arrivals,cf)
                p.arrived=true
            end
        end}
    players[i]=p;Players.PlayerAdded.fire(p);p.CharacterAdded.fire()
    prompts[2*court-1].Triggered.fire(p);assert(p.view.phase=="house")
    exit.Touched.fire({FindFirstAncestorOfClass=function()return p.Character end})
    assert(p.view.phase=="garden");prompts[2*court-1].Triggered.fire(p)
end
assert(#arrivals==20)
for i,p in ipairs(players) do
    assert(p.view.phase=="choose" and p.root.Anchored)
    assert(p.view.field.x==100*math.ceil(i/2)+2 and p.view.field.y==4)
    assert(math.abs(math.abs(p.last.x-p.view.field.x)-224*2/15*7/24)<.001 and math.abs(p.last.z+96+160/15+2.1)<.001)
    assert(not p.view.choices and not p.view.headings)
    remote.OnServerEvent.fire(p,"choose",p.view.generation,"Pea")
end
for _,p in ipairs(players) do
    assert(not p.view.canSkip and p.view.showAt==players[1].view.showAt)
    remote.OnServerEvent.fire(p,"skip",p.view.generation)
    remote.OnServerEvent.fire(p,"launch",p.view.generation,0)
end
finishIntro(players[1])
for i,p in ipairs(players) do
    assert(p.view.phase=="launch" and not p.view.locked)
    remote.OnServerEvent.fire(p,"launch",p.view.generation,i%2==1 and 0 or math.pi)
end
heartbeat.fire(.1)
assert(pads[11].Color==255 and pads[12].Color==255)
for i,p in ipairs(players) do assert(p.view.phase=="fight" and p.view.time>0) end
Players.PlayerRemoving.fire(players[1])
assert(players[2].view.phase=="waiting" and not players[2].root.Anchored and not players[1].root.Anchored)
heartbeat.fire(.1)
for i=3,20 do assert(players[i].view.phase=="fight" and players[i].view.time>.1) end
print("PASS: house admission gate, 20 separate arrivals, 10 concurrent fights, isolated departure")
local p=players[2]
local function act(action,value)
    remote.OnServerEvent.fire(p,action,p.view.generation,value)
end
local solo=prompts[2]
assert(not solo.Enabled)
entrance.Triggered.fire(p)
assert(p.view.phase=="waiting")
act("leave")
assert(solo.Enabled and solo.ActionText=="人机对战")
distance=15.1
solo.Triggered.fire(p)
prompts[1].Triggered.fire(p)
assert(p.view.phase=="garden" and solo.Enabled)
distance=13
prompts[1].Triggered.fire(p)
assert(p.view.phase=="waiting" and not solo.Enabled)
act("leave")
print("PASS: both tombstone prompts at the path fork, server rejects distant joins")
distance=100
entrance.Triggered.fire(p)
solo.Triggered.fire(p)
prompts[22].Triggered.fire(p)
assert(p.view.phase=="garden" and #p.view.stamps==0)
distance=0
for i=22,26 do
    prompts[i].Triggered.fire(p)
    prompts[i].Triggered.fire(p)
    assert(#p.view.stamps==i-21)
end
assert(pads[11].Color==144 and pads[12].Color==255)
p.Character.PivotTo=function(_,cf) p.arrived=cf end
entrance.Triggered.fire(p)
assert(p.view.phase=="house" and p.arrived.y==4)
solo.Triggered.fire(p)
assert(p.view.phase=="house")
exit.Touched.fire({FindFirstAncestorOfClass=function()return p.Character end})
assert(p.view.phase=="garden")
solo.Triggered.fire(p)
assert(pads[11].Color==96 and p.view.phase=="choose" and p.view.practice and not prompts[1].Enabled)
for _,hidden in ipairs({"Loop","Puff","Boxer","Corn","Leaf"}) do
    act("choose",hidden)
    act("team",{quick=true,player="Pea",bot=hidden,level=4})
    act("team",{quick=true,player=hidden,bot="Torch",level=4})
    act("team",{picks={"Torch",hidden},ai={"Pea","Nut"},level=4})
    act("team",{picks={"Husk","Torch"},ai={"Pea",hidden},level=4})
    assert(p.view.phase=="choose" and not p.view.locked and p.view.season.stage=="team")
end
act("team",{picks={"Pea","Double","Nut","Torch","Husk"},ai={"Pea","Nut"},level=4})
assert(p.view.phase=="choose" and not p.view.locked and p.view.season.stage=="team")
print("PASS: all hidden choices blocked at practice, legacy single, and either roster entry")
act("choose","Double")
finishIntro(p)
assert(p.view.phase=="launch" and p.view.choices[2]=="Pea")
act("launch",0.4)
heartbeat.fire(.2)
assert(p.view.phase=="fight" and p.view.balls[2].aim~=math.pi-.23)
for i=1,1000 do
    if p.view.phase=="result" then break end
    heartbeat.fire(.2)
end
assert(p.view.phase=="result" and pads[11].Color==193)
if p.view.showAt then
    act("again")
    assert(p.view.phase=="result","replay cannot interrupt the finishing move")
    serverClock=serverClock+3
end
act("again")
assert(p.view.phase=="choose" and p.view.practice)
act("choose","Pea")
assert(p.view.phase=="intro" and p.view.canSkip)
act("skip")
assert(p.view.phase=="launch" and not p.view.showAt)
print("PASS: V57 protected intro, no early replay and practice rematch skip")
act("leave")
assert(not p.root.Anchored)
assert(p.view.phase=="garden" and solo.Enabled and prompts[1].Enabled)
prompts[1].Triggered.fire(p)
assert(p.view.phase=="waiting" and not solo.Enabled)
local visitor=players[3]
visitor.CharacterAdded.fire()
visitor.Character.PivotTo=function() end
exit.Touched.fire({FindFirstAncestorOfClass=function()return visitor.Character end})
solo.Triggered.fire(visitor)
assert(#visitor.view.stamps==0)
assert(visitor.view.full and p.view.phase=="waiting")
prompts[1].Triggered.fire(visitor)
assert(visitor.view.phase=="choose" and not visitor.view.practice)
print("PASS: house round trip, proximity checks, solo battle/result/rematch, queue protection and reuse")
print("PASS: five stamps, replay protection, distance checks, per-player collection, independent court signals")
act("choose","Nut")
remote.OnServerEvent.fire(visitor,"choose",visitor.view.generation,"Double")
finishIntro(p)
act("launch",.78)
assert(visitor.view.phase=="launch" and not visitor.view.headings and not visitor.view.locked)
remote.OnServerEvent.fire(visitor,"launch",visitor.view.generation,-2)
local nut=p.view.balls[1]
remote.OnServerEvent.fire(p,"bowl",p.view.generation-1,0)
act("bowl",math.huge)
act("bowl","bogus")
assert(nut.charges==2)
act("bowl","auto")
act("bowl",.5)
assert(p.view.balls[1].charges==1 and p.view.balls[1].aim==.78)
assert(math.abs(nut.vy)<1e-6 and nut.vx==210,"lock-on used the shell heading")
remote.OnServerEvent.fire(visitor,"bowl",visitor.view.generation,0)
assert(not visitor.view.balls[2].rollUntil)
local watcher=players[5]
watcher.CharacterAdded.fire()
exit.Touched.fire({FindFirstAncestorOfClass=function()return watcher.Character end})
heartbeat.fire(.12)
assert(watcher.seen and watcher.seen.balls and watcher.seen.phase=="observe")
assert(watcher.view.phase=="garden" and not watcher.root.Anchored)
-- Snapshot references are direct tables in this harness. Force the next tick
-- to resolve a clean knockout, then verify the same time reaches all seats.
p.view.balls[2].hp=0
heartbeat.fire(.12)
heartbeat.fire(.12)
assert(p.view.phase=="result" and p.view.result==1 and p.view.showAt)
assert(watcher.byField[p.view.field.id].showAt==p.view.showAt and p.view.showAt==visitor.view.showAt)
local lastRound=p.view.generation
act("again")
assert(not p.view.locked and p.view.phase=="result")
serverClock=serverClock+3
act("again")
remote.OnServerEvent.fire(visitor,"again",visitor.view.generation)
assert(p.view.phase=="choose" and p.view.generation~=lastRound)
act("choose","Nut")
remote.OnServerEvent.fire(visitor,"choose",visitor.view.generation,"Double")
assert(p.view.phase=="intro" and p.view.canSkip)
heartbeat.fire(.12)
assert(watcher.byField[p.view.field.id].showAt==p.view.showAt and watcher.byField[p.view.field.id].choices[2]=="Double")
act("skip")
act("skip")
remote.OnServerEvent.fire(visitor,"skip",lastRound)
assert(p.view.phase=="intro" and p.view.locked and not visitor.view.locked)
remote.OnServerEvent.fire(visitor,"skip",visitor.view.generation)
assert(p.view.phase=="launch" and not p.view.showAt and not visitor.view.locked)
print("PASS: V57 shared intro and KO clocks, both rematch votes required, duplicate and stale skips ignored")
p.CharacterRemoving.fire()
assert(not p.root.Anchored and not visitor.root.Anchored and visitor.view.phase=="waiting")
distance=25
heartbeat.fire(.12)
assert(visitor.view.phase=="garden")
print("PASS: shuffled world courts, stage and restore, private launch, spectator feed, respawn cleanup")
