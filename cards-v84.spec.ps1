# V63 is the original surface baseline for the colour seam regression.
# highlands.spec.ps1 separately verifies V84 still uses V65's art.
param([string]$Lua='fengari.cmd')
$ErrorActionPreference='Stop'
$ref=[xml](Get-Content -LiteralPath (Join-Path $PSScriptRoot 'PlantDuel-Highlands-V63.rbxlx') -Raw)
$new=[xml](Get-Content -LiteralPath (Join-Path $PSScriptRoot 'PlantDuel-Highlands-V84.rbxlx') -Raw)
$code=@()
foreach($module in 'PlantShape','MelonSkin'){
    $q="//Item[Properties/string='$module']/Properties/ProtectedString"
    $code+=('local old'+$module+'=(function()'+"`n"+$ref.SelectSingleNode($q).InnerText+"`nend)()")
    $code+=('local new'+$module+'=(function()'+"`n"+$new.SelectSingleNode($q).InnerText+"`nend)()")
}
$code+=@"
local function same(a,b,part)
    if type(a)~="table" then assert(a==b,part) return end
    assert(type(b)=="table",part)
    for k,v in pairs(a) do same(v,b[k],part) end
    for k in pairs(b) do assert(a[k]~=nil,part) end
end
for _,id in ipairs({"Pea","Double","Nut","PeaCap"}) do
    same(oldPlantShape.build(id),newPlantShape.build(id),id)
    print("PASS original card mesh, tint and binding "..id)
end
for _,id in ipairs({"Rind","Striped","Crescent","Basket","Coil","Shard"}) do
    same(oldMelonSkin(id),newMelonSkin(id),id)
    print("PASS original melon surface "..id)
end
local maxShift=0
local function geometry(old,new,id)
    assert(#old.points==#new.points,id.." point count")
    same(old.faces,new.faces,id.." triangles")
    for i,v in ipairs(new.points) do
        for k=1,3 do
            -- The same products can be grouped differently in the paint pass.
            local delta=math.abs(v[k]-old.points[i][k])
            assert(delta<1e-12,id.." position "..i.." delta "..delta)
            maxShift=math.max(maxShift,delta)
        end
        if v[5] then assert(math.abs(v[5]^2+v[6]^2+v[7]^2-1)<.0001,id.." normal") end
    end
end
local function collar(before,after,kind)
    same(after.Pod.tint,after.Bell.tint,kind)
    local function difference(a,b)
        local sum=0
        for _,m in ipairs({1,256,65536}) do
            sum=sum+math.abs(math.floor(a/m)%256-math.floor(b/m)%256)
        end
        return sum/3
    end
    local count,was,now=0,0,0
    for j,v in ipairs(after.Bell.points) do
        if v[5] and v[1]>.62 and v[1]<.99 then
            local closest,d=nil,.115^2
            for i,p in ipairs(after.Pod.points) do
                if math.abs(p[1]-v[1])<.115 then
                    local dist=(p[1]-v[1])^2+(p[2]-v[2])^2+(p[3]-v[3])^2
                    if dist<d then closest,d=i,dist end
                end
            end
            if closest then
                count=count+1
                was=was+difference(before.Bell.points[j][4],before.Pod.points[closest][4])
                now=now+difference(v[4],after.Pod.points[closest][4])
            end
        end
    end
    local result=string.format("%s collar pairs=%d mean raw RGB channel difference %.2f -> %.2f",kind,count,was/count,now/count)
    assert(count>0 and now<was,result)
    print("PASS "..result)
end
for _,kind in ipairs({"Pea","Double","Nut"}) do
    for stage=0,(kind=="Nut" and 4 or 1) do
        local old,new=oldPlantShape.build(kind,stage,true),newPlantShape.build(kind,stage,true)
        for id,b in pairs(old) do geometry(b,new[id],kind.."/"..id) end
        if new.Pod and stage==0 then collar(old,new,kind) end
    end
end
for _,id in ipairs({"Rind","Bloom","Striped","Crescent","Basket","Coil","Blade","Shard"}) do
    geometry(oldMelonSkin(id,true),newMelonSkin(id,true),id)
end
print(string.format("PASS court positions, triangles and unit normals, max axis delta %.3g",maxShift))
"@
$result=($code -join "`n") | & $Lua - 2>&1
if($LASTEXITCODE -ne 0 -or @($result -match '^PASS').Count -ne 13 -or @($result -notmatch '^PASS').Count){throw "Card comparison failed $result"}
$result
foreach($name in 'PlantDuel-V84-Practice.rbxlx','PlantDuel-V84-Showcase.rbxlx'){
    $doc=[xml](Get-Content -LiteralPath (Join-Path $PSScriptRoot $name) -Raw)
    foreach($module in 'Harvest','SunLeague','GardenBot','GardenUI','Coconut','Dragon','GardenSkin','GardenCast','GardenFX','PlantModels','PlantShape','PlantFace','PlantMotion','PlantEffects','PlantWear','MelonSkin','MelonRig','Melon','PlantShow','ShowTiming','ShowEffects','Combat','CourtView','DuelHud','CourtAudio'){
        $q="//Item[Properties/string='$module']/Properties/ProtectedString"
        $m=$doc.SelectSingleNode($q)
        if(!$m -or $m.InnerText -cne $new.SelectSingleNode($q).InnerText){throw "Module mismatch $name $module"}
    }
    if($name -like '*-Practice.rbxlx'){
        $q="//Item[Properties/string='DuelClient']/Properties/ProtectedString"
        if($doc.SelectSingleNode($q).InnerText -cne $new.SelectSingleNode($q).InnerText){throw 'Practice input mismatch'}
        Write-Output 'PASS practice and formal have the same DuelClient'
    }
    Write-Output "PASS 25 shared modules in $name"
}
