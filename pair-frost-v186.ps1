# --sequence in preview-frost-v186.cjs produces two synchronized 80 frame takes.
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $ff=Join-Path $PWD '.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
    $font="drawtext=fontfile='C\:/Windows/Fonts/msyhbd.ttc':x=24:y=22:box=1:boxborderw=9"
    $day="fontcolor=0xf5fdff:boxcolor=0x132d57@0.82"
    $dark="fontcolor=0x8fe8ff:boxcolor=0x061836@0.90"
    $head=$font+":fontsize=25"
    $a="[0:v]${head}:text='白昼 · 满层失温':${day}:enable='lt(n,40)',${head}:text='白昼 · 双生换位':${day}:enable='gte(n,40)'[d]"
    $b="[1:v]${head}:text='永夜 · 满层失温':${dark}:enable='lt(n,40)',${head}:text='永夜 · 双生换位':${dark}:enable='gte(n,40)'[n]"
    $argsVideo=@("-nostdin","-loglevel","error","-y","-i","Frost-Rite-Dawn-V186.mp4","-i","Frost-Rite-Night-V186.mp4")
    $argsEnc=@("-c:v","libx264","-crf","15","-pix_fmt","yuv420p","-preset","veryfast","-movflags","+faststart")
    $filter=@($a,$b,'[0:a]aresample=44100,apad,atrim=end_sample=117600,asetpts=PTS-STARTPTS[a1]','[1:a]aresample=44100,apad,atrim=end_sample=117600,asetpts=PTS-STARTPTS[a2]','[d][a1][n][a2]concat=n=2:v=1:a=1[v][a]')
    & $ff @argsVideo -filter_complex ($filter -join ';') -map '[v]' -map '[a]' @argsEnc -c:a aac -b:a 160k Frost-Twins-V186.mp4
    if($LASTEXITCODE){throw "Editing the normal-speed reel failed"}
    $slow=@($a,$b,'[d]pad=1088:616:0:0:color=0x15375e[top]','[top][n]vstack,setpts=3*PTS,fps=30[out]')
    & $ff @argsVideo -filter_complex ($slow -join ';') -map '[out]' -an @argsEnc Frost-Twins-Slow-V186.mp4
    if($LASTEXITCODE){throw "Slow twin preview failed"}
    $text=$font+":fontsize=20"
    $panels=@(
        "[0:v]format=rgb24,crop=688:387:692:391,${text}:text='白昼 · 满层失温':${day}[a]",
        "[1:v]format=rgb24,crop=688:387:692:0,${text}:text='白昼 · 双生换位':${day}[b]",
        "[2:v]format=rgb24,crop=688:387:692:391,${text}:text='永夜 · 满层失温':${dark}[c]",
        "[3:v]format=rgb24,crop=688:387:692:0,${text}:text='永夜 · 双生换位':${dark}[d]",
        '[a][b]hstack,pad=iw+4:ih+4:2:2:color=0x0c2e50[ab]',
        '[c][d]hstack,pad=iw+4:ih+4:2:2:color=0x0c2e50[cd]',
        '[ab][cd]vstack,drawbox=x=688:y=0:w=4:h=ih:color=0x0c2e50:t=fill,format=rgb24[out]'
    )
    & $ff -nostdin -loglevel error -y -i Frost-chill-Dawn-V186.png -i Frost-exchange-Dawn-V186.png -i Frost-chill-Night-V186.png -i Frost-exchange-Night-V186.png -filter_complex ($panels -join ';') -map '[out]' -frames:v 1 Frost-Twins-V186.png
    if($LASTEXITCODE){throw "Making the comparison sheet failed"}
    $compare=@(
        "[0:v]format=rgb24,crop=688:387:692:391,${text}:text='白昼 · 调整前':${day}[a]",
        "[1:v]format=rgb24,crop=688:387:692:391,${text}:text='白昼 · 冰晶流光':${day}[b]",
        "[2:v]format=rgb24,crop=688:387:692:391,${text}:text='永夜 · 调整前':${dark}[c]",
        "[3:v]format=rgb24,crop=688:387:692:391,${text}:text='永夜 · 冰晶流光':${dark}[d]"
    )+$panels[4..6]
    & $ff -nostdin -loglevel error -y -i Frost-chill-Dawn-V182.png -i Frost-chill-Dawn-V186.png -i Frost-chill-Night-V182.png -i Frost-chill-Night-V186.png -filter_complex ($compare -join ';') -map '[out]' -frames:v 1 Frost-Veil-V186.png
    if($LASTEXITCODE){throw "Making the before/after sheet failed"}
    # Show the two forms with matching shot, impact and crown frames.
    $stills=@()
    $views=@()
    $notes=@('五阶冰棱','强化冰锥','满层失温')
    foreach($i in 0,1){
        $form=@("Dawn","Night")[$i]
        $name=@("白昼","永夜")[$i]
        $title=@($day,$dark)[$i]
        $stills+=@("-i","Frost-$form-V186.png","-i","Frost-Strike-$form-V186.png","-i","Frost-chill-$form-V186.png")
        foreach($j in 0,1,2){
            $idx=3*$i+$j
            $x0=@(0,0,692)[$j]
            $y0=@(0,391,391)[$j]
            $cap="$name · "+$notes[$j]
            $views+="[$idx`:v]format=rgb24,crop=688:387:${x0}:${y0},pad=692:391:2:2:color=0x103352,drawtext=fontfile='C\:/Windows/Fonts/msyhbd.ttc':x=18:y=h-37:fontsize=21:box=1:boxborderw=8:text='$cap':$title[p$idx]"
        }
    }
    $views+=@('[p0][p1][p2]hstack=inputs=3[first]','[p3][p4][p5]hstack=inputs=3[second]','[first][second]vstack,scale=1660:626:flags=lanczos,format=rgb24[out]')
    & $ff -nostdin -loglevel error -y @stills -filter_complex ($views -join ';') -map '[out]' -frames:v 1 Frost-Overview-V186.png
    if($LASTEXITCODE){throw 'Generating shot and burst comparisons failed'}
    Get-Item Frost-Twins*-V186.* | Select-Object Name,Length
} finally { Pop-Location }