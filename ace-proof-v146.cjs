// Project the Studio strike samples with the game's material atlas and suit meshes.
// Run after studio-deals-v146.spec.luau. Pass --cross for the paired sequence.
const fs=require('node:fs'), zlib=require('node:zlib')
const {lua,lauxlib:l,lualib,to_luastring:str,to_jsstring:js}=require('./.v99-tools/node_modules/fengari')
const L=l.luaL_newstate()
lualib.luaL_openlibs(L)
function read(name,start,end) {
  const source=fs.readFileSync(__dirname+'/src/'+name+'.luau','utf8')
  const i=source.indexOf(start), j=source.indexOf(end,i)
  if (i<0||j<i) throw Error('changed source '+name)
  return source.slice(i,j)
}
const code=`
local Art={}
local pi,sin,cos=math.pi,math.sin,math.cos
math.clamp=function(n,a,b) return math.max(a,math.min(b,n)) end
local function V(x,y,z) return {X=x,Y=y,Z=z} end
local transform={}
local function C(x,y,z,a,b,c)
    return setmetatable({X=x or 0,Y=y or 0,Z=z or 0,a=a or 1,b=b or 1,c=c or 1,ZVector=V(0,0,c or 1)},transform)
end
function transform.__mul(p,q)
    local x,y,z=p.X+p.a*q.X,p.Y+p.b*q.Y,p.Z+p.c*q.Z
    if q.a then return C(x,y,z,p.a*q.a,p.b*q.b,p.c*q.c) end
    return V(x,y,z)
end
local function A(x,y,z)
    assert(x==0 and (y==0 or y==pi) and (z==0 or z==pi))
    return C(0,0,0,cos(y)*cos(z),cos(z),cos(y))
end
local color={}
color.__index=color
local function rgb(r,g,b) return setmetatable({R=r/255,G=g/255,B=b/255},color) end
function color:Lerp(q,t)
    return rgb((self.R+(q.R-self.R)*t)*255,(self.G+(q.G-self.G)*t)*255,(self.B+(q.B-self.B)*t)*255)
end
local Color3={fromRGB=rgb,fromHex=function(h)
    return rgb(tonumber(h:sub(1,2),16),tonumber(h:sub(3,4),16),tonumber(h:sub(5,6),16))
end}
${read('AceCards','local Cards={','local kits=')}
${read('AceArt','function Art.batch','function Art.bake')}
function Art.bake(batch) return batch end
${read('AceArt','local white=','local function pen(b')}
${read('AceArt','local function fragment(k)','function Art.fragment')}
local out={}
for _,set in ipairs({royal,pearl}) do
    for _,id in ipairs(order) do
        local k=set.styles[id]
        local badge=Art.batch()
        drawBadge(badge,id,C(),1,k.pip,k.light)
        for _,b in ipairs({badge,fragment(k)}) do
            local pt,faces={},{}
            for i,v in ipairs(b.points) do pt[i]=string.format("[%.6f,%.6f,%.6f,%d]",v[1],v[2],v[3],v[4]) end
            for i,t in ipairs(b.faces) do faces[i]="["..table.concat(t,",").."]" end
            out[#out+1]="[["..table.concat(pt,",").."],["..table.concat(faces,",").."]]"
        end
    end
end
return "["..table.concat(out,",").."]"
`
if(l.luaL_dostring(L,str(code)))throw Error(js(lua.lua_tostring(L,-1)))
const icons=JSON.parse(js(lua.lua_tostring(L,-1)))
const pair=process.argv.includes('--cross')
const shots=Array.from({length:8},()=>({}))
const trace=fs.readFileSync(__dirname+'/studio-deals.v146.log','utf8')
for(const row of trace.split(/\r?\n/)){
  const m=row.match(/^BLADE146\s+([23])\s+([1-4])\s+([0-4])\s+(\w+)\s+(.+)$/)
  if(m&&pair===!!Number(m[3])){
    const i=4*(m[1]-2)+Number(m[pair?3:2])-1
    shots[i][m[4]]=JSON.parse(m[5])
    shots[i].index=4*(m[1]-2)+Number(m[2])-1
  }
}
if(shots.some(s=>!s.clock))throw Error('Need Studio strike samples')
{
  const silk=code.slice(0,code.indexOf('function Art.batch'))+`
local abs,exp,min,max=math.abs,math.exp,math.min,math.max
local L={}
local function pair(a,b) return {a,b} end
local Vector2={new=pair,zero=pair(0,0)}
local UDim2={fromScale=pair}
local Instance={new=function() return {} end}
local game={GetService=function()
    return {CreateEditableImage=function() return {WritePixelsBuffer=function() end} end}
end}
local task={defer=function(f) f() end}
local Content={fromObject=function(o) return o end}
local buffer={create=function() return {} end}
local alpha={}
function buffer.writeu32(_,offset,value)
    alpha[1+offset//4]=string.char(math.floor(value/16777216)%256)
end
function Color3.new(r,g,b) return rgb(r*255,g*255,b*255) end
function Art.part() return {} end
${read('AceLight','local silkImage','-- One cubic per quarter-turn')}
return W..","..H,table.concat(alpha)
`
  if(l.luaL_dostring(L,str(silk))) throw Error(js(lua.lua_tostring(L,-1)))
  const data=js(lua.lua_tostring(L,-2)).split(',').map(Number)
  const [sx,sy]=data.splice(0,2), mask=lua.lua_tolstring(L,-1)
  if (mask.length!==sx*sy*4) throw Error('incomplete silk atlas')
  const W=1440,H=488,aa=3,w=W*aa,h=H*aa
  const img=Buffer.alloc(w*h*3)
  const cellW=w/4,cellH=h/2,px=aa*(pair?34:41)
  const rgb=s=>[0,2,4].map(i=>parseInt(s.slice(i,i+2),16))
  function blend(idx,c,d) {
    for(let k=0;k<3;k++)img[idx+k]=Math.round(img[idx+k]+(c[k]-img[idx+k])*Math.min(1,d))
  }
  for(let shot=0;shot<8;shot++){
    const m=shots[shot]
    const shift=pair?0:Math.round(.91*px)
    const cx=(shot%4+.5)*cellW,cy=(Math.floor(shot/4)+.5)*cellH
    const idx=(x,y)=>3*((cy+y)*w+cx+x)
    for(let j=-cellH/2;j<cellH/2;j++)for(let i=-cellW/2;i<cellW/2;i++){
      const k=idx(i,j),r=(i*i+j*j)/(px*px),v=Math.exp(-r*.083)
      img[k]=11+(shot<4?9:20)*v
      img[k+1]=13+(shot<4?10:8)*v
      img[k+2]=26+(shot<4?29:17)*v
    }
    function dot([x,y,z],colour,r,a,star){
      if(a<=0)return
      const c=rgb(colour)
      const radius=r*px,ox=x*px*.001-shift,oy=-y*px*.001,reach=radius*4.1
      for(let i=Math.max(-cellW/2,Math.floor(ox-reach));i<Math.min(cellW/2,ox+reach);i++)
      for(let j=Math.max(-cellH/2,Math.floor(oy-reach));j<Math.min(cellH/2,oy+reach);j++){
        const u=(i-ox)/radius,v=(j-oy)/radius
        const d=u*u+v*v
        const sp=Math.pow(Math.max(0,1-(Math.sqrt(Math.abs(u))+Math.sqrt(Math.abs(v)))/1.77),2)
        const l=star?2*sp:Math.min(1,Math.max(0,(1-d)*8))
        blend(idx(i,j),c,a*Math.min(1,l+.4*Math.exp(-.26*d)))
        blend(idx(i,j),[255,255,255],a*(star?sp:Math.max(0,1-d*3.8))*.92)
      }
    }
    for(const key in m)if(key.endsWith("Points"))for(const p of m[key])p[0]-=shift*1000/px
    const passes=['soft','line','wire']
    for(const pass of passes)for(const id of Object.keys(m).filter(n=>n.endsWith('Points')).map(n=>n.slice(0,-6))){
      const lines=m[id+pass],pts=m[id+'Points']
      if(!lines||!pts)continue
      const coverage=new Float32Array(cellW*cellH),cmap=new Map()
      for(let n=1;n<pts.length;n++){
        const p=pts[n-1],q=pts[n]
        const place=lines.length*(n-.5)/(pts.length-1),slot=Math.floor(place)
        const [r0,r1,a,col1,col2]=lines[slot]
        if(!a)continue
        const k=place-slot,c=rgb(col1).map((u,i)=>u*(1-k)+rgb(col2)[i]*k)
        const width=(r0*(1-k)+r1*k)*px*.0005
        const ox=p[0]*px*.001,oy=-p[1]*px*.001,tx=q[0]*px*.001,ty=-q[1]*px*.001
        const dx=tx-ox,dy=ty-oy,reach=width*(pass=='soft'?1.37:1.14)+1
        const den=dx*dx+dy*dy
        if(den<.001)continue
        for(let i=Math.max(-cellW/2,Math.floor(Math.min(ox,tx)-reach));i<Math.min(cellW/2,Math.max(ox,tx)+reach);i++)
        for(let j=Math.max(-cellH/2,Math.floor(Math.min(oy,ty)-reach));j<Math.min(cellH/2,Math.max(oy,ty)+reach);j++){
          const t=Math.max(0,Math.min(1,((i-ox)*dx+(j-oy)*dy)/den))
          const dist=Math.hypot(ox+t*dx-i,oy+t*dy-j)
          const f=pass=='soft'?Math.exp(-1.36*dist**2/(width*width+.1)):Math.min(1,Math.max(0,width+.5-dist))
          const d=a*.001*f
          const e=(j+cellH/2)*cellW+i+cellW/2
          if(d>coverage[e]){
            coverage[e]=d
            cmap.set(e,c)
          }
        }
      }
      for(const [e,c] of cmap)blend(idx(e%cellW-cellW/2,Math.floor(e/cellW)-cellH/2),c,coverage[e])
    }
    for(const name in m){
      const v=m[name]
      if(name.startsWith('orb'))dot(v[0],v[1],v[2]/2,v[3],false)
      if(name.startsWith('spark'))dot(v[0],v[1],.149,v[2],true)
    }
    for(let layer=0;layer<5;layer++) {
      if(!m["silk"+(layer+1)])continue
      const [top,xs,ys,rot,gain,r,g,b]=m["silk"+(layer+1)]
      if(gain<=.001) continue
      const cs=Math.cos(rot),sn=Math.sin(rot)
      for(let i=-cellW/2;i<cellW/2;i++)for(let j=-cellH/2;j<cellH/2;j++){
        const dx=i+shift-m.offset[0]*px*.001,dy=j+m.offset[1]*px*.001
        const u=Math.floor((.5+(cs*dx+sn*dy)/xs/px)*sx)
        const v=Math.floor((.5+(cs*dy-sn*dx)/ys/px)*sy)
        if(u<0||u>=sx||v<0||v>=sy)continue
        const d=mask[u+(v+top)*sx]/255*gain
        blend(idx(i,j),[255*r,255*g,255*b],d)
      }
    }
    for(const key in m)if(key.startsWith("chip")||key.startsWith("crystal")){
      const [pos,badge,X,Y,up,gain]=m[key]
      const [pts,faces]=icons[2*m.index+Number(!badge)]
      const ux=(up[0]-pos[0])*.001,uy=(up[1]-pos[1])*.001
      const sw=2*Math.max(...pts.map(v=>Math.abs(v[0]))),sh=2*Math.max(...pts.map(v=>Math.abs(v[1])))
      const v=[null,...pts.map(([x,y,z,c])=>[(pos[0]*.001+x/sw*X*uy+y/sh*Y*ux)*px-shift,
          -(pos[1]*.001-x/sw*X*ux+y/sh*Y*uy)*px,z,c>>16,(c>>8)&255,c&255])]
      for(const f of faces){
        const [a,b,c]=f.map(i=>v[i])
        const x1=b[0]-a[0],x2=c[0]-a[0],y1=b[1]-a[1],y2=c[1]-a[1]
        const det=x1*y2-y1*x2
        if(det>=-1e-10)continue
        const Y=Math.ceil(Math.max(a[1],b[1],c[1])),X=Math.ceil(Math.max(a[0],b[0],c[0]))
        for(let y=Math.floor(Math.min(a[1],b[1],c[1]));y<Y;y++)for(let x=Math.floor(Math.min(a[0],b[0],c[0]));x<X;x++){
          const dx=x+.5-a[0],dy=y+.5-a[1]
          const t=(dx*y2-dy*x2)/det,u=(x1*dy-y1*dx)/det,s=1-t-u
          if(t<0||u<0||s<0)continue
          blend(idx(x,y),[3,4,5].map(k=>a[k]*s+b[k]*t+c[k]*u),gain)
        }
      }
    }
  }
  save(img,aa,W,H,pair?'V146-cross.png':'V146-strike.png')
  console.log('PASS 8 Studio samples with the runtime atlas and suit geometry')
}
function save(img,aa,W,H,name) {
const w=W*aa
const bytes=Buffer.alloc(H*(1+3*W))
for(let y=0;y<H;y++)for(let x=0;x<W;x++)for(let k=0;k<3;k++){
  let sum=0
  for(let j=0;j<aa;j++)for(let i=0;i<aa;i++)sum+=img[3*((y*aa+j)*w+x*aa+i)+k]
  bytes[y*(1+3*W)+1+3*x+k]=Math.round(sum/(aa*aa))
}
function chunk(tag,data) {
  const head=Buffer.alloc(8),end=Buffer.alloc(4)
  head.writeUInt32BE(data.length)
  head.write(tag,4)
  let crc=-1
  for(const octet of [head.subarray(4),data])for(let b of octet){
    crc^=b
    for(let i=0;i<8;i++)crc=(crc>>>1)^((crc&1)?0xedb88320:0)
  }
  end.writeUInt32BE(~crc>>>0)
  return Buffer.concat([head,data,end])
}
const desc=Buffer.alloc(13)
desc.writeUInt32BE(W)
desc.writeUInt32BE(H,4)
desc[8]=8
desc[9]=2
fs.writeFileSync(__dirname+'/'+name,Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',desc),chunk('IDAT',zlib.deflateSync(bytes)),chunk('IEND',Buffer.alloc(0))]))
}
