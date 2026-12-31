# Only decorates non-playable margins. These use their own random stream to
# preserve terrain generation, flower placement and combat coordinates.
function Add-CourtFlags($alongZ,$cross,$width,$top,$start,$end,$count,$side,$gate,$localRng){
    $u=$start
    $run=($end-$start)/$count
    $slant=0
    for($i=1;$i -le $count;$i++){
        $next=$start+$i*$run
        $tilt=0
        if($i -lt $count){
            $next+=($localRng.NextDouble()-.5)*.32*$run
            $tilt=($localRng.NextDouble()-.5)*.22*$width
            if([Math]::Abs($tilt) -lt .085){$tilt=0}
        }
        $tint=$courtStone[$localRng.Next($courtStone.Count)]
        $before=$yard.LastChild
        Add-StoneBand PathSlab $alongZ $cross $width $top .055 $tint $u $next $slant $tilt
        for($slab=$before.NextSibling;$null -ne $slab;$slab=$slab.NextSibling){
            if($slab.GetAttribute('class') -eq 'WedgePart'){$slab.Properties.string.InnerText='SlabCorner'}
            $slab.Properties.token.InnerText='816'
        }
        if($i -lt $count){
            $v0=$cross-$width/2; $v1=$cross+$width/2
            $a=$next-$tilt/2; $b=$next+$tilt/2
            if($alongZ){Add-Hairline PathJoint $v0 $a $v1 $b ($top-.012) .092 $jointColor}
            else{Add-Hairline PathJoint $a $v0 $b $v1 ($top-.012) .092 $jointColor}
        }
        # Tiny mineral chips and occasional split corners. Keep the team
        # stripes, footplates and bridge clear.
        $mid=($next+$u)*.5
        if(($alongZ -and [Math]::Abs($mid-$gate) -gt 4.4) -or (!$alongZ -and ([math]::Abs($mid-$gate) -gt 13 -or [math]::Abs($mid-$gate) -lt 8.4))){
            $at=$cross+($localRng.NextDouble()-.5)*.45*$width
            if($alongZ){$px=$at;$pz=$mid}else{$px=$mid;$pz=$at}
            $yaw=$localRng.Next(180)
            Detail LimestoneGrain $px ($top+.009) $pz .28 .013 .15 'd7ceb4' 0 $yaw
            Detail LimestoneGrain ($px+.18) ($top+.01) ($pz-.14) .106 .014 .084 'bfb396' 0 ($yaw+34)
            if($i%2 -eq 1 -and ($alongZ -or $i -eq 1 -or $i -eq 5)){
                $lip=$cross+$side*($width/2-.04)
                if($alongZ){$px=$lip}else{$pz=$lip}
                Add-StoneCrack $px $pz $top $alongZ $side (.45+$localRng.NextDouble()*.2)
            }
        }
        for($p=$before.NextSibling;$null -ne $p;$p=$p.NextSibling){
            if($p.Properties.string.InnerText -in 'StoneCrack','CrackFork'){$p.Properties.string.InnerText='LimestoneCrack'}
            Set-SodDetail $p
        }
        $slant=$tilt; $u=$next
    }
}

# Place overlapping leaf fans at irregular intervals along and across the
# stone edge. The tips lean towards the path and never reach a starting pad.
function Add-VergeFans($x,$z,$alongZ,$radius,$span,$side,$localRng){
    $count=if($alongZ){9}else{12}
    $axis=if($alongZ){0}else{-90}
    if($side -lt 0){$axis+=180}
    for($i=0;$i -lt $count;$i++){
        # A pair, then a gap and a single sprig. Alternate the denser side.
        if($i%3 -eq 0){$start=-$span+(6*[Math]::Floor($i/3)+.52+.63*$localRng.NextDouble())*$span/$count}
        $u=switch($i%3){
            0 {$start}
            1 {$start+.63+.52*$localRng.NextDouble()}
            2 {$start+(.8+.65*$localRng.NextDouble())*3*$span/$count}
        }
        $u*=$side
        $outer=$i%3 -ne 1 -and !($alongZ -and [math]::Abs($u) -lt 4.5)
        $reach=if($outer){$radius+.27}else{$radius-.48-.33*$localRng.NextDouble()}
        if($alongZ){$px=$x+$side*$reach;$pz=$z+$u}else{$px=$x+$u;$pz=$z+$side*$reach}
        $base=if($outer){.806}else{.712}
        $w=if($i%3 -eq 1){.56+.36*$localRng.NextDouble()}else{.82+.49*$localRng.NextDouble()}
        foreach($k in -1,0,1){
            $angle=$axis+60*$k+$localRng.Next(-28,29)
            $pitch=if($k){$localRng.Next(24,48)}else{$localRng.Next(38,66)}
            $len=(.54+$localRng.NextDouble()*.32)*$w
            $t=$angle*[Math]::PI/180
            $v=$pitch*[Math]::PI/180
            $r=$len*.43*[Math]::Cos($v)
            $green=@('53963d','9ada55','76be3c')[$k+1]
            $piece=if($k){'VergeLeaf'}else{'VergeBlade'}
            Detail $piece ($px+$r*[Math]::Cos($t)) ($base+.42*$len*[math]::Sin($v)) ($pz-$r*[Math]::Sin($t)) $len .102 (.184*$w) $green 0 $angle $pitch
            Set-GardenOval $yard.LastChild $false
        }
    }
}

function Add-FieldMargins($x,$z,$halfX,$halfZ,$galleryZ,$deckDepth,$side,$index){
    $detailRng=[Random]::new(10231+13*$index+$side)
    $paveRng=[Random]::new(19651+29*$index+$side)
    $jitter=[Random]::new(33751+17*$index+$side)
    $width=21-$halfX-.44
    Add-CourtFlags $true ($x+(21-.5*$width)*$side) $width .805 ($z-$halfZ) ($z+$halfZ) 9 $side $z $jitter
    foreach($sign in -1,1){
        $center=$x+13.23*$sign
        Add-CourtFlags $false ($z+$galleryZ*$side) ($deckDepth-.67) .839 ($center-7.45) ($center+7.45) 5 $side $x $jitter
    }
    Add-VergeFans $x $z $true $halfX $halfZ $side $jitter
    Add-VergeFans $x $z $false $halfZ $halfX $side $jitter
}
