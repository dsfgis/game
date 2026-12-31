# Recreate V222 from the two versioned sources and the verified V221 place files.
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $record=Get-Content -LiteralPath V221-firepea.md -Raw
    foreach($name in 'PlantDuel-Highlands-V221.rbxlx','PlantDuel-V221-Practice.rbxlx','PlantDuel-V221-Showcase.rbxlx','PlantDuel-V221-Backpack.rbxlx'){
        if(!$record.Contains((Get-FileHash -LiteralPath $name).Hash)){throw "Mismatched baseline $name"}
        $target=Join-Path $PSScriptRoot ($name.Replace('V221','V222'))
        if(Test-Path -LiteralPath "$target.lock"){throw "Target open $target"}
        $place=[xml][IO.File]::ReadAllText((Join-Path $PSScriptRoot $name))
        foreach($key in 'FirePeaFX','CourtAudio'){
            $entry=$place.SelectNodes("//Item[Properties/string='$key']/Properties/ProtectedString")
            if($entry.Count -ne 1){throw "$key manifest"}
            $entry[0].InnerText=[IO.File]::ReadAllText((Join-Path $PSScriptRoot "work/FirePea222/release/src/$key.luau")).Replace([string][char]13,'')
        }
        $place.Save($target)
        Write-Output "Built $target"
    }
}finally{Pop-Location}