# Single-family cottage. The front faces +X, with a projecting gable on one side.
$roofRng=[Random]::new(2953)
$tiles=@('bf3625','dd4525','e9582c','fb7134','ee6230','d24025')
function Round-Trim($name,$x,$y,$z,$thickness,$diameter,$paint){
    Detail $name $x $y $z $thickness $diameter $diameter $paint
    $shape=$place.CreateElement('token')
    $shape.SetAttribute('name','shape')
    $shape.InnerText='2'
    [void]$yard.LastChild.Properties.AppendChild($shape)
}
$null=Block EstateShell -266 6.5 0 36 13 52 'ffebc9' 816
$null=Block BayWall -247 6.5 12 6 13 16 'ffdfac' 816
$null=Block Terrace -242 .17 0 12 .28 56 'dcd1b6' 816
for($i=-4;$i -le 4;$i++){Detail TerraceJoint -242 .32 ($i*6) 12 .02 .09 'b2a48a'}
foreach($base in @(@(-248,-26,4),@(-244,4,20),@(-248,20,26))){
    $fx,$lo,$hi=$base
    foreach($row in 0,1,2){
        for($a=$lo-1.5*($row%2);$a -lt $hi;$a+=3){
            $l=[Math]::Max([double]$lo,[double]$a);$r=[Math]::Min([double]$hi,($a+3.0))
            Detail FoundationBrick ($fx+.08) (.58+.69*$row) (($l+$r)/2) .36 .64 ($r-$l-.04) @('bd8061','d79f78','cf8a65')[$roofRng.Next(3)]
        }
    }
}
# A continuous clay roof with staggered courses and raised hip caps.
foreach($s in -1,1){
    Detail Attic (-266+9*$s) 19.3 0 52 12.6 18 'ffe2b2' 0 (-90*$s) 0 'WedgePart'
    Detail RoofSlope (-266+10*$s) 19 0 24.45 .68 56 '923929' 0 0 (-35*$s)
    for($row=0;$row -lt 8;$row++){
        $dx=1.25+$row*2.5
        for($u=-28-1.75*($row%2);$u -lt 28;$u+=3.5){
            $l=[Math]::Max(-28.0,$u);$r=[Math]::Min(28.0,($u+3.5))
            Detail EstateTile (-266+$dx*$s) (26.55-.7*$dx) (($l+$r)/2) 3.34 .49 ($r-$l-.075) $tiles[$roofRng.Next(6)] 0 0 (-30.5*$s)
        }
    }
    # Individual rolled ridge tiles and short highlights along the sunny tile edges.
    for($band=0;$band -lt 8;$band++){
        $r=2.37+2.5*$band
        foreach($p in -23,-12,-2,9,20){
            $tz=$p+$roofRng.NextDouble()*3
            Detail TileLip (-266+$r*$s) (26.84-.7*$r) $tz .13 .1 (1.4+$roofRng.NextDouble()) 'ffab56' 0 0 (-35*$s)
        }
    }
    Detail EaveBoard (-266+20*$s) 11.84 0 .61 .9 56 '773c2c'
    Detail Gutter (-266+20.35*$s) 11.56 0 .52 .47 56.2 'efd7ae'
    Detail Downspout -247.45 5.98 ($s*25.58) .55 11.25 .55 'f6e0bd'
    foreach($y in 1.76,8.8){Detail PipeBand -247.45 $y ($s*25.58) .68 .26 .68 '926354'}
    Detail PipeElbow -246.6 11.28 ($s*25.58) 2.17 .53 .53 'f6e0bd' 0 0 18
    foreach($end in -1,1){
        Detail Bargeboard (-266+10*$s) 19 ($end*28) 24.8 1.04 .55 '63372c' 0 0 (-35*$s)
        Detail SideBrace (-266+4.8*$s) 16 ($end*26.17) .62 8.6 .46 '754331' 0 0 (-39*$s)
    }
    Detail TimberTie -266 12.98 (26.14*$s) 36 .65 .4 '754331'
    Detail SideKingPost -266 19.2 (26.15*$s) .72 12.55 .5 '754331'
}
# Deep fascia with a lighter soffit, paired carved corbels and clay end caps.
foreach($s in -1,1){
    Detail Soffit (-266+19*$s) 11.68 0 2 .24 55.8 'f3cc85'
    Detail FasciaBead (-266+20.39*$s) 12.08 0 .19 .22 56.1 'd88443'
    foreach($z in -25,-21,-16,-11,-6,-3,3,8,13,18,23,25){
        if($s -gt 0 -and $z -ge 3 -and $z -lt 23){continue}
        Detail Corbel (-266+18.64*$s) 11.27 $z 1.98 .46 .46 '683928'
        Detail CorbelBrace (-266+18.65*$s) 10.76 $z 1.86 .36 .36 '955436' 0 0 (41*$s)
    }
    foreach($j in 0..5){
        Detail BrickSeam (-263+2.27*$s) (25.78+1.61*($j%3)) (-14.8+1.18*([Math]::Floor($j/3)-.5)+.52*($j%2)) .1 1.46 .1 'e9ad83'
        Detail BrickSeam (-263+1.25*([Math]::Floor($j/3)-.5)-.51*($j%2)) (25.78+1.61*($j%3)) (-14.8+2.17*$s) .1 1.46 .1 'e9ad83'
    }
    foreach($j in 0..2){
        Detail RakeTrim (-266+(3.5+6.5*$j)*$s) (24.02-4.55*$j) 28.37 7.95 .19 .27 'df9752' 0 0 (-35*$s)
    }
}
foreach($j in -7..6){
    Add-RoundPiece RolledCap -266 26.91 (2+4*$j) 4.06 1.66 @('cf552e','e86730','ef7838')[($j+7)%3] Z
    Add-RoundPiece CapBand -266 26.93 (4*$j) .23 1.86 'ff9956' Z
}
Detail RoofRidge -266 26.61 0 1.53 .69 56.4 'a84329'

$null=Block Chimney -263 25 -14.8 4.5 11 4.3 'b76b49' 848
foreach($y in 25,26.6,28.2){Detail BrickCourse -263 $y -14.8 4.61 .17 4.42 'e6a477'}
Detail ChimneyCap -263 30.2 -14.8 5.52 .86 5.4 '824b3a'
Detail ChimneyLip -263 30.89 -14.8 5.2 .55 5.1 'eab07d'
Detail ChimneyFlue -263 31.23 -14.8 3.9 .32 3.8 '543731'

# Timber front gable with a round attic window. The long roof continues behind it.
foreach($s in -1,1){
    $turn=if($s -gt 0){180}else{0}
    Detail GableInfill -253.9 17 (12+4*$s) 20 8 8 'ffdfac' 0 $turn 0 'WedgePart'
    Detail SlateBed -253 16.55 (12+4.75*$s) 22 .75 13.45 '983825' (45*$s)
    for($i=0;$i -lt 5;$i++){
        $d=($i+.5)*1.9
        for($j=0;$j -lt 8;$j++){
            Detail DormerTile (-262.625+2.75*$j) (22.03-$d) (12+$d*$s) 2.67 .46 2.93 $tiles[$roofRng.Next(6)] (40*$s)
        }
    }
    Detail GableRake -241.96 16.61 (12+4.75*$s) .61 1.1 13.9 '643929' (45*$s)
    Detail GableHighlight -241.61 17 (12+4.75*$s) .14 .22 13.9 'eca56a' (45*$s)
    Detail Brace -243.64 14.13 (12+4.67*$s) .54 .61 4.2 '80503b' (-39*$s)
    Detail CornerTimber -243.92 7.48 (12+7.73*$s) .46 10.65 .5 '854836'
}
Detail DormerRidge -253 22.13 12 22.4 .74 1.31 'ed783b'
Detail GableTie -243.53 12.72 12 .73 .77 16.6 '74442f'
Detail KingPost -243.63 16.55 12 .61 7.65 .64 '75422f'
Round-Trim OculusFrame -243.24 16.04 12 .51 4.7 '7a412e'
Round-Trim OculusRim -242.93 16.04 12 .21 4.09 'ffedbc'
Round-Trim OculusPane -242.76 16.04 12 .23 3.43 '509ab0'
Detail AtticBar -242.58 16.04 12 .17 3.46 .21 'ffedbc'
Detail AtticBar -242.57 16.04 12 .17 .21 3.46 'ffedbc'

function Add-CottageWindow([double]$x,[double]$z,[double]$width,$shutters){
    Detail WindowFrame ($x+.25) 7 $z .54 6.68 ($width+.94) '713e32'
    Detail WindowBead ($x+.58) 7 $z .22 6.06 ($width+.29) 'ffeac1'
    Detail WindowGlass ($x+.75) 7 $z .18 5.56 $width '578fae'
    Detail WindowGlint ($x+.86) 8.33 $z .09 2.74 $width '8cd2df'
    Detail Transom ($x+.98) 7.14 $z .17 .29 $width 'fff2c9'
    foreach($s in -1,1){
        Detail Mullion ($x+.97) 7 ($z+$s*$width/6) .2 5.85 .23 'fff2c9'
        if($shutters){
            $wing=$z+$s*($width/2+1.49)
            Detail Shutter ($x+.38) 7 $wing .34 6.53 1.89 '357771' 0 (8*$s)
            foreach($k in -2,-1,0,1,2){
                Detail Louver ($x+.65) (7+1.15*$k) $wing .25 .67 1.67 '599c85' 0 (8*$s) 12
            }
        }
    }
    foreach($s in -1,1){
        Detail BoxSupport ($x+.71) 2.47 ($z+$s*($width*.35)) 1.37 .34 .44 '744432' 0 0 36
        Detail SashGlint ($x+.87) 8.29 ($z+$s*$width/3) .06 2.63 .42 'b2e1e3' -24
    }
    Detail WindowHood ($x+.5) 10.54 $z 1.62 .38 ($width+1.4) 'ac633e' 0 0 -8
    Detail WindowSill ($x+.74) 3.71 $z 1.64 .47 ($width+1.5) 'ffefbf'
    Detail WindowBox ($x+1.18) 3.28 $z 1.34 1.13 $width 'a65c39'
    Detail BoxRim ($x+1.18) 3.8 $z 1.53 .29 ($width+.3) 'd78c55'
    for($k=-3;$k -le 3;$k++){
        $pz=$z+$k*$width/7.5
        $py=4.17+$roofRng.NextDouble()*.35
        Detail BoxLeaf ($x+1.48) $py $pz .85 .66 1.2 '6daa3e' 0 12
        Detail Bloom ($x+1.89) ($py+.25) $pz .46 .54 .49 @('ff634e','ffe46b','fff6df')[($k+3)%3] 35
    }
}
Add-CottageWindow -244 12 9 $false
Add-CottageWindow -248 -14.6 7.25 $true
# Solid round-headed plank door and a fanlight set under a curved timber surround.
$null=Block EstateDoor -247.74 3.57 0 .72 6.62 6.84 '663a33' 512
Round-Trim DoorArch -247.67 6.75 0 .89 7.08 '5f362d'
Round-Trim ArchLip -247.14 6.75 0 .32 6.32 'ae623b'
Round-Trim Fanlight -246.9 6.75 0 .24 5.24 '78b8bc'
foreach($a in -54,0,54){
    $rad=$a*[Math]::PI/180
    Detail FanBar -246.72 (6.75+1.3*[Math]::Cos($rad)) (1.3*[Math]::Sin($rad)) .16 2.61 .18 'ffe1a3' $a
}
for($k=-3;$k -le 3;$k++){
    Detail DoorPlank -247 3.58 ($k*.78) .58 6.36 .745 @('a55033','b95b37','b25432')[$roofRng.Next(3)]
}
foreach($s in -1,1){
    Detail DoorPost -247.04 3.59 (3.12*$s) .85 6.72 .81 '704130'
    Detail IronHinge -246.64 (3.63+2.25*$s) -1.88 .21 .29 1.69 '483a3c'
}
Detail DoorRail -246.68 6.72 0 .28 .44 5.85 '723526'
Round-Trim LockPlate -246.54 3.6 1.91 .24 .92 '783f25'
Round-Trim BrassHandle -246.27 3.6 1.91 .39 .56 'ffc857'
foreach($n in -4..4){
    $r=$n*.326
    Detail FanStone -247.08 (6.75+3.75*[Math]::Cos($r)) (3.75*[Math]::Sin($r)) .54 .69 1.14 @('f6cc8c','ffdca3')[($n+4)%2] (18.68*$n)
}
Detail WelcomeRug -243.94 .36 0 4.4 .07 6.84 'ad7540'
Detail RugWeave -243.94 .41 0 3.9 .046 6.3 'e2af61'
foreach($s in -1,1){Detail MatBorder -243.94 .445 (2.65*$s) 3.75 .035 .2 '855533'}
Detail LanternArm -246.98 8.61 -5.44 2.19 .29 .36 '543837'
Detail PorchLight -246.23 7.39 -5.44 1.02 1.68 1.07 'ffdc76'
foreach($y in 6.46,8.32){Detail LampHat -246.23 $y -5.44 1.33 .29 1.41 '563934'}
foreach($s in -1,1){Detail LampStrut -245.73 7.39 (-5.44+$s*.5) .13 1.76 .13 '674239'}
# A quiet side yard occupies the former wings. The patio and grill sit behind the roads.
foreach($s in -1,1){
    $null=Block SidePath -254 .12 (44*$s) 5 .16 35 $paveColors[0] 816
    $null=Block SideLanding -248.75 .117 (60*$s) 5.5 .17 5 $paveColors[2] 816
    Detail PathReturnJoint -249 .212 (60*$s) .08 .015 5 $jointColor
    # Low weathered screens frame the seating areas without spanning the path.
    foreach($k in -3..3){
        $h=3.12+.24*[Math]::Sin($k*2)
        Detail PatioPale -263.4 ($h/2) ((37+2*$k)*$s) .4 $h 1.81 @('ac7449','c38955','996044')[($k+3)%3] (3*$k)
    }
    foreach($y in .84,2.29){Detail PatioRail -263.09 $y (37*$s) .31 .36 14.1 '704431'}
    $null=Block Patio -254 .15 (37*$s) 19 .23 16 'deceb0' 816
    for($k=-2;$k -le 2;$k++){
        Detail PatioSeam (-254+3.7*$k) .28 (37*$s) .07 .025 16 'aa977b'
    }
}

# Side walls face the orchard and patio. Wrap the brick courses around the corners.
foreach($s in -1,1){
    $sideZ=26*$s
    foreach($row in 0,1,2){
        for($j=0;$j -lt 12;$j++){
            Detail SideBrick (-282.5+3*$j) (.58+.69*$row) ($sideZ+.09*$s) 2.94 .64 .36 @('cd8762','d3997c','be7a5b')[($j+$row)%3]
        }
    }
    $wx=if($s -eq 1){-262}else{-270}
    Detail OrchardFrame $wx 7 ($sideZ+.24*$s) 9.2 6.88 .6 '794432'
    Detail OrchardBead $wx 7 ($sideZ+.59*$s) 8.45 6.12 .26 'ffeabe'
    Detail OrchardGlass $wx 7 ($sideZ+.76*$s) 7.86 5.6 .17 '589ab8'
    Detail OrchardSky $wx 8.51 ($sideZ+.88*$s) 7.86 2.53 .11 '8acdda'
    Detail OrchardMullion $wx 7 ($sideZ+.96*$s) .34 5.94 .21 'fff3ca'
    Detail OrchardTransom $wx 7.16 ($sideZ+.96*$s) 8.12 .32 .21 'fff3ca'
    Detail OrchardSill $wx 3.53 ($sideZ+.75*$s) 9.86 .49 1.53 'ffefc5'
    if($s -lt 0){foreach($k in -3,-2,-1,0,1,2,3){
        Detail Awning ($wx+1.46*$k) 10.55 ($sideZ+1.42*$s) 1.45 .31 3.01 @('ffedbd','df6036')[[Math]::Abs($k)%2] (17*$s)
        Detail Valance ($wx+1.46*$k) 9.84 ($sideZ+2.81*$s) 1.45 .61 .24 @('ffedbd','df6036')[[Math]::Abs($k)%2]
    }}else{
        # Bronze edged double casement with deep blue glass on the gable end.
        foreach($leaf in -1,1){
            Detail FrenchFrame ($wx+2.2*$leaf) 6.96 26.99 4.34 7.96 .26 '6f4837'
            Detail FrenchGlass ($wx+2.2*$leaf) 7 27.15 3.71 7.22 .11 '5379a1'
            Detail FrenchReflection ($wx+2.2*$leaf) 8.78 27.22 3.69 3.57 .025 '80a9ca'
            Detail CasementHandle ($wx+.47*$leaf) 6.36 27.39 .22 .81 .21 'f7bd64'
        }
    }
    foreach($k in -1,0,1){
        Detail TrellisPost (-278+2*$k) 4.35 ($sideZ+.49*$s) .27 8.64 .31 '935633'
    }
    for($k=0;$k -lt 6;$k++){
        Detail TrellisRail -278 (1.64+1.26*$k) ($sideZ+.64*$s) 5.65 .24 .26 'b77948'
        $vx=-278+1.63*[Math]::Sin(1.1*$k)
        Detail VineLeaf $vx (1.55+1.19*$k) ($sideZ+.99*$s) 1.08 .84 .41 '5f9d43' 0 0 (44*$s)
        Detail VineLeaf ($vx-.73) (1.94+1.19*$k) ($sideZ+1.03*$s) .91 .67 .37 '94c647' 0 0 (-24*$s)
        if($k%2){Detail VineBloom ($vx+.39) (1.89+1.19*$k) ($sideZ+1.26*$s) .47 .46 .32 'f98368' 0 0 35}
    }
    for($k=0;$k -lt 7;$k++){Detail SideJoint -254 .23 ((29+5*$k)*$s) 5 .026 .07 'ae9c81'}
}
# Rear kitchen window and a second narrow pane, under the same continuous eaves.
Detail RearPlinth -284.12 1.1 0 .47 2.2 52 'bd8061'
foreach($z in -13,8){
    $width=if($z -lt 0){5.3}else{10.6}
    Detail BackFrame -284.3 6.95 $z .56 6.6 ($width+1) '794536'
    Detail BackBead -284.65 6.95 $z .28 6.09 ($width+.42) 'ffe5b3'
    Detail BackWindow -284.85 6.95 $z .16 5.55 $width '64a7b9'
    Detail BackTransom -284.99 7.2 $z .21 .27 $width 'fff1c4'
    Detail BackSill -284.75 3.59 $z 1.7 .44 ($width+1.24) 'ffedb4'
    foreach($i in -1,1){Detail BackBar -284.99 6.95 ($z+$width*$i/6) .21 5.65 .23 'fff1c4'}
}
# Porch accents stay beside the path, never on the door trigger.
Detail Faucet -247.13 2.51 -24 2.11 .5 .5 '919dad'
Detail FaucetValve -246.81 3.11 -24 .42 .87 1.45 'd85c42'
Detail HoseDrop -246.12 1.5 -24 .43 2.27 .43 'f6bf43'
for($i=0;$i -lt 20;$i++){
    $a=$i*[Math]::PI/10
    Detail HoseLoop (-242.95+3.18*[Math]::Cos($a)) .56 (-24+3.18*[Math]::Sin($a)) .45 .43 1.09 'ffcd44' 0 (-18*$i)
}
Detail HoseEnd -237.56 .52 -23.12 4.83 .41 .42 'ffcc42' 0 -19
Detail Nozzle -235.11 .51 -22.27 .96 .48 .56 '778492' 0 -19
Detail Puddle -233.9 .17 -21.64 3.32 .09 2.2 '71ccdf' 0 17
Detail Puddle -232.68 .18 -21.9 1.91 .1 2.6 '71ccdf' 0 -22
Detail WaterGlint -233.5 .24 -21.27 1.39 .034 .17 'd2f7ff' 0 17
$beforeBike=$yard.LastChild
foreach($tire in @(@(-241,21,1.54),@(-242,24.76,.94),@(-240,24.76,.94))){
    $tx,$tz,$r=$tire
    $wheel=Block TricycleWheel $tx ($r+.32) $tz .54 (2*$r) (2*$r) '614856' 272
    $wheel.SelectSingleNode("Properties/bool[@name='CanCollide']").InnerText='false'
    $cylinder=$place.CreateElement('token')
    $cylinder.SetAttribute('name','shape')
    $cylinder.InnerText='2'
    [void]$wheel.SelectSingleNode('Properties').AppendChild($cylinder)
    Detail WheelHub $tx ($r+.32) $tz .72 ($r*.82) ($r*.82) 'ff92b8' 45
}
Detail RearAxle -241 1.25 24.76 2.29 .37 .43 '855065'
Detail TrikeFrame -241 2.36 22.95 .54 .6 4.65 'f26299' 24
Detail TrikeFork -241 3.19 21 .38 3.33 .45 'f36c9f'
Detail Handlebar -241 4.82 21 2.52 .32 .35 '82919d'
Detail SeatStem -241 2.31 24.18 .37 1.84 .41 'ed6299'
Detail Saddle -241 3.3 24.18 1.45 .5 1.67 '984465'
Resize-Group $beforeBike -241 .31 23 .57 .57 .57
$beforePatio=$yard.LastChild
Umbrella -254 -37
Detail PatioTable -254 4 -37 6.4 .55 5 '687185'
Detail TableFoot -254 1.9 -37 .85 3.7 .85 '685750'
foreach($x in -258,-250) {
    $dir=[Math]::Sign($x+254)
    Detail ChairSeat $x 2 -37 3 .6 3.2 '5c7484'
    Detail ChairBack ($x+1.4*$dir) 3.5 -37 .5 3.2 3.2 '536478'
    foreach($leg in -1,1) {Detail ChairLeg $x 1 (-37+$leg*1.2) 2.7 2 .35 '795d50'}
}
Resize-Group $beforePatio -254 .25 -37 .78 .78 .78
$beforeGrill=$yard.LastChild
foreach($leg in -1,1) {Detail GrillLeg (-254+$leg) 1.9 37 .4 3.8 .5 '665b59' 0 0 (-12*$leg)}
Detail BarbecueBowl -254 4.2 37 4.1 1.7 3.7 'db4832'
Detail BarbecueLid -254 5.35 37 3.5 .9 3.2 'ff6440'
Detail GrillGrip -254 6.05 37 1.35 .45 .55 '69514a'
Resize-Group $beforeGrill -254 .25 37 .57 .57 .57
$beforeMail=$yard.LastChild
Detail MailPost -230 2.2 11 .66 4.3 .66 '784835'
Detail Mailbox -230 5 11 3.6 2.1 2 '348489'
Detail MailFlag -230 6.5 12.2 .94 1.85 .24 'f8503c'
Resize-Group $beforeMail -230 .1 11 .53 .53 .53
foreach($props in $yard.SelectNodes("Item/Properties[string='EstateTile' or string='DormerTile' or string='RolledCap' or string='CapBand' or string='Corbel' or string='Gutter' or string='Downspout' or string='DoorPlank']")){
    $mat=switch($props.string.InnerText){
        {$_ -in 'Gutter','Downspout'} {1088; break}
        {$_ -in 'Corbel','DoorPlank'} {512; break}
        default {800}
    }
    $props.SelectSingleNode("token[@name='Material']").InnerText="$mat"
}
