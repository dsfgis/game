. (Join-Path $PSScriptRoot 'preview-render.ps1')
$before='Before' -in $args
$placeFile=if($before){'PlantDuel-Highlands-V61.1.rbxlx'}else{'PlantDuel-Highlands-V62.rbxlx'}
$review=if($before){'V62-Before'}else{'V62'}
$xml=[xml](Get-Content (Join-Path $PSScriptRoot $placeFile) -Raw)
$villa=$xml.SelectSingleNode("//Item[Properties/string='SpawnHouse']")
$garden=$xml.SelectSingleNode("//Item[Properties/string='Garden']")
foreach($scene in @(
    @('Hall',0,6.4,14,0,7.9,-29,84),
    @('Lobby',0,6.9,23,0,8.4,-29,92),
    @('Table',28,6.4,-3,47,3.5,4,76),
    @('Entry',0,6.5,-15,0,6.8,35,88),
    @('Salon',-29,6.6,2,-53,4.7,.3,84),
    @('Reading',-23,6.1,-10,-42,5.7,-32,80),
    @('Kitchen',22,6.8,-10,40,5,-31,83),
    @('Stairs',5,5.8,2,31,6.5,20,81),
    @('Window',-6,5.9,32,-7,4.9,55,100),
    @('Pool',-6,14.8,36.3,-9,6,59,107),
    @('Porch',-169,12,22,-228,10,0,62),
    @('Roof',-184,46,39,-232,12,0,57)
)){
    $name,$x,$y,$z,$tx,$ty,$tz,$hfov=$scene
    if($args.Count -and $name -notin $args){continue}
    $model=$villa
    if($x -lt -140){$model=$garden}else{$x+=16000;$tx+=16000}
    Save-Review $model $review $name $x $y $z $tx $ty $tz $hfov
}
