$ErrorActionPreference='Stop'
$originalCapture=$env:SOLAR_CAPTURE
Push-Location $PSScriptRoot
try {
    $ff=Join-Path $PWD '.v76-tools\node_modules\@ffmpeg-installer\win32-x64\ffmpeg.exe'
    if(!$env:SOLAR_CAPTURE){
        $env:SOLAR_CAPTURE=Join-Path $PSScriptRoot 'work\FirePea195\final\solar.log'
        if(!(Test-Path -LiteralPath $env:SOLAR_CAPTURE) -or !(Select-String -LiteralPath $env:SOLAR_CAPTURE -Pattern '^SOLAR SERVER PASS' -Quiet)){
            & node solar-replay-v195.cjs
            if($LASTEXITCODE){throw 'Cannot sample the local replay'}
            $env:SOLAR_CAPTURE=Join-Path $PSScriptRoot 'work\FirePea195\offline.log'
        }
    }
    & node preview-solar-v195.cjs --proof --movie
    if($LASTEXITCODE){throw 'Cannot render recorded movement'}
    & node mix-solar-v195.cjs
    if($LASTEXITCODE){throw 'Cannot mix SFX'}
    & .\sheet-solar-v195.ps1
    $cuts='[0:v]split=2[a][b];[a]trim=start_frame=114:end_frame=166,setpts=PTS-STARTPTS[c];[b]trim=start_frame=252:end_frame=328,setpts=PTS-STARTPTS[d];[c][d]concat=n=2:v=1:a=0,setpts=3*PTS,fps=30'
    & $ff -hide_banner -loglevel error -y -i FirePea-V195.mp4 -filter_complex "$cuts,drawtext=fontfile='C\:/Windows/Fonts/msyhbd.ttc':text='1/3  慢放':x=w-tw-22:y=19:fontsize=19:fontcolor=0xffdd8c:box=1:boxborderw=7:boxcolor=0x0f2430@0.83[v]" -map '[v]' -an -c:v libx264 -preset veryfast -crf 15 -pix_fmt yuv420p -movflags +faststart FirePea-Slow-V195.mp4
    if($LASTEXITCODE){throw 'Slow review failed'}
} finally {
    $env:SOLAR_CAPTURE=$originalCapture
    Pop-Location
}
