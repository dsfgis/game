# Validate UI-only changes and the measured metrics, including Chinese fallback glyphs.
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $record=Get-Content -Raw -Encoding utf8 V126-bag.md
    $expected=[IO.File]::ReadAllText((Join-Path $PWD 'src/PlantBag.luau')).Replace("`r`n","`n")
    $path="//Item[@class='ModuleScript' and Properties/string='PlantBag']/Properties/ProtectedString"
    foreach($place in 'PlantDuel-Highlands-V126.rbxlx','PlantDuel-V126-Backpack.rbxlx','PlantDuel-V126-Practice.rbxlx','PlantDuel-V126-Showcase.rbxlx'){
        $hash=(Get-FileHash -LiteralPath $place).Hash
        if(!$record.Contains("| $place | $hash |")){throw "Unexpected baseline changes in $place"}
        $target=$place.Replace('V126','V127')
        $old=[xml](Get-Content -Raw -Encoding utf8 -LiteralPath $place)
        $new=[xml](Get-Content -Raw -Encoding utf8 -LiteralPath $target)
        $src=$new.SelectSingleNode($path)
        if($src.InnerText -cne $expected){throw "Missing PlantBag update in $target"}
        $src.InnerText=$old.SelectSingleNode($path).InnerText
        if($old.OuterXml -cne $new.OuterXml){throw "Unrelated changes in $target"}
        Write-Output "PASS $target updated only PlantBag"
    }
    $log=Get-Content -Encoding utf8 studio-type.v127.log
    $samples=@($log|Where-Object {$_ -match '^TYPE127 SAMPLE '})
    $failed=@($log|Where-Object {$_ -match '^FONT127.*\|1$|^TYPE127 ENTRY .*false|^TYPE127 SERVER CLIENT ERROR'})
    if($samples.Count -ne 18 -or $failed.Count -or !($log -match '^TYPE127 END 0$') -or !($log -match '^TYPE127 SERVER PASS')){
        throw "Incomplete or failed Studio audit $failed"
    }
    $count=0
    foreach($sample in $samples){$count+=[int]($sample -split ' ')[-2]}
    Write-Output "PASS $count labels in $($samples.Count) layouts and three shortcut sizes"
    ./wasd.spec.ps1 -Lua (Join-Path $PWD '.v99-tools/node_modules/.bin/fengari.cmd')
    & ./.v99-tools/node_modules/.bin/fengari.cmd backpack.spec.lua
    if($LASTEXITCODE){throw 'Backpack test failed'}
}finally{Pop-Location}
