$ErrorActionPreference="Stop"
Push-Location $PSScriptRoot
try {
    $ff=Join-Path $PSScriptRoot '.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
    $mix='[0:v]trim=end_frame=328,setpts=PTS-STARTPTS,setsar=1[g];[1:v]trim=end_frame=65,setpts=PTS-STARTPTS,setsar=1[f];[0:a]aresample=44100,atrim=end_sample=482160,asetpts=PTS-STARTPTS[a];[1:a]aresample=44100,atrim=end_sample=95550,asetpts=PTS-STARTPTS[b];[g][a][f][b]concat=n=2:v=1:a=1[v][s]'
    & $ff -nostdin -loglevel error -y -i FirePea-V203.mp4 -i FirePea-Finale-V203.mp4 -filter_complex $mix -map '[v]' -map '[s]' -r 30 -pix_fmt yuv420p -c:v libx264 -preset veryfast -crf 15 -movflags +faststart -c:a aac -b:a 160k FirePea-Review-V203.mp4
    if($LASTEXITCODE){throw 'Review assembly'}
    foreach($file in 'FirePea-V203.mp4','FirePea-Review-V203.mp4','FirePea-Finale-V203.mp4','FirePea-Ricochet-V203.mp4'){
        & $ff -nostdin -v error -xerror -i $file -map 0:v:0 -map 0:a:0 -f null -
        if($LASTEXITCODE){throw $file}
        "PASS video and audio $file" | Add-Content -LiteralPath render.v203.log -Encoding utf8
    }
    Get-Content render.v203.log -Tail 5
}finally{Pop-Location}
