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
game.StarterPlayer.StarterPlayerScripts.DuelClient.Source=[=[
local storage=game.ReplicatedStorage
local function run()
    local C=require(storage.Combat)
    local models=require(storage.PlantModels)
    local View=require(storage.CourtView)
    local service=game:GetService("RunService")
    service:UnbindFromRenderStep("GardenCourt")
    require(storage.AceWear).warm()
    require(storage.AceCards)
    models.prepareCourt()
    local deadline=os.clock()+18
    while not (models.courtReady("Pea") and models.courtReady("Double")) and os.clock()<deadline do task.wait(.08) end
    assert(models.courtReady("Pea"),"models not prepared")
    local audio=require(storage.CourtAudio)
    local timing=require(storage.ShowTiming)
    local display=require(storage.DisplaySettings)
    local viewClock=101
    local total,activated,finished,frames=0,0,0,0
    local leads={ice=0,blast=0}
    local function stamp()
        storage.CourtView:SetAttribute("TestNow",viewClock)
        storage.PlantEffects:SetAttribute("TestNow",viewClock)
    end
    local play=audio.play
    -- Avoid mixing overlapping fast-forwarded matches in the test workspace.
    audio.play=function(scene,id,now,gain,pitch,slot)
        return play(scene,id,now,0,pitch,slot)
    end
    for i,k1 in ipairs(C.order) do
        for j,k2 in ipairs(C.order) do
            if j<i then continue end
            total+=1
            display.effects=total%3==0 and 1 or 2
            display.reduce=total%5==0
            display.apply()
            local s=C.new({k1,k2},{.18,math.pi-.27})
            s.field={id=99,x=0,y=70,z=0,scale=C.studsPerUnit}
            s.phase="fight"
            s.seat=1+total%2
            s.generation=total
            s.looks={}
            local function draw()
                stamp()
                View.display(s)
                local scene=View.capture(viewClock,false)
                for seat,u in ipairs(scene.actors) do
                    local pos=u.model.PrimaryPart.Position
                    assert(pos.Magnitude<500,"bad actor position")
                    assert(u.life>=0 and u.life<=1,"bad health")
                    if u.kind=="Pea" then assert(u.candy and u.candy.form==s.looks[seat].form,"appearance lost") end
                end
                for _,shot in ipairs(s.shots) do
                    local shown=scene.shots[shot.id]
                    if shot.drone and shown then
                        assert(shown.fifth==scene.actors[shot.owner].aceKit.styles[shot.element] and shown.core:GetAttribute("Suit")==shot.element,"missing ultimate lead art")
                        leads[shot.drone]+=1
                    elseif shot.doubleIndex and shown then
                        assert(shown.fifth and shown.fifth.twin and shown.fifth.ace,"ordinary double missing art")
                    end
                end
                frames+=1
                return scene
            end
            for seat,b in ipairs(s.balls) do
                s.looks[seat]={skin=b.kind=="Pea" and 3 or b.kind=="Double" and (2+(total+seat)%2) or 1,form=1+(total+seat)%3,tier=5,effects=true}
                if b.kind=="Pea" then
                    b.fired,b.hits=4,2
                    s.shotId+=4
                    local v=s.shotId
                    b.sprouts={{id=v-3,x=34,y=33},{id=v-2,x=104,y=37},{id=v-1,x=193,y=52},{id=v,x=135,y=122}}
                end
            end
            draw()
            for seat,b in ipairs(s.balls) do
                local enemy=s.balls[3-seat]
                assert(C.special(s,seat,math.atan2(enemy.y-b.y,enemy.x-b.x)),"activation "..k1.." vs "..k2.." "..b.kind)
                activated+=1
            end
            for tick=1,390 do
                if s.result then break end
                for seat,b in ipairs(s.balls) do
                    if b.kind=="Double" and (tick==9 or tick==101 or tick==180) then
                        -- Alternate the opening lead so each type gets a full flight before close contact.
                        local iceFirst=(total+seat)%2==0
                        local kind=tick==180 and "flight" or ((tick==9)==iceFirst and "ice" or "blast")
                        local accepted=C.useDrone(s,seat,kind)
                        if tick==9 then assert(accepted,"opening drone refused "..kind) end
                    end
                end
                C.step(s,1/60)
                viewClock+=1/60
                if tick%5==0 or s.result then draw() end
                if tick%130==0 then task.wait() end
            end
            for seat,b in ipairs(s.balls) do
                assert(b.hp>=0 and b.hp<math.huge and b.x==b.x and b.y==b.y,"invalid state")
            end
            View.display({phase="garden"})
            assert(not workspace:FindFirstChild("DuelCourt_99"),"stale court")
            print("MATCH148",k1,k2,frames)
            task.wait()
        end
    end
    -- Separate authored finish cases, including off-angle, low-HP and mirror wins.
    for index,id in ipairs({"Pea","Double","Nut","Torch","Melon","Husk","Pea","Pea","Pea"}) do
        local k2=index>6 and "Pea" or "Nut"
        local s=C.new({id,k2},{0,math.pi})
        s.field={id=99,x=0,y=70,z=0,scale=C.studsPerUnit}
        s.phase,s.seat,s.generation="result",1,30+index
        s.looks={{skin=id=="Pea" and 3 or id=="Double" and 2 or 1,form=1+index%3,tier=index==7 and 1 or 5,effects=true},{skin=k2=="Pea" and 3 or 1,form=3,tier=1,effects=true}}
        s.balls[1].hp=38
        s.balls[2].hp=0
        s.result=1
        s.showAt=workspace:GetServerTimeNow()
        display.reduce=index==9
        display.effects=index==8 and 1 or 2
        display.apply()
        stamp()
        View.display(s)
        local scene=View.capture(viewClock,false)
        assert(scene.show,"no finish scene "..id)
        if index>6 then scene.finisher={id=index,seat=2,nx=1,ny=0,shotId=12,squad=C.peaSquad.count} end
        for j=1,math.ceil((timing.duration[id]+.24)*30) do
            viewClock+=1/30
            stamp()
            scene.show.at=workspace:GetServerTimeNow()-j/30
            View.capture(viewClock,false)
            if scene.show.goldBloom and j/30-timing.impact.Pea>.14 then
                local flower=scene.show.goldBloom.flower
                if not (display.reduce or display.sparse) then
                    assert(#flower==5 and flower[1].Name=="CandyShard" and #flower.puddles==9,"missing shards")
                end
                local a,z=flower.center.Color,scene.actors[1].candy.lime
                assert(math.max(math.abs(a.R-z.R),math.abs(a.G-z.G),math.abs(a.B-z.B))<=.004,"lost impact palette")
            end
            if j%30==0 then task.wait() end
        end
        if index==2 then
            assert(scene.show.aceStyle and not scene.show.trick and scene.actors[2].departed,"finisher cleanup")
            task.wait()
            assert(not workspace.CurrentCamera:FindFirstChild("AceSpotlight"),"grade remained")
        end
        if index>6 then
            assert(scene.show.friends and #scene.show.friends==4,"missing victory team")
            assert(not scene.show.candyPool or #scene.show.candyPool==0,"unused result candy")
            for _,m in ipairs(scene.show.friends) do
                assert(m:FindFirstChild("Pod"):GetAttribute("SugarPaint")=="Pod"..s.looks[1].form,"victory costume")
            end
        end
        finished+=1
        print("FINISH148",index,id)
        View.display({phase="garden"})
        task.wait()
    end
    -- Normal costume, rank four, FX disabled, accessibility, mirror seats,
    -- no result VFX on timeout or simultaneous elimination, early exit.
    for n=1,9 do
        local i=n%2+1
        local s=C.new({"Double","Double"},{0,math.pi})
        s.field={id=99,x=0,y=70,z=0,scale=C.studsPerUnit}
        s.phase,s.seat,s.generation="result",i,91+n
        s.result=i
        s.balls[i].hp=15
        s.balls[3-i].hp=0
        if n==7 then s.timeout=true end
        if n==8 then s.result="simultaneous" s.balls[i].hp=0 end
        s.showAt=workspace:GetServerTimeNow()-.59
        s.looks={{skin=1},{skin=1}}
        s.looks[i]={skin=n==1 and 1 or 2+n%2,tier=n==2 and 4 or 5,effects=n~=3}
        display.effects=n==4 and 1 or 2
        display.reduce=n==5
        display.apply()
        stamp()
        View.display(s)
        local scene=View.capture(viewClock,false)
        if n==7 or n==8 then
            assert(not scene.show and not scene.root:FindFirstChild("AceFinale",true),"no winner")
        elseif n==1 then
            assert(scene.show and not scene.show.aceStyle and not scene.show.trick,"classic should keep ice + fire")
        else
            local q=assert(scene.show.trick)
            assert(q.k.high==(n>3) and not q.pillar.CanCollide)
            assert(#q.hand==(n==6 and 12 or n==9 and 10 or n==4 and 4 or 6),"wrong load")
            assert(q.k.rank==(n%2==1 and "A" or "K") and #q.bands==((n==6 or n==9) and 3 or 2))
            assert(q.master.Name==(q.k.air and "SkyAce" or "RoyalStrike") and #q.cuts==#q.hand,"main card")
            if n==6 or n==9 then
                assert(#q.edges==#q.hand and #q.splinters==6 and q.threads[2][5].line.Enabled)
                local pos=q.bands[1].part.CFrame*q.bands[1][5].knot.Position
                assert(math.abs((q.hand[1].Position-pos).Magnitude-.157)<.005,"misaligned helix")
                assert(#q.discard==6 and q.emblem,"no fragments or seal")
            end
            assert(q.shaft and q.shaft.image.on==(n~=5),"column")
            if n==5 then assert(not q.grade and not q.crown[1].line.Enabled) end
        end
        View.display({phase="garden"})
        task.wait()
        assert(not workspace.CurrentCamera:FindFirstChild("AceSpotlight"),"stale scene light")
    end
    -- Freeze the camera, traverse the production timeline at high rate
    -- around each crossing, and test the projected signed distance.
    do
        local play=require(storage.AceFinale).play
        local cards=require(storage.AceCards)
        local cam=workspace.CurrentCamera.CFrame
        local v=Vector3.new
        local b=v(0,74,0)
        display.reduce,display.effects=false,2
        display.apply()
        for skin=2,3 do
            local root=Instance.new("Folder",workspace)
            local s={b=b,root=root,localGame=true,winner=1,axis=v(1,0,0),shakeX=0,shakeY=0,hitZoom=0}
            local kit=cards.kit(true,skin)
            local scene={actors={{},{lastBlow={element="blue"}}}}
            local function frame(t)
                s.t,s.prev=t,t
                play(s,scene,{pos=b},{pos=b},kit)
                return s.trick
            end
            local q=frame(.625)
            assert(math.abs((q.hand[1].Position-q.bands[1].part.CFrame*q.bands[1][5].knot.Position).Magnitude-.157)<.006)
            local seen=0
            local slot=0
            for row=1,3 do
                local count=math.floor(#q.hand/3)+(row<=#q.hand%3 and 1 or 0)
                for j=0,count-1 do
                    slot+=1
                    for pass=1,2 do
                        local contact=.648+(row-1)*.112+(pass==1 and .157 or .409)+.017*math.floor(j/2)
                        local distance={}
                        for offset=-1,1 do
                            local t=contact+.059*offset
                            frame(t)
                            local rise=math.clamp((t-.216)/.626,0,1)
                            rise=rise*rise*(3-2*rise)
                            local aim=b+v(0,1.799+2.07*rise,0)+cam.ZVector*1.69
                            local d=cam:VectorToObjectSpace(q.hand[slot].Position-aim)
                            local lane=q.paths[slot]
                            distance[offset]=d:Dot(pass==1 and lane.entry or lane.exit)
                            assert(q.hand[slot].Transparency<.2 and q.wakes[slot][4].line.Enabled and q.hand[slot].Size.Y>.95,"lost live card")
                            if offset==0 then
                                assert(d.Magnitude<.46 and q.cuts[slot].Transparency<.5,"missed cut")
                            end
                        end
                        assert(distance[-1]<-2.4 and distance[1]>2.4,"never crossed target")
                        seen+=1
                    end
                end
                task.wait()
            end
            print("CUT148 counted traversals",skin,seen)
            assert(seen==(skin==2 and 24 or 20) and not frame(2.17))
            root:Destroy()
            task.wait()
        end
    end
    print("EXITS148",9)
    print("DRONE148",leads.ice,leads.blast)
    assert(leads.ice>0 and leads.blast>0,"untested drone")
    assert(total==21 and activated==42 and finished==9)
    do
        local ace=require(storage.AceCards)
        local fx=require(storage.PlantEffects)
        local v=Vector3.new
        local field={id=91,x=0,y=70,z=0,scale=C.studsPerUnit}
        local corner=v(0,72.53,0)
        local dir=v(-1,0,1).Unit
        display.reduce,display.effects=false,2
        display.apply()
        for outfit=2,3 do
        for _,kind in ipairs({"plain","ice","flame","blue"}) do
            local scene={root=Instance.new("Folder",workspace)}
            local p=fx.seed(scene.root,1,70,kind,nil,ace.kit(true,outfit).styles[kind])
            p.court,p.created,p.spin=scene,6,.34
            fx.trail(p,{owner=1,vx=C.shotSpeed,vy=0,doubleIndex=1},1)
            for j=0,12 do
                fx.spin(p,workspace.CurrentCamera,j/60,corner+v((j-13)*.43,0,0))
            end
            fx.rail(p,{turns={{x=C.width*.5,y=C.height*.5,nx=dir.X,ny=dir.Z}}},field)
            local pos=fx.flight(p,corner-v(.43,0,0),corner+dir*.72,1)
            fx.spin(p,workspace.CurrentCamera,.24,pos)
            assert(p.wake.lastBounce==1 and p.wake.ribbon.on and #scene.cardFades==1,"missing turn "..kind)
            assert(scene.cardFades[1].p.Name=="AceAfterlight" and scene.cardFades[1].face,"old leg")
            for _,g in ipairs(p.wake.ghosts) do
                assert((g.Position-corner).Magnitude<1.4,"incoming ghost stretched across corner")
            end
            fx.retire(p,6.241)
            ace.fade(scene,6.48)
            assert(not scene.cardFades and #scene.root:GetChildren()==0,"uncleared rail")
            scene.root:Destroy()
        end
        end
    end
    return "PASS 44 signed card crossings, 21 pairings, 42 skill activations, "..frames.." samples, 9 staged finishes, 9 tier/skin/seat/timeout/early exit cases, 8 angled turns and cleanup"
end
local ok,msg=xpcall(run,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("SquadCheck",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(95) end
print("DONE")
