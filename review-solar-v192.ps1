$ErrorActionPreference='Stop'
$originalCapture=$env:SOLAR_CAPTURE
Push-Location $PSScriptRoot
try {
    $ff=Join-Path $PWD '.v76-tools\node_modules\@ffmpeg-installer\win32-x64\ffmpeg.exe'
    if(!$env:SOLAR_CAPTURE){
        $env:SOLAR_CAPTURE=Join-Path $PSScriptRoot 'work\FirePea192\final\solar.log'
        if(!(Test-Path -LiteralPath $env:SOLAR_CAPTURE) -or !(Select-String -LiteralPath $env:SOLAR_CAPTURE -Pattern '^SOLAR SERVER PASS' -Quiet)){
            & node solar-replay-v192.cjs
            if($LASTEXITCODE){throw 'Cannot sample the local replay'}
            $env:SOLAR_CAPTURE=Join-Path $PSScriptRoot 'work\FirePea192\offline.log'
        }
    }
    & node preview-solar-v192.cjs --proof --movie
    if($LASTEXITCODE){throw 'Cannot render recorded movement'}
    & node mix-solar-v192.cjs
    if($LASTEXITCODE){throw 'Cannot mix SFX'}
    $captions=@('蓄力减速','瞬发后坐','余焰折返','流光加速','烈阳禁环','贯圈重击')
    $frames=@(124,131,141,150,231,315)
    $select=($frames|ForEach-Object {"eq(n,$_)"}) -join '+'
    $labels=for($i=0;$i -lt 6;$i++){
        $caption=$captions[$i]
        $num='0'+($i+1)
        "drawtext=fontfile='C\:/Windows/Fonts/msyhbd.ttc':text='$num':x=18:y=333:fontsize=20:fontcolor=0xf9ae46:enable='eq(n,$i)',drawtext=fontfile='C\:/Windows/Fonts/msyhbd.ttc':text='$caption':x=61:y=331:fontsize=21:fontcolor=0xfff4df:enable='eq(n,$i)'"
    }
    $label=$labels -join ','
    & $ff -loglevel error -y -i FirePea-V192.mp4 -vf "select='$select',scale=480:320:flags=lanczos,pad=480:364:0:0:color=0x0f2430,$label,tile=3x2:padding=3:color=0x324852" -frames:v 1 FirePea-Combat-V192.png
    if($LASTEXITCODE){throw 'Contact sheet failed'}
    $cuts='[0:v]split=2[a][b];[a]trim=start_frame=114:end_frame=166,setpts=PTS-STARTPTS[c];[b]trim=start_frame=252:end_frame=328,setpts=PTS-STARTPTS[d];[c][d]concat=n=2:v=1:a=0,setpts=3*PTS,fps=30'
    & $ff -hide_banner -loglevel error -y -i FirePea-V192.mp4 -filter_complex "$cuts,drawtext=fontfile='C\:/Windows/Fonts/msyhbd.ttc':text='1/3  慢放':x=w-tw-22:y=19:fontsize=19:fontcolor=0xffdd8c:box=1:boxborderw=7:boxcolor=0x0f2430@0.83[v]" -map '[v]' -an -c:v libx264 -preset veryfast -crf 15 -pix_fmt yuv420p -movflags +faststart FirePea-Slow-V192.mp4
    if($LASTEXITCODE){throw 'Slow review failed'}
} finally {
    $env:SOLAR_CAPTURE=$originalCapture
    Pop-Location
}
