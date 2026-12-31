# The villa is authored at avatar scale. Its rear windows face +Z.
$null=Block GalleryFloor 0 -.5 0 124 1 82 '85613d' 528
$null=Block Vault 0 21 0 124 1 82 'ffefc5'
$roomRng=[Random]::new(182)
# Narrow, staggered boards in pale golden oak. Keep the long grain parallel to the runner.
$boards=@('cea16b','d7ad79','c89a64','cfa169','cda06e','dbb17c')
foreach($i in -30..30){
    $a=-40.0
    while($a -lt 40){
        $b=if($a -eq -40){$a+$roomRng.Next(6,22)}else{$a+$roomRng.Next(16,26)}
        if($b -gt 35){$b=40}
        Detail Floorboard ($i*2) .008 (($a+$b)/2) 1.967 .015 ($b-$a-.041) $boards[$roomRng.Next($boards.Count)]
        $a=$b
    }
}
foreach($s in -1,1){
    $null=Block EndWall (61.5*$s) 10.25 0 1 20.5 82 'eed081'
    $null=Block FrontWall (35*$s) 10.25 -40.5 54 20.5 1 'f4d88b'
    Detail Wainscot (35*$s) 1.7 -39.89 54 3.4 .32 'a27446'
    Detail Wainscot (60.9*$s) 1.7 0 .32 3.4 80 'a27446'
    Detail Cornice 0 19.97 (39.4*$s) 123 .84 .89 '795536'
    Detail RunnerTrim (5.52*$s) .082 -4 .18 .028 66 'c8a36c'
    Detail DoorCasing (8.35*$s) 6 -39.6 1.2 12 1.1 '593c2c'
    Detail LeafArrow (1.15*$s) .12 -29 3.5 .055 .57 'ece2bd' 0 (-38*$s)
    Detail ExitPanel (4*$s) 5.9 -40.85 7.82 11.8 .38 '865331'
    Detail ExitPane (4*$s) 8 -40.56 6 5.6 .24 '865331'
    Detail ExitHandle (.92*$s) 4 -40.13 .58 1.32 .44 'e8b868'
}
# Timber-framed entrance and flower inlay visible from the spawn positions.
foreach($s in -1,1){
    Detail LintelBrace (5*$s) 15.52 -39.43 12.11 .83 .67 '734928' 0 0 (-32*$s)
    $sconce=Block FrontSconce (11.5*$s) 7.2 -39.34 1.17 1.89 1.22 'ffe4b2' 288
    foreach($h in 6.18,8.22){Detail SconceRim (11.5*$s) $h -39.34 1.62 .27 1.6 '765433'}
    foreach($x in 19,56){
        Detail OakStud ($x*$s) 10 -39.47 .73 19.6 .86 '815833'
    }
    foreach($j in 0..10){
        Detail RedBorder ($s*5.91) .063 (-34+6*$j) .37 .061 4.24 'ab835a'
    }
}
Detail LintelTie 0 12.12 -39.46 21 .83 .65 '603c27'
foreach($z in -17,1,19){
    foreach($n in 0..7){
        $a=$n*45
        $rad=$a*[Math]::PI/180
        Add-GardenForm RugPetal (1.51*[Math]::Sin($rad)) .118 ($z+1.51*[Math]::Cos($rad)) .97 .034 1.91 'c46b60' $a
    }
    Add-WovenBloom 0 .156 $z 1.24 'f5dc9c'
}
Detail Runner 0 .05 -4 11.6 .036 66 '813146'
foreach($s in -1,1){
    Detail RunnerHem (5.14*$s) .083 -4 .064 .03 66 'deb471'
    Detail RunnerShadow (5.87*$s) .026 -4 .28 .019 66 '9e6c50'
    foreach($j in -5..5){
        Add-GardenForm RugBud (4.88*$s) .113 (6*$j-4) .22 .021 .51 'deb778' (35*$s)
        Add-GardenForm RugBud (4.88*$s) .113 (6*$j-3.52) .22 .021 .51 'deb778' (-35*$s)
    }
    foreach($j in 0..6){
        $h=11.02+.74*$j
        Add-GardenForm Garland ($s*(8.87-.27*$j)) $h -38.26 1.62 .86 .81 '397055' 0 (-34*$s)
        Add-GardenForm GarlandTip ($s*(9.29-.27*$j)) ($h+.26) -38.01 1.22 .46 .48 '79b75b' 0 (32*$s)
        if($j%2 -eq 0){Add-GardenForm DoorBerry ($s*(8.78-.27*$j)) $h -37.81 .48 .5 .48 'e4894f'}
    }
}
$null=Block Lintel 0 16.25 -40.5 16 8.5 1 'f4d88b'
$null=Block ExitBackdrop 0 6 -41.5 17 12 1 '302528'
$exitSign=Block ExitPlaque 0 13.38 -38.58 15.1 2.22 .46 'f2d69f'
Add-Lettering $exitSign 2 '草坪广场 · 出口'
$door=Block ExitTrigger 0 5.8 -38 16 11.6 3 'ffffff'
Clear-Part $door
$door.SelectSingleNode("Properties/bool[@name='CanCollide']").InnerText='false'
foreach($x in -12,-6,0,6,12){foreach($z in 7,13,19,25){
    $spawn=Block GallerySpawn $x .12 $z 3.5 .2 3.5 'ffffff' 256 'SpawnLocation'
    Clear-Part $spawn
    $spawn.SelectSingleNode("Properties/bool[@name='CanCollide']").InnerText='false'
}}
$marker=Block HouseReturn 0 .15 -7 1 .1 1 'ffffff'
Clear-Part $marker
$marker.SelectSingleNode("Properties/bool[@name='CanCollide']").InnerText='false'


# Two storeys of real openings with transparent, collidable panes.
foreach($x in -46,46){
    $null=Block RearWall $x 10.25 40.5 32 20.5 1 'eed081'
}
$null=Block WindowBase 0 .53 40.5 60 1.06 1 '8a5c38'
$null=Block WindowBelt 0 9.64 40.5 60 1.86 1 '714b32'
$null=Block WindowTop 0 19.77 40.5 60 1.46 1 'c09860'
foreach($deck in 0,1){
    $bottom=1.06+$deck*9.51
    $height=if($deck){8.47}else{7.65}
    $mid=$bottom+$height/2
    $glass=Block GardenGlass 0 $mid 40.5 60 $height .25 'c1f5ff' 272
    Clear-Part $glass
    $glass.SelectSingleNode("Properties/float[@name='Transparency']").InnerText='.92'
    Detail OakSill 0 $bottom 39.97 60.6 .22 1.23 '996637'
    foreach($x in -30,-25,11,30){
        Detail Mullion $x $mid 40  .56 $height .8 '825835'
        Detail GlazingBead $x $mid 39.54 .21 $height .17 'b99568'
    }
    if($deck){
    Detail Transom 0 ($bottom+$height-1.28) 40 60 .19 .47 '765337'
    foreach($x in -26,-23,-17,-6,0,6,17,23,26){
        Detail UpperLight $x ($bottom+$height-.64) 40 .17 1.28 .43 '9b7246'
    }
    }
    foreach($s in -1,1){
        for($k=0;$k -lt 4;$k++){
            Detail Curtain (($s*(28.7+.5*$k))) $mid (39.2-.24*($k%2)) .67 $height .52 @('526a80','758ea0')[$k%2]
        }
        Detail CurtainTie (29.45*$s) ($mid-.84) 38.85 2.6 .51 .62 'b79564'
    }
}
. (Join-Path $PSScriptRoot 'lobby.ps1')

foreach($x in -50,-24,0,24,50){
    if($x -eq 0){continue}
    Detail CrossBeam $x 19.46 0 1.1 1.53 80 '865e39'
    foreach($s in -1,1){
        Detail BeamKnee $x 16.74 ($s*36.86) .94 .8 8.16 '9e7548' (-37*$s)
    }
    Add-Pendant $x -15
    Add-Pendant $x 17
}
# Reading nook and kitchen share the roof timber, woven fabric and ceramic accents.
function HousePlant([double]$x,[double]$y,[double]$z){
    Add-GardenForm ClayPot $x ($y+.59) $z 1.63 1.36 1.63 'a65c43'
    Add-GardenForm Rim $x ($y+1.17) $z 1.91 .35 1.91 'd3895f'
    Add-GardenForm Soil $x ($y+1.27) $z 1.52 .24 1.52 '522f2a'
    foreach($n in -1,0,1){
        Add-GardenForm IndoorLeaf ($x+$n*.49) ($y+1.8-.1*$n) $z .66 1.33 .52 @('5e9939','92c748','7bb041')[$n+1] (35*$n) (-42*$n)
    }
}
foreach($x in -32,32){
    HousePlant $x 0 37
    HousePlant $x 9.6 37

}
foreach($x in -47,-32){
    $null=Block Bookcase $x 5 -38.44 14.9 10 2.66 '71482d'
    foreach($y in .74,3.74,6.74){
        Detail Shelf $x $y -37 14.6 .21 1.5 'b47f4b'
        for($i=0;$i -lt 14;$i++){
            $h=1.5+$roomRng.NextDouble()
            $start=if($x -lt -40){2+[int]$y}else{9-[int]$y}
            if($i -eq $start){
                foreach($t in 0..3){Detail StackBook ($x-5.6+$i) ($y+.34+.42*$t) -36.81 2.68 .38 1.12 @('807552','447774','e9bd75','a34741')[$t] 0 (5*$t)}
            }
            if($i -ge $start -and $i -le $start+2){continue}
            if($i -eq $start+3){Detail LeanBook ($x-6.23+$i) ($y+1.26) -36.8 .77 2.24 1.04 'a35a33' 0 0 -16; continue}
            if($i -eq $start+4){continue}
            Detail BookSpine ($x-6.5+$i) ($y+.12+$h/2) -36.91 .87 $h 1.02 @('50737c','8c4751','ae885e','587267','bfb8a9')[$roomRng.Next(5)]
        }
    }
}
$null=Block ReadingTable -40 1.25 -18 14 .56 7 '9a6b41' 528
foreach($s in -1,1){
    Detail TableSupport (-40+$s*5.6) .69 -18 .87 1.38 5.27 '684629'
    $null=Block ReadingBench -40 .81 (-18+$s*5.45) 12 1.62 2.38 '805738' 528
    Detail BenchPad -40 1.71 (-18+$s*5.45) 11.78 .19 2.21 '627e90'
    Detail Atlas (-40+3.44*$s) 1.66 -18 2.56 .31 3.11 '416174' 0 (11*$s)
    Detail Pages (-40+3.44*$s) 1.86 -18 2.33 .11 2.84 'dbd3be' 0 (11*$s)
}
HousePlant -40 1.53 -18
$null=Block Kitchen 39 1.77 -37 33 3.54 5 '856344' 528
Detail Worktop 39 3.65 -37 34 .4 5.5 'fff1cd'
foreach($x in 26,32,38,44,50){
    Detail Cabinet $x 1.9 -34.43 5.72 2.86 .22 'c69c61'
    Detail CabinetPull $x 2.62 -34.18 1.15 .22 .28 'b79766'
    Detail UpperCabinet $x 9.5 -38.49 5.74 5.35 2.8 '875e39'
    Detail Hutch $x 9.5 -37 4.81 4.36 .23 'e4c488'
    Detail Pull $x 8.18 -36.78 .48 .48 .46 'c4a175'
}
foreach($x in 24,51){HousePlant $x 3.86 -36}
$null=Block BreakfastBar 38 1.48 -18 22 2.96 5 '916039' 528
Detail ButcherBlock 38 3.12 -18 23 .48 5.83 'c79b61'
foreach($x in 30,35,40,45){
    $null=Block Stool $x 1 -12.65 2 2 2 '674331'
    Detail Seat $x 2.12 -12.65 2.41 .35 2.41 '607b8d'
}
foreach($i in -3..3){
    Detail OrchardFruit (39+.82*$i) 4.12 (-18+.71*($i%2)) 1.1 1.08 1.1 @('d94431','ffb22d','90bf43')[($i+3)%3] 0 (22*$i) 15
}

. (Join-Path $PSScriptRoot 'gallery.ps1')
$null=Block Hearth -58 5 0 6 10 17 'a7805c' 848
Detail HearthMouth -54.85 3.2 0 .45 6.4 11 '272126'
Detail Mantel -57 7.2 0 7.5 1 19 'd9bf91'
foreach($u in -3.6,-2.3,-1,.3,1.6,2.9){
    $h=4.65-.55*[Math]::Abs($u)+.5*[Math]::Sin(4*$u)
    Detail Ember -53.88 (1.03+.5*$h) $u 1.47 $h 1.81 'ff741e' (23*[Math]::Sin($u*3)) $(if($u -gt 0){180}else{0}) 0 'WedgePart'
    Detail FlameCore -53.13 (1.07+.29*$h) $u 1.15 (.58*$h) 1.35 'ffd45a' (-12*$u) 0 0 'WedgePart'
}
$s=-1
    foreach($x in -43,38){
        if($x -gt 0){
            Detail HerbFrame $x 14 -39.5 10.4 4.92 .5 '734429'
            Detail HerbPaper $x 14 -39.2 9.85 4.39 .26 'ffefc5'
            foreach($j in -1,0,1){
                Detail StemStudy ($x+3*$j) 14 -39 .11 3.22 .14 '476145'
                foreach($d in -1,1){Detail LeafStudy ($x+3*$j+.51*$d) (14+.38*$d) -38.91 1.42 .72 .17 @('508459','9ea945','598572')[$j+1] 0 0 (38*$d)}
            }
            continue
        }
        Detail LandscapeFrame $x 13.5 (39.73*$s) 10.3 6 .5 '7a4f2d'
        Detail Painting $x 13.5 (39.4*$s) 9.48 5.23 .21 '728497'
        Detail PaintingHill $x 12.12 (39.24*$s) 9.4 2.21 .23 '40545c'
        $mirror=if($x -in -38,53){-1}else{1}
        Detail PaintingSun ($x+2.4*$mirror) 14.54 (39.14*$s) 1.19 1.19 .17 'e5c894' 0 0 45
        foreach($n in 0..2){
            $px=$x+($n*2.62-2.62)*$mirror
            Detail MistySummit $px (12.6+.46*($n%2)) (39.05*$s) 2.77 2.77 .09 @('526371','556e74','627381')[$n] 0 0 45
        }
        Detail PaintedLake $x 11.81 (38.94*$s) 9.37 1.53 .11 '30465a'
        foreach($n in 0,1,2){
            Detail PaintedGlint ($x+($n*.62+1.1)*$mirror) (11.52+.36*$n) (38.83*$s) (1.35-.3*$n) .1 .12 'b9ae93'
            $px=$x+($n*.99-3.61)*$mirror
            foreach($k in 0,1,2){
                $w=1.08-.16*$k
                Detail PaintedPine $px (12.39+.66*$k+.56*($n%2)) (38.83*$s) $w $w .15 '253642' 0 0 45
            }
        }
    }
. (Join-Path $PSScriptRoot 'rooms.ps1')
. (Join-Path $PSScriptRoot 'backyard.ps1')
