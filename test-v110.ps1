# Verify all release places offline. The Studio smoke tests are separate and
# run against the packaged places in Studio's local --task RunScript mode.
param([switch]$Suite,[string]$Lua)
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    if(!$Lua){$Lua=Join-Path $PSScriptRoot '.v99-tools/node_modules/.bin/fengari.cmd'}
    $record=Get-Content -LiteralPath V109-serpent.md -Raw
    function Read-DuelSource([string]$File) {
        return [IO.File]::ReadAllText((Join-Path $PSScriptRoot $File)).Replace("`r`n","`n")
    }
    foreach($name in 'PlantDuel-Highlands-V109.rbxlx','PlantDuel-V109-Practice.rbxlx','PlantDuel-V109-Showcase.rbxlx'){
        $hash=(Get-FileHash -LiteralPath $name).Hash
        if(!$record.Contains("| $name | $hash |")){throw "Baseline changed: $name"}
        $new=$name.Replace('V109','V110')
        $a=[xml](Read-DuelSource $name)
        $b=[xml](Read-DuelSource $new)
        $xpath="//Item[@class='ModuleScript' and Properties/string='EmberSerpent']/Properties/ProtectedString"
        $text=$b.SelectSingleNode($xpath)
        if($text.InnerText -cne (Read-DuelSource 'src/EmberSerpent.luau')){throw "$new mismatched EmberSerpent"}
        # All other modules and assets must match the previous release.
        $text.InnerText=$a.SelectSingleNode($xpath).InnerText
        if($b.OuterXml -cne $a.OuterXml){throw "Unexpected changes in $new"}
        Write-Output "PASS $new source, shared assets, server, lobby, practice hook, V109 baseline"
    }
    ./wasd.spec.ps1 -Lua $Lua
    $list=@('serpent')
    if($Suite){
        $list+=@('combat','storm','rain','drones','squad','court-view','audio','courts','model','shape','spray','melon','steer','feel','garden','roster','coconut','dragon','dragon-wall','pace','shards','replay-v66','dragon-feedback','shard-feedback')
    }
    foreach($name in $list){
        $log="$name.v110.log"
        $lines=if($name.EndsWith('-feedback')){ & $Lua 'court-view.spec.lua' "--$name" 2>&1 }else{ & $Lua "$name.spec.lua" 2>&1 }
        $lines | Set-Content -LiteralPath $log -Encoding utf8
        if($LASTEXITCODE -or !$lines -or $lines -match 'stack traceback|assertion failed|\.lua[u]?:\d+:'){throw "Check $log"}
        if($name -eq 'replay-v66'){
            if(Compare-Object (Get-Content replay-v66.v109.log) $lines -SyncWindow 0){throw 'V109 replay mismatch'}
        }elseif(!($lines -match '^PASS')){throw "No pass marker: $name"}
        Write-Output "PASS $log"
    }
}finally{Pop-Location}
