-- Inspect the four main projectile pairs in the Studio client at two camera distances.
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
task.delay(138,function() test:EndTest("TIMEOUT") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=[=[
local callbacks={}
local function wire(b,fn)
    callbacks[b]=fn
    -- The test invokes the real handlers below. A click delivered to the
    -- Studio preview during a timed interval must not restart that interval.
    b.Activated:Connect(function() print("ROOM148 manual input",b.Name) end)
end
]=]..client.Source:gsub("(%w+)%.Activated:Connect%(","wire(%1,").."\n"..[=[
local function testRoom()
    local function press(b)
        assert(callbacks[b],"no action "..b.Name)()
    end
    local function runOne(n,royal)
        assert(phase=="cards" and suit==n and high==royal and aceRow.Visible and not row.Visible,"wrong mode")
        local currentPack=pack
        local seen,hit,mark=false,false,false
        local combatAudio=require(storage.CourtAudio)
        for _,id in ipairs({"aceDeal","aceCut","aceClub","aceDiamond","aceSpade","aceHeart"}) do
            assert(combatAudio.source(id)=="本地","not loaded "..id)
        end
        local heard,cut,reveal=false,false,false
        local slice,slip,chip,cross=false,false,false,false
        local chosen=({"aceClub","aceHeart","aceDiamond","aceSpade"})[n]
        -- Several sounds carry the same name and a cut lasts .112 seconds.
        -- Observe each sound when playback first starts, even on a long frame.
        local notes={}
        local gap,stamp=0,os.clock()
        local play=combatAudio.play
        combatAudio.play=function(ctx,id,...)
            local sound=play(ctx,id,...)
            if id:match("^ace") then
                table.insert(notes,id..":"..tostring(sound and sound.IsPlaying).."@"..math.round(pack.time*100))
            end
            local slot=select(4,...)
            if sound and sound.IsPlaying and sound.IsLoaded then
                if slot=="aceSlip" then slip=true end
                if slot=="aceSplinter" and id==chosen then
                    local from=select(5,...)
                    local expected=({1397,7279,7805,7422})[n]/44100
                    assert(math.abs(from-expected)<.00001,"bad accent range")
                    print("SPLINTER148",outfit,n,expected,sound.TimePosition,sound.PlaybackSpeed)
                    assert(math.abs(sound.TimePosition-expected)<.024,"accent reset to common intro")
                    chip=true
                end
                if id=="aceDeal" then heard=true end
                if id=="aceCut" then cut=true end
                if slot=="aceReveal" and id==chosen then reveal=true end
            end
            return sound
        end
        local deadline=os.clock()+6
        local scene=assert(workspace:FindFirstChild("DuelCourt_"..field.id))
        assert(scene:FindFirstChild("GiltLens",true),"missing outfit")
        assert(pack.looks[1].skin==outfit and swapOutfit.Visible and title.Text:find(outfit==2 and " K" or " A"))
        while pack.time<2.14 do
            gap=math.max(gap,os.clock()-stamp) stamp=os.clock()
            assert(os.clock()<deadline,"time stopped")
            assert(currentPack==pack,"sample restarted during playback")
            if scene:FindFirstChild("AceCard_"..suits[n],true) then seen=true end
            local card=scene:FindFirstChild(outfit==2 and "KingCard" or "RisingAce",true)
            if card then
                assert(duo and card:GetAttribute("Suit")==suits[n] and card:GetAttribute("Royal")==royal,"wrong rising card")
                if card.Transparency<.6 then
                    assert(math.abs(card.Size.X/card.Size.Y-.752/1.108)<.003,"rectangular K + A")
                    hit=true
                end
            end
            if scene:FindFirstChild("CardContact",true) then mark=true end
            local first=scene:FindFirstChild("IncisionTint",true)
            local join=scene:FindFirstChild("ReturnTint",true)
            if first and first.Transparency<.6 and first.Size.Z>1.4 then slice=true end
            if join and join.Transparency<.52 then cross=true end
            local a=scene:FindFirstChild("Cue_aceDeal",true)
            local b=scene:FindFirstChild("Cue_aceCut",true)
            local c=scene:FindFirstChild("Cue_"..chosen,true)
            if a and a.IsPlaying then heard=true end
            if b and b.IsPlaying then cut=true end
            if c and c.IsPlaying then reveal=true end
            run.Heartbeat:Wait()
        end
        combatAudio.play=play
        print("SOUND148",outfit,n,seen,hit,mark,gap,table.concat(notes,","),pack.balls[2].hp)
        assert(slice and cross==duo and slip and chip,"slash layers "..tostring(slice).." "..tostring(cross).." "..tostring(slip).." "..tostring(chip))
        assert(heard and cut and reveal==duo,"sound "..n.." "..tostring(heard).." "..tostring(cut).." "..tostring(reveal))
        assert(seen and mark and hit==duo,"incorrect shot, mark or exit "..n.." "..tostring(seen).." "..tostring(mark).." "..tostring(hit))
        assert(pack.shotId==2 and pack.balls[2].hp<pack.balls[2].maxHP,"missing attack")
        print("ROOM148",suits[n],high,pack.balls[2].hp)
    end
    local function checkChain()
        assert(chain and duo and not finishing and chainButton.Visible and title.Text:find("连续命中"),"default chain")
        local deadline=os.clock()+9
        local scene=assert(workspace:FindFirstChild("DuelCourt_"..field.id))
        local old,active,endAt=nil,nil,nil
        local starts,ends,gaps=0,0,0
        local graphs={}
        local wire=scene.DescendantAdded:Connect(function(obj)
            if obj.Name=="CardContact" or obj.Name=="DoubleReveal" then
                if old and old.Parent then graphs.overlap=true end
                if obj.Name=="CardContact" then
                    if ends>0 and endAt and pack.time-endAt>.035 then gaps+=1 end
                    starts+=1
                else
                    ends+=1
                    obj.Destroying:Once(function() endAt=pack.time end)
                end
                old=obj
            end
        end)
        while pack.time<4.69 do
            assert(os.clock()<deadline,"chain timeout")
            if old and old.Name=="DoubleReveal" and old.Parent then
                local p=old:FindFirstChild(outfit==2 and "KingCard" or "RisingAce")
                if p and p.Transparency<.4 then graphs[ends]=true end
            end
            run.Heartbeat:Wait()
        end
        wire:Disconnect()
        print("CHAIN148",outfit,starts,ends,gaps,pack.shotId,graphs.overlap)
        assert(starts==4 and ends==4 and gaps==3 and pack.shotId==8 and not graphs.overlap,"chain order")
        for i=1,4 do assert(graphs[i],"skipped reveal "..i) end
        assert(not scene:FindFirstChild("DoubleReveal",true) and not scene:FindFirstChild("CardContact",true),"stale chain")
    end
    local function checkUltimate()
        assert(ultimate and not chain and not finishing and ultimateButton.Visible and title.Text:find("完整大招"))
        local deadline=os.clock()+10
        local seen={}
        while pack.time<4.35 do
            assert(os.clock()<deadline,"ultimate preview timeout")
            local world=assert(workspace:FindFirstChild("DuelCourt_"..field.id))
            for _,label in ipairs({"OpeningSeal","WingCard","Airstrike_ice","Airstrike_blast","Strike_ice","Strike_blast","DiamondLock","ShatteredIce","SuitPrint","SkyRibbon","SealCard","GlassGuard","AceCard_blue","AceCard_ice"}) do
                if not seen[label] and world:FindFirstChild(label,true) then seen[label]=true end
            end
            run.Heartbeat:Wait()
        end
        local missing={}
        for _,label in ipairs({"OpeningSeal","WingCard","Airstrike_ice","Airstrike_blast","Strike_ice","Strike_blast","DiamondLock","ShatteredIce","SuitPrint","SkyRibbon","SealCard","GlassGuard","AceCard_blue","AceCard_ice"}) do
            if not seen[label] then table.insert(missing,label) end
        end
        print("OPENFRAME148",outfit,pack.shotId,pack.balls[2].hp,table.concat(missing,","))
        assert(#missing==0 and pack.shotId==2,"missing skill visuals "..table.concat(missing,","))
    end
    assert(outfit==3 and high and suit==1,"default silver")
    checkUltimate()
    press(swapOutfit)
    checkUltimate()
    press(ultimateButton)
    checkChain()
    press(swapOutfit)
    checkChain()
    press(swapOutfit)
    press(chainButton)
    assert(not chain and duo and not finishing)
    press(strikes)
    assert(not duo and not finishing,"single playback")
    runOne(1,true)
    press(strikes)
    assert(duo and suit==1)
    runOne(1,true)
    local untilTime=os.clock()+4
    repeat run.Heartbeat:Wait() until suit==2 or os.clock()>untilTime
    assert(suit==2,"no cycle")
    press(loop)
    assert(not rotate)
    runOne(2,true)
    for j=3,4 do
        press(tabs[j])
        runOne(j,true)
    end
    press(strikes)
    assert(not duo)
    runOne(4,true)
    press(strikes)
    assert(duo)
    press(mode)
    assert(not close)
    press(rank)
    runOne(4,false)
    press(mode)
    press(again)
    runOne(4,false)
    press(rank)
    press(swapOutfit)
    assert(outfit==3 and not finishing and high and suit==4)
    for j=1,4 do
        press(tabs[j])
        assert(title.Text:find(cards.lightLabels[j]),"A label")
        runOne(j,true)
    end
    press(rank)
    runOne(4,false)
    press(strikes)
    runOne(4,false)
    press(strikes)
    press(rank)
    press(finishButton)
    assert(finishing and duo and high and suit==4,"finisher toggle")
    for _,costume in ipairs({3,2}) do
    if outfit~=costume then press(swapOutfit) end
    assert(finishing and outfit==costume and high)
    for i=1,4 do
        press(tabs[i])
        local deadline=os.clock()+6
        local scene=assert(workspace:FindFirstChild("DuelCourt_"..field.id))
        while not pack.result do
            assert(os.clock()<deadline,"finish did not trigger")
            assert(not scene:FindFirstChild("AceFinale",true),"premature")
            run.Heartbeat:Wait()
        end
        assert(pack.shotId==2 and pack.result==1 and pack.phase=="result","wrong winner")
        local orb,hit,column,dissolved=false,false,false,false
        local first,second,live=false,false,false
        local watched,removed
        local at=assert(pack.showAt,"missing start "..suits[i])
        while workspace:GetServerTimeNow()<at+2.29 do
            local q=scene:FindFirstChild("AceFinale",true)
            local age=workspace:GetServerTimeNow()-at
            if q then
                if not watched then
                    watched=q
                    q.Destroying:Once(function() removed=workspace:GetServerTimeNow()-at end)
                end
                assert(q:GetAttribute("Suit")==suits[i] and q:GetAttribute("Royal"),"finishing suit mismatch")
                assert(q:GetAttribute("Rank")== (outfit==2 and "K" or "A") and q.StarArc and q.Spiral,"wrong finale")
                local cloak=scene:FindFirstChild(outfit==2 and "CrimsonCape" or "PearlCape",true)
                if cloak and cloak:GetAttribute("ClothLive") then live=true end
                if age>.713 and age<1.376 then
                    for _,p in ipairs(q:GetChildren()) do
                        if p.Name=="PiercingStroke" and p.Transparency<.45 and p.Size.Z>2 then
                            if age<1.03 then first=true else second=true end
                        end
                    end
                end
                if age>.628 and age<1.04 then
                    local master=q:FindFirstChild(outfit==2 and "RoyalStrike" or "SkyAce")
                    assert(master and not title.Visible and not scene:FindFirstChild("KingCard",true) and not scene:FindFirstChild("RisingAce",true),"duplicate card/title")
                    local count=0
                    for _,p in ipairs(q:GetChildren()) do
                        if p.Name=="OrbitCard" and p.Transparency<.51 then count+=1 end
                    end
                    orb=orb or count==(outfit==2 and 12 or 10) and master.Transparency<.17 and q.UpperSeal.Silk.Enabled
                elseif age>1.37 and age<1.54 then
                    local silk=q.ImpactSilk.LightLayers
                    hit=hit or q.FourPointStar.FourPointStarLight.Enabled and q.Refraction.Silk.Enabled
                        and silk.Enabled and silk.FineEdge.ImageTransparency<.8 and silk.StarRim.ZIndex<silk.StarHeart.ZIndex
                elseif age>1.61 and age<1.8 then
                    column=column or q.Zenith.Transparency<.73 and q:FindFirstChild(outfit==2 and "Crown" or "SilverWing")~=nil
                end
            elseif age>2.18 then dissolved=true end
            run.Heartbeat:Wait()
        end
        if not removed then run.Heartbeat:Wait() end
        assert(watched and not watched.Parent and removed and removed>=2.156 and removed<2.49,"unexpected release time "..tostring(removed))
        dissolved=removed~=nil
        assert(pack.showAt==at,"unexpected replay "..suits[i])
        assert(not scene:FindFirstChild("AceFinale",true),"effects not released before close-up")
        print("FINALE148",outfit,suits[i],orb,hit,column,dissolved)
        print("CUT148",outfit,suits[i],first,second,live,removed)
        assert(first and second and live,"no pass or live cape")
        assert(orb and hit and column and dissolved,"incomplete closing trick "..suits[i])
    end
    end
    press(finishButton)
    assert(not finishing and duo,"return from finisher")
    press(rank)
    press(showcase)
    run.Heartbeat:Wait()
    assert(phase=="intro" and row.Visible and not aceRow.Visible and not swapOutfit.Visible,"missing original gallery")
    press(showcase)
    press(rank)
    press(tabs[1])
    runOne(1,true)
    return "PASS V148 white and black full ultimates, two 4-pair chains with six clean transitions, verified six audio layers and per-suit offsets, default single and layered suit sound, crossing cuts only on pair, close-up and court views, four suits, six live sounds, single and pair, classic and royal, both looks, one master, three orbits, two cutting passes, live capes and layered flash, eight real two-hit finishes, replay, hold, auto and original gallery"
end
local ok,msg=xpcall(testRoom,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("ROOM148",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(112) end
print("DONE")
