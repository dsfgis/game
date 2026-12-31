# Check published builds against the previous release and the two gameplay modules.
param([switch]$BaselineOnly,[string[]]$Places=@())
$ErrorActionPreference='Stop'
$record=Get-Content (Join-Path $PSScriptRoot 'V97-shooters.md') -Raw
foreach($name in 'PlantDuel-Highlands-V97.rbxlx','PlantDuel-V97-Practice.rbxlx','PlantDuel-V97-Showcase.rbxlx'){
    $old=Join-Path $PSScriptRoot $name
    $new=Join-Path $PSScriptRoot $name.Replace('V97','V98')
    if ($Places.Count -and $new -notin $Places){continue}
    $hash=(Get-FileHash -LiteralPath $old).Hash
    if(!$record.Contains("| $name | $hash |")){throw "V97 release changed: $name"}
    if($BaselineOnly){Write-Output "PASS baseline $name $hash"; continue}
    $a=[xml][IO.File]::ReadAllText($old)
    $b=[xml][IO.File]::ReadAllText($new)
    foreach($module in 'Combat','Harvest'){
        $xpath="//Item[@class='ModuleScript' and Properties/string='$module']/Properties/ProtectedString"
        $updated=$b.SelectSingleNode($xpath)
        $src=[IO.File]::ReadAllText((Join-Path $PSScriptRoot "src/$module.luau")).Replace("`r`n","`n")
        if($updated.InnerText -cne $src){throw "Outdated $module in $new"}
        $updated.InnerText=$a.SelectSingleNode($xpath).InnerText
    }
    if($a.OuterXml -cne $b.OuterXml){throw "Change outside Combat and Harvest in $new"}
    Write-Output "PASS $new matches V97 beyond Combat and Harvest"
}
