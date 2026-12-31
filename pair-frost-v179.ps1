# Pack the two Studio takes. The first audio stream is Dawn, the second is Night.
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
$ff=Join-Path $PWD '.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
$labels="drawtext=fontfile='C\:/Windows/Fonts/msyhbd.ttc':fontsize=26:x=30:y=24:box=1:boxborderw=10"
$filters="[0:v]$labels"+":text='白昼':fontcolor=0xf8fcff:boxcolor=0x163464@0.77,pad=1088:616:0:0:color=0x9be3ff[d];[1:v]$labels"+":text='永夜':fontcolor=0x81ddff:boxcolor=0x07183b@0.88[n];[d][n]vstack=inputs=2[out]"
& $ff -loglevel error -y -i Frost-Dawn-V179.mp4 -i Frost-Night-V179.mp4 -filter_complex $filters -map '[out]' -map 0:a -map 1:a -metadata:s:a:0 "title=白昼" -metadata:s:a:1 "title=永夜" -disposition:a:0 default -disposition:a:1 0 -c:a copy -c:v libx264 -crf 16 -pix_fmt yuv420p -preset veryfast -movflags '+faststart' Frost-Pair-V179.mp4
if($LASTEXITCODE){throw 'Comparison rendering failed'}
# The turn finishes with a 61-frame finale. The same columns show both skins
# at 1.13 s, 1.40 s, and 1.70 s after its start.
$columns="select='eq(n,231)+eq(n,239)+eq(n,248)',scale=544:614:flags=lanczos,tile=3x1:padding=3:color=0x143551"
& $ff -nostdin -loglevel error -y -i Frost-Pair-V179.mp4 -an -vf $columns -frames:v 1 Frost-Coda-V179.png
if($LASTEXITCODE){throw 'Comparison frames failed'}
Get-Item Frost-Pair-V179.mp4,Frost-Coda-V179.png |Select-Object Name,Length
} finally { Pop-Location }
