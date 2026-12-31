-- Run in an empty Studio test session with the optional mesh bake unavailable.
local storage=game.ReplicatedStorage
local factory=storage.PlantModels:Clone()
factory.Name="PeaLegacyFactory"
factory.Source=factory.Source:gsub("task%.spawn%(function%(%)","local skip=function(_) end skip(function()")
factory.Parent=storage
local models=require(factory)
local five=require(storage.PeaFive)
assert(not models.courtReady("Pea"))
for _,court in ipairs({true,false}) do
    local sample=models.clone("Pea",court,2)
    sample.PrimaryPart=assert(sample:FindFirstChild("Root"))
    if court then sample:ScaleTo(require(storage.Combat).visualScale) end
    assert(sample.CapDome and sample.HatBill)
    assert(sample.CrownLeaf and sample.Curl and sample.CurlTip and sample.CrownLeaf.Position.X<-.7)
    assert(sample.CrownLeaf.Color.G>sample.CrownLeaf.Color.R)
    local root=Instance.new("Folder")
    local actor={root=root,model=sample,groups={Head=sample},fifth=five,squad={fx=true},life=1}
    five.uniform(actor,1)
    assert(root.FieldHelmet.WhiteStar)
    for _,name in ipairs({"CrownLeaf","Curl","CurlTip","CapDome","HatBill","CapBadge","HatLining"}) do
        assert(sample[name].LocalTransparencyModifier==1,name)
    end
    actor.squad=nil
    five.uniform(actor,2)
    assert(not root:FindFirstChild("FieldHelmet"))
    for _,name in ipairs({"CrownLeaf","Curl","CurlTip","CapDome","HatBill","CapBadge","HatLining"}) do
        assert(sample[name].LocalTransparencyModifier==0,name)
    end
    local plain=models.clone("Pea",court,1)
    assert(not plain:FindFirstChild("CapDome") and plain.CrownLeaf)
    local original=storage.DuelPlants.PeaCap
    assert(original.CrownLeaf and not original:FindFirstChild("CapDome"))
    root:Destroy()
    plain:Destroy()
    sample:Destroy()
end
factory:Destroy()
print("FALLBACK128 PASS card and court, crest, cap, helmet, restored original and unchanged templates")
