local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Combat = require(Storage:WaitForChild("Combat"))
local League=require(Storage:WaitForChild("SunLeague"))(Combat)
local Bot=require(Storage:WaitForChild("GardenBot"))(Combat)
local Timing = require(Storage:WaitForChild("ShowTiming"))
local Archive = require(script.Parent:WaitForChild("PlantArchive"))
local openBackpack = false
local garden = workspace:WaitForChild("Garden")
-- Anchored conveyors impart velocity through floor contact, including idle riders.
local ROAD_SPEED = 44
local laneVelocities = {
    NorthboundLane = Vector3.new(0, 0, -ROAD_SPEED),
    SouthboundLane = Vector3.new(0, 0, ROAD_SPEED),
    EastboundLane = Vector3.new(ROAD_SPEED, 0, 0),
    WestboundLane = Vector3.new(-ROAD_SPEED, 0, 0),
}
-- Every segment is anchored independently. Crosswalks and pull-offs stay still.
for _, part in ipairs(garden:GetChildren()) do
    local velocity = laneVelocities[part.Name]
    if velocity then part.AssemblyLinearVelocity = velocity end
end
local house = workspace:WaitForChild("SpawnHouse")
local exit = house:WaitForChild("ExitTrigger")
local foyer = house:WaitForChild("HouseReturn")
local door = garden:WaitForChild("EstateDoor")
local arrival = garden:WaitForChild("Arrival")
local channel = Instance.new("RemoteEvent")
channel.Name = "PlantDuel"
channel.Parent = Storage

local courts, membership, outdoors = {}, {}, {}
local revision, nextArrival, nextReturn = 0, 0, 0

local trails = {}
local function sendBag(player,saved)
    channel:FireClient(player,{phase="bag",owned=Archive.snapshot(player),demo=Combat.testRoster,
        openBag=openBackpack,saved=saved})
end
Archive.onChanged(sendBag)
local function send(player, full)
    local court = membership[player]
    if not court then
        channel:FireClient(player, {phase=outdoors[player] and "garden" or "house", full=full == true, stamps=trails[player] or {}})
        return
    end
    local seat = table.find(court.players, player)
    local phase = court.phase
    local view = {field=court.field, phase=phase, practice=court.practice, generation=court.revision, seat=seat, locked=false}
    local m=court.season
    view.level=court.level
    view.looks=court.looks
    view.earned=court.earned and court.earned[seat]
    if m then view.season=League.view(m,seat) end
    if phase=="choose" then
        view.untilAt=court.untilAt
        view.locked=m and m.locked[seat] or court.choices[seat]~=nil
        if court.practice then view.aiTeam=court.aiTeam end
    end
    view.showAt = court.showAt
    if phase == "intro" then
        view.choices,view.canSkip = court.choices,court.rematch
        view.locked = court.skips[seat] == true
    end
    if phase == "launch" then
        view.choices = court.choices
        view.locked = court.headings[seat] ~= nil
    end
    if phase == "result" then view.locked = court.ready[seat] == true end
    local b = court.battle
    if b then
        view.events,view.timeout = b.events,b.timeout
        view.balls, view.shots, view.time = b.balls, b.shots, b.time
        view.melons,view.puddles=b.melons,b.puddles
        view.buds,view.ice,view.rindWire=b.buds,b.ice,b.rindWire
        view.fireTrails=b.fireTrails
        view.result, view.entries, view.hits = b.result, b.entries, b.meleeHits
    end
    channel:FireClient(player, view)
end

local signals = {
    empty=Color3.fromRGB(144,246,128), waiting=Color3.fromRGB(255,187,42),
    choose=Color3.fromRGB(96,220,255), intro=Color3.fromRGB(96,220,255), launch=Color3.fromRGB(96,220,255),
    fight=Color3.fromRGB(255,87,77), result=Color3.fromRGB(193,127,255),
}
local function broadcast(court)
    local signal = #court.players == 0 and "empty" or court.phase
    if court.beacon and signal ~= court.signal then
        court.signal = signal
        court.beacon.Color = signals[signal]
    end
    for _,p in ipairs(court.players) do send(p) end
end

-- Keep the avatars out of the ball path and inside the streaming area.
local stands = {}
local function release(player)
    local saved = stands[player]
    if not saved then return end
    stands[player] = nil
    if saved.character == player.Character and saved.root.Parent then
        saved.character:PivotTo(saved.pivot)
        saved.root.Anchored = saved.anchored
    end
end
local function positionPlayers(court)
    for seat, player in ipairs(court.players) do
        if court.phase == "waiting" then
            release(player)
        elseif not stands[player] then
            local who = player.Character
            local root = who and who:FindFirstChild("HumanoidRootPart")
            if root then
                local field = court.field
                stands[player] = {character=who,root=root,pivot=who:GetPivot(),anchored=root.Anchored}
                root.Anchored = true
                local x = Combat.toWorld(field,Combat.startPosition(seat))
                local feet = who:FindFirstChildOfClass("Humanoid").HipHeight + root.Size.Y/2
                who:PivotTo(CFrame.new(x,field.y+math.max(3,feet),field.z-Combat.height*.5*field.scale-2.1)*CFrame.Angles(0,math.pi,0))
            end
        end
    end
end

local function clockFor(c)
    local m=c.season
    c.clockStage=m and m.stage
    c.untilAt=m and workspace:GetServerTimeNow()+(m.stage=="team" and 60 or m.stage=="draft" and 20 or 25) or nil
end
local function readyBattle(c)
    local m=c.season
    if m and m.stage=="battle" then
        for i=1,2 do c.choices[i]=m.orders[i].id end
    end
    if c.choices[1] and c.choices[2] then
        c.looks={Archive.look(c.players[1],c.choices[1]),Archive.look(c.players[2],c.choices[2])}
        c.phase,c.showAt="intro",workspace:GetServerTimeNow()+Timing.lead
        c.untilAt=nil
    elseif m and m.stage~=c.clockStage then clockFor(c) end
end
local function botPick(c)
    local m=c.season
    if c.practice and m then
        if m.stage=="team" and not m.locked[2] then League.team(m,2,c.aiTeam or League.fill(),c.fixed) end
        if m.stage=="draft" then League.auto(m,2,c.level) end
        if m.stage=="shop" then League.auto(m,2,c.level) end
    end
    readyBattle(c)
end
local function selectTeam(c,i,v)
    local m=c.season
    if not m or m.stage~="team" or m.locked[i] or typeof(v)~="table" then return false end
    if c.practice then
        if type(v.level)~="number" or not (v.level>=1 and v.level<=5 and v.level%1==0) then return false end
        if v.quick then
            if not Combat.isPlayable(v.player) or not Combat.isPlayable(v.bot) then return false end
            c.season,c.level,c.choices=nil,v.level,{v.player,v.bot}
            c.headings[2]=math.pi-.23
            readyBattle(c)
            return true
        end
        if not League.valid(v.ai) or not League.valid(v.picks) then return false end
        c.level,c.aiTeam,c.fixed=v.level,table.clone(v.ai),v.fixed==true
    end
    if not League.team(m,i,v.picks) then return false end
    c.quick={}
    botPick(c)
    return true
end
local function timedChoice(c)
    local m=c.season
    if not m or c.phase~="choose" or not c.untilAt or workspace:GetServerTimeNow()<c.untilAt then return end
    local current=m.stage
    for i=1,2 do if m.stage==current then League.auto(m,i,3) end end
    botPick(c)
    broadcast(c)
end
local function reset(court,rematch,advance)
    revision = revision + 1
    court.revision = revision
    court.showAt,court.skips,court.rematch = nil,{},rematch==true
    court.phase = (court.practice or #court.players == 2) and "choose" or "waiting"
    court.choices, court.headings, court.ready, court.lastAim = {}, {}, {}, {}
    court.manual={}
    court.beans={true,true}
    court.looks,court.earned=nil,nil
    court.battle, court.debt, court.snapshot = nil, 0, 0
    court.quick={}
    if advance then
        League.advance(court.season)
    else
        court.season=court.phase=="choose" and League.new() or nil
        court.level,court.aiTeam,court.fixed=3,nil,nil
    end
    if court.practice then
        court.headings[2]=math.pi-.23
        court.ready[2],court.nextAim=true,0
    end
    clockFor(court)
    if advance then botPick(court) end
    positionPlayers(court)
    court.prompt.Enabled = not court.practice and #court.players < 2
    court.prompt.ObjectText = string.format("草坪赛场 · %d/2", #court.players)
    court.solo.Enabled = #court.players == 0
    court.solo.ObjectText = "单人练习"
    broadcast(court)
end

local function leave(p)
    local court = membership[p]
    if court then
        release(p)
        membership[p] = nil
        court.practice = false
        table.remove(court.players, table.find(court.players,p))
        reset(court)
    end
end

local function nearby(p,part,range)
    local character = p.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    return humanoid and humanoid.Health > 0 and root and (root.Position-part.Position).Magnitude <= (range or 17)
end

-- Cover the fork in the path and allow a small margin for replicated movement.
local JOIN_RANGE = 13
local function join(court,p,practice)
    if not outdoors[p] or membership[p] then return end
    if not nearby(p,court.pad,JOIN_RANGE + 2) then return end
    if court.practice or #court.players == 2 or (practice and #court.players > 0) then
        send(p,true)
        return
    end
    court.practice = practice
    membership[p] = court
    table.insert(court.players,p)
    reset(court)
end

local function makePrompt(part,action,key,button,offset,range)
    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = action
    prompt.KeyboardKeyCode = key
    prompt.GamepadKeyCode = button
    prompt.UIOffset = Vector2.new(0,offset)
    prompt.RequiresLineOfSight = false
    prompt.MaxActivationDistance = range or 15
    prompt.Parent = part
    return prompt
end

local beacons, fields = {}, {}
for _,part in ipairs(garden:GetChildren()) do
    if part.Name == "DuelBounds" then table.insert(fields,part) end
    if part.Name == "CourtBeacon" then table.insert(beacons,part) end
end
for _,pad in ipairs(garden:GetChildren()) do
    if pad.Name == "JoinTombstone" then
        local prompt = makePrompt(pad,"双人对战",Enum.KeyCode.E,Enum.KeyCode.ButtonX,-55,JOIN_RANGE)
        local solo = makePrompt(pad,"人机对战",Enum.KeyCode.F,Enum.KeyCode.ButtonY,55,JOIN_RANGE)
        prompt.Name, solo.Name = "DuelJoin", "PracticeJoin"
        -- Bind by physical proximity, never by the order Roblox returns children.
        local nearest, distance = nil, 45
        for i,part in pairs(fields) do
            local d = (part.Position-pad.Position).Magnitude
            if d < distance then nearest, distance = i, d end
        end
        assert(nearest, "No matching DuelBounds near "..tostring(pad.Position))
        local bounds = fields[nearest]
        fields[nearest] = nil
        local court = {players={}, pad=pad, prompt=prompt, solo=solo, practice=false,
            bounds=bounds, field=Combat.field(nearest,bounds)}
        for _,lamp in ipairs(beacons) do
            if (lamp.Position-pad.Position).Magnitude < 14 then
                court.beacon = lamp
                break
            end
        end
        table.insert(courts,court)
        reset(court)
        prompt.Triggered:Connect(function(p) join(court,p,false) end)
        solo.Triggered:Connect(function(p) join(court,p,true) end)
    end
end

local entrance = makePrompt(door,"进入宅邸",Enum.KeyCode.E,Enum.KeyCode.ButtonX,0)
entrance.ObjectText = "花园宅邸"
entrance.Triggered:Connect(function(p)
    if not outdoors[p] or membership[p] or not nearby(p,door) then return end
    local slot = nextReturn % 20
    nextReturn = nextReturn + 1
    outdoors[p] = nil
    p.Character:PivotTo(foyer.CFrame * CFrame.new((slot%5-2)*5,4,-math.floor(slot/5)*5))
    send(p)
end)

-- Collection is per player for the current server session, independent of fights.
for _,stand in ipairs(garden:GetChildren()) do
    local site = stand.Name:match("^Stamp_(.+)$")
    if site then
        local stamp = makePrompt(stand,"收集花印",Enum.KeyCode.E,Enum.KeyCode.ButtonX,0)
        stamp.ObjectText = site
        stamp.Triggered:Connect(function(p)
            if not outdoors[p] or membership[p] or not nearby(p,stand) then return end
            local found = trails[p] or {}
            if table.find(found,site) then return end
            table.insert(found,site)
            trails[p] = found
            send(p)
        end)
    end
end

local function bindPlayer(p)
    -- Per-player, per-session fixtures. Respawns and bag syncs keep the chosen loadouts.
    if Combat.testRoster then
        local book=require(Storage.PlantBook)
        local rows={}
        for _,id in ipairs(book.order) do
            rows[id]={xp=book.steps[#book.steps]}
        end
        rows.Frost.skins,rows.Frost.skin={FrostSwan=true},2
        rows.Double.skins={AceDouble=true,AceDoubleA=true}
        rows.Pea.skins,rows.Pea.skin={PeaCap=true,PeaCandy=true},3
        Archive.attach(p,rows)
    end
    p.CharacterRemoving:Connect(function() leave(p) end)
    p.CharacterAdded:Connect(function()
        outdoors[p] = nil
        leave(p)
        send(p)
    end)
end
Players.PlayerAdded:Connect(bindPlayer)
for _,p in ipairs(Players:GetPlayers()) do bindPlayer(p) end
Players.PlayerRemoving:Connect(function(p)
    Archive.clear(p)
    trails[p] = nil
    outdoors[p] = nil
    leave(p)
end)

exit.Touched:Connect(function(hit)
    local character = hit:FindFirstAncestorOfClass("Model")
    local p = character and Players:GetPlayerFromCharacter(character)
    if not p or p.Character ~= character or outdoors[p] then return end
    local root = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not root or not humanoid or humanoid.Health <= 0 then return end
    local delta = exit.CFrame:PointToObjectSpace(root.Position)
    if math.abs(delta.X)>exit.Size.X/2+2 or math.abs(delta.Y)>exit.Size.Y/2+3 or math.abs(delta.Z)>exit.Size.Z/2+2 then return end
    local slot = nextArrival % 20
    nextArrival = nextArrival + 1
    outdoors[p] = true
    -- Stagger 7 / 6 / 7 arrivals inside the 25.6 by 8.8 stud landing.
    local row = slot < 7 and -1 or (slot < 13 and 0 or 1)
    local column = row == -1 and slot - 3 or (row == 0 and slot - 9.5 or slot - 16)
    character:PivotTo(arrival.CFrame * CFrame.new(column * 3.8, 4, row * 3.2))
    send(p)
end)

-- A Studio loadout can enter solo practice from the house, garden or practice picker.
local function tryLoadout(p,token,id)
    if not Combat.isPlayable(id) or not Archive.snapshot(p)[id] then return end
    local court=membership[p]
    if court then
        if not court.practice or token~=court.revision or court.phase~="choose" then return end
    else
        local character=p.Character
        if not character or not character:FindFirstChild("HumanoidRootPart") then return end
        for _,free in ipairs(courts) do
            if #free.players==0 then
                outdoors[p]=true
                character:PivotTo(CFrame.new(free.pad.Position+Vector3.new(0,4,0)))
                join(free,p,true)
                court=membership[p]
                break
            end
        end
        if not court then return end
    end
    if selectTeam(court,1,{player=id,bot="Pea",level=3,quick=true}) then broadcast(court) end
end

local function angle(value)
    return typeof(value) == "number" and math.abs(value) <= math.pi
end
local function acceptsAim(b,t)
    return not b.sealUntil and Combat.swapAimLeft(b,t)==0
end
channel.OnServerEvent:Connect(function(p,action,token,value)
    if action == "sync" then send(p) sendBag(p) return end
    if action == "bagTry" and Combat.testRoster then tryLoadout(p,token,value) return end
    if action == "bagSave" then
        local c=membership[p]
        local allowed=not c or (token==c.revision and (c.phase=="waiting" or
            (c.phase=="choose" and c.season and c.season.stage=="team" and not c.season.locked[table.find(c.players,p)])))
        sendBag(p,allowed and Archive.configure(p,value) or false)
        return
    end
    local court = membership[p]
    if not court or token ~= court.revision then return end
    local i = table.find(court.players,p)
    local phase = court.phase
    if action=="peaForm" or action=="frostForm" then
        local species=action=="frostForm" and "Frost" or "Pea"
        local season=court.season
        local selecting=phase=="choose" and season and (season.stage=="team" or season.stage=="shop") and not season.locked[i]
        local aiming=phase=="launch" and not court.headings[i] and court.choices[i]==species
        if not (selecting or aiming) or not Archive.chooseForm(p,value,species) then return end
        sendBag(p)
        if aiming then court.looks[i]=Archive.look(p,species) broadcast(court) end
        return
    end
    if action == "leave" then
        leave(p)
        send(p)
        return
    elseif phase=="choose" then
        local m=court.season
        if action=="team" then
            if not selectTeam(court,i,value) then return end
        elseif action=="draft" and m and League.pick(m,i,value) then
            botPick(court)
        elseif action=="deploy" and m and typeof(value)=="table" and League.buy(m,i,value.id,value.keep==true) then
            botPick(court)
        elseif action=="choose" and m and m.stage=="team" and not m.locked[1] and not m.locked[2]
             and Combat.isPlayable(value) then
            -- Old single-bout clients can still play a mutually requested quick duel.
            court.quick[i]=value
            if court.practice then court.quick[2]="Pea" end
            if court.quick[1] and court.quick[2] then
                court.season,court.level,court.choices=nil,nil,court.quick
                readyBattle(court)
            end
        else return end
    elseif phase == "intro" and action == "skip" and court.rematch and not court.skips[i] then
        court.skips[i]=true
        if court.practice or (court.skips[1] and court.skips[2]) then
            court.phase,court.showAt="launch",nil
        end
    elseif phase == "launch" and action == "launch" and not court.headings[i] then
        local heading=value
        local bringBean,botBringBean=true,true
        if typeof(value)=="table" then
            if typeof(value.manual)~="boolean" then return end
            if value.bringBean~=nil and typeof(value.bringBean)~="boolean" then return end
            if value.botBringBean~=nil and (not court.practice or i~=1 or typeof(value.botBringBean)~="boolean") then return end
            bringBean,botBringBean=value.bringBean~=false,value.botBringBean~=false
            heading=value.heading
        end
        if not angle(heading) then return end
        -- Commit only with a valid first launch. In PvP a player owns just their seat.
        court.beans[i]=bringBean
        if court.practice and i==1 then court.beans[2]=botBringBean end
        court.manual[i]=typeof(value)=="table" and value.manual
        court.headings[i] = heading
        if court.headings[1] and court.headings[2] then
            court.battle = Combat.startDuel(court.choices,court.headings,court.season and court.season.start,court.beans)
            for seat=1,2 do
                if court.manual[seat] then Combat.fireControl(court.battle,seat,"manual") end
            end
            court.phase = "fight"
        end
    elseif phase=="fight" and action=="special" and angle(value) then
        if not Combat.special(court.battle,i,value) then return end
    elseif phase=="fight" and action=="swap" then
        if not Combat.swap(court.battle,i) then return end
    elseif phase=="fight" and action=="drone" then
        if typeof(value)~="string" or not Combat.useDrone(court.battle,i,value) then return end
    elseif phase=="fight" and action=="fireMode" then
        if typeof(value)~="boolean" then return end
        Combat.fireControl(court.battle,i,value and "manual" or "auto")
        return
    elseif phase=="fight" and action=="trigger" then
        local b=court.battle.balls[i]
        if value=="cancel" then
            Combat.fireControl(court.battle,i,"cancel")
        elseif not Combat.plants[b.kind].ground and typeof(value)=="table" and typeof(value.down)=="boolean"
            and angle(value.angle) then
            -- Commit pointer edges atomically. The regular drag throttle must
            -- never discard a final flick or split it from the shot request.
            -- Preserve press/release edges while swap tracking owns direction.
            if acceptsAim(b,court.battle.time) then b.aim=value.angle end
            Combat.fireControl(court.battle,i,value.down and "down" or "up")
        end
        return
    elseif phase=="fight" and action=="melonAim" then
        local b=court.battle.balls[i]
        if not Combat.plants[b.kind].ground then return end
        if value=="auto" then
            Combat.fireControl(court.battle,i,"cancel")
            Combat.melonAuto(b)
        elseif typeof(value)=="table" then
            Combat.melonAim(court.battle,i,value.x,value.y,value.held)
        end
        return
    elseif phase=="fight" and action=="turn" then
        if not Combat.turn(court.battle,i,value) then return end
    elseif phase == "fight" and action == "bowl" and (value=="auto" or angle(value)) then
        if not Combat.bowl(court.battle,i,value) then return end
    elseif phase == "fight" and action == "aim" and angle(value) then
        if acceptsAim(court.battle.balls[i],court.battle.time) and os.clock()-(court.lastAim[i] or -1) >= 1/60 then
            court.lastAim[i] = os.clock()
            court.battle.balls[i].aim = value
        end
        return
    elseif phase == "result" and action == "again" then
        if court.showAt and workspace:GetServerTimeNow()<court.showAt+Timing.finish(court.battle.balls[court.battle.result].kind,court.looks and court.looks[court.battle.result]) then return end
        court.ready[i] = true
        if court.ready[1] and court.ready[2] then reset(court,true,court.season and not court.season.champion) return end
    else
        return
    end
    broadcast(court)
end)

-- Public snapshots contain only revealed plants, never pending picks or launch angles.
-- Nearby observers render the same objects without taking over their own camera.
local watchClock = 0
RunService.Heartbeat:Connect(function(dt)
    watchClock = watchClock + dt
    local watch = watchClock >= .10
    if watch then watchClock = 0 end
    for _,court in ipairs(courts) do
        if watch and court.phase == "waiting" and court.players[1] and not nearby(court.players[1],court.pad,22) then
            local p = court.players[1]
            leave(p)
            send(p)
        end
        timedChoice(court)
        if court.phase=="intro" and workspace:GetServerTimeNow()>=court.showAt+Timing.intro(court.choices) then
            court.phase,court.showAt="launch",nil
            broadcast(court)
        end
        if watch and (court.phase == "intro" or court.phase == "launch" or court.battle) then
            local b = court.battle
            local packet = {phase="observe",field=court.field,showAt=court.showAt, generation=court.revision,
                looks=court.looks,choices=court.choices,balls=b and b.balls,buds=b and b.buds,rindWire=b and b.rindWire,ice=b and b.ice,shots=b and b.shots,melons=b and b.melons,puddles=b and b.puddles,
                fireTrails=b and b.fireTrails,events=b and b.events, time=b and b.time, result=b and b.result, timeout=b and b.timeout}
            for player in pairs(outdoors) do
                if not membership[player] and nearby(player,court.bounds,85) then
                    channel:FireClient(player,packet)
                end
            end
        end
        if court.phase == "fight" then
            local b = court.battle
            court.debt = court.debt + math.min(dt,0.2)
            while court.debt >= 1/60 and not b.result do
                if court.practice and court.level then Bot.act(b,2,court.level)
                elseif court.practice and b.time >= court.nextAim and acceptsAim(b.balls[2],b.time) then
                    -- Estimate travel time and lead the target, with a small tracking error.
                    local bot=b.balls[2]
                    local target=Combat.visibleTarget(bot,b.balls[1])
                    local dx, dy = target.x-bot.x, target.y-bot.y
                    local lead = math.min(0.7,math.sqrt(dx*dx+dy*dy)/Combat.shotSpeed)
                    bot.aim = math.atan2(dy+lead*target.vy,dx+lead*target.vx) + 0.035*math.sin(4*b.time)
                    court.nextAim = b.time + 0.16
                end
                Combat.step(b,1/60)
                court.debt = court.debt - 1/60
            end
            court.snapshot = court.snapshot + dt
            if b.result then
                court.earned={}
                for seat,player in ipairs(court.players) do
                    court.earned[seat]=Archive.finish(player,court.choices[seat],b.result==seat)
                end
                if court.season then League.settle(court.season,b) end
                court.phase = "result"
                if Timing.winner(b) then court.showAt=workspace:GetServerTimeNow()+Timing.lead end
            end
            if b.result or court.snapshot >= 1/30 then
                court.snapshot = 0
                broadcast(court)
            end
        end
    end
end)
