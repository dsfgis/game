# Rasterize the GUI tree collected by the Studio layout test into a BGRA buffer.
param([string]$Sample)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$log=Get-Content -Encoding utf8 -LiteralPath $Sample
$lens=($log|Where-Object {$_ -match '^LENS121 '}) -split ' '
$width=[int]$lens[1]
$height=[int]$lens[2]
$img=[Drawing.Bitmap]::new($width,$height)
$g=[Drawing.Graphics]::FromImage($img)
$g.SmoothingMode='AntiAlias'
$g.TextRenderingHint='AntiAliasGridFit'
function New-LayerBrush([string]$Hex,[double]$Opacity=1) {
    $c=[Drawing.ColorTranslator]::FromHtml("#$Hex")
    return [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb([int](255*$Opacity),$c))
}
foreach($line in $log){
    if(!$line.StartsWith('WIDGET121|')) {continue}
    $r=$line.Split('|')
    $x,$y,$w,$h=[single]$r[2],[single]$r[3],[single]$r[4],[single]$r[5]
    if($w -lt .1 -or $h -lt .1){continue}
    $g.ResetTransform()
    $g.TranslateTransform($x+.5*$w,$y+.5*$h)
    $g.RotateTransform([single]$r[9])
    $g.TranslateTransform(-.5*$w,-.5*$h)
    if([double]$r[7] -lt 1){
        $brush=New-LayerBrush $r[6] (1-[double]$r[7])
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
    if($r[1] -eq 'View_Husk'){
        # A small coconut swatch stands in for the live portrait viewport.
        $g.FillEllipse((New-LayerBrush '9e5022'),3,5,31,32)
        $g.FillEllipse((New-LayerBrush 'df8b37'),7,6,33,28)
        $g.FillEllipse((New-LayerBrush 'ffda8a'),19,9,21,23)
        $g.FillEllipse((New-LayerBrush '452014'),22,11,16,19)
        $g.FillEllipse((New-LayerBrush '5eaf55'),4,29,23,8)
    }
    $msg=$r[17]
    if(!$msg){continue}
    $left=$w*[double]$r[15]
    $span=$w-$left-$w*[double]$r[16]
    $fs=[math]::Min([double]$r[13],$h*.77)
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
    $g.DrawString($msg,$font,$brush,[Drawing.RectangleF]::new($left,0,$span,$h),$fmt)
    $brush.Dispose()
    $fmt.Dispose()
    $font.Dispose()
}
$g.Dispose()
$bits=$img.LockBits([Drawing.Rectangle]::new(0,0,$width,$height),'ReadOnly','Format32bppArgb')
$buffer=[byte[]]::new($height*$bits.Stride)
[Runtime.InteropServices.Marshal]::Copy($bits.Scan0,$buffer,0,$buffer.Length)
$img.UnlockBits($bits)
$img.Dispose()
[Console]::OpenStandardOutput().Write($buffer,0,$buffer.Length)
