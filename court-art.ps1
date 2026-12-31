# Accent, alternate petals, foliage and pollen. North to south, west to east.
$courtGardens=@(
    @('Daisy','fff2ce','f6cf64','72b05c','e9a33f'),
    @('Orchard','fa7963','ffdfbe','5c9d53','f1be63'),
    @('Sunflower','ffb637','ffda55','76ad51','8f5632'),
    @('Brook','8cd9df','fff0c8','559d80','ffd37c'),
    @('Windmill','ff9462','ffe1b2','85b453','f7cd6a'),
    @('Rose','e6586d','ffa696','54986b','ffb775'),
    @('Melon','ff9675','f25254','569444','ffdf8a'),
    @('Toadstool','e76449','ffba77','7ea651','f7e1ad'),
    @('Cherry','ffa7bc','ffd3d1','86b466','db865a'),
    @('Royal','b79af3','e1bcff','598e83','ffcf57')
)
function Add-GardenFinial($x,$z,$s,$f,$garden){
    $style,$main,$alt,$green,$heart=$garden
    Add-GardenForm PlinthShade $x .856 $z 3.05 .027 2.72 'b5a188' 17 0 .63
    Add-GardenForm LanternCap $x 2.94 $z 1.85 .61 1.85 $green
    $rim=if($s -eq $f){$main}else{$alt}
    switch($style){
        'Orchard' {
            Add-GardenForm AppleBud $x 3.42 $z 1.05 .94 .98 $main
            Add-GardenForm AppleLeaf ($x+.3) 3.89 $z .68 .19 .34 $green 18 24
        }
        'Melon' {
            Add-GardenForm TinyMelon $x 3.36 $z 1.3 .91 .91 '9ace48'
            foreach($i in 0..2){
                Add-GardenForm MelonBand $x 3.36 $z 1.33 .965 .187 '428344' 0 0 0 (60*$i)
            }
        }
        'Toadstool' {
            Add-GardenForm MushroomStem $x 3.38 $z .59 .86 .59 'ffe6be'
            Add-GardenForm MushroomCap $x 3.68 $z 1.46 .83 1.46 $rim
            foreach($i in -1,1){Add-GardenForm MushroomSpot ($x+.27*$i) 3.94 ($z+.39*$i) .25 .17 .25 'fff0d3'}
        }
        'Windmill' {
            foreach($j in 0..3){
                $a=$j*[Math]::PI*.5+.36
                Add-GardenForm WindPetal ($x+.52*[Math]::Cos($a)) 3.32 ($z+.52*[Math]::Sin($a)) .94 .29 .52 $(if($j%2){$main}else{$alt}) (-90*$j)
            }
            Add-GardenForm WindHub $x 3.44 $z .46 .37 .46 $heart
        }
        'Brook' {
            foreach($i in -1,0,1){Add-GardenForm WaterStone ($x+.29*$i) (3.39+.18*$i) $z (1.16-.25*$i) .39 .86 @('58949c','91cccb','e8dab1')[$i+1] (27*$i)}
        }
        default {
            $petals=if($style -eq 'Sunflower'){8}elseif($style -eq 'Royal'){4}else{5}
            for($j=0;$j -lt $petals;$j++){
                $a=$j*360/$petals
                Add-GardenForm FinialPetal ($x+.49*[math]::Sin($a*[math]::PI/180)) 3.27 ($z+.49*[math]::Cos($a*[math]::PI/180)) .56 .43 .96 $rim $a
            }
            Add-GardenForm FinialHeart $x 3.45 $z .86 .47 .86 $heart
        }
    }
}
# Only resize the inlay. The paths, steps and terrace footprint stay unchanged.
function Set-CourtFinish([int]$material){
    $yard.LastChild.Properties.SelectSingleNode("token[@name='Material']").InnerText=[string]$material
}
# Crossing a seam with a few cut blades softens the grid without painting over aim guides.
function Add-SpringMargin($x,$z,$side,$index,$scatter){
    $yaw=$scatter.Next(-28,29)
    $length=.44+.22*$scatter.NextDouble()
    Detail CutGrass $x .725 $z $length .02 .146 '8ac750' 0 $yaw
    Set-GardenOval $yard.LastChild $false
    Detail CutGrass ($x+.22) .727 ($z+.21*$side) .32 .02 .123 '75b33c' 0 ($yaw-25)
    Set-GardenOval $yard.LastChild $false
    if($index%2){return}
    $height=.91+.11*$scatter.NextDouble()
    foreach($turn in -1,1){
        $leaf=if($turn -gt 0){'9dcf5e'}else{'71ad3e'}
        Detail SpringBlade ($x+.18*$turn) $height $z .58 .113 .217 $leaf 0 0 ($turn*41)
        Set-GardenOval $yard.LastChild $false
    }
    if($index%4 -eq 0){
        $tint=if($side -gt 0){'f5e2a3'}else{'f4f7e9'}
        foreach($angle in 12,102){
            Detail Primrose $x ($height+.205) $z .59 .111 .228 $tint 0 $angle
            Set-GardenOval $yard.LastChild $false
        }
        Detail SpringHeart $x ($height+.277) $z .18 .101 .18 'ebbc56'
        Set-GardenOval $yard.LastChild $false
    }
}
# Visual layers on the existing terrace. The invisible plane and join pads are never moved.
function Set-SodDetail($part=$yard.LastChild) {
    $flags=$place.CreateDocumentFragment()
    $flags.InnerXml="<bool name='CanTouch'>false</bool><bool name='CanQuery'>false</bool><bool name='CastShadow'>false</bool>"
    [void]$part.Properties.AppendChild($flags)
}
function Add-SodEdge($x,$z,$halfX,$halfZ,$side){
    # A narrow inset rim on the live side, then a visible cut face down to the walkway.
    foreach($axis in 0,1){
        $radius=if($axis){$halfZ}else{$halfX}
        $len=if($axis){2*$halfX+.14}else{2*$halfZ-.18}
        foreach($band in @(
            @('MowShoulder',-.34,.72,.51,.018,'61a94b'),
            @('SodLip',-.162,.75,.19,.052,'74b950'),
            @('RootLine',.138,.792,.13,.088,'478248'),
            @('EarthSeam',.253,.801,.135,.056,'907451'),
            @('RailRecess',.374,.793,.11,.031,'718452')
        )){
            $offset=($radius+$band[1])*$side
            if($axis){Detail $band[0] $x $band[2] ($z+$offset) $len $band[4] $band[3] $band[5]}
            else{Detail $band[0] ($x+$offset) $band[2] $z $band[3] $band[4] $len $band[5]}
            Set-SodDetail
        }
    }
    # Two narrow strips on the vertical outside face of the raised plinth.
    Detail CutEarth ($x+22.018*$side) .276 $z .046 .27 36.68 '96613d'
    Set-SodDetail
    Detail TurfCap ($x+22.021*$side) .474 $z .064 .122 36.71 '609c3c'
    Set-SodDetail
    Detail CutEarth $x .276 ($z+18.516*$side) 43.92 .27 .049 '96613d'
    Set-SodDetail
    Detail TurfCap $x .474 ($z+18.52*$side) 43.96 .122 .066 '609c3c'
    Set-SodDetail
}
function Add-MownPatch($cx,$cz,$i,$j,$tint,$scatter){
    # Long low tufts break up the 9x6 grid. Exclude the compass and keep the centre sparse.
    $rim=$i -in 0,8 -or $j -in 0,5
    if(!$rim -and ($i -in 3,4,5 -and $j -in 2,3 -or $scatter.Next(4) -ne 0)){return}
    $delta=if($scatter.Next(2)){7}else{-7}
    $packed=[Convert]::ToInt32($tint,16)+$delta*0x010101
    $shade=$packed.ToString('x6')
    $yaw=$scatter.Next(-26,27)
    $px=$cx+.98*($scatter.NextDouble()-.5)
    $pz=$cz+1.45*($scatter.NextDouble()-.5)
    $span=1.13+1.14*$scatter.NextDouble()
    Detail SwardPatch $px .722 $pz $span .022 (.35+.4*$scatter.NextDouble()) $shade 0 $yaw
    Set-GardenOval $yard.LastChild $false
    if($rim){
        Detail SwardPatch ($px+.46) .724 ($pz+.26) ($span*.64) .025 .38 $shade 0 ($yaw-16)
        Set-GardenOval $yard.LastChild $false
        # Different-sized tufts are offset from the patch centres. Leave some patches bare.
        if($scatter.Next(5) -ne 0){
            $stem=$px+$scatter.NextDouble()*1.72-.86
            $base=$pz+.55-$scatter.NextDouble()*1.1
            foreach($sign in -1,1){
                $blade=if($sign -gt 0){'8ec950'}else{'629e3a'}
                Detail GrassNotch ($stem+.096*$sign) .77 $base (.28+.19*$scatter.NextDouble()) .071 .11 $blade 0 ($yaw+17*$sign) (24*$sign)
                Set-GardenOval $yard.LastChild $false
            }
        }
    }
}
function Add-CourtInlay([double]$x,[double]$z,[double]$elevation){
    # Match Combat.width / height. Only the garden is scaled at export.
    $wide=224*(2/15)/$gardenScale
    $deep=160*(2/15)/$gardenScale
    $halfX=$wide*.5
    $halfZ=$deep*.5
    $tileX=$wide/9
    $tileZ=$deep/6
    $startX=$wide*7/24
    $galleryZ=$halfZ+2.1/$gardenScale
    $deckDepth=2*(17.55-$galleryZ)
    $north=$z -lt 0
    $flowers=$courtGardens[$courtNumber-1]
    # Behind the far sideline, broken planting beds frame the entrance.
    # All geometry remains behind the paved path. Keep the central ramp open.
    foreach($q in -1,1){
        $rimZ=$z-18.27
        $shade=if($q -lt 0){'32674d'}else{'407450'}
        Detail CedarTrellis ($x+13.72*$q) 1.47 $rimZ 13.64 .31 .37 'bc9464'
        foreach($j in 0..6) {
            $bx=$x+$q*(7.86+1.98*$j)
            $f=.5+.5*[Math]::Sin($courtNumber*1.25+3.64*$j+2*$q)
            $h=1.4+.65*$f
            $az=$rimZ-.14
            Detail CedarPicket $bx ($h*.5+.57) $az .81 $h .24 'eddfbc' 0 0 (6*$f-3)
            Detail CedarTip $bx ($h+.52) $az .569 .569 .237 'eddfbc' 0 0 (42+6*$f)
            Add-GardenForm HedgeTier $bx .91 ($az+.27) 3.41 (1.16+1.02*$f) 1.64 $shade (13*$j)
            Add-GardenForm HedgeCushion ($bx+.21*$q) (1.1+.27*$f) ($az+.61) 2.43 (1.11+.65*$f) 1.39 $flowers[3] (11*$j) (14*$f-9)
            Add-GardenForm HedgeSprout ($bx-.44*$q) (1.43+.34*$f) ($az+.93) 1.38 .76 .83 '8bbb57' 18 -12
            if($j%3 -ne 1){
                $tone=$flowers[1+$j%2]
                foreach($a in 0,60,120){
                    Add-GardenForm HedgeBloom $bx (1.62+.41*$f) ($az+1.11) .81 .24 .33 $tone $a 22
                }
                Add-GardenForm HedgePollen $bx (1.77+.41*$f) ($az+1.11) .26 .17 .26 $flowers[4]
            }
        }
    }
    # Match the quieter Meadow ramp on devices that display the tiled lawn.
    $lawnDark='60ac4b','69b04c','70b44e','75b84e'
    $lawnLight='7abc51','7ebe53','83c355','87c657'
    $edge=if($north){'628675'}else{'a07e62'}
    $petal=if($north){'9dcf5e'}else{'a4cb6e'}
    $ribbon=@('66a899','739db3','9594be','6aa686','69a3b0','c8785e','d99351','ce7c7b','c78a6c','d4a75d')[$courtNumber-1]
    $ivory='f3e6ad'
    $gold='c7a66c'
    # Only the border around the courts uses this softer limestone palette.
    $courtStone='dcd5b9','e6dfc4','e4dcc6','e9e2c9','e3d9bf','ded7c2'
    $walkTone=$courtStone[($courtNumber+1)%$courtStone.Count]
    $walkTrim='d8cfb7'
    $null=Block PlotBorder $x .29 $z 44 .46 37 'ddd5bd' 800
    $null=Block JoinPad $x .54 $z 42 .28 35 '66a946' 1280
    # Invisible plane used for world placement and pointer projection only.
    Detail DuelBounds $x .91 $z $wide .03 $deep 'ffffff'
    Clear-Part $yard.LastChild
    foreach($attr in 'CanTouch','CanQuery'){
        $flag=$place.CreateElement('bool')
        $flag.SetAttribute('name',$attr)
        $flag.InnerText='false'
        [void]$yard.LastChild.Properties.AppendChild($flag)
    }
    # Scatter only cosmetic details. Keep the seeded world layout independent of this pass.
    $margin=[Random]::new(4380+$courtNumber)
    $paint=[Random]::new(717+$courtNumber)
    $spring=[Random]::new(8340+$courtNumber)
    $patches=[Random]::new(48200+$courtNumber)
    foreach($i in 0..8){
        foreach($j in 0..5){
            $cx=$x+($i-4)*$tileX
            $cz=$z+($j-2.5)*$tileZ
            $tint=Get-GrassTone $i $j $courtNumber
            Detail LawnCheck $cx .694 $cz $tileX .032 $tileZ $tint
            Set-CourtFinish 1280
            Add-MownPatch $cx $cz $i $j $tint $patches
            if($j -in 0,5 -and $i -lt 8){
                $side=if($j){1}else{-1}
                $offset=$halfZ-.7-1.19*$spring.NextDouble()
                Add-SpringMargin ($cx+.5*$tileX) ($z+$side*$offset) $side ($i+$courtNumber) $spring
            }
            # Short grass along the edge catches side light. Keep the firing lanes clear.
            if($j -in 0,5 -and $i%2 -eq 0){
                $side=if($j){1}else{-1}
                $px=$cx+2.72*$margin.NextDouble()-1.36
                $pz=$z+$side*($halfZ-.46-1.14*$margin.NextDouble())
                $turn=$margin.Next(-39,39)
                Detail WornGrass $px .724 $pz (.68+.73*$margin.NextDouble()) .017 .18 $(if($i%4){'78b844'}else{'91cb4b'}) 0 $turn
                Set-GardenOval $yard.LastChild $false
                Detail EdgeBlade $px .804 $pz .093 .23 .049 '9dcf5e' 0 $turn -32
                Detail EdgeBlade ($px-.12) .793 $pz .086 .21 .052 '6fa65e' 0 $turn 28
                if($margin.Next(2) -eq 0){
                    Detail DryLeaf ($px+.41) .758 ($pz-.18*$side) .38 .042 .17 'c6c98e' 0 (37+$turn) 4
                }else{
                    Add-RoundPiece FieldPebble ($px+.39) .753 $pz .068 .23 'cbc0a8'
                }
            }
            if(($i+2*$j)%5 -eq 1){
                Add-Clover ($cx+2.7*$paint.NextDouble()-1.35) .731 ($cz+2.9*$paint.NextDouble()-1.45) (.16+.15*$paint.NextDouble()) '8dc951' -Round
            }
            if($j -notin 2,3 -and $paint.Next(3) -ne 0){
                $px=$cx+2.7*$paint.NextDouble()-1.35
                $pz=$cz+3*$paint.NextDouble()-1.5
                $angle=$paint.Next(165)
                Detail MownLeaf $px .73 $pz .43 .024 .15 '8cc551' 0 $angle
                Set-GardenOval $yard.LastChild $false
                Detail MownLeaf ($px+.27) .734 ($pz+.18) .21 .025 .13 '98cb54' 0 ($angle+49)
                Set-GardenOval $yard.LastChild $false
                if(($j -eq 0 -or $j -eq 5) -and $i%3 -eq 1){
                    $tint=if(($i+$courtNumber)%2){'f4f7e8'}else{'f9dc92'}
                    Add-RoundPiece Wildflower ($px-.13) .761 $pz .047 .29 $tint
                    Add-RoundPiece Floret ($px-.13) .795 $pz .03 .13 'e6c566'
                }
            }
        }
    }
    foreach($s in -1,1){
        Add-SodEdge $x $z $halfX $halfZ $s
        Add-FieldMargins $x $z $halfX $halfZ $galleryZ $deckDepth $s $courtNumber
        # Turquoise and coral stay legible on the sunlit turf.
        $team=if($s -lt 0){'6bdfde'}else{'ed7753'}
        Detail GoldLip ($x+21.77*$s) .55 $z .17 .06 36.74 $gold
        Detail GoldLip $x .55 ($z+18.29*$s) 43.73 .06 .17 $gold
        $trimX=$x+($halfX+21)*.5*$s
        Detail SidePaint $trimX .733 $z (21-$halfX) .06 ($deep+.5) $walkTone
        Detail Keyline ($x+$halfX*$s) .785 $z .17 .036 ($deep+.18) $ivory
        Detail SplitLine $x .74 ($z+($halfZ+4.09)*.5*$s) .097 .032 ($halfZ-4.21) 'e3e5cf'
        Detail GateStripe ($x+($halfX+.74)*$s) .796 $z .52 .046 8.4 $team
        foreach($v in -1,1){
            Detail SideAccent ($x+($halfX+.64)*$s) .783 ($z+8.7*$v) .53 .035 8.35 $walkTrim
        }
        # Team starting spots and aim reference. Keep both centres open for plants.
        $sx=$x+$s*$startX
        foreach($k in 0..11){
            $a=$k*[Math]::PI/6
            Detail StartArc ($sx+1.69*[Math]::Sin($a)) .758 ($z+1.69*[Math]::Cos($a)) .78 .028 .14 $team 0 (30*$k)
        }
        foreach($v in -1,1){
            Detail StartTick ($sx-2.38*$s) .752 ($z+.27*$v) .85 .034 .19 $team 0 (-39*$s*$v)
        }
        # Tile galleries flank a generous opening at both ramp and stair.
        Detail SidePaint $x .71 ($z+($halfZ+17.55)*.5*$s) 42 .048 (17.55-$halfZ) $walkTone
        Detail Keyline $x .785 ($z+$halfZ*$s) ($wide+.14) .043 .17 $ivory
        Detail GardenSill $x .745 ($z+($halfZ+.27)*$s) 41.8 .065 .35 'b48b61'
        Set-CourtFinish 512
        Detail GiltRail $x .774 ($z+($halfZ+.45)*$s) 41.87 .042 .11 $gold
        foreach($i in -3..3){
            Detail DeckPlank ($x+1.52*$i) .759 ($z+$galleryZ*$s) 1.465 .048 ($deckDepth-.19) @('d4ac7b','d9b47f','e2bc8d')[($i+3)%3]
            Set-CourtFinish 512
            Add-RoundPiece BoardPin ($x+1.52*$i+.46) .804 ($z+($galleryZ-$deckDepth*.37)*$s) .034 .126 '966f43'
            Set-CourtFinish 1088
        }
        foreach($q in -1,1){
            foreach($n in 0..3){
                $slabX=$x+$q*(7.32+3.92*$n)
                Detail PavingStone $slabX .761 ($z+17.56*$s) 3.86 .057 1.04 $courtStone[($n+$courtNumber)%$courtStone.Count] 0 ($paint.NextDouble()*1.3-.65)
                Set-CourtFinish 816
                Detail StoneJoint ($slabX+1.951*$q) .78 ($z+17.56*$s) .069 .012 .98 $jointColor
                Detail SlabBevel $slabX .799 ($z+17.1*$s) 3.74 .023 .068 'ebe5cc'
                if($n%2 -eq 0){
                    Detail JointMoss ($slabX-1.92*$q) .807 ($z+17.64*$s) .124 .044 .56 '8e9d62' 0 7
                }
                Detail PavingNick ($slabX+1.57*$q) .803 ($z+17.36*$s) .48 .019 .052 $jointColor 0 (39*$s*$q)
            }
            $cx=$x+$q*13.23
            Detail GardenFrieze $cx .754 ($z+$galleryZ*$s) 15.34 .064 ($deckDepth-.27) $walkTrim
            Detail GardenInset $cx .802 ($z+$galleryZ*$s) 14.93 .048 ($deckDepth-.62) $courtStone[($courtNumber+$s)%$courtStone.Count]
            Detail TeamTile ($x+$startX*$q) .844 ($z+$galleryZ*$s) 4.11 .04 2.98 'a77b52'
            Detail TeamTile ($x+$startX*$q) .884 ($z+$galleryZ*$s) 3.85 .05 2.72 $(if($q -lt 0){'409f92'}else{'df7446'})
            foreach($v in -1,1){
                Detail VineLeaf ($x+($v*.43+15.96)*$q) .865 ($z+($galleryZ+.15)*$s) .87 .044 .36 $(if($v -gt 0){'91ba59'}else{'a7ca67'}) 0 (-32*$q*$s*$v)
                Set-GardenOval $yard.LastChild $false
            }
            # Low, lantern-topped corner plinths stay outside the live rectangle.
            $px=$x+19.39*$q; $pz=$z+$galleryZ*$s
            Detail CornerBase $px .975 $pz 2.15 .32 2.15 'ecd2a0' 0 45
            Set-CourtFinish 816
            Detail CornerPost $px 1.48 $pz 1.53 .94 1.53 $edge 0 45
            Detail CornerRim $px 1.96 $pz 1.83 .19 1.83 $gold 0 45
            Set-CourtFinish 256
            Detail CornerLight $px 2.35 $pz 1.24 .75 1.24 'f0d696' 0 45
            Set-CourtFinish 256
            Detail CornerHat $px 2.79 $pz 1.69 .21 1.69 $edge 0 45
            Add-GardenFinial $px $pz $q $s $flowers
            Detail CourtBolt ($x+15.96*$q) .89 $pz .34 .05 .34 $gold 0 45
        }
    }
    # Fine double halo around a blossom. Each column has its own petal count.
    foreach($i in 0..23){
        $a=$i*[Math]::PI/12
        $dx=[Math]::Sin($a);$dz=[Math]::Cos($a)
        Detail MedallionEdge ($x+3.98*$dx) .751 ($z+3.98*$dz) 1.05 .038 .085 'a0ce71' 0 ($i*15)
        if($i%3 -eq 0){Detail Compass ($x+3.61*$dx) .763 ($z+3.61*$dz) .24 .05 .24 'e2d480' 0 (45+$i*15)}
    }
    $count=5+(($courtNumber-1)%5)
    foreach($i in 1..$count){
        $a=360*$i/$count
        $dx=[Math]::Sin($a*[Math]::PI/180);$dz=[Math]::Cos($a*[Math]::PI/180)
        Add-GardenForm PetalShadow ($x+1.78*$dx) .751 ($z+1.78*$dz) .993 .038 2.04 '589345' $a 0 .42
        Add-GardenForm InlaidPetal ($x+1.84*$dx) .793 ($z+1.84*$dz) .92 .035 1.95 $petal $a 0 .26
        Add-GardenForm LeafVein ($x+1.66*$dx) .825 ($z+1.66*$dz) .092 .025 .84 '72ae4a' $a
    }
    Add-RoundPiece SeedFrame $x .784 $z .073 2.11 '70ae43'
    Add-RoundPiece SeedHeart $x .834 $z .047 1.76 'ccbf65'
    Add-GardenForm SeedStar $x .873 $z .91 .028 .91 'e1cf77'
    # Four low planting pockets. A different bloom and leaf palette for each garden.
    $leaf=$flowers[3]
    $flowerRng=[Random]::new(6434+$courtNumber)
    foreach($side in -1,1){
        foreach($end in -1,1){
            $tx=$x+21.28*$side
            $tz=$z+8.25*$end
            Detail BedShade ($tx-.28*$side) .807 $tz 1.98 .025 5.18 '596f4d'
            Set-GardenOval $yard.LastChild $false
            Detail WindowBox $tx .79 $tz 1.29 .56 4.56 '905f46'
            Detail BoxLiner $tx 1.141 $tz 1.21 .084 4.37 '613c2e'
            foreach($strap in -1,1){
                Detail CopperBand $tx .85 ($tz+1.82*$strap) 1.34 .51 .135 'e7b978'
                Add-GardenForm BoxRunner ($tx-.61*$side) 1.07 ($tz+1.37*$strap) .53 .99 .44 $leaf 0 (32*$side)
            }
            Detail PotLip $tx 1.05 $tz 1.4 .15 4.67 $ribbon
            # The full drift stays above the flower box, well beyond the side line.
            Detail MorningPetal $tx 2.32 $tz .28 .06 .16 $(if($end -eq $side){'fffbe8'}else{'ffdf80'})
            Set-GardenOval $yard.LastChild $false
            Clear-Part $yard.LastChild
            foreach($k in -1,0,1){
                $stemZ=$tz+1.36*$k+.24*($flowerRng.NextDouble()-.5)
                $height=1.36+.155*($k -eq 0)+.34*$flowerRng.NextDouble()
                $bloom=if($k -eq 0 -or ($k -eq $end*$side -and $courtNumber%2)){$flowers[1]}else{$flowers[2]}
                $size=.79+.36*$flowerRng.NextDouble()
                $angleOffset=$flowerRng.Next(64)
                Detail LeafClump $tx $height $stemZ 1.13 .76 1.45 $leaf 0 12 (24*$side)
                Set-GardenOval $yard.LastChild $false
                foreach($direction in -1,1){
                    Detail BorderLeaf ($tx-.39*$side) ($height+.094) ($stemZ+.31*$direction) .83 .22 .45 $(if($direction -gt 0){'85c74e'}else{'509940'}) 0 (47*$side*$direction) (-19*$side)
                    Set-GardenOval $yard.LastChild $false
                }
                Add-RoundPiece BorderBloom ($tx-.19*$side) ($height+.365) $stemZ .14 .57 $bloom
                foreach($angle in 0,60,120){
                    Detail BoxPetal ($tx-.19*$side) ($height+.433) $stemZ (1.23*$size) (.22*$size) (.481*$size) $bloom 10 ($angle+$angleOffset) (8*$k)
                    Set-GardenOval $yard.LastChild $false
                }
                Add-RoundPiece BloomHeart ($tx-.19*$side) ($height+.55) $stemZ .14 (.39*$size) $flowers[4]
            }
        }
    }
}
