# Render real V64 Studio pose samples in the same garden and camera as the V63 review.
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'preview-render.ps1')
$sourceVersion=if("Study" -in $args){"63"}else{"64"}
$assets=[xml](Get-Content -LiteralPath (Join-Path $PSScriptRoot "PlantDuel-Highlands-V$sourceVersion.rbxlx") -Raw)
$sample=$assets.SelectSingleNode("//Item[Properties/string='DuelPlants']/Item[Properties/string='Pea']/Item[Properties/string='Head']")
$poses=Get-Content -LiteralPath (Join-Path $PSScriptRoot "studio-faces.v$sourceVersion.log")
$melon=Get-Content -LiteralPath (Join-Path $PSScriptRoot "studio-melon.v$sourceVersion.log")
if(!($poses -match '^FaceCheck PASS') -or !($melon -match '^MelonCheck PASS')){throw 'Need Studio faces and melon samples'}
$patch=@{}
foreach($row in (& fengari.cmd (Join-Path $PSScriptRoot 'shape.spec.lua') battle)){
    $id,$name,$data=$row -split ' ',3
    $patch["$id/$name"]=$data
}
foreach($row in (& fengari.cmd (Join-Path $PSScriptRoot 'melon.spec.lua') export)){
    $name,$data=$row -split ' ',2
    $patch["Melon/$name"]=$data
}
$garden=$assets.SelectSingleNode("//Item[Properties/string='Garden']")
[void]$garden.AppendChild($assets.CreateElement('MeadowPreview'))
$bounds=$garden.SelectSingleNode("Item[Properties/string='DuelBounds' and Properties/CoordinateFrame/X=0 and Properties/CoordinateFrame/Z=-96]")
$floor=[double]$bounds.Properties.CoordinateFrame.Y
$startX=[double]$bounds.Properties.Vector3.X*7/24
function Add-CastMember($scene,$kind,[int]$index,[double]$x,[double]$z,[double]$yaw){
    $ink=@{Pea='285c25';Double='144838';Nut='62351c';Melon='1c562f'}[$kind]
    $prefix="POSE $index "
    $turn=$yaw-$(if($kind -eq 'Nut'){1.22}else{.657})
    $lines=$poses
    if($kind -eq 'Melon'){$lines=$melon;$prefix="MPOSE $index ";$turn=$yaw}
    $shadow=$assets.CreateElement('Footprint')
    $shadow.SetAttribute('x',[string]$x)
    $shadow.SetAttribute('y',[string]$floor)
    $shadow.SetAttribute('z',[string]$z)
    $shadow.SetAttribute('width',$(if($kind -eq 'Nut'){'2.64'}else{'3.18'}))
    [void]$scene.AppendChild($shadow)
    $count=0
    foreach($line in $lines){
        if(!$line.StartsWith($prefix)){continue}
        $d=$line.Split(' ')
        $part=$d[3]
        [double[]]$v=$d[5..19]
        $a=$turn
        if($part -in 'Rosette','LeafLeft','LeafFar','LeafRear'){$a=0}
        $co=[math]::Cos($a)
        $si=[math]::Sin($a)
        foreach($j in 3,6,7,8){
            $k=if($j -eq 3){5}else{$j+6}
            $u,$w=$v[$j],$v[$k]
            $v[$j]=$u*$co-$w*$si
            $v[$k]=$w*$co+$u*$si
        }
        $v[3]+=$x
        $v[4]+=$floor
        $v[5]+=$z
        if($d[2] -eq 'oval'){
            $node=$sample.CloneNode($true)
            $node.Properties.SelectSingleNode('Color3uint8').InnerText=[string]([Convert]::ToInt64($d[4],16)+4278190080)
            $j=0
            foreach($k in 'X','Y','Z'){$node.Properties.Vector3.$k=[string]$v[$j++]}
            foreach($k in 'X','Y','Z','R00','R01','R02','R10','R11','R12','R20','R21','R22'){$node.Properties.CoordinateFrame.$k=[string]$v[$j++]}
        }else{
            $key="$kind/$part"
            if($kind -eq 'Melon'){$key="Melon/"+$d[2]}
            if($kind -eq 'Nut' -and $index -eq 16){$key='Nut4/Hull'}
            if(!$patch.ContainsKey($key)){throw "Missing surface $key"}
            $node=$assets.CreateElement('Surface')
            foreach($k in 'x','y','z','sin'){$node.SetAttribute($k,'0')}
            foreach($k in 'size','cos'){$node.SetAttribute($k,'1')}
            $node.SetAttribute('matrix',($v -join ' '))
            if($kind -eq 'Melon'){$node.SetAttribute('meshTint',$d[4])}
            $node.InnerText=$patch[$key]
            $count++
        }
        $node.SetAttribute('ink',$ink)
        [void]$scene.AppendChild($node)
    }
    if(!$count){throw "Missing $kind / $index"}
}
$portrait=$garden.CloneNode($true)
Add-CastMember $portrait Pea 1 -6.10 -95.71 .557
Add-CastMember $portrait Double 7 -1.84 -96.37 .706
Add-CastMember $portrait Nut 13 2.01 -95.52 1.87
Add-CastMember $portrait Melon 1 6.43 -95.96 1.292
Save-Review $portrait V64 Cast 0 ($floor+6.93) -78.9 0 ($floor+1.56) -96 54.6
if("PortraitOnly" -in $args){return}
$close=$garden.CloneNode($true)
Add-CastMember $close Double 7 (-$startX) -96 .26
Save-Review $close V64 DoubleField -4.6 ($floor+6.1) -86.8 -8.1 ($floor+1.73) -96 57
if("Study" -in $args){return}
$pair=$garden.CloneNode($true)
Add-CastMember $pair Pea 1 (-$startX) -96 0
Add-CastMember $pair Nut 13 $startX -96 ([math]::PI)
Save-Review $pair V64 Field -14 ($floor+9) -80 0 $floor -96 77
$tan=[Math]::Tan(18*[Math]::PI/180)
$halfX=[double]$bounds.Properties.Vector3.X*.5
$halfZ=[double]$bounds.Properties.Vector3.Z*.5
$distance=[Math]::Max(($halfZ+1.5)/$tan,($halfX+2)/(16/9)/$tan+$halfZ*.69+1.25)
$hfov=2*[Math]::Atan($tan*(16/9))*180/[math]::PI
$norm=[Math]::Sqrt(.726*.726+.69*.69)
$camera=@(0,($floor+1.2+$distance*.726/$norm),(-94.4+$distance*.69/$norm),0,($floor+1.2),-94.4,$hfov)
Save-Review $pair V64 Court @camera
