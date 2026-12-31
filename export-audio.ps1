$ErrorActionPreference='Stop'
$ids='fire','hit','leaf','nut','clash','brushPea','wallPea','brushDouble','wallDouble','brushNut','wallNut','freeze','burn','blueBurn','peaTick','roll','thunder'
Push-Location $PSScriptRoot
try { $lines=& fengari.cmd audio.spec.lua export } finally { Pop-Location }
if($LASTEXITCODE -or $lines.Count -ne $ids.Count){throw "Invalid cue bank"}
$dir=Join-Path $PSScriptRoot 'Audio-V41'
[void][IO.Directory]::CreateDirectory($dir)
function Write-Cue([string]$id,[byte[]]$pcm){
    $writer=[IO.BinaryWriter]::new([IO.File]::Create((Join-Path $dir "$id.wav")))
    try{
        $writer.Write([Text.Encoding]::ASCII.GetBytes("RIFF"))
        $writer.Write([int](36+$pcm.Length))
        $writer.Write([Text.Encoding]::ASCII.GetBytes("WAVEfmt "))
        $writer.Write([int]16)
        $writer.Write([short]1)
        $writer.Write([short]1)
        $writer.Write([int]44100)
        $writer.Write([int]88200)
        $writer.Write([short]2)
        $writer.Write([short]16)
        $writer.Write([Text.Encoding]::ASCII.GetBytes("data"))
        $writer.Write([int]$pcm.Length)
        $writer.Write($pcm)
    }finally{$writer.Dispose()}
}
$bank=@{}
foreach($line in $lines){
    $id,$hex=$line.Split(' ')
    if ($id -notin $ids -or $bank.ContainsKey($id)){throw "Invalid cue name"}
    $bytes=[Convert]::FromHexString($hex)
    for($i=0;$i -lt $bytes.Length;$i+=2){$temp=$bytes[$i];$bytes[$i]=$bytes[$i+1];$bytes[$i+1]=$temp}
    $bank[$id]=$bytes
    Write-Cue $id $bytes
}
function Write-Sequence([string]$FileName,[string[]]$Cues,[double]$Gap) {
    $mix=[IO.MemoryStream]::new()
    try {
        foreach($name in $Cues) {
            $data=$bank[$name]
            if($name.StartsWith('brush')) {
                # Example graze at about a quarter of full normal speed.
                $data=$data.Clone()
                for($i=0;$i -lt $data.Length;$i+=2) {
                    $scaled=[int16]([BitConverter]::ToInt16($data,$i)*.64)
                    [BitConverter]::GetBytes($scaled).CopyTo($data,$i)
                }
            }
            $mix.Write($data)
            $seconds=if($FileName -eq 'walls' -and $name.StartsWith('wall')){.6}else{$Gap}
            $mix.Write([byte[]]::new([int](44100*$seconds)*2))
        }
        Write-Cue $FileName $mix.ToArray()
    } finally { $mix.Dispose() }
}
# Keep the reference files at their native PCM levels. The two listening
# sequences below use the same gain, speed and gap as a hit on a shooter.
$levels=@{freeze=1.50;burn=.46;blueBurn=.52}
foreach($name in 'elements','pairs'){
    $mix=[IO.MemoryStream]::new()
    try{
        foreach($id in 'freeze','burn','blueBurn'){
            $data=$bank[$id]
            $tap=$bank['peaTick']
            $offset=2*5880
            for($i=0;$i -lt $data.Length;$i+=2){
                $v=[BitConverter]::ToInt16($data,$i)*$levels[$id]*.96
                if($name -eq 'pairs' -and $i -ge $offset -and $i -lt $offset+$tap.Length){
                    $v+=[BitConverter]::ToInt16($tap,$i-$offset)*.96
                }
                $mix.Write([BitConverter]::GetBytes([int16]$v))
            }
            $mix.Write([byte[]]::new(28224))
        }
        Write-Cue $name $mix.ToArray()
    }finally{$mix.Dispose()}
}
Write-Sequence bowling @('roll','nut','wallNut','brushNut','clash') .12
Write-Sequence walls @('brushPea','wallPea','brushDouble','wallDouble','brushNut','wallNut') .35
Write-Sequence collisions @('leaf','nut','clash','wallPea','wallDouble','wallNut') .26
Write-Sequence preview @('fire','hit','fire','fire','hit','hit','leaf','nut','clash','wallPea','wallDouble','wallNut') .18
Write-Output "Exported $($bank.Count) cues plus six listening previews to $dir"
