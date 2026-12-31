// Offline turntable pass. Geometry, motion keys and effects come directly from
// the client modules. The review camera and the two actor positions are staged.
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const fs=require('node:fs'),cp=require('node:child_process'),assert=require('node:assert/strict')
const ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
const launch=1.1, impact=launch+.35, fps=30, seconds=4.8
const text=file=>fs.readFileSync(file,'utf8')
const luaSrc="local Skin=(function()\n"+text('src/GardenSkin.luau')+"\nend)()\nlocal Coco=(function()\n"+text("src/Coconut.luau")+"\nend)()\n"+`
local pi,c,s=math.pi,math.cos,math.sin
local meta={}
local function M(m) return setmetatable(m,meta) end
local function C(x,y,z) return M({1,0,0,x or 0,0,1,0,y or 0,0,0,1,z or 0}) end
function meta.__mul(a,b)
    local out={}
    for i=0,8,4 do for j=1,4 do
        out[i+j]=a[i+1]*b[j]+a[i+2]*b[4+j]+a[i+3]*b[8+j]+(j==4 and a[i+4] or 0)
    end end
    return M(out)
end
local function A(x,y,z)
    return M({1,0,0,0,0,c(x),-s(x),0,0,s(x),c(x),0})*
        M({c(y),0,s(y),0,0,1,0,0,-s(y),0,c(y),0})*
        M({c(z),-s(z),0,0,s(z),c(z),0,0,0,0,1,0})
end
local function S(x,y,z) return M({x,0,0,0,0,y,0,0,0,0,z,0}) end
function assets()
    local list=Skin.build("Husk")
    for _,fx in ipairs(Skin.coconutFX()) do list[#list+1]=fx end
    local out={}
    for _,mesh in ipairs(list) do
        local v,f={},{}
        for i,p in ipairs(mesh.points) do
            v[i]=string.format("[%.6f,%.6f,%.6f,%d,%.6f,%.6f,%.6f]",table.unpack(p))
        end
        for i,p in ipairs(mesh.faces) do f[i]=string.format("[%d,%d,%d]",p[1]-1,p[2]-1,p[3]-1) end
        out[#out+1]='"'..mesh.joint..'":{"v":['..table.concat(v,",")..'],"f":['..table.concat(f,",")..']}'
    end
    return '{'..table.concat(out,",")..'}'
end
function camera(t,age,aft)
    return -Coco.release.strength*Coco.wave(age/Coco.release.duration)+Coco.impact.strength*Coco.wave(aft/Coco.impact.duration)
end
function gains()
    return '['..(Coco.release.gain*.88)..','..(Coco.impact.gain*.88)..']'
end
function stage(t,age,aft)
    local out={}
    local function put(key,m,alpha,shade,r,g,b)
        out[#out+1]='["'..key..'",['..table.concat(m,",")..'],'..table.concat({alpha or 0,shade or 1,r or 1,g or 1,b or 1},",")..']'
    end
    for index=1,2 do
        local first=index==1
        local warm=first and age<0 and math.max(0,1+age/.35) or 0
        local fired=first and age>=0
        local hit=not first and aft>=0 and math.max(0,1-aft/.215) or 0
        local dt=fired and age or 20
        local sample=Coco.motion(t,dt,warm,3.15-age,fired,s(4.433*t+index-1),hit,first and 1 or -1,false,{})
        local function push(x)
            x=math.max(0,math.min(1,x/.18))
            return x
        end
        local root=C(first and -5.84-1.333*push(age) or 8.226+3.733*push(aft),0,0)*A(0,first and 0 or pi,0)
        local parts=Coco.frames(sample,root,C,A)
        for _,key in ipairs({"foot","head","eyes","brow","fuse","spark","skirt"}) do
            local m=parts[key]
            if key=="eyes" then
                local blink=math.max(0,1-math.abs((t+index-1)%4.09-3.75)/.083)
                m=m*C(0,.135,0)*S(1,1-.93*math.max(blink,sample.shut,hit*.82),1)*C(0,-.135,0)
            end
            if key=="spark" then
                local u=sample.spark
                m=m*C(-2.011,2.211,0)*S(u,u,u)*C(2.011,-2.211,0)
            end
            if (sample.fused or key~="fuse") and (sample.lit or key~="spark") then
                local dim=key=="eyes" and math.max(sample.dim,sample.shut*.875) or sample.dim
                put(key,m,0,1-.849*dim)
            end
        end
    end
    local function fx(id,u,x)
        Coco.effects(id,u,4,false,false,function(key,dx,dy,dz,sx,sy,sz,rx,ry,rz,alpha,grey)
            local m=C(x+dx,1.93+dy,dz)*A(rx,ry,rz)*S(sx,sy,sz)
            if grey then put(key,m,alpha,1,1-.42*grey,.835-.253*grey,.255+.35*grey)
            else put(key,m,alpha) end
        end)
    end
    if age>=0 then
        fx("bloom",age,-5.84+1.807)
        if aft<0 then fx("flight",age,-5.84+1.06667+age*235*2/15)
        else fx("scatter",aft,6.193) end
    end
    return '['..table.concat(out,",")..']'
end`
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
const preview=!!process.argv[2]
const W=preview?864:1600,H=W*9/16,N=W*H
const depth=new Float32Array(N), rgb=Buffer.alloc(N*3),outline=new Uint8Array(N)
const light=[.105,.821,.551]
function frame(templates,calls,t,shake){
  const age=t-launch, aft=t-impact
  const wide=ease((t-.446)/.652)*(1-ease((t-1.897)/.74))
  const lens=W/(10.29+16.38*wide)
  const center=-6.406-.99*ease(age/.18)+(7.97+1.63*ease(aft/.18))*wide+shake
  const yr=2.02-.295*wide+shake*.21
  const yaw=.476-.476*wide,pitch=.206+.182*wide
  const cy=Math.cos(yaw),sy=Math.sin(yaw),ca=Math.cos(pitch),sa=Math.sin(pitch)
  const eye=[sy*ca,sa,cy*ca],right=[cy,0,-sy],up=[-sa*sy,ca,-sa*cy]
  const rootA=-5.84-1.333*sat(age/.18)
  const rootB=8.226+3.733*sat(aft/.18)
  // Orthographic grass plane from the same indexed turf used in the Roblox place.
  for(let row=0;row<H;row++){
    const vz=((row-H*.5)/lens-yr*ca)/sa
    const fog=sat((Math.abs(vz)-3.2)*.053)*.29
    const c0=1-.048*row/H
    for(let col=0;col<W;col++){
      const rx=(col-W*.5)/lens
      const x=center+cy*rx+sy*vz,z=cy*vz-sy*rx
      const u=(x*29+450+896)%896,v=(z*29+320+640)%640
      const a=(u|0),b=(v|0),f=u-a,g=v-b
      let w0=(b*896+a)*3,w1=(b*896+(a+1)%896)*3
      const x0=(x-rootA+.154),x1=x-rootB-.154
      const d=(Math.min(x0*x0,x1*x1)*.59+z*z*.93)
      const shade=(d<12?.49*Math.exp(-d):0)
      const v0=c0*(1-fog-shade+.038*Math.cos(x*.69+z*.522))
      const p=(row*W+col)*3
      for(let ch=0;ch<3;ch++){
         const i=w0+ch,j=w1+ch
         const g0=grass[i]*(1-f)+grass[j]*f
         const g1=grass[(i+2688)%grass.length]*(1-f)+grass[(j+2688)%grass.length]*f
         rgb[p+ch]=Math.min(255,((1-g)*g0+g*g1)*v0+(ch===1?251:202)*fog)
      }
    }
  }
  depth.fill(-1000);outline.fill(0)
  function draw([id,m,alpha,shade,r,g,b]){
    if(alpha>.997)return
    const {v:verts,f:faces}=templates[id]
    const ux=m[0],uy=m[4],uz=m[8],vx=m[1],vy=m[5],vz=m[9],wx=m[2],wy=m[6],wz=m[10]
    const x0=m[3]-center,y0=m[7]-yr,z0=m[11]
    const spec=id==='WickLight'||id==='BurstStar'||id==='Aura'||id==='SunShell'
    const edge=!spec && id!=='Pressure'&&id!=='Mist'&&alpha<.08
    const arr=new Float32Array(6*verts.length)
    let pos=0
    for(const p of verts){
        const x=p[0]*ux+p[1]*vx+p[2]*wx+x0,y=p[0]*uy+p[1]*vy+p[2]*wy+y0,z=p[0]*uz+p[1]*vz+p[2]*wz+z0
        arr[pos++]=W*.5+(x*cy-z*sy)*lens
        arr[pos++]=H*.5-(x*up[0]+y*up[1]+z*up[2])*lens
        arr[pos++]=x*eye[0]+y*sa+z*eye[2]
        const nx=p[4]*ux+p[5]*vx+p[6]*wx,ny=p[4]*uy+p[5]*vy+p[6]*wy,nz=p[4]*uz+p[5]*vz+p[6]*wz
        const q=Math.sqrt(nx*nx+ny*ny+nz*nz)||1
        const d=(nx*light[0]+ny*light[1]+nz*light[2])/q
        const facing=(nx*eye[0]+ny*sa+nz*eye[2])/q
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
  const jump=preview?2:3
  for(let i=W*jump;i<N-W*jump;i++){
    if(i%W<jump||i%W>=W-jump)continue
    let count=0
    for(const d of [-jump,jump,-W*jump,W*jump])if(outline[i+d]&&depth[i+d]>depth[i]+.17)count++
    if(count){
      const p=i*3, a=depth[i]<-900?.876:.175*count
      for(let j=0;j<3;j++)rgb[p+j]=rgb[p+j]*(1-a)+(j===1?48:29)*a
    }
  }
  for(const d of calls)if(d[2]>=.1)draw(d)
  return rgb
}
;(async()=>{
   const lua=await new LuaFactory().createEngine()
   await lua.doString(luaSrc)
   const templates=JSON.parse(await lua.doString('return assets()'))
   for(const [key,mesh] of Object.entries(templates)){
       for(const v of mesh.v)assert.ok(Math.abs(Math.hypot(...v.slice(4))-1)<.0001,key)
       for(const f of mesh.f)for(const i of f)assert.ok(i>=0&&i<mesh.v.length,key)
       assert.ok(mesh.f.length<20000)
   }
   const n=preview?1:Math.round(seconds*fps)
   const body="local out={} for i=0,"+(n-1)+" do local t="+(preview?Number(process.argv[2]):"i/"+fps)+
     " local a,b=t-"+launch+",t-"+impact+" out[i+1]='['..camera(t,a,b)..','..stage(t,a,b)..']' end return '['..table.concat(out,',')..']'"
   const poses=JSON.parse(await lua.doString(body))
   const [shotGain,hitGain]=JSON.parse(await lua.doString("return gains()"))
   lua.global.close()
   assert.equal(poses.length,n)
   console.log('Prepared',n,'samples')
   const args=['-hide_banner','-v','error','-y','-f','rawvideo','-pixel_format','rgb24','-s',W+'x'+H,'-framerate',String(fps),'-i','-']
   if(preview)args.push('-frames:v','1','.v76-tools/check77.png')
   else {
     const raw=Buffer.alloc(2*48000*seconds)
     for(const [name,at,gain] of [['bud',launch,shotGain],['pop',impact,hitGain]]){
         const clip=fs.readFileSync('Audio-V76/'+name+'Husk.wav')
         for(let n=44;n<clip.length;n+=2){
             const p=Math.round(48000*at)*2+n-44
             raw.writeInt16LE(Math.round(gain*clip.readInt16LE(n))+raw.readInt16LE(p),p)
         }
     }
     fs.writeFileSync('.v76-tools/scene77.pcm',raw)
     args.push('-f','s16le','-ar','48000','-ac','1','-i','.v76-tools/scene77.pcm',
     '-vf','scale=1280:720:flags=lanczos','-c:v','libx264','-crf','16','-preset','veryfast','-pix_fmt','yuv420p','-c:a','aac','-b:a','160k','-movflags','+faststart','V77-Coconut.mp4')
   }
   const child=cp.spawn(ff,args,{stdio:['pipe','ignore','inherit'],windowsHide:true})
   const ended=new Promise(resolve=>child.once('exit',resolve))
   try {for(let i=0;i<n;i++){
       const t=preview?Number(process.argv[2]):i/fps
       const [shake,calls]=poses[i]
       const buf=frame(templates,calls,t,shake)
       await new Promise((ok,fail)=>child.stdin.write(buf,e=>e?fail(e):ok()))
   }
   } finally {child.stdin.end()}
   assert.equal(await ended,0)
   console.log('PASS 3D review rendered from '+Object.keys(templates).length+' indexed joint and effect meshes')
})().catch(e=>{console.error(e);process.exitCode=1})
