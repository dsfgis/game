# Package identity, unchanged assets, input and simulation checks for the Nut ultimate.
param([switch]$Suite,[string]$Lua)
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    if(!$Lua){$Lua=Join-Path $PSScriptRoot '.v99-tools/node_modules/.bin/fengari.cmd'}
    $record=Get-Content -LiteralPath V122-victory.md -Raw
    function Read-DuelSource([string]$File) {
        return [IO.File]::ReadAllText((Join-Path $PSScriptRoot $File)).Replace("`r`n","`n")
    }
    $modules='Combat','Harvest','Spiral','GardenBot','DuelHud','DuelClient','CourtView','PlantEffects','OrbEffects','ImpactFeedback'
    foreach($name in 'PlantDuel-Highlands-V122.rbxlx','PlantDuel-V122-Practice.rbxlx','PlantDuel-V122-Showcase.rbxlx'){
        $hash=(Get-FileHash -LiteralPath $name).Hash
        if(!$record.Contains("| $name | $hash |")){throw "Baseline changed: $name"}
        $new=$name.Replace('V122','V123')
        $a=[xml](Read-DuelSource $name)
        $b=[xml](Read-DuelSource $new)
        foreach($module in $modules){
            $xpath="//Item[Properties/string='$module']/Properties/ProtectedString"
            $text=$b.SelectSingleNode($xpath)
            $file="src/$module.luau"
            if($module -eq 'DuelClient'){
                $file=if($name -match 'Showcase'){'preview-show.luau'}else{'src/Duel.client.luau'}
            }
            if(!$text -or $text.InnerText -cne (Read-DuelSource $file)){throw "$new mismatched $module"}
            $text.InnerText=$a.SelectSingleNode($xpath).InnerText
        }
        if($b.OuterXml -cne $a.OuterXml){throw "Unexpected changes in $new"}
        Write-Output "PASS $new module source, unchanged server, lobby, practice hook, V122 hashes"
    }
    ./wasd.spec.ps1 -Lua $Lua
    $list=@('nutguard','spiral-v118','coconut','shards','shard-feedback','ultimate-v115')
    if($Suite){
        $list+=@('combat','serpent','storm','rain','drones','squad','court-view','audio','courts','model','shape','spray','melon','steer','feel','garden','roster','dragon','dragon-wall','pace','replay-v66','dragon-feedback')
    }
    $failed=@()
    foreach($name in $list){
        $log="$name.v123.log"
        $lines=if($name.EndsWith('-feedback')){ & $Lua 'court-view.spec.lua' "--$name" 2>&1 }else{ & $Lua "$name.spec.lua" 2>&1 }
        $lines | Set-Content -LiteralPath $log -Encoding utf8
        if($LASTEXITCODE -or !$lines -or $lines -match 'stack traceback|assertion failed|\.lua[u]?:\d+:' -or
            ($name -eq 'replay-v66' -and (Compare-Object (Get-Content replay-v66.v122.log) $lines -SyncWindow 0)) -or
            ($name -ne 'replay-v66' -and !($lines -match '^PASS'))){
            $failed+=$log
            Write-Output "FAIL $log"
        }else{ Write-Output "PASS $log" }
    }
    if($failed){throw "Check $failed"}
}finally{Pop-Location}
