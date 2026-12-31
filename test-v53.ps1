# Run from PowerShell 7. The saved V41 fingerprints must never be regenerated from V53.
param(
    [string]$Lua='fengari.cmd',
    [string]$StudioExe,
    [ValidateSet('art','surface','visual','match','nut','elements','audio','compare','dual')]
    [string[]]$Studio=@(),
    [switch]$StudioOnly
)
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $place=(Resolve-Path 'PlantDuel-Highlands-V53.rbxlx').Path
    if (!$StudioOnly) {
        ./highlands.spec.ps1 | Tee-Object -FilePath highlands.v53.log
        foreach ($suite in 'combat','court-view','audio','courts','model','shape','spray','replay') {
            $log="$suite.v53.log"
            $lines=& $Lua "$suite.spec.lua" 2>&1
            $lines | Set-Content -LiteralPath $log -Encoding utf8
            if ($LASTEXITCODE -ne 0 -or !$lines -or $lines -match 'stack traceback|assertion failed|\.lua[u]?:\d+:') {
                throw "Failed $suite, inspect $log"
            }
            if ($suite -eq 'replay') {
                foreach ($baseline in 'replay.v41.log','replay.v42.log','replay.v43.log','replay.v44.log','replay.v45.log','replay.v46.log','replay.v47.log','replay.v48.log','replay.v49.log','replay.v50.log','replay.v51.log','replay.v52.log') {
                    if ($lines.Count -ne 9 -or (Compare-Object (Get-Content $baseline) $lines -SyncWindow 0)) {
                        throw "V53 replay results differ from $baseline"
                    }
                }
            } elseif (!($lines -match '^PASS')) {throw "Missing success marker in $log"}
            Write-Output "PASS $suite ($log)"
        }
    }
    if ($StudioOnly -and !$Studio.Count) {throw 'Specify -Studio with the suite names'}
    if ($Studio.Count -and !$StudioExe) {
        $StudioExe=(Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\version-*\RobloxStudioBeta.exe" -File |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
    }
    $markers=@{art='CourtArtCheck PASS';surface='CourtSurfaceCheck PASS';visual='CourtVisualCheck PASS';match='CourtPracticeCheck PASS';nut='CourtNutCheck PASS'
        elements='CourtElementCheck PASS';audio='CourtAudioCheck PASS';dual='DUAL RESULT PASS';compare='COMPARESERVER PASS'}
    foreach ($suite in $Studio) {
        if (Test-Path -LiteralPath "$place.lock") {throw 'Close the V53 test place before starting another Studio run'}
        $source=(Resolve-Path "studio-$suite.spec.luau").Path
        $log=Join-Path $PSScriptRoot "studio-$suite.v53.log"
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
            $lines -match '^Stack Begin|^RunService:|^.*(Check|SERVER) (CLIENT ERROR|ERROR|TIMEOUT)') {
            throw "Studio $suite failed, inspect $log"
        }
        $lines -match "^$($markers[$suite])"
    }
} finally {
    Pop-Location
}
