# Check the whole place, permitting new colour data only in the specified plants.
param([switch]$BaselineOnly,[string[]]$Places=@())
$ErrorActionPreference='Stop'
$record=Get-Content (Join-Path $PSScriptRoot 'V96-dragon.md') -Raw
foreach($name in 'PlantDuel-Highlands-V96.rbxlx','PlantDuel-V96-Practice.rbxlx','PlantDuel-V96-Showcase.rbxlx'){
    $old=Join-Path $PSScriptRoot $name
    $new=Join-Path $PSScriptRoot $name.Replace('V96','V97')
    if ($Places.Count -and $new -notin $Places){continue}
    $hash=(Get-FileHash -LiteralPath $old).Hash
    if(!$record.Contains("| $name | $hash |")){throw "V96 release changed: $name"}
    if($BaselineOnly){Write-Output "PASS baseline $name $hash"; continue}
    $a=[xml][IO.File]::ReadAllText($old)
    $b=[xml][IO.File]::ReadAllText($new)
    foreach($module in 'PlantShape','PlantModels','PlantEffects'){
        $xpath="//Item[@class='ModuleScript' and Properties/string='$module']/Properties/ProtectedString"
        $updated=$b.SelectSingleNode($xpath)
        $src=[IO.File]::ReadAllText((Join-Path $PSScriptRoot "src/$module.luau")).Replace("`r`n","`n")
        if($updated.InnerText -cne $src){throw "Outdated $module in $new"}
        $updated.InnerText=$a.SelectSingleNode($xpath).InnerText
    }
    foreach($id in 'Pea','PeaCap','Double'){
        $path="//Item[@class='Folder' and Properties/string='DuelPlants']/Item[Properties/string='$id']/Item/Properties"
        $before=$a.SelectNodes($path)
        $after=$b.SelectNodes($path)
        if($before.Count -ne $after.Count -or $after.Count -lt 40){throw "Part count changed for $id"}
        $changes=0
        for($i=0;$i -lt $after.Count;$i++){
            $color=$after[$i].SelectSingleNode("Color3uint8")
            $base=$before[$i].SelectSingleNode("Color3uint8")
            if($color.InnerText -eq $base.InnerText){continue}
            $part=$after[$i].SelectSingleNode("string").InnerText
            if($part -notin 'Rosette','LeafVein','LeafTip','Stalk','Calyx','CrownLeaf','CrownTip','Curl','CurlTip','Head','CheekShade','PodThroat','PodNeck','BlossomBack','BlossomRim','BlossomShade','Mouth','RimGlint','Freckle','Brow','BrowTip','Dew'){
                throw "Unexpected recolour $id $part"
            }
            $color.InnerText=$base.InnerText
            $changes++
        }
        if($changes -lt 30){throw "Missing fallback recolour $id"}
    }
    if($a.OuterXml -cne $b.OuterXml){throw "Change outside shooter appearance in $new"}
    Write-Output "PASS $new matches V96 beyond shooter appearance"
}
