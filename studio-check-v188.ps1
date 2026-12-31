param([ValidateSet('Dawn','Night','practice','show','mobile','nomesh','cards')][string[]]$Take=@('Dawn','Night','practice','show'),[string]$StudioExe,[switch]$Staging)
$ErrorActionPreference='Stop'
if(!$StudioExe){
    $StudioExe=(Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\version-*\RobloxStudioBeta.exe" -File |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
}
if(!(Test-Path -LiteralPath $StudioExe -PathType Leaf) -or (Split-Path $StudioExe -Leaf) -ne 'RobloxStudioBeta.exe'){throw 'Studio not found'}
[void][IO.Directory]::CreateDirectory((Join-Path $PSScriptRoot "V188-review"))
foreach($which in $Take){
    $place=if($which -in 'mobile','nomesh'){'PlantDuel-V188-Backpack'}elseif($which -eq 'practice'){'PlantDuel-V188-Practice'}elseif($which -eq 'show'){'PlantDuel-V188-Showcase'}else{'PlantDuel-Highlands-V188'}
    $suffix=if($which -eq 'Dawn'){''}else{'-'+$which.ToLowerInvariant()}
    $place=Join-Path $PSScriptRoot "$place.rbxlx"
    $source=Join-Path $PSScriptRoot "studio-frost$suffix-v188.spec.luau"
    $log=Join-Path $PSScriptRoot "studio-frost-ready-$which.v188.log"
    if($which -eq 'cards'){
        $place=Join-Path $PSScriptRoot "V188-review/cards.rbxlx"
        if(Test-Path -LiteralPath "$place.lock"){throw "Already open $place"}
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot "PlantDuel-V188-Backpack.rbxlx") -Destination $place
    }
    if($which -eq 'nomesh'){
        $source=Join-Path $PSScriptRoot "V188-review/nomesh.spec.luau"
        $mobile=[IO.File]::ReadAllText((Join-Path $PSScriptRoot "studio-frost-mobile-v188.spec.luau"))
        if(!$mobile.Contains('"TestBlocked",false')){throw 'Permission test missing'}
        [IO.File]::WriteAllText($source,$mobile.Replace('"TestBlocked",false','"TestBlocked",true'))
        $place=Join-Path $PSScriptRoot "V188-review/nomesh.rbxlx"
        if(Test-Path -LiteralPath "$place.lock"){throw "Already open $place"}
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot "PlantDuel-V188-Backpack.rbxlx") -Destination $place
    }
    if($which -eq "Night" -and !$Staging){
        # Load a byte-identical place for the second camera without opening
        # an existing Studio window or changing the player's open session.
        $copy=Join-Path $PSScriptRoot 'V188-review/Night-final.rbxlx'
        if(Test-Path -LiteralPath "$copy.lock"){throw "Already open $copy"}
        Copy-Item -LiteralPath $place -Destination $copy
        if((Get-FileHash -LiteralPath $copy).Hash -ne (Get-FileHash -LiteralPath $place).Hash){throw 'Night copy differs'}
        $place=$copy
    }
    if($Staging){
        $place=Join-Path $PSScriptRoot "V188-review/$which.rbxlx"
        $log=Join-Path $PSScriptRoot "V188-review/test-$which.log"
    }
    if(Test-Path -LiteralPath "$place.lock"){throw "Already open $place"}
    $arguments=@('--task','RunScript','--localPlaceFile',('"{0}"' -f $place),
        '--runScriptFile',('"{0}"' -f $source),'--outputFile',('"{0}"' -f $log),'--quitAfterExecution')
    $when=Get-Date
    $job=Start-Process -FilePath $StudioExe -ArgumentList $arguments -WindowStyle Hidden -PassThru
    if(!$job.WaitForExit(306000)){throw "Studio timeout $which PID $($job.Id)"}
    if(!(Test-Path -LiteralPath $log) -or (Get-Item -LiteralPath $log).LastWriteTime -lt $when){throw "No fresh output for $which"}
    $lines=Get-Content -LiteralPath $log -Encoding UTF8 -Tail 14
    # Studio may append late texture requests after disconnecting. Require a
    # fresh test result, reject an actual failure, and report these separately.
    $events=Select-String -LiteralPath $log -Pattern '^(FROST SERVER|FROST QUICK|STAGE TEST|FROST TEST|QUICK test) +(PASS|ERROR|FAIL|TIMEOUT)' -Encoding UTF8
    if(!$events -or $events.Line -match '^(FROST SERVER|FROST QUICK|STAGE TEST|FROST TEST|QUICK test) +(ERROR|FAIL|TIMEOUT)'){throw "Check $log"}
    $lines | Where-Object { $_ -notmatch '^FROST(ARC|POSE|FOG|SHOT)' } | ForEach-Object { $_.Substring(0,[Math]::Min(200,$_.Length)) }
    if(!($lines -match '^(FROST SERVER|FROST QUICK|STAGE TEST|FROST TEST|QUICK test) +PASS')){ $events.Line | Select-Object -Last 1 }
}