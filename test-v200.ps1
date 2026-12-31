param([switch]$Suite,[switch]$NoPlace)
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $lua=Join-Path $PSScriptRoot '.v99-tools/node_modules/.bin/fengari.cmd'
    $logs=Join-Path $PSScriptRoot 'work/FirePea200/tests'
    [void][IO.Directory]::CreateDirectory($logs)
    if(!$NoPlace){
        $record=Get-Content -LiteralPath V199-firepea.md -Raw
        foreach($base in 'PlantDuel-Highlands-V199.rbxlx','PlantDuel-V199-Backpack.rbxlx','PlantDuel-V199-Practice.rbxlx','PlantDuel-V199-Showcase.rbxlx'){
            if(!$record.Contains((Get-FileHash -LiteralPath $base).Hash)){throw "Unexpected change to $base"}
            $name=$base.Replace('199','200')
            $previous=[xml][IO.File]::ReadAllText((Join-Path $PSScriptRoot $base))
            $xml=[xml][IO.File]::ReadAllText((Join-Path $PSScriptRoot $name))
            if($xml.SelectNodes("//Item[Properties/ProtectedString]").Count -ne 75){throw "Script manifest changed in $name"}
            foreach($file in Get-ChildItem -Path src -Filter '*.luau'){
                # Archived raw wave samples. Neither V199 nor V200 imports this file.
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
                if($key -eq 'Duel' -and $name -match 'Practice' -and $src.InnerText.StartsWith($expected)){continue}
                if(!$src -or $src.InnerText -cne $expected){throw "$name mismatched $key"}
                if($key -notin 'CourtAudio','FirePea','FirePeaFX','FlameCrown','GardenCast','ImpactFeedback','CourtView'){
                    $old=$previous.SelectSingleNode("//Item[Properties/string='$key']/Properties/ProtectedString")
                    if(!$old -or $src.InnerText -cne $old.InnerText){throw "$name unexpected change in $key"}
                }
            }
            Write-Output "PASS $name sources and V199 hash"
        }
    }
    & node solar-stress-v200.cjs
    if($LASTEXITCODE){throw 'Stress fixtures'}
    & node solar-camera-v200.cjs
    if($LASTEXITCODE){throw 'Camera fixtures'}
    $items=@('solar-camera-v200','solar-stress-v200','solar-surge-v198','solar-game-v198','solar-render-v198','backpack','roster','garden')
    if($Suite){
        $items+=@('nutguard','spiral-v118','coconut','shards','shard-feedback','ultimate-v115','pace','frost-v170','frost-body-v167','frost-impact-v169','frost-five-v173','frost-swap-v174','frost-winter-v177','frost-glacier-v176','frost-swan-v177','frost-priority-v180','frost-trio-v180','frost-veil-v182','frost-bean-v183','double-bean-v184','nut-aegis-v185','combat','serpent','storm','rain','drones','squad','court-view','audio','courts','model','shape','spray','melon','steer','feel','dragon','dragon-wall','replay-v66','dragon-feedback')
    }
    $failed=@()
    foreach($id in $items){
        $lines=if($id -eq 'solar-camera-v200'){ & $lua 'work/FirePea200/tests/solar-camera.lua' 2>&1 }elseif($id -eq 'solar-stress-v200'){ & $lua 'work/FirePea200/tests/solar-stress.lua' 2>&1 }elseif($id.EndsWith('-feedback')){ & $lua 'court-view.spec.lua' "--$id" 2>&1 }else{ & $lua "$id.spec.lua" 2>&1 }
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
