# Geometry review for the exported models. Reconstruct the scene from the saved file.
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
if(-not ('VillaView' -as [type])){
Add-Type -TypeDefinition @"
using System;
using System.Collections.Generic;
using System.Xml;
using V=System.Numerics.Vector3;
public class VillaView {
    const int W=1920,H=1080;
    V eye,forward,right,up;
    float f;
    public int[] pixels=new int[W*H];
    float[] z=new float[W*H];
    V[] colours=new V[W*H];
    // Optional review metadata for the client Highlight and contact ovals.
    int[] ink=new int[W*H];
    int outline;
    float translucency;
    bool cullFarSide;
    // Read the exact palette and strips carried in the place, including close-ups.
    V[] meadow;
    V origin,span;
    bool printing;
    void ReadMeadow(XmlNode model) {
        if(model.SelectSingleNode("MeadowPreview")==null)return;
        var art=model.OwnerDocument.SelectSingleNode("//Item[@class='Folder' and Properties/string='Meadow']");
        string Read(string key) => art.SelectSingleNode("Item[Properties/string[@name='Name']='"+key+"']/Properties/string[@name='Value']").InnerText;
        string hex=Read("Palette");
        var colors=new V[hex.Length/6];
        for(int i=0;i<colors.Length;i++){
            int c=Convert.ToInt32(hex.Substring(i*6,6),16);
            colors[i]=.96f*new V(c>>16,(c>>8)&255,c&255);
        }
        meadow=new V[896*640];
        for(int y=0;y<10;y++){
            string band=Read("Band"+y);
            for(int k=0;k<band.Length;k++)meadow[y*64*896+k]=colors[band[k]-42];
        }
    }
    V Sample(V p){
        float a=Math.Clamp((p.X-origin.X)/span.X*896-.5f,0,894.999f);
        float b=Math.Clamp((p.Z-origin.Z)/span.Z*640-.5f,0,638.999f);
        int i=(int)a+896*(int)b;
        return V.Lerp(V.Lerp(meadow[i],meadow[i+1],a%1),V.Lerp(meadow[i+896],meadow[i+897],a%1),b%1);
    }
    static int Ink(XmlNode n)=>n.Attributes["ink"]==null?0:Convert.ToInt32(n.Attributes["ink"].Value,16);
    List<(V p,V c,float range)> lights=new List<(V,V,float)>();
    public List<string> labels=new List<string>();
    static float Val(XmlNode p,string k,float d=0){
        var v=p.SelectSingleNode(k);
        return v==null?d:float.Parse(v.InnerText,System.Globalization.CultureInfo.InvariantCulture);
    }
    static V Vec(XmlNode p) => new V(Val(p,"X"),Val(p,"Y"),Val(p,"Z"));
    V Cam(V p){p-=eye;return new V(V.Dot(p,right),-V.Dot(p,up),V.Dot(p,forward));}
    V Proj(V p) => new V(W/2+f*p.X/p.Z,H/2+f*p.Y/p.Z,1/p.Z);
    void Tri(V a,V b,V c,V rgb,V? rgb2=null,V? rgb3=null){
        float det=(b.Y-c.Y)*(a.X-c.X)+(c.X-b.X)*(a.Y-c.Y);
        if(Math.Abs(det)<.0001f)return;
        int left=(int)Math.Max(0,Math.Min(a.X,Math.Min(b.X,c.X)));
        int top=(int)Math.Max(0,Math.Min(a.Y,Math.Min(b.Y,c.Y)));
        int right=(int)Math.Min(W-1,Math.Max(a.X,Math.Max(b.X,c.X))+1);
        int bottom=(int)Math.Min(H-1,Math.Max(a.Y,Math.Max(b.Y,c.Y))+1);
        for(int y=top;y<=bottom;y++)for(int x=left;x<=right;x++){
            float u=((b.Y-c.Y)*(x-c.X)+(c.X-b.X)*(y-c.Y))/det;
            float v=((c.Y-a.Y)*(x-c.X)+(a.X-c.X)*(y-c.Y))/det;
            if(u<-.00001f||v<-.00001f||u+v>1.00001f)continue;
            float depth=u*a.Z+v*b.Z+(1-u-v)*c.Z;
            int k=y*W+x;
            if(depth>z[k]){
                z[k]=depth;ink[k]=outline;
                V shade=rgb2.HasValue?u*rgb+v*rgb2.Value+(1-u-v)*rgb3.Value:rgb;
                if(printing)shade=Sample(eye+(forward+this.right*((x-W/2)/f)-up*((y-H/2)/f))/depth);
                colours[k]=translucency>0?V.Lerp(shade,colours[k],translucency):shade;
            }
        }
    }
    void Face(V color,params V[] pts){
        V normal=V.Normalize(V.Cross(pts[1]-pts[0],pts[2]-pts[0]));
        // Oval triangles have inward winding. A translucent skin blends once per pixel.
        if(cullFarSide && V.Dot(eye-pts[0],normal)>=0)return;
        if(V.Dot(eye-pts[0],normal)<0)normal=-normal;
        float factor=.79f+.17f*normal.Y-.085f*normal.X+.08f*normal.Z;
        List<V> poly=new List<V>();
        V prev=Cam(pts[pts.Length-1]);
        foreach(var p in pts){
            V cur=Cam(p);
            if((prev.Z>.12f)!=(cur.Z>.12f))poly.Add(Proj(V.Lerp(prev,cur,(.12f-prev.Z)/(cur.Z-prev.Z))));
            if(cur.Z>.12f)poly.Add(Proj(cur));
            prev=cur;
        }
        for(int i=2;i<poly.Count;i++)Tri(poly[0],poly[i-1],poly[i],color*factor);
    }
    public VillaView(XmlNode model,float x,float y,float z0,float tx,float ty,float tz,float degrees){
        ReadMeadow(model);
        eye=new V(x,y,z0);
        forward=V.Normalize(new V(tx,ty,tz)-eye);
        right=V.Normalize(V.Cross(forward,V.UnitY));
        up=V.Cross(right,forward);
        f=(float)(W*.5/Math.Tan(degrees*Math.PI/360));
        foreach(XmlNode m in model.SelectNodes("Surface")){
            outline=Ink(m);
            translucency=Val(m,"@fade");
            int tint=m.Attributes["meshTint"]==null?0xffffff:Convert.ToInt32(m.Attributes["meshTint"].Value,16);
            V meshTint=new V((tint>>16)&255,(tint>>8)&255,tint&255)/255f;
            int pigment=m.Attributes["pigment"]==null?-1:Convert.ToInt32(m.Attributes["pigment"].Value,16);
            float attr(string key)=>float.Parse(m.Attributes[key].Value);
            float co=attr("cos"),si=attr("sin"),scale=attr("size");
            V offset=new V(attr("x"),attr("y"),attr("z"));
            // Studio pose captures can scale the model in its own bind axes.
            var matrix=m.Attributes["matrix"];
            float[] pose=matrix==null?null:Array.ConvertAll(matrix.Value.Split(' '),
                n=>float.Parse(n,System.Globalization.CultureInfo.InvariantCulture));
            var pts=new List<V>{V.Zero}; var shades=new List<V>{V.Zero};
            var collar=new Dictionary<int,V>();
            var faces=new List<(int a,int b,int c)>();
            foreach(string row in m.InnerText.Split('|')){
                var a=row.Trim().Split(' ');
                if(a.Length==4 || a.Length==7){
                    if(a.Length==7){
                        V n=new V(float.Parse(a[4]),float.Parse(a[5]),float.Parse(a[6]));
                        if(pose==null) n=new V(co*n.X-si*n.Z,n.Y,si*n.X+co*n.Z);
                        else {
                            V axisAt(int k)=>new V(pose[6+k],pose[9+k],pose[12+k])*pose[k];
                            V ex=axisAt(0),ey=axisAt(1),ez=axisAt(2);
                            n=n.X*V.Cross(ey,ez)+n.Y*V.Cross(ez,ex)+n.Z*V.Cross(ex,ey);
                        }
                        collar[pts.Count]=n;
                    }
                    float u=float.Parse(a[0]),v=float.Parse(a[2]);
                    if(pose==null)pts.Add(offset+scale*new V(u*co-v*si,float.Parse(a[1]),u*si+v*co));
                    else {
                        float xs=u*pose[0],ys=float.Parse(a[1])*pose[1],zs=v*pose[2];
                        float Axis(int j) => pose[3+j]+pose[6+3*j]*xs+pose[7+3*j]*ys+pose[8+3*j]*zs;
                        pts.Add(new V(Axis(0),Axis(1),Axis(2)));
                    }
                    int c=pigment<0?int.Parse(a[3]):pigment;shades.Add(new V((c>>16)&255,(c>>8)&255,c&255)*meshTint);
                }else{
                    int i=int.Parse(a[0]),j=int.Parse(a[1]),k=int.Parse(a[2]);
                    faces.Add((i,j,k));
                }
            }
            var normals=new V[pts.Count];
            foreach(var face in faces){
                var (i,j,k)=face;
                V n=V.Cross(pts[j]-pts[i],pts[k]-pts[i]);
                normals[i]+=n;normals[j]+=n;normals[k]+=n;
            }
            for(int i=1;i<pts.Count;i++){
                V n=V.Normalize(collar.TryGetValue(i,out var custom)?custom:normals[i]);
                shades[i]*=.79f+.17f*n.Y-.085f*n.X+.08f*n.Z;
                pts[i]=Proj(Cam(pts[i]));
            }
            foreach(var face in faces){
                var (i,j,k)=face;
                Tri(pts[i],pts[j],pts[k],shades[i],shades[j],shades[k]);
            }
        }
        foreach(XmlNode p in model.SelectNodes("Item/Properties[CoordinateFrame]")){
            outline=Ink(p.ParentNode);
            translucency=Val(p.ParentNode,"@fade");
            var cf=p["CoordinateFrame"]; V o=Vec(cf);
            var lamp=p.ParentNode.SelectSingleNode("Item[@class='PointLight']/Properties");
            if(lamp!=null){
                var col=lamp["Color3"];
                lights.Add((o,new V(Val(col,"R"),Val(col,"G"),Val(col,"B"))*Val(lamp,"float[@name='Brightness']"),Val(lamp,"float[@name='Range']")));
            }
            if(meadow!=null && p["string"].InnerText=="SwardPatch")continue;
            if(meadow!=null && p["string"].InnerText=="DuelBounds"){
                span=Vec(p["Vector3"]);
                V dx=V.UnitX*span.X*.5f,dz=V.UnitZ*span.Z*.5f;
                o.Y-=.155f;
                origin=o-dx-dz;
                printing=true;
                Face(V.One,origin,o+dx-dz,o+dx+dz,o-dx+dz);
                printing=false;
                continue;
            }
            if(Val(p,"float[@name='Transparency']")>.8f||V.Distance(eye,o)>500)continue;
            V s=Vec(p["Vector3"])*.5f;
            if(Cam(o).Z+s.Length()<0)continue;
            V axis(int j)=>new V(Val(cf,"R0"+j),Val(cf,"R1"+j),Val(cf,"R2"+j));
            V a=axis(0)*s.X,b=axis(1)*s.Y,c=axis(2)*s.Z;
            uint num=uint.Parse(p["Color3uint8"].InnerText);
            V colr=new V((num>>16)&255,(num>>8)&255,num&255);
            if(Val(p,"token[@name='Material']")==288)colr*=1.4f;
            if(p.ParentNode.SelectSingleNode("Item[@class='SpecialMesh' and Properties/token[@name='MeshType']=3]")!=null){
                cullFarSide=translucency>0;
                V Oval(double u,double v) {
                    return o+(a*(float)Math.Cos(u)+c*(float)Math.Sin(u))*(float)Math.Cos(v)+b*(float)Math.Sin(v);
                }
                double step=Math.PI/24;
                for(int i=0;i<48;i++)for(int j=-12;j<12;j++){
                    double u=i*step,v=j*step;
                    V p0=Oval(u,v), p1=Oval(u+step,v), p2=Oval(u+step,v+step), p3=Oval(u,v+step);
                    if(j>-12)Face(colr,p0,p1,p2);
                    if(j<11)Face(colr,p0,p2,p3);
                }
                cullFarSide=false;
            }else if(Val(p,"token[@name='shape']")==2){
                V edge=b;
                for(int j=1;j<=20;j++){
                    V next=b*(float)Math.Cos(Math.PI*j/10)+c*(float)Math.Sin(Math.PI*j/10);
                    Face(colr,o-a+edge,o+a+edge,o+a+next,o-a+next);
                    Face(colr,o+a,o+a+edge,o+a+next);
                    Face(colr,o-a,o-a+edge,o-a+next);
                    edge=next;
                }
            }else{
                bool wedge=p.ParentNode.Attributes["class"].Value=="WedgePart";
                Face(colr,o-b-a-c,o-b+a-c,o-b+a+c,o-b-a+c);
                Face(colr,o+c-a-b,o+c+a-b,o+c+a+b,o+c-a+b);
                if(wedge){
                    Face(colr,o-b-a-c,o-b+a-c,o+b+a+c,o+b-a+c);
                    Face(colr,o-a-b-c,o-a-b+c,o-a+b+c);
                    Face(colr,o+a-b-c,o+a-b+c,o+a+b+c);
                }else{
                    Face(colr,o+b-a-c,o+b+a-c,o+b+a+c,o+b-a+c);
                    Face(colr,o-c-a-b,o-c+a-b,o-c+a+b,o-c-a+b);
                    Face(colr,o-a-b-c,o-a-b+c,o-a+b+c,o-a+b-c);
                    Face(colr,o+a-b-c,o+a-b+c,o+a+b+c,o+a+b-c);
                }
            }
            var title=p.ParentNode.SelectSingleNode("Item/Item/Properties/string[@name='Text']");
            if(title!=null && Cam(o).Z>2 && (p["string"].InnerText=="ExitPlaque"||p["string"].InnerText=="DailyShopSign"||p["string"].InnerText=="ViewSign")){
                V mid=Proj(Cam(o));
                labels.Add(mid.X+"|"+mid.Y+"|"+(f*mid.Z*s.X*2)+"|"+(f*mid.Z*s.Y*2)+"|"+title.InnerText);
            }
        }
        var patches=new List<(V center,float width)>();
        foreach(XmlNode patch in model.SelectNodes("Footprint")){
            patches.Add((new V(Val(patch,"@x")+.055f,Val(patch,"@y"),Val(patch,"@z")+.04f),Val(patch,"@width")));
        }
        int[] rim={-2*W,2*W,-2,2,-W-1,-W+1,W-1,W+1};
        int[] offsets={-W,W,1,-1,-2*W,2*W,-2,2,-7*W,7*W,-7,7,13*W,-13*W,13,-13};
        System.Threading.Tasks.Parallel.For(0,H,yy=>{
            for(int xx=0;xx<W;xx++){
                int k=yy*W+xx;
                if(ink[k]==0 && xx>2 && xx<W-3 && yy>2 && yy<H-3){
                    int edge=0;
                    foreach(int j in rim)if(ink[k+j]!=0 && z[k+j]>z[k]){edge=ink[k+j];break;}
                    if(edge!=0){pixels[k]=unchecked((int)0xff000000)|edge;continue;}
                }
                if(z[k]==0){pixels[k]=unchecked((int)0xffc6ebef);continue;}
                V pos=eye+(forward+right*((xx-W/2)/f)-up*((yy-H/2)/f))/z[k];
                V light=new V(1.04f,1.02f,1.01f);
                foreach(var l in lights){
                    float t=1-V.Distance(pos,l.p)/l.range;
                    if(t>0)light+=l.c*(t*t*.52f);
                }
                float occl=0;
                if(xx>13 && xx<W-14 && yy>13 && yy<H-14)foreach(int j in offsets){
                    float delta=(z[k+j]-z[k])/z[k];
                    if(delta>.004 && delta<.21)occl+=.024f;
                }
                V rgb=V.Min(colours[k]*light*(1-occl),new V(255));
                if(ink[k]==0)foreach(var p in patches){
                    V delta=pos-p.center;
                    if(delta.Y>0 || delta.Y<-.22f)continue;
                    float r2=4*(delta.X*delta.X+delta.Z*delta.Z/.6561f)/(p.width*p.width);
                    for(int i=1;i<=3;i++){
                        float w=1.065f*(1.35f-.25f*i);
                        if(r2<w*w)rgb=V.Lerp(rgb,new V(41,81,51),.022f+.032f*i);
                    }
                }
                pixels[k]=unchecked((int)0xff000000)|((int)rgb.X<<16)|((int)rgb.Y<<8)|(int)rgb.Z;
            }
        });
    }
}
"@
}
function Save-Review($model,$version,$name,$x,$y,$z,$tx,$ty,$tz,$hfov){
    $view=[VillaView]::new($model,$x,$y,$z,$tx,$ty,$tz,$hfov)
    $b=[Drawing.Bitmap]::new(1920,1080)
    $rect=[Drawing.Rectangle]::new(0,0,1920,1080)
    $bits=$b.LockBits($rect,'WriteOnly','Format32bppArgb')
    [Runtime.InteropServices.Marshal]::Copy($view.pixels,0,$bits.Scan0,$view.pixels.Length)
    $b.UnlockBits($bits)
    $g=[Drawing.Graphics]::FromImage($b)
    $fmt=[Drawing.StringFormat]::new()
    $fmt.Alignment='Center';$fmt.LineAlignment='Center'
    foreach($label in $view.labels){
        $u,$v,$w,$h,$title=$label.Split('|')
        if([double]$u -lt 0 -or [double]$u -gt 1920 -or [double]$v -lt 0 -or [double]$v -gt 1080){continue}
        $font=[Drawing.Font]::new('Microsoft YaHei',[single][Math]::Max(1,[Math]::Min(.7*$h,.89*$w/$title.Length)),'Bold','Pixel')
        $g.DrawString($title,$font,[Drawing.Brushes]::MidnightBlue,[Drawing.PointF]::new($u,$v),$fmt)
        $font.Dispose()
    }
    $fmt.Dispose();$g.Dispose()
    $out=[Drawing.Bitmap]::new(1280,720)
    $g=[Drawing.Graphics]::FromImage($out)
    $g.InterpolationMode='HighQualityBicubic'
    $g.DrawImage($b,0,0,1280,720)
    $g.Dispose()
    $out.Save((Join-Path $PSScriptRoot "Highlands-$version-$name.png"),[Drawing.Imaging.ImageFormat]::Png)
    $b.Dispose();$out.Dispose()
}
