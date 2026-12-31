# One local session at a time. Use only the known V204 fixtures and copies.
$ErrorActionPreference='Stop'
$failed=@()
foreach($name in 'solar','stage','practice','bag'){
    try {
        & (Join-Path $PSScriptRoot 'studio-check-v204.ps1') -Take $name
    } catch {
        Write-Output $_.Exception.Message
        $failed+=$name
    }
}
if($failed){throw "Studio checks failed for $failed"}
