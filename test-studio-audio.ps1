# Exercise fresh Studio versions under the project only. The marker is never executed.
$ErrorActionPreference='Stop'
$before=$env:LOCALAPPDATA
try {
    $root=Join-Path $PSScriptRoot ('work\StudioAudio\fixture-'+[Guid]::NewGuid().ToString('N'))
    $env:LOCALAPPDATA=$root
    $versions=Join-Path $root 'Roblox\Versions'
    foreach($name in 'old','current') {
        $app=Join-Path $versions "version-$name"
        $sounds=Join-Path $app 'content\sounds'
        [void][IO.Directory]::CreateDirectory($sounds)
        $marker=Join-Path $app 'RobloxStudioBeta.exe'
        [IO.File]::WriteAllText($marker,'marker')
        if ($name -eq 'old') {
            (Get-Item -LiteralPath $marker).LastWriteTime=(Get-Date).AddDays(-1)
            $previous=$sounds
        }
    }
    $launch=Join-Path $PSScriptRoot 'open-practice.ps1'
    & $launch -CheckOnly
    if(Get-ChildItem -LiteralPath $previous){throw 'Changed the old installation'}
    $files=@(Get-ChildItem -LiteralPath $sounds -File -Recurse -Filter '*.wav')
    if($files.Count -ne 371){throw "Expected 371 including legacy files, got $($files.Count)"}
    $again=$files | ForEach-Object {$_.FullName+' '+$_.LastWriteTimeUtc.Ticks}
    & $launch -CheckOnly -Version 221
    & $launch -CheckOnly -Version 220
    & $launch -CheckOnly -Version 219
    & $launch -CheckOnly -Version 218
    & $launch -CheckOnly -Version 217
    & $launch -CheckOnly -Version 215
    & $launch -CheckOnly -Version 206
    $after=Get-ChildItem -LiteralPath $sounds -File -Recurse -Filter '*.wav' | ForEach-Object {$_.FullName+' '+$_.LastWriteTimeUtc.Ticks}
    if(Compare-Object $again $after){throw 'Replaced existing sound files'}
    foreach($bank in 206,208,210,213,214,216,219,221,222) {
        $count=if ($bank -ge 219){29}elseif($bank -ge 210){25}else{24}
        if(@(Get-ChildItem -LiteralPath (Join-Path $sounds "PlantDuelV$bank") -Filter '*.wav').Count -ne $count){throw "Missing bank $bank"}
    }
    Write-Output 'PASS new version, complete bank, old version untouched, repeat check'
    $bad=Join-Path $sounds 'PlantDuelV207\noctWall.wav'
    [IO.File]::WriteAllText($bad,'private fixture')
    $caught=$false
    try { & $launch -CheckOnly }
    catch {
        if ($_.Exception.Message -notlike '*Different file already installed noctWall.wav*') {throw}
        $caught=$true
    }
    if(!$caught -or [IO.File]::ReadAllText($bad) -ne 'private fixture'){throw 'Conflict not protected'}
    Write-Output 'PASS differing sound retained and startup stopped'
    $isolated=Join-Path $versions 'version-isolated'
    $single=Join-Path $isolated 'content\sounds'
    [void][IO.Directory]::CreateDirectory($single)
    $only=Join-Path $isolated 'RobloxStudioBeta.exe'
    [IO.File]::WriteAllText($only,'marker')
    & (Join-Path $PSScriptRoot 'install-studio-audio.ps1') -StudioExe $only -OnlySolar | Out-Null
    if (@(Get-ChildItem -LiteralPath $single -File -Recurse).Count -ne 29) {throw 'Standalone package changed'}
    Write-Output 'PASS standalone solar bank contains 29 cues'
} finally {
    $env:LOCALAPPDATA=$before
}
