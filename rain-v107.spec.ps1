# Check published builds against the previous release and the V107 source files.
param([switch]$BaselineOnly,[string[]]$Places=@())
$ErrorActionPreference='Stop'
$record=Get-Content (Join-Path $PSScriptRoot 'V106-rain.md') -Raw
foreach($name in 'PlantDuel-Highlands-V106.rbxlx','PlantDuel-V106-Practice.rbxlx','PlantDuel-V106-Showcase.rbxlx'){
    $old=Join-Path $PSScriptRoot $name
    $new=Join-Path $PSScriptRoot $name.Replace('V106','V107')
    if ($Places.Count -and $new -notin $Places){continue}
    $hash=(Get-FileHash -LiteralPath $old).Hash
    if(!$record.Contains("| $name | $hash |")){throw "V106 release changed: $name"}
    if($BaselineOnly){Write-Output "PASS baseline $name $hash"; continue}
    $a=[xml][IO.File]::ReadAllText($old)
    $b=[xml][IO.File]::ReadAllText($new)
    $server="//Item[@class='Script' and Properties/string='Duel']/Properties/ProtectedString"
    $updated=$b.SelectSingleNode($server)
    $oldServer=$a.SelectSingleNode($server).InnerText
    $src=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'src/Duel.server.luau')).Replace("`r`n","`n")
    if ($name -match 'Practice'){
        $start=$oldServer.IndexOf('-- Local practice copy only.')
        if($start -lt 0){throw 'Practice hook missing'}
        $src=$src+"`n"+$oldServer.Substring($start)
    }
    if($updated.InnerText -cne $src){throw "Outdated Duel server in $new"}
    $updated.InnerText=$oldServer
    if ($name -notmatch 'Showcase'){
        $client="//Item[@class='LocalScript' and Properties/string='DuelClient']/Properties/ProtectedString"
        $updated=$b.SelectSingleNode($client)
        $source=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'src/Duel.client.luau')).Replace("`r`n","`n")
        if ($updated.InnerText -cne $source) {throw "Outdated client in $new"}
        $updated.InnerText=$a.SelectSingleNode($client).InnerText
    }
    foreach($module in 'Melon','MelonRig','CourtView','CourtAudio'){
        $xpath="//Item[@class='ModuleScript' and Properties/string='$module']/Properties/ProtectedString"
        $updated=$b.SelectSingleNode($xpath)
        $src=[IO.File]::ReadAllText((Join-Path $PSScriptRoot "src/$module.luau")).Replace("`r`n","`n")
        if($updated.InnerText -cne $src){throw "Outdated $module in $new"}
        $updated.InnerText=$a.SelectSingleNode($xpath).InnerText
    }
    foreach($module in 'RainShapes','MelonStorm'){
        $item=$b.SelectSingleNode("//Item[@class='ModuleScript' and Properties/string='$module']")
        $src=[IO.File]::ReadAllText((Join-Path $PSScriptRoot "src/$module.luau")).Replace("`r`n","`n")
        if(!$item -or $item.SelectSingleNode("Properties/ProtectedString").InnerText -cne $src){throw "Unexpected $module in $new"}
        [void]$item.ParentNode.RemoveChild($item)
    }
    if($a.OuterXml -cne $b.OuterXml){throw "Change outside the Melon changes in $new"}
    Write-Output "PASS $new matches V106 beyond the Melon changes"
}
