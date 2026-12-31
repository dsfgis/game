# Decorative forms are anchored, ignored by raycasts and never participate in physics.
function Add-GardenForm($name,$x,$y,$z,$w,$h,$d,$tone,$yaw=0,$tilt=0,$fade=0,$pitch=0) {
    Detail $name $x $y $z $w $h $d $tone $pitch $yaw $tilt
    Set-GardenOval $yard.LastChild $false
    if($fade -gt 0){
        Clear-Part $yard.LastChild
        $yard.LastChild.Properties.SelectSingleNode("float[@name='Transparency']").InnerText=[Xml.XmlConvert]::ToString([double]$fade)
    }
}
function Add-OrchardTree([double]$x,[double]$z,[double]$size,$fruit) {
    $seed=[Math]::Abs([int](37*$x+73*$z))
    $t=$seed%3
    $leaves=@('519957','579e53','499458')[$t]
    $tips=@('92c956','a1cd62','8dc967')[$t]
    $mid=@('72b450','7cb451','69b362')[$t]
    if($elevation -eq 0){
        foreach($layer in 1,2){
            $w=(11.3-3.34*$layer)*$size
            Add-GardenForm OrchardShade ($x-.38*$size) (.11+.013*$layer) $z $w .014 (.78*$w) '255d49' 18 0 (.935-.062*$layer)
        }
    }
    # Retain the trunk collision box. Roots taper towards the surrounding grass.
    $null=Block Trunk $x (3.5*$size) $z (1.7*$size) (7*$size) (1.7*$size) '956045' 512
    Add-GardenForm Bark $x (3.18*$size) $z (2.57*$size) (8.18*$size) (2.54*$size) '955f40' 0 2
    foreach($n in -1,1){
        Add-GardenForm RootFlare ($x+.95*$size*$n) (.41*$size) ($z+.36*$n) (2.65*$size) (1.23*$size) (1.46*$size) '815337' -24 (-25*$n)
        Add-GardenForm Branch ($x+1.32*$n*$size) (5.35*$size) $z (1.27*$size) (5.7*$size) (1.31*$size) '986244' 0 (-39*$n)
        $bx=$x+2.29*$n*$size
        $by=(8.3+.64*$n+.17*$t)*$size
        Add-GardenForm ShadeLeaves $bx ($by-1.39*$size) $z (6.17*$size) (3.67*$size) (7.45*$size) '3d804e' (14*$n) (7*$n)
        Detail AppleLeaves $bx $by $z (6.86*$size) (5.63*$size) (8.25*$size) $leaves 0 (14*$n) (8*$n)
        Set-GardenOval $yard.LastChild $true
        foreach($face in -1,1){
            $sx=$bx+.51*$n*$size
            $sz=$z+2.08*$face*$size
            Add-GardenForm LeafCloud $sx ($by+.75*$size) $sz (4.73*$size) (3.88*$size) (4.35*$size) $mid (23*$n) (13*$face)
            Add-GardenForm SunLeaf ($sx-.51*$size) ($by+1.98*$size) ($sz+.9*$face*$size) (2.24*$size) (.81*$size) (1.53*$size) $tips (27*$face) (17*$n)
        }
    }
    Add-GardenForm AppleCrown ($x-.33*$size) (10.48*$size) $z (7.3*$size) (5.31*$size) (7.55*$size) $mid 25 -8
    Add-GardenForm SunlitCrown ($x+.32*$size) (11.62*$size) ($z-.52*$size) (5.88*$size) (3.5*$size) (5.97*$size) $tips 32 -11
    foreach($k in 1..6){
        # One layout RNG sample per fruit, as in the original orchard.
        $u=$rng.NextDouble()
        $sg=if($k%2){-1}else{1}
        $dx=([Math]::Floor(($k-1)/2)-1)*2.88+.53*($u-.5)
        $px=$x+$dx*$size
        $py=(7.47+1.13*$u+.21*$dx)*$size
        $pz=$z+$sg*$(if([Math]::Abs($dx) -gt 1){3.78}else{3.18})*$size
        $r=(.71+.23*$u)*$size
        Add-GardenForm Fruit $px $py $pz $r ($r*1.07) $r $fruit 0 (9*$sg)
        Add-GardenForm FruitLeaf ($px+.17*$r) ($py+.51*$r) $pz (.73*$r) (.22*$r) (.34*$r) '396d36' 18 27
        Add-GardenForm FruitGlint ($px-.17*$r) ($py+.18*$r) ($pz+.414*$r*$sg) (.24*$r) (.14*$r) (.104*$r) 'ffdc8b' 0 29
    }
}
function Add-RidgeGarden($x,$z,$h,$span,$depth,$side,$index){
    # Overlapping rounded shoulders cover the straight vertical face while the
    # top remains flat and walkable and the stairs stay clear.
    foreach($j in 0..5){
        $s=($j-2.5)/5
        $bx=$x+$span*$s
        $lip=$z-$side*$depth*.5
        $f=.5+.5*[Math]::Sin(7.17*$j+5.03*$index)
        $r=($span/5)*(1.53+.58*$f)
        $rock=@('a28668','b89973','9e8467','ba9a73')[(3*$index+$j)%4]
        Add-GardenForm EarthBank $bx (.45*$h) $lip $r (1.11*$h) (4+2.24*$f) $rock (19*$s) (13*$s)
        Add-GardenForm BankSod $bx ($h+.12) $lip ($r*1.08) (1.95+.64*$f) (4.43+1.94*$f) '72b44f' (19*$s) (11*$s)
        if($j%2 -eq $index%2){
            Add-GardenForm BankMoss ($bx+.17) ($h-.35) ($lip-1.94*$side) ($r*.57) (1.44+$f) 1.87 '519749' 26 -11
            Add-GardenForm BankStone ($bx-.56) .71 ($lip-2.03*$side) (3.41+$f) (1.85+1.07*$f) 3.68 '96886d' 22 19
            Add-GardenForm BankStone ($bx+1.26) .46 ($lip-2.81*$side) 2.03 1.23 1.94 'c2b491' -18 11
        }
    }
    foreach($s in -1,1){
        Add-GardenForm EarthBank ($x+$s*$span*.5) (.43*$h) $z 6.8 (1.16*$h) ($depth*1.28) 'ab8b6b'
        Add-GardenForm BankSod ($x+$s*$span*.5) ($h+.15) $z 7.21 2.22 ($depth*1.27) '74b450'
    }
}
# The same eight-petal embroidery appears in the runner, counter and corner lamps.
function Add-WovenBloom($x,$y,$z,$scale,$accent){
    for($i=0;$i -lt 8;$i++){
        $a=$i*[Math]::PI/4
        $c=if($i%2){$accent}else{'e8c07d'}
        Add-GardenForm WovenPetal ($x+.62*$scale*[math]::Sin($a)) $y ($z+.62*$scale*[math]::Cos($a)) (.35*$scale) .026 (.74*$scale) $c ($i*45)
    }
    Add-GardenForm WovenHeart $x ($y+.016) $z (.58*$scale) .032 (.58*$scale) 'efc883'
}
