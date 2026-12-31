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
-- Run this probe in a local editable copy. No PlaySolo or asset upload.
local function probe()
    local C=require(store.Combat)
    local display=require(store.DisplaySettings)
    local cast=require(store.GardenCast)
    local audio=require(store.CourtAudio)
    local card=cast.model("FirePea",true)
    local deadline=os.clock()+48
    repeat task.wait(.12) until cast.ready("FirePea") or os.clock()>deadline
    local loaded,fine=cast.ready("FirePea")
    print("SOLAR Geometry",loaded,fine,card:GetAttribute("Geometry"))
    assert(loaded and card:FindFirstChild("Hearth6"),"No crown")
    local shapes={IcePod=true,SolarIcePod=true,SolarIceBreathe=true,SolarIceBreath=true,SolarIceRoundFace=true,
        SolarIceFull=true,SolarIceFill=true,SolarIceCheeks=true}
    local minNeck,maxNeck,neckCount=math.huge,0,0
    local function checkFace(unit,label)
        local stem=unit:FindFirstChild("SolarMintStem")
        if stem and unit:GetAttribute("Sculpted") then
            local d=stem.Size.Y
            minNeck,maxNeck=math.min(minNeck,d),math.max(maxNeck,d)
            neckCount+=1
            assert(d>1.429 and d<2.024, "Calxy displaced at "..tostring(label).." "..d)
        end
        local faces=0
        for _,part in ipairs(unit:GetChildren()) do
            if shapes[part.Name] and part.Transparency<.99 and part.LocalTransparencyModifier<.99 then
                assert(part.Size.X>.1 and part.Size.Y>.1 and part.Size.Z>.1,"invalid head transform")
                faces=faces+1
            end
        end
        assert(faces==1,"expected one head, got "..faces.." at "..label)
    end
    local function checkCharge(card,tag)
        local u={snapshot={vx=0,vy=0,fireSince=0,fireStage=3},light={},phase=2}
        for j=0,102 do
            u.sim=j/30
            if j>=91 then u.snapshot.fireSince=nil u.fire=7+91/30 end
            cast.pose(card,CFrame.new(),7+u.sim,u)
            checkFace(card,tag..j)
            if tag=="full" and j>=math.ceil(30*C.firePea.hold[3]) and j<91 then
                assert(card.SolarIceCheeks.Transparency<.01,"full cheek lost at "..j)
                assert(card.SolarGlacierEyes.Transparency<.1 and card.SolarGlacierEyeR.Transparency<.1,"eyes shut before release")
            end
        end
        print("SOLAR 103 poses through 3 second hold and release",tag)
    end
    checkCharge(card,fine and "full" or "basic")
    if fine then
        display.modelMode=2
        cast.pose(card,CFrame.new(),4)
        assert(card:FindFirstChild("Hearth1") and not card:GetAttribute("Sculpted"))
        checkCharge(card,"basic")
        display.modelMode=1
        cast.pose(card,CFrame.new(),5)
        assert(card:GetAttribute("Sculpted") and card:FindFirstChild("SolarIcePod"),"restore")
        checkCharge(card,"restored")
    end
    print("SOLAR neck samples",neckCount,"range",minNeck,maxNeck)
    card:Destroy()
    local takes={"sunDraw","sunLatch","sunFire1","sunFire2","sunFire3","sunRush","sunFlight","sunBank1","sunBank2","sunBank3","sunHit1","sunHit2","sunHit3","sunBreach","sunSalvo","sunSeal","sunSpring1","sunSpring2","sunSpring3","sunStep","sunHold","sunPyre","sunGraze","sunGuard","sunBrake"}
    local n=0
    local timeout=os.clock()+12
    for i,id in ipairs(takes) do
        while audio.source(id)=="加载中" and os.clock()<timeout do task.wait(.07) end
        if audio.source(id)=="本地" then n+=1 else print("SOLAR missing",id,audio.source(id)) end
    end
    print("SOLAR loaded",n,"local sources")
    assert(n==25 and fine,"check mesh and sound loading")
end
local ok,err=xpcall(probe,debug.traceback)
if ok then print("SOLAR TEST PASS actual mesh, fallback, charge, restoration, 25 sources")
else print("SOLAR TEST ERROR "..tostring(err)) end
