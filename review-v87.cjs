// Same-scale mesh inspection. Read vertex colours and normals from both shipped
// places. Use the court camera angle with an orthographic lens and studio light.
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const fs=require('node:fs'),cp=require('node:child_process'),assert=require('node:assert/strict')
const ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
async function mesh(lua,version){
  const place=fs.readFileSync('PlantDuel-Highlands-V'+version+'.rbxlx','utf8')
  const skin=version===87 && process.argv.includes("--trial")?fs.readFileSync("src/GardenSkin.luau","utf8"):place.split('<string name="Name">GardenSkin</string>')[1].match(/<ProtectedString name="Source">([\s\S]*?)<\/ProtectedString>/)[1]
      .replaceAll('&lt;','<').replaceAll('&gt;','>').replaceAll('&quot;','"').replaceAll('&apos;',"'").replaceAll('&amp;','&')
  const raw=await lua.doString('local S=(function()\n'+skin+'\nend)()\n'+`
    for _,batch in ipairs(S.coconutFX()) do
      if batch.name=="RindChip" then
        local pts,faces={},{}
        for i,p in ipairs(batch.points) do pts[i]="["..table.concat(p,",").."]" end
        for i,f in ipairs(batch.faces) do faces[i]=string.format("[%d,%d,%d]",f[1]-1,f[2]-1,f[3]-1) end
        return "[["..table.concat(pts,",").."],["..table.concat(faces,",").."]]"
      end
    end`)
  const [v,f]=JSON.parse(raw),k=version===86?1.53:1
  const center=[0,1,2].map(i=>{const axis=v.map(p=>p[i]);return (Math.min(...axis)+Math.max(...axis))/2})
  for(const p of v) for(let i=0;i<3;i++)p[i]=(p[i]-center[i])*k
  let volume=0
  for(const [i,j,l] of f)volume+=dot(v[i],cross(v[j],v[l]))/6
  console.log('V'+version,'triangles',f.length,'volume',volume.toFixed(6))
  return {v,f,volume}
}
const {sin,cos,PI,exp,min,max}=Math
const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]
const unit=a=>{const d=Math.hypot(...a)||1;return a.map(c=>c/d)}
const ry=([x,y,z],a)=>[cos(a)*x+sin(a)*z,y,cos(a)*z-sin(a)*x]
const rz=([x,y,z],a)=>[cos(a)*x-sin(a)*y,cos(a)*y+sin(a)*x,z]
const plus=(a,b)=>a.map((x,i)=>x+b[i])
const yaw=.49
const old=p=>ry(ry(rz(p,-.43),PI*.5),yaw),now=p=>ry(rz(p,-.36),yaw)
const eye=unit([0,.726,.69]),up=cross(eye,[1,0,0]),key=unit([-.51,.84,.26])
const half=unit(plus(eye,key))
const S=3,W=S*1120,H=S*468,N=W*H,scale=425*S
const color=Buffer.alloc(N*3),depth=new Float32Array(N).fill(-10)
for(let j=0;j<H;j++)for(let i=0;i<W;i++){
  const a=i>=W/2,x=(i-W*(a?.75:.25))/scale,y=(j-H*.445)/scale
  const soft=exp(-3*(x*x+y*y)),contact=exp(-((x-.022)**2/(a?.052:.027)+(y-.342)**2/.0019))
  const ambient=exp(-((x-.04)**2/.13+(y-.342)**2/.014))
  const t=1-.055*(1-soft)-.165*contact-.08*ambient
  const addr=3*(j*W+i)
  for(let c=0;c<3;c++)color[addr+c]=[245,247,231][c]*t
}
function draw({v,f},x0,transform,shift=[0,0,0]){
  const pts=v.map(p=>{
    const n=transform(p.slice(4)),q=plus(transform(p),shift)
    const rgb=[p[3]>>16,p[3]>>8&255,p[3]&255]
    const level=.67+.41*max(0,dot(n,key))+.035*dot(n,eye)
    const shine=24*max(0,dot(n,half))**24
    return [W*x0+q[0]*scale,H*.445-dot(q,up)*scale,dot(q,eye),...rgb.map(c=>min(255,c*level+shine))]
  })
  for(const [i,j,k] of f){
    const a=pts[i],b=pts[j],c=pts[k]
    const dx=b[0]-a[0],dy=b[1]-a[1],ex=c[0]-a[0],ey=c[1]-a[1],den=dx*ey-dy*ex
    if(Math.abs(den)<1e-7)continue
    const xl=Math.ceil(min(a[0],b[0],c[0])),xh=max(a[0],b[0],c[0])
    const yl=Math.ceil(min(a[1],b[1],c[1])),yh=max(a[1],b[1],c[1])
    for(let y=yl;y<=yh;y++)for(let x=xl;x<=xh;x++){
      const u=((x-a[0])*ey-(y-a[1])*ex)/den,t=((y-a[1])*dx-(x-a[0])*dy)/den,s=1-u-t
      if(u<0||t<0||s<0)continue
      const index=y*W+x,z=s*a[2]+u*b[2]+t*c[2]
      if(depth[index]>z)continue
      depth[index]=z
      for(let ch=0;ch<3;ch++)color[3*index+ch]=s*a[3+ch]+u*b[3+ch]+t*c[3+ch]
    }
  }
}
function legacyMarker(){
  const v=[],f=[],m=64,h=24
  const [x,y,z]=[.2835,.0705,.198]
  for(let i=0;i<=h;i++)for(let j=0;j<m;j++){
    const a=j*PI*2/m,t=PI*i/h
    const p=-cos(t),r=sin(t)
    const normal=unit([p/x,r*sin(a)/y,r*cos(a)/z])
    v.push([x*p,y*r*sin(a),z*r*cos(a),0x4addcc,...normal])
    const b=i*m+j,c=i*m+(j+1)%m
    if(i<h)f.push([b,b+m,c+m],[b,c+m,c])
  }
  return {v,f}
}
;(async()=>{
  const lua=await new LuaFactory().createEngine()
  const prev=await mesh(lua,86),current=await mesh(lua,87)
  lua.global.close()
  assert.ok(current.volume/prev.volume>1.49)
  draw(prev,.25,old)
  draw(legacyMarker(),.25,p=>ry(p,yaw+PI*.5),ry([-.078,-.065,0],yaw))
  draw(current,.75,now)
  const text=(n,x)=>"drawtext=fontfile='C\\:/Windows/Fonts/arialbd.ttf':text='V"+n+"':fontsize=23:fontcolor=0x324936:x="+x+"-text_w/2:y=399"
  cp.execFileSync(ff,['-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',W+'x'+H,'-i','pipe:0','-vf',
    ['scale=1120:468:flags=lanczos',text(86,280),text(87,840)].join(','),'-frames:v','1','V87-Shards.png'],{input:color})
})().catch(e=>{console.error(e);process.exitCode=1})
