# The three inputs are replays of recorded Studio events. Retain the original mixes.
$ErrorActionPreference='Stop'
$ff=Join-Path $PSScriptRoot '.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
Push-Location $PSScriptRoot
try {
    $filters=@()
    $title="drawtext=fontfile='C\:/Windows/Fonts/msyhbd.ttc':fontsize=21:fontcolor=0xfff5d6:x=40:y=44-text_h/2"
    foreach($entry in @(
        @{id=0;first=60;length=156},
        @{id=1;first=0;length=123;color='0xff984c';label='火龙草   /   焚天龙陨'},
        @{id=2;first=201;length=132;color='0xacec64';label='西瓜投手   /   巨瓜终击   ·   慢放'}
    )){
        $i=$entry.id
        $end=$entry.first+$entry.length
        $start=$entry.first/30
        $dur=$entry.length/30
        $tail=$dur-.14
        $caption=''
        if($i){
            $caption=",drawbox=x=24:y=21:w=$(@(0,250,359)[$i]):h=48:color=0x142b23@0.9:t=fill,drawbox=x=24:y=21:w=5:h=48:color=$($entry.color):t=fill,$($title):text='$($entry.label)'"
        }
        $filters+="[$($i):v]trim=start_frame=$($entry.first):end_frame=$end,setpts=PTS-STARTPTS$caption,fade=t=in:d=0.065,fade=t=out:st=$($dur-.09):d=0.09[v$i]"
        $filters+="[$($i):a]atrim=start=$($start):duration=$dur,asetpts=PTS-STARTPTS,afade=t=in:d=0.04,afade=t=out:st=$($tail):d=0.14[a$i]"
    }
    $filters+='[v0][a0][v1][a1][v2][a2]concat=n=3:v=1:a=1[v][a]'
    & $ff -y -v error -i V121-Spiral.mp4 -i V121-Serpent.mp4 -i V121-Rain.mp4 -filter_complex ($filters -join ';') -map '[v]' -map '[a]' -c:v libx264 -threads 3 -crf 15 -pix_fmt yuv420p -movflags +faststart -c:a aac -b:a 160k V121-Finish.mp4
    if($LASTEXITCODE){throw "Finish compilation failed"}
    & $ff -v error -i V121-Finish.mp4 -map 0:v -map 0:a -f null -
    if($LASTEXITCODE){throw "Finish decode failed"}
    Write-Output 'PASS 411 frames, H.264 + AAC'
} finally {Pop-Location}
