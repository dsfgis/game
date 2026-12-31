# Offline review. Requires the archived V210 actor transforms, game toolchain and the V213 bank.
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
$oldSrc,$oldCapture=$env:SOLAR_SRC,$env:SOLAR_CAPTURE
try {
    $env:SOLAR_SRC='src/'
    node solar-replay-v213.cjs
    if($LASTEXITCODE){throw 'offline replay'}
    $ErrorActionPreference='Stop'
    $env:SOLAR_SRC='src/'
    $env:SOLAR_CAPTURE='work/FirePea213/offline.log'
    node preview-solar-v213.cjs --proof --movie
    if($LASTEXITCODE){throw 'mesh'}
    node preview-solar-v213.cjs --pyre
    if($LASTEXITCODE){throw 'pyre'}
    node mix-solar-v213.cjs
    if($LASTEXITCODE){throw 'mix'}
    node mix-solar-v213.cjs --listen
    if($LASTEXITCODE){throw 'sound take'}
    node mix-solar-v213.cjs --combo
    if($LASTEXITCODE){throw 'sound take'}
    node check-impact-v213.cjs |Tee-Object -FilePath work\FirePea213\levels.log
    if($LASTEXITCODE){throw 'levels'}
    $ff='.\.v76-tools\node_modules\@ffmpeg-installer\win32-x64\ffmpeg.exe'
    & $ff -hide_banner -loglevel error -y -i 'FirePea-V213.mp4' -i 'FirePea-Finale-V213.mp4' -filter_complex '[0:v]scale=960:640,setsar=1,fps=30[v0];[1:v]scale=960:640,setsar=1,fps=30[v1];[0:a]aresample=44100,atrim=duration=12.2,asetpts=PTS-STARTPTS[a0];[1:a]aresample=44100,atrim=duration=2.1666667,asetpts=PTS-STARTPTS[a1];[v0][a0][v1][a1]concat=n=2:v=1:a=1[v][a]' -map '[v]' -map '[a]' -c:v libx264 -preset fast -crf 15 -pix_fmt yuv420p -c:a aac -b:a 164k -movflags +faststart FirePea-Showcase-V213.mp4
    if($LASTEXITCODE){throw 'ffmpeg'}
    & $ff -hide_banner -loglevel error -y -i 'work/FirePea213/cuts.png' -vf 'scale=1188:-1' -frames:v 1 'FirePea-Combat-V213.png'
    if($LASTEXITCODE){throw 'sheet'}
    $ErrorActionPreference='Stop'
    $ff='.\.v76-tools\node_modules\@ffmpeg-installer\win32-x64\ffmpeg.exe'
    & $ff -v error -y -i FirePea-Charge-V210.wav -i FirePea-Charge-V213.wav -filter_complex '[0:a]atrim=start=7.84:end=12.2,asetpts=PTS-STARTPTS,apad=pad_len=26460[o];[1:a]atrim=start=7.84:end=12.2,asetpts=PTS-STARTPTS[n];[o][n]concat=n=2:v=0:a=1[a]' -map '[a]' -ar 44100 -ac 1 FirePea-Compare-V213.wav
    if($LASTEXITCODE){throw 'compare'}
    node mix-solar-v213.cjs --hold
    if($LASTEXITCODE){throw 'hold'}
    & $ff -hide_banner -i FirePea-Showcase-V213.mp4 -f null - 2>&1|ForEach-Object{$_.ToString()}|Set-Content work/FirePea213/decode.log -Encoding utf8
    if($LASTEXITCODE){throw 'decode'}
    Get-Content work/FirePea213/decode.log|Select-String 'Duration|frame=.*Lsize='
    
    node verify-fire-v213.cjs | Tee-Object work\FirePea213\timing.log
    if($LASTEXITCODE){throw 'timing check'}
}finally{
    $env:SOLAR_SRC,$env:SOLAR_CAPTURE=$oldSrc,$oldCapture
    Pop-Location
}
