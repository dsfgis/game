# Five staggered impulses excite a dry shell and a short hollow body.
$ErrorActionPreference='Stop'
$dir=Join-Path $PSScriptRoot 'Audio-V45'
[void][IO.Directory]::CreateDirectory($dir)
$rate=44100
$frames=[int]($rate*.32)
$r=[Random]::new(45)
$samples=[double[]]::new($frames)
$scale=0
foreach($onset in 0,.014,.036,.069,.114){
    $base=[int]($rate*$onset)
    $gain=[Math]::Exp(-13*$onset)
    $tone=1350+2250*$r.NextDouble()
    $previous=0
    for($i=$base;$i -lt $frames;$i++){
        $t=($i-$base)/$rate
        $a=2*[Math]::PI*$t
        $noise=2*$r.NextDouble()-1
        $attack=[Math]::Min(1,$t*5000)
        $snap=($noise-.61*$previous)*[Math]::Exp(-260*$t)
        $body=.31*[Math]::Sin($a*($tone-$t*4800))*[Math]::Exp(-155*$t)
        $body+=(.23*[Math]::Sin($a*864)+.16*[Math]::Sin($a*522))*[Math]::Exp(-61*$t)
        $samples[$i]+=$gain*$attack*($body+$snap)
        $previous=$noise
        $scale=[Math]::Max($scale,[Math]::Abs($samples[$i]))
    }
}
$file=Join-Path $dir 'crack.wav'
$writer=[IO.BinaryWriter]::new([IO.File]::Create($file))
try{
    $writer.Write([Text.Encoding]::ASCII.GetBytes('RIFF'))
    $writer.Write([int](36+2*$frames))
    $writer.Write([Text.Encoding]::ASCII.GetBytes('WAVEfmt '))
    $writer.Write([int]16)
    $writer.Write([int16]1)
    $writer.Write([int16]1)
    $writer.Write([int]$rate)
    $writer.Write([int](2*$rate))
    $writer.Write([int16]2)
    $writer.Write([int16]16)
    $writer.Write([Text.Encoding]::ASCII.GetBytes('data'))
    $writer.Write([int](2*$frames))
    foreach($v in $samples){$writer.Write([int16](28500*$v/$scale))}
}finally{$writer.Dispose()}
Write-Output $file
