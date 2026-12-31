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
$old=Get-EmbeddedSources 'PlantDuel-Highlands-V86.rbxlx'
$new=Get-EmbeddedSources 'PlantDuel-Highlands-V87.rbxlx'
$delta=@($new.Keys | Where-Object { $new[$_] -cne $old[$_]} |Sort-Object)
if (($delta -join ',') -ne 'GardenFX,GardenSkin,Harvest' -or $old.Count -ne $new.Count){throw "Review changed scripts $delta"}
foreach($field in 'GardenCast','PlantModels','MelonRig','Dragon','Melon','GardenBot','DuelClient','Combat','SunLeague','GardenUI','ShowEffects','Coconut','Duel','JuiceEffects','PlantEffects','CourtView','CourtAudio','PlantShow','PlantMotion','MeadowCover','DuelHud','PlantShape','MelonSkin'){
    if(!$old[$field] -or $old[$field] -cne $new[$field]){throw "Changed $field"}
}
"PASS $($old.Count-$delta.Count) original scripts identical. Changed or added modules: $($delta -join ', ')"
foreach($file in Get-ChildItem -File -Path 'PlantDuel-*V86*.rbxlx'){
    if(!(Get-Content -Raw V86-tests.md).Contains((Get-FileHash -LiteralPath $file.FullName).Hash)){throw $file.Name}
}
'PASS previous 3 places still match V86 release'
