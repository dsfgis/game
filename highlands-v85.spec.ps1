$ErrorActionPreference='Stop'
$xml=[xml](Get-Content (Join-Path $PSScriptRoot 'PlantDuel-Highlands-V85.rbxlx') -Raw)
$garden=$xml.SelectSingleNode("//Item[@class='Model' and Properties/string='Garden']")
$house=$xml.SelectSingleNode("//Item[@class='Model' and Properties/string='SpawnHouse']")
function Check-Map($condition,$description){if(!$condition){throw $description}}
$partsByName=@{}
function Get-Parts($model,$name){
    $key=$model.Properties.string.InnerText+'|'+$name
    if(!$partsByName.ContainsKey($key)){
        $partsByName[$key]=$model.SelectNodes("Item[Properties/string='$name']/Properties")
    }
    $partsByName[$key]
}
function Select-Near($name,$x,$z,$dx,$dz){
    @(Get-Parts $garden $name) | Where-Object {
        [Math]::Abs([double]$_.CoordinateFrame.X-$x) -le $dx -and [Math]::Abs([double]$_.CoordinateFrame.Z-$z) -le $dz
    }
}
$plots=@(Get-Parts $garden PlotBorder)
Check-Map ($plots.Count -eq 10) 'Expected ten plots'
foreach($x in -176,-88,0,88,176){
    foreach($z in -96,96){
        $plot=@($plots | Where-Object {[double]$_.CoordinateFrame.X -eq $x -and [double]$_.CoordinateFrame.Z -eq $z})
        Check-Map ($plot.Count -eq 1 -and $plot[0].Vector3.X -eq 35.2 -and $plot[0].Vector3.Z -eq 29.6) "Plot at $x, $z"
    }
}
$foundation=Get-Parts $garden Foundation
Check-Map ($foundation.Vector3.X -eq 499.2 -and $foundation.Vector3.Z -eq 326.4) 'Compact garden'
$arrival=Get-Parts $garden Arrival
Check-Map ($arrival.Vector3.X -eq 25.6 -and $arrival.Vector3.Z -eq 8.8) 'Arrival size'
foreach($roadZ in -48,48){
    $stops=@(Get-Parts $garden CrossStop | Where-Object {[double]$_.CoordinateFrame.Z -eq $roadZ})
    $ends=@(Get-Parts $garden CrossEnd | Where-Object {[double]$_.CoordinateFrame.Z -eq $roadZ})
    Check-Map ($stops.Count -eq 5 -and $ends.Count -eq 2) 'Five crossings and two stationary ends'
    foreach($stop in $stops){
        $x=[double]$stop.CoordinateFrame.X
        Check-Map ($x -in -176,-88,0,88,176 -and $stop.Vector3.X -eq 10.4) 'Crosswalk alignment'
        Check-Map (@(Select-Near Crossing $x $roadZ 9 .001).Count -eq 6) 'Zebra markings'
    }
    foreach($dir in -1,1){
        $laneName=if($dir -eq -1){'WestboundLane'}else{'EastboundLane'}
        $laneZ=$roadZ+$dir*1.56
        $lanes=@(Select-Near $laneName 0 $laneZ 400 .001)
        Check-Map ($lanes.Count -eq 5) "Segments $laneName at $roadZ"
        $edge=-196.8
        foreach($p in (($lanes+$stops+$ends) | Sort-Object {[double]$_.CoordinateFrame.X})){
            $f=$p.CoordinateFrame
            $v=$p.Vector3
            Check-Map ($p.SelectSingleNode("bool[@name='CanCollide']").InnerText -eq 'true' -and $p.SelectSingleNode("bool[@name='Anchored']").InnerText -eq 'true') 'Lane surface'
            Check-Map ([Math]::Abs([double]$f.X-$v.X/2-$edge) -lt .001 -and $f.R00 -eq 1) 'Seam between crossing and lane'
            Check-Map ([Math]::Abs([double]$f.Y+$v.Y/2-0.368) -lt .001) 'Level asphalt'
            $edge=[double]$f.X+$v.X/2
            if($p.string.InnerText -eq $laneName){
                Check-Map ($v.Z -eq 3.12) 'Half-width lane'
                $arrows=@(Select-Near CrossArrow ([double]$f.X) $laneZ ($v.X/2) .001)
                Check-Map ($arrows.Count -gt 0) 'Missing arrows'
                foreach($arrow in $arrows){
                    $tip=[double]$arrow.CoordinateFrame.X+0.944*$dir
                    Check-Map (@(Select-Near CrossArrowHead $tip $laneZ .001 1).Count -eq 2) 'Wrong arrow direction'
                }
            }else{Check-Map ($v.Z -eq 6.24) 'Full-width stop'}
        }
        Check-Map ([Math]::Abs($edge-209.6) -lt .001) 'Cross road extent'
    }
}
Write-Output 'PASS: two straight roads, 20 powered segments, four pull-offs and ten level crossings'
Check-Map (@(Get-Parts $garden WhiteFlagstone).Count -eq 254) 'Stone border'
Check-Map (@(Get-Parts $garden JoinTombstone).Count -eq 10) 'Ten tombstones'
foreach($face in 2,5){foreach($mode in '双人对战','人机对战'){
    $labels=$garden.SelectNodes("Item[Properties/string='Inscription']/Item[Properties/token[@name='Face']=$face]/Item[Properties/string='Title' and Properties/string[@name='Text']='$mode']")
    Check-Map ($labels.Count -eq 10) "Labels for $mode on face $face"
}}
$palette='4b944d','51994e','559c4d','599f4d','5ea34d','63a64f','68aa50','6eae54'
$sward='60ac4b','69b04c','70b44e','75b84e','7abc51','7ebe53','83c355','87c657'
foreach($name in 'Turf','LawnCheck'){
    if($name -eq 'LawnCheck'){$palette=$sward}
    $parts=@(Get-Parts $garden $name)
    Check-Map ($parts.Count -ge 350) $name
    foreach($p in $parts){
        $hex=([long]$p.Color3uint8.InnerText -band 16777215).ToString('x6')
        Check-Map ($hex -in $palette) "Unmatched grass shade $hex"
    }
}
foreach($retired in 'Turret','ClockHand','WingRoof','CarriageDoor','PorticoColumn'){
    Check-Map (@(Get-Parts $garden $retired).Count -eq 0) "Old institutional facade: $retired"
}
foreach($detail in 'OculusFrame','Shutter','Fanlight','DoorPlank','ChimneyFlue','BayWall','DormerTile','EstateDoor'){
    Check-Map (@(Get-Parts $garden $detail).Count -gt 0) "Cottage feature: $detail"
}
foreach($name in 'CourtBeacon','GrassBlade','Pollen','Petal','StampPetal','Flowerpot','PotRim','BarrowTray','Mailbox','WateringCan'){
    $all=@(Get-Parts $garden $name)
    Check-Map ($all.Count -gt 0) "Missing $name"
    foreach($p in $all){
        $v=$p.Vector3
        Check-Map ([double]$p.CoordinateFrame.Y+$v.Y/2 -lt 4.2 -and [double]$v.X -lt 2) "Oversized $name"
    }
}
Write-Output 'PASS: compact cottage, avatar-height headstones, flowers, post lights and garden details'
$shell=Get-Parts $garden EstateShell
Check-Map ($shell.Vector3.Z -eq 41.6 -and $shell.SelectSingleNode("bool[@name='CanCollide']").InnerText -eq 'true') 'Solid facade'
Check-Map ($garden.SelectNodes("Item[@class='SpawnLocation']").Count -eq 0) 'Outdoor spawn'
Check-Map ($house.SelectNodes("Item[@class='SpawnLocation']").Count -eq 20) 'Indoor spawn count'
$floor=Get-Parts $house GalleryFloor
Check-Map ($floor.Vector3.X -eq 124 -and $floor.Vector3.Z -eq 82 -and $floor.CoordinateFrame.X -eq 16000) 'Interior map'
$panes=@(Get-Parts $house GardenGlass)
Check-Map ($panes.Count -eq 2) 'Glazed openings on both storeys'
foreach($pane in $panes){
    Check-Map ($pane.SelectSingleNode("bool[@name='CanCollide']").InnerText -eq 'true' -and [double]$pane.SelectSingleNode("float[@name='Transparency']").InnerText -ge .9) 'Transparent window barrier'
}
# Camera-facing changes must be local to the villa.
foreach($name in 'FrontWall','EndWall','RearWall','Lintel','Vault','CeilingInset','Floorboard','Cushion','Curtain','DoorCasing','CrossBeam'){
    $parts=@(Get-Parts $house $name)
    Check-Map ($parts.Count -gt 0) "Missing villa element $name"
    foreach($p in $parts){
        $rgb=[long]$p.Color3uint8.InnerText
        $r=($rgb -shr 16) -band 255
        $g=($rgb -shr 8) -band 255
        $b=$rgb -band 255
        if($name -in 'Cushion','Curtain'){
            Check-Map ($b -gt $g -and $g -gt $r -and $b-$r -le 55) "Blue-grey accent on $name"
        }elseif($name -in 'DoorCasing','CrossBeam'){
            Check-Map ($r -gt $g -and $g -gt $b -and $r -lt 165) "Brown trim on $name"
        }else{
            Check-Map ($r -ge 200 -and $r -gt $g -and $r-$g -le 48 -and $g-$b -ge 32) "Expected soft golden tone on $name"
        }
    }
}
$ceilingLights=$house.SelectNodes("Item/Item[@class='PointLight' and Properties/string='WarmWhiteLight']/Properties")
Check-Map ($ceilingLights.Count -eq 9) 'Lamp groups'
foreach($p in $ceilingLights){
    Check-Map ([double]$p.Color3.R -gt [double]$p.Color3.G -and [double]$p.Color3.G -gt [double]$p.Color3.B -and [double]$p.Color3.B -ge .80) 'Warm white ceiling light'
}
Check-Map ($house.SelectNodes("Item/Item[@class='PointLight' and Properties/string='DoorGlow']").Count -eq 2) 'Pair of exit lights'
Check-Map (@(Get-Parts $house ReadingLamp).Count -eq 1 -and @(Get-Parts $house HourMark).Count -eq 12) 'Desk lamp and lobby clock'
Check-Map (@(Get-Parts $house BeamKnee | Where-Object {[Math]::Abs([double]$_.CoordinateFrame.X-16000) -lt 8}).Count -eq 0) 'Beam blocks clock'
$plaque=Get-Parts $house ExitPlaque
$bottom=[double](Get-Parts $house ClockCase).CoordinateFrame.Y-(Get-Parts $house ClockCase).Vector3.Y/2
Check-Map ([double]$plaque.CoordinateFrame.Y+$plaque.Vector3.Y/2 -lt $bottom) 'Sign below clock'
foreach($p in $house.SelectNodes("Item[Properties/string='LobbyLight' or Properties/string='BrassArm' or Properties/string='Lantern' or Properties/string='OpalShade']/Properties")){
    Check-Map ([double]$p.CoordinateFrame.Y-$p.Vector3.Y/2 -gt 14.35) 'Ceiling light below sign sightline'
}
$pool=Get-Parts $house PoolWater
$car=Get-Parts $house DailyShopAnchor
$sign=Get-Parts $house DailyShopSign
$bumper=Get-Parts $house ShopBumper
$windowZ=[double]$panes[0].CoordinateFrame.Z
Check-Map ([Math]::Abs([double]$bumper.CoordinateFrame.Z-$windowZ-10.57) -lt .001) 'Car is six studs closer to glass'
Check-Map ([double]$sign.CoordinateFrame.Z -eq 47.05 -and [double]$car.CoordinateFrame.Z -eq 60.5) 'Hanging sign and chassis move together'
Write-Output 'PASS: warm yellow villa with blue-grey accents, local light groups, clear clock and exit, car 10.57 studs from window'
Check-Map ($pool.Vector3.Z -gt 4*$pool.Vector3.X -and $pool.CoordinateFrame.Z -gt 41) 'Long backyard pool'
Check-Map ([double]$car.CoordinateFrame.Z -gt $sign.CoordinateFrame.Z -and $sign.CoordinateFrame.Z -gt 41 -and [double]$car.CoordinateFrame.X+$car.Vector3.X/2 -lt 16000-$pool.Vector3.X/2) 'Shop rear faces the window beside pool'
Check-Map (@(Get-Parts $house ShopShelf).Count -eq 2 -and @(Get-Parts $house ShopTire).Count -eq 4) 'Shop shelves and wheels'
# Trace the rays from two viewing positions through the window plane to actual scene parts.
$targets=@($pool,$sign)
foreach($slot in 1..6){
    $card=Get-Parts $house "ShopSlot_$slot"
    Check-Map ($null -ne $card -and [double]$card.CoordinateFrame.Z -eq 52.97) "Shop slot $slot"
    $targets+=$card
}
foreach($view in @(@(32,5.9),@(36.3,14.8))){
    $z0,$y0=$view
    foreach($target in $targets){
        $f=$target.CoordinateFrame
        $t=(40.5-$z0)/([double]$f.Z-$z0)
        $x=15994+([double]$f.X-15994)*$t
        $y=$y0+([double]$f.Y-$y0)*$t
        $through=@($panes|Where-Object {[Math]::Abs([double]$_.CoordinateFrame.Y-$y) -lt $_.Vector3.Y/2 -and [Math]::Abs([double]$_.CoordinateFrame.X-$x) -lt $_.Vector3.X/2})
        Check-Map ($through.Count -eq 1) "Outside window: $($target.string.InnerText)"
        foreach($piece in $house.SelectNodes("Item[Properties/string='Mullion' or Properties/string='Transom' or Properties/string='RearWall' or Properties/string='OakSill']/Properties")){
            $v=$piece.Vector3
            Check-Map ([Math]::Abs([double]$piece.CoordinateFrame.X-$x) -gt $v.X/2 -or [Math]::Abs([double]$piece.CoordinateFrame.Y-$y) -gt $v.Y/2) "Window frame obscures $($target.string.InnerText)"
        }
    }
}
Write-Output 'PASS: villa glazing, pool, rear-facing shop with six slots, both window sight lines'
$exit=Get-Parts $house ExitTrigger
$foyer=Get-Parts $house HouseReturn
Check-Map ([double]$foyer.CoordinateFrame.Z-15 -gt [double]$exit.CoordinateFrame.Z+$exit.Vector3.Z/2) 'Return outside door trigger'
foreach($p in $garden.SelectNodes('Item/Properties[CoordinateFrame]')){
    Check-Map ([Math]::Abs([double]$p.CoordinateFrame.X) -le 249.6 -and [Math]::Abs([double]$p.CoordinateFrame.Z) -le 163.2) "Outside map: $($p.string)"
}
foreach($p in $xml.SelectNodes('//CoordinateFrame/*|//Vector3/*')){
    if(![double]::IsFinite([double]$p.InnerText)){throw "Invalid vector $($p.InnerText)"}
}
foreach($plot in $plots){
    $x=[double]$plot.CoordinateFrame.X
    $z=[double]$plot.CoordinateFrame.Z
    $sign=[Math]::Sign($z)
    $top=[double]$plot.CoordinateFrame.Y+$plot.Vector3.Y/2
    Check-Map ($top -ge 2.8 -and $top -le 4.43) 'Court elevation'
    $pad=@(Select-Near JoinTombstone $x (66*$sign) 9.61 .001)
    Check-Map ($pad.Count -eq 1 -and [Math]::Abs([Math]::Abs([double]$pad[0].CoordinateFrame.X-$x)-9.6) -lt .001) 'Side entrance'
    $body=$pad[0].Vector3
    Check-Map ([Math]::Abs([double]$body.X-1.9872) -lt .001 -and $body.Y -eq 2.97 -and [Math]::Abs([double]$body.Z-.864) -lt .001) 'Compact inscription body'
    $bx=[double]$pad[0].CoordinateFrame.X
    Check-Map (@(Select-Near CourtBeacon $bx (66*$sign) 9.61 .001).Count -eq 1) 'Beacon'
    $foot=Select-Near TombFoot $bx (66*$sign) .001 .001
    $arch=Select-Near TombArch $bx (66*$sign) .001 .001
    $stoneHeight=[double]$arch.CoordinateFrame.Y+$arch.Vector3.Y/2-0.28
    Check-Map ([Math]::Abs($stoneHeight-4.77675) -lt .001 -and [Math]::Abs([double]$foot.Vector3.X-2.5056) -lt .001) 'Enlarged marker dimensions'
    Check-Map ((81.2-[Math]::Abs([double]$foot.CoordinateFrame.Z)-$foot.Vector3.Z/2) -ge 14.47) 'Stone clearance'
    $panels=@(Select-Near Inscription $bx (66*$sign) .001 .6)
    Check-Map ($panels.Count -eq 4) 'Two modes, both faces'
    foreach($panel in $panels){
        Check-Map ([double]$panel.Vector3.X -ge 1.7 -and [double]$panel.Vector3.Y -ge .54) 'Readable inscription'
    }
    $ramp=Select-Near CourtRamp $x (75.2*$sign) .01 1
    $cf=$ramp.CoordinateFrame
    $v=$ramp.Vector3
    foreach($dir in -1,1){
        $y=[double]$cf.Y+$v.Y/2*$cf.R11+$sign*$dir*$v.Z/2*$cf.R12
        $end=[double]$cf.Z+$v.Y/2*$cf.R21+$sign*$dir*$v.Z/2*$cf.R22
        $expected=if($dir -eq 1){$top}else{0.208}
        Check-Map ([Math]::Abs($y-$expected) -lt .001 -and [Math]::Abs($end-$sign*(75+$dir*6.2)) -lt .001) "Ramp seam $x $z $dir"
    }
    $last=$top
    $steps=@(Select-Near RearStep $x ($sign*116.4) .01 16 | Sort-Object {[Math]::Abs([double]$_.CoordinateFrame.Z)})
    Check-Map ($steps.Count -eq 12) 'Number of steps'
    foreach($step in $steps){
        $current=[double]$step.CoordinateFrame.Y+$step.Vector3.Y/2
        Check-Map ($last-$current -le .69 -and $current -le $last+.001) 'Step height'
        $last=$current
    }
    Check-Map ($last-.15 -lt .69) 'Ground step'
}
foreach($name in 'NorthCrossVerge','SouthCrossVerge'){
    $verge=Get-Parts $garden $name
    Check-Map ((81.2-[math]::Abs([double]$verge.CoordinateFrame.Z)-$verge.Vector3.Z/2) -ge 29.62) 'Approach clearance'
}
foreach($site in '风车','莲池','果园','营地','温室'){
    Check-Map (@(Get-Parts $garden "Stamp_$site").Count -eq 1) "Landmark $site"
}
Check-Map (@(Get-Parts $house GalleryStair).Count -eq 48 -and @(Get-Parts $house Mezzanine).Count -eq 1) 'Gallery'
Check-Map (@(Get-Parts $garden EstateWing).Count -eq 0 -and @(Get-Parts $garden AirWallZ).Count -eq 2) 'No long wings, retained boundaries'
# The arrival plaza leads continuously to both crosswalks. Check the full
# volume up to avatar height, and keep all twenty arrivals clear.
$blocks=$garden.SelectNodes("Item/Properties[CoordinateFrame and bool[@name='CanCollide']='true']")
foreach($p in $blocks){
    $f=$p.CoordinateFrame
    $v=$p.Vector3
    $minY=[double]$f.Y-$v.Y/2
    $maxY=[double]$f.Y+$v.Y/2
    if($maxY -le 1.15 -or $minY -gt 9){continue}
    $x=[Math]::Abs([double]$f.X)-$v.X/2
    $z=[Math]::Abs([double]$f.Z)-$v.Z/2
    Check-Map ($x -ge 5.6 -or $z -ge 51.6) "Main walkway obstruction: $($p.string.InnerText)"
    Check-Map ($x -ge 12.8 -or $z -ge 4.4) "Arrival obstruction: $($p.string.InnerText)"
    if([double]$f.X -lt 0 -and $x -lt 188){
        Check-Map ($z -ge 3.2) "Home walk obstruction: $($p.string.InnerText)"
    }
}
foreach($side in -1,1){
    $path=Select-Near MainWalk 0 ($side*24.42) .01 .01
    Check-Map ([Math]::Abs([double]$path.Vector3.Z-40.04) -lt .001 -and $path.Vector3.X -eq 6.4) 'Flagstone path width or extent'
}
foreach($dash in (Get-Parts $garden CrossRoadDash)){
    $x=[double]$dash.CoordinateFrame.X
    Check-Map ([Math]::Abs($x-88*[Math]::Round($x/88)) -ge 6.4) 'Street markings intersect a crossing'
}
Check-Map (@(Get-Parts $garden TurnMarker).Count -eq 20) 'Turn cues'
Check-Map ((Get-Parts $garden FountainColumn).CoordinateFrame.X -eq 30.4) 'Fountain in east plaza'
# Include non-colliding decoration above the path. A visual obstruction need
# not stop the avatar to obscure the view from the twenty arrival slots.
foreach($item in $garden.SelectNodes('Item/Properties[CoordinateFrame]')){
    $f=$item.CoordinateFrame
    $v=$item.Vector3
    $rx=([Math]::Abs([double]$f.R00)*$v.X+[Math]::Abs([double]$f.R01)*$v.Y+[Math]::Abs([double]$f.R02)*$v.Z)/2
    $rz=([Math]::Abs([double]$f.R20)*$v.X+[Math]::Abs([double]$f.R21)*$v.Y+[Math]::Abs([double]$f.R22)*$v.Z)/2
    if([Math]::Abs([double]$f.X)-$rx -lt 5.6 -and [Math]::Abs([double]$f.Z)-$rz -lt 44.4){
        Check-Map ([double]$f.Y+$v.Y/2 -lt 3) "Sight line blocked by $($item.string.InnerText)"
    }
}
foreach($part in 'GateName','GatePier','Voussoir','GateLintel','BellTower','Cypress','WalkPinstripe','DirectionChevron'){
    Check-Map (@(Get-Parts $garden $part).Count -eq 0) "Retired decoration: $part"
}
Check-Map (@(Get-Parts $garden WalkTile).Count -eq 14 -and @(Get-Parts $garden HomeFlag).Count -eq 28) 'Stepping stones'
$limestone=@('e5dec1','efe8cc','ede5ce','f2ebd1','ece2c7','e7e0ca')
$courtStone=@('dcd5b9','e6dfc4','e4dcc6','e9e2c9','e3d9bf','ded7c2')
$faces='WalkTile','HomeFlag','StoneWing','StoneEnd','WhiteFlagstone','Cobble','ArrivalTile','SidePaint','GardenInset','PavingStone','TrailStone'
foreach($name in ($faces+@('StoneCrack','CrackFork','JointLeaf','StoneMottle','StoneFleck','StonePit'))){
    $pieces=@(Get-Parts $garden $name)
    Check-Map ($pieces.Count -gt 0) "Missing paving detail $name"
    foreach($p in $pieces){
        Check-Map ($p.SelectSingleNode("bool[@name='CanCollide']").InnerText -eq 'false') "Collision on $name"
        if($name -in $faces){
            $hex=([long]$p.Color3uint8.InnerText -band 16777215).ToString('x6')
            $allowed=if($name -in 'SidePaint','GardenInset','PavingStone'){$courtStone}else{$limestone}
            Check-Map ($hex -in $allowed) "Unexpected paving color $hex on $name"
        }
        if($name -eq 'StoneEnd'){
            Check-Map ($p.ParentNode.GetAttribute('class') -eq 'WedgePart' -and [Math]::Abs([double]$p.CoordinateFrame.R10) -gt .999) 'Slanted joint must lie flat'
        }
    }
}
Check-Map (@(Get-Parts $garden StoneWing).Count -eq 42) 'Both halves of the main stonework'
Check-Map (@(Get-Parts $garden HomeFlag | ForEach-Object {$_.Vector3.X} | Sort-Object -Unique).Count -gt 10) 'Varied stone lengths'
foreach($name in 'MainWalk','HomeWalk','GardenWalk','Arrival','Mortar'){
    $bases=@(Get-Parts $garden $name)
    Check-Map ($bases.Count -gt 0) "Missing path base $name"
    foreach($p in $bases){
        Check-Map ($p.SelectSingleNode("bool[@name='CanCollide']").InnerText -eq 'true') "Missing level support on $name"
    }
}
Write-Output 'PASS: warm stone palette, flat angled joints, varied lengths, solid bases and nonblocking paving details'
Check-Map (@(Get-Parts $garden PicketTip).Count -eq @(Get-Parts $garden Picket).Count) 'Wooden pickets'
Check-Map ([double](Get-Parts $garden DormerRidge).CoordinateFrame.Y -lt [double](Get-Parts $garden RoofRidge).CoordinateFrame.Y) 'Gable height'
Check-Map (@(Get-Parts $garden TricycleWheel).Count -eq 3 -and @(Get-Parts $garden HoseLoop).Count -eq 20) 'Porch accents'
Check-Map ($xml.SelectNodes("//ProtectedString[contains(.,'拱门') or contains(.,'红砖路')]").Count -eq 0) 'Old guide text'
Write-Output 'PASS: open 11.2-stud sight lines, 6.4-stud stone paths, gable, porch, pickets and guide'
# Check the footprint of the props, not just the position of their centres.
$decor=@('BarrowTray','ProduceCrate','WateringCan','FlowerBed','ShrubBase','Boulder','Rock','Stem','Streetlight','Trunk')
$clusterParts=foreach($type in $decor){Get-Parts $garden $type}
$sites=$garden.SelectNodes("Item[starts-with(Properties/string,'Stamp_') or Properties/string='JoinTombstone']/Properties")
foreach($part in $clusterParts){
    $x=[double]$part.CoordinateFrame.X
    $z=[double]$part.CoordinateFrame.Z
    $w=$part.Vector3.X/2
    $d=$part.Vector3.Z/2
    $dx=[Math]::Abs($x-88*[Math]::Round($x/88))
    $az=[Math]::Abs($z)
    Check-Map ($dx-$w -gt 4.4 -or $az+$d -lt 51.6 -or $az-$d -gt 122.4) "Approach or rear steps obstructed at $x $z"
    Check-Map ([Math]::Abs($x)-$w -gt 12.8 -or $az-$d -gt 4.4) "Arrival obstructed at $x $z"
    foreach($site in $sites){
        $cx=[Math]::Abs($x-[double]$site.CoordinateFrame.X)-$w
        $cz=[Math]::Abs($z-[double]$site.CoordinateFrame.Z)-$d
        Check-Map ($cx -gt 6 -or $cz -gt 7) "Interaction obstructed at $x $z"
    }
}
foreach($area in @(@(-183.2,-24.8),@(31.2,-78.4),@(58.4,96))){
    Check-Map (@(Select-Near BarrowTray $area[0] $area[1] 16 16).Count -eq 1) 'Work site missing its wheelbarrow'
}
Write-Output 'PASS: grouped tools, open arrival, clear paths, flower stamps and registration markers'
Write-Output 'PASS: 10 terraces, ramp endpoints, 120 steps, road buffers, isolated tombstones, beacons, 5 landmarks, balcony'
# Place-specific functional checks. Use the exported geometry, not the build inputs.
$fixtures=@{Floorboard=528; Runner=1312; Cushion=1312; Curtain=1312; BrassArm=1088; Worktop=784; GardenGlass=1568; Ember=288; Hearth=848}
foreach($name in $fixtures.Keys){
    $surface=@(Get-Parts $house $name)
    Check-Map ($surface.Count -gt 0) "Missing finish $name"
    foreach($item in $surface){
        Check-Map ($item.SelectSingleNode("token[@name='Material']").InnerText -eq $fixtures[$name]) "Wrong finish on $name"
    }
}
foreach($part in 'Icebox','PottingBench','Snail','TrophyCup','SofaArm','PlanterDivider','FanPane','WaterJug','HarvestLath'){
    Check-Map (@(Get-Parts $house $part).Count -gt 0) "Missing room detail $part"
}
foreach($part in 'Corbel','RolledCap','BrickSeam','FanStone','WindowHood'){
    Check-Map (@(Get-Parts $garden $part).Count -gt 0) "Missing facade detail $part"
}
foreach($light in 'HearthGlow','CounterLight','TaskLight'){
    Check-Map ($house.SelectNodes("Item/Item[@class='PointLight' and Properties/string='$light']").Count -eq 1) "Missing $light"
}
$mezz=Get-Parts $house Mezzanine
$edgeZ=[double]$mezz.CoordinateFrame.Z-$mezz.Vector3.Z/2
$level=[double]$mezz.CoordinateFrame.Y+$mezz.Vector3.Y/2
function Confirm-Route($x,$y,$z){
    foreach($p in $solids){
        $cf=$p.CoordinateFrame
        $v=$p.Vector3
        if([Math]::Abs([double]$cf.X-$x) -ge 1.55+$v.X/2){continue}
        if([Math]::Abs([double]$cf.Z-$z) -ge 1.55+$v.Z/2){continue}
        if([double]$cf.Y-$v.Y/2 -ge $y+6.4 -or [double]$cf.Y+$v.Y/2 -le $y+.05){continue}
        throw "Blocked villa path at $x $y $z by $($p.string.InnerText)"
    }
}
$solids=$house.SelectNodes("Item[@class='Part' and Properties/bool[@name='CanCollide']='true' and Properties/CoordinateFrame/Z < 41 and Properties/string!='GalleryStair' and Properties/string!='StairLanding' and Properties/string!='Mezzanine']")
foreach($spawn in (Get-Parts $house GallerySpawn)){
    Confirm-Route ([double]$spawn.CoordinateFrame.X) 0 ([double]$spawn.CoordinateFrame.Z)
}
foreach($z in -35,-25,-15,-5,5,15,25,32,37){Confirm-Route 16000 0 $z}
foreach($s in -1,1){
    $landing=@(Get-Parts $house StairLanding | Where-Object {([double]$_.CoordinateFrame.X-16000)*$s -gt 0})
    Check-Map ($landing.Count -eq 1) 'One landing per side'
    $p=$landing[0]
    $corner=([double]$p.CoordinateFrame.Y+$p.Vector3.Y/2)
    $startX=([double]$p.CoordinateFrame.X-16000)*$s-$p.Vector3.X/2
    $endZ=[double]$p.CoordinateFrame.Z+$p.Vector3.Z/2
    $steps=@(Get-Parts $house GalleryStair | Where-Object {([double]$_.CoordinateFrame.X-16000)*$s -gt 0} | Sort-Object {[double]$_.CoordinateFrame.Y})
    Check-Map ($steps.Count -eq 24 -and [Math]::Abs($corner-4.8) -lt .001) 'Two flights with half-height landing'
    foreach($i in 0..23){
        $step=$steps[$i];$cf=$step.CoordinateFrame;$v=$step.Vector3
        $top=[double]$cf.Y+$v.Y/2
        Check-Map ([Math]::Abs($top-($i+1)*.4) -lt .001 -and $step.SelectSingleNode("bool[@name='CanCollide']").InnerText -eq 'true') 'Walkable rise'
        if($i -lt 12){
            Check-Map ([Math]::Abs(([double]$cf.X-16000)*$s+$v.X/2+(11-$i)*.9-$startX) -lt .001 -and $cf.Z -eq $p.CoordinateFrame.Z -and $v.Z -eq 8 -and $v.X -eq .9) 'Lower flight seam'
        }else{
            Check-Map ([Math]::Abs([double]$cf.Z-$v.Z/2-($i-12)*.9-$endZ) -lt .001 -and $cf.X -eq $p.CoordinateFrame.X -and $v.X -eq 8 -and $v.Z -eq .9) 'Upper flight seam'
        }
        Confirm-Route ([double]$cf.X) $top ([double]$cf.Z)
    }
    Check-Map ([Math]::Abs([double]$cf.Z+$v.Z/2-$edgeZ) -lt .001 -and [Math]::Abs($level-$top) -lt .001) 'Flush gallery connection'
    Confirm-Route ([double]$cf.X) $corner ([double]$p.CoordinateFrame.Z)
    Confirm-Route ([double]$cf.X) $top ($edgeZ+1.6)
}
Check-Map (@(Get-Parts $house Baluster).Count -gt 30 -and [Math]::Abs([double](Get-Parts $house ViewSign).CoordinateFrame.X-16000) -gt 30) 'Open gallery and unobstructed central window'
Write-Output 'PASS: V12 divided rooms, finishes, lamps, entry, 48 stair seams, turns, headroom and gallery openings'
# Inset gameplay bounds must be paired with their physical turf and side entrance.
$width=224*2/15
$depth=160*2/15
$start=$width*7/24
Check-Map ($xml.SelectNodes("//Item[@class='Lighting']").Count -eq 1) 'Lighting must be unique'
# Compare the exported base swatches in sRGB (not photometric scene luminance).
function Get-MeanLuma($doc,$name){
    $pixels=$doc.SelectNodes("//Item[Properties/string='$name']/Properties/Color3uint8")
    $sum=0
    foreach($node in $pixels){
        $c=[long]$node.InnerText
        $sum+=.2126*(($c -shr 16) -band 255)+.7152*(($c -shr 8) -band 255)+.0722*($c -band 255)
    }
    $sum/$pixels.Count
}
$baseline=[xml](Get-Content (Join-Path $PSScriptRoot 'PlantDuel-Highlands-V47.rbxlx') -Raw)
$previous=[xml](Get-Content (Join-Path $PSScriptRoot 'PlantDuel-Highlands-V52.rbxlx') -Raw)
foreach($name in 'LawnCheck','PathSlab','DeckPlank','Turf'){
    $old=if($name -in 'LawnCheck','PathSlab'){Get-MeanLuma $previous $name}else{Get-MeanLuma $baseline $name}
    $new=Get-MeanLuma $xml $name
    $gain=$new/$old-1
    if($name -eq 'Turf'){ Check-Map ($gain -lt -.05 -and $gain -gt -.2) 'Exterior contrast' }
    elseif($name -eq 'LawnCheck'){Check-Map ($gain -gt -.105 -and $gain -lt -.045) 'Gentler fallback turf'}
    elseif($name -eq 'PathSlab'){Check-Map ($gain -gt -.05 -and $gain -lt -.03) 'Gentler court stone'}
    else {Check-Map ([math]::Abs($gain) -lt .04) "Brightness $name"}
    Write-Output ('{0} sRGB luma {1:N1} to {2:N1}, {3:P1}' -f $name,$old,$new,$gain)
}
function Get-GrassValues($doc){
    $values=foreach($node in $doc.SelectNodes("//Item[Properties/string='LawnCheck']/Properties/Color3uint8")){
        $c=[long]$node.InnerText
        .2126*(($c -shr 16) -band 255)+.7152*(($c -shr 8) -band 255)+.0722*($c -band 255)
    }
    $values
}
function Get-GrassVariation($doc) {
    # Each court stores nine columns of six tiles. Compare only shared edges.
    $values=@(Get-GrassValues $doc)
    Check-Map ($values.Count -eq 540) 'Expected 540 grass tiles'
    $total=0.0
    $count=0
    for($i=0;$i -lt $values.Count;$i++){
        if($i%6 -ne 5){$total+=[math]::Abs($values[$i]-$values[$i+1]);$count++}
        if($i%54 -lt 48){$total+=[math]::Abs($values[$i]-$values[$i+6]);$count++}
    }
    Check-Map ($count -eq 930) 'Court seams'
    $total/$count
}
function Get-GrassRange($doc){
    $extrema=Get-GrassValues $doc | Measure-Object -Minimum -Maximum
    $extrema.Maximum-$extrema.Minimum
}
$v0=Get-GrassVariation $previous
$v1=Get-GrassVariation $xml
$values=@(Get-GrassValues $xml)
$periphery=Get-MeanLuma $xml Turf
$centreMeans=@()
$edgeMeans=@()
for($k=0;$k -lt 10;$k++){
    $core=@();$mids=@();$rim=@()
    for($i=0;$i -lt 9;$i++){
        for($j=0;$j -lt 6;$j++){
            $v=$values[$k*54+$i*6+$j]
            if($i -in 0,8 -or $j -in 0,5){$rim+=$v}
            elseif($i -in 3,4,5 -and $j -in 2,3){$core+=$v}
            else{$mids+=$v}
        }
    }
    $middle=($mids|Measure-Object -Average).Average
    $outer=($rim|Measure-Object -Average).Average
    $centre=($core|Measure-Object -Average).Average
    Check-Map ($centre -gt $middle+2 -and $middle -gt $outer+5 -and $outer -gt $periphery+10) "Court $k has no distinct layers"
    $centreMeans+=$centre
    $edgeMeans+=$outer
}
Check-Map ($v1 -lt 7.6 -and (Get-GrassRange $xml) -lt 32) 'Harsh mowing edges'
Write-Output ('Luma centre {0:N2}, edge {1:N2}, exterior {2:N2}. 930 seams {3:N2} to {4:N2}' -f ($centreMeans|Measure-Object -Average).Average,($edgeMeans|Measure-Object -Average).Average,$periphery,$v0,$v1)
foreach($name in 'RootLine','EarthSeam','SodLip','MowShoulder','RailRecess','CutEarth','TurfCap','SwardPatch','GrassNotch','Hillock','RockShade','BedShade'){
    $items=@(Get-Parts $garden $name)
    $min=if($name -in 'Hillock','RockShade'){20}elseif($name -eq 'SwardPatch'){520}else{40}
    Check-Map ($items.Count -ge $min) "Missing ground detail $name"
    foreach($tile in $items){
        Check-Map ($tile.SelectNodes("bool[(@name='CanTouch' or @name='CanCollide' or @name='CanQuery' or @name='CastShadow') and .='false']").Count -eq 4) "Unsafe $name"
    }
}
foreach($query in "//Item[@class='PointLight']","//Item[Properties/string='DuelBounds']"){
    $a=$xml.SelectNodes($query)
    $b=$baseline.SelectNodes($query)
    Check-Map ($a.Count -eq $b.Count -and $a.Count -gt 0) "Changed $query count"
    for($i=0;$i -lt $a.Count;$i++){Check-Map ($a[$i].OuterXml -ceq $b[$i].OuterXml) "Changed $query"}
}
Write-Output 'PASS: V47 point lights and court planes preserved'

Check-Map (@(Get-Parts $garden DriftingPollen).Count -eq 5) 'One pollen speck per station'
Check-Map (@(Get-Parts $garden StoneJoint).Count -eq 160) 'Shaded stone seams'
foreach($name in 'PlantMotion','CourtPath','DisplayPanel'){
    $query="//Item[Properties/string='$name']"
    $before=$baseline.SelectSingleNode($query)
    $after=$xml.SelectSingleNode($query)
    $actual=$after.OuterXml
    if($name -eq 'PlantMotion'){
        # Stem bindings and contact envelopes changed after V47. Compare
        # the entire movement integration and rosette transforms with V47.
        $movement='(?s)function Motion.travel\(.*?(?=-- The crown rides)'
        $old=[regex]::Match($before.OuterXml,$movement)
        $new=[regex]::Match($actual,$movement)
        Check-Map ($old.Success -and $new.Success -and $old.Value -ceq $new.Value) 'Motion.travel differs from V47'
        continue
    }
    if($name -eq 'CourtPath') {
        $actual=$actual.Replace('elseif e.kind=="bowl" or e.kind=="turn" then','elseif e.kind=="bowl" then')
    }
    Check-Map ($before -and $after -and $before.OuterXml -ceq $actual) "V47 model or battle code changed: $name"
}
Write-Output 'PASS: V47 travel, rotation, flex, grounded leaf pivot and display panel, path only adds turn events'
$sun=$xml.SelectSingleNode("//Item[@class='Lighting']/Properties")
Check-Map ($sun.SelectSingleNode("string[@name='TimeOfDay']").InnerText -eq '10:00:00' -and $sun.bool.InnerText -eq 'true') 'Morning sunlight'
Check-Map ($sun.SelectSingleNode("float[@name='Brightness']").InnerText -eq '2.00' -and $sun.SelectSingleNode("float[@name='ShadowSoftness']").InnerText -eq '0.95') 'Sunlight and shadows'
$finishes=@{LawnCheck=1280; DeckPlank=512; PavingStone=816; BoardPin=1088; CornerRim=256; CornerLight=256}
foreach($name in $finishes.Keys){
    $all=@(Get-Parts $garden $name)
    Check-Map ($all.Count -ge 40) "Missing $name"
    foreach($part in $all){
        Check-Map ($part.SelectSingleNode("token[@name='Material']").InnerText -eq $finishes[$name] -and $part.SelectSingleNode("bool[@name='CanCollide']").InnerText -eq 'false') "Surface $name"
    }
}
foreach($name in 'EdgeBlade','JointMoss','DryLeaf','WornGrass','FieldPebble','SlabBevel'){
    $all=@(Get-Parts $garden $name)
    Check-Map ($all.Count -ge 10) "Missing $name"
    foreach($part in $all){
        Check-Map ($part.SelectSingleNode("bool[@name='CanCollide']").InnerText -eq 'false') "Decoration blocks movement $name"
        Check-Map ([Math]::Abs([Math]::Abs([double]$part.CoordinateFrame.Z)-96) -gt 9.1) "Keep centre open $name"
    }
}
Write-Output 'PASS: V85 morning light, turf, stone, timber, hardware and clear lanes'
$fields=@(Get-Parts $garden DuelBounds)
Check-Map ($fields.Count -eq 10) 'Expected one gameplay plane per plot'
foreach($field in $fields){
    $center=$field.CoordinateFrame
    $x=[double]$center.X;$z=[double]$center.Z
    $petals=@(Select-Near MorningPetal $x $z 18 11)
    Check-Map ($petals.Count -eq 4) 'One petal per planter'
    foreach($p in $petals){
        Check-Map ([Math]::Abs([double]$p.CoordinateFrame.X-$x)-.48 -gt $width/2+1) 'Keep petals out of play'
    }
    $spring=@{SpringBlade=16;CutGrass=32;Primrose=8;SpringHeart=4}
    foreach($kind in $spring.Keys){
        $bits=@(Select-Near $kind $x $z 15 11)
        Check-Map ($bits.Count -eq $spring[$kind]) "$kind count per field"
        foreach($part in $bits){
            Check-Map ([math]::Abs([double]$part.CoordinateFrame.Z-$z) -gt 9 -and $part.SelectNodes("bool[(@name='CanTouch' or @name='CanCollide' or @name='CanQuery' or @name='CastShadow') and .='false']").Count -eq 4) "Spring decoration outside firing lane $kind"
        }
    }
    $sod=@(Select-Near LawnCheck $x $z ($width/2) ($depth/2))
    Check-Map ($sod.Count -eq 54) 'Nine columns and six rows'
    foreach($tile in $sod){
        Check-Map ([math]::Abs([double]$tile.Vector3.X-$width/9) -lt .0001 -and [math]::Abs([double]$tile.Vector3.Z-$depth/6) -lt .0001) 'Grass fits the live area'
    }
    $surface=Select-Near JoinPad $x $z .001 .001
    Check-Map ([math]::Abs([double]$field.Vector3.X-$width) -lt .0001 -and [math]::Abs([double]$field.Vector3.Z-$depth) -lt .0001) 'Physical battle aspect'
    Check-Map ([Math]::Abs([double]$center.Y-$surface.CoordinateFrame.Y-.296) -lt .001) 'Court height'
    Check-Map ($field.SelectSingleNode("bool[@name='CanCollide']").InnerText -eq 'false' -and $field.SelectSingleNode("float[@name='Transparency']").InnerText -eq '1') 'Bounds must be invisible and non-solid'
    foreach($side in -1,1){
        Check-Map (@(Select-Near Keyline ($x+$width/2*$side) $z .002 .002).Count -eq 1) 'East/west world line'
        Check-Map (@(Select-Near Keyline $x ($z+$depth/2*$side) .002 .002).Count -eq 1) 'North/south world line'
        Check-Map (@(Select-Near StartArc ($x+$start*$side) $z 1.56 1.56).Count -eq 12) 'Launch positions'
        Check-Map (@(Select-Near TeamTile ($x+$start*$side) ($z-$depth/2-2.1) .01 .02).Count -eq 2) 'Sideline avatar tiles'
    }
}
foreach($id in 'Pea','PeaCap','Double','Nut'){
    $plant=$xml.SelectSingleNode("//Item[Properties/string='DuelPlants']/Item[@class='Model' and Properties/string='$id']")
    $parts=$plant.SelectNodes("Item[@class='Part']")
    Check-Map ($parts.Count -gt 25 -and @(Get-Parts $plant Eye).Count -eq 2 -and @(Get-Parts $plant Root).Count -eq 1) "$id model"
    Check-Map ($plant.SelectNodes("Item/Item[@class='SpecialMesh' and Properties/token[@name='MeshType']=3]").Count -eq $parts.Count-1) "$id volumes"
    Check-Map ($plant.SelectNodes("Item[Properties/bool[@name='CanCollide']='true' or Properties/bool[@name='Anchored']='false' or not(Properties/bool[@name='CastShadow']='false')]").Count -eq 0) "$id collision"
    $leaves=if($id -in 'Pea','PeaCap'){1}elseif($id -eq 'Double'){3}else{0}
    Check-Map (@(Get-Parts $plant CrownLeaf).Count -eq $leaves) "$id silhouette"
    $copy=[xml](Get-Content (Join-Path $PSScriptRoot "PlantDuel-V85-$id.rbxmx") -Raw)
    Check-Map ($copy.SelectNodes("/roblox/Item/Item[@class='Part']").Count -eq $parts.Count) "$id standalone model"
}
Check-Map ($null -ne $xml.SelectSingleNode("//Item[@class='ModuleScript' and Properties/string='CourtView']")) 'Court renderer'
Write-Output 'PASS: ten world bounds, lines, rings, spectator pads, four complete matching plant exports'
Check-Map (@(Get-Parts $garden BorderBloom).Count -eq 120) 'Three blooms per planting pocket'
foreach($name in 'Chip','Split'){
    $damage=$xml.SelectNodes("//Item[Properties/string='Nut']/Item[Properties/string='$name' and Properties/float[@name='Transparency']=1]")
    Check-Map ($damage.Count -eq 3) 'Hidden shell damage geometry'
}
foreach($id in 'Harvest','SunLeague','GardenBot','GardenUI','Coconut','Dragon','GardenSkin','GardenCast','GardenFX','MelonSkin','MelonRig','Melon','PlantFace','ShowTiming','ShowEffects','PlantShow','DisplaySettings','DisplayPanel','PlantWear','PlantShape','PlantModels','PlantMotion','CourtPath','CourtAudio','DuelHud','ElementEffects','OrbEffects','ImpactFeedback','CourtSurface','SprayShapes','JuiceEffects','PlantEffects','CourtView','Combat','DuelClient','GardenLife','MeadowCover','Duel'){
    $file=@{Duel='Duel.server';DuelClient='Duel.client';GardenLife='GardenLife.client';MeadowCover='MeadowCover.client'}[$id]
    if(!$file){$file=$id}
    $src=[IO.File]::ReadAllText((Join-Path $PSScriptRoot "src/$file.luau"))
    $embedded=$xml.SelectSingleNode("//Item[Properties/string='$id']/Properties/ProtectedString")
    Check-Map ($embedded -and $embedded.InnerText.Replace("`r","") -ceq $src.Replace("`r","")) "Embedded source mismatch $id"
}
Write-Output 'PASS: V85 planters, hidden shell fractures and embedded client/server code'
$shooter=$xml.SelectSingleNode("//Item[Properties/string='DuelPlants']/Item[Properties/string='Pea']")
Check-Map (@(Get-Parts $shooter HatBill).Count -eq 0 -and @(Get-Parts $shooter CurlTip).Count -eq 1) 'Uncapped default'
$shooter=$xml.SelectSingleNode("//Item[Properties/string='DuelPlants']/Item[Properties/string='PeaCap']")
Check-Map (@(Get-Parts $shooter HatBill).Count -eq 1 -and @(Get-Parts $shooter CapBadge).Count -eq 4) 'Cap fallback'
Write-Output 'PASS: cap and rear brim on compatibility model'
# Check the 64-step turf ramp and 12 accent swatches independently.
$art=$xml.SelectSingleNode("//Item[@class='Folder' and Properties/string='Meadow']")
$palette=$art.SelectSingleNode("Item[Properties/string='Palette']/Properties/string[@name='Value']").InnerText
Check-Map ($palette -cmatch '^[0-9a-f]{456}$') 'Invalid Meadow palette'
for($i=0;$i -lt 10;$i++){
    $raw=$art.SelectSingleNode("Item[Properties/string='Band$i']/Properties/string[@name='Value']").InnerText
    Check-Map ($raw.Length -eq 896*64 -and $raw -cnotmatch '[^\x2A-\x75]') "Invalid Meadow band $i"
}
$expected=@{PathSlab=38;PathJoint=32;VergeLeaf=84;VergeBlade=42;BoxPetal=36;BorderLeaf=24}
$extra=@($expected.Keys)+@('SlabCorner','LimestoneCrack','LimestoneGrain')
foreach($type in $extra){
    $bits=@(Get-Parts $garden $type)
    Check-Map ($bits.Count -gt 0) "Missing $type"
    foreach($bit in $bits){
        Check-Map ($bit.SelectNodes("bool[(@name='CanTouch' or @name='CanCollide' or @name='CanQuery' or @name='CastShadow') and .='false']").Count -eq 4) "Unsafe $type"
        if($type -in 'PathSlab','SlabCorner'){
            $hex=([long]$bit.Color3uint8.InnerText -band 16777215).ToString('x6')
            Check-Map ($hex -in $courtStone -and $bit.token.InnerText -eq 816) 'Unmatched limestone'
        }
    }
}
foreach($field in $fields){
    $x=[double]$field.CoordinateFrame.X; $z=[double]$field.CoordinateFrame.Z
    foreach($type in $expected.Keys){
        $pieces=@(Select-Near $type $x $z 18 15)
        Check-Map ($pieces.Count -eq $expected[$type]) "Unexpected $type count near $x / $z"
        foreach($bit in $pieces){
            Check-Map ([Math]::Abs([double]$bit.CoordinateFrame.X-$x) -gt 13.6 -or [Math]::Abs([double]$bit.CoordinateFrame.Z-$z) -gt 9.4) "Centre obstructed by $type"
        }
    }
}
Write-Output 'PASS: 896 x 640 lawn, 380 slabs, 420 leaf fans and 120 flowers outside the centre'
$prior=[xml](Get-Content (Join-Path $PSScriptRoot 'PlantDuel-Highlands-V84.rbxlx') -Raw)
function Measure-Meadow($source,$expected) {
    $cover=$source.SelectSingleNode("//Item[@class='Folder' and Properties/string='Meadow']")
    $ramp=$cover.SelectSingleNode("Item[Properties/string='Palette']/Properties/string[@name='Value']").InnerText
    Check-Map ($ramp.Length -eq 6*$expected) 'Invalid swatch count'
    $weights=[int[]]::new($expected)
    foreach($band in $cover.SelectNodes("Item[starts-with(Properties/string[@name='Name'],'Band')]/Properties/string[@name='Value']")){
        foreach($ch in $band.InnerText.ToCharArray()){$weights[[int]$ch-42]++}
    }
    Check-Map (($weights|Measure-Object -Sum).Sum -eq 896*640) 'Meadow coverage'
    $luma=0
    for($i=0;$i -lt $expected;$i++){
        $rgb=[Convert]::ToInt32($ramp.Substring($i*6,6),16)
        $v=.2126*($rgb -shr 16)+.7152*(($rgb -shr 8) -band 255)+.0722*($rgb -band 255)
        if($i -lt 64){
            Check-Map ($v -gt 79 -and $v -lt 208 -and (!$i -or $v -ge $lastLuma)) "Ramp reversal or clipping at $i"
            $lastLuma=$v
        } else { Check-Map ($weights[$i] -gt 0 -and $v -lt 240) "Unused or overexposed flower $i" }
        $luma+=$weights[$i]*$v
    }
    if($expected -eq 76){
        $accent=($weights[64..75]|Measure-Object -Sum).Sum
        Check-Map ($accent -gt 1200 -and $accent -lt 3200) 'Sparse border flowers'
        for($band=3;$band -le 6;$band++){
            $raw=$cover.SelectSingleNode("Item[Properties/string='Band$band']/Properties/string[@name='Value']").InnerText
            foreach($y in 0..63){
                Check-Map ($raw.Substring($y*896+114,668) -cnotmatch '[j-u]') 'Keep launch points and centre free of flowers'
            }
        }
    }
    return $luma/(896*640)
}
$oldLuma=Measure-Meadow $prior 64
$newLuma=Measure-Meadow $xml 76
Check-Map ($newLuma -gt 150 -and $newLuma -le $oldLuma -and $newLuma -ge .95*$oldLuma) 'Soft printed turf'
Write-Output ('PASS Meadow sRGB luma {0:N2} to {1:N2}, restrained flowers and clean centre' -f $oldLuma,$newLuma)

foreach($id in 'DuelPlants','Harvest','Coconut','Duel','Combat','SunLeague','GardenUI','DuelClient','Melon','GardenBot','CourtPath','GardenLife','MeadowCover','PlantFace','PlantShape','MelonSkin','Workspace','Lighting','PlantMotion','PlantWear'){
    $q="//Item[Properties/string='$id']"
    Check-Map ($prior.SelectSingleNode($q) -and $xml.SelectSingleNode($q) -and $prior.SelectSingleNode($q).OuterXml -ceq $xml.SelectSingleNode($q).OuterXml) "Unexpected gameplay or template change in $id"
}
function Get-CardSource($doc){
    $source=$doc.SelectSingleNode("//Item[Properties/string='DuelClient']/Properties/ProtectedString").InnerText
    $start=$source.IndexOf('local profiles=')
    $source.Substring($start,$source.IndexOf('local desc=label(card')-$start+170)
}
Check-Map ((Get-CardSource $prior) -ceq (Get-CardSource $xml)) 'Card layout changed'
foreach($name in 'AppleCrown','SunlitCrown','AppleLeaves','BankSod','TerraceHolly','FinialPetal','FruitLeaf','MelonBand','MushroomCap'){
    $parts=$garden.SelectNodes("Item[Properties/string='$name']")
    Check-Map ($parts.Count -gt 0) "No $name"
    foreach($p in $parts){
        Check-Map ($p.SelectSingleNode("Item[@class='SpecialMesh']") -and $p.SelectNodes("Properties/bool[(@name='CanTouch' or @name='CanQuery' or @name='CanCollide') and .='false']").Count -eq 3) "Invalid scenery $name"
    }
}
$slow=$xml.SelectSingleNode("//Item[Properties/string='Sunbeams']/Properties/float[@name='Intensity']")
Check-Map ([double]$slow.InnerText -eq .003 -and $sun.SelectSingleNode("Color3[@name='OutdoorAmbient']/R").InnerText -eq '0.64') 'Unexpected glare or ambient'
Check-Map (@(Get-Parts $house WovenPetal).Count -eq 24 -and @(Get-Parts $house ScallopedAwning).Count -eq 11) 'Missing villa accents'
$signatures=@{}
foreach($field in $fields) {
    $cent=$field.CoordinateFrame
    $colors=@(Select-Near BoxPetal ([double]$cent.X) ([double]$cent.Z) 18 15|ForEach-Object {$_.Color3uint8.InnerText}|Sort-Object -Unique)
    Check-Map ($colors.Count -eq 2) 'Flowers need a main and secondary shade'
    $signatures[$colors -join '-']=$true
}
Check-Map ($signatures.Count -eq 10) 'Expected ten distinct garden themes'
Write-Output 'PASS: V85 arena themes, rounded landscape and lobby. V84 scenery, legacy templates and unaffected systems preserved.'
foreach($id in 'CourtSurface','ImpactFeedback','JuiceEffects','PlantEffects','ElementEffects','OrbEffects'){
    $body=$xml.SelectSingleNode("//Item[Properties/string='$id']/Properties/ProtectedString").InnerText
    Check-Map ($body -notmatch 'ImpactInk|ImpactStar|ImpactArc|JuiceStreak|WhiteCore|ArcCore') "Legacy line or flash in $id"
    Check-Map ($body -notmatch 'JuiceStain|JuiceSpot|JuiceRim|ElementPrint|ElementSpot') "Ground residue in $id"
}
Write-Output 'PASS: V85 clean turf and reduced glare'
