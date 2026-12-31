# Two opposed quarter-turn stairs. Each flight rises 4.8 studs over 10.8.
$null=Block Mezzanine 0 9.25 34.5 122 .7 10 '99643c' 528
Detail UpperRunner 0 9.63 34.4 120 .06 6 '813749'
foreach($q in 31.6,37.2){Detail Trim 0 9.69 $q 120 .038 .17 'e4b75f'}
function Add-Newel($x,$y,$z){
    $null=Block Newel $x ($y+1.55) $z .5 3.1 .5 '70482e' 512
    Detail PostCap $x ($y+3.16) $z .76 .25 .76 'eac379'
    Detail PostBall $x ($y+3.52) $z .56 .56 .56 'b5843b' 0 45
}
function Add-Railing([double]$a,[double]$b){
    $x=($a+$b)*.5
    $null=Block BalconyRail $x 12.32 29.73 ($b-$a) .34 .44 '663e2c' 512
    Detail BalconyCap $x 12.53 29.73 ($b-$a) .09 .46 'e9bd73'
    $null=Block BalconyFoot $x 9.85 29.73 ($b-$a) .4 .42 '885539' 512
    $n=[Math]::Ceiling(($b-$a)/1.45)
    for($j=0;$j -le $n;$j++){
        $px=$a+($b-$a)*$j/$n
        if($j%7 -eq 0 -or $j -eq $n){Add-Newel $px 9.6 29.73}
        else{
            $null=Block Baluster $px 11.1 29.73 .19 2.26 .2 'a56d40' 512
            if($j%2){Detail RailDiamond $px 11.1 29.73 .56 .56 .27 'dbac65' 0 0 45}
        }
    }
}
Add-Railing -60.55 -38.8
Add-Railing -30.8 30.8
Add-Railing 38.8 60.55
foreach($s in -1,1){
    $c=34.8*$s
    $null=Block StairLanding $c 4.5 14.7 8 .6 8 'b48350' 528
    $null=Block LandingRail ($s*38.6) 7.55 14.7 .4 .38 8 '70452c' 512
    $null=Block LandingRail $c 7.55 10.9 8 .38 .39 '70452c' 512
    foreach($u in -3.8,3.8){
        foreach($v in -3.8,3.8){
            $null=Block LandingPier ($c+$u) 2.13 (14.7+$v) .58 4.26 .58 '895536' 512
            Add-Newel ($c+$u) 4.8 (14.7+$v)
        }
    }
    foreach($i in 0..11){
        $h=.4*($i+1)
        $x=$s*(20.45+.9*$i); $z=19.15+.9*$i
        $null=Block GalleryStair $x ($h-.32) 14.7 .9 .64 8 'ae7b49' 528
        $null=Block GalleryStair $c ($h+4.48) $z 8 .64 .9 'ae7b49' 528
        Detail Tread ($x-.41*$s) ($h+.01) 14.7 .18 .06 8 'f0cc83'
        Detail Tread $c ($h+4.81) ($z-.41) 8 .06 .18 'f0cc83'
        foreach($edge in -3.8,3.8){
            $null=Block Spindle $x ($h+1.29) (14.7+$edge) .17 2.7 .2 '865433' 512
            $null=Block Spindle ($c+$edge) ($h+6.09) $z .2 2.7 .17 '865433' 512
        }
        if($i%2){
            Detail RailRod ($s*38.6) 6.15 (10.7+$i*.667) .24 2.7 .24 '99603b'
            Detail RailRod ($c+$i*.667-4) 6.15 10.9 .24 2.7 .24 '99603b'
        }
    }
    foreach($edge in -3.8,3.8){
        Add-Newel ($s*20.12) 0 (14.7+$edge)
        foreach($y in -.59,2.69){
            $wood=if($y -gt 0){'76442d'}else{'966539'}
            Detail StairRail (25.4*$s) (2.6+$y) (14.7+$edge) 11.88 .4 .46 $wood 0 0 (23.9625*$s)
            Detail StairRail ($c+$edge) (7.4+$y) 24.1 .46 .4 11.88 $wood -23.9625
        }
    }
    # Storage bays support the high end of each flight.
    $null=Block SeedCupboard $c 2.25 25.75 7.95 4.5 7.45 '785334' 512
    Detail SeedTop $c 4.54 25.75 8.3 .28 7.7 'bd8e50'
    foreach($u in -1,1){
        foreach($v in 1.2,3.25){
            Detail SeedDrawer ($c-4*$s) $v (25.75+$u*1.78) .19 1.8 3.3 'bd8144'
            Detail SeedPull ($c-4.16*$s) $v (25.75+$u*1.78) .18 .25 1.13 'ffda83'
        }
    }
    foreach($z in 10.9,18.5){Detail StairSkirt ($s*25.4) 2 $z 11.7 .63 .24 '77432e' 0 0 (23.9625*$s)}
    Detail GalleryFascia ($s*15.3) 9.19 29.45 30.55 .6 .16 '7e4f2d'
    Detail GalleryEdge ($s*15.3) 9.49 29.34 30.5 .12 .12 'dda956'
}
# Move the old overhead sign to the right jamb, clear of both viewing axes.
$viewSign=Block ViewSign -34 5.6 39.44 7.5 1.94 .34 'ffe4a7'
Add-Lettering $viewSign 5 '泳池花园 · 每日商店'
foreach($h in 4.58,6.62){Detail PlaqueBorder -34 $h 39.25 7.9 .2 .33 '764731'}

