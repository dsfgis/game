# The ridge runs east-west. Both faces of the cottage are detailed for a walk-around view.
$null=Block CottageFloor -54 .38 0 32 .76 30 'd39662' 528
$null=Block WestWall -69.5 7.8 0 1 15 30 'ffe4ac'
$tiles=@('ec6334','da492b','f77838','e85428','fc8748')
foreach($side in -1,1) {
    if($side -eq -1) {
        foreach($wing in -64,-44){$null=Block SideWall $wing 7.8 -14.5 12 15 1 'ffe4ac'}
    } else {$null=Block SideWall -54 7.8 14.5 32 15 1 'ffe4ac'}
    $null=Block DoorSide -38.5 7.8 (10*$side) 1 15 10 'ffe4ac'
    for($row=0;$row -lt 3;$row++) {
        for($n=0;$n -lt 8;$n++) {
            Detail PlinthBrick (-67.8+3.92*$n+($row%2)*.6) (.9+$row*.9) (15.05*$side) 3.75 .78 .32 'bd8064'
        }
    }
    foreach($wx in -62,-47) {
        Detail WindowCasing $wx 8.4 (15.13*$side) 7.2 7 .5 '864d36'
        Detail WindowGlass $wx 8.4 (15.47*$side) 6.3 6.1 .24 '71c6ef'
        Detail WindowMullion $wx 8.4 (15.65*$side) .36 6.4 .3 'fff0c3'
        Detail WindowCrossbar $wx 8.4 (15.65*$side) 6.5 .36 .3 'fff0c3'
        Detail WindowSill $wx 4.8 (15.4*$side) 7.8 .48 1.2 'cb8850'
    }
    Detail Eave -54 14.7 (16.5*$side) 35 .8 1 '713e32'
    $slope=[Math]::PI/6*$side
    $null=Block RoofDeck -54 19.05 (8.5*$side) 35 1.0 19.9 '91452f' 512 'Part' $slope
    for($row=0;$row -lt 7;$row++) {
        $distance=1.22+2.46*$row
        for($n=0;$n -lt 9;$n++) {
            $shade=$tiles[($n*3+$row*2+($n%3)*$row)%5]
            Detail TerracottaTile (-69.6+3.92*$n) (24.6-.57735*$distance) ($distance*$side) 3.82 .62 3.03 $shade (30*$side)
        }
    }
    foreach($end in -70.1,-37.9) {
        Detail Bargeboard $end 19.1 (8.5*$side) .85 1.0 20 '874630' (30*$side)
    }
    Detail DoorJamb -37.85 5.65 (5.15*$side) 1 10.8 .72 '985538'
    Detail GableBrace -37.5 18.05 (3.6*$side) .52 .65 9.8 '945336' (-42*$side)
}
for($r=0;$r -lt 10;$r++) {
    $width=29-2.85*$r
    foreach ($end in -69.8,-38.25) {
        Detail GableInfill $end (15.4+$r*.84) 0 .65 .86 $width 'ffe3a8'
    }
}
Detail KingPost -37.35 19.6 0 .65 8.2 .7 '86482e'
Detail TieBeam -37.35 15.4 0 .8 .9 30 '99593b'
$null=Block DoorHeader -38.5 13.1 0 1 4.6 10 'ffe4ac'
Detail OpenDoor -42 5.55 -4.6 7.1 10 .48 'da8649'
Detail DoorHandle -44.6 5.1 -4.22 .5 .5 .45 'ffcd52'
Detail PorchMat -35 .39 0 3.8 .15 7 'd88b4b'
Detail LanternBracket -37.2 9 6.5 1.8 .4 .5 '784834'
Detail PorchLantern -36.55 8.1 6.5 1.14 1.55 1.12 'ffd75c'
Detail LanternCap -36.55 9 6.5 1.5 .46 1.5 '795345'
Detail Downspout -37.48 7.5 15.35 .55 14.5 .55 'e4e4cb'
Detail SpoutFoot -36.8 .58 15.35 1.8 .64 .65 'c5cec4'
for($n=0;$n -lt 9;$n++) {Detail RidgeCap (-69.6+3.92*$n) 24.8 0 3.84 1.1 1.8 'ff9650'}
$null=Block Chimney -62 23 -6 3.8 10 4.1 'bb7954' 848
foreach($y in 20,22,24,26) {Detail ChimneyCourse -62 $y -6 3.95 .22 4.25 'e7b985'}
Detail ChimneyCap -62 28 -6 4.8 1 5 'a66850'
Detail ChimneyOpening -62 28.56 -6 3.3 .14 3.5 '694237'
Clear-Part (Block CottageSpawn -54 .95 0 8 .4 8 'ffffff' 256 'SpawnLocation')
# Large staggered paving slabs surround the cottage and form the umbrella patio.
for($i=0;$i -lt 9;$i++) {for($j=0;$j -lt 10;$j++) {
    $px=-79+5.9*$i; $pz=-28+5.9*$j
    if($px -gt -68 -and $px -lt -40 -and [Math]::Abs($pz) -lt 13) {continue}
    $tone=@('f3d4a4','ebc998','ffe0b1')[($i+2*$j)%3]
    $null=Block PatioSlab $px .16 $pz 5.82 .32 5.82 $tone 816
}}
for($i=0;$i -lt 6;$i++){ $null=Block WalkStone (-25+$i*4.4) .25 0 4.15 .4 6.1 'ffdda3' 816 }

# Eight pairs of right triangles form a scalloped orange-and-cream parasol.
function Umbrella([double]$x,[double]$z) {
    Detail UmbrellaPole $x 6 $z .45 12 .45 'e3a360'
    for($i=0;$i -lt 8;$i++) {
        $yaw=45*$i
        $a=$yaw*[Math]::PI/180
        $cloth=@('ff8532','fff2bf')[$i%2]
        # Each wedge rises toward its wide vertical face. Rotate adjacent halves
        # onto the plane from the canopy apex to the midpoint of the outer edge.
        foreach($sign in -1,1) {
            $radius=6.5; $run=$radius*[Math]::Cos([Math]::PI/8)
            $half=$radius*[Math]::Sin([Math]::PI/8); $drop=2.8
            $length=[Math]::Sqrt($run*$run+$drop*$drop)
            $tx=[Math]::Cos($a); $tz=-[Math]::Sin($a)
            $rx=[Math]::Sin($a); $rz=[Math]::Cos($a)
            $ux=-$rx*$run/$length; $uy=$drop/$length; $uz=-$rz*$run/$length
            $vx=-$sign*$tx; $vz=-$sign*$tz
            $cx=$x+$rx*$run/2+$sign*$tx*$half/2
            $cz=$z+$rz*$run/2+$sign*$tz*$half/2
            $wedge=Block CanopyPanel $cx 11.6 $cz .22 $length $half $cloth 272 'WedgePart'
            $frame=$wedge.SelectSingleNode('Properties/CoordinateFrame')
            $axes=@(($uy*$vz),$ux,$vx,($uz*$vx-$ux*$vz),$uy,0,(-$uy*$vx),$uz,$vz)
            $nodes=$frame.SelectNodes('*[starts-with(name(),"R")]')
            for($k=0;$k -lt 9;$k++) {$nodes[$k].InnerText=[Xml.XmlConvert]::ToString([double]$axes[$k])}
        }
    }
    Detail Finial $x 13.2 $z .65 .8 .65 'df7340'
}
Umbrella -57 -23
Detail PatioTable -57 4 -23 6.4 .55 5 '687185'
Detail TableFoot -57 1.9 -23 .85 3.7 .85 '685750'
foreach($x in -62,-52) {
    $dir=[Math]::Sign($x+57)
    Detail ChairSeat $x 2 -23 3 .6 3.2 '5c7484'
    Detail ChairBack ($x+1.4*$dir) 3.5 -23 .5 3.2 3.2 '536478'
    foreach($leg in -1,1) {Detail ChairLeg $x 1 (-23+$leg*1.2) 2.7 2 .35 '795d50'}
}
foreach($leg in -1,1) {Detail GrillLeg (-62+$leg) 1.9 23 .4 3.8 .5 '665b59' 0 0 (-12*$leg)}
Detail BarbecueBowl -62 4.2 23 4.1 1.7 3.7 'db4832'
Detail BarbecueLid -62 5.35 23 3.5 .9 3.2 'ff6440'
Detail GrillGrip -62 6.05 23 1.35 .45 .55 '69514a'
foreach($wheel in @(@(-34,18,1.6),@(-31,16,.98),@(-31,19,.98))) {
    $x,$z,$r=$wheel
    $part=Block TricycleWheel $x ($r+.3) $z .54 (2*$r) (2*$r) '625366' 272 'Part'
    $token=$place.CreateElement('token');$token.SetAttribute('name','shape');$token.InnerText='2'
    [void]$part.SelectSingleNode('Properties').AppendChild($token)
}
Detail TrikeFrame -32.4 2 18 4.1 .55 .6 'ff5999' 0 0 -12
Detail TrikeFork -34 2.8 18 .45 3.6 .45 'eb4d90'
Detail Handlebar -34 4.6 18 2.1 .4 .45 '6e6471'
Detail Saddle -31.4 2.8 18 1.4 .45 1.4 'a64778'
for($i=0;$i -lt 20;$i++) {
    $a=$i*[Math]::PI/10
    Detail HoseLoop (-43+3.7*[Math]::Cos($a)) .55 (21+3.7*[Math]::Sin($a)) .48 .46 1.32 'ffcb35' 0 (-$i*18)
}
Detail HoseEnd -38.5 .5 22 3.7 .46 .48 'ffcb35' 0 -20
# Street-facing windows and stepped brickwork beside the recessed entry.
foreach($side in -1,1) {
    $z=10*$side
    Detail FrontCasing -37.81 7.4 $z .55 6.2 4.4 '935637'
    Detail FrontGlass -37.47 7.4 $z .23 5.4 3.65 '75c9fa'
    Detail FrontMullion -37.28 7.4 $z .24 5.5 .33 'ffedbb'
    Detail FrontTransom -37.25 8.5 $z .24 .36 3.8 'ffedbb'
    Detail FrontSill -37.4 4.2 $z 1.15 .55 5 'cb8451'
    for($r=0;$r -lt 3;$r++) {for($k=0;$k -lt 3;$k++) {
        Detail ApronBrick -37.85 (.9+.9*$r) (($k*3.18+6.7)*$side) .39 .79 3.05 'c78c6a'
    }}
    Detail EntryCorbel -37.65 10.5 (4.55*$side) .94 1.25 1.12 'ae6a40'
}
Detail EntryCrown -37.68 11.05 0 .95 .8 10.4 'a9643f'
# Lean a timber ladder against the far fence beside the shade garden.
foreach($dx in -1.5,1.5) {Detail LadderRail (-56+$dx) 4.3 -67.4 .52 8.6 .62 'cd884d' -18}
for($r=0;$r -lt 6;$r++){Detail LadderRung -56 (1.2+$r*1.22) (-66.4-$r*.39) 3.1 .43 .52 'efb875'}
