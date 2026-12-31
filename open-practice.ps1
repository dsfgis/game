param(
    [ValidateSet(206,207,208,209,210,211,212,213,214,215,216,217,218,219,220,221,222)][int]$Version=222,
    [switch]$CheckOnly
)
$ErrorActionPreference='Stop'
$place=Join-Path $PSScriptRoot "PlantDuel-V$Version-Practice.rbxlx"
if (!(Test-Path -LiteralPath $place -PathType Leaf)) { throw "Missing practice file $place" }
# Use the same installed Studio for the audio check and for the visible game.
$studio=Get-ChildItem -Path "$env:LOCALAPPDATA\Roblox\Versions\version-*\RobloxStudioBeta.exe" -File |
    Where-Object {Test-Path -LiteralPath (Join-Path $_.DirectoryName 'content\sounds') -PathType Container} |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (!$studio) {throw 'Please install Roblox Studio first.'}
Write-Output "Checking PlantDuel audio for $($studio.Directory.Name)..."
& (Join-Path $PSScriptRoot 'install-studio-audio.ps1') -StudioExe $studio.FullName | Out-Null
Write-Output "Audio verified for $place"
if (!$CheckOnly) {
    Start-Process -FilePath $studio.FullName -WorkingDirectory $PSScriptRoot -ArgumentList ('"{0}"' -f $place) -WindowStyle Normal
}
