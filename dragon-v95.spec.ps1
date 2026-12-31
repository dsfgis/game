# Compare the three places independently, including the practice and showcase entry points.
param([switch]$BaselineOnly,[string[]]$Places=@())
$ErrorActionPreference='Stop'
$record=Get-Content (Join-Path $PSScriptRoot 'V94-coconut.md') -Raw
$allowed='Dragon','GardenSkin','GardenCast','GardenFX','JuiceEffects','ImpactFeedback','PlantEffects'

foreach($name in 'PlantDuel-Highlands-V94.rbxlx','PlantDuel-V94-Practice.rbxlx','PlantDuel-V94-Showcase.rbxlx'){
    $old=Join-Path $PSScriptRoot $name
    $new=Join-Path $PSScriptRoot $name.Replace('V94','V95')
    if ($Places.Count -and $new -notin $Places){continue}
    $hash=(Get-FileHash -LiteralPath $old).Hash
    if(!$record.Contains("| $name | $hash |")){throw "V94 release changed: $name"}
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
    if($a.OuterXml -cne $b.OuterXml){throw "Change outside V95 fire effects in $new"}
    Write-Output "PASS $new and original $hash"
}
