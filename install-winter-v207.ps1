param([string]$StudioExe)
$ErrorActionPreference='Stop'
if(!$StudioExe){
    $StudioExe=(Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\version-*\RobloxStudioBeta.exe" -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
}
if(!$StudioExe -or (Split-Path $StudioExe -Leaf) -ne 'RobloxStudioBeta.exe' -or !(Test-Path -LiteralPath $StudioExe -PathType Leaf)){throw "Studio is missing"}
$base=Join-Path (Split-Path $StudioExe -Parent) 'content\sounds'
if(!(Test-Path -LiteralPath $base -PathType Container)){throw "Studio content missing"}
$target=Join-Path $base 'PlantDuelV207'
[void][IO.Directory]::CreateDirectory($target)
if((Get-Item -LiteralPath $target).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link"}
foreach($stem in 'halo','noct'){
    foreach($cue in 'Drop','Seed','Shell','Rise','Pull','Wing','Fold','Break','Pearls','Turn','Trio','Pair','Wind','Cast','Throw','Crown','Pulse','Drive','Bite','Pierce','Weight','Wake','Hush','Glass','Chip','Foot','Guard','Answer','Shiver','Ready','Skim','Wall','Flight','Charge'){
        $file="$stem$cue.wav"
        $source=Join-Path $PSScriptRoot "Audio-V207\$file"
        $dest=Join-Path $target $file
        if(!(Test-Path -LiteralPath $dest)){[IO.File]::Copy($source,$dest,$false)}
        if((Get-Item -LiteralPath $dest).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link"}
        if((Get-FileHash -LiteralPath $source).Hash -ne (Get-FileHash -LiteralPath $dest).Hash){throw "Different file already installed $file"}
    }
}
Write-Output "PASS $target, verified 68 V207 cues"
