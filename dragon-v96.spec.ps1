# Compare the three places independently, including the practice and showcase entry points.
param([switch]$BaselineOnly,[string[]]$Places=@())
$ErrorActionPreference='Stop'
$record=Get-Content (Join-Path $PSScriptRoot 'V95-dragon.md') -Raw
$allowed='Harvest','Combat','Duel','Dragon','GardenSkin','GardenCast','GardenFX','JuiceEffects','ImpactFeedback','PlantEffects'

foreach($name in 'PlantDuel-Highlands-V95.rbxlx','PlantDuel-V95-Practice.rbxlx','PlantDuel-V95-Showcase.rbxlx'){
    $old=Join-Path $PSScriptRoot $name
    $new=Join-Path $PSScriptRoot $name.Replace('V95','V96')
    if ($Places.Count -and $new -notin $Places){continue}
    $hash=(Get-FileHash -LiteralPath $old).Hash
    if(!$record.Contains("| $name | $hash |")){throw "V95 release changed: $name"}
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
        if($module -eq 'Duel'){$class='Script'; $file='Duel.server'}
        $xpath="//Item[@class='$class' and Properties/string='$module']/Properties/ProtectedString"
        $original=$a.SelectSingleNode($xpath)
        $updated=$b.SelectSingleNode($xpath)
        $src=[IO.File]::ReadAllText((Join-Path $PSScriptRoot "src/$file.luau")).Replace("`r`n","`n")
        if($module -eq 'Duel'){
            if(!$updated.InnerText.StartsWith($src,[StringComparison]::Ordinal)){throw "Outdated Duel in $new"}
            $restored=$updated.InnerText.Replace("        view.fireTrails=b.fireTrails`n","").Replace("fireTrails=b and b.fireTrails,","")
            if($restored -cne $original.InnerText){throw "Unrelated server change in $new"}
        } elseif($updated.InnerText -cne $src){throw "Outdated $module in $new"}
        $updated.InnerText=$original.InnerText
    }
    if($a.OuterXml -cne $b.OuterXml){throw "Change outside V96 dragon update in $new"}
    Write-Output "PASS $new and original $hash"
}
