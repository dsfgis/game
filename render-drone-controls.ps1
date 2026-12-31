# Offline preview of the button texts, colours and tick counts sampled from DuelHud.
param([string]$Atlas='.v99-tools/dials102')
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
function New-DialBrush([string]$Hex) {
    return [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml("#$Hex"))
}
$font=[Drawing.Font]::new('Microsoft YaHei UI',21,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
$small=[Drawing.Font]::new('Microsoft YaHei UI',16,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel)
$format=[Drawing.StringFormat]::new()
$format.Alignment='Center'
$format.LineAlignment='Center'
$path=[Drawing.Drawing2D.GraphicsPath]::new()
$path.AddArc(2,2,19,19,180,90)
$path.AddArc(244,2,19,19,270,90)
$path.AddArc(244,58,19,19,0,90)
$path.AddArc(2,58,19,19,90,90)
$path.CloseFigure()
$ink=New-DialBrush '203a38'
$deep=New-DialBrush '0d2522'
$cream=New-DialBrush 'f6f9dc'
$muted=New-DialBrush '446258'
$sheet=[Drawing.Bitmap]::new(266,80)
$g=[Drawing.Graphics]::FromImage($sheet)
$g.SmoothingMode='AntiAlias'
$g.TextRenderingHint='AntiAliasGridFit'
function Write-DialTile {
    $bits=$sheet.LockBits([Drawing.Rectangle]::new(0,0,266,80),'ReadOnly','Format32bppArgb')
    $bytes=[byte[]]::new($bits.Stride*80)
    [Runtime.InteropServices.Marshal]::Copy($bits.Scan0,$bytes,0,$bytes.Length)
    $sheet.UnlockBits($bits)
    $out.Write($bytes,0,$bytes.Length)
}
$out=[IO.File]::Create((Join-Path $PSScriptRoot "$Atlas.bgra"))
try {
    foreach ($row in [IO.File]::ReadAllLines((Join-Path $PSScriptRoot "$Atlas.txt"))){
        $id,$x,$title,$hint,$color,$fg,$ticks=$row.Split('|')
        $tint=New-DialBrush $color
        if($id -eq 'Billboard'){
            $g.Clear([Drawing.Color]::Transparent)
            $clock=$title.StartsWith('❄')
            $curve=[Drawing.Drawing2D.GraphicsPath]::new()
            $stroke=[Drawing.Pen]::new($deep,4)
            $stroke.LineJoin='Round'
            if ($clock) {
                $title=$title.Substring(1).Trim()
                $edge=[Drawing.Pen]::new($tint,2)
                $g.TranslateTransform(113,40)
                for ($i=0;$i -lt 3;$i++){
                    $g.DrawLine($stroke,-7,0,7,0)
                    $g.RotateTransform(60)
                }
                for ($i=0;$i -lt 3;$i++){
                    $g.DrawLine($edge,-7,0,7,0)
                    $g.RotateTransform(60)
                }
                $g.ResetTransform()
                $edge.Dispose()
            }
            $center=if ($clock) {142} else {133}
            $curve.AddString($title,$font.FontFamily,1,[single]$x,[Drawing.PointF]::new($center,40),$format)
            $g.DrawPath($stroke,$curve)
            $g.FillPath($tint,$curve)
            $stroke.Dispose()
            $curve.Dispose()
            $tint.Dispose()
            Write-DialTile
            continue
        }
        $face=New-DialBrush $fg
        $pen=[Drawing.Pen]::new($tint,2)
        $g.Clear([Drawing.Color]::Transparent)
        $g.FillPath($ink,$path)
        $g.DrawPath($pen,$path)
        $g.FillEllipse($deep,10,7,63,63)
        for($i=0;$i -lt 12;$i++){
            $g.TranslateTransform(41.5,38.5)
            $g.RotateTransform($i*30)
            $fill=if($i -lt [int]$ticks){$tint}else{$muted}
            $g.FillEllipse($fill,-4,-30,9,4)
            $g.ResetTransform()
        }
        $pen.Width=5
        $pen.StartCap='Round'
        $pen.EndCap='Round'
        if ($id -eq 'EmberSerpent'){
            $g.DrawArc($pen,24,21,35,35,-27,274)
            $g.FillEllipse($tint,27,16,15,12)
            $g.FillEllipse($deep,36,19,4,4)
            $g.FillEllipse($tint,36,33,13,13)
            $g.FillEllipse($cream,38,35,6,6)
        } elseif ($id -eq 'MelonRain'){
            $red=New-DialBrush 'f7595e'
            $g.DrawLine($pen,36,39,48,22)
            $g.DrawLine($pen,43,45,56,28)
            $g.FillEllipse($tint,22,27,31,31)
            $g.FillEllipse($cream,24,29,27,27)
            $g.FillEllipse($red,27,32,21,21)
            $g.FillEllipse($deep,36,35,3,5)
            $g.FillEllipse($deep,31,42,3,5)
            $g.FillEllipse($deep,41,42,3,5)
            $red.Dispose()
        } elseif ($id -eq 'Drone_flight'){
            foreach($y in 25,39){
                $g.DrawLine($pen,28,($y+10),42,$y)
                $g.DrawLine($pen,42,$y,55,($y+10))
            }
        } elseif ($id -eq 'Drone_ice'){
            for ($i=0;$i -lt 3;$i++){
                $g.TranslateTransform(41.5,38.5)
                $g.RotateTransform(60*$i)
                $g.DrawLine($pen,-17,0,17,0)
                $g.ResetTransform()
            }
            $g.FillEllipse($cream,36,33,11,11)
        } elseif ($id -eq 'Drone_blast'){
            $g.DrawLine($pen,44,34,54,22)
            $g.FillEllipse($tint,25,27,29,29)
            $g.FillEllipse($cream,32,32,7,7)
        } else {
            $g.FillEllipse($tint,33,18,17,17)
            $g.FillEllipse($cream,23,37,17,17)
            $g.FillEllipse($tint,43,37,17,17)
        }
        $g.DrawString($title,$font,$face,[Drawing.PointF]::new(166,24),$format)
        $g.DrawString($hint,$small,$cream,[Drawing.PointF]::new(166,53),$format)
        $pen.Dispose()
        $face.Dispose()
        $tint.Dispose()
        Write-DialTile
    }
} finally {
    $out.Dispose()
    foreach ($item in $g,$sheet,$font,$small,$path,$format,$ink,$deep,$cream,$muted){$item.Dispose()}
}
