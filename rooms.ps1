# Local coordinates in SpawnHouse. Decorations don't interfere with the walking surfaces.
function Add-RoundPiece($name,$x,$y,$z,$width,$diameter,$color,$axis='Y'){
    $ry=if($axis -eq 'Z'){90}else{0}
    $rz=if($axis -eq 'Y'){90}else{0}
    Detail $name $x $y $z $width $diameter $diameter $color 0 $ry $rz
    $kind=$place.CreateElement('token')
    $kind.SetAttribute('name','shape')
    $kind.InnerText='2'
    [void]$yard.LastChild.Properties.AppendChild($kind)
}
function Add-Sprig([double]$x,[double]$y,[double]$z,[double]$size,$tone='ffb735'){
    Add-RoundPiece NurseryPot $x ($y+.42*$size) $z (.84*$size) (1.1*$size) 'b86338'
    Add-RoundPiece NurseryLip $x ($y+.85*$size) $z (.23*$size) (1.29*$size) 'e69853'
    Add-RoundPiece Compost $x ($y+.97*$size) $z (.06*$size) (1.04*$size) '513522'
    Detail HerbStem $x ($y+1.63*$size) $z .11 (1.39*$size) .11 '487439'
    foreach($d in -1,1){
        Detail HerbLeaf ($x+.35*$d*$size) ($y+(1.48+.16*$d)*$size) $z (.97*$size) (.34*$size) (.46*$size) '7eae42' 0 25 (33*$d)
    }
    $sideFlower=($x -lt -43 -and $z -gt -10 -and $z -lt 10)
    foreach($i in 0..4){
        $a=$i*1.25664
        if($sideFlower){
            Detail Buttercup $x ($y+(2.44+.36*[Math]::Sin($a))*$size) ($z+.36*$size*[Math]::Cos($a)) (.26*$size) (.48*$size) (.51*$size) $tone (18+72*$i)
            continue
        }
        Detail Buttercup ($x+.36*$size*[Math]::Cos($a)) ($y+(2.44+.36*[Math]::Sin($a))*$size) $z (.51*$size) (.48*$size) (.26*$size) $tone 0 0 (18+72*$i)
    }
    if($sideFlower){Add-RoundPiece PollenHeart $x ($y+2.44*$size) $z (.38*$size) (.59*$size) '955225' X;return}
    Add-RoundPiece PollenHeart $x ($y+2.44*$size) $z (.38*$size) (.59*$size) '955225' Z
}
function Add-LeggedTable($name,[double]$x,[double]$top,[double]$z,$w,$d,$color){
    $null=Block $name $x ($top-.23) $z $w .46 $d $color 512
    Detail TableApron $x ($top-.65) $z ($w-.55) .42 ($d-.55) '734532'
    foreach($i in -1,1){foreach($j in -1,1){
        $null=Block CarvedLeg ($x+($w/2-.65)*$i) (($top-.8)/2) ($z+($d/2-.65)*$j) .57 ($top-.8) .57 '875639' 512
    }}
}
# Foyer under the clock. A fanlight echoes the arched garden door.
foreach($s in -1,1){
    Add-RoundPiece FanRim (4*$s) 8.01 -40.17 .18 6.42 '633726' Z
    Add-RoundPiece FanPane (4*$s) 8.01 -40.04 .17 5.64 '77baca' Z
    foreach($a in -56,0,56){
        $r=$a*.0174533
        Detail FanSpoke (4*$s+1.39*[Math]::Sin($r)) (8.01+1.39*[Math]::Cos($r)) -39.91 .15 2.83 .16 'fce2a4' 0 0 (-$a)
    }
    Detail DoorLeaf (4*$s) 6.46 -39.88 7.45 3.24 .25 '90482d'
    Detail DoorBelt (4*$s) 8.02 -39.7 7.55 .37 .22 '5f3829'
    foreach($j in -2..2){Detail CarvedSlat (4*$s+$j*1.39) 6.49 -39.71 1.32 2.54 .22 'b46439'}
    Add-RoundPiece DoorKnob ($s*.96) 4 -39.6 .56 .69 'e7ad47' Z
    # Smaller ceilings and chunky, capped timber posts frame each side room.
    Detail SideCeiling ($s*41.5) 17.65 -10 39 1.3 59 'f2d69e'
    Detail Header ($s*22) 16.39 -10 1.35 1.6 59 '77452c'
    Detail HeaderBead ($s*22) 15.54 -10 1.5 .18 59 'dcab5d'
    foreach($z in -31,-6,7){
        $null=Block ParlorPost ($s*22) 7.77 $z 1.28 15.54 1.28 '8b5731' 512
        foreach($h in .7,14.9){
            Detail ColumnBase ($s*22) $h $z 1.97 1.4 1.97 '684128'
            Detail ColumnBead ($s*22) ($h+.58) $z 2.16 .22 2.16 'dba852'
        }
        Detail PierInset (21.35*$s) 8 $z .1 11.56 .63 'bc8548'
        foreach($q in -1,1){Detail Knee ($s*22) 14.41 ($z+1.75*$q) 1.02 .82 4.31 '905733' (-39*$q)}
        Detail SideJoist (41.5*$s) 16.65 $z 39 .65 .95 '9b6a3e'
    }
    $null=Block PlanterDivider ($s*22) 1.42 .5 2.36 2.84 11.6 '885735' 512
    Detail PlanterLip ($s*22) 2.89 .5 2.66 .33 11.8 'e6bc77'
    foreach($i in -2..2){
        Detail PlanterPanel ($s*20.79) 1.56 (.5+2.14*$i) .14 1.88 1.92 'bd8546'
        Add-Sprig ($s*22) 3.06 (.5+2.14*$i) (.69+.13*($i%2)) @('ffcc37','fff0c1','eb7540')[($i+2)%3]
    }
    # Upholstered entry seats and tall vine standards.
    $null=Block BootChest (15.9*$s) 1 -37.8 6.4 2 3 '73462e' 512
    Detail BenchPad (15.9*$s) 2.22 -37.8 6.6 .48 3.1 '638089'
    Detail CoatRail (15.9*$s) 7.53 -39.34 6.8 .67 .61 '845634'
    foreach($i in -1,0,1){Detail Peg (15.9*$s+2.16*$i) 7.5 -38.73 .22 .3 .97 'c39148'}
    if($s -lt 0){
    Add-RoundPiece StrawHat (15.9*$s) 7.23 -38.37 .27 3.45 'ecc57c' Z
    Add-RoundPiece HatCrown (15.9*$s) 7.23 -37.94 .77 1.95 'bd8544' Z
    foreach($i in -1,1){
        Detail Wellies (15.9*$s+.58*$i) .97 -35.27 .95 1.94 1.03 '426d61'
        Detail BootToe (15.9*$s+.58*$i) .42 -34.62 .97 .84 1.02 '537c67'
        Detail BootCuff (15.9*$s+.58*$i) 1.91 -35.27 1.06 .25 1.09 'e1b559'
    }
    }else{
        foreach($j in -1,1){
            $x=15.9+2.16*$j
            Detail ToolGrip $x 7.51 -38.32 1.15 .27 .25 '88432c'
            Detail ToolHandle $x 6.16 -38.32 .23 2.61 .28 'c98f4b'
            if($j -lt 0){
                Detail TrowelBlade $x 4.57 -38.32 1.03 1.32 .29 '8ea4aa'
                Detail TrowelPoint $x 3.99 -38.32 .73 .73 .29 '8ea4aa' 0 0 45
            }else{
                Detail ForkBar $x 4.94 -38.32 1.14 .26 .32 '4e606a'
                foreach($t in -1,0,1){Detail ForkTine ($x+.46*$t) 4.39 -38.32 .16 1.16 .21 '728792'}
            }
        }
        Add-RoundPiece WaterJug 15.8 3.31 -37.01 1.67 1.87 '4e9790'
        Detail JugSpout 17.34 3.58 -36.72 1.97 .36 .37 '63ab98' 0 0 37
        Detail JugHandle 14.68 3.46 -36.84 .49 1.06 .31 '416854'
        Detail CanvasBag 17.88 1.29 -34.83 2.42 2.58 1.82 'd39e60' 0 12
        Detail BagFlap 17.72 1.61 -33.95 2.3 1.15 .24 '874934' 0 12
        Detail Buckle 17.64 1.43 -33.79 .46 .55 .21 'e5b04c'
    }
    Detail CurtainRod ($s*28.5) 19 39 5.3 .24 .29 'b48042'
}
# A sunflower clock surround (clock hands stay clear).
foreach($i in 0..15){
    $a=$i*[Math]::PI/8
    Detail SunRay (2.61*[Math]::Sin($a)) (17.05+2.61*[Math]::Cos($a)) -38.93 .75 1.14 .35 @('f2a635','ffcf47')[$i%2] 0 0 (-22.5*$i)
}
# Fireplace, log cradle, amber glow and a pair of reading seats.
Detail HearthRug -45 .051 .8 21 .064 16 '34515a'
Detail HearthTrim -45 .101 .8 20.43 .047 15.42 'd9aa68'
Detail HearthField -45 .146 .8 19.9 .047 14.9 '547476'
foreach($s in -1,1){
    foreach($i in 0..5){
        Detail HearthStone -54.71 (.7+1.13*$i) (7*$s) 1.51 1.03 2.74 @('a06244','c07a4c','ba7146')[($i+1+$s)%3]
    }
    Detail Andiron -53.69 .87 (3.78*$s) .63 1.69 .4 '3c3431'
    Detail FireLog -54.08 .69 (.68*$s) 1.5 1.43 8.62 '64371c' 0 9 (14*$s)
    Add-RoundPiece LogEnd -53.3 .68 (.68*$s) .21 1.2 'c28f50' X
}
Detail HearthLintel -54.65 6.74 0 1.64 .93 17 '874429'
Detail ChimneyBreast -58 13.24 0 5.8 7.1 12.6 '985630'
Add-RoundPiece Crest -54.85 11.84 0 .6 5.5 'd59e4f' X
Add-RoundPiece CrestInset -54.45 11.84 0 .31 4.83 '4a6a59' X
foreach($s in -1,1){Detail Laurel -54.2 12 ($s*.83) .23 2.82 1.21 'e6c869' (32*$s)}
Add-Sprig -54.92 7.72 6.14 1.15
Add-Sprig -54.92 7.72 -6.14 .78 'f9804d'
Add-LobbyLight ($yard.SelectSingleNode("Item[Properties/string='HearthMouth']")) HearthGlow 17 2.14 1 .52 .21
foreach($s in -1,1){
    $x=if($s -lt 0){-46}else{-42.5}
    $z=1+$s*6.45
    $null=Block Sofa $x 1.09 $z 12 1.54 4.21 '7a4730' 512
    Detail SofaBack $x 2.86 ($z+1.67*$s) 12.4 3.41 1.08 '354e60' (-9*$s)
    foreach($j in -1,0,1){
        Detail Cushion ($x+3.59*$j) 2 ($z-.51*$s) 3.49 .72 3.08 '7992a4'
        Detail Piping ($x+3.59*$j) 1.97 ($z-2.07*$s) 3.42 .07 .08 'efdaae'
        Detail BackPad ($x+3.59*$j) 3.44 ($z+.89*$s) 3.48 2.37 .79 '56758a' (-11*$s)
    }
    foreach($q in -1,1){
        Detail SofaArm ($x+5.84*$q) 2.28 $z 1.03 1.93 4.67 '456477'
        Detail Sham ($x+4.21*$q) 3.14 ($z-.42*$s) 1.59 1.66 1.1 @('efb74d','e79552')[($q+1)/2] (-14*$s) 0 (18*$q)
        foreach($v in -1,1){Detail SofaFoot ($x+5.33*$q) .36 ($z+1.61*$v) .53 .61 .53 '5e3429'}
    }
}
Add-LeggedTable TeaTable -44 2.02 1 8.6 4.45 'b67b48'
Detail TeaShelf -44 .68 1 7.62 .22 3.6 '8b5732'
Add-Sprig -46.7 2.02 1 .79
foreach($i in 0..2){Detail Journal -42.36 (2.16+.28*$i) 1 2.36 .26 1.45 @('467777','884547','efe0a4')[$i] 0 (16*$i)}
# Botanical field notes, uneven shelves and a framed pressed specimen.
foreach($s in -1,1){
    Detail OpenPage (-40+.81*$s) 1.65 -16.28 1.67 .13 2.05 'faebc1' 0 0 (7*$s)
    foreach($i in 0..3){Detail Ink (-40+.8*$s) 1.79 (-16.92+.39*$i) 1.08 .04 .067 '87704e' 0 0 (7*$s)}
    Add-Sprig (-39.5+6.4*$s) 10 -38.1 .8
}
Detail StudyMat -40 .04 -18 19 .04 16 '985444'
Detail StudyBorder -40 .073 -18 18.47 .02 15.45 'dca257'
Detail StudyField -40 .098 -18 18.1 .02 15.1 '904738'
# Kitchen harvest crate, with hand grips and leafy stems.
Detail HarvestBase 39 3.46 -18 7 .18 3.04 'ac6b34'
foreach($s in -1,1){
    foreach($h in 3.67,4.09){Detail HarvestLath 39 $h (-18+1.44*$s) 7 .33 .17 'd1994f'}
    Detail CrateHandle (39+$s*3.53) 3.96 -18 .24 1.12 3.04 '946134'
    foreach($q in -1,1){Detail CrateCorner (39+3.29*$s) 3.98 (-18+1.46*$q) .27 1.18 .27 '8c522b'}
}
foreach($j in -3..3){
    Detail FruitStem (39+.82*$j) 4.76 (-18+.71*($j%2)) .13 .51 .12 '614422' 0 0 (17*$j)
    Detail FruitLeaf (39+.82*$j+.22) 4.89 (-18+.71*($j%2)) .62 .16 .39 '608436' 0 20 19
}
Detail BreadBoard 31 3.46 -18 4.83 .2 3.42 'efd097' 0 -13
foreach($q in 0..2){
    Detail Carrot (30.24+.76*$q) 3.82 -18 .58 .5 2.04 'f27727' 0 -13
    Detail CarrotTop (30.5+.76*$q) 3.96 -19 .56 .54 .77 '72933e' 16 -13
}
# Cooking wall and herb bar.
$null=Block Icebox 57.75 5.38 -36.84 4.86 10.76 5.72 '608584' 1088
foreach($y in 3.5,8.83){
    Detail FridgeDoor 57.75 $y -33.93 4.68 $(if($y -lt 4){6.71}else{3.51}) .37 '92bcad'
    Detail FridgeGrip 56.12 $y -33.52 .26 2.28 .48 'ffdea4'
}
Detail RecipeNote 58 8.8 -33.68 1.93 2.42 .18 'fff2c4' 0 0 -8
Add-RoundPiece Magnet 58 9.72 -33.53 .17 .36 'b93423' Z
Detail BasinLip 32 3.93 -36.92 5.2 .21 3.42 '757f87'
Detail Basin 32 4.04 -36.91 4.68 .04 2.81 '344751'
Detail Faucet 32 4.98 -38.57 .3 2.3 .27 'd9caa1'
Detail FaucetElbow 32 6.04 -37.72 .32 .28 1.87 'e2d7b3'
Detail Tap 32 5.72 -36.88 .32 .71 .28 'afa58f'
Detail RangeTop 44 3.94 -37 5.7 .18 4.07 '383739'
Detail Oven 44 1.81 -34.28 5.37 3.18 .23 '473e35'
Detail OvenPane 44 1.5 -34.12 4.48 1.83 .12 '25323b'
Detail OvenPull 44 2.89 -33.89 4.83 .21 .34 'e3b764'
foreach($i in -1,1){
    foreach($j in -1,1){Add-RoundPiece Burner (44+$i*1.43) 4.06 (-37+$j*.97) .15 1.59 '757578'}
    Detail PotGrip (45.4+$i*1.22) 5.01 -36.45 .81 .19 .32 '362919'
}
Add-RoundPiece Stockpot 45.4 4.71 -36.45 1.25 2.25 'b04c35'
Add-RoundPiece Lid 45.4 5.39 -36.45 .24 2.38 'e08559'
Add-RoundPiece LidKnob 45.4 5.65 -36.45 .44 .52 '493636'
Detail KitchenStrip 38 6.78 -37.52 27.6 .15 .64 'fff3cb'
Add-LobbyLight $yard.LastChild CounterLight 15 1.05 1 .91 .72
Add-LeggedTable DiningTable 46 3.13 2 13.8 7.85 'bf8451'
Detail Linen 46 3.39 2 3.77 .07 8.13 '496f7a'
Add-Sprig 46 3.43 2 1.18 'ff8a45'
foreach($s in -1,1){
    foreach($x in 41.65,50.35){
        $z=2+5.2*$s
        Add-LeggedTable Chair $x 1.98 $z 3 2.76 '915632'
        Detail ChairBack $x 3.36 ($z+1.2*$s) 3 2.77 .49 '905634'
        Detail SeatPad $x 2.03 $z 2.83 .27 2.31 'd49954'
        Add-RoundPiece Plate $x 3.43 (2+2*$s) .18 2.29 'ffebbd'
        Add-RoundPiece PlateWell $x 3.54 (2+2*$s) .06 1.76 'c4dcd7'
    }
}
# Potting table and a tiny snail by the seed cabinets.
Add-LeggedTable PottingBench 49 3.46 23 16 5 'a77542'
foreach($x in 43,48,54){
    Detail NurseryTray $x 3.55 23 4.25 .28 3.36 '70462f'
    foreach($i in -1,0,1){Add-Sprig ($x+1.24*$i) 3.69 23 (.67+.21*$i) @('ff7238','fff1bd','ffc326')[$i+1]}
}
foreach($s in -1,1){
    Detail SeedBag ($s*34.6) 5.34 26 2.71 1.51 2.83 'e5c38d' 0 13
    Detail Packet ($s*34) 6.11 26 1.68 .09 2.04 '3f6957' 0 13
    Add-RoundPiece SeedJar ($s*31.95) 5.49 27 1.58 1.42 'ddae55'
    Add-RoundPiece JarLid ($s*31.95) 6.31 27 .28 1.58 '576453'
}
Detail Snail 29.6 .32 22.3 2.4 .53 .86 'ecaf59'
Add-RoundPiece ShellWhorl 29.96 .97 22.3 .84 1.61 'c46b2b' Z
Add-RoundPiece ShellRing 29.96 .97 21.83 .17 1.06 'f6c864' Z
Add-RoundPiece Spiral 29.96 .97 21.72 .12 .56 'aa5421' Z
foreach($s in -1,1){Detail Antenna 28.66 .79 (22.3+.23*$s) .12 .83 .15 '66492e' 0 0 16}
# Gallery display at the ends, out of the way of both stair mouths.
foreach($s in -1,1){
    $x=$s*51
    $null=Block DisplayCase $x 11.02 38.36 14 2.84 3.22 '885530' 512
    Detail DisplayLip $x 12.52 38.36 14.4 .3 3.42 'ddb162'
    foreach($u in -1,0,1){
        $px=$x+4.3*$u
        if($s -gt 0){Add-Sprig $px 12.68 38.37 (1.24+.24*$u) @('e84c42','ffffda','f9bb19')[$u+1]}
        else{
            $gold=@('c9844c','ffcf56','d7dfed')[$u+1]
            Detail TrophyPlinth $px 12.98 38.36 2.63 .59 2.18 '57382b'
            Add-RoundPiece TrophyStem $px 13.86 38.36 1.28 .54 $gold
            Add-RoundPiece TrophyCup $px 14.87 38.36 1.46 1.99 $gold
            Add-RoundPiece CupLip $px 15.66 38.36 .24 2.32 $gold
            foreach($j in -1,1){Detail CupHandle ($px+$j*1.14) 14.94 38.36 .35 1.22 .33 $gold 0 0 (-24*$j)}
        }
    }
}
# Assign by the visible surface, before backyard pieces are added.
$finish=@{}
foreach($row in @(
    '528 Floorboard',
    '1312 Runner RunnerTrim UpperRunner RugPetal WovenCentre RunnerStitch Sham Cushion Piping SofaArm BackPad SofaBack HearthRug HearthTrim HearthField StudyMat StudyField StudyBorder BenchPad SeatPad Curtain Linen Seat',
    '1088 ToolGrip TrowelBlade ForkBar ForkTine BrassArm BrassCup BrassCanopy ChandelierHub BronzeTip CageBar Stove Burner Stockpot Faucet FaucetElbow Tap PotGrip Lid BasinLip FridgeGrip CurtainRod CupHandle TrophyCup TrophyStem CupLip CabinetPull SeedPull DoorKnob ClockBezel HandlePlate BronzeReveal BrassFillet CoatRail Andiron',
    '848 Hearth ChimneyBreast HearthStone HearthLintel',
    '784 Worktop Mantel',
    '288 Ember FlameCore KitchenStrip',
    '1568 GardenGlass',
    '816 FrontWall Lintel RearWall EndWall SideCeiling Vault CeilingInset',
    '512 HarvestBase HarvestLath CrateCorner CrateHandle Header Knee PlanterDivider PlanterPanel GalleryFascia DisplayCase StairRail StairSkirt TableApron SofaFoot Shelf Bookcase LandscapeFrame Cornice DoorCasing DoorLeaf DoorBelt CarvedSlat CrossBeam BeamKnee DadoRail SkirtingPanel SkirtingField OakStud PanelCentre ExitPanel Wainscot WindowBelt WindowBase WindowTop Mullion OakSill Cabinet UpperCabinet BreakfastBar ButcherBlock TableSupport Kitchen CrossBeam CeilingRib SideJoist'
)){
    $code,$names=$row.Split(' ',2)
    foreach($itemName in $names.Split(' ')){$finish[$itemName]=$code}
}
foreach($props in $yard.SelectNodes('Item/Properties[CoordinateFrame]')){
    $key=$props.string.InnerText
    if($finish.ContainsKey($key)){$props.SelectSingleNode("token[@name='Material']").InnerText=$finish[$key]}
}
