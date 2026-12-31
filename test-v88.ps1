# Run from PowerShell 7. The saved V41 fingerprints must never be regenerated from V88.
param(
    [string]$Lua='fengari.cmd',
    [string]$StudioExe,
    [ValidateSet('art','surface','visual','match','nut','elements','audio','compare','dual','show','showcase','faces','melon','dunk','melondual','steer','quickplay','ranged','feel','league','cast','season','fallback','coconut','dragon','drake','dragonmatch','pace','polish','shards')]
    [string[]]$Studio=@(),
    [switch]$StudioOnly, [switch]$BaselineOnly
)
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $place=(Resolve-Path 'PlantDuel-Highlands-V88.rbxlx').Path
    ./models-v88.spec.ps1 -BaselineOnly:$BaselineOnly
    if ($BaselineOnly) {return}
    if (!$StudioOnly) {
        node models-v88.cjs | Tee-Object -FilePath models.v88.log
        if ($LASTEXITCODE) {throw 'Model geometry or picker changed unexpectedly'}
        ./wasd.spec.ps1 -Lua $Lua | Tee-Object -FilePath wasd.v88.log
        foreach ($suite in 'combat','court-view','audio','courts','model','shape','spray','melon','steer','feel','garden','roster','coconut','dragon','pace','shards','replay-v66') {
            $log="$suite.v88.log"
            $lines=& $Lua "$suite.spec.lua" 2>&1
            $lines | Set-Content -LiteralPath $log -Encoding utf8
            if ($LASTEXITCODE -ne 0 -or !$lines -or $lines -match 'stack traceback|assertion failed|\.lua[u]?:\d+:') {
                throw "Failed $suite, inspect $log"
            }
            if ($suite -eq 'replay-v66') {
                # Same 16 inputs, compared with V80 played without active turns or turn stock.
                $baseline=Get-Content replay-v81.expected.txt
                if($lines.Count -ne 16 -or $baseline.Count -ne 16){throw 'Missing matchup'}
                foreach($index in 0..15){
                    if($lines[$index] -cne $baseline[$index]){throw "Matchup changed at $index"}
                }
                $repeat=& $Lua replay-v66.spec.lua
                if($LASTEXITCODE -ne 0 -or (Compare-Object $lines $repeat -SyncWindow 0)){throw 'Unstable V88 replay'}
            } elseif (!($lines -match '^PASS')) {throw "Missing success marker in $log"}
            Write-Output "PASS $suite ($log)"
        }
    }
    if ($StudioOnly -and !$Studio.Count) {throw 'Specify -Studio with the suite names'}
    if ($Studio.Count -and !$StudioExe) {
        $StudioExe=(Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\version-*\RobloxStudioBeta.exe" -File |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
    }
    $markers=@{shards='ShardCheck PASS';polish='PolishCheck PASS';pace='PaceCheck PASS';dragonmatch='DragonMatchCheck PASS';drake='DrakeCheck PASS';dragon='DragonCheck PASS';coconut='CoconutCheck PASS';fallback='FallbackCheck PASS';season='SEASON RESULT PASS';cast='CastCheck PASS';league='LeagueCheck PASS';feel='FeelCheck PASS';quickplay='QuickCheck PASS';ranged='RangedCheck PASS';steer='STEER RESULT PASS';melondual='MELONDUAL RESULT PASS';melon='MelonCheck PASS';dunk='DunkCheck PASS';faces='FaceCheck PASS';showcase='ScreeningCheck PASS';show='GardenShowCheck PASS';art='CourtArtCheck PASS';surface='CourtSurfaceCheck PASS';visual='CourtVisualCheck PASS';match='CourtPracticeCheck PASS';nut='CourtNutCheck PASS'
        elements='CourtElementCheck PASS';audio='CourtAudioCheck PASS';dual='DUAL RESULT PASS';compare='COMPARESERVER PASS'}
    foreach ($suite in $Studio) {
        $place=if($suite -eq 'showcase'){ (Resolve-Path 'PlantDuel-V88-Showcase.rbxlx').Path }
            elseif($suite -in 'quickplay','ranged','feel','league','cast','fallback','coconut','dragon','drake','dunk'){ (Resolve-Path 'PlantDuel-V88-Practice.rbxlx').Path }
            else { (Resolve-Path 'PlantDuel-Highlands-V88.rbxlx').Path }
        if (Test-Path -LiteralPath "$place.lock") {throw 'Close the V88 test place before starting another Studio run'}
        $source=(Resolve-Path "studio-$suite.spec.luau").Path
        $log=Join-Path $PSScriptRoot "studio-$suite.v88.log"
        $started=Get-Date
        $arguments=@('--task','RunScript','--localPlaceFile',('"{0}"' -f $place),
            '--runScriptFile',('"{0}"' -f $source),'--outputFile',('"{0}"' -f $log),'--quitAfterExecution')
        $job=Start-Process -FilePath $StudioExe -ArgumentList $arguments -WindowStyle Hidden -PassThru
        if (!$job.WaitForExit(175000)) {throw "Studio $suite timeout"}
        if ($job.ExitCode -ne 0 -or !(Test-Path -LiteralPath $log) -or (Get-Item $log).LastWriteTime -lt $started) {
            throw "Studio did not return a fresh $suite log"
        }
        $lines=Get-Content -LiteralPath $log -Encoding utf8
        if ($suite -eq 'polish' -and @($lines -match '^RANGE88 ').Count -ne 6) {
            throw "Missing V88 motion samples in $log"
        }
        # studio-match deliberately exhausts the image budget in its temporary client.
        # Accept that one warning only when the full fallback field is visible.
        if ($suite -eq 'match') {
            $budget='^PlantDuel: using the tiled lawn [^\r\n]*\.MeadowCover:\d+: image budget\s*$'
            if (@($lines -match $budget).Count -ne 1 -or !($lines -match '^FALLBACKCHECK PASS 540 380\s*$')) {
                throw 'Expected the simulated image limit and all 540 grass and 380 stone tiles'
            }
            $lines=$lines -notmatch $budget
        }
        if (!($lines -match "^$($markers[$suite])") -or !($lines -match '^DONE') -or
            $lines -match '^Stack Begin|^RunService:|^PlantDuel: (no wear mesh|court mesh unavailable|using local plant parts|using the tiled lawn)|^.*(Check|SERVER) (CLIENT ERROR|ERROR|TIMEOUT)') {
            throw "Studio $suite failed, inspect $log"
        }
        $lines -match "^$($markers[$suite])"
    }
} finally {
    Pop-Location
}
