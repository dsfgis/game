# Pale limestone with warm joints and visible mineral flecks.
$paveColors=@('e5dec1','efe8cc','ede5ce','f2ebd1','ece2c7','e7e0ca')
$jointColor='aba08a'
$paveRng=[Random]::new(5129)
$detailRng=[Random]::new(735)

# U is along a strip and V is across it. A WedgePart lies on its triangular
# face, with its local Y pointing toward the tip and positive Z at the tall end.
function Add-StoneEnd($x,$z,$y,$run,$width,$du,$dv,$alongZ,$tint){
    if($run -lt .025){return}
    if($alongZ){
        Detail StoneEnd $x $y $z .04 $run $width $tint (90*$du) 0 (90*$du*$dv) 'WedgePart'
    }else{
        $rx=if($dv -eq 1){0}else{180}
        Detail StoneEnd $x $y $z .04 $run $width $tint $rx 0 (-90*$du*$dv) 'WedgePart'
    }
}

function Add-Hairline($name,$x1,$z1,$x2,$z2,$y,$w,$tone){
    $dx=$x2-$x1; $dz=$z2-$z1
    $len=[Math]::Sqrt($dx*$dx+$dz*$dz)
    $yaw=[Math]::Atan2(-$dz,$dx)*180/[Math]::PI
    Detail $name (($x1+$x2)/2) $y (($z1+$z2)/2) ($len+.038) .013 $w $tone 0 $yaw
}
function Add-StoneSprout($x,$y,$z){
    $spin=$paveRng.Next(180)
    foreach($i in 0,1,2){
        $angle=$spin+$i*120+$detailRng.Next(-22,23)
        $a=$angle*[Math]::PI/180
        $len=.51+.37*$paveRng.NextDouble()
        $tilt=$detailRng.Next(34,69)
        $r=.48*$len*[Math]::Cos($tilt*[Math]::PI/180)
        Detail JointLeaf ($x+$r*[Math]::Cos($a)) ($y+.45*$len*[Math]::Sin($tilt*[Math]::PI/180)) ($z-$r*[Math]::Sin($a)) $len .115 .205 @('407435','65913b','4b8435')[$i] 0 $angle $tilt
    }
}
function Add-StoneCrack($x,$z,$y,$alongZ,$side,$scale){
    # Hairlines grow inward from an edge, with a finer fork partway along.
    $hand=if($paveRng.Next(2)){1}else{-1}
    $x1=$x; $z1=$z
    $fork=$detailRng.Next(3) -ne 0
    $reach=.5+.6*$detailRng.NextDouble()
    foreach($k in 0,1,2){
        $u=$hand*$scale*$reach*(@(0.57,-0.05,0.68)[$k]+.42*($detailRng.NextDouble()-.5))
        $v=-$side*$scale*(.26+.44*$detailRng.NextDouble())
        if($alongZ){$nx=$x1+$v; $nz=$z1+$u}else{$nx=$x1+$u; $nz=$z1+$v}
        Add-Hairline StoneCrack $x1 $z1 $nx $nz ($y+.011+.001*$k) (.089-.021*$k) '958972'
        if($k -eq 1 -and $fork){
            $fx=$nx; $fz=$nz
            if($alongZ){$fx-=$side*.38*$scale;$fz-=$hand*.61*$scale}
            else{$fx-=$hand*.61*$scale;$fz-=$side*.38*$scale}
            Add-Hairline CrackFork $nx $nz $fx $fz ($y+.014) .044 'ab9f85'
        }
        $x1=$nx; $z1=$nz
    }
}
function Add-StoneBand($name,$alongZ,$cross,$w,$top,$gap,$tint,$u0,$u1,$slant0,$slant1){
    $left=$u0+$gap/2; $right=$u1-$gap/2
    $lo=$left+[Math]::Abs($slant0)/2
    $hi=$right-[Math]::Abs($slant1)/2
    $mid=($lo+$hi)/2
    $cy=$top-.02
    if($alongZ){
        Detail $name $cross $cy $mid $w .04 ($hi-$lo) $tint
        Add-StoneEnd $cross $left $cy ([Math]::Abs($slant0)) $w -1 (-[Math]::Sign($slant0)) $true $tint
        Add-StoneEnd $cross $right $cy ([Math]::Abs($slant1)) $w 1 ([Math]::Sign($slant1)) $true $tint
    }else{
        Detail $name $mid $cy $cross ($hi-$lo) .04 $w $tint
        Add-StoneEnd $left $cross $cy ([Math]::Abs($slant0)) $w -1 (-[Math]::Sign($slant0)) $false $tint
        Add-StoneEnd $right $cross $cy ([Math]::Abs($slant1)) $w 1 ([Math]::Sign($slant1)) $false $tint
    }
}
# Midpoints of successive joints vary, but both neighbours reuse the same
# slope. This keeps seams closed all the way across the road without overlap.
# All sculpted faces sit on an unbroken, level collision slab.
function Add-Flags($name,[bool]$alongZ,[double]$start,[double]$end,[double]$cross,[double]$width,[double]$top,[int]$count,[string]$zone,[int]$edge=0){
    $step=($end-$start)/$count
    $bend0=0; $u0=$start; $slant0=0.0
    $sparse=$zone -eq 'border'
    $fine=$zone -eq 'main'
    $lastEdge=0; $edgeRun=0
    $gap=if($sparse){.11}else{.082}
    for($n=0;$n -lt $count;$n++){
        $u1=$end; $slant1=0.0
        if($n -lt $count-1){
            $u1=$start+($n+1+$paveRng.NextDouble()*.31-.155)*$step
            $slant1=($paveRng.NextDouble()-.5)*[Math]::Min($step*.19,$width*.19)
            if([Math]::Abs($slant1) -lt .13 -or ($sparse -and $n%3 -ne 0)){$slant1=0.0}
        }
        $tint=$paveColors[$paveRng.Next($paveColors.Count)]
        $w=$width-.065
        $mid=($u0+$u1)*.5
        $span=$u1-$u0
        $bend1=0
        if($fine){
            # Both halves meet along the same crease. Share each kink with the next slab.
            if($n -lt $count-1){$bend1=($detailRng.NextDouble()-.5)*1.24}
            $b0=$u0+$bend0
            $b1=$u1+$bend1
            Add-StoneBand $name $alongZ ($cross-$w/4) ($w/2) $top $gap $tint (($u0-$slant0/2+$b0)/2) (($u1-$slant1/2+$b1)/2) ($bend0+$slant0/2) ($bend1+$slant1/2)
            Add-StoneBand StoneWing $alongZ ($cross+$w/4) ($w/2) $top $gap $tint (($u0+$slant0/2+$b0)/2) (($u1+$slant1/2+$b1)/2) ($slant0/2-$bend0) ($slant1/2-$bend1)
        }else{
            Add-StoneBand $name $alongZ $cross $w $top $gap $tint $u0 $u1 $slant0 $slant1
        }
        $side=if($edge){$edge}elseif($paveRng.Next(2)){1}else{-1}
        if($fine){
            if($edgeRun -ge 2){$side=-$lastEdge}
            $edgeRun=if($lastEdge -eq $side){$edgeRun+1}else{1}
            $lastEdge=$side
        }
        if($fine -and $n -gt 0 -and $n%5 -eq 2){
            # A few hairlines start at a dogleg instead of the grass verge.
            $u=$u0+$bend0
            if($alongZ){$cx=$cross;$cz=$u}else{$cx=$u;$cz=$cross}
            Add-StoneCrack $cx $cz $top (!$alongZ) $side (.6+$paveRng.NextDouble()*.45)
        }elseif(($fine -and $n%3 -ne 1) -or ($sparse -and $n%7 -eq 1) -or ($zone -eq 'entry' -and $n -eq 1)){
            $v=$cross+$side*($w*.5-.04)
            $origin=$mid+.34*$span*($detailRng.NextDouble()-.5)
            if($alongZ){$cx=$v;$cz=$origin}else{$cx=$origin;$cz=$v}
            Add-StoneCrack $cx $cz $top $alongZ $side (.64+$paveRng.NextDouble()*.72)
        }
        if($n -gt 0 -and (($fine -and $n%8 -in 1,4,6) -or ($sparse -and $n%9 -eq 3) -or ($zone -eq 'entry' -and $n -eq 2))){
            $t=$side*(.18+.22*$paveRng.NextDouble())
            $u=$u0+$t*$slant0+$bend0*(1-2*[Math]::Abs($t)); $v=$cross+$t*$w
            if($alongZ){Add-StoneSprout $v $top $u}else{Add-StoneSprout $u $top $v}
        }
        if($fine -and $n%4 -eq 0){
            # Clip a little grass over the straight verge at selected seams.
            $v=$cross-$side*($width*.5+.07)
            $u=$u1-$side*$slant1/2
            if($alongZ){Add-StoneSprout $v ($top-.10) $u}else{Add-StoneSprout $u ($top-.10) $v}
        }
        if($fine -or ($zone -eq 'entry' -and $n%2 -eq 0)){
            # Sun-bleached grains and pits cluster locally, leaving quiet areas.
            $u=$mid+.55*$span*($paveRng.NextDouble()-.5)
            $v=$cross+.62*$w*($paveRng.NextDouble()-.5)
            if($alongZ){$cx=$v;$cz=$u}else{$cx=$u;$cz=$v}
            $a=$paveRng.Next(175)
            $size=.55+.67*$detailRng.NextDouble()
            $dx=.38*[Math]::Sin($a)
            $dz=.44*[Math]::Cos($a)
            if($detailRng.Next(4)){
                Detail StoneMottle $cx ($top+.006) $cz (.52*$size) .011 (.31*$size) 'e4dac0' 0 $a
                Detail StoneFleck ($cx+$dx) ($top+.008) ($cz+$dz) .19 .012 .14 'ede5cc' 0 ($a+35)
            }
            Detail StonePit ($cx-$dx) ($top+.009) ($cz-$dz) .16 .013 .095 'b5aa93' 0 $a
        }
        $bend0=$bend1; $u0=$u1; $slant0=$slant1
    }
}
