param([string]$Sample='studio-bagview.v129.log')
$ErrorActionPreference='Stop'
$lines=Get-Content -LiteralPath $Sample -Encoding UTF8
if(!($lines -match '^PREVIEW129 PASS')){throw 'Missing Studio confirmation'}
foreach($mode in 'CAP','HELMET'){
    $start=[array]::IndexOf($lines,"BEGIN129 $mode")
    if($start -lt 0){throw "Missing sample $mode"}
    $i=$start+1
    while($i -lt $lines.Count -and !$lines[$i].StartsWith('CASE126 END')){$i++}
    $out="plate-$($mode.ToLowerInvariant()).v129.log"
    $lines[($start+1)..$i]|Set-Content -LiteralPath $out -Encoding utf8
    node review-bag-v126.cjs $out
    if($LASTEXITCODE){throw "Layout failed $mode"}
}
