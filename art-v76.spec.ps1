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
$old=Get-EmbeddedSources 'PlantDuel-Highlands-V75.rbxlx'
$new=Get-EmbeddedSources 'PlantDuel-Highlands-V76.rbxlx'
$delta=@($new.Keys | Where-Object { $new[$_] -cne $old[$_]} |Sort-Object)
if (($delta -join ',') -ne 'Coconut,CourtAudio,GardenCast,GardenFX,GardenSkin,GardenUI,JuiceEffects' -or $old.Count -ne $new.Count-1){throw "Review changed scripts $delta"}
foreach($field in 'Combat','Harvest','GardenBot','SunLeague','PlantModels','PlantShow','PlantMotion','CourtView','Duel','DuelClient','PlantShape','MelonSkin'){
    if(!$old[$field] -or $old[$field] -cne $new[$field]){throw "Changed $field"}
}
"PASS $($old.Count-6) original scripts identical. Changed or added modules: $($delta -join ', ')"
foreach($file in Get-ChildItem -File -Path 'PlantDuel-*V75*.rbxlx'){
    if(!(Get-Content -Raw V75-tests.md).Contains((Get-FileHash -LiteralPath $file.FullName).Hash)){throw $file.Name}
}
'PASS previous 3 places still match V75 release'
