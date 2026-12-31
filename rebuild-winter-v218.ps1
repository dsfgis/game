# Recreate V218 from the two versioned sources and the verified V217 place files.
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $record=Get-Content -LiteralPath V217-firepea.md -Raw
    foreach($name in 'PlantDuel-Highlands-V217.rbxlx','PlantDuel-V217-Practice.rbxlx','PlantDuel-V217-Showcase.rbxlx','PlantDuel-V217-Backpack.rbxlx'){
        if(!$record.Contains((Get-FileHash -LiteralPath $name).Hash)){throw "Mismatched baseline $name"}
        $target=Join-Path $PSScriptRoot ($name.Replace('V217','V218'))
        if(Test-Path -LiteralPath "$target.lock"){throw "Target open $target"}
        $place=[xml][IO.File]::ReadAllText((Join-Path $PSScriptRoot $name))
        foreach($key in 'FrostFX','WinterLake'){
            $entry=$place.SelectNodes("//Item[Properties/string='$key']/Properties/ProtectedString")
            if($entry.Count -ne 1){throw "$key manifest"}
            $entry[0].InnerText=[IO.File]::ReadAllText((Join-Path $PSScriptRoot "work/Frost218/release/src/$key.luau")).Replace([string][char]13,'')
        }
        $place.Save($target)
        Write-Output "Built $target"
    }
}finally{Pop-Location}