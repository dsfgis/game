$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $ff=Join-Path $PWD '.v76-tools\node_modules\@ffmpeg-installer\win32-x64\ffmpeg.exe'
    $titles=@('满蓄锁定','瞬发后坐','撞墙折返','彗星加速','贯圈直击','背面爆燃')
    $frames=@(124,131,141,150,313,317)
    $crops=@('960:640:0:0','960:640:0:0','420:280:142:358','528:352:174:144','900:600:30:40','900:600:30:40')
    $graph=@('[0:v]split=6[a0][a1][a2][a3][a4][a5]')
    for($i=0;$i -lt 6;$i++){
        $title=$titles[$i]
        $num='0'+($i+1)
        $font="fontfile='C\:/Windows/Fonts/msyhbd.ttc'"
        $graph+="[a$i]trim=start_frame=$($frames[$i]):end_frame=$($frames[$i]+1),setpts=PTS-STARTPTS,crop=$($crops[$i]),scale=480:320:flags=lanczos,pad=484:376:2:2:color=0x0f2430,drawtext=$font`:text='$num':x=21:y=337:fontsize=23:fontcolor=0xf9ae46,drawtext=$font`:text='$title':x=67:y=335:fontsize=25:fontcolor=0xfff4df[p$i]"
    }
    $graph+='[p0][p1][p2]hstack=inputs=3[top];[p3][p4][p5]hstack=inputs=3[bottom];[top][bottom]vstack[out]'
    & $ff -loglevel error -y -i FirePea-V202.mp4 -filter_complex ($graph -join ';') -map '[out]' -frames:v 1 FirePea-Combat-V202.png
    if($LASTEXITCODE){throw 'Contact sheet failed'}
}finally{Pop-Location}
