# Cut together the local Studio samples. No game scripts or place files are touched.
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $ff=Join-Path $PWD '.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
    $clips=@("Frost-Dawn-V188.mp4","Frost-Night-V188.mp4")
    $filter=@()
    $seg=@('五阶冰棱','冰羽命中','失温凝结','冰镜破碎','双生换位','强化冰锥','分身终结')
    $starts=@(0,54,85,120,155,189,223,284)
    for($i=0;$i -le 1;$i++){
        $form=@('白昼','永夜')[$i]
        $color=@('0xf3fbff','0x98f0ff')[$i]
        $back=@('0x16345b','0x001535')[$i]
        $label=@()
        for($j=0;$j -lt $seg.Length;$j++){
            $first=$starts[$j]
            $last=$starts[$j+1]-1
            $caption="$form · "+$seg[$j]
            $label+="drawtext=fontfile='C\:/Windows/Fonts/msyhbd.ttc':text='$caption':x=w-tw-27:y=22:fontsize=22:fontcolor=${color}:box=1:boxborderw=10:boxcolor=${back}@0.82:enable='between(n,$first,$last)'"
        }
        $filter+="[$i`:v]trim=end_frame=284,setpts=PTS-STARTPTS,"+($label -join ',')+",fade=t=in:s=0:n=4,fade=t=out:s=279:n=5[v$i]"
        $filter+="[$i`:a]aresample=44100,apad,atrim=end_sample=417480,asetpts=PTS-STARTPTS,afade=t=out:st=9.35:d=0.11[a$i]"
    }
    $filter+='[v0][a0][v1][a1]concat=n=2:v=1:a=1[out][audio]'
    & $ff -nostdin -loglevel error -y -i $clips[0] -i $clips[1] -filter_complex ($filter -join ';') -map '[out]' -map '[audio]' -c:v libx264 -preset veryfast -crf 14 -pix_fmt yuv420p -movflags +faststart -c:a aac -b:a 180k Frost-Winter-V188.mp4
    if($LASTEXITCODE){throw 'Failed to render winter reel'}
    & $ff -nostdin -loglevel error -y -i Frost-Winter-V188.mp4 -vf "select='eq(n,32)+eq(n,139)+eq(n,174)+eq(n,270)+eq(n,316)+eq(n,423)+eq(n,458)+eq(n,554)',scale=488:274,tile=4x2:padding=2:color=0x10355c" -frames:v 1 V188-review/reel-check.png
    if($LASTEXITCODE){throw 'Failed to sample winter reel'}
    & $ff -nostdin -loglevel error -y -i Frost-Winter-V188.mp4 -vf "select='eq(n,254)+eq(n,264)+eq(n,273)+eq(n,538)+eq(n,548)+eq(n,555)',scale=552:310:flags=lanczos,tile=3x2:padding=3:color=0x10355c" -frames:v 1 Frost-Coda-V188.png
    if($LASTEXITCODE){throw 'Failed to sample finisher sequence'}
    Get-Item Frost-Winter-V188.mp4 | Select-Object Name,Length
} finally { Pop-Location }
