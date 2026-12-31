# Render a labelled contact sheet from the two versions' model review passes.
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$before=[Drawing.Image]::FromFile((Join-Path $PSScriptRoot 'V74-cast.png'))
$after=[Drawing.Image]::FromFile((Join-Path $PSScriptRoot 'V75-cast.png'))
$page=[Drawing.Bitmap]::new(1248,1296)
$graphics=[Drawing.Graphics]::FromImage($page)
$center=[Drawing.StringFormat]::new()
$center.Alignment='Center'
$center.LineAlignment='Center'
$font=[Drawing.Font]::new('Microsoft YaHei UI',19,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
$label=[Drawing.Font]::new('Segoe UI',17,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
$ink=[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#214836'))
$pale=[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#eff3e3'))
$paper=[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#fffef6'))
$gray=[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#62725e'))
try {
    $graphics.Clear([Drawing.ColorTranslator]::FromHtml('#e0e8d4'))
    $graphics.InterpolationMode='HighQualityBicubic'
    $graphics.TextRenderingHint='AntiAliasGridFit'
    $names='椰子炮','火灵草','寒冰射手','回旋镖射手','小喷菇','菜问','玉米投手','卷心菜投手'
    for($i=0;$i -lt 8;$i++){
        $x=16+($i%2)*616
        $y=16+[math]::Floor($i/2)*320
        $graphics.FillRectangle($paper,$x,$y,600,304)
        $graphics.DrawString($names[$i],$font,$ink,[Drawing.RectangleF]::new($x,$y+4,600,38),$center)
        $graphics.DrawString('V74',$label,$gray,[Drawing.RectangleF]::new($x+14,$y+4,64,38),$center)
        $graphics.FillRectangle($ink,$x+522,$y+8,64,30)
        $graphics.DrawString('V75',$label,$pale,[Drawing.RectangleF]::new($x+522,$y+4,64,38),$center)
        $graphics.FillRectangle($pale,$x+298,$y+42,4,244)
        $side=0
        foreach($img in $before,$after){
            $w=[int]($img.Width/4)
            $dest=[Drawing.Rectangle]::new($x+24+$side*298,$y+42,254,254)
            $rect=[Drawing.Rectangle]::new(($i%4)*$w,[math]::Floor($i/4)*$w,$w,$w)
            $graphics.DrawImage($img,$dest,$rect,[Drawing.GraphicsUnit]::Pixel)
            $side++
        }
    }
    $page.Save((Join-Path $PSScriptRoot 'V75-compare.png'),[Drawing.Imaging.ImageFormat]::Png)
} finally {
    foreach($o in $graphics,$before,$after,$center,$font,$label,$ink,$pale,$paper,$gray,$page){$o.Dispose()}
}
