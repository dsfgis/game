# Models face local +X. Root is planted at y=0. No external mesh or texture assets.
function Add-Oval($name,$x,$y,$z,$w,$h,$d,$color,$rx=0,$ry=0,$rz=0){
    Detail $name $x $y $z $w $h $d $color $rx $ry $rz
    $mesh=Add-PlaceItem $yard.LastChild 'SpecialMesh' 'Oval'
    $props=$place.CreateDocumentFragment()
    $props.InnerXml="<token name='MeshType'>3</token><Vector3 name='Scale'><X>1</X><Y>1</Y><Z>1</Z></Vector3>"
    [void]$mesh.SelectSingleNode('Properties').AppendChild($props)
}
function Add-PeaPlant([bool]$doubleShot,[bool]$cap){
    $skin=if($doubleShot){'60c94e'}else{'91d94b'}
    $leaf=if($doubleShot){'348f3e'}else{'56ad3c'}
    $dark=if($doubleShot){'31843c'}else{'4a9938'}
    $stem=if($doubleShot){'51ad45'}else{'72bd46'}
    $shade=if($doubleShot){'42a947'}else{'64b83e'}
    $sun=if($doubleShot){'91e66a'}else{'b9ea70'}
    $freckle=if($doubleShot){'378f3d'}else{'67a739'}
    # Four sweeping leaves on a curved stem.
    foreach($s in -1,1){
        foreach($q in -1,1){
            $x=.55*$q
            $z=.48*$s
            $colour=if($q -gt 0){$(if($doubleShot){'399f41'}else{'65b945'})}else{$leaf}
            Add-Oval Rosette $x .256 $z 1.38 .472 1.02 $colour 0 (-43*$s*$q) (6*$q)
            Add-Oval Rosette (.77*$q) .294 (.72*$s) 1.06 .34 .74 $colour 0 (-43*$s*$q) (-12*$q)
            Add-Oval LeafVein ($x*.93) .474 ($z*.93) 1.01 .036 .051 $dark 0 (-43*$s*$q) (5*$q)
            Add-Oval LeafTip (1.03*$q) .195 (.95*$s) .44 .167 .355 $colour 0 (-43*$s*$q) (-37*$q)
        }
    }
    $thick=if($doubleShot){.37}else{.266}
    foreach($j in 0..9){
        $t=$j/9
        Add-Oval Stalk (-.208*[Math]::Sin(2.35*$t)) (.405+$t*1.03) 0 $thick .44 $thick $stem 0 0 (25*[Math]::Cos(2.35*$t))
    }
    Add-Oval Calyx -.122 1.55 0 .73 .45 .72 $dark
    if($doubleShot){
        foreach($i in -1,0,1){
            $y=2.60+.34*$i
            Add-Oval CrownLeaf -1.064 $y (-.092*$i) 1.47 .47 .74 $leaf 0 (-11*$i) (-29*$i)
            Add-Oval CrownTip (-1.58+.14*[Math]::Abs($i)) ($y+.34*$i) (-.2*$i) .67 .197 .265 $dark 0 0 (-45*$i)
            foreach($s in -1,1){
                Add-Oval LeafRib -1.08 $y (-.092*$i+.23*$s) .63 .051 .053 '203e2a' 0 0 (-31*$i)
            }
        }
    }elseif(!$cap){
        Add-Oval CrownLeaf -1.36 2.733 .042 1.16 .285 .89 $leaf 0 0 12
        Add-Oval Curl -1.856 2.595 .19 .72 .21 .46 '60b441' 0 0 56
        Add-Oval CurlTip -1.969 2.274 .26 .282 .135 .217 $dark 0 0 105
    }else{
        Add-Oval CrownLeaf -.22 2.985 0 1.93 1.293 1.817 '62bb64' 0 0 8
        Add-Oval CapBand -.212 2.92 0 1.969 .25 1.85 '246a4d' 0 0 8
        Add-Oval CapTop -.11 3.198 0 1.569 .879 1.641 'dbf4de' 0 0 9
        Add-Oval HatBill -1.124 2.656 0 1.318 .148 1.44 'cbf4dd' 0 0 28
        Add-Oval HatLining -1.122 2.598 0 1.336 .123 1.45 '32854a' 0 0 28
        Add-Oval CapButton -.221 3.651 0 .211 .124 .21 '3e993d'
        foreach($s in -1,1){
            Add-Oval CapBadge -.21 3.18 (.83*$s) .229 .375 .071 '36983c' (-18*$s) 0 -34
            Add-Oval CapBadge -.418 3.155 (.797*$s) .179 .28 .088 'a9e74c' (-18*$s) 0 41
        }
    }
    $width=if($doubleShot){2.34}else{2.19}
    $height=if($doubleShot){1.84}else{2.04}
    Add-Oval Head -.04 2.362 0 $width $height 2.06 $skin
    Add-Oval CheekShade -.047 2.118 0 ($width*.9) 1.42 1.63 $shade
    Add-Oval PodThroat .697 2.328 0 1.09 1.23 1.25 $skin 0 0 3
    Add-Oval PodNeck 1.025 2.334 0 .91 1.058 1.094 $skin 0 0 4
    Add-Oval BlossomBack 1.228 2.347 0 .549 1.413 1.43 $shade 0 0 6
    Add-Oval BlossomRim 1.292 2.35 0 .476 1.56 1.49 $(if($doubleShot){'79d958'}else{'a4e65a'}) 0 0 6
    Add-Oval BlossomShade 1.41 2.388 0 .292 1.254 1.205 $(if($doubleShot){'377b39'}else{'518f36'}) 0 0 6
    Add-Oval Mouth 1.473 2.39 0 .196 1.061 1.016 $(if($doubleShot){'193f27'}else{'234c29'}) 0 0 6
    foreach($s in -1,1){
        if($doubleShot){
            Add-Oval Eye .695 2.747 (.718*$s) .415 .474 .293 '10221e' (-12*$s) (39*$s) 12
            Add-Oval Glint .777 2.845 (.826*$s) .146 .178 .104 'fffef3'
            Add-Oval Glint .734 2.687 (.851*$s) .064 .068 .05 'adddc2'
        }else{
            Add-Oval Eye .676 2.827 (.618*$s) .411 .539 .309 '142711' (-16*$s) (36*$s) 2
            Add-Oval Glint .763 2.935 (.732*$s) .151 .165 .115 'ffffef'
            Add-Oval Glint .746 2.777 (.768*$s) .069 .066 .052 'eaffca'
        }
        Add-Oval RimGlint 1.341 2.964 (.292*$s) .085 .058 .292 $sun (25*$s) 0 5
        $cheek=if($doubleShot){1.175}else{1.057}
        Add-Oval Freckle .495 2.409 (.841*$s*$cheek) .085 .069 .072 $freckle
        Add-Oval Freckle .372 2.45 (.891*$s*$cheek) .069 .063 .066 $freckle
        if($doubleShot){
            Add-Oval Freckle .305 2.341 (1.036*$s) .066 .064 .044 $freckle
            Add-Oval Brow .611 3.016 (.656*$s) .766 .207 .264 '24532b' (-14*$s) (39*$s) -23
            Add-Oval BrowTip .395 3.107 (.778*$s) .315 .152 .198 '24532b' 0 (27*$s) 5
        }
        Add-Oval Dew -.428 2.934 (.566*$s) .456 .165 .192 $sun (-41*$s) (15*$s) 27
    }
}
function Add-Walnut{
    Add-Oval Husk -.13 1.43 0 2.04 2.85 2.35 'bc7136'
    Add-Oval Shell .126 1.481 0 2.012 2.87 2.297 'e9ab5e'
    # Uneven facets run along a single deep shell split. Flat regions break up the rim.
    foreach($deg in 2,24,53,71,98,126,154,184,209,228,253,285,306,332){
        $a=[Math]::PI*$deg/180
        $u=[Math]::Sin($a)
        $v=[Math]::Cos($a)
        $w=1-.154*$v
        $dz=.94*$u*$w
        $y=1.506+1.148*$v
        $length=.82+.17*[Math]::Sin(3*$a)
        Add-Oval Seam -.218 $y $dz .48 $length .606 '985326' (-$deg)
        Add-Oval ShellRidge -.103 $y $dz .524 $length .651 'e9b975' (-$deg)
        if($deg%2 -eq 0){
            Add-Oval Kernel .332 $y ($dz*.948) .94 ($length+.064) .58 'eba64e' (-$deg)
        }
    }
    Add-Oval LowerHull .305 1.099 0 1.509 2.07 2.346 'db913e'
    Add-Oval UpperHull .326 2.02 0 1.476 1.778 1.92 'e9ae64'
    Add-Oval Cheeks .544 1.51 0 1.301 2.536 2.19 'e9ab5e'
    foreach($s in -1,1){
        $z=.481*$s
        $ey=.018*$s
        Add-Oval Socket 1.052 (1.748+$ey) $z .266 .822 .789 '512e20' 0 (-23*$s)
        Add-Oval Eye 1.081 (1.756+$ey) $z .28 .767 .729 'fff8e8' 0 (-23*$s)
        Add-Oval Pupil 1.228 (1.78+$ey) (.446*$s) .086 .181 .155 '271910'
        Add-Oval Glint 1.269 (1.822+$ey) (.446*$s-.018) .031 .049 .045 'fffde9'
        # Shallow curved brows and a small, slightly crooked smile.
        Add-Oval Brow .944 (2.298+$ey) (.414*$s) .118 .065 .275 '723812' (9*$s) (-22*$s) 16
        Add-Oval BrowTip .882 (2.25+$ey) (.578*$s) .144 .056 .197 '723812' (33*$s) (-30*$s) 16
        Add-Oval Smile 1.189 (1.304+.009*$s) (.077*$s) .054 .042 .205 '623319' (-9*$s)
        Add-Oval Dimple 1.181 (1.349+.01*$s) (.169*$s) .055 .097 .042 '673819' (21*$s)
        foreach($i in 0..2){
            Add-Oval ShellFleck (.977-.105*$i) (.924+.095*$i) ($s*(.55+.139*$i)) .085 .169 .108 'cf862d' (-28*$s) (-34*$s) -25
        }
    }
    # These recessed kernels appear when the fallback shell breaks.
    foreach($side in -1,1){
        Add-Oval InnerKernel -.28 2.54 (.36*$side) .83 .54 .81 'fff0bb' (-21*$side)
        Clear-Part $yard.LastChild
        Add-Oval SideKernel .12 1.66 (.91*$side) .77 .94 .39 'ffe5a2' (-16*$side)
        Clear-Part $yard.LastChild
    }
    # Two hidden fracture stages are revealed in the match by remaining HP.
    foreach($row in @(
        @('Chip',.78,2.56,-.29,.411,31,54),
        @('Chip',.886,2.443,-.407,.287,-40,52),
        @('Chip',.975,2.323,-.346,.308,23,43),
        @('Split',.885,1.054,.837,.425,-32,-18),
        @('Split',.947,.874,.674,.406,41,-15),
        @('Split',.855,.644,.578,.392,-13,-26)
    )){
        $nm,$x,$y,$z,$h,$rx,$rz=$row
        Add-Oval $nm $x $y $z .095 $h .084 '713c22' $rx 0 $rz
        Clear-Part $yard.LastChild
    }
    Add-Oval SmileCrease 1.174 1.192 0 .055 .034 .152 'a45c25'
    Add-Oval KernelShine .66 2.68 .22 .188 .085 .5 'eec483' 22 -10 -14
}
function Save-DuelPlant($plant,$path){
    $doc=[xml]'<roblox version="4"/>'
    [void]$doc.DocumentElement.AppendChild($doc.ImportNode($plant,$true))
    $doc.Save((Join-Path $PSScriptRoot $path))
}
function Add-DuelPlants{
    $folder=Add-PlaceItem $storage 'Folder' 'DuelPlants'
    $elevation=0
    foreach($id in 'Pea','PeaCap','Double','Nut'){
        $yard=Add-PlaceItem $folder 'Model' $id
        Detail Root 0 0 0 .1 .1 .1 'ffffff'
        Clear-Part $yard.LastChild
        if($id -eq 'Nut'){Add-Walnut}else{Add-PeaPlant ($id -eq 'Double') ($id -eq 'PeaCap')}
        foreach($props in $yard.SelectNodes('Item/Properties')){
            if($props.string.InnerText -in 'Head','PodThroat','PodNeck','BlossomRim','Dew','Rosette','LeafTip','LeafVein','CrownLeaf','Shell','Husk','ShellRidge','Kernel','UpperHull','LowerHull','Cheeks'){
                $props.SelectSingleNode("token[@name='Material']").InnerText='256'
            }
            foreach($field in 'CanTouch','CanQuery','CastShadow'){
                $flag=$place.CreateElement('bool')
                $flag.SetAttribute('name',$field)
                $flag.InnerText='false'
                [void]$props.AppendChild($flag)
            }
        }
        Save-DuelPlant $yard ("PlantDuel-V107-"+$id+".rbxmx")
    }
}
Add-DuelPlants
