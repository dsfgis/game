$ErrorActionPreference='Stop'
$dir=$PSScriptRoot
$ff=Join-Path $dir '.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'; 
$font="fontfile='C\:/Windows/Fonts/msyhbd.ttc'"
$clip="select='eq(n,100)+eq(n,102)+eq(n,104)+eq(n,105)+eq(n,108)',crop=332:448:498:154,tile=5x1:padding=4:color=0x112530"
$filter="[0:v]$clip,pad=1676:496:0:48:0x112530,drawtext=$font`:text='V195':x=12:y=10:fontsize=24:fontcolor=0xbcd3df[old];[1:v]$clip,pad=1676:496:0:48:0x112530,drawtext=$font`:text='V196':x=12:y=10:fontsize=24:fontcolor=0xffb94b[new];[old][new]vstack"
$titles=@("第三次触墙","离墙 67 ms","命中前 1 帧","命中瞬间","命中后 100 ms")
foreach($j in 0,1){foreach($i in 0..4){$left=if($i){$i*336+83}else{124};$filter+=",drawtext=$font`:text='$($titles[$i])':x=$left`:y=$(11+$j*496):fontsize=22:fontcolor=0xe6eeee"}}
& $ff -hide_banner -loglevel error -nostdin -y -i (Join-Path $dir "work/FirePea195/arena.mp4") -i (Join-Path $dir "work/FirePea196/arena.mp4") -filter_complex $filter -frames:v 1 (Join-Path $dir 'FirePea-Frames-V196.png')
if($LASTEXITCODE){throw 'frames'};Get-Date -Format T
