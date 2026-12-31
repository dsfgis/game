# Cooler meadow surrounding the warmer, closely cut court.
$lawnDark=@('4b944d','51994e','559c4d','599f4d')
$lawnLight=@('5ea34d','63a64f','68aa50','6eae54')
$rng=[Random]::new(417)
function Get-GrassTone($i,$j,$field=0) {
    # A broad colour drift crosses mowing seams. Keep one random draw per tile
    # so the surrounding paths, plant placements and orchard stay deterministic.
    $noise=($rng.Next(6)-2.5)*.27
    if($field){
        # Two broad mowing passes. Fade into a cooler, darker rim in both axes.
        $radial=[Math]::Pow([Math]::Abs($i-4)/4,1.8)+[Math]::Pow([Math]::Abs($j-2.5)/2.5,1.65)
        $mow=.88*[Math]::Cos(1.65*$i+.19*$j+.47*$field)
        $value=6.86-3.94*$radial+$mow+.74*$noise
    }else{
        $value=3.5+1.68*[Math]::Sin(.44*$i+.24*$j)+1.51*[Math]::Cos(.19*$i-.47*$j)+.43*$noise
    }
    $tone=[Math]::Clamp([int][Math]::Round($value),0,7)
    if($tone -lt 4){return $lawnDark[$tone]}
    return $lawnLight[$tone-4]
}
function Add-Clover($x,$y,$z,$r,$leafTone='96d053',[switch]$Round) {
    $a=$rng.Next(90)
    foreach($rot in $a,($a+120),($a+240)){
        $t=$rot*[Math]::PI/180
        Detail Clover ($x+$r*[Math]::Sin($t)) $y ($z+$r*[Math]::Cos($t)) ($r*1.25) .03 ($r*1.4) $leafTone 0 $rot
        if($Round){Set-GardenOval $yard.LastChild $false}
    }
}
function Add-Lettering($part,$face,$text) {
    $density=if($part.Properties.string.InnerText -eq 'Inscription'){160}else{45}
    $panel=Add-PlaceItem $part 'SurfaceGui' 'StoneCarving'
    $props=$place.CreateDocumentFragment()
    $props.InnerXml="<token name='Face'>$face</token><token name='SizingMode'>1</token><float name='PixelsPerStud'>$density</float><float name='LightInfluence'>0.25</float>"
    [void]$panel.SelectSingleNode('Properties').AppendChild($props)
    foreach($layer in 'Bevel','Title'){
        $label=Add-PlaceItem $panel 'TextLabel' $layer
        $offset=if($layer -eq 'Bevel'){3}else{0}
        $tint=if($offset){'<R>1</R><G>0.97</G><B>0.82</B>'}else{'<R>0.12</R><G>0.11</G><B>0.21</B>'}
        $props=$place.CreateDocumentFragment()
        $props.InnerXml="<string name='Text'>$text</string><bool name='TextScaled'>true</bool><float name='BackgroundTransparency'>1</float><Color3 name='TextColor3'>$tint</Color3><UDim2 name='Size'><XS>1</XS><XO>0</XO><YS>0.9</YS><YO>0</YO></UDim2><UDim2 name='Position'><XS>0</XS><XO>0</XO><YS>0.05</YS><YO>$offset</YO></UDim2>"
        [void]$label.SelectSingleNode('Properties').AppendChild($props)
    }
}

$null=Block Foundation 0 -2 0 624 4 408 'dda35b' 816
for($i=0;$i -lt 52;$i++){for($j=0;$j -lt 34;$j++){
    $x=-306+12*$i; $z=-198+12*$j
    $tint=Get-GrassTone $i $j
    $null=Block Turf $x 0 $z 12 .2 12 $tint 1280
    # Leave the approach paths and elevated plots free of scattered turf detail.
    $az=[Math]::Abs($z)
    $inPlot=($az -ge 66 -and $az -le 150 -and [Math]::Abs($x-110*[Math]::Round($x/110)) -lt 26)
    if($inPlot -or $x -lt -244 -or $x -gt 260 -or $az -gt 188 -or $az -in 54,66){continue}
    if($rng.Next(5) -eq 1) {
        $patch=if(($i+$j)%2){'71b94e'}else{'60a64a'}
        Detail MeadowPatch ($x+$rng.Next(-4,5)) .107 ($z+$rng.Next(-3,4)) ($rng.Next(2,6)) .012 ($rng.Next(1,4)) $patch 0 ($rng.Next(-34,35))
        Set-GardenOval $yard.LastChild $false
    }
    if($rng.Next(5) -eq 0){
        $cx=$x+$rng.Next(-4,5); $cz=$z+$rng.Next(-4,5)
        Add-Clover $cx .125 $cz .62
        if($rng.Next(2)){Add-Clover ($cx-1.25) .13 ($cz+.86) .34}
    }
}}
foreach($sign in -1,1){
    $null=Block Mortar 0 .13 (200*$sign) 624 .08 8 $jointColor 816
    $null=Block Mortar (308*$sign) .13 0 8 .08 392 $jointColor 816
    Add-Flags WhiteFlagstone $false -312 312 (200*$sign) 8 .2 78 'border'
    Add-Flags WhiteFlagstone $true -196 196 (308*$sign) 8 .2 49 'border'
}
