# Each walk retains a single level collision surface under the stonework.
foreach($side in -1,1){
    $null=Block MainWalk 0 .166 (30.525*$side) 8 .201 50.05 $jointColor 816
    $from=if($side -lt 0){-55.55}else{5.5}
    Add-Flags WalkTile $true $from ($from+50.05) 0 8 .296 7 'main'
    BorderBed (10.6*$side) (26*$side) 2
    Flower (-9.6*$side) (44*$side) 'fff4d7' .76
    Tuft (-11*$side) (43.54*$side) .54
}
$null=Block HomeWalk -126 .165 0 220 .19 8 $jointColor 816
Add-Flags HomeFlag $false -236 -16 0 8 .299 28 'main'
