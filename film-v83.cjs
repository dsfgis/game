// Staged close view of a stationary sparring drill and the presentation camera.
// Reconstruct Studio's sampled poses from the original vertex-coloured geometry.
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const fs=require('node:fs'),cp=require('node:child_process'),assert=require('node:assert/strict')
const ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
const wallTest=process.argv.includes('--v96')
const current=wallTest||process.argv.includes('--v95')
const version=wallTest?96:current?95:83
const folder='.v'+version+'-tools'
fs.mkdirSync(folder,{recursive:true})
const fps=60
const text=p=>fs.readFileSync(p,'utf8')
const source=current?require('./models-v88.cjs').placeSource(version):name=>text('src/'+name+'.luau')
const luaSrc='local skin=(function()\n'+source('GardenSkin')+'\nend)()\n'+`
local out={}
local lists={skin.build("Torch",${current}),skin.build("Husk",${current}),skin.dragonFX()}
if ${current} then
    local spray=(function()
    ${source('SprayShapes')}
    end)()
    local points,faces=spray.build("Leaf")
    for _,p in ipairs(points) do p[4]=0xffffff end
    lists[#lists+1]={{name="LawnBlade",points=points,faces=faces}}
end
for _,list in ipairs(lists) do
for _,m in ipairs(list) do
  local k=m.name
  local points,faces={},{}
  for _,v in ipairs(m.points) do points[#points+1]="["..table.concat(v,",").."]" end
  for _,f in ipairs(m.faces) do faces[#faces+1]=string.format("[%d,%d,%d]",f[1]-1,f[2]-1,f[3]-1) end
  out[#out+1]='"'..k..'":{"v":['..table.concat(points,",")..'],"f":['..table.concat(faces,",")..']}'
end
end
return "{"..table.concat(out,",").."}"`
const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
const unit=p=>{let l=Math.hypot(...p)||1;return p.map(x=>x/l)}
const diff=(u,v)=>v.slice(0,3).map((x,i)=>u[i]-x)
const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]
function finishMesh(m) {
    const {v,f}=m
    if(v[0].length===4){
        for(const p of v)p.push(0,0,0)
        for(const [a,b,c] of f){
            const normal=cross(diff(v[b],v[a]),diff(v[c],v[a]))
            for(const i of [a,b,c])for(let j=0;j<3;j++)v[i][4+j]+=normal[j]
        }
    }
    const bounds=[0,1,2].map(i=>{const a=v.map(p=>p[i]);return [Math.min(...a),Math.max(...a)]})
    for(const p of v){
        for(let j=0;j<3;j++)p[j]=(p[j]-bounds[j][0])/(bounds[j][1]-bounds[j][0])-.5
    }
    for (const p of v) {
        // Compensate for the normalization from authored studs to unit bounds.
        for (let i=0;i<3;i++) p[4+i]*=bounds[i][1]-bounds[i][0]
    }
}
function oval(){
    let v=[],f=[],N=16
    for(let j=0;j<=10;j++)for(let i=0;i<N;i++){
        const a=i*2*Math.PI/N,b=(j-5)*Math.PI/10
        let n=[Math.cos(a)*Math.cos(b),Math.sin(b),Math.sin(a)*Math.cos(b)]
        v.push([...n.map(x=>x*.5),0xffffff,...n])
        const k=j*N+i,l=j*N+(i+1)%N
        if(j<10)f.push([k,k+N,l],[l,k+N,l+N])
    }
    return {v,f}
}
const samples=[],track=[]
const recording='studio-drake.v'+version+'.log'
for(const l of text(recording).split(/\r?\n/)){
    if(l.startsWith('S83 ')){let [,id,t,gain,pitch]=l.split(' ');track.push([id,+t,+gain,+pitch])}
    if(!/^[CG]83 \d+ /.test(l))continue
    const j=l.indexOf(' ',4), i=+l.slice(4,j)
    const s=samples[i]??={calls:[]}
    if(l[0]==='C'){let [count,...cam]=l.slice(j+1).split(' ').map(Number);s.cam=cam;s.count=count;continue}
    for(const row of l.slice(j+1).split(';')){
        let [key,hex,...cols]=row.split(' ')
        const [a,sx,sy,sz,x,y,z,r0,r1,r2,r3,r4,r5,r6,r7,r8]=cols.map(Number)
        const m=[r0*sx,r1*sy,r2*sz,x,r3*sx,r4*sy,r5*sz,y,r6*sx,r7*sy,r8*sz,z]
        let tint=parseInt(hex,16)
        s.calls.push([key,m,a,1,(tint>>16)/255,(tint>>8&255)/255,(tint&255)/255])
    }
}
const sat=x=>Math.min(1,Math.max(0,x))
const ease=t=>sat(t)**2*(3-2*sat(t))
const meadow=text('.v76-tools/meadow.txt')
const palette=meadow.slice(0,-896*640).match(/.{6}/g).map(c=>parseInt(c,16))
const grass=new Uint8Array(896*640*3)
for(let i=0;i<896*640;i++){
    const c=palette[meadow.charCodeAt(meadow.length-896*640+i)-42]
    assert.ok(c)
    grass.set([c>>16,c>>8&255,c&255],i*3)
}
const selected=process.argv.slice(2).find(x=>/^\d+$/.test(x))
const preview=selected!==undefined
const W=preview?864:1600,H=W*9/16,N=W*H
const depth=new Float32Array(N), rgb=Buffer.alloc(N*3),outline=new Uint8Array(N)
const light=[.105,.821,.551]
function frame(templates,sample){
  const {cam,calls,count}=sample
  assert.equal(calls.length,count)
  const [cx,cy,cz,dist,ex,ey,ez,ax,ay,az,bx,by,bz,exit]=cam
  const eye=unit([ex,ey,ez]), right=unit([ez,0,-ex]),up=cross(eye,right)
  const lens=H*.5/Math.tan(Math.PI*.1)
  const cameraY=cy+dist*ey
  // Shoot a ray to the lawn, with warm atmospheric falloff behind the stage.
  for(let row=0;row<H;row++){
    const h=(H*.5-row)/lens
    const slope=ey-h*up[1]
    const ray=cameraY/Math.max(.01,slope)
    const ox=cx+dist*ex+(up[0]*h-ex)*ray
    const oz=cz+dist*ez+(up[2]*h-ez)*ray
    const fog=ease((ray-dist-3)/29)
    const haze=[115+fog*37,174+fog*46,69+fog*168]
    const c0=1.014-.033*row/H
    for(let col=0;col<W;col++){
      const dx=(col-W*.5)*ray/lens
      const x=ox+right[0]*dx,z=oz+right[2]*dx
      const u=(x*29+450+896*1000)%896,v=(z*29+320+640*1000)%640
      const a=u|0,b=v|0,f=u-a,g=v-b
      const w0=(b*896+a)*3,w1=(b*896+(a+1)%896)*3
      const x0=x-ax+.2, x1=x-bx-.2
      const da=x0*x0*.53+(z-az)**2*.98,db=x1*x1*.61+(z-bz)**2*.92
      const shade=(da<15?.55*Math.exp(-da-.35*ay):0)+(db<15?.49*Math.exp(-db-.36*by)*(1-exit):0)
      const k=c0*(1-fog)*(1-shade+.029*Math.cos(x*.69+z*.522))
      const p=(row*W+col)*3
      // Match the right-hand ivory keyline, coral stripe and limestone walkway
      // of the drill. Only the sampled practice view reaches the boundary.
      if(wallTest && x>224/15-.087){
         const edge=x-224/15
         const color=edge<.085?0xf3e6ad:edge<.213?0x478248:edge<.317?0x907451:
           edge<.426?0x718452:Math.abs(edge-.74)<.26&&Math.abs(z)<4.2?0xed7753:
           Math.abs(z)>4.2&&edge<.91?0xd8cfb7:0xe4dcc6
         const shadeEdge=1-.17*Math.exp(-15*Math.abs(edge-.3))
         for(let c=0;c<3;c++)rgb[p+c]=((color>>(16-8*c))&255)*shadeEdge*k+haze[c]*fog
         continue
      }
      for(let ch=0;ch<3;ch++){
         const i=w0+ch,j=w1+ch
         const g0=grass[i]*(1-f)+grass[j]*f
         const g1=grass[(i+2688)%grass.length]*(1-f)+grass[(j+2688)%grass.length]*f
         rgb[p+ch]=Math.min(255,((1-g)*g0+g*g1)*k+haze[ch]*fog)
      }
    }
  }
  depth.fill(-1000);outline.fill(0)
  function draw([id,m,alpha,shade,r,g,b]){
    if(alpha>.997)return
    const {v:verts,f:faces}=templates[id]
    const ux=m[0],uy=m[4],uz=m[8],vx=m[1],vy=m[5],vz=m[9],wx=m[2],wy=m[6],wz=m[10]
    const x0=m[3]-cx,y0=m[7]-cy,z0=m[11]-cz
    const spec=id==='Oval' && r>.87 && g<.6 && b<.65
    const edge=!spec && alpha<.08
    const arr=new Float32Array(6*verts.length)
    let pos=0
    for(const p of verts){
        const x=p[0]*ux+p[1]*vx+p[2]*wx+x0,y=p[0]*uy+p[1]*vy+p[2]*wy+y0,z=p[0]*uz+p[1]*vz+p[2]*wz+z0
        const zview=x*eye[0]+y*eye[1]+z*eye[2], f=lens/Math.max(1,dist-zview)
        arr[pos++]=W*.5+(x*right[0]+z*right[2])*f
        arr[pos++]=H*.5-(x*up[0]+y*up[1]+z*up[2])*f
        arr[pos++]=zview
        const lx=p[4]/(ux*ux+uy*uy+uz*uz),ly=p[5]/(vx*vx+vy*vy+vz*vz),lz=p[6]/(wx*wx+wy*wy+wz*wz)
        const nx=lx*ux+ly*vx+lz*wx,ny=lx*uy+ly*vy+lz*wy,nz=lx*uz+ly*vz+lz*wz
        const q=Math.sqrt(nx*nx+ny*ny+nz*nz)||1
        const d=(nx*light[0]+ny*light[1]+nz*light[2])/q
        const facing=(nx*eye[0]+ny*eye[1]+nz*eye[2])/q
        const shine=spec?13:9*Math.pow(sat((d+facing)*.531),22)
        const l=shade*(spec?1.056:.85+.249*Math.max(-.51,d)+.034*facing),c=p[3]
        arr[pos++]=Math.min(255,(c>>16)*l*r+shine)
        arr[pos++]=Math.min(255,(c>>8&255)*l*g+shine)
        arr[pos++]=Math.min(255,(c&255)*l*b+shine)
    }
    for(const f of faces){
        const i=f[0]*6,j=f[1]*6,k=f[2]*6,ax=arr[i],ay=arr[i+1]
        const dx=arr[j]-ax,dy=arr[j+1]-ay,ex=arr[k]-ax,ey=arr[k+1]-ay,det=dx*ey-dy*ex
        if(det>=-1e-7)continue
        const xa=Math.max(0,Math.ceil(Math.min(ax,arr[j],arr[k]))), xb=Math.min(W-1,Math.max(ax,arr[j],arr[k]))
        const ya=Math.max(0,Math.ceil(Math.min(ay,arr[j+1],arr[k+1]))), yb=Math.min(H-1,Math.max(ay,arr[j+1],arr[k+1]))
        for(let y=ya;y<=yb;y++)for(let x=xa;x<=xb;x++){
            const u=((x-ax)*ey-(y-ay)*ex)/det,v=((y-ay)*dx-(x-ax)*dy)/det,w=1-u-v
            if(u<0||v<0||w<0)continue
            const pi=y*W+x,d=w*arr[i+2]+u*arr[j+2]+v*arr[k+2]
            if(d<depth[pi])continue
            if(alpha<.1){depth[pi]=d;outline[pi]=edge?1:0}
            for(let ch=0;ch<3;ch++){
                const c=w*arr[i+3+ch]+u*arr[j+3+ch]+v*arr[k+3+ch],addr=pi*3+ch
                rgb[addr]=(1-alpha)*c+alpha*rgb[addr]
            }
        }
    }
  }
  for(const d of calls)if(d[2]<.1)draw(d)
  const jump=preview?1:2
  for(let i=W*jump;i<N-W*jump;i++){
    if(i%W<jump||i%W>=W-jump)continue
    let count=0
    for(const d of [-jump,jump,-W*jump,W*jump])if(outline[i+d]&&depth[i+d]>depth[i]+.17)count++
    if(count){
      const p=i*3, a=depth[i]<-900?.732:.112*count
      for(let j=0;j<3;j++)rgb[p+j]=rgb[p+j]*(1-a)+(j===1?48:29)*a
    }
  }
  for(const d of calls)if(d[2]>=.1)draw(d)
  return rgb
}
;(async()=>{
   const lua=await new LuaFactory().createEngine()
   const templates=JSON.parse(await lua.doString(luaSrc))
   lua.global.close()
   for(const m of Object.values(templates))finishMesh(m)
   templates.Oval=oval()
   const n=preview?1:samples.length
   if(!preview){
     assert.equal(n,wallTest?600:540)
     if(current){
       assert.ok(fs.statSync(recording).mtimeMs>=fs.statSync('PlantDuel-V'+version+'-Practice.rbxlx').mtimeMs,'Re-record practice court')
       assert.match(text(recording),/^DrakeCheck PASS/m)
       const hits=track.filter(([name])=>name==='popTorch')
       assert.equal(hits.length,5)
       for(const [i,entry] of hits.entries()){
         if(i)assert.ok(entry[3]>hits[i-1][3],'charge tone')
         assert.ok(track.some(([name,t])=>name==='hit' && t-entry[1]>=.036 && t-entry[1]<.06),'contact sound')
       }
     }
   }
   const args=['-hide_banner','-v','error','-y','-f','rawvideo','-pixel_format','rgb24','-s',W+'x'+H,'-framerate',String(fps),'-i','-']
   if(preview)args.push('-frames:v','1',folder+'/stage'+selected+'.png')
   else {
     if(wallTest){
       assert.equal(track.filter(([name])=>name==='clash').length,1)
       assert.equal(track.filter(([name])=>name==='wallNut').length,1)
     }else assert.equal(track.length,current?37:32)
     const mix=new Float64Array(48000*n/fps)
     for(let [name,at,gain,pitch] of track){
         const clip=fs.readFileSync((name.endsWith('Torch')?'Audio-V78/':'Audio-V41/')+name+'.wav')
         pitch*=clip.readUInt32LE(24)/48000
         gain*=name.endsWith("Torch")?.88:({hit:1.38,burn:.46,clash:.97,wallNut:.66})[name]||1
         const samples=(clip.length-44)/2
         for(let n=0;n*pitch<samples-1;n++){
             const p=Math.round(48000*at)+n,i=Math.floor(n*pitch),f=n*pitch-i
             if(p<mix.length)mix[p]+=gain*((1-f)*clip.readInt16LE(44+2*i)+f*clip.readInt16LE(46+2*i))/32768
         }
     }
     const raw=Buffer.alloc(2*mix.length)
     mix.forEach((v,i)=>raw.writeInt16LE(Math.round(29200*Math.tanh(v*1.25)),2*i))
     fs.writeFileSync(folder+'/drake.pcm',raw)
     args.push('-f','s16le','-ar','48000','-ac','1','-i',folder+'/drake.pcm',
     '-vf','scale=1280:720:flags=lanczos','-c:v','libx264','-crf','16','-preset','veryfast','-pix_fmt','yuv420p','-c:a','aac','-b:a','160k','-movflags','+faststart','V'+version+'-Dragonfall.mp4')
   }
   const child=cp.spawn(ff,args,{stdio:['pipe','ignore','inherit'],windowsHide:true})
   const ended=new Promise(resolve=>child.once('exit',resolve))
   try {for(let i=0;i<n;i++){
       const buf=frame(templates,samples[preview?Number(selected):i])
       await new Promise((ok,fail)=>child.stdin.write(buf,e=>e?fail(e):ok()))
   }
   } finally {child.stdin.end()}
   assert.equal(await ended,0)
   console.log('PASS 3D review rendered from '+Object.keys(templates).length+' indexed joint and effect meshes')
})().catch(e=>{console.error(e);process.exitCode=1})
