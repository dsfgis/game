# Play the same five-second action in order at the original mix levels.
$ErrorActionPreference='Stop'
$ff=Join-Path $PSScriptRoot '.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
Push-Location $PSScriptRoot
try {
    $font="drawtext=fontfile='C\:/Windows/Fonts/msyhbd.ttc'"
    $vf="trim=start=2:duration=5.2,setpts=PTS-STARTPTS,drawbox=x=1016:y=21:w=240:h=48:color=0x142b23@0.91:t=fill,$font"
    $af='atrim=start=2:duration=5.2,asetpts=PTS-STARTPTS,afade=t=in:st=0:d=0.030,afade=t=out:st=5.10:d=0.1'
    $graph="[0:v]${vf}:text='V119   原版':fontsize=22:fontcolor=0xfff5d6:x=1136-text_w/2:y=44-text_h/2[v0];[1:v]${vf}:text='V120   气流增强':fontsize=22:fontcolor=0x86f3de:x=1136-text_w/2:y=44-text_h/2[v1];[0:a]${af}[a0];[1:a]${af}[a1];[v0][a0][v1][a1]concat=n=2:v=1:a=1[v][a]"
    & $ff -y -v error -i V119-Spiral.mp4 -i V120-Spiral.mp4 -filter_complex $graph -map '[v]' -map '[a]' -c:v libx264 -threads 3 -crf 16 -pix_fmt yuv420p -movflags +faststart -c:a aac -b:a 192k V120-Compare.mp4
    if($LASTEXITCODE){throw "comparison encode failed"}
    & $ff -v error -i V120-Compare.mp4 -map 0:v -map 0:a -f null -
    if($LASTEXITCODE){throw "comparison decode failed"}
    Write-Output "PASS original-gain V119 then V120"
} finally {Pop-Location}
