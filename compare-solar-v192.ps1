$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $ff=Join-Path $PWD '.v76-tools\node_modules\@ffmpeg-installer\win32-x64\ffmpeg.exe'
    $font="fontfile='C\:/Windows/Fonts/msyhbd.ttc'"
    $graph=@()
    $graph+='[0:v]split=2[v0][v2];[0:a]asplit=2[a0][a2];[1:v]split=2[v1][v3];[1:a]asplit=2[a1][a3]'
    $concat=''
    for($i=0;$i -lt 4;$i++){
        $before=($i%2 -eq 0)
        $ver=if($before){'V191'}else{'V192'}
        $tone=if($before){'0xc3d6ee'}else{'0xffc64a'}
        $title=if($i -lt 2){'满蓄出膛与双折'}else{'烈阳禁环与三折贯圈'}
        $left=if($i -lt 2){96}else{211}
        $right=if($i -lt 2){175}else{328}
        $a0=$left*1470
        $a1=$right*1470
        $fade=($a1-$a0)/44100-.035
        $graph+="[v$i]trim=start_frame=$left`:end_frame=$right,setpts=PTS-STARTPTS,pad=960:700:0:60:color=0x0f2430,drawtext=$font`:text='$ver':fontcolor=$tone`:x=24:y=15:fontsize=29,drawtext=$font`:text='$title':fontcolor=0xfff8ec:x=140:y=15:fontsize=27,drawtext=$font`:text='原速  /  火焰豌豆射手':fontcolor=0xbad7d2:x=w-tw-24:y=21:fontsize=19[p$i]"
        $graph+="[a$i]atrim=start_sample=$a0`:end_sample=$a1,asetpts=PTS-STARTPTS,afade=t=in:st=0:d=0.016,afade=t=out:st=$fade`:d=0.034[m$i]"
        $concat+="[p$i][m$i]"
    }
    $graph+="$concat`concat=n=4:v=1:a=1[out][snd]"
    & $ff -loglevel error -y -i FirePea-V191.mp4 -i FirePea-V192.mp4 -filter_complex ($graph -join ';') -map '[out]' -map '[snd]' -c:v libx264 -crf 15 -preset veryfast -c:a aac -b:a 160k -movflags +faststart -pix_fmt yuv420p FirePea-Compare-V192.mp4
    if($LASTEXITCODE){throw 'comparison video'}
    & $ff -loglevel error -y -i FirePea-V192.mp4 -vn -ss 8.56 -ar 44100 -ac 1 FirePea-Impact-V192.wav
    if($LASTEXITCODE){throw 'last combo'}
    & $ff -loglevel error -y -i FirePea-Impact-V192.wav -codec:a libmp3lame -q:a 2 FirePea-Impact-V192.mp3
    if($LASTEXITCODE){throw 'mp3'} 
    & $ff -loglevel error -y -i FirePea-V191.png -i FirePea-V192.png -filter_complex "[0]crop=1284:428:0:0,pad=1284:486:0:58:color=0x112737,drawtext=$font`:text='V191     原版':x=24:y=13:fontsize=28:fontcolor=0xc3d6ee[a];[1]crop=1284:428:0:0,pad=1284:486:0:58:color=0x112737,drawtext=$font`:text='V192     日冕焰冠与爆燃':x=24:y=13:fontsize=28:fontcolor=0xffc64a[b];[a][b]vstack[out]" -map '[out]' -frames:v 1 FirePea-Model-V192.png
    if($LASTEXITCODE){throw 'model comparison'}
} finally {
    Pop-Location
}
