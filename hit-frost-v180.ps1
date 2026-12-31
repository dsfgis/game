# Requires the two --bundle captures and --bloom close-up takes.
param([switch]$Still)
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
$ff=Join-Path $PWD '.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
$font="drawtext=fontfile='C\:/Windows/Fonts/msyhbd.ttc':x=22:y=20:box=1:boxborderw=8"
$day="fontcolor=0xf5fdff:boxcolor=0x132d57@0.82"
$dark="fontcolor=0x8fe8ff:boxcolor=0x061836@0.90"
$layout=@(
    "[0:v]format=rgb24,split[ds][dl]",
    "[1:v]format=rgb24,split[ns][nl]",
    "[ds]crop=688:387:0:0,${font}:fontsize=20:text='白昼 · 普攻':${day}[a]",
    "[dl]crop=688:387:692:391,${font}:fontsize=20:text='白昼 · 冰锥':${day}[b]",
    "[ns]crop=688:387:0:0,${font}:fontsize=20:text='永夜 · 普攻':${dark}[c]",
    "[nl]crop=688:387:692:391,${font}:fontsize=20:text='永夜 · 冰锥':${dark}[d]",
    "[a][b]hstack=inputs=2,pad=iw+4:ih+4:2:2:color=0x0c2e50[ab]",
    "[c][d]hstack=inputs=2,pad=iw+4:ih+4:2:2:color=0x0c2e50[cd]",
    "[ab][cd]vstack,drawbox=x=688:y=0:w=4:h=ih:color=0x0c2e50:t=fill,format=rgb24[out]"
)
& $ff -nostdin -loglevel error -y -i Frost-Strike-Dawn-V180.png -i Frost-Strike-Night-V180.png -filter_complex ($layout -join ';') -map '[out]' -frames:v 1 Frost-Hits-V180.png
if($LASTEXITCODE){throw 'Feather close-up sheet failed'}
if(!$Still){
    # Both strikes are at the same tick of each 20-frame half.
    $slow="setpts=4*PTS,fps=30,scale=960:540:flags=lanczos"
    $words=$font + ":fontsize=25"
    $pair=@(
        "[0:v]${slow},${words}:text='白昼 · 普攻':${day}:enable='lt(n,80)',${words}:text='白昼 · 冰锥':${day}:enable='gte(n,80)',pad=iw:ih+4:0:0:color=0x132b47[d]",
        "[1:v]${slow},${words}:text='永夜 · 普攻':${dark}:enable='lt(n,80)',${words}:text='永夜 · 冰锥':${dark}:enable='gte(n,80)'[n]",
        "[d][n]vstack=inputs=2[out]"
    )
    & $ff -nostdin -loglevel error -y -i V180-review/Bloom-Dawn.mp4 -i V180-review/Bloom-Night.mp4 -filter_complex ($pair -join ';') -map '[out]' -an -c:v libx264 -pix_fmt yuv420p -crf 15 -preset veryfast -movflags '+faststart' Frost-Hits-V180.mp4
    if($LASTEXITCODE){throw 'Quarter speed comparison failed'}
    Get-Item Frost-Hits-V180.mp4,Frost-Hits-V180.png | Select-Object Name,Length
}
} finally { Pop-Location }
