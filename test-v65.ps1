# Run from PowerShell 7. The saved V41 fingerprints must never be regenerated from V65.
param(
    [string]$Lua='fengari.cmd',
    [string]$StudioExe,
    [ValidateSet('art','surface','visual','match','nut','elements','audio','compare','dual','show','showcase','faces','melon','melondual','steer','quickplay')]
    [string[]]$Studio=@(),
    [switch]$StudioOnly
)
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $place=(Resolve-Path 'PlantDuel-Highlands-V65.rbxlx').Path
    if (!$StudioOnly) {
        ./highlands.spec.ps1 | Tee-Object -FilePath highlands.v65.log
        ./cards.spec.ps1 -Lua $Lua | Tee-Object -FilePath cards.v65.log
        ./wasd.spec.ps1 -Lua $Lua | Tee-Object -FilePath wasd.v65.log
        foreach ($suite in 'combat','court-view','audio','courts','model','shape','spray','melon','steer','replay') {
            $log="$suite.v65.log"
            $lines=& $Lua "$suite.spec.lua" 2>&1
            $lines | Set-Content -LiteralPath $log -Encoding utf8
            if ($LASTEXITCODE -ne 0 -or !$lines -or $lines -match 'stack traceback|assertion failed|\.lua[u]?:\d+:') {
                throw "Failed $suite, inspect $log"
            }
            if ($suite -eq 'replay') {
                $baseline=Get-Content replay.v58.log
                if($lines.Count -ne 9){throw 'Missing matchup'}
                foreach($index in 0..8){
                    if($lines[$index] -cne $baseline[$index]){throw "Matchup changed at $index"}
                }
                $repeat=& $Lua replay.spec.lua
                if($LASTEXITCODE -ne 0 -or (Compare-Object $lines $repeat -SyncWindow 0)){throw 'Unstable V65 replay'}
            } elseif (!($lines -match '^PASS')) {throw "Missing success marker in $log"}
            Write-Output "PASS $suite ($log)"
        }
    }
    if ($StudioOnly -and !$Studio.Count) {throw 'Specify -Studio with the suite names'}
    if ($Studio.Count -and !$StudioExe) {
        $StudioExe=(Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\version-*\RobloxStudioBeta.exe" -File |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
    }
    $markers=@{quickplay='QuickCheck PASS';steer='STEER RESULT PASS';melondual='MELONDUAL RESULT PASS';melon='MelonCheck PASS';faces='FaceCheck PASS';showcase='ScreeningCheck PASS';show='GardenShowCheck PASS';art='CourtArtCheck PASS';surface='CourtSurfaceCheck PASS';visual='CourtVisualCheck PASS';match='CourtPracticeCheck PASS';nut='CourtNutCheck PASS'
        elements='CourtElementCheck PASS';audio='CourtAudioCheck PASS';dual='DUAL RESULT PASS';compare='COMPARESERVER PASS'}
    foreach ($suite in $Studio) {
        $place=if($suite -eq 'showcase'){ (Resolve-Path 'PlantDuel-V65-Showcase.rbxlx').Path }
            elseif($suite -eq 'quickplay'){ (Resolve-Path 'PlantDuel-V65-Practice.rbxlx').Path }
            else { (Resolve-Path 'PlantDuel-Highlands-V65.rbxlx').Path }
        if (Test-Path -LiteralPath "$place.lock") {throw 'Close the V65 test place before starting another Studio run'}
        $source=(Resolve-Path "studio-$suite.spec.luau").Path
        $log=Join-Path $PSScriptRoot "studio-$suite.v65.log"
        $started=Get-Date
        $arguments=@('--task','RunScript','--localPlaceFile',('"{0}"' -f $place),
            '--runScriptFile',('"{0}"' -f $source),'--outputFile',('"{0}"' -f $log),'--quitAfterExecution')
        $job=Start-Process -FilePath $StudioExe -ArgumentList $arguments -WindowStyle Hidden -PassThru
        if (!$job.WaitForExit(135000)) {throw "Studio $suite timeout"}
        if ($job.ExitCode -ne 0 -or !(Test-Path -LiteralPath $log) -or (Get-Item $log).LastWriteTime -lt $started) {
            throw "Studio did not return a fresh $suite log"
        }
        $lines=Get-Content -LiteralPath $log -Encoding utf8
        if (!($lines -match "^$($markers[$suite])") -or !($lines -match '^DONE') -or
            $lines -match '^Stack Begin|^RunService:|^PlantDuel: (no wear mesh|court mesh unavailable|using local plant parts|using the tiled lawn)|^.*(Check|SERVER) (CLIENT ERROR|ERROR|TIMEOUT)') {
            throw "Studio $suite failed, inspect $log"
        }
        $lines -match "^$($markers[$suite])"
    }
} finally {
    Pop-Location
}
