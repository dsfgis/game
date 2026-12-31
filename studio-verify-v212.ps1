# Compare the Studio copies and the four files being delivered.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot 'work\Frost212\shipped'
$places=[ordered]@{lake='PlantDuel-Highlands-V212';stage='PlantDuel-V212-Showcase';practice='PlantDuel-V212-Practice';bag='PlantDuel-V212-Backpack'}
$record=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'V212-frost.md') -Encoding utf8 -Raw
$result=foreach($take in $places.Keys){
    $file=Join-Path $PSScriptRoot ($places[$take]+'.rbxlx')
    $copy=Join-Path $root "$take.rbxlx"
    $log=Join-Path $root "$take.log"
    $hash=(Get-FileHash -LiteralPath $file).Hash
    if((Get-FileHash -LiteralPath $copy).Hash -ne $hash -or !$record.Contains($hash)){throw "Wrong build $take"}
    if((Get-Item -LiteralPath $log).LastWriteTime -lt (Get-Item -LiteralPath $file).LastWriteTime){throw "Stale log $take"}
    $lines=Get-Content -LiteralPath $log -Encoding utf8
    if($lines -match '^(ReplicatedStorage|Players)\..*:\d+: |^Failed to load sound .*PlantDuelV(207|208|210)/|^unexpected error|^(FROST|SOLAR) (QUICK|SERVER) (CLIENT )?ERROR'){throw "Review errors $take"}
    if(!($lines -match '^(FROST|SOLAR) (SERVER|QUICK) PASS')){throw "Missing Play completion $take"}
    if($take -eq "lake"){
        if(($lines -match '^LAKE [12] [1-4] peak \d+ PASS').Count -ne 8){throw "Missing formation"}
        if(!($lines -match '^LAKE 68 audio sources')){throw "Missing audio"}
    }
    "PASS $take $hash"
    $lines | Where-Object {$_ -match '^(LAKE [0-9]|FROST (SERVER|QUICK) PASS|SOLAR (SERVER PASS|checked)|STAGE (victory|day|night|permanent|rank|three|show finish)|SHOW images)'}
}
$result|Set-Content -LiteralPath (Join-Path $PSScriptRoot 'studio-winter-summary.v212.log') -Encoding utf8
$result
