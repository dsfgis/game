# Villa-only lights. The sunny garden and the exposure of the Place are independent.
function Add-LobbyLight($part,$name,$range,$brightness,$red,$green,$blue){
    $lamp=Add-PlaceItem $part 'PointLight' $name
    $props=$place.CreateDocumentFragment()
    $props.InnerXml="<float name='Range'>$range</float><float name='Brightness'>$brightness</float><Color3 name='Color'><R>$red</R><G>$green</G><B>$blue</B></Color3>"
    [void]$lamp.SelectSingleNode('Properties').AppendChild($props)
}
function Add-Pendant([double]$x,[double]$z){
    Detail PendantStem $x 18.1 $z .17 3.46 .17 '76583c'
    Detail BrassCanopy $x 16.43 $z 2.55 .39 2.55 'a58556' 0 45
    $glass=Block Lantern $x 15.39 $z 1.83 1.91 1.83 'fff2cd' 288
    Detail BronzeTip $x 14.34 $z 2.26 .3 2.26 '735444' 0 45
    foreach($s in -1,1){
        foreach($q in -1,1){Detail CageBar ($x+.9*$s) 15.39 ($z+.9*$q) .09 2 .09 '493e3f'}
    }
    Add-LobbyLight $glass WarmWhiteLight 25 .68 1 .96 .86
}
# Central pendant lights the runner without cutting across the sign from the spawn area.
Detail ChandelierStem 0 18.53 -4 .31 3.83 .31 '635046'
Detail ChandelierHub 0 16.65 -4 1.12 1.33 1.12 'af8862' 0 45
foreach($n in 0..7){
    $yaw=$n*45
    $angle=$yaw*[Math]::PI/180
    $x=4.15*[Math]::Cos($angle)
    $z=-4.15*[Math]::Sin($angle)
    Detail BrassArm ($x/2) 16.39 (-4+$z/2) 4.4 .24 .22 '8f704f' 0 $yaw
    Detail BrassCup $x 16.59 (-4+$z) .79 .51 .79 'aa8c63' 0 $yaw
    Detail PetalCup $x 16.87 $z .99 .17 .99 'd6ad6b' 0 $yaw
    Detail CrystalDrop $x 16.03 $z .45 .53 .45 'ffe4ab' 0 $yaw 45
    Detail OpalShade $x 17.34 (-4+$z) .73 1.16 .73 'fff5d9' 0 $yaw
}
$globe=Block LobbyLight 0 15.86 -4 1.48 .75 1.48 'fff3ce' 288
Add-LobbyLight $globe WarmWhiteLight 32 1.22 1 .94 .81
foreach($fixture in $yard.SelectNodes("Item[Properties/string='FrontSconce']")){
    Add-LobbyLight $fixture DoorGlow 14 1.65 1 .80 .57
}
foreach($z in -30,-10,10,30){
    Detail CeilingRib 0 19.7 $z 121 .73 .74 '976c41'
    foreach($s in -1,1){
        Detail CeilingLip 0 20.02 ($z+$s*.64) 121 .33 .59 'c1985c'
        foreach($x in 12,37){
            Detail CeilingInset ($x*$s) 20.45 $z 21 .14 17.85 'f5dfa6'
        }
    }
}
# Recessed panels, slender gilded picture rails and a border below the cornice.
foreach($s in -1,1){
    foreach($h in 3.39,17.48){
        Detail DadoRail ($s*35) $h -39.58 53.82 .38 .42 '875728'
        Detail BrassFillet ($s*35) ($h+.18) -39.3 53.82 .074 .15 'f9de96'
        Detail SideDado ($s*60.69) $h 0 .4 .36 80 '875728'
        Detail SideFillet ($s*60.48) ($h+.18) 0 .13 .083 80 'f9de96'
    }
    foreach($j in -6..6){
        $z=6*$j
        Detail SkirtingPanel (60.62*$s) 1.77 $z .31 2.57 5.54 'c99657'
        Detail SkirtingField (60.41*$s) 1.77 $z .15 2.06 5.02 'ab7944'
        Detail WallpaperStripe (60.92*$s) 10.4 $z .22 13.43 .17 'fae3ab'
        Detail SideLozenge (60.75*$s) 13.5 $z .22 1.1 1.1 'fff1bc' 45
        Detail SideLozengeInlay (60.58*$s) 13.5 $z .14 .77 .77 'c69b58' 45
    }
    foreach($x in 16,22,25,28,31,45,52,59){
        Detail WallpaperLine ($s*$x) 10.38 -39.93 .12 13.7 .19 'ffebad'
        Detail WallpaperBloom ($s*$x) 14.05 -39.78 .71 .71 .14 'fff5ce' 0 0 45
    }
    foreach($h in .53,3.04,11.59,12.2){
        Detail DoorPlinth (8.52*$s) $h -39.2 1.94 .4 1.53 '966e52'
    }
    Detail BronzeReveal (7.79*$s) 6.02 -38.99 .12 11.8 .18 'd4ac68'
    Detail Recess (4*$s) 2.65 -40.47 5.92 3.97 .31 '8d6753'
    Detail PanelCentre (4*$s) 2.65 -40.25 5.47 3.51 .27 '65412b'
    Detail HandlePlate (.92*$s) 4 -40.38 .92 2.08 .13 '94664b'
    Detail SconceBackplate (11.5*$s) 7.2 -39.79 2.07 3.45 .34 '664426'
    foreach($u in -1,1){Detail SconcePost (11.5*$s+.6*$u) 7.17 -38.72 .13 2.03 .17 '563c38'}
    Detail ExitPlaqueEdge 0 (13.38+1.125*$s) -38.27 15.58 .16 .19 '9e7a4e'
    Detail BronzeFinial (7.71*$s) 13.38 -38.29 .43 .43 .3 'd8b575' 0 0 45
    foreach($n in -7..6){
        Detail RunnerStitch ($s*4.98) .107 (-5+4*$n) .43 .027 .43 'c49468' 0 45
    }
}
# Round clock in the old timber pediment.
function Add-ClockDisk($name,[double]$z,$diameter,$color){
    Detail $name 0 17.05 $z .26 $diameter $diameter $color 0 90
    $kind=$place.CreateElement('token')
    $kind.SetAttribute('name','shape')
    $kind.InnerText='2'
    [void]$yard.LastChild.Properties.AppendChild($kind)
}
Add-ClockDisk ClockCase -38.65 4.73 '342934'
Add-ClockDisk ClockBezel -38.46 4.41 'b4925c'
Add-ClockDisk ClockDial -38.28 3.96 'e8debd'
foreach($k in 0..11){
    $a=$k*[Math]::PI/6
    Detail HourMark (1.65*[Math]::Sin($a)) (17.05+1.65*[Math]::Cos($a)) -38.1 .11 .35 .07 '3f3434' 0 0 (-30*$k)
}
Detail HourHand -.43 17.34 -37.96 1.13 .18 .09 '49373a' 0 0 -34
Detail MinuteHand .6 17.49 -37.94 1.57 .13 .09 '46363a' 0 0 36
Add-ClockDisk ClockPin -37.79 .35 'b68b52'
# Green glass desk lamp in the reading nook.
Detail LampFoot -44 1.63 -19.95 1.68 .21 1.19 '987749'
Detail LampNeck -44 2.75 -19.95 .19 2.19 .19 'c0945d'
$deskLamp=Block ReadingLamp -44 3.88 -19.95 2.48 .82 1.13 '5d9e88' 272
Detail LampDiffuser -44 3.41 -19.95 2.1 .12 .96 'ffebbf'
Add-LobbyLight $deskLamp TaskLight 10 1.1 1 .85 .67
