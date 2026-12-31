using System;
using System.Collections.Generic;
using static System.Math;

// Bake once at build time. Each character encodes one palette entry, starting
// at ASCII 42 so neither XML escaping nor binary resources are required.
public sealed class Meadow {
    const int W=896, H=640;
    readonly Random rng=new Random(51063);
    readonly char[] pixels=new char[W*H];
    readonly List<string> palette=new List<string>();
    public string Palette => string.Concat(palette);
    public string RowBand(int row) => new string(pixels,row*W,64*W);
    double R() => rng.NextDouble();
    static double Lerp(double a,double b,double t) => a+t*(b-a);
    static double Smooth(double x) { x=Clamp(x,0,1); return x*x*(3-2*x); }
    static double Hash(int i,int j) {
        uint n=unchecked((uint)(i*73856093 ^ j*19349663));
        n=unchecked((n^(n>>16))*0x45d9f3bu);
        return ((n^(n>>16))&65535)/32767.5-1;
    }
    static double Noise(double x,double y) {
        int i=(int)Floor(x), j=(int)Floor(y);
        double u=Smooth(x-i),v=Smooth(y-j);
        return Lerp(Lerp(Hash(i,j),Hash(i+1,j),u),Lerp(Hash(i,j+1),Hash(i+1,j+1),u),v);
    }
    void Ramp(int a,int b,int n) {
        for(int i=0;i<n;i++) {
            int C(int k) => (int)Round(Lerp((a>>k)&255,(b>>k)&255,(double)i/n));
            palette.Add((C(16)*65536+C(8)*256+C(0)).ToString("x6"));
        }
    }
    int Read(double x,double y) => pixels[Clamp((int)y,0,H-1)*W+Clamp((int)x,0,W-1)]-42;
    // Narrow, tapered strokes for grasses and the two faces of each clover leaf.
    void Dab(double x,double y,double angle,double length,double width,int color,double taper=0) {
        double c=Cos(angle),s=Sin(angle);
        int r=(int)Ceiling(Max(width,length)+1);
        for(int j=Max(0,(int)y-r);j<=Min(H-1,(int)y+r);j++)
        for(int i=Max(0,(int)x-r);i<=Min(W-1,(int)x+r);i++) {
            double u=((i-x)*c+(j-y)*s)/length;
            if(Abs(u)>=1) continue;
            double v=((j-y)*c-(i-x)*s)/(width*(1+taper*u));
            if(u*u+v*v<1) pixels[j*W+i]=(char)(42+color);
        }
    }
    void Sprig(double x,double y,double scale,int shade) {
        double roll=R()*2*PI;
        int count=R()<.22?4:3;
        for(int pass=0;pass<2;pass++)
        for(int i=0;i<count;i++) {
            double a=roll+i*(2*PI/count),l=scale*(i==0?.9:1);
            double cx=x+Cos(a)*l*.89,cy=y+Sin(a)*l*.89;
            if(pass==0) Dab(cx+.45,cy+1.5,a,l*1.19,l*.85,Max(3,shade-13),.35);
            else {
                Dab(cx,cy,a,l,l*.82,Min(62,shade+6+i),.45);
                Dab(cx+Sin(a)*.32*l,cy-Cos(a)*.32*l,a-.15,l*.84,l*.4,Min(63,shade+15),.37);
            }
        }
    }
    // Each blade bends away from its root. Sunward and shaded halves share a
    // curved midrib. Do the raster work here, once, outside of the render loop.
    void Blade(double x,double y,double a,double length,double width,double curl,int tone,int pass) {
        double c=Cos(a),s=Sin(a),r=length+width+Abs(curl)+3;
        int low=Clamp(tone-4,6,51),high=Clamp(tone+5,13,59);
        for(int j=Max(0,(int)(y-r));j<=Min(H-1,(int)(y+r));j++)
        for(int i=Max(0,(int)(x-r));i<=Min(W-1,(int)(x+r));i++){
            double px=i-x-(pass==0?1:0),py=j-y-(pass==0?2:0);
            double t=(px*c+py*s)/length;
            if(t<=0 || t>=1)continue;
            double v=py*c-px*s-4*curl*t*(1-t);
            double w=width*(.23+3.25*t)*(1-t);
            if(Abs(v)>w) continue;
            int at=j*W+i,under=pixels[at]-42;
            if(pass==0) {
                pixels[at]=(char)(42+Max(3,Min(under,tone-14)));
                continue;
            }
            bool lit=(c+.38*s)*v<0;
            int col=lit?high:low;
            if(Abs(v)<.52 && t<.81 && width>2.6)col=high+3;
            pixels[at]=(char)(42+Clamp(col+(int)(11*t)-6,2,63));
        }
    }
    void Tuft(double x,double y, double size, double bias,int tone) {
        int n=size>1.04?5:3;
        double roll=R()*6;
        for(int pass=0;pass<2;pass++)
        for(int i=0;i<n;i++) {
            double k=i*2.0/(n-1)-1;
            double a=-PI*.5+bias+k*1.05+.13*Sin(roll+i*1.8);
            double len=size*(14+3*Cos(roll+i*2.4)-3*Abs(k));
            Blade(x+k*2,y,a,len,size*(2.2+.67*Cos(roll-i*1.22)),size*(1.65*k+.74*Sin(roll+i)),
                  tone+(int)(4*Sin(roll+i)),pass);
        }
    }
    void Bloom(double x,double y,double size,int kind) {
        double origin=R()*PI;
        int n=kind==2?4:5;
        Dab(x+1,y+2,0,6*size,4.8*size,Max(7,Read(x,y)-12));
        for(int k=0;k<n;k++){
            double a=origin+2*PI*k/n;
            double dx=3.05*Cos(a)*size,dy=2.52*Sin(a)*size;
            Dab(x+dx,y+dy+.66,a,size*2.9,size*1.94,64+3*kind,.41);
            Dab(x+dx,y+dy-.36,a,size*2.7,size*1.96,65+3*kind,.44);
            Dab(x+1.32*dx-.17,y+1.34*dy-.39,a,size*1.31,size*1.23,66+3*kind,.35);
        }
        Dab(x,y+.52,0,2.49*size,2.15*size,73);
        Dab(x,y-.32,0,2.12*size,1.74*size,74);
        Dab(x-.55,y-.89,0,1.1*size,.84*size,75);
    }
    // Deliberate pockets of detail along the edges, with a clear middle.
    void Border() {
        for(int i=0;i<124;i++){
            bool along=i%2==0;
            double u=R()*(along?W:H);
            double deep=6+R()*R()*57;
            if(i%4<2)deep=(along?H:W)-deep;
            double x=along?u:deep,y=along?deep:u;
            double f=Noise(x/62,y/55),scale=.8+.41*f+.27*R();
            if(f<-.39 && i>35)continue;
            for(int j=0;j<4;j++){
                double px=x+(R()-.5)*39,py=y+(R()-.5)*25;
                Tuft(px,py,scale*(.66+.51*R()),f*.82,Clamp(Read(px,py)+3,19,44));
            }
        }
        // Keep the team markings, launch circles and central crest legible.
        int[,] patches={{37,42},{158,72},{317,49},{557,94},{745,28},{861,103},
            {37,168},{866,251},{66,394},{836,433},{109,519},{213,597},
            {370,551},{617,582},{811,554},{49,594},{855,613},{718,148}};
        for(int i=0;i<patches.GetLength(0);i++){
            double x=patches[i,0],y=patches[i,1];
            int tone=Clamp(Read(x,y),19,41);
            for(int j=0;j<4;j++) Sprig(x+R()*31-15,y+R()*19-8,2.8+2.7*R(),tone-4);
            Tuft(x-7,y+3,.93,-.48,tone+6);
            Tuft(x+7,y+4,.73,.75,tone+1);
            int kind=i%5==1 ? 2 : i%3==0 ? 1 : 0;
            Bloom(x,y,.89+.32*R(),kind);
            if(i%3!=1) Bloom(x+8+R()*5,y+3+R()*4,.54+.22*R(),kind);
            if(i%4==0) Bloom(x-12,y+R()*7,.48+.2*R(),kind);
        }
    }
    public Meadow() {
        // The shaded border is blue-green. Lit tips are warmer than the field.
        // Blue-green undergrowth, cooler sunlit turf and warm cut ends.
        // The last ramp is reserved for small brush marks and clover tips.
        Ramp(0x225940,0x358453,18);
        Ramp(0x358453,0x52ab59,19);
        Ramp(0x52ab59,0x77c05b,14);
        Ramp(0x77c05b,0xb7dc67,13);
        // Warm ivory, marigold, coral and pollen. Only the border uses these.
        palette.AddRange(new[]{"9d9951","dbd995","f9eeb7","b58136","e8af45","ffd770",
            "935539","d7774c","faac75","935929","d69735","ffe288"});
        // Soft mowing passes under broad drifts of different lengths of grass.
        for(int y=0;y<H;y++) for(int x=0;x<W;x++) {
            double u=(x+.5)/W,v=(y+.5)/H;
            double d=Min(Min(x,W-1-x),Min(y,H-1-y));
            double edge=Pow(Abs(2*u-1),2.6)+Pow(Abs(2*v-1),2.45);
            double mid=Noise(x/21.0,y/19.0),fine=Noise(x/5.0,y/5.0);
            double a=Sin(PI*(9*u+.071*Noise(x/60.0,y/29.0)+.021*fine));
            double b=Sin(PI*(6*v+.069*Noise(x/41.0,y/69.0)+.018*mid));
            double mowing=Tanh(2.15*a)*Tanh(2.15*b);
            double drift=Noise((x+9*mid)/78.0,(y+13*mid)/61.0);
            // Soft pockets of shade under the planted borders. Leave the centre
            // of the court calm enough to track even a green projectile.
            double canopy=Noise((x+6*mid)/67.0,(y+5*fine)/48.0);
            double shade=(1-Smooth(d/(48+16*mid)))*(10+3*fine);
            shade+=(1-Smooth(d/155.0))*Smooth((canopy+.36)*1.3)*9;
            // Broad, broken shadow shapes soften the corners. Keep the
            // movement lanes quiet, including the two opening positions.
            double margin=1-Smooth((d-14)/112);
            double fringe=Noise((x+9*mid)/39.0,(y+5*fine)/34.0);
            double bank=Smooth((.17+fringe+.31*canopy)*2.8);
            double penumbra=margin*(bank*5.2+1.8*canopy);
            double tint=45.9-9.4*edge+3.9*mowing+4.7*drift
                +1.65*mid+.93*fine+.86*(R()-.5)-.81*shade-penumbra;
            // Roll off the lighter tones instead of clipping a whole mown patch.
            if(tint>48)tint=48+6*Tanh((tint-48)/7);
            pixels[y*W+x]=(char)(42+Clamp((int)Round(tint),3,55));
        }
        // Short strokes in irregular drifts. Reserve the central crest and the
        // two starting circles for markers, silhouettes and hit information.
        for(int i=0;i<338;i++) {
            double x=R()*W,y=R()*H;
            double d=Min(Min(x,W-x),Min(y,H-y));
            if(Abs(y-H/2)<94 && (Abs(x-W/2)<116 || Abs(Abs(x-W/2)-261)<60))continue;
            if(d>102 && R()<.5)continue;
            double a=(R()-.5)*2.9,s=8+R()*25;
            int tone=Read(x,y),count=(int)(s*(d<82?2.3:1.25));
            for(int k=0;k<count;k++) {
                double t=R()*PI*2,r=R()*s;
                double dx=Cos(t)*r,dy=Sin(t)*r*.56;
                double px=x+dx*Cos(a)-dy*Sin(a),py=y+dx*Sin(a)+dy*Cos(a);
                double l=1+R()*2.95,yaw=a+(R()-.5)*2.8;
                int baseColor=Clamp((tone+Read(px,py))/2,10,50);
                if(k%4==0)Dab(px+.6,py+1.1,yaw,l*1.25,l*.58,baseColor-10,.28);
                Dab(px,py,yaw,l,.65+l*.24,Clamp(baseColor+(R()<.26?-7:5+rng.Next(8)),2,63),.39);
            }
            if(i%3==0)Sprig(x,y,2+R()*2.8,tone);
        }
        // Groups of curved, two-tone leaf tips. Space between groups keeps the
        // targeting plane readable. Deep culms and clover pool near the walk.
        for(int i=0;i<525;i++) {
            double x=R()*W,y=R()*H;
            double d=Min(Min(x,W-x),Min(y,H-y));
            if(d>118 && R()<.71 || Abs(y-H*.5)<75 && Abs(x-W*.5)<124) continue;
            int tone=Clamp(Read(x,y),11,46);
            double lean=Noise(x/50,y/60)*.84;
            if(i%6==0) {
                for(int k=0;k<3;k++) Sprig(x+R()*17,y+R()*12,2.2+2.8*R(),tone-1);
                continue;
            }
            for(int k=-1;k<=1;k++) {
                double angle=PI*.5+lean+.51*k, len=(2.3+R()*3)*(k==0?1.12:.78);
                double u=x-Cos(angle)*len,v=y-Sin(angle)*len;
                Dab(u+.65,v+1.45,angle,len*1.12,1.8,tone-9,.42);
                Dab(u,v,angle,len,1.6,tone+6,.49);
                Dab(u-.5,v-.6,angle-.12,len*.78,.77,tone+14,.44);
            }
        }
        for(int i=0;i<1650;i++) {
            bool across=i%2==0;
            double along=R()*(across?W:H),inset=4+R()*R()*16;
            double offset=R()<.5?inset:(across?H:W)-1-inset;
            double x=across?along:offset,y=across?offset:along;
            double a=(across?PI*.5:0)+(R()-.5)*1.62;
            Dab(x,y,a,2+4*R(),.8+R(),Clamp(Read(x,y)+(i%3==0?-7:10),2,52),.48);
        }
        // Quiet pairs of closely related strokes in the open mowing lanes.
        // Follow a shared breeze instead of scattering isolated high-contrast dots.
        for(int k=0;k<1850;k++) {
            double x=R()*W,y=R()*H;
            double fromEdge=Min(Min(x,W-x),Min(y,H-y));
            if(fromEdge<55 || (Abs(x-W*.5)<95 && Abs(y-H*.5)<70)) continue;
            double yaw=-1.23+.62*Noise(x*.017,y*.021);
            for(int j=0;j<3;j++){
                double px=x+R()*14,py=y+R()*9;
                int n=Read(px,py);
                if(n<16 || n>54)continue;
                double l=1.3+R()*2.1,angle=yaw+.82*(R()-.5);
                Dab(px,py,angle,l,.85,n-4,.45);
                Dab(px-.65,py-.71,angle+.13,l*.88,.82,n+3,.49);
            }
        }
        // A few interlocking leaf groups break the straight mown boundary.
        // Shadows and highlights come in pairs instead of high-frequency grain.
        for(int k=0;k<72;k++){
            double f=(k/4+.15+.7*R())/18.0;
            double d=29+94*Pow(R(),1.55);
            double x=k%4<2 ? f*W : (k%4==2?d:W-d);
            double y=k%4<2 ? (k%4==0?d:H-d) : f*H;
            if(Abs(y-H/2)<85 && Abs(Abs(x-W/2)-261)<76)continue;
            int tone=Clamp(Read(x,y),20,42);
            double lean=Noise(x*.008,y*.006);
            for(int j=0;j<5;j++){
                double u=x+25*R()-12,v=y+17*R()-8;
                if(j==0||j==3) Sprig(u,v,3.9+R()*2.2,tone-4);
                else Tuft(u,v,.58+.43*R(),lean*.82,tone+j-2);
            }
        }
        Border();
    }
}
