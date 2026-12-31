$ErrorActionPreference='Stop'
$dir=$PSScriptRoot
$ff=Join-Path $dir '.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'; 
$font="fontfile='C\:/Windows/Fonts/msyhbd.ttc'"
$layout="crop=332:448:498:154,tile=6x1:padding=4:color=0x112530,pad=2012:496:0:48:0x112530"
$old="select='eq(n,100)+eq(n,101)+eq(n,102)+eq(n,104)+eq(n,105)+eq(n,109)',$layout"
$new="select='eq(n,99)+eq(n,100)+eq(n,101)+eq(n,104)+eq(n,105)+eq(n,109)',$layout"
$filter="[0:v]$old,drawtext=$font`:text='V196':x=12:y=10:fontsize=24:fontcolor=0xbcd3df[old];[1:v]$new,drawtext=$font`:text='V197':x=12:y=10:fontsize=24:fontcolor=0xffb94b[new];[old][new]vstack"
$titles=@("第三次触墙","触墙后 33 ms","触墙后 67 ms","命中前 1 帧","命中瞬间","命中后 133 ms")
foreach($j in 0,1){foreach($i in 0..5){$left=if($i){$i*336+90}else{126};$filter+=",drawtext=$font`:text='$($titles[$i])':x=$left`:y=$(11+$j*496):fontsize=22:fontcolor=0xe6eeee"}}
& $ff -hide_banner -loglevel error -nostdin -y -i (Join-Path $dir "work/FirePea196/arena.mp4") -i (Join-Path $dir "work/FirePea197/arena.mp4") -filter_complex $filter -frames:v 1 (Join-Path $dir 'FirePea-Frames-V197.png')
if($LASTEXITCODE){throw 'frames'};Get-Date -Format T
