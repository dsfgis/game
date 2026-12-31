$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try{
$ff=Join-Path $PWD '.v76-tools\node_modules\@ffmpeg-installer\win32-x64\ffmpeg.exe'
foreach($n in 'FirePea-V194.mp4','FirePea-Compare-V194.mp4','FirePea-Slow-V194.mp4','FirePea-Ricochet-V194.mp4','FirePea-Impact-V194.wav','FirePea-Impact-V194.mp3'){
  if(!(Test-Path -LiteralPath $n)){throw "Missing $n"}
  $info=& $ff -hide_banner -nostdin -v info -i $n -f null - 2>&1
  if($LASTEXITCODE -or ($info -match 'Invalid data|Error while decoding')){throw "Decode failed $n"}
  $d=($info | ForEach-Object { "$_" } | Where-Object {$_ -match 'Duration: ' } | Select-Object -First 1) -replace '^\s+',''
  if($n -eq 'FirePea-Slow-V194.mp4'){
    if($info -match 'Stream #.*: Audio:'){throw 'Slow cut should be silent'}
  }elseif(!($info -match 'Stream #.*: Audio:')){throw "Missing audio $n"}
  if($n.EndsWith('.mp4') -and !($info -match 'Video: h264')){throw "No frames in $n"}
  "PASS $n $d"
}
}finally{Pop-Location}
