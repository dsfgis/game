param([ValidateSet('Dawn','Night','practice','show')][string[]]$Take=@('Dawn','Night','practice','show'),[string]$StudioExe,[switch]$Staging)
$ErrorActionPreference='Stop'
if(!$StudioExe){
    $StudioExe=(Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\version-*\RobloxStudioBeta.exe" -File |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
}
if(!(Test-Path -LiteralPath $StudioExe -PathType Leaf) -or (Split-Path $StudioExe -Leaf) -ne 'RobloxStudioBeta.exe'){throw 'Studio not found'}
foreach($which in $Take){
    $place=if($which -eq 'practice'){'PlantDuel-V178-Practice'}elseif($which -eq 'show'){'PlantDuel-V178-Showcase'}else{'PlantDuel-Highlands-V178'}
    $suffix=if($which -eq 'Dawn'){''}else{'-'+$which.ToLowerInvariant()}
    $place=Join-Path $PSScriptRoot "$place.rbxlx"
    $source=Join-Path $PSScriptRoot "studio-frost$suffix-v178.spec.luau"
    $log=Join-Path $PSScriptRoot "studio-frost-ready-$which.v178.log"
    if($Staging){
        $place=Join-Path $PSScriptRoot "V178-review/$which.rbxlx"
        $log=Join-Path $PSScriptRoot "V178-review/test-$which.log"
    }
    if(Test-Path -LiteralPath "$place.lock"){throw "Already open $place"}
    $arguments=@('--task','RunScript','--localPlaceFile',('"{0}"' -f $place),
        '--runScriptFile',('"{0}"' -f $source),'--outputFile',('"{0}"' -f $log),'--quitAfterExecution')
    $when=Get-Date
    $job=Start-Process -FilePath $StudioExe -ArgumentList $arguments -WindowStyle Hidden -PassThru
    if(!$job.WaitForExit(244000)){throw "Studio timeout $which PID $($job.Id)"}
    if(!(Test-Path -LiteralPath $log) -or (Get-Item -LiteralPath $log).LastWriteTime -lt $when){throw "No fresh output for $which"}
    $lines=Get-Content -LiteralPath $log -Tail 14
    $lines | Where-Object { $_ -notmatch '^FROST(ARC|POSE|FOG|SHOT)' } | ForEach-Object { $_.Substring(0,[Math]::Min(200,$_.Length)) }
    if(!($lines -match '^(FROST SERVER|FROST QUICK|STAGE TEST|FROST TEST|QUICK test) +PASS')){throw "Check $log"}
}