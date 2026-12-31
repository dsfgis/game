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
task.delay(182,function() test:EndTest("TIMEOUT") end)
]=]
for _,m in ipairs({store.CourtView,store.PlantEffects}) do
    m.Source=m.Source:gsub("os%.clock%(%)","(script:GetAttribute('TestNow') or os.clock())")
end
store.CourtView.Source=store.CourtView.Source:gsub("return View%s*$",[=[
function View.capture(t,watch,final)
    local scene=watch and spectators[99] or active
    if final then scene.show.at=workspace:GetServerTimeNow()-final end
    draw(scene,t)
    return scene
end
return View
]=])
-- Force the touch profile only inside this unsaved test session. Exercise
-- a transient allocation denial on a feathered pod and loss of the second
-- outfit during conversion. No network or local device settings are changed.
local code=store.PlantModels.Source
store.PlantModels:SetAttribute("TestBlocked",false)
local marker="local function makeSurface(batch,name,owner,tmp)"
local i,j=code:find(marker,1,true)
assert(i)
store.PlantModels.Source=code:sub(1,i-1)..[=[
models.light=true
models.noMeshes=script:GetAttribute("TestBlocked")
local tries=0
local function makeSurface(batch,name,owner,tmp)
    if models.noMeshes then error("permission denied in test") end
    if name=="IcePod" and batch.source=="Winter_1_head" then
        tries=tries+1
        models.touchRetries=tries
        if tries<=3 then error("mesh budget") end
    end
    if name=="DawnFacet" then
        models.fxRetries=(models.fxRetries or 0)+1
        if models.fxRetries<=3 then error("mesh budget") end
    end
    if name=="IceBell" and batch.source=="Winter_2_lip" then
        models.simulatedDeny=true
        error("permission denied in test")
    end
]=]..code:sub(j+1)
scripts.DuelClient.Source=[=[
local function run()
    local S=game.ReplicatedStorage
    local C=require(S.Combat)
    local factory=require(S.PlantModels)
    local cast=require(S.GardenCast)
    local display=require(S.DisplaySettings)
    local view=require(S.CourtView)
    require(S.CourtAudio).play=function() end
    game:GetService("RunService"):UnbindFromRenderStep("GardenCourt")
    factory.prepareCourt()
    local ui=require(S.DisplayPanel)(Instance.new("ScreenGui"),function() end,function() return 1 end,function() end)
    ui.open()
    assert(ui.backdrop.Preferences:FindFirstChild("modelMode2"))
    ui.select("effects",1)
    ui.select("reduce",2)
    assert(factory.light and display.reduce and display.sparse)
    local effects=require(S.GardenFX)
    effects.prepare("Dawn")
    local p=cast.model("Frost",true,1)
    local q=cast.model("Frost",true,2)
    local function visible(model,tag)
        local n=0
        for _,v in ipairs(model:GetDescendants()) do
            if v:IsA("BasePart") and v.Transparency<.99 and v.Size.Magnitude>.041 and v.LocalTransparencyModifier<1 then
                n=n+1
                assert(v.Position.X==v.Position.X and v.Size.X>0)
            end
        end
        assert(n>=4,tag.." incomplete plant with only "..n.." renderable parts")
        return n
    end
    local function basic(m)
        assert(m:GetAttribute("Geometry")=="Basic" and m.IcePod.Transparency<.9 and m.Mouth.Transparency<.9)
        assert(m:FindFirstChild("WinterSilver") and m:FindFirstChild("WinterPlumes") and m:FindFirstChild("GlacierEyes"))
        assert(#m:GetChildren()<70,"excess basic geometry")
    end
    basic(p) basic(q)
    local limit=os.clock()+56
    repeat task.wait(.16) until (factory.noMeshes or cast.winter(1) and factory.simulatedDeny) and cast.ready("Frost") and cast.ready("Torch") and cast.ready("Husk") and effects.ready("Dawn") or os.clock()>limit
    local skin=require(S.GardenSkin)
    if not factory.noMeshes then
    local _,effectsOK=effects.ready("Dawn")
    assert(effectsOK and factory.fxRetries==4,"failed retry on partial FX templates "..tostring(factory.fxRetries))
    print("FROST FX recovery",factory.fxRetries)
    assert(factory.touchRetries==4 and factory.simulatedDeny,"missing injected denies "..tostring(factory.touchRetries))
    assert(p:GetAttribute("Geometry")=="Compact","missing compact rig")
    basic(q)
    local count=0
    for _,states in ipairs({skin.frostCheeks,skin.frostMouth}) do
        for _,row in ipairs(states) do if p:FindFirstChild(row[2]) then count=count+1 end end
    end
    assert(count==8,"unexpected pose count "..count)
    else basic(p) basic(q) print("FROST MOBILE disabled all meshes") end
    local function animate(m,ghost)
        local root=m.PrimaryPart
        local u={snapshot={attack="Spike"},image=true,phase=0,sim=0,fire=1,due=1,frostGhost=ghost,frostFive=true}
        for i=0,50 do
            local t=.74+i*.015
            cast.pose(m,CFrame.new(i/100,0,1)*CFrame.Angles(0,t,0),t,u,false)
            assert(m.PrimaryPart==root and u.frostPort and u.iceHead)
            if m:GetAttribute("Sculpted") then
                for _,states in ipairs({skin.frostCheeks,skin.frostMouth}) do
                    local showing=0
                    for _,pose in ipairs(states) do
                        local a=m:FindFirstChild(pose[2])
                        if a and a.Transparency<.9 then showing=showing+1 end
                    end
                    assert(showing==1,"gap during launch "..i.." "..showing)
                end
            else basic(m) end
            visible(m,"Frost")
            assert((m.FrostCalyx.LocalTransparencyModifier>0)==ghost)
        end
    end
    animate(p,false) animate(q,true)
    print("FROST MOBILE touch",p:GetAttribute("Geometry"),"retry",factory.touchRetries,"basic",#q:GetChildren())
    p:Destroy() q:Destroy()
    local roster={{"Pea",1},{"Pea",2},{"Pea",3},{"Double",1},{"Double",2},{"Double",3},{"Nut",1},{"Melon",1},{"Torch",1},{"Husk",1},{"Frost",2}}
    for i,entry in ipairs(roster) do
        local id,skin=entry[1],entry[2]
        local s=C.startDuel({id,"Frost"},{0,math.pi})
        s.field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit}
        s.phase,s.generation,s.seat="fight",200+i,1
        s.looks={{tier=5,skin=skin,form=1,effects=true},{tier=5,skin=2,form=2,effects=true}}
        local a,b=table.unpack(s.balls)
        a.x,a.y,b.x,b.y=51,80,174,80
        a.vx,a.vy,b.vx,b.vy=0,0,0,0
        a.nextShot,b.nextShot=1.5,1.6
        local root,lo=nil,1e6
        for frame=1,27 do
            if frame==3 or frame==15 then ui.select("modelMode",2) end
            if frame==10 or frame==23 then ui.select("modelMode",1) end
            C.step(s,1/60)
            local t=125+i+s.time
            S.CourtView:SetAttribute("TestNow",t)
            S.PlantEffects:SetAttribute("TestNow",t)
            view.display(s)
            local scene=view.capture(t,false)
            local actor=scene.actors[1]
            local m=actor.model
            if (id=="Pea" or id=="Double") and (frame==11 or frame==25) then
                local gone=actor.body or actor.muzzle
                assert(gone,"missing body for "..id)
                gone:Destroy()
                actor.nextShellCheck=nil
                view.capture(t+.001,false)
                assert(actor.body and actor.body.Parent,"body failed to recover "..id)
            end
            root=root or m.PrimaryPart
            assert(root==m.PrimaryPart,"pivot changed "..id)
            lo=math.min(lo,visible(m,id))
            if id=="Frost" and display.modelMode==2 then basic(m) end
            if id=="Frost" and not factory.noMeshes and display.modelMode==1 then assert(m:GetAttribute("Sculpted")) end
        end
        print("FROST MOBILE",id,skin,"min visible",lo)
        view.display({phase="garden"})
        task.wait()
    end
    -- Keep the UI on Standard, force the actual touch-only preset above.
    -- Third body, aerial mirror, swap and full chill overlap on a real court.
    ui.select("effects",2)
    ui.select("reduce",1)
    assert(not display.sparse and not display.reduce)
    for form=1,2 do
        local s=C.startDuel({"Frost","Pea"},{0,math.pi})
        local a,b=table.unpack(s.balls)
        s.phase,s.generation,s.seat="fight",600+form,1
        s.field={id=99,x=0,y=0,z=0,scale=C.studsPerUnit}
        s.looks={{tier=5,skin=2,form=form,effects=true},{tier=5,skin=1,effects=true}}
        a.x,a.y,b.x,b.y=51,80,174,80
        a.vx,a.vy,b.vx,b.vy=0,0,0,0
        a.nextShot,b.nextShot=.41,math.huge
        math.randomseed(995)
        local seen,high,flow,peakWall,wingFrames,panes={},0,0,0,0,0
        for frame=1,534 do
            if s.time>=3.01 and s.time<3.61 then a.vx,a.vy=44,0
            elseif s.time>=3.61 and s.time<4.41 then a.vx,a.vy=0,41
            else a.vx,a.vy=0,0 end
            if s.time>=7.45 and not a.swapped and a.echo and C.canSwap(a,s.time,b) then assert(C.swap(s,1)) end
            if C.canFrost(a) and s.time>=6.24 then assert(C.special(s,1,0)) end
            a.aim=math.atan2(b.y-a.y,b.x-a.x)
            C.step(s,1/60)
            if frame%2==0 then
                local t=360+form*15+s.time
                S.CourtView:SetAttribute("TestNow",t)
                S.PlantEffects:SetAttribute("TestNow",t)
                view.display(s)
                local current=view.capture(t,false)
                local pool=current.seeds
                assert(pool.light and pool.cap<=237 and pool.flowMax<=96,"touch budget was not applied")
                visible(current.actors[1].model,"active frost")
                local cost=pool.used+pool.n
                if cost>=pool.cap or pool.flowN>=pool.flowMax then
                    peakWall=peakWall+1
                    if peakWall<6 then print("FROST MOBILE peak",form,frame,cost,pool.flowN) end
                end
                high,flow=math.max(high,cost),math.max(flow,pool.flowN)
                local pair,marks=0,0
                local function note(part)
                    if part.Transparency>.986 then return end
                    if factory.noMeshes and part:IsA("Part") and part.Size.Magnitude>1.18 and part.Transparency<.542 then
                        -- An authored pair of UI arrows hovers 4.7 studs
                        -- above the clone. Only that thin HUD stroke is exempt.
                        local arrow=(part.Name=="ArrowShade" or part.Name=="SwapArrow") and part.Position.Y>4.3
                            and part.Size.X<=1.41 and part.Size.Y<.27 and part.Size.Z<.12
                        assert(part.Shape~=Enum.PartType.Wedge and (part.Shape~=Enum.PartType.Block or arrow),"large opaque fallback "..part.Name)
                    end
                    seen[part.Name]=true
                    if part.Name=="CrossingSwan" or part.Name=="IceFlight" or part.Name=="CrownSwan" then
                        assert(part.Transparency>=.438,"opaque swan on touch")
                    end
                    assert(part.Name~="FrozenBeak","solid bill leaked in fallback")
                    if part.Name=="CrossingSwan" then pair=pair+1 end
                    if part.Name=="SwapPane" then marks=marks+1 end
                end
                for _,bin in pairs(pool.meshes) do for j=1,bin.n do note(bin[j]) end end
                for j=1,pool.n do note(pool[j]) end
                if pair==2 then wingFrames=wingFrames+1 end
                if marks==6 then panes=panes+1 end
            end
            if frame%36==0 then task.wait() end
        end
        print("FROST MOBILE flight",form,high,flow,peakWall,wingFrames,panes)
        assert(a.swapped and wingFrames>=8 and panes>=8,"missing dual flight or incomplete mirror")
        for _,k in ipairs({"CrownSwan","CrossingSwan","SwapPane","SwapFlake","HoarCrown","LockFeather","CompressionHeart","RimeTiara"}) do
            assert(seen[k],"missing touch cue "..k)
        end
        assert(peakWall==0,"saturated mobile pool")
        view.display({phase="garden"})
        task.wait()
    end
    if factory.noMeshes then return "PASS V182 all dynamic meshes denied, 11 live plant/skin pairings, switch, recovery and pose checks" end
    return "PASS V182 mobile preset, 8 poses, interrupted actor and projectile bakes, denied outfit, 11 plant/skin combinations, four preference changes per pairing"
end
local ok,msg=xpcall(run,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
game.ReplicatedStorage.FrostResult:FireServer(msg)
]=]
local finished=false
local watch=game:GetService("LogService").MessageOut:Connect(function(message)
    if string.match(message,"^FROST SERVER ") then finished=true end
end)
local answer=test:ExecutePlayModeAsync({})
print("FROST TEST",answer)
if not answer then
    local limit=os.clock()+88
    repeat task.wait(.5) until finished or os.clock()>=limit
end
watch:Disconnect()
