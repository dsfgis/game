param([string]$StudioExe,[switch]$OnlyCrack,[switch]$OnlyMelon,[switch]$OnlyGarden,[switch]$OnlyHusk,[switch]$OnlyTorch,[switch]$OnlyDrones,[switch]$OnlyDrill,[switch]$OnlyPea,[switch]$OnlyAce,[switch]$OnlyFrost,[switch]$OnlySolar)
$ErrorActionPreference='Stop'
if(-not $StudioExe){
    $StudioExe=(Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\version-*\RobloxStudioBeta.exe" -File |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
}
if(-not $StudioExe -or (Split-Path $StudioExe -Leaf) -ne 'RobloxStudioBeta.exe' -or !(Test-Path -LiteralPath $StudioExe -PathType Leaf)){throw "Roblox Studio not found"}
$parent=Join-Path (Split-Path $StudioExe -Parent) 'content\sounds'
if(!(Test-Path -LiteralPath $parent -PathType Container)){throw "Studio sounds folder not found"}
if($OnlySolar -or !($OnlyFrost -or $OnlyAce -or $OnlyPea -or $OnlyCrack -or $OnlyMelon -or $OnlyGarden -or $OnlyHusk -or $OnlyTorch -or $OnlyDrones -or $OnlyDrill)){
    # Retain the previous game on full installs. The standalone kit needs only V222.
    $versions=if ($OnlySolar) {222} else {206,208,210,213,214,216,219,221,222}
    foreach ($version in $versions) {
    $solar=Join-Path $parent "PlantDuelV$version"
    [void][IO.Directory]::CreateDirectory($solar)
    if((Get-Item -LiteralPath $solar).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $solar"}
    $clips=@('sunDraw','sunLatch','sunFire1','sunFire2','sunFire3','sunRush','sunFlight','sunBank1','sunBank2','sunBank3','sunHit1','sunHit2','sunHit3','sunBreach','sunSalvo','sunSeal','sunSpring1','sunSpring2','sunSpring3','sunStep','sunHold','sunPyre','sunGraze','sunGuard')
    if($version -ge 210){$clips+='sunBrake'}
    if($version -ge 219){$clips+=@('sunCinder','sunSeal2','sunSeal3','sunPierce')}
    foreach($id in $clips){
        $source=Join-Path $PSScriptRoot "Audio-V$version/$id.wav"
        $target=Join-Path $solar "$id.wav"
        if(!(Test-Path -LiteralPath $target)){[IO.File]::Copy($source,$target,$false)}
        if((Get-Item -LiteralPath $target).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $target"}
        if((Get-FileHash -LiteralPath $source).Hash -ne (Get-FileHash -LiteralPath $target).Hash){throw "Existing $id differs. No overwrite performed."}
        Write-Output "Verified $target"
    }
    }
    if($OnlySolar){return}
}
if($OnlyFrost -or $OnlyAce -or $OnlyPea -or !($OnlyCrack -or $OnlyMelon -or $OnlyGarden -or $OnlyHusk -or $OnlyTorch -or $OnlyDrones -or $OnlyDrill)){
    # The fifth-rank launch and the original impact are separate cues.
    # A full installation also installs the V41 hit in its main bank below.
    $clips=@(@{Version=132;Name='peaFive'})
    foreach($id in 'candyFire','candyBig','candyHit'){$clips+=@{Version=134;Name=$id}}
    if($OnlyPea){$clips+=@{Version=41;Name='hit'}}
    if($OnlyAce){$clips=@()}
    if(!$OnlyPea -or $OnlyAce){
        foreach($id in 'aceDeal','aceCut','aceClub','aceHeart','aceDiamond','aceSpade'){$clips+=@{Version=141;Name=$id}}
    }
    if($OnlyFrost){$clips=@()}
    if($OnlyFrost -or !($OnlyAce -or $OnlyPea)){
        foreach($id in 'budFrost','popFrost'){$clips+=@{Version=159;Name=$id}}
    }
    foreach($clip in $clips){
        $name=$clip.Name+'.wav'
        $bank=Join-Path $parent ("PlantDuelV"+$clip.Version)
        $source=Join-Path $PSScriptRoot ("Audio-V"+$clip.Version+"/"+$name)
        $target=Join-Path $bank $name
        $digest=(Get-FileHash -LiteralPath $source).Hash
        [void][IO.Directory]::CreateDirectory($bank)
        if((Get-Item -LiteralPath $bank).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $bank"}
        if(!(Test-Path -LiteralPath $target)){[IO.File]::Copy($source,$target,$false)}
        if((Get-Item -LiteralPath $target).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $target"}
        if($digest -ne (Get-FileHash -LiteralPath $target).Hash){throw "Existing $name differs. No overwrite performed."}
        Write-Output "Verified $target"
    }
    if($OnlyFrost -or $OnlyPea -or $OnlyAce){return}
}
if($OnlyDrill -or !($OnlyCrack -or $OnlyMelon -or $OnlyGarden -or $OnlyHusk -or $OnlyTorch -or $OnlyDrones)){
    $bank=Join-Path $parent 'PlantDuelV119'
    [void][IO.Directory]::CreateDirectory($bank)
    if((Get-Item -LiteralPath $bank).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $bank"}
    foreach($id in 'drillRotor','drillGrind','drillZip','drillSnap','drillCore','drillBreach'){
        $source=Join-Path $PSScriptRoot "Audio-V119/$id.wav"
        $target=Join-Path $bank "$id.wav"
        if(!(Test-Path -LiteralPath $target)){[IO.File]::Copy($source,$target,$false)}
        if((Get-Item -LiteralPath $target).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $target"}
        if((Get-FileHash -LiteralPath $source).Hash -ne (Get-FileHash -LiteralPath $target).Hash){throw "Existing $id differs. No overwrite performed."}
        Write-Output "Verified $target"
    }
    $bank=Join-Path $parent 'PlantDuelV120'
    [void][IO.Directory]::CreateDirectory($bank)
    if((Get-Item -LiteralPath $bank).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $bank"}
    foreach($id in 'drillWind','drillGust'){
        $source=Join-Path $PSScriptRoot "Audio-V120/$id.wav"
        $target=Join-Path $bank "$id.wav"
        if(!(Test-Path -LiteralPath $target)){[IO.File]::Copy($source,$target,$false)}
        if((Get-Item -LiteralPath $target).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $target"}
        if((Get-FileHash -LiteralPath $source).Hash -ne (Get-FileHash -LiteralPath $target).Hash){throw "Existing $id differs. No overwrite performed."}
        Write-Output "Verified $target"
    }
    if($OnlyDrill){return}
}
if($OnlyDrones -or !($OnlyCrack -or $OnlyMelon -or $OnlyGarden -or $OnlyHusk -or $OnlyTorch)){
    $bank=Join-Path $parent 'PlantDuelV105'
    [void][IO.Directory]::CreateDirectory($bank)
    if((Get-Item -LiteralPath $bank).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $bank"}
    foreach($id in 'droneIce','droneBlast'){
        $source=Join-Path $PSScriptRoot "Audio-V105/$id.wav"
        $target=Join-Path $bank "$id.wav"
        if(!(Test-Path -LiteralPath $target)){[IO.File]::Copy($source,$target,$false)}
        if((Get-Item -LiteralPath $target).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $target"}
        if((Get-FileHash -LiteralPath $source).Hash -ne (Get-FileHash -LiteralPath $target).Hash){throw "Existing $id differs. No overwrite performed."}
        Write-Output "Verified $target"
    }
    if($OnlyDrones){return}
}
if(!$OnlyCrack -and !$OnlyMelon){
    if(!$OnlyHusk){
        $bank=Join-Path $parent 'PlantDuelV78'
        [void][IO.Directory]::CreateDirectory($bank)
        if((Get-Item -LiteralPath $bank).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $bank"}
        foreach($id in 'budTorch','popTorch','riseTorch','diveTorch','roarTorch'){
            $source=Join-Path $PSScriptRoot "Audio-V78/$id.wav"
            $target=Join-Path $bank "$id.wav"
            if(!(Test-Path -LiteralPath $target)){[IO.File]::Copy($source,$target,$false)}
            if((Get-Item -LiteralPath $target).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $target"}
            if((Get-FileHash $source).Hash -ne (Get-FileHash $target).Hash){throw "Existing $id differs. No overwrite performed."}
            Write-Output "Verified $target"
        }
        if($OnlyTorch){return}
    }
    $bank=Join-Path $parent 'PlantDuelV76'
    [void][IO.Directory]::CreateDirectory($bank)
    if((Get-Item -LiteralPath $bank).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $bank"}
    foreach($id in 'budHusk','popHusk'){
        $source=Join-Path $PSScriptRoot "Audio-V76/$id.wav"
        $target=Join-Path $bank "$id.wav"
        if(!(Test-Path -LiteralPath $target)){[IO.File]::Copy($source,$target,$false)}
        if((Get-Item -LiteralPath $target).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $target"}
        if((Get-FileHash $source).Hash -ne (Get-FileHash $target).Hash){throw "Existing $id differs. No overwrite performed."}
        Write-Output "Verified $target"
    }
    if($OnlyHusk){return}
    $bank=Join-Path $parent 'PlantDuelV74'
    [void][IO.Directory]::CreateDirectory($bank)
    if((Get-Item -LiteralPath $bank).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $bank"}
    foreach($kind in 'Husk','Torch','Frost','Loop','Puff','Boxer','Corn','Leaf'){
        foreach($phase in 'bud','pop'){
            $id="$phase$kind"
            $source=Join-Path $PSScriptRoot "Audio-V74/$id.wav"
            $target=Join-Path $bank "$id.wav"
            if(!(Test-Path -LiteralPath $target)){[IO.File]::Copy($source,$target,$false)}
            if((Get-Item -LiteralPath $target).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $target"}
            if((Get-FileHash $source).Hash -ne (Get-FileHash $target).Hash){throw "Different $id found, leaving it intact"}
            Write-Output "Verified $target"
        }
    }
    if($OnlyGarden){return}
}
if(!$OnlyCrack){
    $melonDir=Join-Path $parent 'PlantDuelV59'
    [void][IO.Directory]::CreateDirectory($melonDir)
    if((Get-Item -LiteralPath $melonDir).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $melonDir"}
    foreach($id in 'melonCharge','melonLift','melonThrow','melonPop','melonSmash'){
        $source=Join-Path $PSScriptRoot "Audio-V59/$id.wav"
        $target=Join-Path $melonDir "$id.wav"
        if(!(Test-Path -LiteralPath $target)){[IO.File]::Copy($source,$target,$false)}
        if((Get-FileHash $source).Hash -ne (Get-FileHash $target).Hash){throw "Existing $id differs. No overwrite performed."}
        Write-Output "Verified $target"
    }
    if($OnlyMelon){return}
}
$shellDir=Join-Path $parent 'PlantDuelV45'
[void][IO.Directory]::CreateDirectory($shellDir)
if((Get-Item -LiteralPath $shellDir).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $shellDir"}
$source=Join-Path $PSScriptRoot 'Audio-V45\crack.wav'
$target=Join-Path $shellDir 'crack.wav'
if(!(Test-Path -LiteralPath $target)){[IO.File]::Copy($source,$target,$false)}
if((Get-FileHash -LiteralPath $source).Hash -ne (Get-FileHash -LiteralPath $target).Hash){throw 'Existing file differs. No overwrite performed.'}
Write-Output "Verified $target"
if($OnlyCrack){return}
$dir=Join-Path $parent 'PlantDuelV41'
[void][IO.Directory]::CreateDirectory($dir)
if((Get-Item -LiteralPath $dir).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link at $dir"}
foreach($id in 'fire','hit','leaf','nut','clash','brushPea','wallPea','brushDouble','wallDouble','brushNut','wallNut','freeze','burn','blueBurn','peaTick','roll','thunder'){
    $src=Join-Path $PSScriptRoot "Audio-V41\$id.wav"
    $dst=Join-Path $dir "$id.wav"
    if(!(Test-Path -LiteralPath $dst)){[IO.File]::Copy($src,$dst,$false)}
    if((Get-FileHash -LiteralPath $src).Hash -ne (Get-FileHash -LiteralPath $dst).Hash){throw "Different file at $dst. No overwrite performed."}
    Write-Output "Verified $dst"
}
# A full installation serves the current game, including both winter forms.
# The standalone -Only* packages return before this point.
& (Join-Path $PSScriptRoot 'install-winter-v207.ps1') -StudioExe $StudioExe
