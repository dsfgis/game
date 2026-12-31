param([switch]$Movie)
# Read client poses and local FX at fixed times. Geometry only, no simulated damage labels.
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'preview-render.ps1')
$rows=Get-Content (Join-Path $PSScriptRoot 'studio-surface.v52.log')
if(!($rows -match '^CourtSurfaceCheck PASS') -or !($rows -match '^DONE')){throw 'Run the V52 surface suite first'}
$doc=[xml](Get-Content (Join-Path $PSScriptRoot 'PlantDuel-Highlands-V52.rbxlx') -Raw)
$sample=$doc.SelectSingleNode("//Item[Properties/string='DuelPlants']/Item[Properties/string='Pea']/Item[Properties/string='Head']")
$box=$doc.SelectSingleNode("//Item[Properties/string='LawnCheck']")
$map=$doc.SelectSingleNode("//Item[Properties/string='Garden']")
$template=$doc.CreateElement("CloseUp")
[void]$template.AppendChild($doc.CreateElement('MeadowPreview'))
foreach($p in $map.SelectNodes("Item[Properties/CoordinateFrame/X>-16 and Properties/CoordinateFrame/X<23 and Properties/CoordinateFrame/Z>-114 and Properties/CoordinateFrame/Z< -81]")){
    [void]$template.AppendChild($p.CloneNode($true))
}
$triangles=@{}
foreach($row in (& fengari.cmd (Join-Path $PSScriptRoot 'shape.spec.lua') export)){
    $id,$piece,$data=$row -split ' ',3
    $triangles["$id.$piece"]=$data
}
$sprays=@{}
foreach($row in (& fengari.cmd (Join-Path $PSScriptRoot 'spray.spec.lua') export)){
    $name,$data=$row -split ' ',2
    $sprays[$name]=$data
}
if($sprays.Count -ne 3){throw 'Missing splash surfaces'}
function Get-ImpactFrame([int]$index){
    $scene=$template.CloneNode($true)
    $root=($rows | Where-Object { $_.StartsWith("ROOT52 $index ") } | Select-Object -First 1).Split(" ")
    $nut=$index -eq 8
    $outline=if($nut){'62351c'}elseif($index -in 7,12){'184b2c'}else{'245a27'}
    $contact=$doc.CreateElement("Footprint")
    foreach($axis in 'x','y','z'){
        $contact.SetAttribute($axis,$root[@{x=2;y=3;z=4}[$axis]])
    }
    $contact.SetAttribute('width',$(if($nut){'2.64'}else{'3.18'}))
    [void]$scene.AppendChild($contact)
    $meshes=0
    foreach($row in $rows){
        if(!$row.StartsWith("FRAME52 $index ")){continue}
        $v=$row.Split(" ")
        $key=$v[2]+"."+$v[4]
        if($sprays.ContainsKey($v[3])){
            $node=$doc.CreateElement('Surface')
            foreach($k in 'x','y','z','sin'){$node.SetAttribute($k,'0')}
            foreach($k in 'cos','size'){$node.SetAttribute($k,'1')}
            $node.SetAttribute('matrix',($v[7..21] -join ' '))
            $node.SetAttribute('fade',$v[6])
            $node.SetAttribute('pigment',$v[5])
            $node.InnerText=$sprays[$v[3]]
        }elseif($v[3] -eq 'mesh'){
            if(!$triangles.ContainsKey($key)){throw "Missing mesh $key"}
            $node=$doc.CreateElement('Surface')
            foreach($k in 'x','y','z','sin'){$node.SetAttribute($k,'0')}
            foreach($k in 'cos','size'){$node.SetAttribute($k,'1')}
            $node.SetAttribute('matrix',($v[7..21] -join ' '))
            $node.SetAttribute('ink',$outline)
            $node.InnerText=$triangles[$key]
            $meshes++
        }else{
            $node=if($v[3] -eq 'oval'){$sample.CloneNode($true)}else{$box.CloneNode($true)}
            if($v[3] -eq 'wedge'){$node.SetAttribute('class','WedgePart')}
            if($v[4] -in 'Glint','Eye','Socket','Pupil','Calyx','Gasp','BrowTip','Brow'){$node.SetAttribute('ink',$outline)}
            $node.SetAttribute('fade',$v[6])
            $node.Properties.SelectSingleNode('Color3uint8').InnerText=[string]([Convert]::ToInt64($v[5],16)+4278190080)
            $i=7
            foreach($k in 'X','Y','Z'){$node.Properties.Vector3.$k=$v[$i++]}
            foreach($k in 'X','Y','Z','R00','R01','R02','R10','R11','R12','R20','R21','R22'){
                $node.Properties.CoordinateFrame.$k=$v[$i++]
            }
        }
        [void]$scene.AppendChild($node)
    }
    if($meshes -lt 1){throw "No geometry for sample $index"}
    $h=[double]$root[3]+$(if($nut){1.435}else{1.63})
    return @{scene=$scene;height=$h;meshes=$meshes;hfov=$(if($nut){51}else{44})}
}
foreach($index in 1..27){
    $pose=Get-ImpactFrame $index
    $h=$pose.height
    Save-Review $pose.scene V52 "Motion-$index" 6 ($h+6.5) -83.18 6 $h -93.18 $pose.hfov
    Write-Output "Sample $index rendered, $($pose.meshes) meshes"
}
if($Movie){. (Join-Path $PSScriptRoot 'preview-juice.ps1')}
