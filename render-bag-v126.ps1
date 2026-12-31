# Reconstruct the Studio layout with local font metrics and the sampled plant portraits.
param([string]$Sample)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$log=Get-Content -Encoding utf8 -LiteralPath $Sample
$filename=if($Sample.EndsWith('.v127.log')){'V127-Backpack.png'}else{'V126-Backpack.png'}
if($Sample.EndsWith('.v128.log')){$filename=if($Sample.Contains('helmet')){'V128-Helmet.png'}else{'V128-Cap.png'}}
if($Sample.EndsWith('.v129.log')){$filename=if($Sample.Contains('helmet')){'V129-Helmet.png'}else{'V129-Cap.png'}}
$stream=[Console]::OpenStandardInput()
$img=[Drawing.Bitmap]::new(2304,1400)
$g=[Drawing.Graphics]::FromImage($img)
$g.Clear([Drawing.ColorTranslator]::FromHtml('#1D4436'))
$g.SmoothingMode='AntiAlias'
$g.TextRenderingHint='AntiAliasGridFit'
function New-LayerBrush([string]$Hex,[double]$Opacity=1) {
    $c=[Drawing.ColorTranslator]::FromHtml("#$Hex")
    return [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb([int](255*$Opacity),$c))
}
foreach($line in $log){
    if(!$line.StartsWith('CASE126|')) {continue}
    $r=$line.Split('|')
    $x,$y,$w,$h=[single]$r[2],[single]$r[3],[single]$r[4],[single]$r[5]
    if($w -lt .1 -or $h -lt .1){continue}
    $g.ResetTransform()
    $g.ScaleTransform(2,2)
    $g.TranslateTransform(6,6)
    if($r[1] -eq 'Petal' -and $w -gt 300){
        $g.SetClip([Drawing.RectangleF]::new(512,237,610,84))
    }
    $g.TranslateTransform($x+.5*$w,$y+.5*$h)
    $g.RotateTransform([single]$r[9])
    $g.TranslateTransform(-.5*$w,-.5*$h)
    if([double]$r[7] -lt 1){
        $brush=New-LayerBrush $r[6] (1-[double]$r[7])
        if($r[15]){
            $colors=$r[15].Split(',')
            $brush.Dispose()
            $brush=[Drawing.Drawing2D.LinearGradientBrush]::new([Drawing.RectangleF]::new(-.2,-.2,($w+.4),($h+.4)),[Drawing.ColorTranslator]::FromHtml('#'+$colors[0]),[Drawing.ColorTranslator]::FromHtml('#'+$colors[-1]),[single]$r[16])
            if($colors.Length -gt 2){
                $gradient=[Drawing.Drawing2D.ColorBlend]::new($colors.Length)
                $gradient.Colors=[Drawing.Color[]]@($colors|ForEach-Object {[Drawing.ColorTranslator]::FromHtml('#'+$_)})
                $gradient.Positions=[single[]]@(0..($colors.Length-1)|ForEach-Object {$_/($colors.Length-1)})
                $brush.InterpolationColors=$gradient
            }
        }
        $d=[Math]::Min([double][Math]::Min($w,$h),2*[double]$r[8])
        $p=[Drawing.Drawing2D.GraphicsPath]::new()
        if($d -lt 1){$p.AddRectangle([Drawing.RectangleF]::new(0,0,$w,$h))}
        else{
            $p.AddArc([Drawing.RectangleF]::new(0,0,$d,$d),180,90)
            $p.AddArc([Drawing.RectangleF]::new(($w-$d),0,$d,$d),270,90)
            $p.AddArc([Drawing.RectangleF]::new(($w-$d),($h-$d),$d,$d),0,90)
            $p.AddArc([Drawing.RectangleF]::new(0,($h-$d),$d,$d),90,90)
            $p.CloseFigure()
        }
        $g.FillPath($brush,$p)
        if($r[10] -ne '-'){
            $pen=[Drawing.Pen]::new([Drawing.ColorTranslator]::FromHtml('#'+$r[10]),[single]$r[11])
            $g.DrawPath($pen,$p)
            $pen.Dispose()
        }
        $p.Dispose()
        $brush.Dispose()
    }
    $g.ResetClip()
    if($r[1].StartsWith('View_')){
        $width=[int]$w*2
        $height=[int]$h*2
        $portrait=[Drawing.Bitmap]::new($width,$height)
        $data=$portrait.LockBits([Drawing.Rectangle]::new(0,0,$width,$height),'WriteOnly','Format32bppArgb')
        $buffer=[byte[]]::new($height*$data.Stride)
        $stream.ReadExactly($buffer,0,$buffer.Length)
        [Runtime.InteropServices.Marshal]::Copy($buffer,0,$data.Scan0,$buffer.Length)
        $portrait.UnlockBits($data)
        $g.DrawImage($portrait,[Drawing.RectangleF]::new(0,0,$w,$h))
        $portrait.Dispose()
    }
    $msg=$r[17]
    if(!$msg){continue}
    $left=0
    $span=$w
    $fs=[math]::Min([double]$r[13],$h*.77)
    # Recent captures include the Studio line width and height, in design pixels.
    if($r.Length -ge 20 -and [double]$r[18] -gt 0){
        $probe=[Drawing.Font]::new('Microsoft YaHei UI',32,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
        $size=$g.MeasureString($msg,$probe,1000,[Drawing.StringFormat]::GenericTypographic)
        $probe.Dispose()
        $fs=[math]::Min(([double]$r[19]*.98),([double]$r[18]*32/$size.Width))
        # Numeral widths vary in Gotham. Preserve the common measured cap height.
        if($r[1] -eq 'Numeral'){$fs=[double]$r[19]*.89}
    }
    do {
        $font=[Drawing.Font]::new('Microsoft YaHei UI',[single]$fs,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
        if($fs -le 7 -or $g.MeasureString($msg,$font).Width -le $span){break}
        $font.Dispose()
        $fs-=.5
    } while ($true)
    $fmt=[Drawing.StringFormat]::new()
    $fmt.Alignment=@{Left='Near';Center='Center';Right='Far'}[$r[14]]
    $fmt.LineAlignment='Center'
    $fmt.FormatFlags='NoWrap,NoClip'
    $brush=New-LayerBrush $r[12]
    if($r[10] -ne '-'){
        $edge=New-LayerBrush $r[10]
        for($i=0;$i -lt 8;$i++){
            $a=$i*[math]::PI/4
            $dx=[math]::Cos($a)*[double]$r[11]
            $dy=[math]::Sin($a)*[double]$r[11]
            $g.DrawString($msg,$font,$edge,[Drawing.RectangleF]::new($dx,$dy,$span,$h),$fmt)
        }
        $edge.Dispose()
    }
    $g.DrawString($msg,$font,$brush,[Drawing.RectangleF]::new($left,0,$span,$h),$fmt)
    $brush.Dispose()
    $fmt.Dispose()
    $font.Dispose()
}
$g.Dispose()
$preview=[Drawing.Bitmap]::new(1152,700)
$output=[Drawing.Graphics]::FromImage($preview)
$output.InterpolationMode='HighQualityBicubic'
$output.DrawImage($img,0,0,1152,700)
$output.Dispose()
$preview.Save((Join-Path $PSScriptRoot $filename),[Drawing.Imaging.ImageFormat]::Png)
$img.Dispose()
$preview.Dispose()
Write-Output "PASS $filename"
