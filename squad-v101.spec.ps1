# Check published builds against the previous release and the V101 source files.
param([switch]$BaselineOnly,[string[]]$Places=@())
$ErrorActionPreference='Stop'
$record=Get-Content (Join-Path $PSScriptRoot 'V100-squad.md') -Raw
foreach($name in 'PlantDuel-Highlands-V100.rbxlx','PlantDuel-V100-Practice.rbxlx','PlantDuel-V100-Showcase.rbxlx'){
    $old=Join-Path $PSScriptRoot $name
    $new=Join-Path $PSScriptRoot $name.Replace('V100','V101')
    if ($Places.Count -and $new -notin $Places){continue}
    $hash=(Get-FileHash -LiteralPath $old).Hash
    if(!$record.Contains("| $name | $hash |")){throw "V100 release changed: $name"}
    if($BaselineOnly){Write-Output "PASS baseline $name $hash"; continue}
    $a=[xml][IO.File]::ReadAllText($old)
    $b=[xml][IO.File]::ReadAllText($new)
    if ($name -notmatch 'Showcase'){
        $client="//Item[@class='LocalScript' and Properties/string='DuelClient']/Properties/ProtectedString"
        $updated=$b.SelectSingleNode($client)
        $source=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'src/Duel.client.luau')).Replace("`r`n","`n")
        if ($updated.InnerText -cne $source) {throw "Outdated client in $new"}
        $updated.InnerText=$a.SelectSingleNode($client).InnerText
    }
    foreach($module in 'PeaSquad','PlantEffects','ImpactFeedback','CourtAudio','CourtSurface','DuelHud','PlantShow','CourtView'){
        $xpath="//Item[@class='ModuleScript' and Properties/string='$module']/Properties/ProtectedString"
        $updated=$b.SelectSingleNode($xpath)
        $src=[IO.File]::ReadAllText((Join-Path $PSScriptRoot "src/$module.luau")).Replace("`r`n","`n")
        if($updated.InnerText -cne $src){throw "Outdated $module in $new"}
        $updated.InnerText=$a.SelectSingleNode($xpath).InnerText
    }
    if($a.OuterXml -cne $b.OuterXml){throw "Change outside the Pea changes in $new"}
    Write-Output "PASS $new matches V100 beyond the Pea changes"
}
