# Compare the three places independently, including the practice and showcase entry points.
param([switch]$BaselineOnly,[string[]]$Places=@())
$ErrorActionPreference='Stop'
$record=Get-Content (Join-Path $PSScriptRoot 'V92-coconut.md') -Raw
$allowed='Coconut','GardenSkin','GardenCast','GardenFX','ImpactFeedback','PlantEffects','CourtView'

foreach($name in 'PlantDuel-Highlands-V92.rbxlx','PlantDuel-V92-Practice.rbxlx','PlantDuel-V92-Showcase.rbxlx'){
    $old=Join-Path $PSScriptRoot $name
    $new=Join-Path $PSScriptRoot $name.Replace('V92','V93')
    if ($Places.Count -and $new -notin $Places){continue}
    $hash=(Get-FileHash -LiteralPath $old).Hash
    if(!$record.Contains("| $name | $hash |")){throw "V92 release changed: $name"}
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
    if($a.OuterXml -cne $b.OuterXml){throw "Change outside V93 coconut presentation in $new"}
    Write-Output "PASS $new and original $hash"
}
