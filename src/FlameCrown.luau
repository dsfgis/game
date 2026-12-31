-- Pigment and articulated flame volumes for the fire pea. All distances use the
-- same head-local frame as the common cheek, eye seats and rolled lip.
local Crown={}
local min,max,floor,pi,sin,cos,exp,abs=math.min,math.max,math.floor,math.pi,math.sin,math.cos,math.exp,math.abs
local function sat(x) return min(1,max(0,x)) end
local function smooth(x) x=sat(x) return x*x*(3-2*x) end

-- Shape each swept tongue independently, so the tips can bend out of phase.
-- position, height, two cross section radii, heel bend, sideways bend, curl
-- Blender guide samples from solar-guides-v193.py. Local X, Y, Z and section radius.
local tufts={
    {-0.82,0.06,0,2.39,0.57,0.62,-0.81,0.055,0.28},
    {-1.11,-0.18,0,1.51,0.5,0.5,-1.27,-0.076,-0.23},
    {-0.81,-0.135,0.325,1.49,0.43,0.452,-0.64,0.301,-0.253},
    {-0.78,-0.11,-0.34,1.425,0.419,0.454,-0.75,-0.233,-0.19},
    {-0.56,0.315,0.02,1.453,0.36,0.451,-0.193,-0.058,0.165},
    {-0.907,-0.008,0.01,1.759,0.45,0.71,-0.635,0.018,-0.082},
}
local guides={
    {
        {0.0,0.0,-0.0,0.1},{-0.06485,0.08105,0.0073,0.166},{-0.12183,0.15461,0.01575,0.232},{-0.17538,0.22398,0.0239,0.298},
        {-0.22996,0.29247,0.03029,0.364},{-0.29001,0.36338,0.03348,0.43},{-0.36,0.44,0.032,0.496},{-0.45727,0.52955,0.02029,0.46867},
        {-0.55368,0.60087,-0.00035,0.44133},{-0.64719,0.66488,-0.02452,0.414},{-0.73577,0.73246,-0.04678,0.38667},{-0.81738,0.81454,-0.06175,0.35933},
        {-0.89,0.922,-0.064,0.332},{-0.93374,1.01431,-0.05342,0.31},{-0.96166,1.10053,-0.03365,0.288},{-0.97691,1.1848,-0.00881,0.266},
        {-0.98262,1.27122,0.01698,0.244},{-0.98193,1.36391,0.03963,0.222},{-0.978,1.467,0.055,0.2},{-0.96262,1.56511,0.06298,0.18067},
        {-0.93174,1.65198,0.06691,0.16133},{-0.89519,1.733,0.06667,0.142},{-0.86282,1.81357,0.06218,0.12267},{-0.84448,1.89911,0.05332,0.10333},
        {-0.85,1.995,0.04,0.084},{-0.89088,2.12183,0.01654,0.07},{-0.95223,2.22309,-0.01014,0.056},{-1.02863,2.30916,-0.03955,0.042},
        {-1.11467,2.39042,-0.07117,0.028},{-1.20493,2.47724,-0.10449,0.014},{-1.294,2.58,-0.139,0.0},
    },
    {
        {0.0,0.0,-0.0,0.096},{-0.06171,0.04574,0.00833,0.13367},{-0.11557,0.08923,0.01831,0.17133},{-0.16616,0.13044,0.02796,0.209},
        {-0.21805,0.16933,0.03529,0.24667},{-0.27581,0.20586,0.0383,0.28433},{-0.344,0.24,0.035,0.322},{-0.43905,0.27543,0.01995,0.30867},
        {-0.52561,0.29684,-0.00353,0.29533},{-0.60832,0.30993,-0.0317,0.282},{-0.69185,0.32036,-0.06083,0.26867},{-0.78086,0.33383,-0.08718,0.25533},
        {-0.88,0.356,-0.107,0.242},{-0.9683,0.37749,-0.11875,0.21883},{-1.04914,0.39483,-0.12691,0.19567},{-1.12533,0.41229,-0.13126,0.1725},
        {-1.19966,0.43413,-0.13155,0.14933},{-1.27495,0.46461,-0.12755,0.12617},{-1.354,0.508,-0.119,0.103},{-1.4342,0.57101,-0.10497,0.09383},
        {-1.49447,0.64055,-0.08764,0.08467},{-1.5446,0.71291,-0.06691,0.0755},{-1.59437,0.78441,-0.04265,0.06633},{-1.65358,0.85134,-0.01472,0.05717},
        {-1.732,0.91,0.017,0.048},{-1.79823,0.94223,0.04153,0.04},{-1.86083,0.9616,0.06492,0.032},{-1.92225,0.97267,0.08801,0.024},
        {-1.98496,0.98005,0.11166,0.016},{-2.05139,0.9883,0.13671,0.008},{-2.124,1.002,0.164,0.0},
    },
    {
        {0.0,0.0,-0.0,0.081},{-0.07673,0.04546,0.06226,0.12},{-0.14555,0.08286,0.12163,0.159},{-0.21038,0.11776,0.1779,0.198},
        {-0.27512,0.15571,0.23086,0.237},{-0.34369,0.20227,0.2803,0.276},{-0.42,0.263,0.326,0.315},{-0.49569,0.32466,0.36035,0.30067},
        {-0.56789,0.3817,0.38315,0.28633},{-0.63502,0.43944,0.39797,0.272},{-0.69548,0.5032,0.40835,0.25767},{-0.74767,0.57828,0.41784,0.24333},
        {-0.79,0.67,0.43,0.229},{-0.80474,0.73627,0.4392,0.20983},{-0.8033,0.79788,0.44662,0.19067},{-0.79271,0.85749,0.45203,0.1715},
        {-0.77996,0.91778,0.45521,0.15233},{-0.77205,0.98139,0.45594,0.13317},{-0.776,1.051,0.454,0.114},{-0.79188,1.14002,0.44812,0.1035},
        {-0.80975,1.21972,0.43931,0.093},{-0.83209,1.29309,0.42782,0.0825},{-0.86141,1.3631,0.41393,0.072},{-0.90021,1.43274,0.3979,0.0615},
        {-0.951,1.505,0.38,0.051},{-1.02149,1.58332,0.35803,0.0425},{-1.09428,1.64301,0.33693,0.034},{-1.17009,1.69135,0.31599,0.0255},
        {-1.24966,1.73561,0.29449,0.017},{-1.33372,1.78307,0.27174,0.0085},{-1.423,1.841,0.247,0.0},
    },
    {
        {0.0,0.0,-0.0,0.067},{-0.07347,0.03904,-0.0502,0.1035},{-0.13868,0.07256,-0.09778,0.14},{-0.20005,0.10398,-0.14285,0.1765},
        {-0.26195,0.13674,-0.18551,0.213},{-0.32881,0.17427,-0.22586,0.2495},{-0.405,0.22,-0.264,0.286},{-0.5004,0.27791,-0.30487,0.27733},
        {-0.58805,0.33046,-0.33752,0.26867},{-0.67118,0.38229,-0.36261,0.26},{-0.75305,0.43806,-0.38079,0.25133},{-0.83691,0.50242,-0.39271,0.24267},
        {-0.926,0.58,-0.399,0.234},{-1.00924,0.65588,-0.39408,0.2185},{-1.08359,0.72485,-0.37652,0.203},{-1.14995,0.79282,-0.35261,0.1875},
        {-1.2092,0.86573,-0.32869,0.172},{-1.26225,0.94948,-0.31104,0.1565},{-1.31,1.05,-0.306,0.141},{-1.33029,1.12542,-0.31502,0.124},
        {-1.3328,1.19584,-0.33366,0.107},{-1.32668,1.26363,-0.35645,0.09},{-1.32107,1.33117,-0.37792,0.073},{-1.32513,1.40083,-0.39259,0.056},
        {-1.348,1.475,-0.395,0.039},{-1.3936,1.55549,-0.3825,0.0325},{-1.44537,1.61736,-0.36012,0.026},{-1.50234,1.66793,-0.33062,0.0195},
        {-1.56358,1.71452,-0.29676,0.013},{-1.62812,1.76444,-0.2613,0.0065},{-1.695,1.825,-0.227,0.0},
    },
    {
        {0.0,0.0,-0.0,0.063},{-0.01506,0.04712,-0.00471,0.09833},{-0.02843,0.08936,-0.01031,0.13367},{-0.04101,0.12915,-0.01571,0.169},
        {-0.0537,0.16891,-0.01985,0.20433},{-0.0674,0.21105,-0.02164,0.23967},{-0.083,0.258,-0.02,0.275},{-0.10894,0.32508,-0.01074,0.26383},
        {-0.13612,0.38336,0.00429,0.25267},{-0.16224,0.43756,0.02218,0.2415},{-0.18496,0.49242,0.04003,0.23033},{-0.20199,0.55266,0.05494,0.21917},
        {-0.211,0.623,0.064,0.208},{-0.20769,0.67808,0.06593,0.18717},{-0.19455,0.72662,0.06428,0.16633},{-0.17661,0.77184,0.05986,0.1455},
        {-0.15886,0.817,0.05347,0.12467},{-0.14633,0.8653,0.04591,0.10383},{-0.144,0.92,0.038,0.083},{-0.15714,0.98233,0.02743,0.0765},
        {-0.18199,1.035,0.01502,0.07},{-0.21228,1.08291,0.00238,0.0635},{-0.24173,1.13095,-0.0089,0.057},{-0.26406,1.18402,-0.01723,0.0505},
        {-0.273,1.247,-0.021,0.044},{-0.26641,1.3185,-0.01912,0.03667},{-0.24849,1.38,-0.0123,0.02933},{-0.22257,1.43599,-0.00201,0.022},
        {-0.19196,1.49098,0.01029,0.01467},{-0.16,1.54948,0.02311,0.00733},{-0.13,1.616,0.035,0.0},
    },
    {
        {0.0,0.0,-0.0,0.09},{-0.06541,0.05993,0.00716,0.13817},{-0.12432,0.11321,0.01435,0.18633},{-0.17984,0.16335,0.02119,0.2345},
        {-0.23506,0.21386,0.02732,0.28267},{-0.29308,0.26824,0.03238,0.33083},{-0.357,0.33,0.036,0.379},{-0.40907,0.37802,0.03771,0.36717},
        {-0.45795,0.4196,0.03841,0.35533},{-0.50378,0.45906,0.03804,0.3435},{-0.54665,0.50073,0.03655,0.33167},{-0.58669,0.54894,0.03389,0.31983},
        {-0.624,0.608,0.03,0.308},{-0.65674,0.67012,0.02507,0.28567},{-0.68351,0.7285,0.0193,0.26333},{-0.70331,0.78566,0.01291,0.241},
        {-0.71516,0.84411,0.00609,0.21867},{-0.71806,0.90639,-0.00095,0.19633},{-0.711,0.975,-0.008,0.174},{-0.68899,1.03902,-0.01417,0.1575},
        {-0.65254,1.08996,-0.01902,0.141},{-0.60889,1.13439,-0.02311,0.1245},{-0.56526,1.17883,-0.02694,0.108},{-0.52889,1.22985,-0.03106,0.0915},
        {-0.507,1.294,-0.036,0.075},{-0.50197,1.37291,-0.04177,0.0625},{-0.51214,1.4431,-0.04654,0.05},{-0.53276,1.50885,-0.05071,0.0375},
        {-0.55911,1.57441,-0.05473,0.025},{-0.58643,1.64404,-0.05902,0.0125},{-0.61,1.722,-0.064,0.0},
    },
}
local function sample(path,t)
    local f=t*(#path-1)
    local i=min(#path-1,floor(f)+1)
    local k=f-i+1
    local a,b=path[i],path[i+1]
    return a[1]+k*(b[1]-a[1]), a[2]+k*(b[2]-a[2]), a[3]+k*(b[3]-a[3]),a[4]+k*(b[4]-a[4])
end
-- Use identical centres for the sculpted volume and travelling hot knots.
local function flamePhase(i,branch) return i*1.89+branch*.89 end
local function spine(i,branch,t)
    local path,phase=guides[i],flamePhase(i,branch)
    local side=i%2==0 and -1 or 1
    local fork,core=branch~=0,i==6
    local u=fork and .179+(.53+.084*cos(phase))*t or t
    local x,y,z,r=sample(path,u)
    local s=smooth((u-.24)/.59)
    local wave=sin(pi*u)
    local eddy=u*10.83+phase
    -- Shoulder, waist and a rolling hook. No common flat edge.
    local roll=sin(eddy+.97*sin(u*5.31+i))
    x=x-(i==2 and -.16 or .08)*s+.098*roll*wave+.11*wave-.076*sin(8.12*u+phase)*s
    z=z+.13*wave*side*sin(eddy*.88)
    y=y+.092*wave*cos(eddy)
    if i==1 then
        x=x-.146*s+.243*s*sin(10.8*u+.39)+.067*wave
        y=y*.949+.164*wave
    elseif i==2 then
        x=x*.887-.076*wave
        y=y+.323*s+.151*wave
    elseif i<=4 then
        x=x*.852
        y=y*(i==3 and .88 or 1.037)
        z=z*.862+side*.134*wave
    elseif core then
        x=x-.06*wave
        y=y*.912
    else
        x=x-.31*u
        y=y*.821
    end
    if fork then
        local f=smooth(t*1.42)
        local opening=branch*(.235+.138*roll)*f
        x=x-opening-.183*t
        y=y+.167*f-.4*opening+.096*sin(6*t+phase)*f
        z=z+side*(.228+.16*sin(6.13*t+phase))*f*branch
        r=r*.726*(1-smooth((t-.28)/.72))^.72
    end
    -- A swept forelock and two shorter, outturned tips read as one flame
    -- even at the playable camera distance. Keep the under-flame behind it.
    local curl=smooth((u-.53)/.47)
    if i==1 then
        x=.76*x-.213*s+.611*curl-.108*sin(pi*curl)
        y=y*.865+.189*s
        z=z*.64
    elseif i<=4 then
        local lateral=i>2
        x=x*(lateral and .898 or .816)-.151*s+.273*curl
        y=y*(lateral and .726 or .61)+.203*curl
        z=z*.67+side*(lateral and (.247*s-.058*curl) or .024)
        if lateral then y=y+.262*s+.058*curl end
    else
        y=y*(core and .991 or .96)
        x=x*.78-.112*wave
    end
    -- Let the tips roll into a rounded shoulder before tapering.
    r=r*(1+.34*smooth((u-.24)*3.26))+.048*wave*smooth((u-.36)*4)
    -- A broad lobed belly and one turned tip per outer flame.
    local belly=exp(-((u-.519)/.224)^2)
    if not fork and i<5 then
        r=r*(1+.117*belly+.10*smooth((u-.50)/.22))
        y=y-.119*curl
        x=x+.099*belly
    end
    local peel=smooth((u-.313)/.648)
    if i==3 or i==4 then z=z+side*.057*peel end
    -- Separate the tips in depth. A travelling wick samples this same spine.
    local fold=smooth((u-.46)/.51)
    x=x-(i<=2 and .216 or .173)*fold+.187*fold*sin(12.4*u+i)
    if not core then r=r*(1+.087*cos(15*u+phase)-.164*fold) end
    y=y+fold*(i==1 and .177 or .062)
    z=z+.119*fold*sin(9*u+phase)
    return x,y,z,r,u
end
local lobes={foot=1,footRight=2,rearLeft=3,rearRight=4}
-- Local +X follows the shared Pea blade pivot. A curled margin and a
-- raised, branched midrib come from the loft itself on both detail levels.
local function leaf(b,i,form,mix,compact)
    b.points,b.faces={},{}
    local sign=i%2==0 and -1 or 1
    local front=i<3
    local L=({1.72,1.81,1.51,1.58})[i]
    form(b,compact and 18 or 30,compact and 18 or 32,function(t,a)
        local s,z=cos(a),-sin(a)
        local v=max(0,sin(pi*t))^.677
        local side=abs(z)
        local rib=exp(-z*z*108)
        local tip=smooth((t-.69)/.31)
        local rim=side^6
        local turn=sign*(.067+.036*sin(4*t+i))
        local y=.184+(.166+(front and 0 or .108))*sin(t*pi*1.32)+(.247+.041*sin(i))*tip
        local h=y+(.142+.051*sin(i*1.89))*tip*tip+v*(s*.142+.137*rim+z*turn-.039*rib+.025*sin(6.23*t+i))
        local w=(front and .722 or .604)*v*z*(.903+.216*t)*(1-.383*tip)
        local light=smooth(.51+.51*s-.105*z*sign)
        local branch=0
        for j=1,3 do
            local along=t-.128*j-.424*side^.91+.092*side*side
            branch=max(branch,exp(-along*along*1120)*smooth(side*6)*(1-smooth((side-.49)*2.43)))
        end
        local lit=light*smooth(t*4.7)
        local speck=sin(32*t+5*z)*cos(7*t+19*z+.94*sin(15*t))
        local c=mix(0x572331,0x9c2925,.24+.71*light)
        c=mix(c,front and 0xd64020 or 0xbd3121,smooth(.844*t+.28*light-.19*rim+.035*speck))
        c=mix(c,0xf77222,lit*(.51*tip+.154+.419*rim+.294*branch+.036*speck))
        c=mix(c,0xffb247,lit*(.557*rib*(1-.56*t)+.221*rim+.421*tip))
        c=mix(c,0x763524,.58*(1-smooth(t*3.71)))
        h=h+branch*.022*v*lit
        return L*t,h,w+sign*v*(.044-.17*t+.117*sin(3*t)),c
    end)
end
function Crown.build(g,buildFace,Skin,court,compact,form,mix)
    local function paintPart(joint,name)
        local b=g(joint,"Solar"..name)
        return b
    end
    -- Keep joint registration without reusing the Pea material cache.
    local groups={}
    buildFace(function(key,name)
        local b=paintPart(key,name)
        groups[#groups+1]=b
        return b
    end,court,nil,compact,true)
    for _,b in ipairs(groups) do
        local j=b.joint
        b.source,b.tint="SolarPea_"..j,nil
        if lobes[j] then
            leaf(b,lobes[j],form,mix,compact)
        else
        -- 30 profile rings, then the reversed shell from ring eight.
        local segments=Skin.frostLip[j] and (#b.points-2)/52 or 1
        for vIndex,p in ipairs(b.points) do
            local x,y,z,c=p[1],p[2],p[3],p[4]
            local red,green,blue=floor(c/65536),floor(c/256)%256,c%256
            local col
            if Skin.frostFace[j] or Skin.frostLip[j] then
                -- The facial wash is evaluated in the same coordinates on
                -- both sides of the shared edge. Each lip pose keeps that edge.
                local cheek=smooth((abs(z)-.415)*2.13)
                local sun=y-.078*x+.047*abs(z)
                local grain=sin(x*17.1+y*21.64+2.5*cos(14*z))*cos(23*x-16*y+8*z)
                local scatter=sin(x*9.42-y*5.17+.64*cos(8*z))*sin(12*y+3.17*x+2.7*z)
                local wash=sun+.019*grain+.035*scatter
                local shade=smooth((wash+.976)*.923)
                col=mix(0xad2622,0xf05a1d,shade)
                col=mix(col,0xff9232,.91*smooth((wash+.43)*1.21))
                col=mix(col,0xffb94e,.84*smooth((wash-.186)*1.29))
                local arc=y-.676+.58*(x+.41)^2
                local wax=exp(-18*arc*arc-4.9*(x+.48)^2)*smooth((abs(z)-.152)*1.76)
                local heat=exp(-3.8*(x+.994)^2-1.49*(y-.646)^2)
                col=mix(col,0xd13715,.39*heat)
                col=mix(col,0xffce59,.67*heat*smooth((y-.019)*2.04))
                col=mix(col,0xffdf89,sat(.39*wax+.045*shade*(1+grain)))
                if Skin.frostLip[j] then
                    -- The outside and its thin back-facing outline use the
                    -- same profile. The inside is painted by depth, so closing
                    -- the mouth cannot spill the throat colour onto the lip.
                    local row=floor(((vIndex-1)%(30*segments+1))/segments)
                    if c==0x498699 then row=8+floor((vIndex-2-30*segments)/segments) end
                    local collar=smooth((x-.644)/.295)*(1-smooth((x-1.004)/.436))
                    local face=smooth((row-9)/9)
                    local hollow=smooth((row-19)/6)
                    local turn=smooth((row-5)/10)*(1-smooth((row-19)/7))
                    local swell=1+collar*(.168-.039*y)-.046*turn
                    p[2]=(y+.038)*swell-.038-.027*collar-.021*turn
                    p[3]=z*(swell+.043*collar)
                    p[1]=x-.026*turn*(1.05-.78*y)-.126*hollow
                    local fold=exp(-((y+.29)^2*8.8))
                    col=mix(col,0xa82b1c,.315*collar*fold)
                    local peach=mix(0xd83e17,0xff9931,smooth(.61+.94*y))
                    peach=mix(peach,0xffc650,.74*smooth(.38+1.17*y-.15*z*z))
                    col=mix(col,peach,face)
                    local glint=exp(-.211*(row-17)^2-12*(y-.5)^2-2*z*z)
                    col=mix(col,0xffedac,.58*glint)
                    local ember=exp(-14*((y+.297)^2+1.54*z*z))
                    local inside=mix(0x4c1020,0x962015,smooth(-y*1.81+.16))
                    inside=mix(inside,0xff5a0d,.87*ember+.096*smooth(-y))
                    inside=mix(inside,0xffbe35,.77*ember*smooth((row-24)/4))
                    col=mix(col,inside,smooth((row-18)/5.4))
                    if c==0x498699 then col=0x702125 end
                else
                    local taper=1-smooth((x-.262)/.382)
                    local flush=exp(-((x-.209)^2*5.42+(y+.196)^2*12.2))*cheek*taper
                    col=mix(col,0xf34122,.667*flush)
                    -- Soft, curved cheek markings. Keep the small grains
                    -- subordinate to the eyes at a distant court camera.
                    local sweep=smooth((.353-x)*3.43)*smooth((x+.888)*2.57)*cheek
                    local band=y+.21+.32*x-.087*cos(4.64*x)
                    local wing=exp(-band*band*99)*sweep
                    local ember=exp(-(band+.196+.12*x)^2*142)*sweep*smooth((.57+x)*2.52)
                    col=mix(col,0xffaa37,sat(.59*wing+.421*ember))
                    local jaw=taper*smooth((-y+.031)*3.84)*smooth((x+1.3)*1.57)
                    p[3]=z*(1+.058*jaw+.028*flush)
                    p[2]=y-.051*jaw*smooth(.98-y*y)
                    local chin=smooth((-y-.45)*2.22)*smooth((.38-x)*2.54)
                    col=mix(col,0x862027,.43*chin)
                    if c==0x316488 then col=0x70201f end
                end
            elseif j=="eyes" or j=="frostEye" then
                if blue<70 then
                    col=mix(0x1b1221,0x45201f,smooth((.428-y)*4.8))
                    col=mix(col,0xf47923,.68*smooth((.33-y)*9.2))
                elseif red>209 then col=0xfff6dc
                elseif blue>227 and green>200 and red>116 and red<196 and y<.46 then col=0xfff7b8
                else col=mix(0x65111a,0xa53615,smooth(green/233)) end
            elseif Skin.frostEyeSign[j] then col=0x501118
            elseif j=="cup" then col=mix(0x912e1b,0xf5681c,smooth((green-64)/159))
                elseif j=="stem" then
                    local t=sat((y-.19)/1.51)
                    local bow=-.145*sin(pi*t)-.061*sin(2*pi*t)
                    local thick=1.049+.452*(1-t)^2+.042*sin(10.4*t)
                    p[1],p[3]=bow+(x-bow)*thick,z*thick
                    local rib=smooth((green-68)/124)
                    col=mix(0x632733,0xcc4922,.123+.769*rib)
                    local streak=.5+.5*sin(24*z+1.7*t+2.7*sin(5*x+t))
                    col=mix(col,0xea7934,(.13+.27*streak)*rib*smooth(t*2.6))
                    col=mix(col,0x704321,.47*(1-smooth(t*2.86)))
                    col=mix(col,0x791e22,.43*smooth((t-.62)*2.58))
            else
                local vein=smooth((green-51)/173)
                col=mix(0x64142a,0xe7441c,vein)
                col=mix(col,0xffb536,smooth((green-146)/101)*.96)
                col=mix(col,0xffdf77,smooth((green-196)/53)*.55)
                col=mix(col,0xff9f38,.15*smooth((y+.21)*2.3)*vein)
            end
            p[4]=col
        end
        end
    end
    for i,v in ipairs(tufts) do
        local b=g("solar"..i,"Hearth"..i)
        b.botanical,b.opacity=true,{}
        local core=i==6
        local inner=i>=5
        -- Follow a spine in head space. Offset the shoulder in the plane
        -- perpendicular to the tangent, with a different curl on each lobe.
        -- No vertex updates or independent mesh allocation during play.
        local function tongue(branch)
            local phase=flamePhase(i,branch)
            local fork=branch~=0
            local ringCount=compact and 21 or fork and 21 or 38
            local sections=compact and 11 or fork and 10 or 19
            local width=core and 1.09 or i==5 and 1.04 or i==1 and 1.38 or i==2 and 1.21 or 1.08
            form(b,ringCount,sections,function(t,a)
                local x,y,z,r,u=spine(i,branch,t)
                local x0,y0=spine(i,branch,max(0,t-.023))
                local x1,y1=spine(i,branch,min(1,t+.023))
                local dx,dy=x1-x0,y1-y0
                local norm=math.sqrt(dx*dx+dy*dy+.00001)
                local coil=a+u*2.71+.625*sin(6*u+phase)
                local flank=sin(3*coil+u*5.4+phase)
                local curl=cos(2*coil-11.14*u+i)
                local wave=.5+.5*sin(u*15.2+phase+.4*flank)
                local neck=max(0,sin(pi*t))^.6
                local radius=r*width*(.953+.122*curl+.114*flank+.058*wave)
                radius=radius*smooth(t*6.4)*(1-.193*smooth((t-.375)*2.26))*(1+.119*sin(8.1*u+phase)*neck)
                -- Curled, irregular side seams. Each ridge shares its tangent with the
                -- main plume so that a fork does not read as a flat petal.
                local ridgeCurl=sin(13.6*u+phase+.47*sin(a*2.0-7*u))
                local wind=smooth((t-.155)/.63)*sin(pi*sat(t))^.56
                x=x+(.052+.033*branch)*wind*ridgeCurl
                z=z+.085*wind*cos(8.28*u+phase)
                radius=radius*(1+.062*wind*ridgeCurl)
                local scallop=wind*sin(17.2*u+.87*i+3*coil)
                radius=radius*(1+.073*scallop-.18*max(0,-ridgeCurl)^2*wind)
                local arch=radius*cos(coil)
                x=x+arch*dy/norm
                y=y-arch*dx/norm
                z=z+radius*sin(coil)*(inner and .91 or .865)
                -- Pigment follows the twisted hot seam. Thin clefts expose the inner
                -- jet rather than fading the entire crest to the colour of the head.
                local fold=.57*sin(2*coil-9.7*u+i)+.43*cos(3*a+6.67*u-i)
                local seam=smooth(.47+.75*fold+.28*flank)
                local heel=smooth(t*9.65)
                local front=t+.054*flank-.10*seam+.045*ridgeCurl
                -- Offset the hot ridges from the silhouette. Break up the upper
                -- mantle with two differently pitched cuts, leaving a dense root.
                local whorl=sin(3*coil-11.8*t+phase+.62*curl)
                local shred=sin(5*coil-15.6*u+.83*flank+1.3*whorl)
                local rift=smooth(.18-.68*whorl-.41*shred)*smooth((t-.24)/.42)
                local rim=smooth(.34+.47*whorl+.26*shred+.27*fold)
                local rise=smooth((t-.23)/.59)
                local hue=mix(0x9c1b0b,0xff4607,smooth(1.04-front+.279*seam))
                hue=mix(hue,0xff8908,smooth((.642-front)*2.34+.395*rim))
                hue=mix(hue,0xffcf25,smooth((.591-front)*3.31)*(.347+.619*rim))
                local edge=sin(coil-3.18*t+phase*.62+.45*whorl)
                hue=mix(hue,0xffefa4,exp(-20*edge^2)*neck*(.51+.27*rim))
                local burnoff=smooth((t-.697+.104*shred+.065*scallop)/.326)
                local alpha=heel*(.917-.228*rise-.519*rift+.198*rim)*(1-.853*burnoff)
                if inner then
                    hue=mix(0xff6209,0xffd538,smooth((.929-front)*1.68+.27*rim))
                    hue=mix(hue,0xfff8bf,(core and .92 or .711)*smooth((.74-front)*2.35))
                    alpha=heel*(.946-.17*rise-.316*rift)*(1-.707*burnoff)
                elseif fork then
                    hue=mix(hue,0xff5211,.36)
                    alpha=alpha*.78
                end
                local crest=.954+.041*whorl-.157*rift
                alpha=alpha*(1-smooth((t-crest+.213)/.213))
                b.opacity[#b.points+1]=floor(15*sat(alpha)+.5)
                return x,y,z,hue
            end)
        end
        tongue(0)
        if not compact and (i==1 or i==2 or i==4) then
            tongue(i==2 and -1 or 1)
        end
    end
end

function Crown.basic(put)
    for i,v in ipairs(tufts) do
        local C,A,V,rgb=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromRGB
        local p=put("solar"..i,"Hearth"..i,i==6 and rgb(255,242,120) or rgb(255,186-11*i,40),
            C(v[7]*.38,v[4]*.406,v[8]*.35)*A(0,0,.384),V(v[5]*1.83,v[4]*.91,v[6]*1.93))
        if i==6 then p.Material=Enum.Material.Neon end
    end
end
function Crown.shade(name,key,c)
    local rgb=Color3.fromRGB
    if key=="eyes" or key=="frostEye" then return name=="Catchlight" and rgb(255,255,221) or rgb(37,18,23) end
    if key=="lids" or key=="frostLid" then return rgb(93,23,21) end
    if name=="Mouth" then return rgb(123,32,26) end
    if name=="InnerLip" then return rgb(129,29,21) end
    if name=="Fold" then return rgb(255,146,51) end
    if name=="Rim" or key=="cup" then return rgb(180,47,27) end
    if key=="stem" then return rgb(160,64,26) end
    if key=="lip" or key=="head" then return rgb(243,112,38) end
    return c.G>.63 and rgb(230,98,27) or rgb(176,50,22)
end
-- Compress while held and vent on the real shot frame. The first two
-- salvo pulses can fire without releasing the full reserve.
function Crown.neck(d)
    -- Continuous derivative through the two knees; cannot pop at a frame boundary.
    if d>1.866 then return 1.866+.157*(1-exp(-(d-1.866)/.157)) end
    if d<1.594 then return 1.594-.164*(1-exp((d-1.594)/.164)) end
    return d
end
function Crown.stroke(age,charge,held,salvo,stage)
    local k=stage or 1
    local time=age/(salvo and .54 or (.55+.15*k))
    if held and not (salvo and time<.295) then
        -- The second and third catches sit on the live 1 s and 2 s thresholds.
        local intake=sin(pi*sat(charge/.132))
        local catch=exp(-((charge-.5)/.034)^2)
        local draw=.12*intake+.40*smooth((charge-.049)/.407)+.6*smooth((charge-.533)/.417)+.21*catch
        local lock=exp(-((charge-.948)/.028)^2)
        local wink=.159*smooth(charge*2)+.17*smooth((charge-.61)*3)+.19*catch+.162*lock
        return .032+.727*draw+.146*lock,.052+1.102*draw+.084*lock,wink,
            .288*intake,.529*intake,0,0
    end
    if time<0 or time>=.34 then return 0,0,0,0,0,0,0 end
    -- Keep the leading stretch visible across a full 30 Hz sample. The
    -- root moves immediately, only the face and the planted leaves lag.
    local push=(.68+.32*smooth(time/.021))*(1-smooth((time-.035)/.053))
    local snap=1.03*smooth((time-.021)/.079)*(1-smooth((time-.102)/.12))
    local reset=smooth((time-.149)/.067)*(1-smooth((time-.229)/.098))-.34*sin(pi*smooth((time-.25)/.09))
    -- Open the throat on the true release. Let the lip roll out a
    -- frame later as the cheeks empty, without extending the whole muzzle.
    local vent=(.127+.864*smooth(time/.049))*(1-smooth((time-.049)/.069))
    local press=.334*k*(1-smooth((time-.01)/.041))
    -- Snap shut at release, then open for the spring back.
    local wink=(k==3 and not salvo and 1 or smooth((time-.004)/.024))*(1-smooth((time-.066)/.058))
    local uncurl=.219*(k/3)*(1-smooth(time/.036))
    return .061*snap+uncurl,press,wink,push,vent,snap,reset
end

function Crown.motion(r,frames,head,t,age,charge,active,b,dt,reduce)
    local C,A,V=CFrame.new,CFrame.Angles,Vector3.new
    local motion=reduce and .24 or 1
    local forceT=(b.fireStage or 1)/3
    local function pulse(at,len) return exp(-((age-at)/len)^2) end
    local blow=active and 0 or forceT*motion
    local down=blow*pulse(.029,.023)
    local flare=blow*pulse(.111,.056)
    local release=1.02+.35*forceT*(1-smooth(age/.061))
    local full=1.01+.18*smooth(charge*2)+.214*smooth(charge*2-1)-.21*smooth((charge-.784)/.15)
        -.413*exp(-((charge-.924)/.041)^2)+.293*smooth((charge-.941)/.059)
        +motion*(.043*sin(27*t)+.039*cos(15.3*t))*smooth((charge-.74)/.26)
        -.178*exp(-((charge-.454)/.039)^2)+.286*exp(-((charge-.516)/.037)^2)
    local swell=active and full or release-.34*down+.315*flare-.089*blow*pulse(.204,.062)
    r.plume=swell
    r.wicks=r.wicks or {}
    r.fireTime=(r.fireTime or t*.27)+dt*(1+.53*charge)*motion
    local force=(b.fireStage or 1)/3
    local rail=r.wallWave or 0
    local load=active and smooth((charge-.76)/.24) or 0
    -- Angular inertia and the brief backwash are separate from locomotion.
    local recoil=.298*down-.576*flare+.214*blow*pulse(.204,.044)
    local wind=head:VectorToObjectSpace(V(b.vx or 0,0,b.vy or 0))/52
    local f=1-exp(-dt*11)
    r.air=r.air and r.air:Lerp(wind,f) or wind
    -- Give the burning tips momentum after an abrupt stop, while the hot
    -- throat remains attached to the head. Clamp network corrections.
    local curl=sat((r.air.X-wind.X)*.87+.5)-.5
    r.windEcho=(r.windEcho or 0)+((-.62*curl)-(r.windEcho or 0))*(1-exp(-dt*18))
    local gust=motion*(.396*r.air.X+.056*sin(8*t)+r.windEcho-.113*load+.274*rail*(r.wallX or 0))
    local bend=gust-recoil+.074*motion*sin(r.fireTime*6.19)
    for i,v in ipairs(tufts) do
        local key="solar"..i
        local part=r.groups[key][1]
        part.original=part.original or part.p.Size
        local phase=r.fireTime*(7.7+.763*i)+i*1.34+charge*2.91+.42*sin(t*5.78+i*3)
        local breathe=.5+.5*sin(phase*.81+1.04*cos(phase*.49))
        local shear=sin(phase*1.47+2.11*sin(phase*.38))
        local flicker=motion*((.123+.033*load)*sin(phase)+.069*shear+.024*load*sin(t*30+i))
        local lick=motion*(.072+.066*load)*sin(14*r.fireTime-i*1.724+.61*cos(8*t+i))
        local outer=i<=4
        local tongueRoll=.5+.5*sin(phase*.73-.65*sin(phase*.57))
        local rise=.5+.5*sin(phase*.67+.92*shear)
        local lag=blow*pulse(.039+.019*i,.052)
        local span=outer and 1+motion*(.18*(breathe-.5)+.104*(tongueRoll-.5))+.14*(lag-flare) or (i==6 and .853 or .93)
        -- The inner glow leads the outer silhouette, then rolls out to the loose tip.
        local burn=r.fireTime*12.5+.42*sin(t*7.2)
        local pump=sin(burn-(i==6 and 0 or i==5 and .78 or 1.53+.57*i))
        local width=1.039-.042*load+.172*down-.08*flare-(outer and .48 or .11)*flicker
        width=width+motion*(.082*pump+.036*shear+.036*sin(burn*.56-1.7*i))
        span=span*(1+motion*(outer and .095 or .113)*pump)
        if i==1 then span=span*(.956+.095*load)
        elseif i<=4 then span=span*(1.021-.103*load) end
        -- Fire curls around the back of the head during the draw.
        local lean=motion*exp(-((charge-.924)/.042)^2)
        local rebound=motion*smooth((charge-.938)/.062)
        width=width*(1+.066*load+.063*lag+.147*lean)
        span=span*(1-.076*load+.083*lag+(outer and .069 or .166)*rebound)
        if outer then
            span=span*(1+.076*sin(phase*.53+2*i)*motion)
        end
        local flareOut=outer and (1+.09*load+.093*pump*motion) or .939
        local scale=V(width*flareOut,swell*span*max(.6,1+flicker+lick),width+.148*swell-.033)
        if r.fine then
            local smoke=i==6 and .024 or i==5 and .088 or .091+motion*(.125*(1-breathe)^2+.126*(1-tongueRoll)+.065*rise-.056*pump)
            part.p.Transparency=sat(smoke+.048*lick-.055*load+.07*down)
        end
        local pos=part.cf.Position
        part.p.Size=part.original*scale
        local anchor=head*C(v[1]+(i==6 and .116 or .059),v[2]+.027,v[3]*.83)*
            A(motion*(-.219*r.air.Z+.113*cos(phase*.78)-.31*rail*(r.wallZ or 0)),.087*sin(phase),bend*(outer and 1 or .57)+.209*(lag-flare)+motion*(.113*cos(phase)+.077*shear+.061*sin(phase*.59))+recoil*.29*sin(i))
        frames[key]=anchor*C(pos*(scale-V(1,1,1)))
        -- Move a band of incandescence from the root to the actual curled tip.
        -- A released spark travels beyond the last tangent of the guide.
        if i<=4 then
            local wick=r.wicks[i] or {}
            r.wicks[i]=wick
            local clock=r.fireTime*(1.57+.171*i)+i*.382+.11*sin(r.fireTime*(3.81+.286*i)+i)
            local u=clock%1
            local angle=2.4*i+floor(clock)*1.71
            wick.life,wick.heat=u,breathe
            for h=1,4 do
                local z=.13+u*.723+(h-1)*(.115+.064*sin(pi*u))
                local x,y,d,rad=spine(i,0,min(z,1))
                local a=angle+z*4.15+.66*sin(phase*.71)
                local drift=max(0,z-1)
                local flow=(.181*sin(phase-9.4*z)+.106*cos(phase*.53-15.1*z))*z
                local pos=V(x+rad*cos(a)*.95-drift*(.89+.21*sin(a))+flow,y+drift*1.63,
                    d+rad*sin(a)*1.18+drift*.43*cos(a)-flow*.5)
                wick[h]=anchor:PointToWorldSpace(pos*scale)
            end
            -- One reusable ember per tongue. Once free it never inherits a
            -- turn, teleport, recoil or a scale change from the parent joint.
            local born=floor(clock-.62)
            if wick.born~=born then
                wick.born=born
                wick.release=t
                wick.origin=wick[4]
                wick.speed=(wick[4]-wick[3])*2.38+V(.48*cos(angle)-.91*flare,1.61+.62*load,.56*sin(angle))
            end
            local life=sat((t-wick.release)/(.246+.047*sin(i)))
            wick.fade=life
            if life<1 then
                wick.free=wick.origin+wick.speed*(life*(.29-.081*life))+V(.136*sin(4*life+i)*life,.26*life*life,0)
            end
        end
    end
end
return Crown
