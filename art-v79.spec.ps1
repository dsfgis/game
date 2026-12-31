$ErrorActionPreference='Stop'
function Get-EmbeddedSources([string]$name){
    $doc=[xml](Get-Content -LiteralPath $name -Raw -Encoding utf8)
    $scripts=@{}
    foreach($e in $doc.SelectNodes("//Item[Properties/ProtectedString[@name='Source']]/Properties")){
        $key=$e.SelectSingleNode("string[@name='Name']").InnerText
        $scripts[$key]=$e.SelectSingleNode("ProtectedString[@name='Source']").InnerText
    }
    $scripts
}
$old=Get-EmbeddedSources 'PlantDuel-Highlands-V78.rbxlx'
$new=Get-EmbeddedSources 'PlantDuel-Highlands-V79.rbxlx'
$delta=@($new.Keys | Where-Object { $new[$_] -cne $old[$_]} |Sort-Object)
if (($delta -join ',') -ne 'CourtAudio,Duel,GardenCast,GardenUI,Harvest,SunLeague' -or $old.Count -ne $new.Count){throw "Review changed scripts $delta"}
foreach($field in 'Combat','Coconut','CourtView','Dragon','GardenBot','GardenSkin','GardenFX','PlantEffects','PlantModels','PlantShow','PlantMotion','JuiceEffects','DuelClient','PlantShape','MelonSkin'){
    if(!$old[$field] -or $old[$field] -cne $new[$field]){throw "Changed $field"}
}
"PASS $($old.Count-6) original scripts identical. Changed or added modules: $($delta -join ', ')"
foreach($file in Get-ChildItem -File -Path 'PlantDuel-*V78*.rbxlx'){
    if(!(Get-Content -Raw V78-tests.md).Contains((Get-FileHash -LiteralPath $file.FullName).Hash)){throw $file.Name}
}
'PASS previous 3 places still match V78 release'
