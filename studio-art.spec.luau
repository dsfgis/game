-- Verify Studio's interpretation of the exported material tokens and sunlight.
local light=game:GetService("Lighting")
print("SUN",light.TimeOfDay,light.Brightness,light.GlobalShadows,light.OutdoorAmbient)
assert(math.abs(light.ClockTime-10)<.01 and light.GlobalShadows,"sun position")
assert(light.OutdoorAmbient.B>light.OutdoorAmbient.R and light.ColorShift_Top.R>light.ColorShift_Top.B)
local sky=assert(light:FindFirstChild("MorningSky"))
assert(sky:IsA("Atmosphere") and sky.Haze<.5 and sky.Density<.18)
assert(math.abs(light.OutdoorAmbient.R-.64)<.006 and light.Ambient.B>.55,"missing sky fill")
local rays,grade=light.Sunbeams,light.Spring
print("LIGHT62",light.ShadowSoftness,rays.Intensity,sky.Glare,grade.Contrast,grade.Saturation)
assert(math.abs(rays.Intensity-.003)<.001 and math.abs(sky.Glare-.004)<.001,"glare")
assert(math.abs(grade.Contrast-.010)<.001 and math.abs(grade.Saturation-.043)<.001,"grade")
assert(math.abs(light.ShadowSoftness-.95)<.001,"shadow softness")
assert(grade.Brightness==0 and light.ExposureCompensation<=0,"no brightening grade")
assert(light.OutdoorAmbient.R<.70 and light.OutdoorAmbient.G<.76 and light.OutdoorAmbient.B<.80,"added fill")
-- Keep V96's turf reference fixed when the shooter swatch changes.
local refH,refS,refV=Color3.fromRGB(143,233,46):ToHSV()
local maxHue=0
local petals,leaves=0,0
local spring={CutGrass=0,SpringBlade=0,Primrose=0,SpringHeart=0}
local crowns={}
for _,p in ipairs(workspace.Garden:GetChildren()) do
    if p.Name=="LeafCloud" then table.insert(crowns,p) end
end
local finishes={
    LawnCheck={Enum.Material.Grass,540},
    DeckPlank={Enum.Material.Wood,140},
    PavingStone={Enum.Material.Concrete,160},
    BoardPin={Enum.Material.Metal,140},
    CornerRim={Enum.Material.Plastic,40},
}
local stone={'e5dec1','efe8cc','ede5ce','f2ebd1','ece2c7','e7e0ca'}
local courtStone={'dcd5b9','e6dfc4','e4dcc6','e9e2c9','e3d9bf','ded7c2'}
local paths={SidePaint=40,GardenInset=40,PavingStone=160,WalkTile=14,WhiteFlagstone=254}
local asphalt={NorthboundLane="8392a7",SouthboundLane="8392a7",WestboundLane="8b97ad",
    EastboundLane="8b97ad",CrossStop="8b97ad",CrossEnd="8b97ad"}
local margins={PathSlab=380,PathJoint=320,VergeLeaf=840,VergeBlade=420,BorderLeaf=240,BoxPetal=360}
local counts={}
for _,part in ipairs(workspace.Garden:GetChildren()) do
    if margins[part.Name] then
        margins[part.Name]-=1
        assert(part.Anchored and not part.CanCollide and not part.CanTouch and not part.CanQuery and not part.CastShadow,part.Name)
        if part.Name=="PathSlab" then assert(part.Material==Enum.Material.Concrete and table.find(courtStone,part.Color:ToHex():lower())) end
    end
    if paths[part.Name] then
        local outside=part.Name=="WalkTile" or part.Name=="WhiteFlagstone"
        assert(table.find(outside and stone or courtStone,part.Color:ToHex():lower()),"path colour "..part.Name)
        paths[part.Name]-=1
    elseif asphalt[part.Name] then
        assert(part.Color:ToHex():lower()==asphalt[part.Name],"road colour "..part.Name)
    end
    if part.Name=="MorningPetal" or part.Name=="SunLeaf" then
        assert(not part.CanCollide and not part.CanQuery and not part.CanTouch)
        assert(part:FindFirstChildOfClass("SpecialMesh").MeshType==Enum.MeshType.Sphere)
        if part.Name=="MorningPetal" then
            assert(not part.CastShadow and part.Transparency==1)
            petals+=1
        else
            assert(not part.CastShadow)
            local attached=false
            for _,crown in ipairs(crowns) do
                local offset=crown.CFrame:PointToObjectSpace(part.Position)
                local half=crown.Size*.5
                if math.abs(offset.X)<half.X and math.abs(offset.Y)<half.Y and math.abs(offset.Z)<half.Z then
                    attached=true
                    break
                end
            end
            assert(attached,"floating leaf")
            leaves+=1
        end
    end
    if part.Name=="LawnCheck" then
        local h,s,v=part.Color:ToHSV()
        maxHue=math.max(maxHue,360*math.abs(h-refH))
        assert(v<refV and v<.79 and s<refS and s>.53 and part.Reflectance==0,"turf colour separation")
        assert(not part:FindFirstChildWhichIsA("Light"),"lit turf")
    end
    if spring[part.Name] then
        assert(not part.CanTouch and not part.CanCollide and not part.CanQuery and not part.CastShadow)
        assert(math.abs(math.abs(part.Position.Z)-96)>9,"centre not clear")
        spring[part.Name]+=1
    end
    if part.Name=="Picket" or part.Name=="PicketTip" then assert(not part.CastShadow,"fence stripe") end
    local finish=finishes[part.Name]
    if finish then
        counts[part.Name]=(counts[part.Name] or 0)+1
        assert(part.Material==finish[1] and not part.CanCollide,part.Name.." "..tostring(part.Material))
    end
end
for name,finish in pairs(finishes) do assert(counts[name]==finish[2],name) end
for name,remaining in pairs(margins) do assert(remaining==0,name.." count "..remaining) end
for name,remaining in pairs(paths) do assert(remaining==0,"path count "..name.." "..remaining) end
assert(petals==40 and leaves>0)
assert(spring.CutGrass==320 and spring.SpringBlade==160 and spring.Primrose==80 and spring.SpringHeart==40)
print("SPRINGCHECK PASS",spring.CutGrass,spring.SpringBlade,spring.Primrose,spring.SpringHeart)
assert(maxHue>17 and maxHue<20,"lime centre and cooler rim")
local deep,centre=0,0
for _,p in ipairs(workspace.Garden:GetChildren()) do
    if p.Name=="LawnCheck" then
        local h=p.Color:ToHSV()
        if math.abs(h-refH)*360<7 then centre+=1 end
        if math.abs(h-refH)*360>14 then deep+=1 end
    end
end
assert(deep>=40 and centre>=50,"missing two-tone grass")
print("GRASSCHECK PASS",360*refH,maxHue,grade.Brightness,light.ExposureCompensation)
print("MORNING",sky.Haze,sky.Density,petals,leaves)
local plants=game.ReplicatedStorage.DuelPlants
for id,swatch in pairs({Pea="91d94b",PeaCap="91d94b",Double="60c94e",Nut="e9ab5e"}) do
    local part=plants[id]:FindFirstChild(id=="Nut" and "Shell" or "Head")
    assert(part.Color:ToHex():lower()==swatch,id.." fallback colour")
end
print("CourtArtCheck PASS 380 flagstones, 420 tufts, 120 flowers, limestone paths, blue-grey roads, morning, 10 courts, 1020 finishes and 4 fallback palettes")
print("DONE")
