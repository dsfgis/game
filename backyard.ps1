# Window garden. Coordinates stay local until the villa is moved to X=16000.
function Add-RoundProp($name,[double]$x,[double]$y,[double]$z,$w,$h,$d,$color,$shape,$yaw=0){
    Detail $name $x $y $z $w $h $d $color 0 $yaw
    $kind=$place.CreateElement('token')
    $kind.SetAttribute('name','shape')
    $kind.InnerText=[string]$shape
    [void]$yard.LastChild.Properties.AppendChild($kind)
}
$backRng=[Random]::new(113)
$null=Block Backyard 0 -1.14 95 168 1.5 110 '60ad3c' 1280
foreach($s in -1,1){
    for($i=0;$i -lt 7;$i++){for($j=0;$j -lt 10;$j++){
        $x=(15+10*$i)*$s; $z=57+9*$j
        $tone=if(($i+$j)%2){'64b941'}else{'55ac38'}
        Detail LawnSquare $x -.22 $z 10 .31 9 $tone
        if($i -ge 2 -or $j -gt 2){
            foreach($k in 0,1){
                $tx=$x+$backRng.Next(-4,5)
                $tz=$z+$backRng.Next(-3,4)
                Detail CloverLeaf $tx .003 $tz .69 .14 .41 '7eca49' 0 ($backRng.Next(180))
                if($j%3 -eq 1){Detail LawnDaisy ($tx+.32) .24 $tz .4 .24 .41 @('ffeb9e','ff7952')[$k] 0 33}
            }
        }
    }}
    for($j=0;$j -lt 14;$j++){
        $tx=$s*$backRng.Next(33,56); $tz=58+$j*5
        Add-RoundProp PoolBush $tx 1 $tz 4 4 4 '71b535' 0
        Add-RoundProp PoolBush ($tx+2) .71 $tz 3.1 3.1 3.1 '9dcc4c' 0
        foreach($k in -1,0,1){
            Detail BushBlossom ($tx+$k) (1.5+$backRng.NextDouble()) ($tz-1.53) .56 .56 .41 @('ffe7b8','ff885b')[$j%2] 0 0 36
        }
    }
    for($i=0;$i -lt 18;$i++){
        Detail PoolCoping ($s*9.57) -.013 (54.5+$i*4.5) 1.12 .37 4.43 @('d6cfc0','e6dfc9','bcb7aa')[$i%3]
        Detail PoolTile ($s*8.86) -.21 (54.5+$i*4.5) .31 .52 4.42 '187f95'
    }
    foreach($z in 67,115){
        Detail PoolLamp ($s*8.57) .071 $z .35 .08 1.17 'a9ffff'
    }
}
foreach($z in 51.85,133.65){
    foreach($k in -2..2){Detail PoolCoping (4*$k) -.013 $z 3.94 .37 1.12 'ddd6bc'}
}
$null=Block PoolWater 0 -.21 92.75 17.5 .42 80.7 '22bdcf' 272
foreach($s in -1,1){
    Detail PoolShade ($s*8.15) .013 92.75 1.08 .022 80.6 '1599b0'
    Detail WaterEdge ($s*7.69) .031 92.75 .18 .022 80.53 '71e4e2'
}
foreach($j in 0..45){
    $x=$backRng.Next(-65,65)/10;$z=$backRng.Next(54,132)
    Detail PoolRipple $x .049 $z ($backRng.Next(6,30)/10) .038 .13 @('71e4e8','b4f6ee','3bceda')[$j%3] 0 ($backRng.Next(-14,14))
}
foreach($i in 0..15){
    $a=$i*22.5;$r=$a*[Math]::PI/180
    Detail FloatRing (2.8+1.7*[Math]::Cos($r)) .32 (70-1.7*[Math]::Sin($r)) .92 .63 .78 @('ff7540','fff5d8')[[Math]::Floor($i/2)%2] 0 $a
}
foreach($z in 58,61){
    foreach($x in 8.3,10.2){Detail PoolRail $x .9 $z .21 2.2 .21 'c4e6e6'}
    Detail RailGrip 9.25 1.97 $z 2.08 .21 .21 'efefe3'
}
for($i=-14;$i -lt 14;$i++){
    foreach($j in 0,1){
        Detail PoolPatio (3+6*$i) -.11 (43.65+5.3*$j) 5.93 .31 5.22 @('dfd6bc','ebe2c7','d5cbb6')[$backRng.Next(3)]
    }
}
foreach($x in -24,-19,-14){
    foreach($z in 54.8,60,65.2,70.4){Detail VanParking $x -.078 $z 4.94 .29 5.14 'd7cdb8'}
}
$beforeShade=$yard.LastChild
Umbrella 19 62 @('f95838','ffb133','fff2a3','55c683','4899be','7864bf','f98365','ffe088')
Resize-Group $beforeShade 19 0 62 .85 .68 .85
foreach($x in 15,22){
    Detail Lounger $x .62 57 3.25 .64 6.8 'f7e5b2'
    Detail LoungerBack $x 1.67 60 3.25 .37 3.88 'ffefc8' -32
    foreach($k in -1,0,1){
        Detail Towel ($x+$k*.86) 1 56.46 .46 .09 5.53 '349caa'
        Detail TowelBack ($x+$k*.86) 1.9 60 .46 .07 3.83 '349caa' -32
    }
}
foreach($x in -75..75){
    if($x%3){continue}
    $h=$backRng.Next(52,64)/10
    Detail YardSlat $x ($h/2) 136 2.93 $h .52 'ad794a' 0 0 ($backRng.Next(-2,3))
    Detail LeafWall $x 6.89 140 5.3 ($backRng.Next(33,69)/10) 6 '427e39' 0 ($backRng.Next(-14,15))
    if($x%12 -eq 0 -and $x -notin 12,-24,48){
        Detail GardenTree $x 9 144 1.7 18 1.7 '7e4e32'
        $crownH=$backRng.Next(11,22)
        $crownSize=$backRng.Next(13,22)
        Add-RoundProp Crown $x $crownH 144 $crownSize $crownSize $crownSize @('7aba43','79aa39','64a048')[$backRng.Next(3)] 0
        Add-RoundProp Crown ($x+5) ($crownH-2) 141 12 12 12 '96c64b' 0
    }
}
foreach($s in -1,1){
    foreach($j in 0..13){
        Detail YardHedge ($s*68) 3.5 (46+7*$j) 8 ($backRng.Next(74,99)/10) 8 '55983a'
    }
}
. (Join-Path $PSScriptRoot 'shopvan.ps1')
