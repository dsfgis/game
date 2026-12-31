# Check published builds against the previous release and the V99 source files.
param([switch]$BaselineOnly,[string[]]$Places=@())
$ErrorActionPreference='Stop'
$record=Get-Content (Join-Path $PSScriptRoot 'V98-double.md') -Raw
foreach($name in 'PlantDuel-Highlands-V98.rbxlx','PlantDuel-V98-Practice.rbxlx','PlantDuel-V98-Showcase.rbxlx'){
    $old=Join-Path $PSScriptRoot $name
    $new=Join-Path $PSScriptRoot $name.Replace('V98','V99')
    if ($Places.Count -and $new -notin $Places){continue}
    $hash=(Get-FileHash -LiteralPath $old).Hash
    if(!$record.Contains("| $name | $hash |")){throw "V98 release changed: $name"}
    if($BaselineOnly){Write-Output "PASS baseline $name $hash"; continue}
    $a=[xml][IO.File]::ReadAllText($old)
    $b=[xml][IO.File]::ReadAllText($new)
    $extra=$b.SelectSingleNode("//Item[@class='ModuleScript' and Properties/string='PeaSquad']")
    $source=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'src/PeaSquad.luau')).Replace("`r`n","`n")
    if ($null -eq $extra -or $extra.SelectSingleNode('Properties/ProtectedString').InnerText -cne $source) {throw "Outdated PeaSquad in $new"}
    [void]$extra.ParentNode.RemoveChild($extra)
    if ($name -notmatch 'Showcase'){
        $client="//Item[@class='LocalScript' and Properties/string='DuelClient']/Properties/ProtectedString"
        $updated=$b.SelectSingleNode($client)
        $source=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'src/Duel.client.luau')).Replace("`r`n","`n")
        if ($updated.InnerText -cne $source) {throw "Outdated client in $new"}
        $updated.InnerText=$a.SelectSingleNode($client).InnerText
    }
    foreach($module in 'Combat','Harvest','CourtView','PlantEffects','DuelHud','ImpactFeedback','GardenBot'){
        $xpath="//Item[@class='ModuleScript' and Properties/string='$module']/Properties/ProtectedString"
        $updated=$b.SelectSingleNode($xpath)
        $src=[IO.File]::ReadAllText((Join-Path $PSScriptRoot "src/$module.luau")).Replace("`r`n","`n")
        if($updated.InnerText -cne $src){throw "Outdated $module in $new"}
        $updated.InnerText=$a.SelectSingleNode($xpath).InnerText
    }
    if($a.OuterXml -cne $b.OuterXml){throw "Change outside the Pea changes in $new"}
    Write-Output "PASS $new matches V98 beyond the Pea changes"
}
