# Verify Studio roster, visual changes, unmodified release records and simulations.
param([switch]$Suite,[string]$Lua)
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    if(!$Lua){$Lua=Join-Path $PSScriptRoot '.v99-tools/node_modules/.bin/fengari.cmd'}
    $record=Get-Content -LiteralPath V128-pea.md -Raw
    function Read-DuelSource([string]$File) {
        return [IO.File]::ReadAllText((Join-Path $PSScriptRoot $File)).Replace("`r`n","`n")
    }
    $modules='PlantModels','PlantShape','PlantEffects','PlantBag','PlantBook','Harvest','PeaFive','PeaSquad','ShowEffects','Duel'
    foreach($name in 'PlantDuel-Highlands-V128.rbxlx','PlantDuel-V128-Backpack.rbxlx','PlantDuel-V128-Practice.rbxlx','PlantDuel-V128-Showcase.rbxlx'){
        $hash=(Get-FileHash -LiteralPath $name).Hash
        if(!$record.Contains("| $name | $hash |")){throw "Baseline changed: $name"}
        $new=$name.Replace('V128','V129')
        $a=[xml](Read-DuelSource $name)
        $b=[xml](Read-DuelSource $new)
        foreach($module in $modules){
            $xpath="//Item[Properties/string='$module']/Properties/ProtectedString"
            $text=$b.SelectSingleNode($xpath)
            $file="src/$module.luau"
            if($module -eq 'Duel'){$file='src/Duel.server.luau'}
            $expected=Read-DuelSource $file
            if($module -eq 'Duel' -and $name -match 'Backpack'){
                $expected=$expected.Replace('local openBackpack = false','local openBackpack = true')
            }
            if($module -eq 'Duel' -and $name -match 'Practice'){
                $previous=$a.SelectSingleNode($xpath).InnerText
                $expected+=$previous.Substring($previous.IndexOf('-- Local practice copy only.')-1)
            }
            if(!$text -or $text.InnerText -cne $expected){throw "$new mismatched $module"}
            $text.InnerText=$a.SelectSingleNode($xpath).InnerText
        }
        if($b.OuterXml -cne $a.OuterXml){throw "Unexpected changes in $new"}
        Write-Output "PASS $new module source, unchanged combat rules, lobby, practice hook, V128 hashes"
    }
    $a=[xml](Read-DuelSource 'PlantDuel-Highlands-V129.rbxlx')
    $b=[xml](Read-DuelSource 'PlantDuel-V129-Backpack.rbxlx')
    $path="//Item[@class='Script' and Properties/string='Duel']/Properties/ProtectedString"
    $server=$b.SelectSingleNode($path)
    $base=$a.SelectSingleNode($path).InnerText
    if($server.InnerText -cne $base.Replace('local openBackpack = false','local openBackpack = true')){throw 'Preview should only change the opening screen'}
    if(!(Read-DuelSource 'src/Harvest.luau').Contains('game:GetService("RunService"):IsStudio()') -or !$base.Contains('if Combat.testRoster then')){throw 'Missing Studio gate'}
    $server.InnerText=$base
    if($b.OuterXml -cne $a.OuterXml){throw 'Unexpected differences in preview'}
    foreach($module in 'PlantModels','CourtView','PlantEffects','PeaFive','Combat'){
        if((Read-DuelSource "src/$module.luau") -match 'Book\.quality|Book\.grades|QualityLight|PlantWardrobe'){throw 'Quality effects in court'}
    }
    Write-Output 'PASS Studio sample records isolated, no battle rarity lights'
    ./wasd.spec.ps1 -Lua $Lua
    $list=@('backpack','nutguard','spiral-v118','coconut','shards','shard-feedback','ultimate-v115')
    if($Suite){
        $list+=@('combat','serpent','storm','rain','drones','squad','court-view','audio','courts','model','shape','spray','melon','steer','feel','garden','roster','dragon','dragon-wall','pace','replay-v66','dragon-feedback')
    }
    $failed=@()
    foreach($name in $list){
        $log="$name.v129.log"
        $lines=if($name.EndsWith('-feedback')){ & $Lua 'court-view.spec.lua' "--$name" 2>&1 }else{ & $Lua "$name.spec.lua" 2>&1 }
        $lines | Set-Content -LiteralPath $log -Encoding utf8
        if($LASTEXITCODE -or !$lines -or $lines -match 'stack traceback|assertion failed|\.lua[u]?:\d+:' -or
            ($name -eq 'replay-v66' -and (Compare-Object (Get-Content replay-v66.v128.log) $lines -SyncWindow 0)) -or
            ($name -ne 'replay-v66' -and !($lines -match '^PASS'))){
            $failed+=$log
            Write-Output "FAIL $log"
        }else{ Write-Output "PASS $log" }
    }
    if($failed){throw "Check $failed"}
}finally{Pop-Location}
