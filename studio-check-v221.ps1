param([ValidateSet('solar','practice','stage','bag','probe','bench','sound')][string]$Take='solar')
$ErrorActionPreference='Stop'
$studio=(Get-ChildItem -Path (Join-Path $env:LOCALAPPDATA 'Roblox\Versions\version-*\RobloxStudioBeta.exe') -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
if(!$studio){throw 'Studio not found'}
$place=@{sound='PlantDuel-V221-Practice';bench='PlantDuel-V221-Practice';probe='PlantDuel-V221-Practice';solar='PlantDuel-Highlands-V221';practice='PlantDuel-V221-Practice';stage='PlantDuel-V221-Showcase';bag='PlantDuel-V221-Backpack'}[$Take]
$folder=Join-Path $PSScriptRoot 'work\FirePea221\shipped'
[void][IO.Directory]::CreateDirectory($folder)
$source=Join-Path $PSScriptRoot $(if($Take -eq "sound"){"studio-sound-v221.spec.luau"}elseif($Take -eq "bench"){"studio-bench-v221.spec.luau"}elseif($Take -eq "probe"){"studio-probe-v216.spec.luau"}elseif($Take -eq "solar"){"studio-solar-v216.spec.luau"}elseif($Take -eq "practice"){"studio-practice-v216.spec.luau"}elseif($Take -eq "bag"){"studio-bag-v216.spec.luau"}else{"studio-stage-v216.spec.luau"})
$log=Join-Path $folder "$Take.log"
$file=Join-Path $folder "$Take.rbxlx"
if(Test-Path -LiteralPath "$file.lock"){throw "Already open $file"}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot "$place.rbxlx") -Destination $file
$arguments=@('--task','RunScript','--localPlaceFile',('"{0}"' -f $file),'--runScriptFile',('"{0}"' -f $source),'--outputFile',('"{0}"' -f $log),'--quitAfterExecution')
$start=Get-Date
$job=Start-Process -FilePath $studio -ArgumentList $arguments -WindowStyle Hidden -PassThru
if(!$job.WaitForExit(540000)){throw "Session timeout $Take"}
if(!(Test-Path -LiteralPath $log) -or (Get-Item -LiteralPath $log).LastWriteTime -lt $start){throw "No output $log"}
Select-String -LiteralPath $log -Pattern '^SOLAR |Error|ERROR|fallback|\.luau:' -Encoding utf8 | Select-Object -Last 24 | ForEach-Object { $_.Line.Substring(0,[Math]::Min(280,$_.Line.Length)) }
if(Select-String -LiteralPath $log -Pattern 'Failed to load sound .*FirePea|Failed to load sound .*PlantDuelV221/|unexpected error while invoking callback|^ReplicatedStorage\..*:\d+: |^(SOLAR|FROST) (TEST|SERVER) ERROR' -Quiet){throw "Runtime error $log"}
if(!(Select-String -LiteralPath $log -Pattern '^(SOLAR|FROST) (TEST|SERVER)\s+PASS' -Quiet)){Get-Content -LiteralPath $log -Tail 10;throw "No clean pass $log"}
