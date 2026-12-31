# Same Studio-only roster as the garden. This shortcut opens the backpack on join.
$ErrorActionPreference='Stop'
$path=Join-Path $PSScriptRoot 'PlantDuel-V220-Backpack.rbxlx'
if(Test-Path -LiteralPath "$path.lock"){throw 'Close the backpack preview before rebuilding'}
$place=[xml](Get-Content (Join-Path $PSScriptRoot 'PlantDuel-Highlands-V220.rbxlx') -Encoding UTF8 -Raw)
$server=$place.SelectSingleNode("//Item[@class='Script' and Properties/string='Duel']/Properties/ProtectedString")
if(!$server.InnerText.Contains('local openBackpack = false')){throw 'Missing backpack switch'}
$server.InnerText=$server.InnerText.Replace('local openBackpack = false','local openBackpack = true')
$place.Save($path)
Write-Output $path
