# The flower trail crosses both rows without blocking the central roads.
function Add-Stamp([double]$x,[double]$z,$site) {
    $beforeStand=$yard.LastChild
    $null=Block StampBase $x .65 $z 4.2 1.2 4.2 'ecb755' 816
    $null=Block StampStand $x 1.95 $z 2.2 2.3 2.2 '227977'
    $null=Block "Stamp_$site" $x 3.85 $z 1.55 1.55 1.55 'ffe575' 288
    foreach($a in 0,60,120,180,240,300){
        $rad=$a*[Math]::PI/180
        Detail StampPetal ($x+1.16*[Math]::Cos($rad)) (3.85+1.16*[Math]::Sin($rad)) $z 1.27 .88 .82 'fff3bd' 0 0 $a
    }
    Resize-Group $beforeStand $x .12 $z .46 .58 .46
    foreach($i in -1,1){
        if($i -eq 1){
            Detail DriftingPollen ($x+1.76*$i) 3.48 ($z+.4*$i) .097 .10 .105 'e1dba6'
            Set-GardenOval $yard.LastChild $false
            Clear-Part $yard.LastChild
        }
        Detail Wing ($x+1.8) 3.95 ($z+.42*$i) .86 .12 .91 'ffca45' (24*$i)
        Set-GardenOval $yard.LastChild $false
    }
    Detail Butterfly ($x+1.8) 3.95 $z 1.05 .23 .21 'bc5c24' 0 0 26
}

# A small orchard and spaced flower beds replace the long west facade.
foreach($tree in @(@(-274,-42,1.34),@(-288,35,.96),@(-263,47,1.05),@(-283,83,1.45),@(-274,-98,1.32),@(-270,138,1.1),@(-277,-157,1.58))){
    Add-OrchardTree $tree[0] $tree[1] $tree[2] 'ff8c43'
}
foreach($i in -1,1){
    foreach($j in 0,1,2){
        BorderBed (-259-3*$j) (($j*6+30)*$i) $j
        BorderBed (-264-4*$j) (($j*8+103)*$i) ($j+1)
    }
}
# Windmill with a rotating sail plane facing the central walk.
$null=Block MillBase -165 6 -121 13 12 12 'fff2cc' 816
$null=Block MillTower -165 16 -121 10 8 10 'f6dbab' 816
for($i=0;$i -lt 5;$i++){ Detail MillRoof -165 (20+$i) -121 (14-2*$i) 1.2 (14-2*$i) 'ce4d37' }
Detail MillDoor -165 3.3 -114.9 4.9 6.6 .4 '864631'
Detail MillHub -165 16 -113 2.5 2.5 2.6 'ef9934'
foreach($r in 24,114){
    Detail Sail -165 16 -112.8 1.96 25 .55 'fff1cd' 0 0 $r
    Detail SailSpine -165 16 -112.4 .38 26 .3 '914532' 0 0 $r
}
foreach($x in -180,-151){foreach($i in 0,1,2){
    Detail HayBale $x (1.7+$i*.06) (-119+4*$i) 6 3.3 3.8 'ffc554' 0 7
    Detail Twine $x (1.76+$i*.06) (-119+4*$i) .58 3.46 3.92 'b17539' 0 7
}}
Add-Stamp -165 -99 '风车'
foreach($u in -1,1){
    Detail MillBeam (-165+5.83*$u) 6 -114.9 .55 11.8 .45 '874734'
    Detail Beam (-165+6.55*$u) 11.4 -121 .54 .76 12.6 'aa593c'
    Detail Sash (-165+6.63*$u) 6 -121 .43 5 4.8 '874734'
    Detail MillGlass (-165+6.93*$u) 6 -121 .28 4 3.9 '76bfe3'
    Detail Mullion (-165+7.11*$u) 6 -121 .21 4 .41 'fff4dd'
    Detail Sill (-165+7.21*$u) 6 -121 .26 .42 4 'fff4dd'
    Planter (-165+4.36*$u) -113.3
}
Detail MillLintel -165 11.4 -114.52 13.74 .83 .88 '96513b'
Detail MillLintel -165 7 -114.6 6.32 .74 .71 '9d603b'
Detail Knob -163.5 3.4 -114.51 .48 .48 .38 'ffe263'
for($i=0;$i -lt 4;$i++){Detail Entrance -165 .166 (-111.4+3.1*$i) 6.3 .12 2.87 'eac996'}
Add-OrchardTree -181 -104 1.36 'ff7c45'
Add-OrchardTree -150 -133 1.73 'fcd058'
Add-OrchardTree -76 -131 1.36 'ffae4b'
Add-OrchardTree -34 -104 .91 'e75845'
# Lily pond, with two sloped landings and a raised boardwalk.
foreach($p in @(@(-60,-120,28,24),@(-48,-114,20,21),@(-50,-126,19,16))){
    $px,$pz,$w,$d=$p
    Detail Shore $px .16 $pz ($w+2) .15 ($d+2) 'd9be84' 0 13
    Detail Pond $px (.29+$rng.NextDouble()*.03) $pz $w .11 $d '4dbed0' 0 13
}
foreach($x in -64,-47){
    foreach($i in 0,1,2,3){
        $pz=-128+$i*5.6
        Detail LilyPad $x .42 $pz 3.38 .1 2.5 '8ece59' 0 ($i*27)
        Detail LilyBud $x .83 $pz 1.24 .9 1.24 'ffadd0' 0 45
        Detail Ripple ($x+2.45) .409 ($pz+1) 2.64 .05 .22 'c9fffc' 0 18
    }
}
Add-Slope BridgeRamp -55 -1 98 111 .1 2.7 7 'c5884a'
Add-Slope BridgeRamp -55 -1 127 140 2.7 .1 7 'c5884a'
for($i=0;$i -lt 10;$i++){
    $null=Block Plank -55 2.45 (-111.8-1.6*$i) 7 .5 1.58 @('dfa263','ecb674')[$i%2] 528
}
foreach($x in -58.6,-51.4){
    foreach($z in -111,-119,-127){$null=Block Pier $x 2.6 $z .65 5 .65 '855136' 512}
    $null=Block Handrail $x 4.6 -119 .51 .5 16 '9b5537' 512
}
foreach($s in -1,1){
    foreach($i in 0,1,4,7,8,11){
        $px=-55+$s*(17.6+$rng.NextDouble()*2)
        $pz=-132+$i*2.42
        Detail PondStone $px .65 $pz (2.36+$rng.NextDouble()) (1+$rng.NextDouble()*1.3) 2.88 @('a5a698','d5c799','8d9486')[$i%3] 0 ($rng.Next(-22,22))
        if($i%2 -eq 0){ Tuft ($px-1.32*$s) $pz 1.47 }
        if($i%4 -eq 1){
            Detail Reed ($px-2*$s) 2 $pz .28 4 .29 '599945'
            Detail Cattail ($px-2*$s) 4.47 $pz .51 1.36 .52 'a76733'
        }
    }
    foreach($u in -10,12){
        if($s -gt 0 -and $u -gt 0){continue} # Keep the pond stamp clear.
        Bush (-55+$u) (-118+14*$s) .13 1.28
    }
}
Add-Stamp -43 -101 '莲池'
# Orchard, market and crates of fruit.
foreach($x in 43,56,69){foreach($z in -128,-113){
    Add-OrchardTree ($x+$rng.Next(-2,3)) ($z+$rng.Next(-2,3)) (.83+$rng.NextDouble()*.47) @('fa633b','ffbd39')[$rng.Next(2)]
}}
$null=Block FarmStand 55 1.5 -100 12 3 4 'cb814a' 528
foreach($x in 49,61){Detail Post $x 4.5 -100 .5 9 .5 '864636'}
for($n=0;$n -lt 7;$n++){
    Detail Awning (49+2*$n) 8.4 -100 2 1 8 @('ffeab4','fa6344')[$n%2] 12
    Detail Apple (49+2*$n) 3.6 -100 1.64 1.48 1.52 'ed4934' 0 22
}
Crate 65 -99
Add-Stamp 55 -91 '果园'
# A small glasshouse with an open aisle.
foreach($x in 44,66){
    $null=Block GardenTrough $x .87 118 4 1.7 25 'be734d' 848
    foreach($z in 107,114,122,129){
        $null=Block GlassPost $x 7 $z .58 14 .58 '246762'
        Bush $x $z 1.92 1.6
    }
    $side=[Math]::Sign($x-55)
    Detail GlassRoof (55+$side*5.8) 14.8 118 13 .6 26 '88d9d2' 0 0 (-19*$side)
    foreach($z in 106,114,122,130){Detail Glazing (55+$side*5.8) 15.2 $z 13 .62 .54 'fff8d3' 0 0 (-19*$side)}
}
Detail RoofFinial 55 17.3 118 .83 .86 27 'fff6c5'
foreach($z in 109,115,121,127){Detail Tile 55 .152 $z 10 .09 5.8 'd9cdb4'}
Add-Stamp 55 104 '温室'
# Campsite, two tents, a ring of stones, picnic blanket and logs.
foreach($x in -178,-152){
    foreach($side in -1,1){
        Detail TentFly ($x+3.25*$side) 4.3 122 11 .62 14 @('e88d49','4caaaa')[[int]($x -eq -152)] 0 0 (-52*$side)
    }
    $null=Block TentMat $x .24 122 12 .26 13 'e7d4a5' 528
    Detail Pole $x 4.2 128 .35 8.4 .35 '694535'
}
foreach($a in 0,45,90,135,180,225,270,315){
    $r=$a*[Math]::PI/180
    Detail Pebble (-165+3*[Math]::Sin($r)) .64 (112+3*[Math]::Cos($r)) 2 .98 1.5 '807569' 0 $a
}
foreach($s in -1,1){
    Detail Ember (-165+.55*$s) 1.75 112 1.35 3.45 1.7 'ff9041' 0 0 (23*$s)
    $null=Block LogSeat (-165+7*$s) 1 112 2 2 7 '956346' 512
}
Detail PicnicMat -165 .15 126 8 .09 10 'ef6650'
foreach($n in -3,0,3){Detail Stripe (-165+$n) .22 126 .55 .055 10 'fff1cf'}
Add-Stamp -165 100 '营地'
# Terraced knolls and clusters of trees in the less built-up gaps.
foreach($pt in @(@(-56,113),@(164,-118),@(170,119),@(-121,37),@(133,-38),@(217,34),@(-198,-34))){
    $x,$z=$pt
    $n=$rng.Next(4,8)
    for($i=0;$i -lt $n;$i++){
        $null=Block GrassyRise ($x+.6*$i) (.54+$i*.88) $z (31-3*$i) .9 (26-2.7*$i) @('71b343','79bd44','87c74c')[$i%3] 1280
    }
    $elevation=.88*$n
    Add-OrchardTree ($x+3) $z (1+$rng.NextDouble()*.6) 'ffb637'
    Bush ($x-1) ($z-1) .12 1.6
    $elevation=0
    if($z -gt 0){BorderBed ($x-7) ($z-15) $n}
    else{BorderBed ($x+6) ($z+15) ($n+1)}
}
# A chain of light stepping stones links the landmarks. Keep both roadways clear.
function Add-Trail([double]$x0,[double]$z0,[double]$x1,[double]$z1,[double]$bow){
    $dx=$x1-$x0; $dz=$z1-$z0
    $length=[Math]::Sqrt($dx*$dx+$dz*$dz)
    $n=[int]($length/5.55)
    for($i=1;$i -lt $n;$i++){
        $t=$i/$n
        $jitter=$bow*[Math]::Sin($t*[Math]::PI)+.26*[Math]::Pow(-1,$i)
        $x=$x0+$t*$dx+$jitter*$dz/$length
        $z=$z0+$t*$dz-$jitter*$dx/$length
        if([Math]::Abs([Math]::Abs($z)-60) -lt 5.5){continue}
        if([Math]::Abs($z) -ge 65 -and [Math]::Abs($z) -le 152 -and [Math]::Abs($x-110*[Math]::Round($x/110)) -lt 25){continue}
        Detail TrailStone $x .151 $z ($rng.Next(22,35)/10) .08 ($rng.Next(15,26)/10) $paveColors[$rng.Next(4)] 0 ($rng.Next(-34,35))
        if($i%5 -eq 0){Tuft ($x+1.77) ($z+1.5) .55}
    }
}
Add-Trail -56 -4 -58 -43 -4
Add-Trail -60 -44 -162 -48 5
Add-Trail -162 -48 -165 -99 4
Add-Trail -58 -43 -55 -98 -6
Add-Trail 43 -14 54 -46 3
Add-Trail 54 -46 55 -91 5
Add-Trail 43 14 57 42 -4
Add-Trail 57 42 55 104 5
Add-Trail -56 4 -62 25 2
Add-Trail -62 25 -165 42 -6
Add-Trail -165 42 -165 100 -5
# East courtyard groups water, seating and the ends of the exploration trails.
$null=Block FountainCourt 38 .162 0 30 .18 28 'd6c8aa' 816
$null=Block EastWalk 19.5 .16 0 7 .17 7.2 $paveColors[1] 816
foreach($tier in 0,1){
    $width=14-7*$tier
    $h=.7+3*$tier
    $null=Block FountainBasin 38 $h 0 $width 1.2 $width 'e5c696' 816
    Detail FountainWater 38 ($h+.64) 0 ($width-1) .11 ($width-1) '52cddc'
    foreach($s in -1,1){
        Detail BasinEdge (38+$s*($width/2-.23)) ($h+.86) 0 .6 .63 $width 'fff0c9'
        Detail BasinEdge 38 ($h+.85) ($s*($width/2-.23)) $width .62 .6 'fff0c9'
    }
}
$null=Block FountainColumn 38 3.4 0 2.7 6.6 2.7 'e5ba70' 816
foreach($a in 0,45,90,135,180,225,270,315){
    $r=$a*[Math]::PI/180
    $dx=[Math]::Sin($r); $dz=[Math]::Cos($r)
    Detail Spray (38+$dx*3.76) 2.95 ($dz*3.76) .47 3.39 .36 '83e6eb' -14 $a
    Detail SunPetal (38+$dx*2.06) 7.24 ($dz*2.06) 1.86 .8 2.66 'ffbf39' -24 $a
}
Detail SunCore 38 7.86 0 2.72 1.32 2.72 'ff8b3c' 0 45
foreach($s in -1,1){
    Planter 27 ($s*11)
    $null=Block PlazaBench 34 1.18 ($s*11) 8 1.87 2 'c38451' 528
    Detail BackRest 34 2.36 ($s*12) 8 2.2 .39 'dfaa60'
    Add-OrchardTree 55 ($s*21) 1.05 'ffbd53'
}
# Split the edge with staggered ridges. The back steps open on to a clear promenade.
foreach($side in -1,1){
    # Break the skyline into groups with long open views to the distant hills.
    $centres=if($side -lt 0){-220,-191,-126,-70,-37,29,64,126,193,226}
             else{-212,-155,-124,-59,5,34,91,152,183,236}
    $i=0
    foreach($x in $centres){
        $z=(175+$plantRng.Next(-4,5))*$side
        $h=$plantRng.Next(3,10)
        $span=$plantRng.Next(20,28); $depth=$plantRng.Next(13,19)
        $null=Block Ridge $x ($h/2) $z $span $h $depth 'ae8d68' 800
        $null=Block RidgeCap $x ($h+.54) $z ($span+.7) 1.2 ($depth+.8) '74b450' 1280
        Add-RidgeGarden $x $z $h $span $depth $side $i
        $u=$x+$plantRng.Next(-8,9)
        $v=$z-$side*($depth/2+1.4)
        if($i%2 -eq 0){
            Add-GardenForm Boulder $u 1.2 $v 4.64 2.54 3.75 'b7a589' 0 ($plantRng.Next(-28,28))
            Bush ($u+2.7) ($v-1.25*$side) .16 1.23
        } else {Tuft $u $v 1.23}
        $elevation=$h+1.04
        if($i%4 -ne 2) {
            Add-OrchardTree ($x+$plantRng.Next(-6,7)) $z (.89+$plantRng.NextDouble()*.68) 'ff913f'
        } else {Bush ($x-3) $z .13 1.73}
        $elevation=0
        $i++
    }
    $lamps=if($side -lt 0){-197,-126,-72,22,85,161,243}else{-192,-139,-27,79,142,201}
    foreach($x in $lamps) {
        $z=51*$side
        $null=Block Streetlight $x 5 $z .54 10 .54 '385867'
        Detail Crook $x 10 ($z+$side*1.4) .53 .51 3.2 '385867'
        $null=Block GasLamp $x 9.24 ($z+$side*2.7) 1.4 1.42 1.44 'ffdb87' 288
        Detail LampRoof $x 10 ($z+$side*2.7) 2 .5 2 '355563'
        if($x -in -126,22,161,-192,79){continue}
        Detail AsphaltPatch ($x+6) .471 ($side*62) 4 .014 1.35 '7e8fa3' 0 11
        Detail RoadSeam ($x+7) .487 ($side*62) 1.25 .022 .1 '626f85' 0 26
    }
}
# Keep distant, nonplayable scenery in a separate model beyond the safety wall.
$yard=Add-PlaceItem $place.SelectSingleNode('//Item[@class="Workspace"]') 'Model' 'Horizon'
$horizon=$yard
foreach($side in -1,1){
    foreach($i in -7..7) {
        $x=48*$i
        $h=$rng.Next(12,38)
        foreach($t in 0,1,2){
            Add-GardenForm Foothill $x (-11+$h*.5+8*$t) ((247+9*$t)*$side) (82-17*$t) ($h+10) (70-9*$t) @('83ae92','91bba0','a4c99b')[$t] ($rng.Next(-8,9))
        }
        Add-GardenForm BlueRidge ($x+14) 10 (330*$side) 116 ($rng.Next(80,142)) 92 '92bdb6' 5 ($rng.Next(-15,16))
        $j=$i*32
        Add-GardenForm Hillside (360*$side) 1 $j 88 ($rng.Next(26,64)) 63 '88b49d' 14
        if($i%2 -eq 0){
            if($side -gt 0){Detail Village 337 11 $j 26 28 31 @('ffe0a3','f5ac86','fcf0cd')[$rng.Next(3)]}
            Detail VillageRoof 337 26 ($j+8*$side) 32 2 21 'bf5d43' (26*$side)
            Detail VillageWindow 323.65 15 ($j+7*$side) .91 7 6 '517c94'
        }
        if($i%3 -eq 0 -and $i -ne 0) {
            Detail CloudPuff $x 94 (198*$side) 55 10 21 'e9f1ed'
            Set-GardenOval $yard.LastChild $false
            Detail CloudPuff ($x+5) 100 (198*$side) 31 14 19 'f4f7f2'
            Set-GardenOval $yard.LastChild $false
            Detail CloudPuff ($x-11) 98 (198*$side) 21 10 16 'f0f6f3'
            Set-GardenOval $yard.LastChild $false
        }
    }
}
$yard=$grassModel
$lighting=Add-PlaceItem $place.DocumentElement 'Lighting' 'Lighting'
function Add-EnvironmentSettings($item,$xml){
    $f=$place.CreateDocumentFragment()
    $f.InnerXml=$xml
    [void]$item.SelectSingleNode('Properties').AppendChild($f)
}
Add-EnvironmentSettings $lighting '<string name="TimeOfDay">10:00:00</string><bool name="GlobalShadows">true</bool><float name="Brightness">2.00</float><float name="ShadowSoftness">0.95</float><Color3 name="Ambient"><R>0.52</R><G>0.57</G><B>0.60</B></Color3><Color3 name="OutdoorAmbient"><R>0.64</R><G>0.704</G><B>0.746</B></Color3><Color3 name="ColorShift_Top"><R>0.017</R><G>0.016</G><B>0.005</B></Color3>'
Add-EnvironmentSettings (Add-PlaceItem $lighting 'Atmosphere' 'MorningSky') '<float name="Density">0.14</float><float name="Haze">0.36</float><float name="Glare">0.004</float><Color3 name="Color"><R>0.7412</R><G>0.8941</G><B>0.9608</B></Color3>'
Add-EnvironmentSettings (Add-PlaceItem $lighting 'SunRaysEffect' 'Sunbeams') '<float name="Intensity">0.003</float><float name="Spread">0.57</float>'
Add-EnvironmentSettings (Add-PlaceItem $lighting 'ColorCorrectionEffect' 'Spring') '<float name="Brightness">0</float><float name="Contrast">0.010</float><float name="Saturation">0.043</float>'
