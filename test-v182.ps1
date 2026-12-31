# Check each current place and make sure the previous build stays intact.
param([switch]$Suite,[string]$Lua,[switch]$BuildOnly)
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    if(!$Lua){$Lua=Join-Path $PSScriptRoot '.v99-tools/node_modules/.bin/fengari.cmd'}
    $record=Get-Content -LiteralPath V132-audio.md -Raw
    function Read-DuelSource([string]$File) {
        return [IO.File]::ReadAllText((Join-Path $PSScriptRoot $File)).Replace("`r`n","`n")
    }
    $modules=@('ImpactFeedback','Frost','FrostFX','CourtPath','PlantMotion','SunLeague','GardenBot','FlameSpine','TorchFive','GardenSkin','GardenCast','GardenFX','Dragon','SerpentFX','EmberSerpent','DuelHud','AceWear','DisplaySettings','AceCards','AceArt','AceImpact','AceCast','AceCrest','AceTiming','AceStrike','AceLight','AceFinale','ShowTiming','CourtAudio','PlantBook','PlantArchive','PlantBag','GardenUI','CourtSurface','PlantEffects','PlantModels','PlantFace','PlantWear','PlantShape','PeaFive','DoubleFive','DoubleSurface','DoublePaint','DoubleDrones','ElementEffects','PeaSquad','CitronFlight','CandyPea','CourtView','DisplayPanel','MelonRig','PlantShow','ShowEffects','JuiceEffects','Combat','Harvest','SweetPaint','SweetFX','SweetModels')
    foreach($id in 'candyFire','candyBig','candyHit'){
        $clip=[IO.File]::ReadAllBytes((Join-Path $PSScriptRoot "Audio-V134/$id.wav"))
        if($clip.Length -lt 10000 -or $clip.Length -gt 15000 -or [BitConverter]::ToInt32($clip,24) -ne 44100 -or
          [BitConverter]::ToInt16($clip,22) -ne 1 -or [BitConverter]::ToInt16($clip,34) -ne 16 -or
          [BitConverter]::ToInt16($clip,44) -ne 0 -or [BitConverter]::ToInt16($clip,$clip.Length-2) -ne 0){throw "Bad WAV $id"}
    }
    if((Get-FileHash -LiteralPath 'Audio-V41/hit.wav').Hash -ne '4B1048BACA7202F4BFE0327EDF42CC6BA065458902069A38E3BDFACE7534C7D2'){throw 'Original impact changed'}
    if(!$record.Contains((Get-FileHash -LiteralPath 'Audio-V132/peaFive.wav').Hash)){throw 'Original launch changed'}
    Write-Output 'PASS V41 impact and V132 launch WAVs unchanged'
    $take='Audio-V132/peaFive.wav'
    $pcm=[IO.File]::ReadAllBytes((Join-Path $PSScriptRoot $take))
    if($pcm.Length -ne 14156 -or [BitConverter]::ToInt32($pcm,24) -ne 44100 -or [BitConverter]::ToInt16($pcm,22) -ne 1 -or
       [BitConverter]::ToInt16($pcm,34) -ne 16 -or [BitConverter]::ToInt16($pcm,44) -ne 0 -or [BitConverter]::ToInt16($pcm,$pcm.Length-2) -ne 0){throw 'Invalid one-shot'}
    $energy=0.0
    $peak=0.0
    $attack=0.0
    $tail=0.0
    for($j=44;$j -lt $pcm.Length;$j+=2){
        $v=[BitConverter]::ToInt16($pcm,$j)/32768.0
        $energy+=$v*$v
        $peak=[Math]::Max($peak,[Math]::Abs($v))
        if($j -lt 1808){$attack+=$v*$v}
        if($j -ge $pcm.Length-1764){$tail+=$v*$v}
    }
    $rms=[Math]::Sqrt($energy/7056)
    if($peak -lt .18 -or $peak -gt .32 -or $rms -lt .059 -or $rms -gt .061 -or $attack -lt .08*$energy -or $tail -gt .01*$energy){throw 'Unexpected loudness, attack or tail'}
    Write-Output "PASS peaFive 160 ms, peak $peak RMS $rms, clean edges"
    foreach($cue in 'aceDeal','aceCut','aceClub','aceHeart','aceDiamond','aceSpade'){
        $wav=[IO.File]::ReadAllBytes((Join-Path $PSScriptRoot "Audio-V141/$cue.wav"))
        $frames=if($cue -eq 'aceDeal'){6703}elseif($cue -eq 'aceCut'){4939}else{14112}
        if ($wav.Length -ne 44+2*$frames -or [BitConverter]::ToInt32($wav,24) -ne 44100 -or [BitConverter]::ToInt16($wav,22) -ne 1 -or
            [BitConverter]::ToInt16($wav,44) -ne 0 -or [BitConverter]::ToInt16($wav,$wav.Length-2) -ne 0){throw "Invalid shot sound $cue"}
    }
    Write-Output "PASS six Ace WAVs, mono 44100 Hz, attack and release edges"
    foreach($id in 'budFrost','popFrost'){
        $wav=[IO.File]::ReadAllBytes((Join-Path $PSScriptRoot "Audio-V159/$id.wav"))
        $samples=if($id -eq 'budFrost'){10099}else{16008}
        if($wav.Length -ne 44+2*$samples -or [BitConverter]::ToInt32($wav,24) -ne 44100 -or
           [BitConverter]::ToInt16($wav,22) -ne 1 -or [BitConverter]::ToInt16($wav,34) -ne 16 -or
           [BitConverter]::ToInt16($wav,44) -ne 0 -or [BitConverter]::ToInt16($wav,$wav.Length-2) -ne 0){throw "Invalid Frost clip $id"}
    }
    Write-Output "PASS Frost short attack and separate hit clips"
    $record=Read-DuelSource 'V181-frost.md'
    foreach($name in 'PlantDuel-Highlands-V181.rbxlx','PlantDuel-V181-Backpack.rbxlx','PlantDuel-V181-Practice.rbxlx','PlantDuel-V181-Showcase.rbxlx'){
        $hash=(Get-FileHash -LiteralPath $name).Hash
        if(!$record.Contains("| $name | $hash |")){throw "Baseline changed: $name"}
        $new=$name.Replace('V181','V182')
        $a=[xml](Read-DuelSource $name)
        $b=[xml](Read-DuelSource $new)
        foreach($module in $modules){
            $xpath="//Item[Properties/string='$module']/Properties/ProtectedString"
            $text=$b.SelectSingleNode($xpath)
            $expected=Read-DuelSource "src/$module.luau"
            if(!$text -or $text.InnerText -cne $expected){throw "$new mismatched $module"}
            if($module -notin 'FrostFX','GardenSkin','PlantModels','GardenCast','GardenFX','CourtView','PlantBag','CourtAudio','PlantEffects','GardenUI','MelonRig' -and $text.InnerText -cne $a.SelectSingleNode($xpath).InnerText){throw "$module changed unexpectedly"}
        }
        $entry=$b.SelectSingleNode("//Item[@class='LocalScript' and Properties/string='DuelClient']/Properties/ProtectedString")
        $file=if($new -like '*-Showcase.rbxlx'){'preview-show.luau'}else{'src/Duel.client.luau'}
        if(!$entry -or $entry.InnerText -cne (Read-DuelSource $file)){throw "$new mismatched $file"}
        if((Read-DuelSource $new) -match '双方生命 ×|×2\.8|基础生命|duelScale'){throw "Stale HP label in $new"}
        Write-Output "PASS $new client and module sources, Frost integration checked, V181 hashes"
    }
    $a=[xml](Read-DuelSource 'PlantDuel-Highlands-V182.rbxlx')
    $b=[xml](Read-DuelSource 'PlantDuel-V182-Backpack.rbxlx')
    $path="//Item[@class='Script' and Properties/string='Duel']/Properties/ProtectedString"
    $server=$b.SelectSingleNode($path)
    $base=$a.SelectSingleNode($path).InnerText
    if($base -cne (Read-DuelSource 'src/Duel.server.luau')){throw 'Unexpected main server source'}
    if($server.InnerText -cne $base.Replace('local openBackpack = false','local openBackpack = true')){throw 'Preview should only change the opening screen'}
    if(!(Read-DuelSource 'src/Harvest.luau').Contains('game:GetService("RunService"):IsStudio()') -or !$base.Contains('if Combat.testRoster then')){throw 'Missing Studio gate'}
    $server.InnerText=$base
    if($b.OuterXml -cne $a.OuterXml){throw 'Unexpected differences in preview'}
    foreach($module in 'PlantModels','CourtView','PlantEffects','PeaFive','CitronFlight','Combat'){
        if((Read-DuelSource "src/$module.luau") -match 'Book\.quality|Book\.grades|QualityLight|PlantWardrobe'){throw 'Quality effects in court'}
    }
    Write-Output 'PASS Studio sample records isolated, no battle rarity lights'
    if ($BuildOnly) { return }
    ./wasd.spec.ps1 -Lua $Lua
    $list=@('backpack','nutguard','spiral-v118','coconut','shards','shard-feedback','ultimate-v115','pace','frost-v170','frost-body-v167','frost-impact-v169','frost-five-v173','frost-swap-v174','frost-winter-v177','frost-glacier-v176','frost-swan-v177','frost-priority-v180','frost-trio-v180','frost-veil-v182')
    if($Suite){
        $list+=@('combat','serpent','storm','rain','drones','squad','court-view','audio','courts','model','shape','spray','melon','steer','feel','garden','roster','dragon','dragon-wall','replay-v66','dragon-feedback')
    }
    $failed=@()
    foreach($name in $list){
        $log="$name.v182.log"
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
