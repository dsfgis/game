# East service road. Only the two continuous asphalt slabs collide on the lanes.
foreach($direction in -1,1) {
    $cx=272+4*$direction
    $laneName=if($direction -eq -1){'NorthboundLane'}else{'SouthboundLane'}
    $null=Block $laneName $cx .32 0 8 .45 384 '8392a7' 1376
    $null=Block RoadShoulder (272+9*$direction) .23 0 2 .32 385 'e5dec1' 816
    for($z=-168;$z -le 168;$z+=28){
        Detail ArrowStem $cx .554 $z .46 .015 3.2 'fff0bc'
        foreach($wing in -1,1) {
            Detail ArrowWing ($cx+.48*$wing) .554 ($z+.95*$direction) .46 .015 1.7 'fff0bc' 0 (-38*$direction*$wing)
        }
    }
}
for($z=-187;$z -lt 192;$z+=10){Detail LaneDash 272 .56 $z .28 .018 5 'fff3c4'}
foreach($z in -153,-77,-14,67,142){
    Detail Drain 282 .41 $z 1.7 .13 3 '68747a'
    foreach($slot in -1,0,1){Detail GrateSlot 282 .49 ($z+$slot*.74) 1.25 .05 .19 '414a50'}
}
function Wheel([double]$x,[double]$y,[double]$z,[double]$radius) {
    $part=Block RubberWheel $x $y $z .65 (2*$radius) (2*$radius) '474454' 272
    $t=$place.CreateElement('token');$t.SetAttribute('name','shape');$t.InnerText='2'
    [void]$part.SelectSingleNode('Properties').AppendChild($t)
    Detail Hub $x $y $z .8 (.73*$radius) (.73*$radius) 'b9b5a3'
}
function GardenBarrow([double]$x,[double]$z,$paint){
    $beforeCart=$yard.LastChild
    Wheel $x 1.32 ($z+3.1) 1.2
    Detail BarrowTray $x 2.65 $z 3.9 .65 4.6 $paint -8
    foreach($side in -1,1){
        Detail TraySide ($x+1.85*$side) 3.35 $z .34 1.5 4.5 $paint -8
        Detail CartHandle ($x+1.18*$side) 2.35 ($z-2.9) .37 .42 6.2 'c38346' 12
        Detail BarrowLeg ($x+1.15*$side) 1.18 ($z-.55) .35 2.2 .4 '69797b'
    }
    Detail TrayNose $x 3.4 ($z+2.15) 4 1.5 .4 $paint
    Detail PottingSoil $x 3.15 ($z+.3) 3.25 .68 3.5 '906641'
    Resize-Group $beforeCart $x .1 $z .48 .48 .48
}
# One tool at each work site. Keep the middle of the lawn clear.
GardenBarrow -229 -31 '43b5ac'
GardenBarrow 39 -98 'da7048'
GardenBarrow 73 120 'edaa45'
# Parked toy troop carrier with canvas cover, divided cab glass and six wheels.
$beforeTruck=$yard.LastChild
Detail TruckFrame 158 2.3 -10 6.8 1.35 15 '5e614b'
Detail Cab 158 4.6 -15 6.6 4.4 4.7 '98ad59'
Detail Windshield 158 5.45 -17.43 5.65 1.82 .2 '91cddd'
Detail WiperPillar 158 5.5 -17.57 .25 2 .14 '687552'
Detail CargoBed 158 3.8 -7.8 6.8 2.7 9 '78884e'
Detail CanvasTop 158 6.45 -7.8 6.6 3.1 9.3 'c9bc83'
Detail CanvasRidge 158 8.2 -7.8 5.3 .7 9.4 'ddd09a'
foreach($side in -1,1){
    foreach($z in -15,-9,-5){Wheel (158+3.45*$side) 1.85 $z 1.7}
    Detail Headlamp (158+2.2*$side) 3.8 -17.48 1 .8 .25 'ffe8a1'
    Detail SideGlass (158+3.36*$side) 5.45 -15 .2 1.8 3.2 '90c5d3'
}
foreach($z in -11,-7,-4){Detail CanvasBand 158 8.55 $z 5.5 .17 .38 'a09670'}
Resize-Group $beforeTruck 158 .1 -10 .48 .48 .48
function Crate([double]$x,[double]$z) {
    $beforeCrate=$yard.LastChild
    Detail ProduceCrate $x 1.8 $z 3.8 3.6 3.8 'be8852'
    foreach($h in .6,3.12){Detail CrateBand $x $h $z 4 .48 4 'e2ab68'}
    Detail DiagonalSlat $x 1.85 ($z+1.95) .47 4.4 .3 'edb777' 0 0 -44
}
Crate 166 -6
Crate -182 -134
# Irregular, shallow overlapping pools with glints and reeds.
foreach($pool in @(@(-75,33),@(83,-35))) {
    $x,$z=$pool
    foreach($lobe in @(@(0,0,10,5),@(3,1,7,5),@(-3,-1,6,4))){
        $lx,$lz,$w,$d=$lobe
        Detail MudBank ($x+$lx) .18 ($z+$lz) ($w+1) .17 ($d+1) 'b0a15e' 0 12
        Detail RainWater ($x+$lx) .30 ($z+$lz) $w .12 $d '62cfe1' 0 12
    }
    Detail WaterGlint $x .38 $z 3.2 .045 .22 'c7f7f0' 0 12
    Tuft ($x-5) ($z-1.7) 1.3
    Tuft ($x+5) ($z+2) 1
}
# A single roadside repair site beside the service lane.
$z=36
Detail DetourBoard 254 2.25 $z 6.6 1.9 .62 'ff973f'
foreach($x in 252,254,256){Detail DetourStripe $x 2.25 ($z+.35) .6 2.05 .12 'fff3d1' 0 0 -22}
foreach($x in 251.7,256.3){Detail BarrierFoot $x .55 $z .7 .8 2.1 '606674'}

foreach($site in @(@(-234,35),@(39,110))){
    $x,$z=$site
    $beforeCan=$yard.LastChild
    Detail WateringCan $x 1.15 $z 2.5 2.2 1.9 '53aa99'
    Detail Spout ($x+1.7) 1.55 $z 2.2 .62 .68 '64c2a1' 0 0 31
    Detail CanHandle ($x-1.4) 1.82 $z .48 1.55 .6 '86d4ac'
    Resize-Group $beforeCan $x .1 $z .46 .46 .46
    Tuft ($x-2.5) ($z+1) .8
}

# Each crossing has its own stationary slab, coplanar with the two moving lanes.
function Add-CrossLanes($left,$right,$z){
    $length=$right-$left
    foreach($direction in -1,1){
        $lane=if($direction -lt 0){'WestboundLane'}else{'EastboundLane'}
        $cz=$z+1.95*$direction
        $null=Block $lane (($left+$right)/2) .37 $cz $length .18 3.9 '8b97ad' 1376
        $arrows=[Math]::Max(1,[Math]::Round($length/23))
        for($i=0;$i -lt $arrows;$i++){
            $ax=$left+($i+.5)*$length/$arrows
            Detail CrossArrow $ax .482 $cz 3.75 .02 .4 'fff0bc'
            foreach($wing in -1,1){
                Detail CrossArrowHead ($ax+1.18*$direction) .483 ($cz+.48*$wing) 1.85 .02 .4 'fff0bc' 0 (35*$direction*$wing)
            }
        }
    }
}
# Both roads lie halfway from the central X axis to their court row.
foreach($side in -1,1){
    $name=if($side -lt 0){'NorthCross'}else{'SouthCross'}
    $z=$side*$courtRowZ/2
    $west=-246
    $east=262
    $cx=($east+$west)/2
    $length=$east-$west
    $null=Block "${name}Verge" $cx .26 $z $length .18 8.9 'e0d7ba' 272
    $halfStop=6.5
    $cursor=$west
    foreach($stop in -220,-110,0,110,220){
        $left=$stop-$halfStop
        if($stop -eq -220){
            $null=Block CrossEnd (($west+$left)/2) .37 $z ($left-$west) .18 7.8 '8b97ad' 1376
        }else{
            Add-CrossLanes $cursor $left $z
        }
        $null=Block CrossStop $stop .37 $z (2*$halfStop) .18 7.8 '8b97ad' 1376
        $cursor=$stop+$halfStop
    }
    # Leave a pull-off before the north/south service road.
    Add-CrossLanes $cursor ($east-8) $z
    $null=Block CrossEnd ($east-4) .37 $z 8 .18 7.8 '8b97ad' 1376
    for($stripe=$west+5;$stripe -lt $east-1.5;$stripe+=9){
        # The dashed centreline ends before each crossing.
        if([Math]::Abs($stripe-110*[Math]::Round($stripe/110)) -lt 8.1){continue}
        Detail CrossRoadDash $stripe .48 $z 3 .025 .22 'f4e2ac'
    }
}
