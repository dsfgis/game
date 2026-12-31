param([string]$Lua='fengari.cmd')
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $old=[xml](Get-Content -LiteralPath 'PlantDuel-Highlands-V65.rbxlx' -Raw)
    $src=$old.SelectSingleNode("//Item[Properties/string='Combat']/Properties/ProtectedString").InnerText
    $code="local function baseline()`n"+$src+"`nend`n"+(Get-Content balance-v66.lua -Raw)
    $out=$code| & $Lua - 2>&1
    $out
    if ($LASTEXITCODE -or !($out -match '^PASS 368')){throw "balance simulation failed"}
} finally { Pop-Location }
