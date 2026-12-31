# Compare the three places independently, including the practice and showcase entry points.
param([switch]$BaselineOnly,[string[]]$Places=@())
$ErrorActionPreference='Stop'
$record=Get-Content (Join-Path $PSScriptRoot 'V89-models.md') -Raw
$allowed='PlantShape','PlantFace','MelonSkin','MelonRig','GardenSkin','GardenCast','PlantMotion','PlantEffects','CourtSurface','JuiceEffects','MeadowCover'
$expected=@{}
foreach($name in 'PlantDuel-Highlands-V89.rbxlx','PlantDuel-V89-Practice.rbxlx','PlantDuel-V89-Showcase.rbxlx'){
    $old=Join-Path $PSScriptRoot $name
    $new=Join-Path $PSScriptRoot $name.Replace('V89','V90')
    if ($Places.Count -and $new -notin $Places){continue}
    $hash=(Get-FileHash -LiteralPath $old).Hash
    if(!$record.Contains("| $name | $hash |")){throw "V89 release changed: $name"}
    if($BaselineOnly) {
        if((Get-FileHash -LiteralPath $new).Hash -ne $hash){throw "Different baseline: $new"}
        Write-Output "PASS baseline $name $hash"
        continue
    }
    $a=[xml][IO.File]::ReadAllText($old)
    $b=[xml][IO.File]::ReadAllText($new)
    foreach($module in $allowed) {
        $class=if($module -eq 'MeadowCover'){'LocalScript'}else{'ModuleScript'}
        $file=if($module -eq 'MeadowCover'){'MeadowCover.client'}else{$module}
        $xpath="//Item[@class='$class' and Properties/string='$module']/Properties/ProtectedString"
        $original=$a.SelectSingleNode($xpath)
        $updated=$b.SelectSingleNode($xpath)
        $src=[IO.File]::ReadAllText((Join-Path $PSScriptRoot "src/$file.luau")).Replace("`r`n","`n")
        if($updated.InnerText -cne $src){throw "Outdated $module in $new"}
        $updated.InnerText=$original.InnerText
    }
    foreach ($band in @('Palette') + @(0..9 | ForEach-Object {"Band$_"})){
        $xpath="//Item[Properties/string='Meadow']/Item[Properties/string='$band']/Properties/string[@name='Value']"
        $original=$a.SelectSingleNode($xpath)
        $updated=$b.SelectSingleNode($xpath)
        if(!$updated -or $updated.InnerText.Length -ne $original.InnerText.Length){throw "Meadow data missing in $new"}
        if(!$expected.ContainsKey($band)){$expected[$band]=$updated.InnerText}
        if($expected[$band] -cne $updated.InnerText){throw "Meadow differs in $new"}
        $updated.InnerText=$original.InnerText
    }
    if($a.OuterXml -cne $b.OuterXml){throw "Change outside V90 art in $new"}
    Write-Output "PASS $new and original $hash"
}
