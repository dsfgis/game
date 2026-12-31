param([ValidateSet('lake','practice','stage','bag','combat')][string]$Take='lake')
$ErrorActionPreference='Stop'
$studio=(Get-ChildItem -Path (Join-Path $env:LOCALAPPDATA 'Roblox\Versions\version-*\RobloxStudioBeta.exe') -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
if(!$studio){throw 'Studio not found'}
$place=@{combat='PlantDuel-Highlands-V218';lake='PlantDuel-Highlands-V218';practice='PlantDuel-V218-Practice';stage='PlantDuel-V218-Showcase';bag='PlantDuel-V218-Backpack'}[$Take]
$folder=Join-Path $PSScriptRoot 'work\Frost218\verified'
[void][IO.Directory]::CreateDirectory($folder)
$source=Join-Path $PSScriptRoot $(if($Take -eq "lake"){"studio-lake-v218.spec.luau"}elseif($Take -eq "practice"){"studio-frost-practice-v211.spec.luau"}elseif($Take -eq "stage"){"studio-stage-v207.spec.luau"}else{"studio-bag-v198.spec.luau"})
if($Take -eq "combat"){
    & node (Join-Path $PSScriptRoot 'studio-v218-frames.cjs')
    if($LASTEXITCODE){ throw "Combat capture unavailable" }
    $source=Join-Path $folder 'capture.luau'
}
$log=Join-Path $folder "$Take.log"
$file=Join-Path $folder "$Take.rbxlx"
if(Test-Path -LiteralPath "$file.lock"){throw "Already open $file"}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot "$place.rbxlx") -Destination $file
$arguments=@('--task','RunScript','--localPlaceFile',('"{0}"' -f $file),'--runScriptFile',('"{0}"' -f $source),'--outputFile',('"{0}"' -f $log),'--quitAfterExecution')
$start=Get-Date
$job=Start-Process -FilePath $studio -ArgumentList $arguments -WindowStyle Hidden -PassThru
if(!$job.WaitForExit(230000)){throw "Session timeout $Take"}
if(!(Test-Path -LiteralPath $log) -or (Get-Item -LiteralPath $log).LastWriteTime -lt $start){throw "No output $log"}
Select-String -LiteralPath $log -Pattern '^FROST |^LAKE|^STAGE |^SOLAR |Error|ERROR|fallback|\.luau:' -Encoding utf8 | Select-Object -Last 24 | ForEach-Object { $_.Line.Substring(0,[Math]::Min(280,$_.Line.Length)) }
if(Select-String -LiteralPath $log -Pattern 'Failed to load sound .*FirePea|Failed to load sound .*PlantDuelV(207|208|210|213|214|216)/|unexpected error while invoking callback|^ReplicatedStorage\..*:\d+: |^(FROST|SOLAR) (QUICK|TEST|SERVER) (CLIENT )?ERROR' -Quiet){throw "Runtime error $log"}
if((Get-FileHash -LiteralPath $file).Hash -ne (Get-FileHash -LiteralPath (Join-Path $PSScriptRoot "$place.rbxlx")).Hash){throw "Test scene differs from release"}
if(!(Select-String -LiteralPath $log -Pattern '^(FROST|SOLAR) (QUICK|TEST|SERVER)\s+PASS' -Quiet)){Get-Content -LiteralPath $log -Tail 10;throw "No clean pass $log"}
