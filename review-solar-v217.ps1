$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
$old=$env:SOLAR_CAPTURE
try {
    $out='work/FirePea217'
    node verify-capture-v217.cjs |Tee-Object "$out/capture-check.log"
    if($LASTEXITCODE){throw 'Unexpected capture'}
    $env:SOLAR_CAPTURE="$out/studio-frames.log"
    node preview-solar-v217.cjs --proof --movie
    if($LASTEXITCODE){throw 'Render failed'}
    node mix-solar-v217.cjs |Tee-Object "$out/mix.log"
    if($LASTEXITCODE){throw 'Audio mix failed'}
    node mix-solar-v217.cjs --listen
    if($LASTEXITCODE){throw 'Audio review failed'}
    & '.\.v76-tools\node_modules\@ffmpeg-installer\win32-x64\ffmpeg.exe' -hide_banner -i FirePea-V217.mp4 -f null - 2>&1 | Set-Content -Encoding utf8 "$out/decode.log"
    if($LASTEXITCODE){throw 'Decode failed'}
    Write-Output 'PASS video and sound'
}finally{
    $env:SOLAR_CAPTURE=$old
    Pop-Location
}
