# Included by preview-poses.ps1 -Walk. The lawn is a fixed reference grid,
# not a replacement for the court or a frame from a recording.
if($MyInvocation.InvocationName -ne '.'){
    & (Join-Path $PSScriptRoot 'preview-poses.ps1') -Walk
    return
}
Add-Type -AssemblyName PresentationCore
$floor=$assets.CreateElement('Lawn')
function Add-TrackTile($px,$pz,$width,$depth,$color,$rise=0){
    $tile=$sample.CloneNode($true)
    [void]$tile.RemoveChild($tile.SelectSingleNode('Item[@class="SpecialMesh"]'))
    $props=$tile.Properties
    $props.SelectSingleNode('Color3uint8').InnerText=[string]([Convert]::ToInt64($color,16)+4278190080)
    $props.Vector3.X=[string]$width
    $props.Vector3.Y='.10'
    $props.Vector3.Z=[string]$depth
    $props.CoordinateFrame.X=[string]$px
    $props.CoordinateFrame.Y=[string](-.05+$rise)
    $props.CoordinateFrame.Z=[string]$pz
    foreach($k in 'R00','R11','R22'){$props.CoordinateFrame.$k='1'}
    foreach($k in 'R01','R02','R10','R12','R20','R21'){$props.CoordinateFrame.$k='0'}
    [void]$floor.AppendChild($tile)
}
foreach($x in -8..8){
    foreach($z in -13..4){
        Add-TrackTile ($x*2) ($z*2) 2 2 (@('74B558','68AC51')[($x+$z) -band 1])
    }
}
foreach($z in -3.6,2.15){
    Add-TrackTile 0 $z 21 .045 'EBE2AA' .005
    foreach($x in -6..6){Add-TrackTile $x ($z-.084) .047 .16 'EBE2AA' .006}
}
$encoder=[Windows.Media.Imaging.GifBitmapEncoder]::new()
$palette=$null
# Use one fixed lookup table. Error diffusion makes the still lawn shimmer
# between frames and greatly increases the size of a looping GIF.
if(-not ('WalkPalette' -as [type])){
    Add-Type -TypeDefinition @"
using System;
public class WalkPalette {
    int[] map=new int[65536];
    int[] colors;
    public WalkPalette(int[] rgb){ colors=rgb; }
    public byte[] ConvertFrame(int[] pixels){
        byte[] result=new byte[pixels.Length];
        for(int i=0;i<pixels.Length;i++){
            int p=pixels[i],r=p>>16&255,g=p>>8&255,b=p&255;
            int key=((r>>3)<<11)|((g>>2)<<5)|(b>>3);
            if(map[key]==0){
                int best=int.MaxValue;
                for(int j=0;j<colors.Length;j++){
                    int c=colors[j],dr=r-(c>>16&255),dg=g-(c>>8&255),db=b-(c&255);
                    int d=dr*dr+dg*dg+db*db;
                    if(d<best){best=d;map[key]=j+1;}
                }
            }
            result[i]=(byte)(map[key]-1);
        }
        return result;
    }
}
"@
}
foreach($idx in 100..183){
    $frame=New-SampledPose $idx
    foreach($tile in $floor.ChildNodes){[void]$frame.AppendChild($tile.CloneNode($true))}
    $view=[VillaView]::new($frame,0,8.3,14,0,1.64,0,43.8)
    $large=[Windows.Media.Imaging.BitmapSource]::Create(1920,1080,96,96,[Windows.Media.PixelFormats]::Bgra32,$null,$view.pixels,7680)
    $scaled=[Windows.Media.Imaging.TransformedBitmap]::new($large,[Windows.Media.ScaleTransform]::new((1/3),(1/3)))
    if(!$palette){
        $palette=[Windows.Media.Imaging.BitmapPalette]::new($scaled,256)
        $pixels=foreach($color in $palette.Colors){65536*$color.R+256*$color.G+$color.B}
        $map=[WalkPalette]::new([int[]]$pixels)
    }
    $source=[int[]]::new(640*360)
    $scaled.CopyPixels($source,2560,0)
    $buffer=$map.ConvertFrame($source)
    $small=[Windows.Media.Imaging.BitmapSource]::Create(640,360,96,96,[Windows.Media.PixelFormats]::Indexed8,$palette,$buffer,640)
    $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($small))
}
$stream=[IO.MemoryStream]::new()
$encoder.Save($stream)
$data=$stream.ToArray()
$stream.Dispose()
# The WPF writer does not emit the repeat extension by default.
$offset=13
if($data[10] -band 128){$offset+=3 -shl (($data[10] -band 7)+1)}
$loop=[byte[]](33,255,11,78,69,84,83,67,65,80,69,50,46,48,3,1,0,0,0)
$path=Join-Path $PSScriptRoot 'Highlands-V41-Walk.gif'
$file=[IO.File]::Create($path)
try{
    $file.Write($data,0,$offset)
    $file.Write($loop,0,$loop.Length)
    # Walk the GIF block boundaries. WPF omits the graphics control block
    # on opaque frames, which otherwise gives inconsistent playback speeds.
    $delay=[byte[]](33,249,4,4,6,0,0,0)
    while($offset -lt $data.Length){
        $start=$offset
        $tag=$data[$offset]
        if($tag -eq 59){$file.WriteByte(59);break}
        if($tag -eq 44){
            $file.Write($delay,0,8)
            $flags=$data[$offset+9]
            $offset+=10
            if($flags -band 128){$offset+=3 -shl (($flags -band 7)+1)}
            $offset++
        }elseif($tag -eq 33){
            $offset+=2
        }else{throw "Invalid GIF tag $tag"}
        while($data[$offset]){$offset+=1+$data[$offset]}
        $offset++
        if($tag -eq 44 -or $data[$start+1] -ne 249){
            $file.Write($data,$start,($offset-$start))
        }
    }
}finally{$file.Dispose()}
$check=[Drawing.Image]::FromFile($path)
try{
    if($check.GetFrameCount([Drawing.Imaging.FrameDimension]::Time) -ne 84 -or
        [BitConverter]::ToInt32($check.GetPropertyItem(0x5100).Value,0) -ne 6){throw 'Incomplete walk cycle'}
    Write-Output "84 frames, 640 x 360, 60 ms per frame. $path"
}finally{$check.Dispose()}
