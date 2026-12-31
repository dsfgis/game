// Rebuild a roster plate from Studio's sampled V85 rigs. This contact sheet
// uses a staged camera and a soft key light. It is not a gameplay screenshot.
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const fs=require('node:fs'),assert=require('node:assert/strict')
const {save,decode}=require('./meadow-v85.cjs')
const read=n=>fs.readFileSync(n,'utf8').replace(/\r/g,'')
// Versioned runs read the exact published local modules, so a later
// working copy cannot silently change the "before" side of a review.
const spiralReview=process.argv.find(arg=>/^--(?:spiral1(?:1[6789]|2[01])|victory122)$/.test(arg))
const four=spiralReview||process.argv.find(arg=>/^--(?:(serpent|rain|squad|drones)115|(serpent|rain)121|guard123)$/.test(arg))
const stormReview=process.argv.includes('--rain107')||four==='--rain115'||four==='--rain121'
const rainReview=stormReview||process.argv.includes('--rain106')
const orbitReview=process.argv.includes('--serpent114')||four==='--serpent115'||four==='--serpent121'
const spreadReview=orbitReview||process.argv.includes('--serpent113')
const pursuitReview=spreadReview||process.argv.includes('--serpent112')
const fireReview=pursuitReview||process.argv.includes('--serpent109')
const torchReview=process.argv.find(a=>/^--torch15[0-8]$/.test(a))||false
const serpentReview=!!torchReview||fireReview||process.argv.includes('--serpent108')
const squadReview=!!four||serpentReview||rainReview||process.argv.some(x=>['--squad','--squad100','--squad101','--drones102','--drones103','--drones104','--drones105'].includes(x))
const version=torchReview?Number(torchReview.slice(-3)):spiralReview?Number(spiralReview.slice(-3)):four?Number(four.slice(-3)):orbitReview?114:spreadReview?113:pursuitReview?112:fireReview?109:serpentReview?108:stormReview?107:rainReview?106:process.argv.includes('--drones105')?105:process.argv.includes('--drones104')?104:process.argv.includes('--drones103')?103:process.argv.includes('--drones102')?102:process.argv.includes('--squad101')?101:process.argv.includes('--squad100')?100:squadReview?99:[97,96,91,90,89,88,87].find(n=>process.argv.includes('--v'+n))||85
const source=version===85||process.argv.includes('--working')?
    n=>read('src/'+n+'.luau'):require('./models-v88.cjs').placeSource(version)
function sceneLua(source){
const moduleSrc=n=>'(function()\n'+source(n)+'\nend)()'
const models=source('PlantModels')
const grade=models.slice(models.indexOf('local function gardenShade'),models.indexOf('local function surface('))
return `
local shapes=${moduleSrc('PlantShape')}
local melon=${moduleSrc('MelonSkin')}
local garden=${moduleSrc('GardenSkin')}
${grade}
local out={}
local function add(k,m,paint,face)
    local points,faces={},{}
    local y0,y1=9,-9
    for _,p in ipairs(m.points) do y0=math.min(y0,p[2]) y1=math.max(y1,p[2]) end
    if face then y0,y1=1.24,3.50 end
    for _,p in ipairs(m.points) do
        if paint then p[4]=gardenShade(p[4],(p[2]-y0)/math.max(.01,y1-y0)) end
        points[#points+1]="["..table.concat(p,",").."]"
    end
    for _,f in ipairs(m.faces) do
        faces[#faces+1]=string.format("[%d,%d,%d]",f[1]-1,f[2]-1,f[3]-1)
    end
    out[#out+1]='"'..k..'":{"v":['..table.concat(points,",")..'],"f":['..table.concat(faces,",")..']}'
end
for _,k in ipairs({"Pea","Double","Nut"}) do
    for name,m in pairs(shapes.build(k,0,true)) do
        add(k.."_"..name,m,true,name=="Pod" or name=="Bell")
    end
    if ${!!torchReview} and k=="Pea" then
        for name,m in pairs(shapes.build(k)) do if name=="StemMid" or name=="StemTip" then add(k.."_"..name,m,false) end end
    end
    if ${shooters} and k~="Nut" then
        for name,m in pairs(shapes.build(k)) do add(k.."_Card"..name,m,false) end
    end
end
for _,k in ipairs({"Torch","Husk"}) do
    for _,m in ipairs(garden.build(k,true)) do add(k.."_"..m.name,m,false) end
end
${spiralReview?'for _,m in ipairs(garden.coconutFX()) do add("Husk_"..m.name,m,false) end':''}
${torchReview?'for _,set in ipairs({garden.dragonFX(true),garden.serpentFX(true)}) do for _,m in ipairs(set) do add("Torch_Azure"..m.name,m,false) end end':''}
${torchReview&&version>=156?'for _,set in ipairs({garden.dragonFX(false),garden.serpentFX(false)}) do for _,m in ipairs(set) do add("Torch_"..m.name,m,false) end end':''}
${serpentReview?'for _,set in ipairs({garden.dragonFX(),garden.serpentFX()}) do for _,m in ipairs(set) do add("Torch_"..m.name,m,false) end end':''}
if ${version}>=88 then add("Melon_CourtSocket",melon("Socket",true),true) end
for _,k in ipairs({"Blade","Basket","Rind","Striped","Bloom","Crescent"}) do add("Melon_Court"..k,melon(k,true),true) end
for _,k in ipairs({"Rind","Basket","Striped","Coil","Crescent"}) do add("Melon_"..k,melon(k),false) end
${rainReview?'add("Melon_Shard",melon("Shard"),false)':''}
${stormReview?'local rain='+moduleSrc('RainShapes')+'\nfor _,id in ipairs(rain.names) do add("Melon_"..id,rain.build(id),false) end':''}
${squadReview?'add("Pea_PeaSkin",shapes.build("Seed").PeaSkin,false)':''}
${gardenView||squadReview?`local foliage=${moduleSrc('SprayShapes')}
local drop,triangles=foliage.build("Pear")
for _,p in ipairs(drop) do p[4]=0xffffff end
add("Turf_Pear",{points=drop,faces=triangles},false)
${four==='--guard123'?`local shell,faces0=foliage.build("Flake")
for _,p in ipairs(shell) do p[4]=0xffffff end
add("Turf_Flake",{points=shell,faces=faces0},false)`:''}
local points,faces=foliage.build("Leaf")
for _,p in ipairs(points) do p[4]=0xffffff end
add("Turf_Leaf",{points=points,faces=faces},false)`:''}
return "{"..table.concat(out,",").."}"
`
}
const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
const unit=p=>{let l=Math.hypot(...p)||1;return p.map(x=>x/l)}
const diff=(u,v)=>v.slice(0,3).map((x,i)=>u[i]-x)
const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]
function finishMesh(m) {
    const {v,f}=m
    if(v.some(p=>p.length<7)){
        const normals=v.map(()=>[0,0,0])
        for(const [a,b,c] of f){
            const n=cross(diff(v[b],v[a]),diff(v[c],v[a]))
            for(const j of [a,b,c]) for(let i=0;i<3;i++) normals[j][i]+=n[i]
        }
        v.forEach((p,i)=>{if(p.length===4)p.push(...unit(normals[i]))})
    }
    const bounds=[0,1,2].map(i=>{const a=v.map(p=>p[i]);return [Math.min(...a),Math.max(...a)]})
    for(const p of v){
        for(let j=0;j<3;j++)p[j]=(p[j]-bounds[j][0])/(bounds[j][1]-bounds[j][0])-.5
        if(p.length===4)p.push(0,0,0)
    }
    for (const p of v) {
        // Compensate for the normalization from authored studs to unit bounds.
        for (let i=0;i<3;i++) p[4+i]*=bounds[i][1]-bounds[i][0]
    }
}
function oval(){
    let v=[],f=[],N=36
    for(let j=0;j<=20;j++)for(let i=0;i<N;i++){
        const a=i*2*Math.PI/N,b=(j-10)*Math.PI/20
        let n=[Math.cos(a)*Math.cos(b),Math.sin(b),Math.sin(a)*Math.cos(b)]
        v.push([...n.map(x=>x*.5),0xffffff,...n])
        const k=j*N+i,l=j*N+(i+1)%N
        if(j<20)f.push([k,k+N,l],[l,k+N,l+N])
    }
    return {v,f}
}
let grass=decode(String(version))
const layout={
 Pea:[-6.38,-4.07],Double:[.87,-3.39],Nut:[6.45,-3.91],
 Torch:[-4.85,4.66],Melon:[-.04,4.41],Husk:[4.64,4.18]
}
const calls=[],counts={}
const samples=process.argv.includes('--working')&&version!==97?version-1:version
const log='studio-polish.v'+(samples>=88?samples:85)+'.log'
const spin=version>=88&&process.argv.includes('--spin')
const sway=version>=89&&process.argv.includes('--sway')
const portraits=version>=91&&process.argv.includes('--portraits')
const matchView=squadReview||portraits||version>=90&&process.argv.includes('--distance')
const gardenView=version>=90&&process.argv.includes('--garden')
const comparison=version>=89&&process.argv.includes('--compare')
const shooters=version===97&&process.argv.includes('--shooters')
const inspection=spin||comparison||shooters||version>=88&&process.argv.includes('--views')
const poses={}
function readPart(kind,key,hex,args){
    assert.equal(args.length,16)
    const values=args.map(Number)
    assert.ok(values.every(Number.isFinite))
    const [a,sx,sy,sz,x,y,z,r0,r1,r2,r3,r4,r5,r6,r7,r8]=values
    const tint=parseInt(hex,16)
    const id=key==='Shade'||key==='Oval'?key:kind+'_'+key
    return [id,[r0*sx,r1*sy,r2*sz,x,r3*sx,r4*sy,r5*sz,y,r6*sx,r7*sy,r8*sz,z],
        a,1,(tint>>16)/255,(tint>>8&255)/255,(tint&255)/255]
}
for(const line of squadReview?[]:read(log).split('\n')){
    if(line.startsWith('COUNT85 ')){
        let [,kind,n]=line.split(' ')
        assert.equal(counts[kind],+n)
    }
    if(!/^(ART85|LOW88|HIGH88) /.test(line))continue
    const [stage,kind,key,hex,...args]=line.split(' ')
    const [id,local,...props]=readPart(kind,key,hex,args)
    const rig=poses[kind]??={}
    const batch=rig[stage]??=[]
    batch.push([id,local,...props])
    if(stage!=='ART85')continue
    const [px,pz]=layout[kind]
    // Stage each entire rig in three-quarter view for the contact sheet.
    const m=local.slice()
    m[3]+=px;m[11]+=pz
    const angle=({Pea:-.085,Double:.2,Nut:-.19,Torch:-.43,Melon:.245,Husk:.38})[kind]
    if(key!=='Shade'){
        const c=Math.cos(angle),s=Math.sin(angle)
        m[3]-=px;m[11]-=pz
        for(let i=0;i<4;i++){
            const xx=m[i],zz=m[i+8]
            m[i]=xx*c-zz*s
            m[i+8]=xx*s+zz*c
        }
        m[3]+=px;m[11]+=pz
    }
    counts[kind]=(counts[kind]||0)+1
    calls.push([id,m,...props])
}
if(!squadReview)assert.equal(Object.keys(counts).length,6)
const sat=x=>Math.min(1,Math.max(0,x))
const ease=t=>sat(t)**2*(3-2*sat(t))
const preview=version===85?!!process.argv[2]:process.argv.includes('--preview')
const liveHud=process.argv.includes('--hud')&&version===121&&spiralReview
const hudFile=liveHud&&(process.argv.includes('--before')?'studio-layout-before.v121.log':'studio-layout.v121.log')
const viewport=hudFile&&read(hudFile).split('\n').find(l=>l.startsWith('LENS121 ')).split(' ').slice(1).map(Number)
const W=viewport?viewport[0]:matchView?1280:sway?(preview?448:1280):spin?720:shooters?800:comparison?400:inspection?(preview?176:416):preview?1080:2160
const H=viewport?viewport[1]:matchView?720:sway?W*9/16:inspection?W:W*5/8,N=W*H
const depth=new Float32Array(N), rgb=Buffer.alloc(N*3),outline=new Uint8Array(N)
const readings=process.argv.includes('--metrics')?{}:null
const skinMask=readings?new Uint8Array(N):null
const light=[-.245,.826,.492]
function frame(templates,scene=calls,camera=[0,1.24,.62,24.55,0,.575,Math.sqrt(1-.575**2)],ink){
  const [cx,cy,cz,dist,ex,ey,ez]=camera
  const eye=unit([ex,ey,ez]), right=unit([ez,0,-ex]),up=cross(eye,right)
  const lens=H*.5/Math.tan(Math.PI*(matchView ? .1 : .074))
  const cameraY=cy+dist*ey
  if(inspection) {
    for(let row=0;row<H;row++) for(let col=0;col<W;col++){
      const p=(row*W+col)*3
      const f=row/H,t=1-.068*f-.086*((col/W-.5)**2+f*f)
      const base=!comparison&&!spin&&(row<2||col<2)?[177,192,172]:[241,245,221]
      for(let ch=0;ch<3;ch++)rgb[p+ch]=t*base[ch]
    }
  } else for(let row=0;row<H;row++){
    const h=(H*.5-row)/lens
    const slope=ey-h*up[1]
    const actual=matchView||gardenView
    const ray=(cameraY+(actual ? .155 : 0))/Math.max(.01,slope)
    const ox=cx+dist*ex+(up[0]*h-ex)*ray
    const oz=cz+dist*ez+(up[2]*h-ez)*ray
    for(let col=0;col<W;col++){
      const dx=(col-W*.5)*ray/lens,x=ox+right[0]*dx,z=oz+right[2]*dx
      if(squadReview){
        // Continue the ground beyond the 224 x 160 lawn with the pale line
        // and a tile apron, so the camera does not stretch the last texel.
        const side=Math.abs(x)-224/15, end=Math.abs(z)-160/15, edge=Math.max(side,end)
        if(edge>-.108){
          const pos=3*(row*W+col), line=edge<.06
          const across=side>end?z:x, course=Math.floor(edge/1.49)
          const along=(across+course*1.72+105)/3.4, tile=Math.floor(along)
          const gap=along-tile<.012||edge/1.49-course<.032
          const l=(gap?.86:1)*(.989+.036*Math.sin(7*course+tile*2.4)+.014*Math.cos(8*x+z))
          const bank=edge<.34
          rgb[pos]=line?245:bank?91:199*l
          rgb[pos+1]=line?239:bank?133:195*l
          rgb[pos+2]=line?198:bank?76:153*l
          continue
        }
      }
      const u=Math.max(0,Math.min(894.99,x*(actual?30:28.5)+448)),v=Math.max(0,Math.min(638.99,z*(actual?30:21.4)+(actual?320:400)))
      const a=u|0,b=v|0,f=u-a,g=v-b
      const w0=(b*896+a)*3,w1=w0+3
      const k=1.016-.05*((row/H-.5)**2+(col/W-.5)**2)
      const p=(row*W+col)*3
      for(let ch=0;ch<3;ch++){
         const i=w0+ch,j=w1+ch
         const g0=grass[i]*(1-f)+grass[j]*f
         const g1=grass[i+2688]*(1-f)+grass[j+2688]*f
         rgb[p+ch]=Math.min(255,((1-g)*g0+g*g1)*k)
      }
    }
  }
  depth.fill(-1000);outline.fill(0)
  if(skinMask)skinMask.fill(0)
  function draw([id,m,alpha,shade,r,g,b]){
    if(alpha>.997)return
    assert.ok(templates[id],id)
    const {v:verts,f:faces}=templates[id]
    const ux=m[0],uy=m[4],uz=m[8],vx=m[1],vy=m[5],vz=m[9],wx=m[2],wy=m[6],wz=m[10]
    const x0=m[3]-cx,y0=m[7]-cy,z0=m[11]-cz
    const spec=id==='Oval' && r>.87 && g<.6 && b<.65
    const edge=!spec && alpha<.08 && id!=='Turf_Leaf'
    const skin=id!=='Oval'&&id!=='Shade'&&!/_(DragonEye|CoconutEyes|Ember|Breath)$/.test(id)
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
            if(alpha<.1){
                depth[pi]=d;outline[pi]=edge?1:0
                if(skinMask)skinMask[pi]=skin?1:0
            }
            for(let ch=0;ch<3;ch++){
                const c=w*arr[i+3+ch]+u*arr[j+3+ch]+v*arr[k+3+ch],addr=pi*3+ch
                rgb[addr]=(1-alpha)*c+alpha*rgb[addr]
            }
        }
    }
  }
  for(const d of scene)if(d[2]<.1)draw(d)
  const jump=matchView?1:inspection?(spin?3:preview?1:2):preview?2:3
  for(let i=W*jump;i<N-W*jump;i++){
    if(i%W<jump||i%W>=W-jump)continue
    let count=0
    for(const d of [-jump,jump,-W*jump,W*jump])if(outline[i+d]&&depth[i+d]>depth[i]+.17)count++
    if(count){
      const p=i*3, outer=depth[i]<-900, a=outer?(ink?1-ink[3]:.732):.112*count
      for(let j=0;j<3;j++)rgb[p+j]=rgb[p+j]*(1-a)+(outer&&ink?ink[j]:j===1?48:29)*a
    }
  }
  for(const d of scene)if(d[2]>=.1)draw(d)
  return rgb
}
const plants=['Pea','Double','Nut','Husk','Melon','Torch']
const radius=[12.1,13.1,9.6,14.8,15.8,11.3]
const height=[1.75,1.75,1.54,1.92,1.75,1.93]
const offset=[-.26,-.53,0,-.48,-1.23,-.08]
function inspectPose(templates,row,direction,y,pose='ART85'){
  const kind=plants[row],rig=poses[kind],rest=pose==='older'?rig.older:pose==='card'?rig.card:rig.ART85
  const head=rest.find(([id])=>/_(CardPod|Pod|Hull|CutShell|CourtRind|DragonFin)$/.test(id))[1]
  const yaw=Math.atan2(head[8],head[0])
  const a=direction-yaw,c=Math.cos(a),s=Math.sin(a)
  const selection=rig[pose]
  assert.ok(selection?.length,kind+' pose '+pose)
  const scene=selection.map(([id,m,...props])=>{
    const out=m.slice()
    for(let k=0;k<4;k++){
      out[k]=m[k]*c-m[k+8]*s
      out[k+8]=m[k]*s+m[k+8]*c
    }
    return [id,out,...props]
  })
  const off=offset[row]
  const dist=row===2&&(pose==='LOW88'||pose==='HIGH88')?13.5:radius[row]
  return frame(templates,scene,[off*Math.cos(direction),height[row],off*Math.sin(direction),dist,0,y,Math.sqrt(1-y*y)])
}
function contact(templates){
  const sheet=Buffer.alloc(6*6*N*3)
  for(const [row,kind] of plants.entries()){
    for(let j=0;j<6;j++){
      const direction=[Math.PI/2,0,-.94,.13,.60,.60][j]
      const y=[.075,.07,.32,.992,.29,.29][j]
      const data=inspectPose(templates,row,direction,y,j===4?'LOW88':j===5?'HIGH88':'ART85')
      if(readings&&j<4){
        // Use the visible surface only. Exclude the paper, eyes, shadows,
        // status particles and attack frames so area changes cannot brighten the result.
        const values=[]
        for(let p=0;p<N;p++)if(skinMask[p])values.push(.2126*data[3*p]+.7152*data[3*p+1]+.0722*data[3*p+2])
        assert.ok(values.length>500,kind)
        values.sort((a,b)=>a-b)
        const view={avg:values.reduce((a,b)=>a+b)/values.length,
          p10:values[Math.floor(values.length*.10)],p90:values[Math.floor(values.length*.90)],
          over:values.filter(v=>v>=245).length/values.length}
        ;(readings[kind]??=[]).push(view)
      }
      for(let h=0;h<H;h++)data.copy(sheet,3*W*((row*H+h)*6+j),h*3*W,(h+1)*3*W)
    }
  }
  save('V'+version+'-Views'+(preview?'-small':'')+'.png',sheet,W*6,H*6)
  if(readings){
    const results={}
    for(const [kind,views] of Object.entries(readings)){
      const mean=key=>views.reduce((a,v)=>a+v[key],0)/views.length
      results[kind]={Y:+mean('avg').toFixed(2),dark:+mean('p10').toFixed(2),light:+mean('p90').toFixed(2),above245:+(100*mean('over')).toFixed(3)}
    }
    console.table(results)
    fs.writeFileSync('V'+version+'-tones.json',JSON.stringify({version,viewWidth:W,results},null,2)+'\n')
  }
}
async function encodeVideo(name,width,fps,frames,render){
  const {spawn}=require('node:child_process'),{once}=require('node:events')
  const ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
  const task=spawn(ff,['-v','error','-y','-f','rawvideo','-pixel_format','rgb24','-s',width+'x'+H,
      '-framerate',String(fps),'-i','pipe:0','-an','-c:v','libx264','-threads','3','-crf','16','-pix_fmt','yuv420p',
      '-movflags','+faststart','V'+version+'-'+name+'.mp4'],{stdio:['pipe','inherit','inherit'],windowsHide:true})
  const done=once(task,'exit')
  try {
    for(const pair of [[0,1],[2,3],[4,5]]){
      console.log(pair.map(i=>plants[i]).join(' / '))
      for(let k=0;k<frames;k++){
        const out=render(pair,k)
        if(!task.stdin.write(out))await once(task.stdin,'drain')
      }
    }
  } finally {task.stdin.end()}
  assert.equal((await done)[0],0,'video encoder')
}

// Orbit the actual mesh buffers in pairs. No image planes or screen warping.
function turntable(templates){
  const fps=24,frames=fps*5
  return encodeVideo('Turntable',2*W,fps,frames,(pair,k)=>{
    const out=Buffer.allocUnsafe(6*N)
    const progress=k/(frames-1),angle=progress*Math.PI*2
    const yaw=.68-angle+.47*Math.sin(angle),y=.26+.24*Math.sin(angle/2)**2
    pair.forEach((row,col)=>{
      const data=inspectPose(templates,row,col?Math.PI-yaw:yaw,y)
      for(let h=0;h<H;h++) data.copy(out,(h*2+col)*3*W,h*3*W,(h+1)*3*W)
    })
    return out
  })
}

function motionReview(templates){
  const tracks=Object.fromEntries(plants.map(kind=>[kind,[]]))
  let shot
  for(const line of read('studio-sway.v'+version+'.log').split('\n')){
    if(line.startsWith('TAKE89 ')){
      const [,kind,i,n]=line.split(' ')
      assert.equal(tracks[kind].length,+i)
      shot={kind,i,size:+n,scene:[]}
      tracks[kind].push(shot)
    }else if(line.startsWith('PART89 ')){
      const [,i,parts]=line.match(/^PART89 (\d+) (.*)$/)
      assert.equal(shot.i,i)
      for(const part of parts.split('|')){
        const [kind,key,hex,...args]=part.split(' ')
        assert.equal(shot.kind,kind)
        shot.scene.push(readPart(kind,key,hex,args))
      }
    }
  }
  for(const samples of Object.values(tracks)){
    assert.equal(samples.length,90)
    for(const sample of samples)assert.equal(sample.scene.length,sample.size)
  }
  function posePair(pair,k){
    const scene=[]
    let cx=0,cz=0
    const group=pair[0]/2
    for(const [col,index] of pair.entries()){
      const sample=tracks[plants[index]][k].scene
      const base=sample.find(([id])=>id==='Shade')[1]
      cx+=base[3]*.26;cz+=base[11]*.24
      for(const [id,m,...props] of sample){
        const placed=m.slice()
        placed[3]+=[2.63,2.82,2.86][group]*(col?1:-1)
        scene.push([id,placed,...props])
      }
    }
    const pixels=frame(templates,scene,[cx-[0,.23,.74][group],[1.88,1.78,1.80][group],cz,[14.35,15.15,16.30][group],0,.575,Math.sqrt(1-.575**2)])
    const margin=Math.ceil(W*.01)
    for(let y=0;y<H;y++){
      const row=outline.subarray(y*W,(y+1)*W)
      const cut=y<margin||y>=H-margin?row.includes(1):row.subarray(0,margin).includes(1)||row.subarray(-margin).includes(1)
      assert.ok(!cut,'clipping in pair '+group+' at frame '+k+' row '+y+' x '+row.indexOf(1)+'..'+row.lastIndexOf(1))
    }
    return pixels
  }
  if(!preview)return encodeVideo('Sway',W,30,90,(pair,k)=>Buffer.from(posePair(pair,k)))
  const sheet=Buffer.alloc(9*N*3)
  for(let row=0;row<3;row++) for(const [col,t] of [0,24,68].entries()){
    const data=posePair([2*row,2*row+1],t)
    for(let y=0;y<H;y++)data.copy(sheet,3*W*((row*H+y)*3+col),y*3*W,(y+1)*3*W)
  }
  save('V'+version+'-Sway.png',sheet,W*3,H*3)
}

async function loadTemplates(readSource){
  const lua=await new LuaFactory().createEngine()
  const templates=JSON.parse(await lua.doString(sceneLua(readSource)))
  lua.global.close()
  if(version>=103){
    // Roblox WedgePart, with the high edge at the back (+Z).
    templates.Turf_IceWedge={
      v:[[0,0,0],[1,0,0],[0,0,1],[1,0,1],[0,1,1],[1,1,1]].map(p=>[...p,0xffffff]),
      f:[[0,1,2],[1,3,2],[2,3,4],[3,5,4],[0,4,1],[1,4,5],[0,2,4],[1,5,3]]
    }
  }
  for(const m of Object.values(templates))finishMesh(m)
  templates.Oval=templates.Shade=oval()
  return templates
}
async function previousRelease(){
  // The two releases can have different eyes, contacts and joint positions.
  // Read the full set of transforms for each instead of swapping only tints.
  for(const kind of plants)poses[kind].older=[]
  for(const line of read('studio-polish.v'+(version-1)+'.log').split('\n'))if(line.startsWith('ART85 ')){
    const [,plant,key,hex,...args]=line.split(' ')
    poses[plant].older.push(readPart(plant,key,hex,args))
  }
  return loadTemplates(require('./models-v88.cjs').placeSource(version-1))
}

// Unscaled crops from the normal 16:9 fight projection at midfield.
// Keep the same optical centre for both rows, including each character's feet.
function courtCamera(){
  const tan=Math.tan(Math.PI/10)
  const distance=Math.max((160/15+1.5)/tan,(224/15+2)/(W/H)/tan+(160/15)*.69+1.25)
  return [0,1.2,1.6,distance,0,.726,.69]
}
function portraitReview(templates){
  // Reproject the original Studio transforms. Rotating a still image would
  // lose the cheek slides, brow positions and real mirrored eye highlights.
  const series=new Map()
  for(const line of read(log).split('\n')){
    if(line.startsWith('LOOK91 ')){
      const [,kind,step,count,hex,fade]=line.split(' ')
      const key=kind+step,value=parseInt(hex,16)
      assert.ok(!series.has(key)&&Number.isFinite(value)&&fade>=0&&fade<1,key)
      series.set(key,{count:+count,ink:[value>>16,value>>8&255,value&255,+fade],parts:[]})
    }else if(line.startsWith('POSE91 ')){
      const [,step,items]=line.match(/^POSE91 (\d+) (.*)$/)
      for(const item of items.split('|')){
        const [kind,key,hex,...args]=item.split(' ')
        series.get(kind+step).parts.push(readPart(kind,key,hex,args))
      }
    }
  }
  assert.equal(series.size,42)
  const size=224,width=size*6,sheet=Buffer.alloc(width*7*size*3)
  for(const [col,k] of plants.entries())for(let row=0;row<7;row++){
    const {parts,ink,count}=series.get(k+(row+1))
    assert.equal(parts.length,count)
    const data=frame(templates,parts,courtCamera(),ink)
    // Keep the roots aligned. Shift the crop only where the long loaded
    // throwing arm would otherwise be cut off. Never rescale the subject.
    let x0=W,x1=0,y0=H,y1=0
    for(let i=0;i<N;i++)if(outline[i]){
      const x=i%W,y=Math.floor(i/W)
      x0=Math.min(x0,x);x1=Math.max(x1,x);y0=Math.min(y0,y);y1=Math.max(y1,y)
    }
    assert.ok(x0<x1&&y0<y1&&x1-x0+8<size&&y1-y0+8<size,'portrait crop '+k+(row+1))
    const left=Math.min(x0-4,Math.max(x1+5-size,(W-size)/2))
    const top=Math.min(y0-4,Math.max(y1+5-size,311-size/2))
    for(let y=0;y<size;y++){
      const off=3*((y+top)*W+left)
      data.copy(sheet,3*((row*size+y)*width+col*size),off,off+size*3)
    }
  }
  save('V'+version+'-Portraits.png',sheet,width,size*7)
  const stride=width*size*3
  save('V'+version+'-Expressions.png',Buffer.concat([1,5,6].map(i=>sheet.subarray(stride*i,stride*(i+1)))),width,size*3)
}
async function distanceReview(templates){
  const previous=await previousRelease()
  const current=grass,older=decode(String(version-1))
  const size=version>=91?224:200,width=size*6
  const left=(W-size)/2,topY=311-size/2
  const sheet=Buffer.alloc(width*2*size*3)
  const camera=courtCamera()
  const backing=[older,current].map(colors=>{
    grass=colors
    return Buffer.from(frame(templates,[],camera))
  })
  const contrast={}
  for(const [index,kind] of plants.entries()){
    contrast[kind]=[]
    for(let j=0;j<2;j++){
      grass=j?current:older
      const sample=poses[kind][j?'ART85':'older']
      const data=frame(j?templates:previous,sample,camera)
      // Mean absolute difference from bare turf in the bottom 28% of the
      // opaque silhouette. This diagnostic excludes the outline and shadow.
      let top=H,bottom=0,total=0,n=0
      for(let i=0;i<N;i++)if(outline[i]){
        const y=Math.floor(i/W)
        top=Math.min(top,y)
        bottom=Math.max(bottom,y)
        assert.ok(y>=topY&&y<topY+size&&i%W>=left&&i%W<left+size,'cropped '+kind+' at '+(i%W)+','+y)
      }
      const bg=backing[j]
      for(let i=Math.ceil(top+.72*(bottom-top))*W;i<N;i++)if(outline[i]){
        const p=i*3
        total+=Math.abs(.2126*(data[p]-bg[p])+.7152*(data[p+1]-bg[p+1])+.0722*(data[p+2]-bg[p+2]))
        n++
      }
      assert.ok(n>0)
      contrast[kind].push(+(total/n).toFixed(2))
      for(let y=0;y<size;y++){
        const off=3*((y+topY)*W+left)
        data.copy(sheet,3*((j*size+y)*width+index*size),off,off+size*3)
      }
    }
  }
  grass=current
  console.log(contrast)
  fs.writeFileSync('V'+version+'-Distance.json',JSON.stringify({versions:[version-1,version],contrast},null,2)+'\n')
  save('V'+version+'-Distance.png',sheet,width,size*2)
}
async function shooterReview(templates){
  const older=await previousRelease()
  assert.match(read(log),/^PALETTE97 PASS/m)
  for(const line of read(log).split('\n'))if(line.startsWith('CARD97 ')){
    const [,kind,key,color,...rest]=line.split(' ')
    const part=readPart(kind,key==='Oval'?key:'Card'+key,color,rest)
    ;(poses[kind].card??=[]).push(part)
  }
  for(const card of [false,true]){
    const pixels=Buffer.alloc(4*N*3)
    for(let row=0;row<2;row++)for(let col=0;col<2;col++){
      const pose=row?'ART85':card?'card':'older'
      const part=inspectPose(!row&&!card?older:templates,col,.63,.375,pose)
      for(let y=0;y<H;y++)part.copy(pixels,((row*H+y)*2+col)*W*3,y*W*3,(y+1)*W*3)
    }
    const label=(s,x,y,size,color)=>"drawtext=fontfile='C\\:/Windows/Fonts/msyhbd.ttc':text='"+s+
      "':fontsize="+size+":fontcolor=0x"+color+":x="+x+"-text_w/2:y="+y+"-text_h/2"
    const vf=['pad=1860:1712:260:112:0x203f31','drawbox=x=0:y=912:w=260:h=800:color=0x29593f:t=fill',
      'drawbox=x=0:y=909:w=1860:h=6:color=0xe5edda:t=fill',
      label('豌豆射手',660,57,48,'f3f8e8'),label('双发射手',1460,57,48,'f3f8e8'),
      label(card?'选角':'V96',130,512,58,'c7d6c4'),label(card?'战斗':'V97',130,1312,58,'d6f999'),
      'scale=930:856:flags=lanczos']
    require('node:child_process').execFileSync('./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe',
      ['-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',2*W+'x'+2*H,'-i','pipe:0',
        '-vf',vf.join(','),'-frames:v','1',card?'V97-Shooter-Views.png':'V97-Shooters.png'],{input:pixels})
  }
}
async function compare(templates){
  const old=await previousRelease()
  const out=Buffer.alloc(12*N*3)
  for(const [index,kind] of plants.entries()){
    for(let j=0;j<2;j++){
      const facing=[.58,.53,1.24,2.55,.55,.55][index]
      const data=inspectPose(j?templates:old,index,facing,.36,j?'ART85':'older')
      for(let y=0;y<H;y++)data.copy(out,((j*H+y)*6+index)*W*3,y*W*3,(y+1)*W*3)
    }
  }
  const encoder='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
  const labels=[version-1,version].map((num,i)=>{
    const y=i*H+H/2
    return 'drawbox=x=30:y='+(y-40)+':w=142:h=80:color='+(i?'0x247549':'0x4d6255')+':t=fill,'+
      "drawtext=fontfile='C\\:/Windows/Fonts/arialbd.ttf':text='V"+num+"':fontsize=47:fontcolor=0xf9fadb:x=101-text_w/2:y="+y+"-text_h/2"
  })
  require('node:child_process').execFileSync(encoder,['-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',6*W+'x'+2*H,'-i','pipe:0',
    '-vf',['pad=2600:800:200:0:0xe3ebcf',...labels,'drawbox=x=0:y=398:w=2600:h=4:color=0xabbba6:t=fill','scale=1300:400:flags=lanczos'].join(','),
    '-frames:v','1','V'+version+'-Comparison.png'],{input:out})
}
;(async()=>{
  const templates=await loadTemplates(source)
  if(liveHud)return require('./review-layout-v121.cjs')({templates,readPart,frame,save,W,H,hudFile,viewport})
  if(four==='--guard123')return require('./review-guard-v123.cjs')({templates,readPart,frame,save,W,H})
  if(spiralReview==='--victory122')return require('./review-victory-v122.cjs')({templates,readPart,frame,save,W,H})
  if(spiralReview)return require('./review-spiral-v'+version+'.cjs')({templates,readPart,frame,save,W,H})
  if(four==='--squad115')return require('./review-squad-v101.cjs')({version,templates,readPart,frame,save,W,H})
  if(four==='--rain115'||four==='--rain121')return require('./review-rain-v107.cjs')({version,templates,readPart,frame,save,W,H})
  if(torchReview && version===152 && process.argv.includes('--finish153')){
    return require('./review-torch-v153.cjs')({templates,readPart,frame,save,W,H,baseline:true})
  }
  if(torchReview)return require('./review-torch-v'+(version===157?158:version)+'.cjs')({templates,readPart,frame,save,W,H,version})
  if(serpentReview)return require('./review-serpent-v'+version+'.cjs')({templates,readPart,frame,save,W,H})
  if(rainReview)return require('./review-rain-v'+version+'.cjs')({templates,readPart,frame,save,W,H})
  if(squadReview)return require(version>=102?'./review-drones-v102.cjs':'./review-squad-v'+version+'.cjs')({version,templates,readPart,frame,save,W,H})
  console.log(counts)
  if(gardenView){
    const blades=[]
    for(const line of read('studio-turf.v'+samples+'.log').split('\n'))if(line.startsWith('TURFBLADE ')){
      const [,hex,...values]=line.split(' ')
      blades.push(readPart('Turf','Leaf',hex,[0,...values]))
    }
    assert.equal(blades.length,108)
    const camera=[0,1.31,2.275,25.3,0,.75,Math.sqrt(1-.75**2)]
    const file='V'+version+'-Garden'+(preview?'-small':'')+'.png'
    const cast=calls.map(([id,m,...props])=>{
      const placed=m.slice()
      placed[11]+=m[11]<0?2.35:1.34
      return [id,placed,...props]
    })
    return save(file,frame(templates,[...blades,...cast],camera),W,H)
  }
  if(shooters)return shooterReview(templates)
  if(sway)return motionReview(templates)
  if(portraits)return portraitReview(templates)
  if(matchView)return distanceReview(templates)
  if(comparison)return compare(templates)
  if(spin)return turntable(templates)
  if(inspection)return contact(templates)
  const pathname=version===85?(preview?'.v85-tools/cast.png':'V85-Court.png'):
      'V'+version+'-Models'+(preview?'-small':'')+'.png'
  save(pathname,frame(templates),W,H)
})().catch(e=>{console.error(e);process.exitCode=1})
