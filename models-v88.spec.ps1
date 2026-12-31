# Compare the three places independently, including the practice and showcase entry points.
param([switch]$BaselineOnly)
$ErrorActionPreference='Stop'
$record=Get-Content (Join-Path $PSScriptRoot 'V87-tests.md') -Raw
$allowed='PlantModels','PlantShape','MelonSkin','MelonRig','GardenSkin','GardenCast'
foreach($name in 'PlantDuel-Highlands-V87.rbxlx','PlantDuel-V87-Practice.rbxlx','PlantDuel-V87-Showcase.rbxlx'){
    $old=Join-Path $PSScriptRoot $name
    $new=Join-Path $PSScriptRoot $name.Replace('V87','V88')
    $hash=(Get-FileHash -LiteralPath $old).Hash
    if(!$record.Contains("| $name | $hash |")){throw "V87 release changed: $name"}
    if($BaselineOnly) {
        if((Get-FileHash -LiteralPath $new).Hash -ne $hash){throw "Different baseline: $new"}
        Write-Output "PASS baseline $name $hash"
        continue
    }
    $a=[xml][IO.File]::ReadAllText($old)
    $b=[xml][IO.File]::ReadAllText($new)
    foreach($module in $allowed) {
        $xpath="//Item[@class='ModuleScript' and Properties/string='$module']/Properties/ProtectedString"
        $original=$a.SelectSingleNode($xpath)
        $updated=$b.SelectSingleNode($xpath)
        $src=[IO.File]::ReadAllText((Join-Path $PSScriptRoot "src/$module.luau")).Replace("`r`n","`n")
        if($updated.InnerText -cne $src){throw "Outdated $module in $new"}
        $updated.InnerText=$original.InnerText
    }
    if($a.OuterXml -cne $b.OuterXml){throw "Change outside plant rendering in $new"}
    Write-Output "PASS $new and original $hash"
}
