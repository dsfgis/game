# Plant clusters stay low around the paths; taller silhouettes frame the perimeter.
function Flower($x,$z,$color,$height) {
    $startFlower=$yard.LastChild
    Detail Stem $x ($height/2) $z .23 $height .23 '6ca45e'
    Add-GardenForm Leaf ($x-.39) ($height*.53) $z .95 .27 .49 '8bc96b' 22 -22
    foreach($n in 0,1,2,3,4) {
        $a=$n*[Math]::PI*2/5
        Add-GardenForm Petal ($x+.51*[Math]::Sin($a)) $height ($z+.51*[Math]::Cos($a)) .76 .49 .98 $color ($n*72) 12
    }
    Add-GardenForm Pollen $x ($height+.22) $z .67 .52 .67 'eaba43' 15
    Resize-Group $startFlower $x 0 $z .54 .63 .54
}
function Tuft($x,$z,$size) {
    $size*=.57
    foreach($n in -1,0,1) {
        Add-GardenForm GrassBlade ($x+.38*$size*$n) (.72*$size) $z (.36*$size) (1.6*$size) (.46*$size) '7bbb43' (24*$n) (-24*$n)
    }
}
function Bush($x,$z,$y,$size) {
    $size=[Math]::Min(.82,$size*.69)
    Add-GardenForm ShrubBase $x ($y+.7*$size) $z (3*$size) (1.4*$size) (2.6*$size) '428453' 15
    Add-GardenForm ShrubLeaves ($x-.6*$size) ($y+1.4*$size) $z (2.2*$size) (1.35*$size) (2.1*$size) '66aa51' -14
    Add-GardenForm ShrubTip ($x+.65*$size) ($y+1.6*$size) ($z+.3*$size) (1.4*$size) (1.1*$size) (1.55*$size) '95cb60' 12
}
function Planter([double]$x,[double]$z) {
    $beforePot=$yard.LastChild
    Detail Flowerpot $x 1.2 $z 2.7 2.3 2.7 'e87947'
    Detail PotRim $x 2.35 $z 3.3 .65 3.3 'ffab68'
    Resize-Group $beforePot $x .31 $z .52 .63 .52
    Bush $x $z 1.8 1.3
}
$petals=@('f4f7e5','e98373','f2d88a','eea082')
$plantRng=[Random]::new(815)
function BorderBed([double]$x,[double]$z,$index) {
    # One low, asymmetrical cluster with a restrained accent colour.
    $flip=if($index%2){1}else{-1}
    $size=.72+.42*$plantRng.NextDouble()
    Bush $x $z .1 $size
    Flower ($x-2.22*$flip) ($z+.61) $petals[$index%4] (1.17*$size)
    if($index%4 -eq 1){
        Add-GardenForm GardenBee ($x-2.1*$flip) (1.35+.74*$size) ($z+.61) .38 .22 .23 'efaa39' 30
        Clear-Part $yard.LastChild
    }
    if($index%3 -eq 1){Flower ($x-3.68*$flip) ($z-.57) 'fff7df' .86}
    if($index%3 -ne 2){Tuft ($x+1.82*$flip) ($z-.82) .73}
}
# Broken groups at the edges instead of continuous planted strips.
foreach($side in -1,1){
    $x=-224+$plantRng.Next(0,19)
    while($x -lt 253){
        BorderBed $x ((189+$plantRng.Next(0,4))*$side) $plantRng.Next(12)
        if($plantRng.Next(3) -eq 1){Tuft ($x+6) (191*$side) .88}
        $x+=$plantRng.Next(25,50)
    }
    for($i=0;$i -lt 6;$i++){
        BorderBed (293+$plantRng.Next(-3,5)) (($i*30+12+$plantRng.Next(-8,9))*$side) ($i+1)
    }
}
# Keep the plaza and the sight lines towards the crossings open.
foreach($island in @(@(-202,13),@(-148,-22),@(-119,16),@(-92,-12),@(-61,15),
    @(-35,-31),@(54,14),@(67,-18),@(91,22),@(127,13),@(182,-28),@(232,-9),
    @(-193,-90),@(-128,-152),@(126,151),@(243,84),@(91,-145),@(-138,94))) {
    $x,$z=$island
    $h=.72+.44*$plantRng.NextDouble()
    Flower $x $z $petals[$plantRng.Next(4)] $h
    if($plantRng.Next(2)){Flower ($x+2.12) ($z+1.24) 'fff4b0' ($h*.87)}
    Tuft ($x-1.72) ($z+.65) .68
}
# Small accents at the margins of scenic areas, outside the five walking routes.
foreach($spot in @(@(-189,-112),@(-143,-100),@(-88,-86),@(-31,-121),
    @(-21,-148),@(28,-79),@(79,-128),@(144,-95),@(188,-134),@(203,-71),
    @(-197,98),@(-142,135),@(-78,113),@(-32,80),@(25,136),@(82,94),
    @(146,139),@(180,89),@(239,148),@(-216,-14),@(-187,30),@(-114,-30),
    @(-81,13),@(-42,-17),@(43,-32),@(111,28),@(171,19),@(216,-25))) {
    $x,$z=$spot
    $ix=$plantRng.Next(12)
    if($ix%3 -eq 0){Bush ($x+2.16) ($z-1.33) .1 .86}
    Flower $x $z $petals[$ix%4] (1.04+$plantRng.NextDouble()*.47)
    Flower ($x-1.76) ($z+.81) 'fff0ac' .77
    Tuft ($x+1.4) ($z+.65) .76
}
Planter -240 -15
Planter -240 15
