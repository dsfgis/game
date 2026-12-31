# Reconstruct the poses sampled from the production rigs by studio-melon.spec.luau.
. (Join-Path $PSScriptRoot 'preview-render.ps1')
$assets=[xml](Get-Content -LiteralPath (Join-Path $PSScriptRoot 'PlantDuel-Highlands-V64.rbxlx') -Raw)
$sample=$assets.SelectSingleNode("//Item[Properties/string='DuelPlants']/Item[Properties/string='Pea']/Item[Properties/string='Head']")
$poses=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'studio-melon.v64.log')
if(!($poses -match '^MelonCheck PASS')){throw 'Run studio-melon.spec.luau first'}
$patch=@{}
foreach($row in (& fengari.cmd (Join-Path $PSScriptRoot 'melon.spec.lua') export)){
    $name,$surface=$row -split ' ',2
    $patch[$name]=$surface
}
function New-SampledPose([int]$Index){
    $root=$assets.CreateElement('Pose')
    $shapeCount=0
    foreach($line in $poses){
        if(!$line.StartsWith("MPOSE $Index ")){continue}
        $data=$line.Split(' ')
        $name=$data[3]
        if($Index -eq 6 -and $name -in 'FallSpot','DropShade','LandingSeed'){continue}
        if($Index -in 4,5 -and $name -match '^(Charge|Core|Edge|Mark|Cursor|Splash|LandingSeed|DropShade|FallSpot)'){continue}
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
            $name=$data[2]
            if(!$patch.ContainsKey($name)){throw "Missing surface $name"}
            $node.SetAttribute('matrix',($data[5..19] -join ' '))
            $node.SetAttribute('meshTint',$data[4])
            $node.InnerText=$patch[$name]
        }
        [void]$root.AppendChild($node)
    }
    if(!$root.ChildNodes.Count -or ($Index -ne 4 -and $shapeCount -lt 1)){throw "Missing mesh in pose $Index"}
    return ,$root
}
$img=[Drawing.Bitmap]::new(1318,1036)
$g=[Drawing.Graphics]::FromImage($img)
$g.Clear([Drawing.ColorTranslator]::FromHtml('#F7F8F0'))
$g.InterpolationMode='HighQualityBicubic'
$g.TextRenderingHint='AntiAliasGridFit'
$font=[Drawing.Font]::new('Microsoft YaHei',22,'Bold','Pixel')
$small=[Drawing.Font]::new('Microsoft YaHei',17,'Regular','Pixel')
$brush=[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#22442E'))
$note=[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#53645A'))
$fmt=[Drawing.StringFormat]::new()
$fmt.Alignment='Center'
$fmt.LineAlignment='Center'
$steps=@('整瓜待发','三片连投','命中爆汁 · 瓜片破碎','三轮完成 · 变形','单发大西瓜','爆浆 · 瓜汁减速')
$posesInOrder=@(1,2,5,3,6,4)
$g.DrawString('花园高地   /   V64   ·   西瓜投手',$font,$brush,[Drawing.PointF]::new(20,14))
$g.DrawString('正式工程姿势采样   ·   离线渲染',$small,$note,[Drawing.PointF]::new(1015,17))
for($i=0;$i -lt 6;$i++){
    $x0=16+430*($i%3)
    $y0=58+484*[int][math]::Floor($i/3)
    $index=$posesInOrder[$i]
    $root=New-SampledPose $index
    $view=if($index -eq 4){ [VillaView]::new($root,6,15,17,0,.78,0,35) }
        elseif($index -eq 3){ [VillaView]::new($root,8.9,7.81,6.2,0,1.73,0,35) }
        elseif($index -eq 5){ [VillaView]::new($root,15,13,7,0,.78,0,35) }
        elseif($index -eq 6){ [VillaView]::new($root,17.5,10.6,20.5,0,.4,0,35) }
        else{ [VillaView]::new($root,10.4,6.96,11.45,-.98,1.65,0,35) }
    $b=[Drawing.Bitmap]::new(1920,1080)
    $bits=$b.LockBits([Drawing.Rectangle]::new(0,0,1920,1080),'WriteOnly','Format32bppArgb')
    [Runtime.InteropServices.Marshal]::Copy($view.pixels,0,$bits.Scan0,$view.pixels.Length)
    $b.UnlockBits($bits)
    $g.DrawImage($b,[Drawing.Rectangle]::new($x0,$y0,422,422),420,0,1080,1080,[Drawing.GraphicsUnit]::Pixel)
    $b.Dispose()
    $g.DrawString($steps[$i],$font,$brush,[Drawing.PointF]::new(($x0+211),($y0+449)),$fmt)
}
$g.Dispose()
$img.Save((Join-Path $PSScriptRoot 'Highlands-V64-Melon.png'),[Drawing.Imaging.ImageFormat]::Png)
$img.Dispose()
$font.Dispose()
$small.Dispose()
$brush.Dispose()
$note.Dispose()
$fmt.Dispose()
