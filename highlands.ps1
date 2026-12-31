# Outdoor dimensions are authored at one stud per unit. Match the TOP of a tilted part
# to both landing heights, including the shift caused by its thickness.
function Add-Slope($name,[double]$x,[double]$sign,[double]$start,[double]$end,[double]$lo,[double]$hi,[double]$width,$color) {
    $run=$end-$start
    $angle=-$sign*[Math]::Atan2(($hi-$lo),$run)
    $z=$sign*($start+$end)/2-.22*[Math]::Sin($angle)
    $y=($lo+$hi)/2-.22*[Math]::Cos($angle)
    $null=Block $name $x $y $z $width .44 ($run/[Math]::Cos($angle)) $color 816 'Part' $angle
}
function Add-Approach($x,$sign,$level,$hand,$index) {
    $z=120*$sign
    $stone=if($sign -lt 0){'8ba0a7'}else{'c79072'}
    $null=Block CourtTerrace $x ($level/2) $z 44 ($level+.2) 37 $stone 800
    Detail RetainingCap $x ($level-.38) $z 44.35 .52 37.35 'f9e6b6'
    foreach($side in -1,1) {
        for($i=0;$i -lt 6;$i++){
            Detail RetainingStone ($x+22.04*$side) ($level*.45) ($z-15.25+6.1*$i) .4 ($level*.78) 5.92 $stone
        }
        foreach($j in -1,1){
            Detail Buttress ($x+20.5*$side) ($level/2) ($z+17.8*$j) 2.46 $level 2.54 'eed6a5'
            if($j -eq $sign -and $side -eq $hand){Bush ($x+20.5*$side) ($z+19.9*$j) .1 1.17}
        }
    }
    # Leave the side nearest the carved sign open, and vary the opposite corner.
    $px=$x-$hand*(12+$index%4*1.85)
    $pz=$z-20.84*$sign
    BorderBed $px $pz $index
    if($index%3 -eq 0){Bush ($px+3.5*$hand) ($pz-1.1*$sign) .1 .85}
    foreach($s in -1,1){
        $px=$x+23.67*$s
        $pz=$z+$plantRng.Next(-13,12)
        Detail Hillock $px .069 $pz 3.14 .52 4.74 '589e43' 0 (11*$s)
        Set-GardenOval $yard.LastChild $false
        Detail RockShade ($px+.18*$s) .284 $pz 2.97 .082 3.52 '438a43' 0 -18
        Set-GardenOval $yard.LastChild $false
        Add-GardenForm Rock $px .58 $pz 2.48 1.19 2.76 'a79679' ($plantRng.Next(45)) 11
        Add-GardenForm RockMoss ($px-.13*$s) 1.03 $pz 2.07 .48 2.16 '7ca54e' 15 7
        if($s -eq $hand){
            Add-GardenForm Rock ($px+1.4*$s) .41 ($pz+1.86) 1.73 .85 1.62 'c9b48f' 26 -14
            Tuft ($px+1.4*$s) ($pz-1.35) .85
        }
    }
    foreach($s in -1,1){
        foreach($j in -1,1){
            $bx=$x+21.9*$s
            $bz=$z+16.59*$j
            Add-GardenForm TerraceBed $bx .22 $bz 5.72 .89 5.98 '548f48' 13
            Add-GardenForm TerraceHolly ($bx+.83*$s) 1.06 $bz 3.31 2.28 4.56 '418052' 25 -9
            Add-GardenForm TerraceHolly ($bx+.44*$s) 1.68 ($bz-.89*$j) 2.69 2.23 3.04 '62a64f' 13 11
            Add-GardenForm TerraceHolly ($bx+1.17*$s) 1.27 ($bz+1.29*$j) 2.26 1.61 2.42 '80b755'
            Add-GardenForm TrailingIvy ($bx+.28*$s) ($level-.43) $bz 1.06 1.85 2.42 '558b49' 0 (7*$s)
        }
    }
    # A cobbled walk forks into a registration alcove, leaving the ramp clear.
    $null=Block GardenWalk $x .16 (75.25*$sign) 11 .2 21.5 $jointColor 816
    $from=if($sign -lt 0){-86}else{64.5}
    foreach($s in -1,1){
        Add-Flags Cobble $true $from ($from+21.5) ($x+2.75*$s) 5.5 .292 (5+($s*$sign+1)/2) 'entry' $s
    }
    # Keep a short direction cue only at the turn to the registration marker.
    $route=if($sign -lt 0){'348f91'}else{'df7842'}
    foreach($u in -1,1){
        Detail TurnMarker ($x+$hand*2.27) .334 ($sign*80+$u*1.01) .62 .036 2.65 $route 0 (-34*$hand*$u)
    }
    Detail EntryBranch ($x+$hand*.94) .33 ($sign*80) 3.56 .032 .52 $route
    $bx=$x+$hand*12
    $null=Block SignCourt ($x+$hand*10) .22 (82.5*$sign) 9 .26 7 $paveColors[2] 816
    Detail SignInlay $bx .37 (82.5*$sign) 3.86 .035 3.32 'bfa58a' 0 12
    if($index%2 -eq 0){Tuft ($bx+3*$hand) (89.8*$sign) .95}
    $beforeLamp=$yard.LastChild
    $null=Block SignalPost ($bx+$hand*5.65) 3.75 (82.5*$sign) .64 7.34 .64 '604a40' 512
    $null=Block CourtBeacon ($bx+$hand*5.65) 7.95 (82.5*$sign) 1.88 2.1 1.88 'baf995' 288
    Detail LanternBase ($bx+$hand*5.65) 6.81 (82.5*$sign) 2.31 .36 2.31 '3f4746'
    Detail Cap ($bx+$hand*5.65) 9.17 (82.5*$sign) 2.66 .42 2.66 '624c51'
    Detail Finial ($bx+$hand*5.65) 9.71 (82.5*$sign) .71 .71 .71 'ffc85c' 0 45 45
    Resize-Group $beforeLamp $bx .35 (82.5*$sign) .39 .34 .39
    Add-Slope CourtRamp $x $sign 86 101.5 .26 ($level+.52) 11 $paveColors[1]
    foreach($s in -1,1){
        Add-Slope RampTrim ($x+5.8*$s) $sign 86 101.5 .32 ($level+.59) .64 'ba754e'
        for($k=0;$k -lt 4;$k++) {
            $height=.26+($level+.26)*(($k+.5)/4)
            $null=Block RampSkirt ($x+5.8*$s) ($height/2) ((87.94+$k*3.875)*$sign) .6 $height 3.86 'b48b66' 816
        }
    }
    $angle=-$sign*180/[Math]::PI*[Math]::Atan2(($level+.26),15.5)
    for($q=1;$q -lt 8;$q++){
        $yy=.288+($level+.26)*$q/8
        $zz=$sign*(86+15.5*$q/8)
        Detail RampJoint $x $yy $zz 10.93 .024 .062 'cca979' $angle
        foreach($s in -1,1){
            Detail RampDiamond ($x+4.62*$s) ($yy+.024) $zz .38 .04 .38 'a77540' $angle
        }
    }
    foreach($s in -1,1){
        foreach($t in 0,1){
            $px=$x+$s*6.12
            $py=.26+$t*($level+.26)
            $pz=$sign*(86.5+14.5*$t)
            Detail Newel $px ($py+1.06) $pz .86 2.86 .86 '75442f'
            Detail Trim $px ($py+2.43) $pz 1.26 .3 1.26 'e9b55b'
            Detail StoneCap $px ($py+2.83) $pz .86 .65 .86 'fff2c7' 0 45
        }
        Detail RampRail ($x+$s*6.12) (2.23+$level/2) ($sign*93.75) .37 .4 (14.7/[Math]::Cos($angle*[Math]::PI/180)) 'a6794f' $angle
    }
    for($k=0;$k -lt 6;$k++){
        $h=.26+($level+.26)*$k/6
        Detail UnderRamp $x ($h/2) ((86+($k+.5)*15.5/6)*$sign) 11.4 $h (15.5/6) $stone
    }
    for($k=0;$k -lt 12;$k++){
        $h=.1+($level+.42)*(12-$k)/12
        $null=Block RearStep $x ($h/2) ((139.1+$k*1.2)*$sign) 10 $h 1.2 $paveColors[4] 816
        Detail Nosing $x ($h+.018) ((139.56+$k*1.2)*$sign) 10 .03 .17 'bb8060'
    }
    # Vary the specimen beds by court. Some walks lead through open lawn.
    $px=$x-$hand*(12.5+$index%3)
    $pz=$sign*(75+$index%3*3)
    if($index -in 1,4,7,9) {
        $bloom=$petals[$index%4]
        $null=Block FlowerBed $px .55 $pz 6.4 1 4.8 'bb724e' 848
        Detail TopSoil $px 1.14 $pz 5.9 .24 4.25 '865738'
        Bush ($px+.74) $pz 1.3 1.02
        Flower ($px-1.56) ($pz-.47*$sign) $bloom 3.35
        Flower ($px+.03) ($pz-1.22*$sign) 'fff4b0' 2.63
    } elseif($index -in 2,5,8) {
        Flower $px $pz $petals[$index%4] .92
        Tuft ($px-1.65) ($pz+.7) .69
    }
    foreach($s in -1,1) {
        Detail CurbStripe ($x+7.5*$s) .374 (64.1*$sign) 3.8 .05 .59 'fff3d0'
        for($u=0;$u -lt 3;$u++){
            Detail Crossing ($x+(.86+1.8*$u)*$s) .49 (60*$sign) 1.05 .031 6.5 'f6eed6'
        }
    }
}
