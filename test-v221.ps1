param([switch]$Suite,[switch]$NoPlace)
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $lua=Join-Path $PSScriptRoot '.v99-tools/node_modules/.bin/fengari.cmd'
    $logs=Join-Path $PSScriptRoot 'work/FirePea221/checks'
    [void][IO.Directory]::CreateDirectory($logs)
    if(!$NoPlace){
        $record=Get-Content -LiteralPath V220-frost.md -Raw
        foreach($base in 'PlantDuel-Highlands-V220.rbxlx','PlantDuel-V220-Backpack.rbxlx','PlantDuel-V220-Practice.rbxlx','PlantDuel-V220-Showcase.rbxlx'){
            if(!$record.Contains((Get-FileHash -LiteralPath $base).Hash)){throw "Unexpected change to $base"}
            $name=$base.Replace('220','221')
            $previous=[xml][IO.File]::ReadAllText((Join-Path $PSScriptRoot $base))
            $xml=[xml][IO.File]::ReadAllText((Join-Path $PSScriptRoot $name))
            if($xml.SelectNodes("//Item[Properties/ProtectedString]").Count -ne 76){throw "Script manifest changed in $name"}
            foreach($file in Get-ChildItem -Path src -Filter '*.luau'){
                # Archived raw wave samples. Neither V220 nor V221 imports this file.
                if($file.BaseName -eq 'PeaClips'){continue}
                $key=$file.BaseName
                $path=$file.FullName
                if ($key -eq 'Duel.client') {
                    $key='DuelClient'
                    if($name -match 'Showcase'){ $path=Join-Path $PSScriptRoot 'preview-show.luau' }
                }elseif($key -eq 'Duel.server'){ $key='Duel' }
                elseif($key.EndsWith('.client')){ $key=$key.Replace('.client','') }
                $src=$xml.SelectSingleNode("//Item[Properties/string='$key']/Properties/ProtectedString")
                $expected=[IO.File]::ReadAllText($path).Replace("`r`n","`n")
                if($key -eq 'Duel' -and $name -match 'Backpack'){$expected=$expected.Replace('local openBackpack = false','local openBackpack = true')}
                if($key -eq 'Duel' -and $name -match 'Practice' -and $src.InnerText.StartsWith($expected)){$expected=$previous.SelectSingleNode("//Item[Properties/string='Duel']/Properties/ProtectedString").InnerText}
                if(!$src -or $src.InnerText -cne $expected){throw "$name mismatched $key"}
                if($key -notin 'FirePeaFX','CourtAudio'){
                    $old=$previous.SelectSingleNode("//Item[Properties/string='$key']/Properties/ProtectedString")
                    if(!$old -or $src.InnerText -cne $old.InnerText){throw "$name unexpected change in $key"}
                }
            }
            Write-Output "PASS $name sources and V220 hash"
        }
    }
    $fixtures=[ordered]@{
        'solar-poses-v210'=@('verify-poses-v210.cjs','poses.lua')
        'solar-pool-v210'=@('verify-pool-v210.cjs','solar-pool.lua')
        'solar-camera-v210'=@('solar-camera-v210.cjs','solar-camera.lua')
        'solar-stress-v210'=@('solar-stress-v210.cjs','solar-stress.lua')
    }
    foreach($id in $fixtures.Keys){
        $source=[IO.File]::ReadAllText((Join-Path $PSScriptRoot $fixtures[$id][0]))
        $source.Replace('work/FirePea210/tests','work/FirePea221/checks') | node -
        if($LASTEXITCODE){throw "Failed to generate $id"}
    }
    $items=@($fixtures.Keys)+@('winter-voices-v215','winter-v215','solar-ask-v205','solar-reveal-v205','solar-surge-v210','solar-game-v205','solar-render-v205','backpack','roster','garden')
    if($Suite){
        $items+=@('nutguard','spiral-v118','coconut','shards','shard-feedback','ultimate-v115','pace','frost-v170','frost-body-v167','frost-impact-v169','frost-five-v173','frost-swap-v174','frost-winter-v220','frost-glacier-v176','frost-swan-v177','frost-priority-v180','frost-trio-v180','frost-veil-v215','frost-bean-v183','double-bean-v184','nut-aegis-v185','combat','serpent','storm','rain','drones','squad','court-view','audio','courts','model','shape','spray','melon','steer','feel','dragon','dragon-wall','replay-v66','dragon-feedback')
    }
    $verify=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'verify-scars-v219.cjs'))
    $verify.Replace('work/FirePea219/','work/FirePea221/') | node - | Set-Content -Encoding utf8 (Join-Path $logs 'solar-scars-v219.txt')
    if($LASTEXITCODE){ throw 'V219 scars' }
    Write-Output 'PASS solar-scars-v219'
    $audio=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'verify-mix-v216.cjs'))
    $audio.Replace('work/FirePea216/tests','work/FirePea221/checks') | node - | Set-Content -Encoding utf8 (Join-Path $logs 'solar-mix-v216.txt')
    if($LASTEXITCODE){throw 'V216 mix'}
    Write-Output 'PASS solar-mix-v216'
    node verify-contact-v221.cjs | Set-Content -Encoding utf8 (Join-Path $logs 'solar-contact-v221.txt')
    if($LASTEXITCODE){throw 'V221 spatial layers'}
    Write-Output 'PASS solar-contact-v221'
    node solar-sfx-v221.cjs --check-bank | Set-Content -Encoding utf8 (Join-Path $logs 'solar-library-v221.txt')
    if($LASTEXITCODE){throw 'V221 audio bank'}
    Write-Output 'PASS solar-library-v221'
    $failed=@()
    foreach($id in $items){
        $lines=if($fixtures.Contains($id)){ & $lua (Join-Path $logs $fixtures[$id][1]) 2>&1 }elseif($id.EndsWith('-feedback')){ & $lua 'court-view.spec.lua' "--$id" 2>&1 }else{ & $lua "$id.spec.lua" 2>&1 }
        $lines | Set-Content -LiteralPath (Join-Path $logs "$id.txt") -Encoding utf8
        if($LASTEXITCODE -or !$lines -or $lines -match 'stack traceback|assertion failed|\.lua[u]?:\d+:' -or
            ($id -eq 'replay-v66' -and (Compare-Object (Get-Content replay-v66.v184.expected.log) $lines -SyncWindow 0)) -or
            ($id -ne 'replay-v66' -and !($lines -match '^PASS'))){
            $failed+=$id
            Write-Output "FAIL $id"
        }else{ Write-Output "PASS $id" }
    }
    if($failed){throw "Review $failed"}
}finally{Pop-Location}
