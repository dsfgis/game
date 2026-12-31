# Build a separate local screening place. Only the demo's client entry point changes.
$ErrorActionPreference='Stop'
$path=Join-Path $PSScriptRoot 'PlantDuel-V220-Showcase.rbxlx'
if(Test-Path -LiteralPath "$path.lock"){throw 'The local screening place is open'}
$place=[xml](Get-Content (Join-Path $PSScriptRoot 'PlantDuel-Highlands-V220.rbxlx') -Encoding UTF8 -Raw)
$client=$place.SelectSingleNode("//Item[@class='LocalScript' and Properties/string='DuelClient']/Properties/ProtectedString")
$client.InnerText=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'preview-show.luau'))
$place.Save($path)
Write-Output $path
