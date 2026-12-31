# Use the unmodified Studio pose matrices for each frame. 20 ms of game time
# displays for 80 ms so individual droplets remain visible on a phone.
Add-Type -AssemblyName PresentationCore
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

foreach($idx in 100..142){
    $sampled=Get-ImpactFrame $idx
    $h=$sampled.height
    $view=[VillaView]::new($sampled.scene,6,($h+6.5),-83.18,6,$h,-93.18,44)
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
$path=Join-Path $PSScriptRoot 'Highlands-V52-Juice.gif'
$file=[IO.File]::Create($path)
try{
    $file.Write($data,0,$offset)
    $file.Write($loop,0,$loop.Length)
    # Walk the GIF block boundaries. WPF omits the graphics control block
    # on opaque frames, which otherwise gives inconsistent playback speeds.
    $delay=[byte[]](33,249,4,4,8,0,0,0)
    $rendered=0
    while($offset -lt $data.Length){
        $start=$offset
        $tag=$data[$offset]
        if($tag -eq 59){$file.WriteByte(59);break}
        if($tag -eq 44){
            $rendered++
            $delay[4]=if($rendered -eq 43){68}else{8}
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
    if($check.GetFrameCount([Drawing.Imaging.FrameDimension]::Time) -ne 43 -or
        [BitConverter]::ToInt32($check.GetPropertyItem(0x5100).Value,0) -ne 8){throw 'Incomplete impact cycle'}
    Write-Output "43 frames, 640 x 360, quarter speed. $path"
}finally{$check.Dispose()}
