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
    b.Activated:Connect(fn)
end
]=]..client.Source:gsub("(%w+)%.Activated:Connect%(","wire(%1,").."\n"..[=[
local function testRoom()
    local function press(b)
        assert(callbacks[b],"no action "..b.Name)()
    end
    local function runOne(n,royal)
        assert(phase=="cards" and suit==n and high==royal and aceRow.Visible and not row.Visible,"wrong mode")
        local seen,hit,mark=false,false,false
        local combatAudio=require(storage.CourtAudio)
        for _,id in ipairs({"aceDeal","aceCut","aceClub","aceDiamond","aceSpade","aceHeart"}) do
            assert(combatAudio.source(id)=="本地","not loaded "..id)
        end
        local heard,cut,reveal=false,false,false
        local chosen=({"aceClub","aceHeart","aceDiamond","aceSpade"})[n]
        local deadline=os.clock()+6
        local scene=assert(workspace:FindFirstChild("DuelCourt_"..field.id))
        assert(scene:FindFirstChild("GiltLens",true),"missing outfit")
        assert(pack.looks[1].skin==outfit and swapOutfit.Visible and title.Text:find(outfit==2 and " K" or " A"))
        while pack.time<2.14 do
            assert(os.clock()<deadline,"time stopped")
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
            local a=scene:FindFirstChild("Cue_aceDeal",true)
            local b=scene:FindFirstChild("Cue_aceCut",true)
            local c=scene:FindFirstChild("Cue_"..chosen,true)
            if a and a.IsPlaying then heard=true end
            if b and b.IsPlaying then cut=true end
            if c and c.IsPlaying then reveal=true end
            run.Heartbeat:Wait()
        end
        assert(heard and cut and reveal==duo,"sound "..n.." "..tostring(heard).." "..tostring(cut).." "..tostring(reveal))
        assert(seen and mark and hit==duo,"incorrect shot, mark or exit "..n.." "..tostring(seen).." "..tostring(mark).." "..tostring(hit))
        assert(pack.shotId==2 and pack.balls[2].hp<pack.balls[2].maxHP,"missing attack")
        print("ROOM144",suits[n],high,pack.balls[2].hp)
    end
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
        local at=assert(pack.showAt,"missing start "..suits[i])
        while workspace:GetServerTimeNow()<at+2.29 do
            local q=scene:FindFirstChild("AceFinale",true)
            local age=workspace:GetServerTimeNow()-at
            if q then
                assert(q:GetAttribute("Suit")==suits[i] and q:GetAttribute("Royal"),"finishing suit mismatch")
                assert(q:GetAttribute("Rank")== (outfit==2 and "K" or "A") and q.StarArc and q.Spiral,"wrong finale")
                if age>.68 and age<1.04 then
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
        assert(pack.showAt==at,"unexpected replay "..suits[i])
        assert(not scene:FindFirstChild("AceFinale",true),"effects not released before close-up")
        print("FINALE144",outfit,suits[i],orb,hit,column,dissolved)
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
    return "PASS V144 close-up and court views, four suits, six live sounds, single and pair, classic and royal, both looks, one master, three orbits and layered flash, eight real two-hit finishes, replay, hold, auto and original gallery"
end
local ok,msg=xpcall(testRoom,debug.traceback)
if not ok then msg="CLIENT ERROR "..tostring(msg) end
print("ROOM144",msg)
storage.SquadResult:FireServer(msg)
]=]
local result=test:ExecutePlayModeAsync({})
print("SQUAD RESULT",result)
if result==nil then task.wait(94) end
print("DONE")
