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
$old=Get-EmbeddedSources 'PlantDuel-Highlands-V82.rbxlx'
$new=Get-EmbeddedSources 'PlantDuel-Highlands-V83.rbxlx'
$delta=@($new.Keys | Where-Object { $new[$_] -cne $old[$_]} |Sort-Object)
if (($delta -join ',') -ne 'CourtView,Dragon,GardenCast,GardenFX,GardenSkin,ImpactFeedback,PlantShow,ShowTiming' -or $old.Count -ne $new.Count){throw "Review changed scripts $delta"}
foreach($field in 'Harvest','Coconut','Duel','Melon','GardenBot','MelonRig','ShowEffects','PlantEffects','PlantModels','Combat','CourtAudio','DuelClient','PlantMotion','JuiceEffects','DuelHud','PlantShape','MelonSkin'){
    if(!$old[$field] -or $old[$field] -cne $new[$field]){throw "Changed $field"}
}
"PASS $($old.Count-$delta.Count) original scripts identical. Changed or added modules: $($delta -join ', ')"
foreach($file in Get-ChildItem -File -Path 'PlantDuel-*V82*.rbxlx'){
    if(!(Get-Content -Raw V82-tests.md).Contains((Get-FileHash -LiteralPath $file.FullName).Hash)){throw $file.Name}
}
'PASS previous 3 places still match V82 release'
