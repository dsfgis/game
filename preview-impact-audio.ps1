# Audition the local recordings in the order returned by the client harness.
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try { $layers=& fengari.cmd court-view.spec.lua --juice-mix } finally { Pop-Location }
if($LASTEXITCODE -or $layers.Count -ne 17){throw "Expected four contact sequences"}
$rate=44100
$mix=[double[]]::new($rate*4.5)
$counts=@(0,0,0,0)
foreach($row in $layers){
    $sample,$frame,$id,$volume,$pitch=$row -split '\s+'
    if($id -notin 'hit','peaTick','wallPea','wallNut','brushNut','crack'){throw "Invalid cue $id"}
    $folder=if($id -eq 'crack'){'Audio-V45'}else{'Audio-V41'}
    $clip=[IO.File]::ReadAllBytes((Join-Path $PSScriptRoot "$folder/$id.wav"))
    if([BitConverter]::ToInt32($clip,24) -ne $rate -or [BitConverter]::ToInt16($clip,34) -ne 16 -or
        [BitConverter]::ToInt16($clip,22) -ne 1 -or [BitConverter]::ToInt32($clip,40) -ne $clip.Length-44){throw "Unexpected format of $id"}
    $counts[([int]$sample-1)]++
    $offset=[int](.15*$rate+([int]$sample-1)*$rate+([int]$frame)*($rate/60))
    $pitch=[double]$pitch
    $volume=[double]$volume
    for($n=0;$n*$pitch -lt ($clip.Length-44)/2-1;$n++){
        $u=$n*$pitch
        $j=[int][Math]::Floor($u)
        $a=[BitConverter]::ToInt16($clip,44+2*$j)
        $b=[BitConverter]::ToInt16($clip,46+2*$j)
        $mix[$offset+$n]+=$volume*($a+($b-$a)*($u-$j))
    }
}
if(($counts -join ',') -ne '1,4,4,8'){throw 'Cue sequence changed'}
$summary=$mix | Measure-Object -Minimum -Maximum
$peak=[Math]::Max(-$summary.Minimum,$summary.Maximum)
if($peak -lt 100 -or $peak -gt 32767){throw 'Silent or clipped preview'}
$path=Join-Path $PSScriptRoot 'Highlands-V52-Impacts.wav'
$writer=[IO.BinaryWriter]::new([IO.File]::Create($path))
try{
    $writer.Write([Text.Encoding]::ASCII.GetBytes("RIFF"))
    $writer.Write([int](36+2*$mix.Length))
    $writer.Write([Text.Encoding]::ASCII.GetBytes("WAVEfmt "))
    $writer.Write([int]16)
    $writer.Write([short]1)
    $writer.Write([short]1)
    $writer.Write([int]$rate)
    $writer.Write([int](2*$rate))
    $writer.Write([short]2)
    $writer.Write([short]16)
    $writer.Write([Text.Encoding]::ASCII.GetBytes("data"))
    $writer.Write([int](2*$mix.Length))
    foreach($v in $mix){$writer.Write([int16]$v)}
}finally{$writer.Dispose()}
Write-Output "PASS $path 4.5 s, 44100 Hz, 4 examples, 17 layers, peak $([Math]::Round($peak/32768,3))"
