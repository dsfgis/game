# Recreate V221 from the two versioned sources and the verified V220 place files.
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $record=Get-Content -LiteralPath V220-frost.md -Raw
    foreach($name in 'PlantDuel-Highlands-V220.rbxlx','PlantDuel-V220-Practice.rbxlx','PlantDuel-V220-Showcase.rbxlx','PlantDuel-V220-Backpack.rbxlx'){
        if(!$record.Contains((Get-FileHash -LiteralPath $name).Hash)){throw "Mismatched baseline $name"}
        $target=Join-Path $PSScriptRoot ($name.Replace('V220','V221'))
        if(Test-Path -LiteralPath "$target.lock"){throw "Target open $target"}
        $place=[xml][IO.File]::ReadAllText((Join-Path $PSScriptRoot $name))
        foreach($key in 'FirePeaFX','CourtAudio'){
            $entry=$place.SelectNodes("//Item[Properties/string='$key']/Properties/ProtectedString")
            if($entry.Count -ne 1){throw "$key manifest"}
            $entry[0].InnerText=[IO.File]::ReadAllText((Join-Path $PSScriptRoot "work/FirePea221/release/src/$key.luau")).Replace([string][char]13,'')
        }
        $place.Save($target)
        Write-Output "Built $target"
    }
}finally{Pop-Location}