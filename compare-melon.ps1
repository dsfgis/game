# Run the same one-throw trials against the Combat modules embedded in both places.
param([string]$Lua='fengari.cmd')
$ErrorActionPreference='Stop'
foreach ($version in 'V60','V61') {
    $place=[xml](Get-Content (Join-Path $PSScriptRoot "PlantDuel-Highlands-$version.rbxlx") -Raw)
    $body=$place.SelectSingleNode("//Item[@class='ModuleScript' and Properties/string='Combat']/Properties/ProtectedString").InnerText
    $harness=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'compare-melon.lua'))
    $program="local version='$version'`nlocal C=(function()`n$body`nend)()`n$harness"
    $output=$program | & $Lua - 2>&1
    if($LASTEXITCODE -ne 0 -or $output.Count -ne 6 -or $output -match 'stack traceback|assertion failed'){throw ($output -join ' ')}
    $output
}
