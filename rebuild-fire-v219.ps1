# Recreate V219 from the two versioned sources and the verified V218 place files.
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $record=Get-Content -LiteralPath V218-frost.md -Raw
    foreach($name in 'PlantDuel-Highlands-V218.rbxlx','PlantDuel-V218-Practice.rbxlx','PlantDuel-V218-Showcase.rbxlx','PlantDuel-V218-Backpack.rbxlx'){
        if(!$record.Contains((Get-FileHash -LiteralPath $name).Hash)){throw "Mismatched baseline $name"}
        $target=Join-Path $PSScriptRoot ($name.Replace('V218','V219'))
        if(Test-Path -LiteralPath "$target.lock"){throw "Target open $target"}
        $place=[xml][IO.File]::ReadAllText((Join-Path $PSScriptRoot $name))
        foreach($key in 'FirePeaFX','CourtAudio'){
            $entry=$place.SelectNodes("//Item[Properties/string='$key']/Properties/ProtectedString")
            if($entry.Count -ne 1){throw "$key manifest"}
            $entry[0].InnerText=[IO.File]::ReadAllText((Join-Path $PSScriptRoot "work/FirePea219/release/src/$key.luau")).Replace([string][char]13,'')
        }
        $place.Save($target)
        Write-Output "Built $target"
    }
}finally{Pop-Location}