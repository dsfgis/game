-- Local, unsaved Studio exercise of both player and spectator presentation.
local test=game:GetService("StudioTestService")
local store=game.ReplicatedStorage
local result=Instance.new("RemoteEvent",store)
result.Name="FrostResult"
local scripts=game.StarterPlayer.StarterPlayerScripts
for _,o in ipairs(game:GetDescendants()) do
    if o:IsA("LuaSourceContainer") and (o:IsDescendantOf(store) or o:IsDescendantOf(scripts) or o:IsDescendantOf(game.ServerScriptService)) then
        local f,why=loadstring(o.Source)
        assert(f,o.Name.." "..tostring(why))
    end
end
print("FROST compiled")
game.ServerScriptService.Duel.Source=[=[
local test=game:GetService("StudioTestService")
game.ReplicatedStorage.FrostResult.OnServerEvent:Once(function(_,msg) print("FROST SERVER",msg) test:EndTest(msg) end)
task.delay(258,function() test:EndTest("TIMEOUT") end)
]=]
for _,m in ipairs({store.CourtView,store.PlantEffects}) do
    m.Source=m.Source:gsub("os%.clock%(%)","(script:GetAttribute('TestNow') or os.clock())")
end
store.GardenFX.Source=store.GardenFX.Source:gsub("return G%s*$",[=[
function G.frostWarm()
    local count=0
    for _,k in ipairs({"IceMirror","FrostShard","IceFloe","GlacierGlass","QuartzBlade","FrostWake","FrostWave","RimeArc","PolarJet","RimeDart","CrownLance","AuroraSail","PrismWing","IceHeart"}) do
        if templates[k] then count=count+1 end
    end
    for _,tag in ipairs({"Dawn","Night"}) do
        for _,k in ipairs({"IceMirror","FrostShard","IceFloe","GlacierGlass","QuartzBlade","FrostWake","FrostWave","RimeArc","PolarJet","RimeDart","CrownLance","AuroraSail","PrismWing","IceHeart","Vane","Facet","Plume","Pearl","Cygnus","FlightWing","Pane1","Pane2","Pane3"}) do
            if templates[tag..k] then count=count+1 end
        end
    end
    return count
end
return G
]=])
store.CourtView.Source=store.CourtView.Source:gsub("return View%s*$",[=[
function View.capture(t,watch,final)
    local scene=watch and spectators[99] or active
    if final then scene.show.at=workspace:GetServerTimeNow()-final end
    draw(scene,t)
    return scene
end
return View
]=])
scripts.DuelClient.Source=[=[
-- Batch the numeric geometry records so the Studio log panel never has
-- to queue a separate redraw per mesh, especially during three-body casts.
local rawPrint=print
local pending={}
local function flush()
    if #pending>0 then rawPrint(table.concat(pending,"\n")) table.clear(pending) end
end
local function print(name,...)
    if name=="FROSTPOSE" or name=="FROSTSHOT" or name=="FROSTARC" or name=="FROSTFOG" then
        local row={name}
        for j=1,select("#",...) do row[j+1]=tostring(select(j,...)) end
        pending[#pending+1]=table.concat(row," ")
        if #pending==14 then flush() end
    else
        flush()
        rawPrint(name,...)
    end
end
local function run()
    local storage=game.ReplicatedStorage
    local C=require(storage.Combat)
    local view=require(storage.CourtView)
    local timing=require(storage.ShowTiming)
    local show=require(storage.PlantShow)
    local cast=require(storage.GardenCast)
    local garden=require(storage.GardenFX)
    local display=require(storage.DisplaySettings)
    local audio=require(storage.CourtAudio)
    local models=require(storage.PlantModels)
    game:GetService("RunService"):UnbindFromRenderStep("GardenCourt")
    models.prepareCourt()
    local function look(style,on)
        return {{tier=5,skin=2,form=style,effects=true,skinEffects=on},{tier=1,skin=1,effects=true}}
    end
    models.prioritize({"Frost","Pea"},look(1,true),1)
    for _,k in ipairs({"Dawn","Night","FrostFive"}) do garden.prepare(k) end
    local deadline=os.clock()+66
    repeat task.wait(.2) until (cast.winter(1) and cast.winter(2) and garden.ready("Dawn") and garden.ready("Night") and not audio.pending()) or os.clock()>deadline
    assert(cast.ready("Frost"),"no Frost rig")
    local loaded=0
    for _,stem in ipairs({"halo","noct"}) do
        for _,id in ipairs({"Drop","Seed","Shell","Rise","Pull","Wing","Fold","Break","Pearls","Turn","Trio","Pair","Wind","Cast","Throw","Crown","Pulse","Drive","Bite","Pierce","Weight","Wake","Hush","Glass","Chip","Foot","Guard","Answer","Shiver","Ready","Skim","Wall","Flight","Charge"}) do
            assert(audio.source(stem..id)=="本地","missing "..stem..id)
            loaded+=1
        end
    end
    print("LAKE",loaded,"audio sources")
    local cues={}
    for _,id in ipairs({"popFrost","budFrost","crack","hit","freeze","drillGust","drillSnap","drillZip","drillBreach","aceCut","aceDiamond","brushDouble"}) do
        assert(audio.source(id)=="本地","missing base sound "..id)
    end
    local track,origin,heard
    local oldPlay=audio.play
    audio.play=function(s,id,at,gain,pitch,key,...)
        local cue=oldPlay(s,id,at,gain,pitch,key,...)
        if track and cue then
            cues[id]=true
            local when=s.t and s.winner and 10+s.t or at-origin
            if when<3.22 and key=="icePress2" then heard.firstPressure=true end
            heard[key or id]=true
            print("WINTERCUE",track,math.round(when*1000),id,cue.Volume,cue.PlaybackSpeed,key or id,cue.TimePosition)
        end
        return cue
    end
    local function clock(t)
        storage.CourtView:SetAttribute("TestNow",t)
        storage.PlantEffects:SetAttribute("TestNow",t)
    end
    local function collect(scene,found,appearance)
        local p=scene.seeds
        assert(p.n+p.used<=p.cap,"pool overflow")
        for _,part in ipairs(p.root:GetChildren()) do
            if part:IsA("BasePart") and part.Transparency<.992 then
                assert(part.Position.X==part.Position.X,"infinite transform "..part.Name)
                if part.Name=="RimeDart" and appearance then
                    local size=part.Size
                    if appearance==4 then
                        assert(size.Y>.44*size.X and size.Y<.55*size.X,"native dart dimensions "..tostring(size))
                    else
                        assert(size.Y>.27*size.X and size.Y<.38*size.X,"V206 facet dimensions "..tostring(size))
                    end
                end
                found[part.Name]=true
            end
        end
    end
    local function geometry(scene,stage,style,j)
        local center,d,dir
        if stage then
            center,d,dir=show.camera(scene,stage.b,38,1.6,0)
        else
            local hero=scene.actors[1]
            local primary=hero.reflection and hero.reflection.now or hero.now
            center=hero.now:Lerp(primary,.5)+Vector3.new(0,1.633,0)
            d=math.max(14.6,8.5+(hero.now-primary).Magnitude*1.43)
            dir=Vector3.new(0,.748,.68).Unit
            if j>=700 then
                local u=math.clamp((j-701)/17,0,1)
                local victim=scene.actors[2].now
                center=hero.now:Lerp(victim,.134+.772*u)+Vector3.new(0,2.075,0)
                d=13.8+2.5*math.sin(u*math.pi)+2*u
                dir=Vector3.new(.04-.11*u,.53,.867).Unit
            end
        end
        local cf=CFrame.lookAt(center+dir*d,center)
        local function save(part,actor)
            if not part:IsA("BasePart") then return end
            local opacity=(1-part.Transparency)*(1-part.LocalTransparencyModifier)
            if opacity<.04 then return end
            local color=part.Color
            local x=cf:ToObjectSpace(part.CFrame)
            if x.Position.Z>0 then return end
            local function n(v) return tostring(math.round(v*1000)) end
            local row={style,j,actor,part.Name:gsub("%s+",""),color:ToHex(),n(opacity),n(part.Size.X),n(part.Size.Y),n(part.Size.Z)}
            for _,u in ipairs({x:GetComponents()}) do table.insert(row,n(u)) end
            print("FROSTPOSE",table.concat(row," "))
        end
        for _,p in ipairs(scene.seeds.root:GetChildren()) do save(p,0) end
        if stage and stage.print then for _,r in ipairs(stage.print) do save(r[5],5) end end
        for jx=1,scene.seeds.flowN do
            local r=scene.seeds.streams[jx]
            local b=r[1]
            if b.Enabled then
                local a,d=r[2].WorldCFrame,r[3].WorldCFrame
                local data={style,j,b.Name,math.round(b.Width1*1000),math.round((1-b.Transparency.Keypoints[3].Value)*1000)}
                for _,q in ipairs({a.Position,a.Position+a.XVector*b.CurveSize0,d.Position-d.XVector*b.CurveSize1,d.Position}) do
                    local v=cf:PointToObjectSpace(q)
                    for _,n in ipairs({v.X,v.Y,v.Z}) do table.insert(data,math.round(1000*n)) end
                end
                table.insert(data,math.round(b.Width0*1000))
                print("FROSTARC",table.concat(data," "))
            end
        end
        for i,a in ipairs(scene.actors) do
            for _,p in ipairs(a.model:GetDescendants()) do save(p,i) end
            if not stage and i==1 and a.reflection and a.reflection.model then
                for _,p in ipairs(a.reflection.model:GetDescendants()) do save(p,3) end
                if a.echoRig then for _,p in ipairs(a.echoRig.model:GetDescendants()) do save(p,4) end end
            end
        end
        for _,a in pairs(scene.seeds.refractions or {}) do
            if a.model and a.model.Parent then for _,p in ipairs(a.model:GetDescendants()) do save(p,a.style~=style and 3 or 4) end end
        end
    end
    local seq=0
    for _,style in ipairs({1,2}) do
        for mode=1,4 do
            local watch=mode==3
            seq+=1
            display.sparse=mode==2
            display.reduce=mode==2
            local s=C.startDuel({"Frost","Pea"},{0,math.pi},nil,{true,true})
            s.field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit}
            s.phase,s.generation,s.seat=watch and "observe" or "fight",seq,not watch and 1 or nil
            s.looks=look(style,mode~=4)
            local a,b=table.unpack(s.balls)
            a.x,a.y,b.x,b.y=45,80,165,80
            a.vx,a.vy,b.vx,b.vy=0,0,0,0
            a.nextShot,b.nextShot=0,math.huge
            local seen={}
            local rounds,normal={},{}
            local function countVolley(scene)
                for _,q in ipairs(s.buds) do
                    if q.owner==1 and not q.image and q.born<2.93 then
                        local idx=math.floor(q.born/.8+.5)+1
                        if idx<=4 then
                            local kind=idx==4 and "Spike" or "Frost"
                            assert(q.k==kind,"round "..idx.." "..q.k)
                            rounds[idx]=kind
                        end
                    end
                end
                local prefix=style==1 and "Dawn" or "Night"
                for _,key in ipairs({"BasicIceHeart","BasicPolarJet",style==2 and "BasicFacet" or "Facet"}) do
                    local bin=scene.seeds.meshes[prefix..key]
                    if bin and bin.n>0 then normal[key]=true end
                end
            end
            math.randomseed(161)
            local start=100+seq*18
            track,origin,heard=mode==1 and style or nil,start,{}
            local launch,veil=nil,0
            for j=1,(mode==1 and 584 or mode==4 and 4 or 210) do
                if C.canFrost(a) and s.time>=6.24 then assert(C.special(s,1,0)) end
                if s.time>=7.45 and not a.swapped and C.canSwap(a,s.time,b) then assert(C.swap(s,1)) end
                a.aim=math.atan2(b.y-a.y,b.x-a.x)
                C.step(s,1/60)
                if j==1 or j%2==0 then
                    local t=start+s.time
                    clock(t)
                    if watch then view.observe(s) else view.display(s) end
                    local scene=view.capture(t,watch)
                    collect(scene,seen,mode)
                    if mode==1 and j<=174 then countVolley(scene) end
                    if mode==1 and j<=56 and j%2==0 then geometry(scene,nil,style,699+j/2) end
                    if mode==1 and a.frostUsed and a.mirror then
                        launch=launch or j
                        local f=math.floor((j-launch)/2)
                        if f<=34 then
                            for _,o in ipairs(scene.seeds.root:GetChildren()) do
                                if o:IsA("BasePart") and (o.Name=="Moonwash" or o.Name=="IceCurrent") and o.Transparency<.983 then veil+=1 end
                            end
                            -- The test counts the apparition without exporting the cast.
                        end
                    end
                    if j%36==0 then task.wait() end
                end
            end
            if mode==1 then
                assert(a.frostUsed and a.swapped,"E or Q missing")
                for _,name in ipairs({"RimeDart","CrownLance","OrbitBlade","LancePlume","LanceBarb","PrismShadow","PrismHeart","PiercedCore","RimeVane","SwanRosette","StackSeed","EndCrystal","GlacierFracture","GlacierBed","GlacierPlate","MirrorBirth","ReplyFeather","SwapSignature","SwapPearl",
                  style==2 and "TurningGlass" or "SwapQuill",style==2 and "EclipseTooth" or "LotusBud"}) do
                    assert(seen[name],"unseen combat "..name)
                end
                for _,id in ipairs({"Channel","RimeBorder","LongPinion","RimePearl","LightPinion","QuillInlay","FeatherPoint","QuillLight"}) do
                    assert(not seen[id],"old skin layer "..id)
                end
                assert(#rounds==4 and rounds[4]=="Spike","four-shot cycle")
                assert(normal.BasicIceHeart and normal.BasicPolarJet and normal[style==2 and "BasicFacet" or "Facet"],"missing V206 meshes")
                print("LAKE volley",style,table.concat(rounds,","),"V206 ordinary, V219 lance, original lane")
                assert(not seen.SwanHead and not seen.SwanBill and not seen.SwanHeart,"solid bird in cast")
                for _,id in ipairs({style==1 and "DewPrism" or "LooseShadow",style==1 and "WakingLotus" or "MoonFold","MirrorChip"}) do assert(seen[id],"missing rite "..id) end
                print("LAKE cast",style,"optical frames",veil,"E",launch)
                assert(veil>=2 and veil<=6,"cast apparition duration")
                assert(heard.firstPressure,"mirror creation muted spear")
                for _,slot in ipairs({"mirrorShatter1","ice1budFrost","icePress2","iceSnap2","iceExit2","iceSleet2","sixthFrost2","exchangeCut1","exchangeFoot1"}) do assert(heard[slot],"unheard "..slot) end
            end
            local count=mode==1 and 2 or mode==2 and 1 or 0
            b.hp,s.result,s.showAt=0,1,workspace:GetServerTimeNow()
            a.mirror,a.echo,a.frostImages=nil,nil,count
            local t=start+11
            clock(t)
            if watch then view.observe(s) else view.display(s) end
            local ending,peak,life={},0,0
            local pos,drift,under,over=nil,0,0,0
            for i=0,(mode==4 and 62 or 85) do
                local age=i/30
                clock(t+age)
                local scene=view.capture(t+age,watch,age)
                local stage=scene.show
                local l=scene.actors[2].showPose
                collect(scene,ending)
                local pool=scene.seeds
                peak=math.max(peak,pool.n+pool.used)
                if mode==4 then
                    assert(not stage.lake and stage.duration==2.02 and not ending.SwanHeart,"stock clock")
                else
                    assert(stage.lake==style and stage.duration==2.8 and stage.frostImages==count,"clock")
                    assert(stage.frostImpact==1.10,"sync")
                    if age>=.45 then
                        assert(math.abs((stage.b-l.pos):Dot(stage.axis))<.01 and l.spin==0,"ballistic exit")
                    end
                    if age<stage.frostImpact then assert((l.fade or 0)<.77,"lost target") end
                    local mask=style==2 and "Moonwash" or "IceCurrent"
                    for _,o in ipairs(pool.root:GetChildren()) do
                        if o:IsA("BasePart") and o.Name==mask and o.Transparency<.98 then life+=1 end
                    end
                    if age>2.351 then assert(l.fade==1,"visible loser") end
                    if mode==1 and count>0 and age>.73 and age<2.21 then
                        local ref=pool.refractions and pool.refractions.FinalReflection1
                        assert(ref,"missing partner")
                        local pl=ref.model:FindFirstChildWhichIsA("BasePart")
                        assert(pl,"missing body")
                        local q=pl.Position
                        pos=pos or q
                        drift=math.max(drift,(q-pos).Magnitude)
                        for j=1,pool.flowN do
                            local stream=pool.streams[j]
                            if stream[1].Name=="TwinCurrent" then
                                for k=2,3 do
                                    local a=(stream[k].WorldPosition-stage.b):Dot(stage.side)
                                    under=math.min(under,a)
                                    over=math.max(over,a)
                                end
                            end
                        end
                    end
                    if i==22 or i==54 then
                        local copies=scene.seeds.refractions or {}
                        assert((copies.FinalReflection1~=nil)==(count>0) and (copies.FinalReflection2~=nil)==(count>1 and i==22),"projection count @"..i)
                        if count>0 then assert(copies.FinalReflection1.style==3-style,"twin palette") end
                        if count>1 and i==22 then assert(copies.FinalReflection2.style==style,"echo palette") end
                    end
                    for _,aspect in ipairs({.5625,1.6}) do
                        local c,d,n=show.camera(scene,stage.b,38,aspect,0)
                        assert(d>=12 and d<100 and math.abs(n.Magnitude-1)<.01,"camera")
                        if age>=1.05 and age<=1.63 then
                            local cf=CFrame.lookAt(c+n*d,c)
                            local x=cf:PointToObjectSpace(l.pos+Vector3.new(0,2,0))
                            assert(math.abs(x.X)<-x.Z*.306*aspect and math.abs(x.Y)<-x.Z*.306,"off screen")
                        end
                    end
                    -- Capture only the requested ordinary shot above.
                end
                if i%12==0 then task.wait() end
            end
            if mode~=4 then
                local viewEnd=view.capture(t+2.839,watch,2.839)
                assert(not viewEnd.show.print or #viewEnd.show.print==0,"reflection remained")
                print("LAKE pulse",style,mode,"frames",life,"peak",peak)
                assert(life>=3 and life<=8,"optical duration")
                for _,name in ipairs({"SwanHead","SwanBill","SwanMask","SwanHeart","SwanNeck","SwanEye","SwanBreast","MirrorCage","LakeSun"}) do assert(not ending[name],"anatomy "..name) end
                for _,name in ipairs({"UnderGlass",style==1 and "DawnPetal" or "TideLine",style==1 and "OrbitGlass" or "LunarArc",style==1 and "SnowQuill" or "SinkingShard"}) do assert(ending[name],"unseen "..name) end
                if count>0 then assert(ending.EchoWing,"lost physical wing response") end
                if mode==1 then
                    print("LAKE depth",style,"travel",drift,"arc",under,over)
                    assert(drift>.67 and under< -1.01 and over>1.01,"flat finish")
                    assert(ending.ImpactLight and ending.WaveLip and ending.RisingShard,"missing impact")
                    assert(ending.SilkTurn and ending.CrossSilk and ending.WaterLight,"missing ribbons")
                    assert(ending.RelayQuill and ending.FinalSignature,"lost handoff")
                    if style==2 then assert(ending.LunarCrescent and ending.LastDawn,"last dawn") else assert(ending.RelayMirror and ending.FirstFeather,"last feather") end
                end
                if mode==2 then assert(not ending.RisingShard and not ending.WaveLip,"reduced spray") end
                if mode==1 then assert(ending.Horizon and ending.MirrorSheet and ending.SunVeil,"surface bake") end
                assert(not (ending.CrownSpear or ending.FinalBlade or ending.TwinCore),"old ending")
            end
            print("LAKE",style,mode,"peak",peak,"PASS")
            if not watch then view.display({phase="garden"}) end
        end
    end
    for _,id in ipairs({"popFrost","budFrost","crack","hit","freeze","drillGust","drillZip","drillBreach","aceDiamond"}) do
        assert(cues[id],"missing V206 material "..id)
    end
    assert(not cues.haloDrop and not cues.noctDrop,"new voices played")
    return "PASS V220 dawn and night, two camera aspects, 0/1/2 projections, spectator, sparse/reduced, original, V206 playback, local clips"
end
local ok,msg=xpcall(run,debug.traceback)
flush()
if not ok then msg="CLIENT ERROR "..tostring(msg) end
game.ReplicatedStorage.FrostResult:FireServer(msg)
]=]
assert(loadstring(scripts.DuelClient.Source))
local finished=false
local watch=game:GetService("LogService").MessageOut:Connect(function(message)
    if string.match(message,"^FROST SERVER ") then finished=true end
end)
local answer=test:ExecutePlayModeAsync({})
print("FROST TEST",answer)
if not answer then
    local limit=os.clock()+152
    repeat task.wait(.5) until finished or os.clock()>=limit
end
watch:Disconnect()
