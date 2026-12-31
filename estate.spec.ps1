$ErrorActionPreference='Stop'
$xml=[xml](Get-Content (Join-Path $PSScriptRoot 'PlantDuel-Estate.rbxlx') -Raw)
$garden=$xml.SelectSingleNode("//Item[@class='Model' and Properties/string='Garden']")
$house=$xml.SelectSingleNode("//Item[@class='Model' and Properties/string='SpawnHouse']")
function Check-Map($condition,$description){if(!$condition){throw $description}}
function Get-Parts($model,$name){
    $model.SelectNodes("Item[Properties/string='$name']/Properties")
}
$plots=@(Get-Parts $garden PlotBorder)
Check-Map ($plots.Count -eq 10) 'Expected ten plots'
foreach($x in -440,-220,0,220,440){
    foreach($z in -92.5,92.5){
        $plot=@($plots | Where-Object {[double]$_.CoordinateFrame.X -eq $x -and [double]$_.CoordinateFrame.Z -eq $z})
        Check-Map ($plot.Count -eq 1 -and $plot[0].Vector3.X -eq 88 -and $plot[0].Vector3.Z -eq 74) "Plot at $x, $z"
    }
}
foreach($name in 'NorthCrossAsphalt','SouthCrossAsphalt'){
    $road=Get-Parts $garden $name
    $expected=if($name.StartsWith('North')){-46.25}else{46.25}
    Check-Map ([double]$road.CoordinateFrame.Z -eq $expected -and $road.CoordinateFrame.R00 -eq 1) $name
    Check-Map (($road.Vector3.Z/2+[Math]::Abs($expected)) -lt 55.5) 'Road clearance'
}
Check-Map (@(Get-Parts $garden WhiteFlagstone).Count -eq 206) 'Stone border'
Check-Map (@(Get-Parts $garden JoinTombstone).Count -eq 10) 'Ten tombstones'
foreach($face in 2,5){foreach($mode in '双人对战','人机对战'){
    $labels=$garden.SelectNodes("Item[Properties/string='Inscription']/Item[Properties/token[@name='Face']=$face]/Item[Properties/string='Title' and Properties/string[@name='Text']='$mode']")
    Check-Map ($labels.Count -eq 10) "Labels for $mode on face $face"
}}
$palette='429334','489e36','4aa637','4dac34','50b035','51b53b','5cbc3e','5dc346'
foreach($name in 'Turf','LawnCheck'){
    $parts=@(Get-Parts $garden $name)
    Check-Map ($parts.Count -ge 350) $name
    foreach($p in $parts){
        $hex=([long]$p.Color3uint8.InnerText -band 16777215).ToString('x6')
        Check-Map ($hex -in $palette) "Unmatched grass shade $hex"
    }
}
$shell=Get-Parts $garden EstateShell
Check-Map ($shell.Vector3.Z -eq 372 -and $shell.SelectSingleNode("bool[@name='CanCollide']").InnerText -eq 'true') 'Solid facade'
Check-Map ($garden.SelectNodes("Item[@class='SpawnLocation']").Count -eq 0) 'Outdoor spawn'
Check-Map ($house.SelectNodes("Item[@class='SpawnLocation']").Count -eq 20) 'Indoor spawn count'
$floor=Get-Parts $house GalleryFloor
Check-Map ($floor.Vector3.X -eq 624 -and $floor.Vector3.Z -eq 164 -and $floor.CoordinateFrame.X -eq 16000) 'Interior map'
$exit=Get-Parts $house ExitTrigger
$foyer=Get-Parts $house HouseReturn
Check-Map ([double]$foyer.CoordinateFrame.Z-15 -gt [double]$exit.CoordinateFrame.Z+$exit.Vector3.Z/2) 'Return outside door trigger'
foreach($p in $garden.SelectNodes('Item/Properties[CoordinateFrame]')){
    Check-Map ([Math]::Abs([double]$p.CoordinateFrame.X) -le 624 -and [Math]::Abs([double]$p.CoordinateFrame.Z) -le 216) "Outside map: $($p.string)"
}
foreach($p in $xml.SelectNodes('//CoordinateFrame/*|//Vector3/*')){
    if(![double]::IsFinite([double]$p.InnerText)){throw "Invalid vector $($p.InnerText)"}
}
Write-Output 'PASS: 10 courts, 132/111 gaps, two straight roads, grass swatches, 206 flags, 40 inscriptions, shell and interior'
