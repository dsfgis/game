# The V217 battle camera is identical. Remux the uncompressed local sound review,
# using the actual V221 cue list and the previously rendered silent camera.
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
$before=$env:SOLAR_CAPTURE
try{
    $d='work/FirePea221'
    node solar-replay-v221.cjs |Tee-Object "$d/replay.log"
    if($LASTEXITCODE){throw 'Replay mismatch'}
    node verify-capture-v221.cjs |Tee-Object "$d/capture-check.log"
    if($LASTEXITCODE){throw 'Studio cue mismatch'}
    node check-solar-scars-v221.cjs |Tee-Object "$d/marks.log"
    if($LASTEXITCODE){throw 'Missing mark'}
    $env:SOLAR_CAPTURE="$d/studio-frames.log"
    node mix-solar-v221.cjs --listen |Tee-Object "$d/review.log"
    if($LASTEXITCODE){throw 'Audio render failed'}
    node mix-solar-v221.cjs --hold |Tee-Object "$d/hold.log"
    if($LASTEXITCODE){throw 'Hold render failed'}
    node mix-solar-v221.cjs |Tee-Object "$d/movie.log"
    if($LASTEXITCODE){throw 'Video render failed'}
    foreach ($v in 219,221) {
        node mix-solar-v221.cjs "--charge-$v" |Tee-Object "$d/solo-$v.log"
        if($LASTEXITCODE){throw "Charge comparison $v failed"}
    }
    node verify-fire-v221.cjs |Tee-Object "$d/timing.log"
    if($LASTEXITCODE){throw 'Timing mismatch'}
    node check-impact-v221.cjs |Tee-Object "$d/levels.log"
    if($LASTEXITCODE){throw 'Headroom mismatch'}
    & '.\.v76-tools\node_modules\@ffmpeg-installer\win32-x64\ffmpeg.exe' -hide_banner -i FirePea-V221.mp4 -f null - 2>&1 |Set-Content -Encoding utf8 "$d/decode.log"
    if($LASTEXITCODE){throw 'Decode failed'}
    Write-Output 'PASS V221'
}finally{
    $env:SOLAR_CAPTURE=$before
    Pop-Location
}