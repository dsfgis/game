. (Join-Path $PSScriptRoot 'preview-render.ps1')
$before='Before' -in $args
$placeFile=if($before){'PlantDuel-Highlands-V61.1.rbxlx'}else{'PlantDuel-Highlands-V62.rbxlx'}
$review=if($before){'V62-Before'}else{'V62'}
$xml=[xml](Get-Content (Join-Path $PSScriptRoot $placeFile) -Raw)
$skip=@{}
$patches=@{}
$names=$xml.SelectNodes("//Item[Properties/string='DuelPlants']/Item/Item/Properties/string") | ForEach-Object {$_.InnerText} | Sort-Object -Unique
    $mode=if($before){'export'}else{'battle'}
    $rows=& fengari.cmd shape.spec.lua $mode @names
    foreach($row in $rows){
        $id,$piece,$data=$row -split ' ',3
        if($id -eq 'skip'){$skip[$piece]=$true}
        else{$patches[$id]=@($patches[$id]) + @($data)}
    }
    if(!$patches['Nut'] -or !$patches['Seed']){throw 'No surface data'}
function Add-PreviewPlant($scene,$id,[double]$x,[double]$y,[double]$z,[double]$angle,[double]$size,[int]$wear=0){
    $xml=$scene.OwnerDocument
    $ink=if($id -eq 'Nut'){'693a20'}elseif($id -eq 'Double'){'184b2c'}else{'245a27'}
    if($scene.Name -eq 'Item'){
        $shadow=$xml.CreateElement('Footprint')
        $shadow.SetAttribute('x',[string]$x)
        $shadow.SetAttribute('y',[string]$y)
        $shadow.SetAttribute('z',[string]$z)
        $shadow.SetAttribute('width',$(if($id -eq 'Nut'){'2.64'}else{'3.18'}))
        [void]$scene.AppendChild($shadow)
    }
    $cos=[Math]::Cos($angle)
    $sin=[Math]::Sin($angle)
    $key=if($wear){"Nut$wear"}else{$id}
    foreach($data in $patches[$key]){
        if(!$data){continue}
        $m=$xml.CreateElement('Surface')
        foreach($k in 'x','y','z','size','cos','sin'){$m.SetAttribute($k,[string](Get-Variable -ValueOnly -Name $k))}
        $m.SetAttribute('ink',$ink)
        $m.InnerText=$data
        [void]$scene.AppendChild($m)
    }
    $parts=@($xml.SelectNodes("//Item[Properties/string='DuelPlants']/Item[Properties/string='$id']/Item"))
    if($wear){$parts+=@($expressions[$wear])}
    foreach($p in $parts){
        if($skip[$p.Properties.string.InnerText]){continue}
        if($wear -and $p.Properties.string.InnerText -in 'Smile','Dimple','SmileCrease'){continue}
        $node=$p.CloneNode($true)
        $node.SetAttribute('ink',$ink)
        $cf=$node.Properties.CoordinateFrame
        foreach($j in '','0','1','2'){
            $u=if($j){'R0'+$j}else{'X'}
            $v=if($j){'R2'+$j}else{'Z'}
            $a=[double]$cf.$u;$b=[double]$cf.$v
            $cf.$u=[string]($a*$cos-$b*$sin)
            $cf.$v=[string]($a*$sin+$b*$cos)
        }
        $cf.X=[string]($x+[double]$cf.X*$size)
        $cf.Y=[string]($y+[double]$cf.Y*$size)
        $cf.Z=[string]($z+[double]$cf.Z*$size)
        foreach($k in 'X','Y','Z'){$node.Properties.Vector3.$k=[string]([double]$node.Properties.Vector3.$k*$size)}
        [void]$scene.AppendChild($node)
    }
}
if('Wear' -in $args){
    $expressions=@{}
    $eye=$xml.SelectSingleNode("//Item[Properties/string='DuelPlants']/Item[Properties/string='Nut']/Item[Properties/string='Eye']")
    foreach($line in (& fengari.cmd court-view.spec.lua --wear)){
        $vals=$line.Split(' ')
        $stage=[int]$vals[0]
        $n=$eye.CloneNode($true)
        $n.Properties.SelectSingleNode('Color3uint8').InnerText=[string]([long]$vals[1]+4278190080)
        $idx=2
        foreach($k in 'X','Y','Z'){$n.Properties.Vector3.$k=$vals[$idx++]}
        foreach($k in 'X','Y','Z','R00','R01','R02','R10','R11','R12','R20','R21','R22'){$n.Properties.CoordinateFrame.$k=$vals[$idx++]}
        $expressions[$stage]+=@($n)
    }
    $row=$xml.CreateElement('ShellStages')
    foreach($stage in 0..4){
        Add-PreviewPlant $row Nut (($stage-2)*3.08) 0 0 1.16 1 $stage
    }
    Save-Review $row $review Wear 0 8.65 18 0 1.52 0 45
}
if('Nut' -in $args){
    $shell=$xml.CreateElement('Walnut')
    Add-PreviewPlant $shell Nut -3.14 0 0 1.46 1
    Add-PreviewPlant $shell Nut .02 0 0 .54 1
    Add-PreviewPlant $shell Nut 3.13 0 0 -1.04 1
    Save-Review $shell $review Nut 0 3.78 14 0 1.59 0 39
}
if('Double' -in $args){
    $pair=$xml.CreateElement('Double')
    Add-PreviewPlant $pair Double -2.12 0 0 .32 1
    Add-PreviewPlant $pair Double 2.05 0 0 1.04 1
    Save-Review $pair $review Double 0 4.92 13 -.19 1.76 0 39
}
if(!$args.Count -or 'Plants' -in $args){
    $display=$xml.CreateElement('Showcase')
    Add-PreviewPlant $display Pea -3.64 0 0 .58 1
    Add-PreviewPlant $display Double .06 0 0 .77 1
    Add-PreviewPlant $display Nut 3.62 0 0 1.37 1.05
    Save-Review $display $review Plants 0 4.16 16 0 1.59 0 40
}
if(!$args.Count -or 'Plants' -in $args){
    $pair=$xml.CreateElement('Pair')
    Add-PreviewPlant $pair Pea -2.12 0 0 .28 1
    Add-PreviewPlant $pair PeaCap 2.02 0 0 1.03 1
    Save-Review $pair $review Styles 0 3.21 14 0 1.805 0 35
}
if('Angles' -in $args){
    $map=$xml.SelectSingleNode("//Item[Properties/string='Garden']").CloneNode($true)
    [void]$map.AppendChild($xml.CreateElement('MeadowPreview'))
    $bounds=$map.SelectSingleNode("Item[Properties/string='DuelBounds' and Properties/CoordinateFrame/X=0 and Properties/CoordinateFrame/Z=-96]")
    $y=[double]$bounds.Properties.CoordinateFrame.Y
    $tan=[Math]::Tan(18*[Math]::PI/180)
    $halfX=[double]$bounds.Properties.Vector3.X*.5
    $halfZ=[double]$bounds.Properties.Vector3.Z*.5
    $distance=[Math]::Max(($halfZ+1.5)/$tan,($halfX+2)/(16/9)/$tan+$halfZ*.69+1.25)
    $hfov=2*[Math]::Atan($tan*(16/9))*180/[math]::PI
    $norm=[Math]::Sqrt((.726*.726)+(.69*.69))
    $tz=-96+1.6
    $ty=$y+1.2
    $ez=$tz+$distance*.69/$norm
    $ey=$ty+$distance*.726/$norm
    $front=[Math]::Atan2(($ez+99.5),6.1)
    [int]$px=732
    [int]$py=379
    [double]$size=1.04
    $img=[Drawing.Bitmap]::new(1096,552)
    $graphics=[Drawing.Graphics]::FromImage($img)
    $graphics.Clear([Drawing.ColorTranslator]::FromHtml('#FBFAF4'))
    $graphics.TextRenderingHint='AntiAliasGridFit'
    $face=[Drawing.Font]::new('Microsoft YaHei',20,'Bold','Pixel')
    $regular=[Drawing.Font]::new('Microsoft YaHei',17,'Regular','Pixel')
    $ink=[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#1E4636'))
    $muted=[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#496455'))
    $format=[Drawing.StringFormat]::new()
    $format.Alignment='Center'
    $format.LineAlignment='Center'
    $graphics.DrawString("V62",$face,$ink,[Drawing.PointF]::new(76,28),$format)
    $labels=@("正面","斜前方","侧面","背面")
    $names=@("豌豆射手","双发射手")
    $angles=@($front,($front-[math]::PI*.25),($front-[Math]::PI*.5),($front-[Math]::PI))
    for($i=0;$i -lt 4;$i++){
        $left=146+236*$i
        $graphics.DrawString($labels[$i],$regular,$ink,[Drawing.PointF]::new(($left+112),28),$format)
        for($j=0;$j -lt 2;$j++){
            $top=54+230*$j
            if ($i -eq 0){$graphics.DrawString($names[$j],$face,$ink,[Drawing.PointF]::new(76,($top+109)),$format)}
            $kind=@('Pea','Double')[$j]
            $last=$map.LastChild
            Add-PreviewPlant $map $kind -6.1 ($y+.055) -99.5 $angles[$i] $size
            $view=[VillaView]::new($map,0,$ey,$ez,0,$ty,$tz,$hfov)
            while($map.LastChild -ne $last){[void]$map.RemoveChild($map.LastChild)}
            $b=[Drawing.Bitmap]::new(1920,1080)
            $rect=[Drawing.Rectangle]::new(0,0,1920,1080)
            $bits=$b.LockBits($rect,'WriteOnly','Format32bppArgb')
            [Runtime.InteropServices.Marshal]::Copy($view.pixels,0,$bits.Scan0,$view.pixels.Length)
            $b.UnlockBits($bits)
            $graphics.DrawImage($b,[Drawing.Rectangle]::new($left,$top,224,218),($px-112),($py-109),224,218,[Drawing.GraphicsUnit]::Pixel)
            $b.Dispose()
        }
    }
    $graphics.DrawString('对战镜头离线采样   ·   1920 × 1080 局部   ·   同一位置，未显示实时描边和界面',$regular,$muted,[Drawing.PointF]::new(548,526),$format)
    $graphics.Dispose()
    $img.Save((Join-Path $PSScriptRoot 'Highlands-V62-Angles.png'),[Drawing.Imaging.ImageFormat]::Png)
    $img.Dispose()
    $face.Dispose()
    $regular.Dispose()
    $ink.Dispose()
    $muted.Dispose()
    $format.Dispose()
}
if(!$args.Count -or 'Court' -in $args -or 'Guide' -in $args -or 'Bank' -in $args -or 'Orbs' -in $args -or 'Seal' -in $args){
    $map=$xml.SelectSingleNode("//Item[Properties/string='Garden']")
    [void]$map.AppendChild($xml.CreateElement('MeadowPreview'))
    $bounds=$map.SelectSingleNode("Item[Properties/string='DuelBounds' and Properties/CoordinateFrame/X=0 and Properties/CoordinateFrame/Z=-96]")
    $y=[double]$bounds.Properties.CoordinateFrame.Y
    $startX=[double]$bounds.Properties.Vector3.X*7/24
    if('Court' -in $args -or !$args.Count){
        $green=$map.CloneNode($true)
        Add-PreviewPlant $green Double (-$startX) $y -96 .26 1.04
        Save-Review $green $review DoubleField -4.6 ($y+6.1) -86.8 -8.1 ($y+1.73) -96 57
    }
    Add-PreviewPlant $map Pea (-$startX) $y -96 0 1.04

    # Same default framing as CourtView.cameraFrame at 16:9, before the close-up.
    $tan=[Math]::Tan(18*[Math]::PI/180)
    $halfX=[double]$bounds.Properties.Vector3.X*.5
    $halfZ=[double]$bounds.Properties.Vector3.Z*.5
    $distance=[Math]::Max(($halfZ+1.5)/$tan,($halfX+2)/(16/9)/$tan+$halfZ*.69+1.25)
    $hfov=2*[Math]::Atan($tan*(16/9))*180/[math]::PI
    $norm=[Math]::Sqrt(.726*.726+.69*.69)
    foreach($guide in 'Guide','Bank','Orbs','Seal'){
        if($guide -notin $args){continue}
        $held=$map.CloneNode($true)
        $yaw=if($guide -eq "Bank"){.65-[Math]::PI}else{[Math]::PI}
        Add-PreviewPlant $held Nut $startX $y -96 $yaw 1.04
        $sample=$map.SelectSingleNode("Item[Properties/string='LawnCheck']")
        $ball=$xml.SelectSingleNode("//Item[Properties/string='DuelPlants']/Item[Properties/string='Pea']/Item[Properties/string='Head']")
        $rows=& fengari.cmd (Join-Path $PSScriptRoot 'court-view.spec.lua') --guide $y $yaw $guide.ToLowerInvariant()
        if($rows.Count -lt 20){throw 'Missing preview parts'}
        foreach($row in $rows){
            $v=$row.Split(' ')
            $node=if($v[16] -eq '1'){$ball.CloneNode($true)}else{$sample.CloneNode($true)}
            $node.Properties.SelectSingleNode('Color3uint8').InnerText=[string]([long]$v[0]+4278190080)
            $i=1
            foreach($k in 'X','Y','Z'){$node.Properties.Vector3.$k=$v[$i++]}
            foreach($k in 'X','Y','Z','R00','R01','R02','R10','R11','R12','R20','R21','R22'){
                $node.Properties.CoordinateFrame.$k=$v[$i++]
            }
            [void]$held.AppendChild($node)
        }
        if($guide -eq 'Seal'){
            Save-Review $held $review $guide ($startX-5.9) ($y+10.09) -88.8 $startX ($y+1.70) -96 52
            continue
        }
        if($guide -eq 'Orbs'){
            Save-Review $held $review $guide ($startX-5.9) ($y+9.85) -88.8 $startX ($y+1.46) -96 49
            continue
        }
        Save-Review $held $review $guide 0 ($y+1.2+$distance*.726/$norm) (-94.4+$distance*.69/$norm) 0 ($y+1.2) -94.4 $hfov
    }
    if(!$args.Count -or 'Court' -in $args){
        Add-PreviewPlant $map Nut $startX $y -96 ([Math]::PI) 1.04
        $camera=@(0,($y+1.2+$distance*.726/$norm),(-94.4+$distance*.69/$norm),0,($y+1.2),-94.4,$hfov)
        $pathCamera=@(-8,($y+7),-86,-13.6,$y,-90,60)
        Save-Review $map $review Court @camera
        Save-Review $map $review Path @pathCamera
        Save-Review $map $review Field -14 ($y+9) -80 0 $y -96 77
        [void]$map.RemoveChild($map.SelectSingleNode('MeadowPreview'))
        Save-Review $map $review Fallback @camera
    }
}
if('Seeds' -in $args){
    $display=$xml.CreateElement('Showcase')
    $sample=$xml.SelectSingleNode("//Item[Properties/string='DuelPlants']/Item[Properties/string='Pea']/Item[Properties/string='Head']")
    $rows = & fengari.cmd (Join-Path $PSScriptRoot 'court-view.spec.lua') --seeds
    if($rows.Count -ne 15){throw 'Expected three samples of five parts'}
    $n=0
    foreach($row in $rows){
        $index=($n++)%5
        if($index -eq 0){
            $position=$row.Split(' ')
            Add-PreviewPlant $display Seed ([double]$position[4]) 0 0 0 .96
        }
        if($index -lt 3){continue}
        $node=$sample.CloneNode($true)
        $v=$row.Split(' ')
        $node.Properties.SelectSingleNode('Color3uint8').InnerText=[string]([long]$v[0]+4278190080)
        $i=1
        foreach($k in 'X','Y','Z'){$node.Properties.Vector3.$k=$v[$i++]}
        foreach($k in 'X','Y','Z','R00','R01','R02','R10','R11','R12','R20','R21','R22'){
            $node.Properties.CoordinateFrame.$k=$v[$i++]
        }
        [void]$display.AppendChild($node)
    }
    Save-Review $display $review Seeds 0 0 9 0 0 0 23
}
