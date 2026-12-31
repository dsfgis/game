# Reproduce the launch from Studio's recorded transforms, at a fixed camera.
# Run studio-poses.spec.luau in a temporary Studio task to refresh the input.
param([switch]$Walk)
. (Join-Path $PSScriptRoot 'preview-render.ps1')
$assets=[xml](Get-Content -LiteralPath (Join-Path $PSScriptRoot 'PlantDuel-Highlands-V41.rbxlx') -Raw)
$sample=$assets.SelectSingleNode("//Item[Properties/string='DuelPlants']/Item[Properties/string='Pea']/Item[Properties/string='Head']")
$poses=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'studio-poses.spec.log')
if(!($poses -match '^CourtPoseCheck PASS')){throw 'Run studio-poses.spec.luau first'}
$patch=@{}
foreach($row in (& fengari.cmd (Join-Path $PSScriptRoot 'shape.spec.lua') export)){
    $id,$name,$surface=$row -split ' ',3
    if($id -in 'Pea','Seed'){$patch[$name]=$surface}
}
function New-SampledPose([int]$Index){
    $root=$assets.CreateElement('Pose')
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
            if(!$patch.ContainsKey($name)){throw "Missing surface $name"}
            $node.SetAttribute('matrix',($data[5..19] -join ' '))
            $node.InnerText=$patch[$name]
        }
        [void]$root.AppendChild($node)
    }
    if($shapeCount -lt 10){throw "Missing mesh in pose $Index"}
    return ,$root
}
if($Walk){
    . (Join-Path $PSScriptRoot 'preview-walk.ps1')
    return
}
$img=[Drawing.Bitmap]::new(1460,346)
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
$steps=@('放松','鼓腮收口','张嘴出弹','前倾送出','回正')
$times=@('−220 ms','−80 ms','0 ms','+50 ms','+210 ms')
for($i=0;$i -lt 5;$i++){
    $root=New-SampledPose ($i+1)
    $view=[VillaView]::new($root,.36,5.85,13,.36,1.78,0,36)
    $b=[Drawing.Bitmap]::new(1920,1080)
    $bits=$b.LockBits([Drawing.Rectangle]::new(0,0,1920,1080),'WriteOnly','Format32bppArgb')
    [Runtime.InteropServices.Marshal]::Copy($view.pixels,0,$bits.Scan0,$view.pixels.Length)
    $b.UnlockBits($bits)
    $x0=10+290*$i
    $g.DrawImage($b,[Drawing.Rectangle]::new($x0,49,280,243),338,0,1244,1080,[Drawing.GraphicsUnit]::Pixel)
    $b.Dispose()
    $g.DrawString($steps[$i],$font,$brush,[Drawing.PointF]::new(($x0+140),23),$fmt)
    $g.DrawString($times[$i],$small,$note,[Drawing.PointF]::new(($x0+140),317),$fmt)
}
$g.Dispose()
$img.Save((Join-Path $PSScriptRoot 'Highlands-V41-Launch.png'),[Drawing.Imaging.ImageFormat]::Png)
$img.Dispose()
$font.Dispose()
$small.Dispose()
$brush.Dispose()
$note.Dispose()
$fmt.Dispose()
