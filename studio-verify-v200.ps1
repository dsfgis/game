# Run after the four local Play sessions. Only accept the exported scene revisions.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot 'work\FirePea200\final'
$tests=[ordered]@{solar='PlantDuel-Highlands-V200';stage='PlantDuel-V200-Showcase';practice='PlantDuel-V200-Practice';bag='PlantDuel-V200-Backpack'}
$report=foreach($k in $tests.Keys){
 $full=Join-Path $PSScriptRoot ($tests[$k]+'.rbxlx')
 $copy=Join-Path $root ($k+'.rbxlx')
 $log=Join-Path $root ($k+'.log')
 if((Get-FileHash -LiteralPath $full).Hash -ne (Get-FileHash -LiteralPath $copy).Hash){throw "Different build $k"}
 if((Get-Item -LiteralPath $log).LastWriteTime -lt (Get-Item -LiteralPath $full).LastWriteTime){throw "Stale $k"}
 $lines=Select-String -LiteralPath $log -Pattern '^SOLAR (?!TEST nil)|^ReplicatedStorage\..*:\d+: |^Players\..*:\d+: |Failed to load sound .*PlantDuelV200/|unexpected error while invoking callback' -Encoding UTF8 | ForEach-Object { $_.Line }
 if(!$lines -or !($lines -match '^SOLAR SERVER PASS') -or $lines -match '^SOLAR (TEST|SERVER) ERROR|Failed to load sound|unexpected error|^ReplicatedStorage\..*:\d+: |^Players\..*:\d+: '){throw "Review $k"}
 "PASS V200 $k scene matches local Studio copy"
 $lines
}
$report | Set-Content -LiteralPath (Join-Path $PSScriptRoot 'studio-solar-summary.v200.log') -Encoding utf8
$report
