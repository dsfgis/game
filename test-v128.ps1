# Verify rank-five rendering, demo isolation and unchanged rules in all four builds.
param([switch]$Suite,[string]$Lua)
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    if(!$Lua){$Lua=Join-Path $PSScriptRoot '.v99-tools/node_modules/.bin/fengari.cmd'}
    $record=Get-Content -LiteralPath V127-bag.md -Raw
    function Read-DuelSource([string]$File) {
        return [IO.File]::ReadAllText((Join-Path $PSScriptRoot $File)).Replace("`r`n","`n")
    }
    $modules='PlantModels','PlantEffects','CourtView','PlantBag','PeaSquad','PlantShow','ShowEffects','DuelClient'
    $added='PeaFive'
    foreach($name in 'PlantDuel-Highlands-V127.rbxlx','PlantDuel-V127-Backpack.rbxlx','PlantDuel-V127-Practice.rbxlx','PlantDuel-V127-Showcase.rbxlx'){
        $hash=(Get-FileHash -LiteralPath $name).Hash
        if(!$record.Contains("| $name | $hash |")){throw "Baseline changed: $name"}
        $new=$name.Replace('V127','V128')
        $a=[xml](Read-DuelSource $name)
        $b=[xml](Read-DuelSource $new)
        foreach($module in $added){
            $n=$b.SelectSingleNode("//Item[Properties/string='$module' and @class='ModuleScript']")
            if(!$n -or $n.Properties.ProtectedString.InnerText -cne (Read-DuelSource "src/$module.luau")){throw "Mismatched $module in $new"}
            $null=$n.ParentNode.RemoveChild($n)
        }
        foreach($module in $modules){
            $xpath="//Item[Properties/string='$module']/Properties/ProtectedString"
            $text=$b.SelectSingleNode($xpath)
            $file="src/$module.luau"
            if($module -eq 'DuelClient'){
                $file=if($name -match 'Showcase'){'preview-show.luau'}else{'src/Duel.client.luau'}
            }
            $expected=Read-DuelSource $file
            if(!$text -or $text.InnerText -cne $expected){throw "$new mismatched $module"}
            $text.InnerText=$a.SelectSingleNode($xpath).InnerText
        }
        if($b.OuterXml -cne $a.OuterXml){throw "Unexpected changes in $new"}
        Write-Output "PASS $new module source, unchanged combat rules, lobby, practice hook, V127 hashes"
    }
    $a=[xml](Read-DuelSource 'PlantDuel-Highlands-V128.rbxlx')
    $b=[xml](Read-DuelSource 'PlantDuel-V128-Backpack.rbxlx')
    $path="//Item[@class='Script' and Properties/string='Duel']/Properties/ProtectedString"
    $server=$b.SelectSingleNode($path)
    $base=$a.SelectSingleNode($path).InnerText
    if(!$server.InnerText.StartsWith($base.Replace('local bagDemo = false','local bagDemo = RunService:IsStudio()')) -or
        !$server.InnerText.Contains('Archive.attach(p,{') -or $base.Contains('Archive.attach(')){throw 'Demo data not isolated'}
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
        $log="$name.v128.log"
        $lines=if($name.EndsWith('-feedback')){ & $Lua 'court-view.spec.lua' "--$name" 2>&1 }else{ & $Lua "$name.spec.lua" 2>&1 }
        $lines | Set-Content -LiteralPath $log -Encoding utf8
        if($LASTEXITCODE -or !$lines -or $lines -match 'stack traceback|assertion failed|\.lua[u]?:\d+:' -or
            ($name -eq 'replay-v66' -and (Compare-Object (Get-Content replay-v66.v126.log) $lines -SyncWindow 0)) -or
            ($name -ne 'replay-v66' -and !($lines -match '^PASS'))){
            $failed+=$log
            Write-Output "FAIL $log"
        }else{ Write-Output "PASS $log" }
    }
    if($failed){throw "Check $failed"}
}finally{Pop-Location}
