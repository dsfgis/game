param([switch]$ReuseFrames)
# Full court, one unbroken final shot, then the same sequence at one third speed.
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
$ff=Join-Path $PWD '.v76-tools\node_modules\@ffmpeg-installer\win32-x64\ffmpeg.exe'
if(!$ReuseFrames){
& node preview-solar-v202.cjs --wide
if($LASTEXITCODE){throw 'full-court frames'}
}
$font="fontfile='C\:/Windows/Fonts/msyhbd.ttc'"
$cmp="[0:v]split[v][r];[v]setpts=PTS-STARTPTS,drawtext=$font`:text='V202   /   三折贯圈   ·   原速':x=36:y=24:fontsize=20:fontcolor=0xfde7bc[once];[r]trim=start_frame=51,setpts=3*(PTS-STARTPTS),fps=30,drawtext=$font`:text='三折贯圈   /   1/3 慢放':x=36:y=24:fontsize=20:fontcolor=0xfde7bc[slow];[once][slow]concat=n=2:v=1:a=0[vout];[1:a]atrim=start_sample=305760:end_sample=482160,asetpts=PTS-STARTPTS,afade=t=in:st=0:d=0.015,apad=whole_len=480690[aout]"
& $ff -nostdin -loglevel error -y -i work/FirePea202/arena.mp4 -i FirePea-V202.mp4 -filter_complex $cmp -map '[vout]' -map '[aout]' -t 10.9 -shortest -pix_fmt yuv420p -c:v libx264 -crf 15 -preset veryfast -movflags +faststart -c:a aac -b:a 160k FirePea-Ricochet-V202.mp4
if($LASTEXITCODE){throw 'full-court reel'}
}finally{Pop-Location}
