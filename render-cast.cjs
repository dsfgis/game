// Evaluate the production GardenCast bind pose under Lua, then export the geometry for inspection.
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const fs=require('node:fs'),zlib=require('node:zlib')
const prep=`
math.clamp=function(a,b,c) return math.min(c,math.max(b,a)) end
local V={}
local function v(x,y,z) return setmetatable({x or 0,y or 0,z or 0},V) end
function V.__index(q,k) if k=="Magnitude" then return math.sqrt(q[1]^2+q[2]^2+q[3]^2) end end
function V.__mul(q,n) return v(q[1]*n,q[2]*n,q[3]*n) end
function V.__add(a,b) return v(a[1]+b[1],a[2]+b[2],a[3]+b[3]) end
function V.__unm(a) return a*(-1) end
function V.__sub(a,b) return a+-b end
local function cross(a,b) return v(a[2]*b[3]-a[3]*b[2],a[3]*b[1]-a[1]*b[3],a[1]*b[2]-a[2]*b[1]) end
local function unit(a) return a*(1/a.Magnitude) end
local cf={}
local function C(x,y,z) return setmetatable({type(x)=="table" and x or v(x,y,z),v(1),v(0,1),v(0,0,1)},cf) end
local function rot(a,b) return a[2]*b[1]+a[3]*b[2]+a[4]*b[3] end
function cf.__mul(a,b)
  return setmetatable({a[1]+rot(a,b[1]),rot(a,b[2]),rot(a,b[3]),rot(a,b[4])},cf)
end
local function angles(x,y,z)
  local a,b,c=C(),C(),C()
  local s,f=math.sin,math.cos
  a[3],a[4]=v(0,f(x),s(x)),v(0,-s(x),f(x))
  b[2],b[4]=v(f(y),0,-s(y)),v(s(y),0,f(y))
  c[2],c[3]=v(f(z),s(z)),v(-s(z),f(z))
  return a*b*c
end
local function look(a,b)
  local c=C(a)
  c[4]=unit(a-b)
  c[2]=unit(cross(v(0,1),c[4]))
  c[3]=cross(c[4],c[2])
  return c
end
local color={}
color.__index=color
function color:Lerp(b,a) return setmetatable({self[1]*(1-a)+a*b[1],self[2]*(1-a)+a*b[2],self[3]*(1-a)+a*b[3]},color) end
Vector3={new=v} CFrame={new=C,Angles=angles,lookAt=look}
Color3={fromRGB=function(...) return setmetatable({...},color) end}
Enum={PartType={Block="Block",Cylinder="Cylinder",Ball="Ball"},Material={}}
local parts={}
Instance={new=function(k)
   local o={Destroying={Once=function()end},Shape="Wedge"}
   if k~="Model" then table.insert(parts,o) end
   return o
end}
local function make()
`
const post=`
end
local cast=make()
local output={}
for _,id in ipairs({"Husk","Torch","Frost","Loop","Puff","Boxer","Corn","Leaf"}) do
    parts={}
    cast.model(id)
    for _,p in ipairs(parts) do
        local q={id,p.Name,p.Shape,p.Transparency or 0}
        local function add(a) for j=1,3 do q[#q+1]=string.format("%.6f",a[j]) end end
        add(p.Color) add(p.Size)
        for j=1,4 do add(p.CFrame[j]) end
        output[#output+1]=table.concat(q,",")
    end
end
return table.concat(output,"\\n")
`
const add=(a,b)=>a.map((v,j)=>v+b[j]), mul=(a,t)=>a.map(v=>v*t), sub=(a,b)=>add(a,mul(b,-1))
const dot=(a,b)=>a.reduce((s,v,j)=>s+v*b[j],0),unit=a=>mul(a,1/Math.sqrt(dot(a,a)))
const cross=([a,b,c],[d,e,f])=>[b*f-c*e,c*d-a*f,a*e-b*d]
const clamp=x=>Math.max(0,Math.min(1,x))
const K=3,T=336*K,W=T*4,H=T*2
const buf=Buffer.alloc(W*H*3),depth=new Float32Array(W*H).fill(-1e4)
function preview(parts,index) {
  const sx=(index%4)*T, sy=Math.floor(index/4)*T
  const eye=unit([index===0?.433:index===1?.63:index===5?1.77:1.03,index===0?.31:.395,1])
  const right=unit(cross([0,1,0],eye)),up=cross(eye,right)
  const light=unit([-.22,.81,.67]),half=unit(add(eye,light))
  const axes=[right,mul(up,-1),eye], tr=v=>axes.map(a=>dot(a,v))
  const origin=tr([index===0?-.16:index>=6?-.711:0,index===4?1.21:1.813,0])
  const scale=T/([5,4.91,4.772,4.61,3.855,5.33,5.807,5.823][index])
  for(let y=0;y<T;y++)for(let x=0;x<T;x++){
      const u=x/T-.5,v=y/T
      const mask=Math.exp(-u*u*19-(v-.852)**2*602)
      let c=1-.058*v-.182*mask
      const p=((sy+y)*W+sx+x)*3
      buf[p]=231*c;buf[p+1]=241*c;buf[p+2]=207*c
  }
  for(const {name,shape,alpha,col,s,pos,R} of parts){
    if(alpha>.99)continue
    const ctr=add(mul(sub(tr(pos),origin),scale),[T/2,T/2,0])
    const rad=Math.max(...s)*.8*scale
    const vec=R.map((vec,i)=>mul(tr(vec),2/(s[i]*scale)))
    const [x,y,z]=vec
    const x0=Math.max(0,Math.floor(ctr[0]-rad)),x1=Math.min(T,Math.ceil(ctr[0]+rad))
    const y0=Math.max(0,Math.floor(ctr[1]-rad)),y1=Math.min(T,Math.ceil(ctr[1]+rad))
    const ball=shape==="Ball",drum=shape==="Cylinder",wedge=shape==="Wedge"
    const A=(drum?0:x[2]*x[2])+y[2]*y[2]+z[2]*z[2]
    for(let j=y0;j<y1;j++) for(let i=x0;i<x1;i++) {
       const dx=i-ctr[0],dy=j-ctr[1]
       const a=dx*x[0]+dy*x[1],b=dx*y[0]+dy*y[1],c=dx*z[0]+dy*z[1]
       let f,t,n
       if(ball||drum){
         const B=(drum?0:a*x[2])+b*y[2]+c*z[2]
         const D=B*B-A*((drum?0:a*a)+b*b+c*c-1)
         if(D<0)continue
         f=(-B+Math.sqrt(D))/A
         if(drum && Math.abs(a+x[2]*f)>1) {
             const side=Math.sign(x[2])
             f=(side-a)/x[2]
             if((b+y[2]*f)**2+(c+z[2]*f)**2>1)continue
             n=mul(R[0],side)
         }
       }else{
          f=1e5
          for(const [p,q,r] of [[a,x[2],R[0]],[b,y[2],R[1]],[c,z[2],R[2]]]){
              const v=(Math.sign(q)-p)/q
              if(v<f){f=v;n=mul(r,Math.sign(q))}
          }
          if(wedge && b+y[2]*f>c+z[2]*f){
            f=(c-b)/(y[2]-z[2])
            n=unit(sub(mul(R[1],s[2]),mul(R[2],s[1])))
          }
          if(Math.max(Math.abs(a+x[2]*f),Math.abs(b+y[2]*f),Math.abs(c+z[2]*f))>1.0001)continue
       }
       const p=(j+sy)*W+(i+sx)
       t=ctr[2]+f
       if(!Number.isFinite(t)||t<=depth[p])continue
       depth[p]=t
       if(!n) n=unit(add(add(mul(R[0],(drum?0:(a+x[2]*f))/s[0]),mul(R[1],(b+y[2]*f)/s[1])),mul(R[2],(c+z[2]*f)/s[2])))
       const diff=.76+.322*Math.max(-.5,dot(n,light))+.056*dot(n,eye)
       const spec=15*Math.pow(Math.max(0,dot(n,half)),21)
       for(let ch=0;ch<3;ch++)buf[p*3+ch]=Math.min(255,col[ch]*diff+spec)
    }
  }
  for(let y=8;y<T-8;y++)for(let x=8;x<T-8;x++){
     const p=(sy+y)*W+sx+x
     let sum=0
     for(const d of [-5,5,-5*W,5*W,-4*W+4,4*W+4,-4*W-4,4*W-4]) if(depth[p+d]>depth[p]+19)sum++
     if(sum>0)for(let ch=0;ch<3;ch++){
        const a=depth[p]<-1e3?.89:Math.min(.41,sum*.113)
        buf[p*3+ch]=buf[p*3+ch]*(1-a)+[37,58,35][ch]*a
     }
  }
}

function png(){
  const out=Buffer.alloc((W/K*3+1)*H/K)
  let i=0
  for(let y=0;y<H;y+=K){
    out[i++]=0
    for(let x=0;x<W;x+=K)for(let c=0;c<3;c++){
       let sum=0
       for(let u=0;u<K;u++)for(let v=0;v<K;v++)sum+=buf[((y+v)*W+x+u)*3+c]
       out[i++]=Math.round(sum/K/K)
    }
  }
  const num=v=>{const b=Buffer.alloc(4);b.writeUInt32BE(v>>>0);return b}
  function chunk(id,data){
    const b=Buffer.concat([Buffer.from(id),data])
    return Buffer.concat([num(data.length),b,num(zlib.crc32(b))])
  }
  fs.writeFileSync("V74-cast.png",Buffer.concat([Buffer.from("89504e470d0a1a0a","hex"),
    chunk("IHDR",Buffer.concat([num(W/K),num(H/K),Buffer.from([8,2,0,0,0])])),
    chunk("IDAT",zlib.deflateSync(out)),chunk("IEND",Buffer.alloc(0))]))
}
;(async()=>{
 const lua=await new LuaFactory().createEngine()
 const result=await lua.doString(prep+fs.readFileSync('src/GardenCast.luau','utf8')+'\n'+post)
 lua.global.close()
 const ids={}
 for(const l of result.split('\n')){
    const [id,name,shape,...rest]=l.split(',')
    const a=rest.map(Number)
    ;(ids[id]??=[]).push({name,shape,alpha:a[0],col:a.slice(1,4),s:a.slice(4,7),pos:a.slice(7,10),R:[a.slice(10,13),a.slice(13,16),a.slice(16,19)]})
 }
 for(const [index,[id,parts]] of Object.entries(ids).entries()){
    preview(parts,index)
    const elements=parts.map(({name,shape,alpha,col,s,pos,R},i)=>{
       const axes=a=>['X','Y','Z'].map((k,j)=>'<'+k+'>'+a[j]+'</'+k+'>').join('')
       const rot=R.flatMap((_,j)=>R.map((a,k)=>'<R'+j+k+'>'+a[j]+'</R'+j+k+'>')).join('')
       const type=shape==='Wedge'?'WedgePart':'Part'
       const color=col.reduce((v,i)=>v*256+Math.round(i),255)
       const prop=type==='Part'?'<token name="shape">'+({Block:1,Ball:0,Cylinder:2})[shape]+'</token>':''
       return '<Item class="'+type+'" referent="P'+i+'"><Properties><string name="Name">'+name+'</string><bool name="Anchored">true</bool><bool name="CastShadow">false</bool><bool name="CanCollide">false</bool><bool name="CanTouch">false</bool><bool name="CanQuery">false</bool><Color3uint8 name="Color3uint8">'+color+'</Color3uint8><token name="Material">272</token><float name="Transparency">'+alpha+'</float>'+prop+'<Vector3 name="size">'+axes(s)+'</Vector3><CoordinateFrame name="CFrame">'+axes(pos)+rot+'</CoordinateFrame></Properties></Item>'
    })
    const xml='<roblox version="4"><Item class="Model" referent="M1"><Properties><string name="Name">'+id+'</string><Ref name="PrimaryPart">P0</Ref></Properties>'+elements.join('')+'</Item></roblox>'
    fs.writeFileSync('PlantDuel-V74-'+id+'.rbxmx',xml)
    console.log(id,parts.length)
 }
 png()
})().catch(e=>{console.error(e);process.exitCode=1})
