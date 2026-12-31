# Reconstruct the poses sampled from the production rigs by studio-faces.spec.luau.
. (Join-Path $PSScriptRoot 'preview-render.ps1')
$assets=[xml](Get-Content -LiteralPath (Join-Path $PSScriptRoot 'PlantDuel-Highlands-V64.rbxlx') -Raw)
$sample=$assets.SelectSingleNode("//Item[Properties/string='DuelPlants']/Item[Properties/string='Pea']/Item[Properties/string='Head']")
$poses=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'studio-faces.v64.log')
if(!($poses -match '^FaceCheck PASS')){throw 'Run studio-faces.spec.luau first'}
$patch=@{}
foreach($row in (& fengari.cmd (Join-Path $PSScriptRoot 'shape.spec.lua') battle)){
    $id,$name,$surface=$row -split ' ',3
    $patch["$id/$name"]=$surface
}
function New-SampledPose([int]$Index){
    $root=$assets.CreateElement('Pose')
    $kind=@('Pea','Double','Nut')[[math]::Floor(($Index-1)/6)]
    $shapeCount=0
    foreach($line in $poses){
        if(!$line.StartsWith("POSE $Index ")){continue}
        $data=$line.Split(' ')
        $name=$data[3]
        [double[]]$v=$data[5..19]
        if($data[2] -eq 'oval'){
            $node=$sample.CloneNode($true)
            $node.Properties.SelectSingleNode('Color3uint8').InnerText=[string]([Convert]::ToInt64($data[4],16)+4278190080)
            $j=0
            foreach($k in 'X','Y','Z'){$node.Properties.Vector3.$k=[string]$v[$j++]}
            foreach($k in 'X','Y','Z','R00','R01','R02','R10','R11','R12','R20','R21','R22'){$node.Properties.CoordinateFrame.$k=[string]$v[$j++]}
        }else{
            $shapeCount++
            $node=$assets.CreateElement('Surface')
            foreach($k in 'x','y','z','sin'){$node.SetAttribute($k,'0')}
            foreach($k in 'size','cos'){$node.SetAttribute($k,'1')}
            $name=if($name -eq 'Hull' -and ($Index%6 -in 4,0)){"Nut4/Hull"}elseif($name -eq 'Hull' -and ($Index%6 -eq 5)){"Nut1/Hull"}else{"$kind/$name"}
            if(!$patch.ContainsKey($name)){throw "Missing surface $name"}
            $node.SetAttribute('matrix',($data[5..19] -join ' '))
            $node.InnerText=$patch[$name]
        }
        [void]$root.AppendChild($node)
    }
    if($shapeCount -lt 1){throw "Missing mesh in pose $Index"}
    return ,$root
}
$img=[Drawing.Bitmap]::new(1472,824)
$g=[Drawing.Graphics]::FromImage($img)
$g.Clear([Drawing.ColorTranslator]::FromHtml('#F7F8F0'))
$g.InterpolationMode='HighQualityBicubic'
$g.TextRenderingHint='AntiAliasGridFit'
$font=[Drawing.Font]::new('Microsoft YaHei',20,'Bold','Pixel')
$small=[Drawing.Font]::new('Microsoft YaHei',16,'Regular','Pixel')
$brush=[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#22442E'))
$note=[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#53645A'))
$fmt=[Drawing.StringFormat]::new()
$fmt.Alignment='Center'
$fmt.LineAlignment='Center'
$steps=@('待机','蓄力','受击 / 格挡','低血量','胜利','落败')
$g.DrawString('花园高地   /   V64   ·   植物表情',$font,$brush,[Drawing.PointF]::new(20,13))
$g.DrawString('正式工程姿势采样   ·   离线渲染',$small,$note,[Drawing.PointF]::new(1220,16))
for($i=0;$i -lt 18;$i++){
    $row=[math]::Floor($i/6)
    $x0=14+242*($i%6)
    $y0=89+244*$row
    $root=New-SampledPose ($i+1)
    $ty=if($row -eq 2){1.65}else{1.86}
    $view=[VillaView]::new($root,0,($ty+3.65),12.21,0,$ty,0,42)
    $b=[Drawing.Bitmap]::new(1920,1080)
    $bits=$b.LockBits([Drawing.Rectangle]::new(0,0,1920,1080),'WriteOnly','Format32bppArgb')
    [Runtime.InteropServices.Marshal]::Copy($view.pixels,0,$bits.Scan0,$view.pixels.Length)
    $b.UnlockBits($bits)
    $g.DrawImage($b,[Drawing.Rectangle]::new($x0,$y0,234,234),420,0,1080,1080,[Drawing.GraphicsUnit]::Pixel)
    $b.Dispose()
    if($row -eq 0){$g.DrawString($steps[$i],$font,$brush,[Drawing.PointF]::new(($x0+117),65),$fmt)}
}
$g.Dispose()
$img.Save((Join-Path $PSScriptRoot 'Highlands-V64-Faces.png'),[Drawing.Imaging.ImageFormat]::Png)
$img.Dispose()
$font.Dispose()
$small.Dispose()
$brush.Dispose()
$note.Dispose()
$fmt.Dispose()
