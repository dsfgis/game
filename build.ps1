$ErrorActionPreference = 'Stop'
$place = [xml]'<roblox version="4"><Item class="Workspace"><Properties><string name="Name">Workspace</string></Properties></Item></roblox>'

function Add-PlaceItem($Parent, $Class, $Name) {
    $item = $place.CreateElement('Item')
    $item.SetAttribute('class', $Class)
    $props = $place.CreateElement('Properties')
    [void]$item.AppendChild($props)
    $label = $place.CreateElement('string')
    $label.SetAttribute('name','Name')
    $label.InnerText = $Name
    [void]$props.AppendChild($label)
    [void]$Parent.AppendChild($item)
    return ,$item
}
function Add-Script($Parent, $Class, $Name, $File) {
    $item = Add-PlaceItem $Parent $Class $Name
    $source = $place.CreateElement('ProtectedString')
    $source.SetAttribute('name','Source')
    $source.InnerText = [IO.File]::ReadAllText((Join-Path $PSScriptRoot $File))
    [void]$item.SelectSingleNode('Properties').AppendChild($source)
}
$storage = Add-PlaceItem $place.DocumentElement 'ReplicatedStorage' 'ReplicatedStorage'
$server = Add-PlaceItem $place.DocumentElement 'ServerScriptService' 'ServerScriptService'
$starter = Add-PlaceItem $place.DocumentElement 'StarterPlayer' 'StarterPlayer'
$clients = Add-PlaceItem $starter 'StarterPlayerScripts' 'StarterPlayerScripts'
Add-Script $storage 'ModuleScript' 'Combat' 'src/Combat.luau'
Add-Script $storage 'ModuleScript' 'Frost' 'src/Frost.luau'
Add-Script $storage 'ModuleScript' 'WinterLake' 'src/WinterLake.luau'
Add-Script $storage 'ModuleScript' 'FrostFX' 'src/FrostFX.luau'
Add-Script $storage 'ModuleScript' 'Spiral' 'src/Spiral.luau'
Add-Script $storage 'ModuleScript' 'SpiralFX' 'src/SpiralFX.luau'
Add-Script $storage 'ModuleScript' 'EmberSerpent' 'src/EmberSerpent.luau'
Add-Script $storage 'ModuleScript' 'SerpentFX' 'src/SerpentFX.luau'
Add-Script $storage 'ModuleScript' 'FlameSpine' 'src/FlameSpine.luau'
foreach($module in 'FirePea','FirePeaFX','FlameCrown','Harvest','SunLeague','GardenBot','GardenUI','Coconut','Dragon','TorchFive','GardenSkin','GardenCast','GardenFX','DuelHud','ShowTiming','ShowEffects','PlantShow','DisplaySettings','DisplayPanel','PlantModels','PlantShape','PlantMotion','CourtPath','CourtAudio','ElementEffects','OrbEffects','ImpactFeedback','MelonSkin','MelonRig','Melon','PlantFace','PlantWear','CourtSurface','SprayShapes','JuiceEffects'){
    Add-Script $storage 'ModuleScript' $module "src/$module.luau"
}
Add-Script $storage 'ModuleScript' 'CitronFlight' 'src/CitronFlight.luau'
Add-Script $storage 'ModuleScript' 'DoubleSurface' 'src/DoubleSurface.luau'
Add-Script $storage 'ModuleScript' 'DoublePaint' 'src/DoublePaint.luau'
Add-Script $storage 'ModuleScript' 'DoubleFive' 'src/DoubleFive.luau'
foreach($module in 'AceWear','AceArt','AceLight','AceCards','AceImpact','AceCast','AceCrest','AceTiming','AceStrike','AceFinale'){
    Add-Script $storage 'ModuleScript' $module "src/$module.luau"
}
Add-Script $storage 'ModuleScript' 'PeaFive' 'src/PeaFive.luau'
Add-Script $storage 'ModuleScript' 'CandyPea' 'src/CandyPea.luau'
Add-Script $storage 'ModuleScript' 'SweetModels' 'src/SweetModels.luau'
Add-Script $storage 'ModuleScript' 'SweetPaint' 'src/SweetPaint.luau'
Add-Script $storage 'ModuleScript' 'SweetFX' 'src/SweetFX.luau'
Add-Script $storage 'ModuleScript' 'PeaSquad' 'src/PeaSquad.luau'
Add-Script $storage 'ModuleScript' 'DoubleDrones' 'src/DoubleDrones.luau'
Add-Script $storage 'ModuleScript' 'RainShapes' 'src/RainShapes.luau'
Add-Script $storage 'ModuleScript' 'MelonStorm' 'src/MelonStorm.luau'
Add-Script $storage 'ModuleScript' 'PlantEffects' 'src/PlantEffects.luau'
Add-Script $storage 'ModuleScript' 'CourtView' 'src/CourtView.luau'
Add-Script $storage 'ModuleScript' 'PlantBook' 'src/PlantBook.luau'
Add-Script $storage 'ModuleScript' 'PlantBag' 'src/PlantBag.luau'
Add-Script $server 'ModuleScript' 'PlantArchive' 'src/PlantArchive.luau'
Add-Script $server 'Script' 'Duel' 'src/Duel.server.luau'
Add-Script $clients 'LocalScript' 'DuelClient' 'src/Duel.client.luau'
Add-Script $clients 'LocalScript' 'GardenLife' 'src/GardenLife.client.luau'
# One local indexed texture shared by every court. Keep each value under 64 KiB.
if(!('Meadow' -as [type])){Add-Type -Path (Join-Path $PSScriptRoot 'Meadow.cs')}
$meadow=[Meadow]::new()
$art=Add-PlaceItem $storage 'Folder' 'Meadow'
function Add-SwatchData($key,$value){
    $band=Add-PlaceItem $art 'StringValue' $key
    $text=$place.CreateElement('string')
    $text.SetAttribute('name','Value')
    $text.InnerText=$value
    [void]$band.Properties.AppendChild($text)
}
Add-SwatchData Palette $meadow.Palette
foreach($bandNo in 0..9){Add-SwatchData "Band$bandNo" ($meadow.RowBand(64*$bandNo))}
Add-Script $clients 'LocalScript' 'MeadowCover' 'src/MeadowCover.client.luau'
. (Join-Path $PSScriptRoot 'garden.ps1')
. (Join-Path $PSScriptRoot 'plants.ps1')
$target = Join-Path $PSScriptRoot 'PlantDuel-Highlands-V220.rbxlx'
if (Test-Path -LiteralPath "$target.lock") { throw "Close the target place before building: $target" }
$place.Save($target)
Write-Output $target
