# Run from PowerShell 7. The V106 replay still guards all pairings including Pea.
param(
    [string]$Lua='fengari.cmd',
    [string]$StudioExe,
    [ValidateSet('rain','rainmatch','airstrike','drones','squad','turf','art','surface','visual','match','nut','elements','audio','compare','dual','show','showcase','faces','melon','dunk','melondual','steer','quickplay','ranged','feel','league','cast','season','fallback','coconut','dragon','drake','dragonmatch','pace','polish','shards')]
    [string[]]$Studio=@(),
    [switch]$StudioOnly, [switch]$BaselineOnly, [switch]$RecordSway
)
$ErrorActionPreference='Stop'
function Get-DuelTestPlace([string]$Suite){
    $name=if($Suite -eq 'showcase'){'PlantDuel-V107-Showcase.rbxlx'}
        elseif($Suite -in 'rain','rainmatch','airstrike','drones','squad','turf','quickplay','ranged','feel','league','cast','fallback','coconut','dragon','drake','dunk'){'PlantDuel-V107-Practice.rbxlx'}
        else {'PlantDuel-Highlands-V107.rbxlx'}
    return (Resolve-Path $name).Path
}
if ($Lua -eq 'fengari.cmd' -and (Test-Path "$PSScriptRoot/.v99-tools/node_modules/.bin/fengari.cmd")) {
    $Lua=Join-Path $PSScriptRoot '.v99-tools/node_modules/.bin/fengari.cmd'
}
Push-Location $PSScriptRoot
try {
    $places=@()
    if($StudioOnly -and !$BaselineOnly){ $places=@($Studio | ForEach-Object {Get-DuelTestPlace $_} | Sort-Object -Unique) }
    ./rain-v107.spec.ps1 -BaselineOnly:$BaselineOnly -Places $places
    if ($BaselineOnly) {return}
    if (!$StudioOnly) {
        node models-v88.cjs --v107 | Tee-Object -FilePath models.v107.log
        if ($LASTEXITCODE) {throw 'Model geometry or picker changed unexpectedly'}
        node portraits-v91.cjs | Tee-Object -FilePath portraits.v107.log
        if ($LASTEXITCODE) {throw 'Court eye fallback failed'}
        ./wasd.spec.ps1 -Lua $Lua | Tee-Object -FilePath wasd.v107.log
        foreach ($suite in 'combat','storm','rain','drones','squad','court-view','audio','courts','model','shape','spray','melon','steer','feel','garden','roster','coconut','dragon','dragon-wall','pace','shards','replay-v66') {
            $log="$suite.v107.log"
            $lines=& $Lua "$suite.spec.lua" 2>&1
            $lines | Set-Content -LiteralPath $log -Encoding utf8
            if ($LASTEXITCODE -ne 0 -or !$lines -or $lines -match 'stack traceback|assertion failed|\.lua[u]?:\d+:') {
                throw "Failed $suite, inspect $log"
            }
            if ($suite -eq 'replay-v66') {
                # No special input is sent. Every V106 matchup must match, including Pea.
                $baseline=Get-Content replay-v66.v106.log
                if($lines.Count -ne 16 -or $baseline.Count -ne 16){throw 'Missing matchup'}
                foreach($index in 0..15){
                    $expected=$baseline[$index]
                    if($lines[$index] -cne $expected){throw "Matchup changed at $index"}
                }
                $repeat=& $Lua replay-v66.spec.lua
                if($LASTEXITCODE -ne 0 -or (Compare-Object $lines $repeat -SyncWindow 0)){throw 'Unstable V107 replay'}
            } elseif (!($lines -match '^PASS')) {throw "Missing success marker in $log"}
            Write-Output "PASS $suite ($log)"
        }
        $feedback=& $Lua 'court-view.spec.lua' '--shard-feedback' 2>&1
        $feedback | Set-Content -LiteralPath 'shard-feedback.v107.log' -Encoding utf8
        if ($LASTEXITCODE -ne 0 -or !($feedback -match '^PASS V94 offline') -or $feedback -match 'stack traceback'){
            throw 'Failed combined shard feedback, inspect shard-feedback.v107.log'
        }
        Write-Output 'PASS shard-feedback (shard-feedback.v107.log)'
        $breath=& $Lua 'court-view.spec.lua' '--dragon-feedback' 2>&1
        $breath | Set-Content -LiteralPath 'dragon-feedback.v107.log' -Encoding utf8
        if ($LASTEXITCODE -ne 0 -or !($breath -match '^PASS V96 offline') -or $breath -match 'stack traceback'){
            throw 'Failed dragon feedback, inspect dragon-feedback.v107.log'
        }
        Write-Output 'PASS dragon-feedback (dragon-feedback.v107.log)'
    }
    if ($StudioOnly -and !$Studio.Count) {throw 'Specify -Studio with the suite names'}
    if ($Studio.Count -and !$StudioExe) {
        $StudioExe=(Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\version-*\RobloxStudioBeta.exe" -File |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
    }
    $markers=@{rain='RainCheck PASS';rainmatch='RainMatchCheck PASS';airstrike='AirstrikeCheck PASS';drones='DroneCheck PASS';squad='SquadCheck PASS';shards='ShardCheck PASS';polish='PolishCheck PASS';pace='PaceCheck PASS';dragonmatch='DragonMatchCheck PASS';drake='DrakeCheck PASS';dragon='DragonCheck PASS';coconut='CoconutCheck PASS';fallback='FallbackCheck PASS';season='SEASON RESULT PASS';cast='CastCheck PASS';league='LeagueCheck PASS';feel='FeelCheck PASS';quickplay='QuickCheck PASS';ranged='RangedCheck PASS';steer='STEER RESULT PASS';melondual='MELONDUAL RESULT PASS';melon='MelonCheck PASS';dunk='DunkCheck PASS';faces='FaceCheck PASS';showcase='ScreeningCheck PASS';show='GardenShowCheck PASS';art='CourtArtCheck PASS';surface='CourtSurfaceCheck PASS';visual='CourtVisualCheck PASS';match='CourtPracticeCheck PASS';nut='CourtNutCheck PASS'
        elements='CourtElementCheck PASS';audio='CourtAudioCheck PASS';dual='DUAL RESULT PASS';compare='COMPARESERVER PASS'}
    $markers.turf='TurfCheck PASS'
    foreach ($suite in $Studio) {
        $place=Get-DuelTestPlace $suite
        if (Test-Path -LiteralPath "$place.lock") {throw 'Close the V107 test place before starting another Studio run'}
        $source=if ($suite -eq 'squad') {(Resolve-Path "studio-squad-v101.spec.luau").Path} elseif ($suite -in 'drones','airstrike') {(Resolve-Path "studio-$suite-v105.spec.luau").Path} elseif ($suite -in 'rain','rainmatch') {(Resolve-Path "studio-$suite-v107.spec.luau").Path} else {(Resolve-Path "studio-$suite.spec.luau").Path}
        $log=Join-Path $PSScriptRoot "studio-$suite.v107.log"
        if ($suite -eq 'polish') {
            # Keep the optional motion capture out of the ordinary regression log and the place.
            $folder=New-Item -ItemType Directory -Force (Join-Path $PSScriptRoot '.v107-tools')
            $hook='game:GetService("StarterPlayer").StarterPlayerScripts.DuelClient:SetAttribute("V91Portrait",true)'
            $hook+="`n"+$hook.Replace("V91Portrait","V97Palette")
            if ($RecordSway) { $hook+="`n"+$hook.Replace("V91Portrait","V89RecordSway") }
            $spec=[IO.File]::ReadAllText($source)
            $source=Join-Path $folder.FullName 'capture.luau'
            [IO.File]::WriteAllText($source,$hook+"`n"+$spec)
            if ($RecordSway) { $log=Join-Path $PSScriptRoot 'studio-sway.v107.log' }
        }
        $started=Get-Date
        $arguments=@('--task','RunScript','--localPlaceFile',('"{0}"' -f $place),
            '--runScriptFile',('"{0}"' -f $source),'--outputFile',('"{0}"' -f $log),'--quitAfterExecution')
        $job=Start-Process -FilePath $StudioExe -ArgumentList $arguments -WindowStyle Hidden -PassThru
        if (!$job.WaitForExit(225000)) {
            # A Studio login prompt cannot execute RunScript. Close only the
            # still idle test process we launched, never a loaded project.
            $job.Refresh()
            if (!$job.HasExited -and $job.MainWindowTitle -eq 'Roblox Studio' -and
                !(Test-Path -LiteralPath "$place.lock") -and !(Test-Path -LiteralPath $log)) {
                [void]$job.CloseMainWindow()
            }
            throw "Studio $suite timeout"
        }
        if ($job.ExitCode -ne 0 -or !(Test-Path -LiteralPath $log) -or (Get-Item $log).LastWriteTime -lt $started) {
            throw "Studio did not return a fresh $suite log"
        }
        $lines=Get-Content -LiteralPath $log -Encoding utf8
        if ($suite -eq 'polish' -and (@($lines -match '^RANGE88 ').Count -ne 6 -or @($lines -match '^SWAY89 ').Count -ne 18 -or @($lines -match '^CONTACT90 ').Count -ne 5)) {
            throw "Missing V107 motion samples in $log"
        }
        if ($suite -eq 'polish' -and $RecordSway -and @($lines -match '^TAKE89 ').Count -ne 540) {
            throw "Incomplete motion capture in $log"
        }
        if ($suite -eq 'polish' -and (@($lines -match '^LOOK91 ').Count -ne 42 -or !($lines -match '^PALETTE97 PASS'))) {
            throw "Incomplete V107 portraits in $log"
        }
        # studio-match deliberately exhausts the image budget in its temporary client.
        # Accept that one warning only when the full fallback field is visible.
        if ($suite -eq 'match') {
            $budget='^PlantDuel: using the tiled lawn [^\r\n]*\.MeadowCover:\d+: image budget\s*$'
            # Every local client must run the fallback check and finish the
            # battle. An earlier client's PASS cannot certify a later one.
            $runs=@($lines -match $budget).Count
            if (!$runs) {throw "No simulated image limit in $log"}
            foreach ($proof in '^FALLBACKCHECK PASS 540 380\s*$','^PRACTICESQUAD PASS','^PRACTICEBURST PASS','^PRACTICEWALL PASS','^PRACTICEEND PASS','^CourtPracticeCheck PASS','^MATCHSERVER PASS') {
                if (@($lines -match $proof).Count -ne $runs){throw "Missing $proof for one of $runs clients in $log"}
            }
            $lines=$lines -notmatch $budget
        }
        if (!($lines -match "^$($markers[$suite])") -or !($lines -match '^DONE') -or
            $lines -match '^Stack Begin|^RunService:|^PlantDuel: (no wear mesh|court mesh unavailable|using local plant parts|using the tiled lawn)|^.*(Check|SERVER) (CLIENT ERROR|ERROR|TIMEOUT)') {
            throw "Studio $suite failed, inspect $log"
        }
        if ($suite -eq 'polish' -and $RecordSway) {
            $lines -notmatch '^(PART89|TAKE89) ' | Set-Content -Encoding utf8 -LiteralPath (Join-Path $PSScriptRoot 'studio-polish.v107.log')
        }
        $lines -match "^$($markers[$suite])"
    }
} finally {
    Pop-Location
}
