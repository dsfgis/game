$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
$prior=$env:SOLAR_CAPTURE
try {
    $dir='work/FirePea201'
    foreach($v in 'before','head-fix'){
        $env:SOLAR_CAPTURE="$dir/$v/solar.log"
        & node preview-solar-v201.cjs --face
        if($LASTEXITCODE){throw "face $v"}
    }
    $ff=Join-Path $PWD '.v76-tools\node_modules\@ffmpeg-installer\win32-x64\ffmpeg.exe'
    $font="fontfile='C\:/Windows/Fonts/msyhbd.ttc'"
    $layout='pad=666:568:3:3:color=0x0f2430'
    $filter="[0:v]$layout,drawtext=$($font):text='修复前   /   满蓄':x=22:y=518:fontsize=27:fontcolor=0xced9df[a];[1:v]$layout,drawtext=$($font):text='修复后   /   同一帧':x=22:y=518:fontsize=27:fontcolor=0xffbd63[b];[a][b]hstack"
    & $ff -loglevel error -y -i "$dir/before-face.png" -i "$dir/restored-face.png" -filter_complex $filter -frames:v 1 FirePea-Head-V201.png
    if($LASTEXITCODE){throw 'comparison failed'}
} finally {
    $env:SOLAR_CAPTURE=$prior
    Pop-Location
}
