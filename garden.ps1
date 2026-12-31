# Build an editable Studio model in Workspace. Coordinates are in studs.
$yard = Add-PlaceItem $place.SelectSingleNode('//Item[@class="Workspace"]') 'Model' 'Garden'
$elevation=0
function Block($name,$x,$y,$z,$w,$h,$d,$color,$material=256,$class='Part',$angle=0) {
    $y=[double]$y+$elevation
    $part = Add-PlaceItem $yard $class $name
    $props = $part.SelectSingleNode('Properties')
    $rgb = [Convert]::ToUInt32(('ff'+$color),16)
    $cos = [Math]::Cos($angle)
    $sin = [Math]::Sin($angle)
    $fragment = $place.CreateDocumentFragment()
    $fragment.InnerXml = "<bool name='Anchored'>true</bool><bool name='CanCollide'>true</bool><token name='Material'>$material</token><Color3uint8 name='Color3uint8'>$rgb</Color3uint8><Vector3 name='size'><X>$w</X><Y>$h</Y><Z>$d</Z></Vector3><CoordinateFrame name='CFrame'><X>$x</X><Y>$y</Y><Z>$z</Z><R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>$cos</R11><R12>$(-$sin)</R12><R20>0</R20><R21>$sin</R21><R22>$cos</R22></CoordinateFrame>"
    [void]$props.AppendChild($fragment)
    return ,$part
}
function Clear-Part($part) {
    $v=$place.CreateElement('float')
    $v.SetAttribute('name','Transparency')
    $v.InnerText='1'
    [void]$part.SelectSingleNode('Properties').AppendChild($v)
}
# Local axes are columns of the CFrame. Keep thin scenery non-collidable.
function Detail($name,$x,$y,$z,$w,$h,$d,$color,[double]$rx=0,[double]$ry=0,[double]$rz=0,$class='Part') {
    $part=Block $name $x $y $z $w $h $d $color 272 $class
    $props=$part.SelectSingleNode('Properties')
    $props.SelectSingleNode("bool[@name='CanCollide']").InnerText='false'
    $ax=$rx*[Math]::PI/180; $ay=$ry*[Math]::PI/180; $az=$rz*[Math]::PI/180
    $cx=[Math]::Cos($ax); $sx=[Math]::Sin($ax)
    $cy=[Math]::Cos($ay); $sy=[Math]::Sin($ay)
    $cz=[Math]::Cos($az); $sz=[Math]::Sin($az)
    $values=@(($cy*$cz),($cz*$sy*$sx-$sz*$cx),($cz*$sy*$cx+$sz*$sx),
        ($sz*$cy),($sz*$sy*$sx+$cz*$cx),($sz*$sy*$cx-$cz*$sx),
        (-$sy),($cy*$sx),($cy*$cx))
    $fields=$props.SelectNodes('CoordinateFrame/*[starts-with(name(),"R")]')
    for($k=0;$k -lt 9;$k++) {$fields[$k].InnerText=[Xml.XmlConvert]::ToString([double]$values[$k])}
}
# Ellipsoids for small foliage, airborne petals and soft clouds.
function Set-GardenOval($part,[bool]$castsShadow){
    $flags=$place.CreateDocumentFragment()
    $flags.InnerXml="<bool name='CanTouch'>false</bool><bool name='CanQuery'>false</bool><bool name='CastShadow'>$([Xml.XmlConvert]::ToString($castsShadow))</bool>"
    [void]$part.Properties.AppendChild($flags)
    $mesh=Add-PlaceItem $part 'SpecialMesh' 'Oval'
    $mesh.Properties.InnerXml+='<token name="MeshType">3</token>'
}
# Resize a group about its point of support. The individual parts remain
# direct children of Garden so prompts and animated details still find them.
function Resize-Group($after,[double]$x,[double]$y,[double]$z,[double]$width,[double]$height,[double]$depth){
    $pivot=@($x,$y,$z)
    $ratio=@($width,$height,$depth)
    for($item=$after.NextSibling;$null -ne $item;$item=$item.NextSibling){
        $props=$item.SelectSingleNode('Properties[CoordinateFrame]')
        if(!$props){continue}
        for($i=0;$i -lt 3;$i++){
            $axis=@('X','Y','Z')[$i]
            $pos=$props.CoordinateFrame.SelectSingleNode($axis)
            $size=$props.Vector3.SelectSingleNode($axis)
            $pos.InnerText=[Xml.XmlConvert]::ToString($pivot[$i]+([double]$pos.InnerText-$pivot[$i])*$ratio[$i])
            $size.InnerText=[Xml.XmlConvert]::ToString([double]$size.InnerText*$ratio[$i])
        }
    }
}
. (Join-Path $PSScriptRoot 'garden-art.ps1')
. (Join-Path $PSScriptRoot 'paving.ps1')
. (Join-Path $PSScriptRoot 'landscape.ps1')
foreach ($side in -1,1) {
    $x=310*$side; $z=202*$side
    Clear-Part (Block AirWallX $x 35 0 2 74 406 'ffffff')
    Clear-Part (Block AirWallZ 0 35 $z 622 74 2 'ffffff')
    foreach ($height in 1.6,3.7) {
        $null=Block RailX $x $height 0 .7 .8 404 'c4a277' 512
        $null=Block RailZ 0 $height $z 620 .8 .7 'c4a277' 512
    }
    # A darker timber skirt grounds the pickets against the stone perimeter.
    Detail RailFootX $x .44 0 1.23 .36 402 'ae8a64'
    Detail RailFootZ 0 .44 $z 620 .36 1.23 'ae8a64'
    # A diamond inset into each post leaves just its sloping top visible.
    for ($p=-200;$p -le 200;$p+=4) {
        $null=Block Picket $x 2.6 $p 1.2 5.2 2.2 'ddbe95' 512
        Detail PicketTip $x 5.2 $p 1.19 1.55 1.55 'ddbe95' 45
    }
    for ($p=-310;$p -le 310;$p+=4) {
        $null=Block Picket $p 2.6 $z 2.2 5.2 1.2 'ddbe95' 512
        Detail PicketTip $p 5.2 $z 1.55 1.55 1.19 'ddbe95' 0 0 45
    }
}
# Use the warm base rail as a continuous contact edge. Thin slats would cast
# a repeating high contrast stripe over the perimeter path.
foreach($props in $yard.SelectNodes("Item[Properties/string='Picket' or Properties/string='PicketTip' or Properties/string='RailX' or Properties/string='RailZ']/Properties")){
    $shadow=$place.CreateElement('bool')
    $shadow.SetAttribute('name','CastShadow')
    $shadow.InnerText='false'
    [void]$props.AppendChild($shadow)
}
$grassModel=$yard
$yard=Add-PlaceItem $place.SelectSingleNode('//Item[@class="Workspace"]') 'Model' 'SpawnHouse'
. (Join-Path $PSScriptRoot 'umbrella.ps1')
. (Join-Path $PSScriptRoot 'interior.ps1')
$houseModel=$yard
$yard=$grassModel
. (Join-Path $PSScriptRoot 'estate.ps1')
. (Join-Path $PSScriptRoot 'planting.ps1')
$gardenScale=.80
. (Join-Path $PSScriptRoot 'court-verge.ps1')
. (Join-Path $PSScriptRoot 'court-art.ps1')
$courtRowZ=120
. (Join-Path $PSScriptRoot 'highlands.ps1')
. (Join-Path $PSScriptRoot 'roadside.ps1')
$courtNumber=0
foreach ($z in (-$courtRowZ),$courtRowZ) {foreach ($x in -220,-110,0,110,220) {
    $courtNumber++
    $level=@(4,3,5,3.5,4.5,3,4.5,3.5,5,4)[$courtNumber-1]
    $hand=if($courtNumber%2){1}else{-1}
    Add-CourtInlay $x $z $level
    Add-Approach $x ([Math]::Sign($z)) $level $hand $courtNumber
    $bz=82.5*[Math]::Sign($z)
    $x+=12*$hand
    $elevation=.35
    $beforeStone=$yard.LastChild
    # Broad, battered silhouette and offset plinth echo a hand-hewn garden marker.
    $null=Block TombFoot $x .81 $bz 8.7 1.36 4.0 '505164' 800
    $null=Block TombPlinth $x 1.65 $bz 8 .64 3.5 '686979' 800
    $null=Block JoinTombstone $x 4.85 $bz 6.9 6.0 2.4 '7d7d94' 800
    $arch=Block TombArch $x 7.65 $bz 7.3 4.0 2.55 '9191a9' 800
    $shape=$place.CreateElement('token');$shape.SetAttribute('name','shape');$shape.InnerText='0'
    [void]$arch.SelectSingleNode('Properties').AppendChild($shape)
    foreach($side in -1,1){
        Detail WeatheredEdge ($x+3.37*$side) 5.02 $bz .55 5.6 2.55 '88889e' 0 0 (-4*$side)
    }
    $motif=($courtNumber-1)%5
    $patina=if($z -lt 0){'9fc08d'}else{'d9b577'}
    foreach($face in -1,1){
        # Four raised panels separated by dark reveals, visible from both approaches.
        for($row=0;$row -lt 4;$row++){
            $h=2.64+1.44*$row
            $tone=@('747487','828299','9191a6','a2a2b6')[$row]
            Detail SlabReveal $x $h ($bz+1.22*$face) 6.58 1.37 .22 '56566b'
            if($row -eq 1 -or $row -eq 2) {
                $slab=Block Inscription $x ($h+.05) ($bz+1.37*$face) 6.42 1.30 .22 'e3e1d5' 800
                $slab.SelectSingleNode("Properties/bool[@name='CanCollide']").InnerText='false'
                $normal=if($face -lt 0){5}else{2}
                $mode=if($row -eq 2){'双人对战'}else{'人机对战'}
                Add-Lettering $slab $normal $mode
            } else {
                Detail StonePanel ($x+.07*$face) ($h+.05) ($bz+1.37*$face) 6.18 1.15 .22 $tone
            }
            # Keep the lettering clear on the middle panels.
            if($row -eq 0 -or $row -eq 3){
                $edge=if($row%2){1}else{-1}
                Detail Hairline ($x+2.18*$edge) ($h+.37) ($bz+1.50*$face) .09 .46 .07 '626276' 0 0 (25*$edge)
                Detail HairlineFork ($x+2.23*$edge) ($h+.11) ($bz+1.50*$face) .08 .21 .07 '626276' 0 0 (-18*$edge)
            }
        }
        # Each column has its own botanical seal: seed, sprout, bud, daisy or grain.
        $reliefZ=$bz+1.2*$face
        Detail SealGround $x 8.0 $reliefZ 1.48 1.48 .24 '606373' 0 0 45
        $front=$bz+1.37*$face
        switch($motif){
            0 {Detail Seed $x 8 $front .53 .99 .23 $patina 0 0 -28}
            1 {foreach($s in -1,1){Detail Sprout ($x+.24*$s) 8.05 $front .38 .8 .22 $patina 0 0 (-42*$s)}}
            2 {Detail Bud $x 8.12 $front .61 .61 .22 $patina 0 0 45; Detail Calyx $x 7.76 $front .55 .21 .22 $patina}
            3 {foreach($a in 0,72,144,216,288){$rad=$a*[Math]::PI/180; Detail DaisyPetal ($x+.37*[Math]::Sin($rad)) (8+.37*[Math]::Cos($rad)) $front .31 .43 .22 $patina 0 0 (-$a)}}
            4 {foreach($s in -1,1){foreach($h in 7.84,8.18){Detail Grain ($x+.16*$s) $h $front .22 .44 .22 $patina 0 0 (-32*$s)}}}
        }
    }
    Detail MossCap ($x-2.7) 2.04 ($bz+1.35) 1.32 .2 .75 '92ae70' 0 14
    Resize-Group $beforeStone $x .35 $bz .36 .61875 .45
    Tuft ($x+1.61) ($bz+.78) .35
    $elevation=0
}}

. (Join-Path $PSScriptRoot 'promenade.ps1')
. (Join-Path $PSScriptRoot 'scenery.ps1')
# Author the arrival court in the same units as the surrounding paving.
$null=Block Arrival 0 .09 0 32 .15 11 $jointColor 816
foreach($i in -1,0,1){
    $zone=if($i){'entry'}else{'plaza'}
    Add-Flags ArrivalTile $false -16 16 ($i*11/3) (11/3) .18 (7+[Math]::Abs($i)) $zone $i
}
# Keep the villa, backyard and all of its window views together at the remote origin.
foreach($model in $grassModel,$horizon,$houseModel){
    $inside=$model -eq $houseModel
    foreach($props in $model.SelectNodes('Item/Properties[CoordinateFrame]')){
        if($inside){
            $px=$props.CoordinateFrame.SelectSingleNode('X')
            $px.InnerText=[Xml.XmlConvert]::ToString(16000.0+[double]$px.InnerText)
        }else{
            foreach($axis in 'X','Y','Z'){
                foreach($node in $props.CoordinateFrame.SelectSingleNode($axis),$props.Vector3.SelectSingleNode($axis)){
                    $node.InnerText=[Xml.XmlConvert]::ToString([Math]::Round($gardenScale*[double]$node.InnerText,7))
                }
            }
        }
    }
}
