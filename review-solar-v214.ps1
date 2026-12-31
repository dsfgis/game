# Offline review. Requires the archived V210 actor transforms, game toolchain and the V214 bank.
param([switch]$Studio)
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
$oldSrc,$oldCapture=$env:SOLAR_SRC,$env:SOLAR_CAPTURE
try {
    $env:SOLAR_SRC='src/'
    node solar-replay-v214.cjs
    if($LASTEXITCODE){throw 'offline replay'}
    $ErrorActionPreference='Stop'
    $env:SOLAR_SRC='src/'
    $env:SOLAR_CAPTURE='work/FirePea214/offline.log'
    if($Studio){
        node verify-capture-v214.cjs | Tee-Object -FilePath work\FirePea214\capture-check.log
        if($LASTEXITCODE){throw 'Studio capture incomplete'}
        $env:SOLAR_CAPTURE='work/FirePea214/studio-frames.log'
    }
    node preview-solar-v214.cjs --proof --movie
    if($LASTEXITCODE){throw 'mesh'}
    node preview-solar-v214.cjs --pyre
    if($LASTEXITCODE){throw 'pyre'}
    node mix-solar-v214.cjs
    if($LASTEXITCODE){throw 'mix'}
    node mix-solar-v214.cjs --listen
    if($LASTEXITCODE){throw 'sound take'}
    node mix-solar-v214.cjs --combo
    if($LASTEXITCODE){throw 'sound take'}
    node check-impact-v214.cjs |Tee-Object -FilePath work\FirePea214\levels.log
    if($LASTEXITCODE){throw 'levels'}
    $ff='.\.v76-tools\node_modules\@ffmpeg-installer\win32-x64\ffmpeg.exe'
    & $ff -hide_banner -loglevel error -y -i 'FirePea-V214.mp4' -i 'FirePea-Finale-V214.mp4' -filter_complex '[0:v]scale=960:640,setsar=1,fps=30[v0];[1:v]scale=960:640,setsar=1,fps=30[v1];[0:a]aresample=44100,atrim=duration=12.2,asetpts=PTS-STARTPTS[a0];[1:a]aresample=44100,atrim=duration=2.1666667,asetpts=PTS-STARTPTS[a1];[v0][a0][v1][a1]concat=n=2:v=1:a=1[v][a]' -map '[v]' -map '[a]' -c:v libx264 -preset fast -crf 15 -pix_fmt yuv420p -c:a aac -b:a 164k -movflags +faststart FirePea-Showcase-V214.mp4
    if($LASTEXITCODE){throw 'ffmpeg'}
    & $ff -hide_banner -loglevel error -y -i 'work/FirePea214/cuts.png' -vf 'scale=1188:-1' -frames:v 1 'FirePea-Combat-V214.png'
    if($LASTEXITCODE){throw 'sheet'}
    $ErrorActionPreference='Stop'
    $ff='.\.v76-tools\node_modules\@ffmpeg-installer\win32-x64\ffmpeg.exe'
    & $ff -v error -y -i FirePea-Charge-V213.wav -i FirePea-Charge-V214.wav -filter_complex '[0:a]atrim=start=7.84:end=12.2,asetpts=PTS-STARTPTS,apad=pad_len=26460[o];[1:a]atrim=start=7.84:end=12.2,asetpts=PTS-STARTPTS[n];[o][n]concat=n=2:v=0:a=1[a]' -map '[a]' -ar 44100 -ac 1 FirePea-Compare-V214.wav
    if($LASTEXITCODE){throw 'compare'}
    node mix-solar-v214.cjs --hold
    if($LASTEXITCODE){throw 'hold'}
    & $ff -hide_banner -i FirePea-Showcase-V214.mp4 -f null - 2>&1|ForEach-Object{$_.ToString()}|Set-Content work/FirePea214/decode.log -Encoding utf8
    if($LASTEXITCODE){throw 'decode'}
    Get-Content work/FirePea214/decode.log|Select-String 'Duration|frame=.*Lsize='
    
    node verify-fire-v214.cjs | Tee-Object work\FirePea214\timing.log
    if($LASTEXITCODE){throw 'timing check'}
}finally{
    $env:SOLAR_SRC,$env:SOLAR_CAPTURE=$oldSrc,$oldCapture
    Pop-Location
}
