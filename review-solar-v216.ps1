# Remux the fixed-route V214 scene. V216 changes only the two catalogue entries and the sound bank.
param([string]$Capture='work/FirePea216/studio-frames.log')
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
$prior=$env:SOLAR_CAPTURE
try{
    node verify-capture-v216.cjs | Tee-Object work/FirePea216/capture-check.log
    if($LASTEXITCODE){throw 'Studio event check'}
    $env:SOLAR_CAPTURE=$Capture
    node solar-sfx-v216.cjs --verify
    if($LASTEXITCODE){throw 'source verification'}
    foreach($mode in '--listen','--combo','--hold','--video'){
        node mix-solar-v216.cjs $mode
        if($LASTEXITCODE){throw "Mix failed $mode"}
    }
    node check-impact-v216.cjs | Tee-Object work/FirePea216/levels.log
    if($LASTEXITCODE){throw 'impact'}
    node verify-fire-v216.cjs | Tee-Object work/FirePea216/timing.log
    if($LASTEXITCODE){throw 'bank timing'}
    $ff='.\.v76-tools\node_modules\@ffmpeg-installer\win32-x64\ffmpeg.exe'
    & $ff -hide_banner -i FirePea-V216.mp4 -f null - 2>&1 | ForEach-Object{$_.ToString()} | Set-Content work/FirePea216/decode.log -Encoding utf8
    if($LASTEXITCODE){throw 'decode'}
}finally{
    $env:SOLAR_CAPTURE=$prior
    Pop-Location
}
