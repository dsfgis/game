# The V217 battle camera is identical. Remux the uncompressed local sound review,
# using the actual V219 cue list and the previously rendered silent camera.
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
$before=$env:SOLAR_CAPTURE
try{
    $d='work/FirePea219'
    node solar-replay-v219.cjs |Tee-Object "$d/replay.log"
    if($LASTEXITCODE){throw 'Replay mismatch'}
    node verify-capture-v219.cjs |Tee-Object "$d/capture-check.log"
    if($LASTEXITCODE){throw 'Studio cue mismatch'}
    node check-solar-scars-v219.cjs |Tee-Object "$d/marks.log"
    if($LASTEXITCODE){throw 'Missing mark'}
    $env:SOLAR_CAPTURE="$d/studio-frames.log"
    node mix-solar-v219.cjs --listen |Tee-Object "$d/review.log"
    if($LASTEXITCODE){throw 'Audio render failed'}
    node mix-solar-v219.cjs |Tee-Object "$d/movie.log"
    if($LASTEXITCODE){throw 'Video render failed'}
    node verify-fire-v219.cjs |Tee-Object "$d/timing.log"
    if($LASTEXITCODE){throw 'Timing mismatch'}
    node check-impact-v219.cjs |Tee-Object "$d/levels.log"
    if($LASTEXITCODE){throw 'Headroom mismatch'}
    & '.\.v76-tools\node_modules\@ffmpeg-installer\win32-x64\ffmpeg.exe' -hide_banner -i FirePea-V219.mp4 -f null - 2>&1 |Set-Content -Encoding utf8 "$d/decode.log"
    if($LASTEXITCODE){throw 'Decode failed'}
    Write-Output 'PASS V219'
}finally{
    $env:SOLAR_CAPTURE=$before
    Pop-Location
}