# Compare the three places independently, including the practice and showcase entry points.
param([switch]$BaselineOnly,[string[]]$Places=@())
$ErrorActionPreference='Stop'
$record=Get-Content (Join-Path $PSScriptRoot 'V90-models.md') -Raw
$allowed='PlantShape','PlantFace','MelonSkin','MelonRig','GardenSkin','GardenCast','PlantEffects'

foreach($name in 'PlantDuel-Highlands-V90.rbxlx','PlantDuel-V90-Practice.rbxlx','PlantDuel-V90-Showcase.rbxlx'){
    $old=Join-Path $PSScriptRoot $name
    $new=Join-Path $PSScriptRoot $name.Replace('V90','V91')
    if ($Places.Count -and $new -notin $Places){continue}
    $hash=(Get-FileHash -LiteralPath $old).Hash
    if(!$record.Contains("| $name | $hash |")){throw "V90 release changed: $name"}
    if($BaselineOnly) {
        if((Get-FileHash -LiteralPath $new).Hash -ne $hash){throw "Different baseline: $new"}
        Write-Output "PASS baseline $name $hash"
        continue
    }
    $a=[xml][IO.File]::ReadAllText($old)
    $b=[xml][IO.File]::ReadAllText($new)
    foreach($module in $allowed) {
        $class='ModuleScript'
        $file=$module
        $xpath="//Item[@class='$class' and Properties/string='$module']/Properties/ProtectedString"
        $original=$a.SelectSingleNode($xpath)
        $updated=$b.SelectSingleNode($xpath)
        $src=[IO.File]::ReadAllText((Join-Path $PSScriptRoot "src/$file.luau")).Replace("`r`n","`n")
        if($updated.InnerText -cne $src){throw "Outdated $module in $new"}
        $updated.InnerText=$original.InnerText
    }
    if($a.OuterXml -cne $b.OuterXml){throw "Change outside V91 art in $new"}
    Write-Output "PASS $new and original $hash"
}
