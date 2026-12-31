-- Unit surfaces for the four phases of the shower. No asset IDs or runtime
-- mesh edits. All instances of a surface share the same baked vertex colours.
local Shapes={names={"Ripple","Plume","Spill","Splash","Rim","Fissures","Stone","Star","Arc","Section"}}
local cos,sin,pi,max=math.cos,math.sin,math.pi,math.max
local function noise(k) return (sin(k*19.618)*9438.02)%1 end
local white=0xffffff
function Shapes.build(name)
    local v,f={},{}
    local function point(x,y,z,c)
        v[#v+1]={x,y,z,c or white}
        return #v
    end
    local function tri(a,b,c)
        if a~=b and b~=c and a~=c then f[#f+1]={a,b,c} end
    end
    local function band(a,b,n)
        for i=1,n do
            local j=i%n+1
            tri(a[i],a[j],b[i])
            tri(a[j],b[j],b[i])
        end
    end
    -- A closed section revolved about Y. Each angular sample can change
    -- the height, radial cross section and pigment independently.
    local function radial(n,steps,sample)
        local first,prev
        for k=1,steps do
            local row={}
            for i=1,n do
                local a=2*pi*i/n
                local p=sample(a,i,k)
                row[i]=point(p[1]*cos(a),p[2],p[1]*sin(a),p[3])
            end
            if prev then band(prev,row,n) else first=row end
            prev=row
        end
        band(prev,first,n)
    end
    local function tube(n,steps,sample)
        local prev
        for k=1,steps do
            local row={}
            for i=1,n do
                if (k==1 or k==steps) and i>1 then row[i]=row[1]
                else row[i]=point(sample(2*pi*i/n,(k-1)/(steps-1),i,k)) end
            end
            if prev then band(prev,row,n) end
            prev=row
        end
    end
    if name=="Ripple" then
        radial(48,5,function(a,i,k)
            local edge=.975+.025*sin(a*3)
            return ({{.87,-.32},{.936,.29},{edge,.47},{1,-.25},{.954,-.43}})[k]
        end)
    elseif name=="Plume" then
        -- Starts at the shell and narrows along local +Z. Rolling the
        -- slanted lobes around the flight axis gives the wake a curl.
        tube(19,12,function(a,u,i,k)
            local r=(1-u)^.79*(.44+.56*math.min(1,u*13))
            r=r*(.91+.15*sin(3*a-7*u)+.13*cos(5*a+12*u)+.084*sin(7*a-21*u))
            local x=.34*u*sin(6*u)+.15*u*cos(15*u)
            local y=.23*u*cos(9*u+.33)
            local z=u+.046*sin(a*3)*sin(pi*u)
            if k==1 or k==12 then r=0 end
            return x+r*cos(a),y+r*sin(a),z,u<.18 and white or u<.52 and 0xfff8ce or 0xffce8f
        end)
    elseif name=="Spill" then
        radial(72,6,function(a,i,k)
            local edge=.876+.075*sin(5*a+.2)+.072*cos(9*a)+.05*sin(13*a)+.061*cos(3*a+.27)
            edge=edge+.125*max(0,cos(11*a+.7))^6
            return ({{.008,.27,0xff8c86},{.43,.32+.058*sin(6*a),0xff605d},
                {.84*edge,.35+.047*sin(8*a),0xf84557},{.966*edge,.23,0xec3d4a},
                {edge,-.12,0xb02138},{.008,-.2,0xb8203a}})[k]
        end)
    elseif name=="Splash" then
        radial(68,6,function(a,i,k)
            local jet=(.47+.53*math.abs(cos(2*a)))*max(0,cos(7*a+.84*sin(3*a)))^4
                +.42*max(0,cos(11*a-.33))^6
            local h=.21+.84*jet+.084*sin(4*a)
            local r=.77+.091*cos(4*a)+.073*sin(7*a)+.16*jet
            return ({{.17,.021,0xe02542},{r*.68,h*.43,0xff414c},{r*.936,h*.91,0xff776d},
                {r,h,0xffb697},{.84*r,h*.47,0xf6384e},{.47,0,0xca163b}})[k]
        end)
    elseif name=="Rim" then
        radial(54,7,function(a,i,k)
            local h=.43+.57*noise(i+71)
            local edge=.95+.051*sin(7*a)+.039*cos(11*a)+.045*noise(i+6)
            return ({{.54,-.22,0x351c1b},{.71*edge,.02,0x45231f},{.827*edge,.54*h,0x783929},
                {.863*edge,h,0xc68848},{.923*edge,.84*h,0x9cbd46},{edge,0,0x587635},{.82*edge,-.28,0x452b22}})[k]
        end)
    elseif name=="Fissures" then
        -- Closed, tapered and kinked cuts, each with its own side branch.
        local function cut(x,z,dx,dz,width)
            local px,pz=-dz*width,dx*width
            local a,b=point(x+px,0,z+pz),point(x-px,0,z-pz)
            local c=point(x+dx,.018,z+dz)
            local d=point(x+.25*dx,.033,z+.25*dz)
            tri(a,b,c) tri(a,d,b) tri(b,d,c) tri(c,d,a)
        end
        for i=1,11 do
            local a=i*2*pi/11+.31*noise(i)
            local x,z=.4*cos(a),.4*sin(a)
            for j=1,4 do
                local k=7*i+j
                local b=a+((j+i)%2==0 and 1 or -1)*(.13+.61*noise(k))
                local l=(.09+.077*noise(k+9))*(.68+.41*noise(i+17))
                local dx,dz=cos(b)*l,sin(b)*l
                cut(x,z,1.28*dx,1.28*dz,.17-.028*j)
                if j==2 or j==3 and i%2==1 then
                    local v=b+((j+i)%2==0 and -1 or 1)*1.24
                    cut(x+.61*dx,z+.61*dz,l*.88*cos(v),l*.88*sin(v),.071)
                end
                x,z=x+dx,z+dz
            end
        end
    elseif name=="Stone" then
        radial(7,5,function(a,i,k)
            local r=.67+.34*noise(i+24)
            local h=.52+.37*noise(3*i)
            return ({{.015,h,0xd5dd63},{.79*r,h,0xabc846},{r,h-.23,0xa07335},
                {.84*r,-.31,0x723924},{.018,-.48,0x522a24}})[k]
        end)
    elseif name=="Star" then
        radial(16,4,function(a,i,k)
            local r=i%2==1 and .11 or i%4==0 and 1 or .42
            return ({{.012,.11},{r,.01},{r*.99,-.01},{.012,-.11}})[k]
        end)
    elseif name=="Section" then
        -- A sixth of the compressed shell, curved outside and cut on the
        -- two sides. The pale pith catches the light as the wedge rolls out.
        local function flat(x)
            return x<0 and -(-x)^.34 or x^.34
        end
        tube(20,13,function(a,u,i,k)
            local h=math.sqrt(max(0,1-u*u))
            local r=math.min(.566*u,h*.76)
            local y=k==1 and 0 or flat(cos(a))*h
            local z=r*flat(sin(a))
            local skin=math.abs(cos(a))
            local c=0xf94250
            if skin>.89 or k>=12 then
                c=sin(17*z+1.73*sin(6*u))>.08 and 0x89d62b or 0x276c32
            elseif skin>.76 or k==11 then c=0xffeb9b
            elseif (k+2*i)%13==0 then c=0xff9c84 end
            return u,y,z,c
        end)
    elseif name=="Arc" then
        tube(6,10,function(a,u,i,k)
            local r=(k==1 or k==10) and 0 or .082*(1.3-u)
            return sin(u*28)*.42+cos(u*5)*.25+r*cos(a),sin(19*u)*.18+r*sin(a),u
        end)
    else error(name) end
    return {points=v,faces=f}
end
return Shapes
