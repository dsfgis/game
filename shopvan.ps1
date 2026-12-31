# The tail of the mint-green shop car faces the villa (-Z). Slot parts are
# display anchors only. No purchase prompt, inventory or currency changes.
$beforeVan=$yard.LastChild
$vx=-19
$mint='81d4af'
$edge='376967'
$trim='303845'
$null=Block DailyShopAnchor $vx 2.13 62 11.52 2.02 17.6 $mint
Detail VanSkirt $vx 1.28 62 11.7 .78 18.25 '41665f'
Detail VanCab $vx 4.28 65.4 10.52 3.46 8.77 '68b594'
Detail CabinGlass $vx 6.64 64.3 10.33 3.2 7.6 '3e667a'
Detail Windshield $vx 6.23 68.92 10.28 .32 4.62 '6c9ca9' 48
Detail Hood $vx 4.02 70 11.44 1.73 3.3 $mint
Detail VanRoof $vx 8.15 60.9 10.03 .55 14.85 '9ee0b7'
Detail RoofBand $vx 7.87 60.9 10.5 .27 14.93 '39685f'
foreach($s in -1,1){
    $x=$vx+$s*5.66
    foreach($z in 56.95,67.44){
        Add-RoundProp ShopTire $x 1.68 $z 1.24 3.31 3.31 '222b37' 2
        Add-RoundProp ShopHub ($x+.67*$s) 1.68 $z .27 1.88 1.88 '94abae' 2
        Add-RoundProp HubCap ($x+.84*$s) 1.68 $z .19 1.06 1.06 'e9e6cc' 2
    }
    Detail VanDoor $x 3.47 62 .46 2.46 17.53 $mint
    Detail SideStripe ($x+.29*$s) 4.37 62 .18 .27 16.55 'c2f3cb'
    Detail SidePane ($vx+5.31*$s) 6.24 61.41 .3 3.46 14.31 '4e788c' 0 0 (9*$s)
    foreach($z in 54.64,60.64,65.9){
        Detail Pillar ($vx+5.37*$s) 6.24 $z .5 3.62 .44 $edge 0 0 (9*$s)
    }
    Detail VanHandle ($x+.32*$s) 3.77 63 .24 .34 1.36 $edge
    Detail Mirror ($vx+$s*6.18) 5.27 66.41 1.36 1.05 .57 $trim
    Detail HatchPillar ($vx+5.24*$s) 5.44 53.5 .71 5.15 .88 $mint 0 0 (9*$s)
    Detail RubberTrim ($vx+4.85*$s) 5.44 53.19 .23 5.24 .24 $trim 0 0 (9*$s)
    Detail TailLightFrame ($vx+4.6*$s) 2.77 52.85 2.52 1.92 .61 $edge
    Detail TailLight ($vx+4.6*$s) 2.78 52.53 2.24 1.59 .32 'b11d2c'
    Detail LampGlint ($vx+4.6*$s) 3.33 52.33 1.81 .14 .08 'ff8570'
    foreach($m in -1,1){
        Detail LampChevron ($vx+4.78*$s) (2.69+.19*$m) 52.26 .79 .18 .17 'ffac6a' 0 0 (-30*$m*$s)
    }
    Detail TailFlash ($vx+4.39*$s) 2.69 52.27 1.07 .17 .11 'ffac6a'
    Detail HatchStay ($vx+4.99*$s) 6.81 52.17 .16 5 .17 $trim -30
}
Detail ShopBumper $vx 1.2 52.57 12.18 1.01 1.12 '273139'
Detail BumperLip $vx 1.77 52.26 11.89 .18 .94 '5b6d76'
Detail PlateBorder $vx 1.2 51.91 3.31 1.21 .15 'd49431'
$plate=Block ShopPlate $vx 1.2 51.8 3.02 .91 .12 'ffe07e'
Add-Lettering $plate 5 'GROW'
# Raised rear door, glass inset, hinge arms and a wooden hanging board.
Detail HatchRim $vx 9.47 51.22 10.15 .63 5.77 $mint 34
Detail HatchGasket $vx 9.39 51.05 9.6 .56 5.13 $trim 34
Detail HatchGlass $vx 9.27 50.93 8.96 .47 4.66 '6594a6' 34
foreach($s in -1,1){
    Detail SignChain ($vx+3.21*$s) 10.28 48.79 .16 1.92 .15 '503b2b'
    Detail BrassPin ($vx+3.21*$s) 9.62 48.38 .26 .26 .18 'ffc15a' 0 0 45
}
foreach($j in -5..5){
    $valance=if($j%2){'ef9a67'}else{'ffe5a2'}
    Add-GardenForm ScallopedAwning ($vx+.94*$j) 10.88 48.48 1.17 .95 .61 $valance
}
Detail SignEdge $vx 9.14 48.85 8.96 1.98 .51 '573529'
$shop=Block DailyShopSign $vx 9.14 48.55 8.55 1.66 .19 'edb76c' 528
Add-Lettering $shop 5 '戴夫的每日商店'
foreach($s in -1,1){Detail SignLip $vx (9.14+.89*$s) 48.46 8.86 .13 .26 '976039'}
# Wood-lined boot with four cards above and two below.
Detail TrunkShade $vx 5.07 57.52 10.5 5.63 .46 '412b25'
Detail TrunkFloor $vx 2.04 54.32 6.74 .43 3.37 '63412c'
foreach($k in -5..5){
    Detail CargoPlank ($vx+$k*.85) 5.41 56.21 .81 4.42 .31 @('815030','936136','74482d')[[Math]::Abs($k)%3]
}
foreach($y in 3.66,5.71){
    Detail ShopShelf $vx $y 54.98 9.45 .28 2.67 '89482b'
    Detail ShelfLip $vx ($y+.09) 53.61 9.44 .19 .18 'e5ab5b'
}
foreach($s in -1,1){
    Detail ShelfSide ($vx+4.51*$s) 5.63 55.12 .24 4.02 2.33 '804525'
    Detail Sack ($vx+$s*1.82) 2.72 53.83 1.44 1.14 1.82 'ac7441' 0 0 (12*$s)
    Detail ProduceLeaf ($vx+$s*1.82) 3.31 53.37 .51 .8 .5 '8cbe4b' 0 0 (39*$s)
}
for($i=0;$i -lt 6;$i++){
    $x=$vx+@(3.12,1.04,-1.04,-3.12,3.12,1.04)[$i]
    $y=if($i -lt 4){6.71}else{4.67}
    $slot=$i+1
    Detail "ShopSlot_$slot" $x $y 54.47 1.71 1.7 .28 '4a3431'
    Detail SeedCard $x $y 54.27 1.52 1.53 .18 @('ffe7c5','fee4b9','dff4fd','fbe0d6','ded3e7','fcf2bd')[$i]
    Detail GoldBand $x ($y-.57) 54.12 1.45 .32 .11 'f5b446'
    $tint=@('e97753','ffe153','44b9e6','e65348','a88dd6','ffb134')[$i]
    if($i%2 -eq 0){
        Detail Sprig $x ($y+.05) 54.12 .12 .73 .1 '427b37'
        foreach($s in -1,1){Detail CardLeaf ($x+$s*.19) ($y+.06) 54.05 .25 .46 .11 '79a936' 0 0 (-51*$s)}
        Detail CardBud $x ($y+.41) 54.01 .43 .43 .13 $tint 0 0 45
    }else{
        Add-RoundProp CardFruit $x ($y+.1) 54.01 .82 .82 .82 $tint 0
        Detail CardLeaf ($x+.14) ($y+.49) 53.9 .43 .17 .18 '489d42' 0 0 27
    }
}
# Shift the whole display toward the glass, preserving the hatch and rack offsets.
for($part=$beforeVan.NextSibling;$null -ne $part;$part=$part.NextSibling){
    $pz=$part.SelectSingleNode('Properties/CoordinateFrame/Z')
    $pz.InnerText=[Xml.XmlConvert]::ToString([double]$pz.InnerText-1.5)
}
