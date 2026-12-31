// Reproject the actual Studio rig and its FX at 30 fps. The snowy set is just for the close-up.
const fs=require('node:fs'),cp=require('node:child_process'),events=require('node:events')
const capture=require('./review-frost-v186.cjs')
const suffix=process.env.WINTER_FORM==='2'?'Night':'Dawn'
const grid=require('./render-frost-v186.cjs')(1,1,544)
const ff=process.env.FFMPEG||require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const {sin,cos,PI,exp,round}=Math
function snow(buf,depth,w,foot,scale){
    depth.fill(-1e4)
    if(snow.bg) { snow.bg.copy(buf);return }
    const start=w*.217
    for(let x=0;x<w;x++){
        const u=x/w,h=.47+.078*cos(8*u+.57)-.036*cos(17*u+.8)
        const line=.56+.03*sin(5*u)+.016*cos(u*15)
        for(let y=0;y<w;y++){
            const v=(y-start)/(w*.5625)
            const sky=Math.min(1,Math.max(0,v*1.9))
            const fog=(Math.tanh((v-h)*16)+1)*.5
            const edge=(Math.tanh((v-line)*52)+1)*.5
            const shadow=exp(-((x-foot[0])**2/1.89+(y-foot[1])**2/.061)/scale**2)
            const lum=32*exp(-((u-.773)**2*14+(v-.26)**2*12))
            const fade=1-.205*shadow-.024*(cos(u*5)+1)
            const i=(y*w+x)*3
            const r=47+sky*86-22*fog+lum,g=114+sky*80-20*fog+lum,b=151+sky*63-18*fog+lum
            buf[i]=Math.min(255,(r+(192+25*v-r)*edge)*fade)
            buf[i+1]=Math.min(255,(g+(227+14*v-g)*edge)*fade)
            buf[i+2]=Math.min(255,(b+(239+6*v-b)*edge)*fade)
        }
    }
    snow.bg=Buffer.from(buf)
}
function sphere(a,name,transform){
    const points=[],faces=[],N=/^(Glacier|FrozenMist)/.test(name)?28:14,M=name==="GlacierGlass"?19:10
    const k=(round(a[15]*255)<<16)|(round(a[16]*255)<<8)|round(a[17]*255)
    for(let i=0;i<=M;i++){
        const t=PI*i/M
        for(let j=0;j<N;j++){
            const m=PI*2*j/N,x=sin(t)*cos(m),y=-cos(t),z=sin(t)*sin(m)
            points.push([x,y,z,k,x,y,z])
            if(i>0){
                const p=(i-1)*N+j+1,q=(i-1)*N+(j+1)%N+1
                faces.push([p,p+N,q+N],[p,q+N,q])
            }
        }
    }
    const part=transform({points,faces},a)
    part.alpha=a[18]
    return part
}
const norm=v=>v.map(c=>c/Math.hypot(...v))
const sub=(a,b)=>a.map((c,i)=>c-b[i])
const dot=(a,b)=>a.reduce((s,c,i)=>s+c*b[i],0)
const cross=([x,y,z],[a,b,c])=>[y*c-z*b,z*a-x*c,x*b-y*a]
// Resolve the current outfit colours from the same source as Studio.
const dye=[[[19,92,171],[38,143,255],[72,202,255],[142,245,255],[237,255,255]]]
for(const match of fs.readFileSync('src/FrostFX.luau','utf8').matchAll(/^palette\(([12]),"[^"]+",(.+)\)$/gm)){
    dye[Number(match[1])]=Array.from(match[2].matchAll(/rgb\((\d+),(\d+),(\d+)\)/g),m=>m.slice(1).map(Number))
}
if(dye[1]?.length!==5 || dye[2]?.length!==5)throw Error('Missing outfit palette')
function ribbon(a,eye) {
    const v=[],f=[],m=16
    const evalAt=t=>[0,1,2].map(k=>(1-t)**3*a[k]+3*t*(1-t)**2*a[k+3]+3*(1-t)*t*t*a[k+6]+t*t*t*a[k+9])
    const stops=dye[a[15]]||dye[0]
    const colors=[[0,1,3],[1,3,4],[0,1,2],[0,2,4]][a[13]-1].map(i=>stops[i])
    for(let i=0;i<=m;i++) {
        const t=i/m,p=evalAt(t),axis=cross(sub(evalAt(t+.01),evalAt(t-.01)),eye)
        const n=Math.hypot(...axis)>.000001?norm(axis):[0,1,0],w=(.16+.84*t)*a[12]*.5*Math.min(1,10*t,10-10*t)
        const pivot=a[15] ? .65 : .5
        const ratio=t<pivot ? (pivot-t)/pivot : (t-pivot)/(1-pivot)
        const c=colors[1].map((x,k)=>round(x+ratio*(colors[t<pivot?0:2][k]-x)))
        for(const sign of [-1,1])v.push([...p.map((s,k)=>s+sign*w*n[k]),c[0]*65536+c[1]*256+c[2],.113,.73,.674])
        if(i) {
            let x=2*i
            for(let list of [[x-2,x-1,x],[x-1,x,x+1]])f.push(list,list.slice().reverse())
        }
    }
    return {v,f,alpha:Math.min(.99,a[14]/20+.044)}
}
function facet(o,transform) {
    const a=o.a,w=o.shape==='Wedge'
    const k=(round(a[15]*255)<<16)|(round(a[16]*255)<<8)|round(a[17]*255)
    const points=[],faces=[]
    const corners=[[-1,-1,-1],[1,-1,-1],[1,-1,1],[-1,-1,1],[-1,1,-1],[1,1,-1],[1,1,1],[-1,1,1]]
    for (const face of (w?[[0,1,2,3],[3,2,6,7],[0,7,6,1],[0,3,7],[1,6,2]]:
      [[0,1,2,3],[4,7,6,5],[3,2,6,7],[1,0,4,5],[2,1,5,6],[0,3,7,4]])){
        const [a,b,c]=face.map(i=>corners[i])
        const n=norm(cross(sub(b,a),sub(c,a)))
        const base=points.length+1
        for(const j of face)points.push([...corners[j],k,...n])
        for(let j=1;j<face.length-1;j++)faces.push([base,base+j,base+j+1])
    }
    const obj=transform({points,faces},o.a)
    obj.alpha=o.a[18]
    return obj
}
// The camera-facing mist uses CitronFlight's radial opacity falloff.
// The renderer depth-tests each annulus against the recorded court meshes.
function mist(parts,a,eye){
    const axis=norm(eye), right=norm(cross([0,1,0],axis)), up=cross(axis,right)
    const color=(round(a[6]*255)<<16)|(round(a[7]*255)<<8)|round(a[8]*255)
    if(a[10]){
        // Sample the same frost density used by CitronFlight. This
        // renderer batches adjacent pixels into opacity levels for blending.
        const smooth=v=>{v=Math.max(0,Math.min(1,v));return v*v*(3-2*v)}
        const still=process.argv.includes('--sheet')
        const buckets=[], N=still?112:43,M=still?112:30
        const angle=-a[5]*PI/180
        for(let i=0;i<N;i++)for(let j=0;j<M;j++){
            const x=(i+.5)*2/N-1,y=1-(j+.5)*2/M
            const bend=.159*sin(3.26*x+.28)+.091*sin(6.95*x+1.8)
            const width=.617-.126*x+.128*sin(5.8*x-.632)
            const z=(y-bend)/width,radius=Math.hypot(x,z)
            const density=.714+.134*sin(x*11.71+z*3.49)+.091*cos(z*8.43-x*6.3)
            const edge=Math.abs(z+.252+.163*cos(4.13*x))
            const thread=(1-smooth(edge/.176))**1.39*(1-smooth(Math.abs(x)))
            const opacity=Math.min(1,.89*density*(1-smooth(radius))**.839+.373*thread)
            const index=round(128*opacity)
            if(index<1)continue
            const bucket=buckets[index]??={v:[],f:[],alpha:1-index/128*(1-a[9])}
            const v=bucket.v,p=v.length
            const tone=(round(a[6]*(255-44*smooth(edge)))<<16)|(round(a[7]*(237+18*thread))<<8)|round(a[8]*255)
            for(const [u,w] of [[-1,-1],[1,-1],[1,1],[-1,1]]){
                const px=(x+u/N)*a[3]*.5,py=(-y+w/M)*a[4]*.5
                const dx=px*cos(angle)-py*sin(angle),dy=px*sin(angle)+py*cos(angle)
                v.push([...axis.map((_,k)=>a[k]+right[k]*dx+up[k]*dy),tone,.106,.69,.707])
            }
            bucket.f.push([p,p+1,p+2],[p,p+2,p+3])
        }
        parts.push(...buckets.filter(Boolean))
        return
    }
    for(let k=0;k<16;k++){
        const t=(k+.5)/16, f=1-t*t*(3-2*t)
        const alpha=1-(1-a[9])*f**1.48
        if(alpha>.997)continue
        const v=[],faces=[]
        for(let i=0;i<24;i++){
            const u=2*PI*i/24
            const x=a[3]*cos(u)*.5,y=a[4]*sin(u)*.5
            const angle=-a[5]*PI/180
            const dx=x*cos(angle)-y*sin(angle),dy=x*sin(angle)+y*cos(angle)
            for(const radius of [k/16,(k+1)/16]){
                v.push([...axis.map((_,j)=>a[j]+radius*(right[j]*dx+up[j]*dy)),color,.106,.69,.707])
            }
            const p=i*2,q=(i+1)%24*2
            faces.push([p,p+1,q+1],[q+1,q,p])
        }
        parts.push({v,f:faces,alpha})
    }
}
function frozen(view,points) {
    const e=norm(view.eye),right=norm(cross([0,1,0],e)),up=cross(e,right)
    return (buf,depth,w,foot,scale)=>{
        depth.fill(-1e4)
        if(frozen.bg)frozen.bg.copy(buf)
        else {
            for(let y=0;y<w;y++)for(let x=0;x<w;x++){
                const i=(y*w+x)*3,u=x/w,v=y/w
                const lum=42*v+18*cos((u-.34)*3.8)+4*cos(u*18+v*26)
                const crease=2*cos(u*52-v*22+3*sin(17*u+v*3))
                buf[i]=46+lum+crease
                buf[i+1]=112+.94*lum+.7*crease
                buf[i+2]=159+.82*lum+.6*crease
            }
            frozen.bg=Buffer.from(buf)
        }
        for(const p of points){
            const rel=sub(p,view.center)
            const a=round(w*.5+scale*dot(rel,right)),b=round(w*.5-scale*dot(rel,up))
            const rx=Math.ceil(3.46*scale),ry=Math.ceil(1.57*scale)
            for(let j=Math.max(-b,-ry);j<=Math.min(ry,w-1-b);j++)for(let k=Math.max(-rx,-a);k<=Math.min(rx,w-1-a);k++){
                let i=((b+j)*w+a+k)*3
                const shade=exp(-(k*k/1.6+j*j/.34)/(scale*scale))
                buf[i]*=1-.48*shade
                buf[i+1]*=1-.34*shade
                buf[i+2]*=1-.22*shade
            }
        }
    }
}
// A stationary neutral target represents the opponent in this offline camera view.
const presses={},sounds=[],lastSlot={}
const clips={aceCut:'Audio-V141/aceCut.wav',aceDiamond:'Audio-V141/aceDiamond.wav',drillBreach:'Audio-V119/drillBreach.wav',drillSnap:'Audio-V119/drillSnap.wav',drillZip:'Audio-V119/drillZip.wav',brushDouble:'Audio-V41/brushDouble.wav',drillGust:'Audio-V120/drillGust.wav',budFrost:'Audio-V159/budFrost.wav',popFrost:'Audio-V159/popFrost.wav',freeze:'Audio-V41/freeze.wav',hit:'Audio-V41/hit.wav',crack:'Audio-V45/crack.wav'}
for(const row of fs.readFileSync(process.env.FROST_CAPTURE||(suffix==='Night'?'studio-frost-ready-Night.v186.log':'studio-frost-ready-Dawn.v186.log'),'utf8').split(/\r?\n/)){
    if(row.startsWith('FROSTEND ')){
        const [,at,key,gain,pitch,slot]=row.trim().split(/\s+/)
        if(!clips[key]) throw Error('Missing local effect '+key)
        const level=({freeze:1.5,hit:1.38,crack:.78,popFrost:.88,budFrost:.88}[key]??1)
        sounds.push({tick:1200+2*round(Number(at)*30),key,gain:Number(gain)*level,pitch:Number(pitch),slot:'final_'+slot,offset:1000*(Number(at)-round(Number(at)*30)/30)})
    }else if(row.startsWith('FROSTPRESS ')){
        const [tick,...channels]=row.slice(11).trim().split(/\s+/).map(Number)
        if(channels.length!==5||!channels.every(Number.isFinite)) throw Error(row)
        presses[tick]=channels
    }else if(row.startsWith('FROSTCUE ')){
        const [,tick,key,gain,pitch,slot]=row.trim().split(/\s+/)
        if(!clips[key])continue
        if(Number(tick)<0||Number(tick)>510)continue
        const delay=Number(tick)-(lastSlot[slot]??-999)
        if(delay<3.12)continue
        lastSlot[slot]=Number(tick)
        const amount=Number(gain)*(delay<12?.76:1)*({freeze:1.5,hit:1.38,crack:.78,budFrost:.88,popFrost:.88}[key]??1)
        sounds.push({tick:2*round(Number(tick)/2),key,gain:amount,pitch:Number(pitch),slot,offset:(Number(tick)%2)*(-1000/60)})
    }
}
// Winner cue times come from the same sampled playback as the geometry.
function practiceTarget(parts,transform,n,finalBase){
    function ellipsoid(x,y,z,w,h,d,color) {
        if(finalBase){x+=finalBase[0]-16.4;z+=finalBase[2]}
        const a=[w,h,d,x,y,z,1,0,0,0,1,0,0,0,1,(color>>16)/255,((color>>8)&255)/255,(color&255)/255,0]
        const p=sphere(a,'GlacierDummy',transform)
        delete p.alpha
        parts.push(p)
    }
    const [direction,lean,lift,slide,pulse]=presses[n]||[0,0,0,0,0]
    const x=16.4+(slide+sin(lean)*2.08)*cos(direction),y=1.937+lift
    const incoming=sounds.filter(v=>v.tick<=n&&v.tick>=n-4)
    const hit=incoming.some(v=>v.key==='popFrost')
    const crack=incoming.some(v=>v.slot==='ice2freeze')
    ellipsoid(16.4,.16,0,1.46,.32,1.19,0x17395c)
    ellipsoid(16.4+(x-16.4)*.32,.646,0,.27,1.31,.29,0x345578)
    ellipsoid(x,y,0,2.29,2.29,.589,0x122d4e)
    const flash=hit&&pulse>.2,cold=crack
    ellipsoid(x,y,.132,2.09,2.09,.451,flash?0xfbfcf5:0x416182)
    ellipsoid(x,y,.198,1.71,1.71,.414,cold?0x84faff:0xe8f5ff)
    ellipsoid(x,y,.267,1.246,1.246,.356,cold?0x1180ca:0x9f3f4e)
    ellipsoid(x,y,.322,.799,.799,.305,0xffffff)
    ellipsoid(x,y,.369,.41,.41,.254,cold?0x43d9ff:0xd2474a)
}
async function movie(data,sheet,rite=false,curtain=false,focus=false,cut=''){
    const {groups,twin,optics,poses,shots,arcs,roots,fog,transform}=data
    const frames=Object.keys(poses).map(Number).filter(n=>n%2===0&&n<1200)
    // First mirror can be on either side of the player. Follow the actual
    // frozen roots during the cast, then pull out before a possible swap.
    const opposite=roots[392].Decoy[0]>roots[392].Seat[0]
    const focusOnMirror=tick=>{
        const root=roots[Math.max(378,Math.min(426,tick))].Decoy
        return {eye:[.295,.669,1],span:14.62,center:[root[0]+.48,2.34,root[2]+.208]}
    }
    const inspect=cut==='exchange'||cut==='chill'
    const reel=cut==='reel'
    const sixth={eye:[-.021,.887,1],span:15.33,center:[16.4,2.795,-.284]}
    const start=roots[448].Seat,endPoint=roots[450].Seat
    const gap=Math.hypot(endPoint[0]-start[0],endPoint[2]-start[2])
    const midpoint=[.5*(start[0]+endPoint[0]),2.24,.5*(start[2]+endPoint[2])]
    const exchangeView={eye:[.057,1.12,1],span:Math.max(gap+8.71,16.9,Math.abs(endPoint[2]-start[2])*1.5+10),center:midpoint}
    if(frames.length!==158 || frames.at(-1)!==510) throw Error("Incomplete Studio capture: "+frames.length)
    // Each replay follows the shard for the approach, then holds on the target.
    frames.splice(54,0,...Array.from({length:31},(_,k)=>232+k*2))
    frames.push(...Array.from({length:34},(_,k)=>666+k*2))
    if(!sheet)frames.push(...Array.from({length:61},(_,i)=>1200+i*2))
    const detail=process.argv.includes('--detail')
    const bloom=process.argv.includes('--bloom')
    const strike=focus||bloom||process.argv.includes('--strike')
    const sel=curtain?[1274,1282,1290,suffix==="Dawn"?1298:1294]:rite?[388,394,402,420]:strike?[60,64,398,402]:detail?[18,384,392,412]:[32,40,382,398]
    if(sheet)frames.splice(0,frames.length,...sel)
    if(bloom){
        const take=origin=>Array.from({length:20},(_,k)=>origin+k*2)
        frames.splice(0,frames.length,...take(46),...take(380))
    }
    if(inspect)frames.splice(0,frames.length,...(cut==='exchange'?[454,458,464,470]:[348,354,360,366]))
    if(reel)frames.splice(0,frames.length,...Array.from({length:40},(_,i)=>310+2*i),...Array.from({length:40},(_,i)=>432+2*i))
    const samples=frames.length*1470
    const args=['-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1088x612','-r','30','-i','pipe:0',
        ...Object.values(clips).flatMap(file=>['-i',file])]
    const mix=[],inputs=[]
    const toTick=shot=>shot>=1200?shot:shot>=666?shot-300:shot>=232&&shot<=292?shot-200:shot
    if(!sheet)for(const [t,key] of Object.keys(clips).entries()){
        const hits=frames.flatMap((frame,i)=>sounds.filter(s=>s.key===key&&s.tick===toTick(frame)&&!(frame>=232&&frame<=292&&key==='budFrost')).map(s=>({...s,i})))
        if(!hits.length)continue
        const ids=hits.map((v,i)=>'[s'+t+'x'+i+']')
        mix.push('['+(t+1)+':a]asplit='+hits.length+ids.join(''))
        for(const [k,{i,pitch,gain,slot,offset=0}] of hits.entries()){
            const ms=Math.max(0,round(i/30*1000+offset)),id='[a'+t+'x'+k+']'
            const accent=/^(exchangeCut|sixthFrost|lanceAttack|mirrorShatter)/.test(slot)
            const filter=accent?(suffix==='Night'?'bass=g=2.2,equalizer=f=1100:t=q:w=.7:g=-1.4,treble=g=-.9,':'bass=g=-3.6,equalizer=f=1100:t=q:w=.7:g=-.82,treble=g=1.31,'):''
            mix.push(ids[k]+'aresample=44100,asetrate='+round(44100*pitch)+',aresample=44100,'+filter+'volume='+gain+',adelay='+ms+',apad=whole_len='+samples+id)
            inputs.push(id)
        }
    }
    if(!sheet && !reel && !sounds.some(s=>s.tick>=1200))throw Error('missing recorded winner cues')
    if(!sheet)mix.push(inputs.join('')+'amix=inputs='+inputs.length+':duration=shortest:dropout_transition=0,volume='+inputs.length+',alimiter=limit=0.85,volume=0.82,afade=t=out:st='+(samples/44100-.087)+':d=0.08[a]')
    if(bloom)args.push('-map','0:v','-an','-c:v','libx264','-pix_fmt','yuv420p','-crf','12','-preset','veryfast',`V186-review/Bloom-${suffix}.mp4`)
    else if(sheet)args.push('-filter_complex','[0:v]scale=688:387,tile=2x2:padding=4:color=0x123752','-frames:v','1',inspect?`Frost-${cut}-${suffix}-V186.png`:curtain?`Frost-Finale-${suffix}-V186.png`:rite?`Frost-Mirror-${suffix}-V186.png`:strike?`Frost-Strike-${suffix}-V186.png`:detail?`Frost-Detail-${suffix}-V186.png`:`Frost-${suffix}-V186.png`)
    else args.push('-filter_complex',mix.join(';'),'-map','0:v','-map','[a]','-c:v','libx264','-pix_fmt','yuv420p','-preset','fast','-crf','15','-c:a','aac','-b:a','160k','-movflags','+faststart','-shortest',reel?`Frost-Rite-${suffix}-V186.mp4`:`Frost-${suffix}-V186.mp4`)
    const enc=cp.spawn(ff,args,{stdio:['pipe','ignore','inherit']})
    const end=events.once(enc,'close')
    for(const shot of frames){
        const final=shot>=1200,impact=!final&&(sheet?strike||shot>=392:shot>=232&&shot<=292||shot>=666),n=sheet?shot:toTick(shot)
        const pose=poses[n],base=roots[n],parts=[]
        for(const prefix of ['','Twin','Third','Film']){
            for(const mesh of (prefix==='Twin'||prefix==='Film'?twin:groups)){
                const cf=pose[prefix+mesh.name]
                if(cf) parts.push({...transform(mesh,cf),alpha:cf[15]})
            }
        }
        const close=n<=108&&!impact
        const widen=Math.max(0,Math.min(1,(n-397)/69)), drift=widen*widen*(3-2*widen)
        const view=close?{eye:[.478,.27,1],span:9.13,center:[1.14,2.077,0],backdrop:snow}:
            impact?{eye:[-.144,.491,1],span:10.044,center:[15.572,2.011,0]}:{eye:[.092,.697,1],span:25.31+4.2*drift,center:[7.33-1.14*drift,1.582,2.14-.94*drift]}
        if(!impact && !sheet && n>=374){
            // Track the live echo in the master shot, then widen for the
            // first swap. A separate replay shows the same volley at impact.
            const f=Math.max(0,Math.min(1,(n-420)/38))
            const d=f*f*(3-2*f)
            view.eye=[.02,.63,1]
            view.span=14.93+d*16.477
            view.center=[1.59+4.472*d,1.869,6.36-4.042*d]
            if(opposite){
                const shot=focusOnMirror(n)
                view.eye=shot.eye
                view.center=shot.center.map((v,i)=>v*(1-d)+[8.93,1.77,3.48][i]*d)
            }
        }
        if(impact && !sheet){
            const heavy=n>=356
            const p=Math.min(1,Math.max(0,(n-(heavy?369:32))/(heavy?21:24)))
            const x=heavy?3.18+12.41*p:3.35+12.24*p
            view.center=[x,2.294,heavy?(1-p)*3.953:0]
            view.eye=heavy?[-.092,.55,1]:[.074,.321,1]
            view.span=heavy?11.18:9.619
        }
        if(sheet){
            const options={
                18:{eye:[.781,.794,1],center:[-.122,1.94,0],span:9.32},
                384:{eye:[.211,.92,1],center:[9.39,2.61,2.4],span:11.36},
                392:{eye:[-.296,.67,1],center:[15.223,2.197,.1],span:10.071},
                412:{eye:[.12,.91,1],center:[15.93,2.079,.13],span:11.704},
                32:{eye:[.36,.38,1],center:[1.55,1.985,0],span:9.69},
                40:{eye:[-.13,.71,1],center:[5.787,2.669,0],span:9.57},
                382:{eye:[-.171,.46,1],center:[8.124,2.661,2.54],span:12.06},
                398:{eye:[-.155,.63,1],center:[15.789,2.08,.15],span:10.36}
            }
            Object.assign(view,rite?(opposite?focusOnMirror(n):{eye:[.011,.687,1],span:14.37,center:[1.379,2.091,6.383]}):strike?{eye:[-.067,.878,1],span:shot>120?11.36:8.221,center:[shot>120?16.4:15.461,2.297,.08]}:options[shot])
        }
        if(inspect||reel||!sheet&&n>=304&&n<374){
            const clip=n<400?sixth:exchangeView
            Object.assign(view,clip)
        }
        if(final){
            const target=base.Target, track=Math.min(1,Math.max(0,(n-1246)/25))
            const follow=track*track*(3-2*track)
            Object.assign(view,{eye:[-.166,.856,1],span:20.66-follow*4.15,center:[target[0]*(.626+follow*.356),2.04,target[2]*.6]})
            view.backdrop=frozen(view,Object.values(base))
            if(n<1268)practiceTarget(parts,transform,n,target)
        }else if(!close || sheet){
            view.backdrop=frozen(view,[...Object.values(base),[16.4,0,0]])
            practiceTarget(parts,transform,n)
        }
        const visible=(shots[n]||[]).filter(o=>o.a[3]<(close?10.6:29)&&o.shape)
        visible.sort((a,b)=>a.name==='GlacierGlass'?1:b.name==='GlacierGlass'?-1:a.a[18]-b.a[18])
        for(const o of visible){
            const src=optics[o.shape]
            if(src)parts.push({...transform(src,o.a),alpha:o.a[18]})
            else parts.push(o.shape==='Ball'?sphere(o.a,o.name,transform):facet(o,transform))
        }
        for(const {a} of (arcs[n]||[])) if(Math.min(a[0],a[9])<(close?11:29)) parts.push(ribbon(a,view.eye))
        for(const a of (fog[n]||[]))mist(parts,a,view.eye)
        grid.preview({parts},0,'cast',view)
        const bytes=Buffer.from(grid.pixels.subarray(238*1088*3,850*1088*3))
        if(!enc.stdin.write(bytes))await events.once(enc.stdin,'drain')
    }
    enc.stdin.end()
    const [status]=await end
    if(status)throw Error('ffmpeg exited '+status)
    console.log('Wrote Frost-V186 preview from '+frames.length+' sampled frames')
}

// An equal-camera comparison using the two independent Studio takes.
// Draw the actual skinned meshes, charges, light streaks and mist at tick 8.
async function compare(day) {
    process.env.WINTER_FORM='2'
    delete process.env.FROST_CAPTURE
    delete require.cache[require.resolve('./review-frost-v186.cjs')]
    const night=await require('./review-frost-v186.cjs')()
    const faceOptions=process.argv.includes('--pair')?[false,true]:[process.argv.includes('--face')]
    for(const face of faceOptions){
    const pair=require('./render-frost-v186.cjs')(2,1,668)
    for(const [index,data] of [day,night].entries()){
        const {groups,optics,poses,shots,arcs,fog,transform}=data
        const frame=8,pose=poses[frame]
        const parts=groups.filter(m=>pose[m.name]).map(m=>({...transform(m,pose[m.name]),alpha:pose[m.name][15]}))
        const view={center:[-.126,2.152,0],span:5.724,eye:face?[1.487,.398,1]:[.795,.274,1]}
        view.backdrop=(buf,depth,w,foot,scale)=>{
            const tint=index?[9,19,51]:[30,69,117]
            const cold=index?[105,174,238]:[150,222,244]
            for(let j=0;j<w;j++)for(let i=0;i<w;i++){
                const x=i/w,y=j/w
                const h=.725+.009*sin(13*x)+.013*cos(24*x)
                const u=(i-foot[0])/scale,v=(j-foot[1])/scale
                let haze=.13+.58*exp(-6.47*((x-.47)**2+(y-.491)**2))+.1*y
                const aurora=.207+.134*sin(3.29*x)+.06*cos(5.01*x)
                haze+=.083*exp(-28*(y-aurora)**2)*(.6+.38*cos(18*x-14*y)+.14*sin(84*x))
                if(y>h)haze+=.126*exp(-6.49*(y-h))+.012*sin(195*y+sin(18*x))
                const ring=Math.hypot(u,v*4.087)
                haze+=.245*exp(-3600*(ring-1.692)**2)+.123*exp(-5370*(ring-1.82)**2)
                haze-=.362*exp(-.8*u*u-v*v*14)
                const p=3*(i+w*index+2*w*j)
                const noise=.0095*sin(317*i+j*169)*cos(.91*i-39*j)
                for(let c=0;c<3;c++)buf[p+c]=Math.min(255,Math.max(0,tint[c]+(haze+noise)*(cold[c]-tint[c])))
            }
            for(let n=1;n<132;n++){
                const x=w*((n*.618033+index*.416)%1),y=w*((n*.312192141+n*n*.321876)%1)
                const r=n%13===0?12:n%8===0?6:2
                for(let i=-r;i<=r;i++)for(let j=-r;j<=r;j++){
                    const u=Math.floor(x+i),v=Math.floor(y+j)
                    if(u<0||v<0||u>=w||v>=w)continue
                    const p=3*(u+w*index+2*w*v)
                    const q=.72*exp(-2*(i*i+j*j)/(r*r)-.34*Math.min(i*i,j*j))
                    for(let c=0;c<3;c++)buf[p+c]=round(buf[p+c]+(247-buf[p+c])*q)
                }
            }
        }
        for(const o of shots[frame]||[]){
            const src=optics[o.shape]
            if(src)parts.push({...transform(src,o.a),alpha:o.a[18]})
            else parts.push(o.shape==='Ball'?sphere(o.a,o.name,transform):facet(o,transform))
        }
        for(const {a} of arcs[frame]||[])parts.push(ribbon(a,view.eye))
        for(const a of fog[frame]||[])mist(parts,a,view.eye)
        pair.preview({parts},index,'cast',view)
    }
    pair.png(face?'Frost-Face-V186.png':'Frost-Forms-V186.png')
    }
}

// Reproduce only the swan and its attached frost at a single 60 Hz sample.
// The horizontal bands behind it make it easy to check how much is see-through.
async function iceStudy(){
    const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
    const lua=await new LuaFactory().createEngine()
    const frame=366, palette=['Dawn','Night']
    const inputs=[]
    const tiles=[]
    const angles=process.argv.includes('--angles')
    for(const side of palette)for(const rev of [181,182]){
        const src=fs.readFileSync((rev===181?'V186-review/base/':'')+'src/GardenSkin.luau','utf8')
        const models=await lua.doString('local function dofile()\n'+fs.readFileSync('src/PlantShape.luau','utf8')+'\nend\nlocal function loadSkin()\n'+src+'\nend\nlocal m={} for _,b in ipairs(loadSkin().winterFX('+(side==='Night')+')) do if b.name:match("Cygnus$") or b.name:match("FlightWing$") or b.name:match("FrostShard$") then m[b.name]=b end end return m')
        const log='studio-frost-ready-'+side+'.v'+rev+'.log'
        const lines=fs.readFileSync(log,'utf8').split(/\r?\n/).filter(l=>l.includes(' 366 ') && l.startsWith('FROST'))
        for(const orientation of (angles?[0,1,2]:[0])){
            const eye=orientation===0?[-.021,.887,1]:orientation===1?[.757,.6,1]:[-.282,.24,-1]
            const parts=[]
            let count=0, center
            for(const line of lines) {
                const [kind,tick,id,...values]=line.trim().split(/[,\s]+/)
                if(+tick!==frame)continue
                const a=values.map(Number)
                if(kind==='FROSTSHOT'){
                    const [key,label]=id.split('_')
                    if(!['CrownSwan','IceFlight','SnowFilament','ThroatCrystal','MeltFleck'].includes(label))continue
                    parts.push({...capture.transform(models[key],a),alpha:a[18]})
                    if(label==='CrownSwan')center=[16.4,a[4]+.106,-1.099]
                    if(label==='CrownSwan'||label==='IceFlight')count++
                }else if(kind==='FROSTARC' && /^(Rime(Throat|Belly|Hook|Eddy|Pinion|Vein)|GlidingWing|FrostPrism)$/.test(id)){
                    parts.push(ribbon(a,eye))
                }else if(kind==='FROSTFOG' && a[0]>12 && a[1]>3.51) mist(parts,a,eye)
            }
            if(count!==3||!center)throw Error('missing recorded pose')
            grid.preview({parts},0,'cast',{eye,span:8.94,center,backdrop(buf,depth,w){
                depth.fill(-1e4)
                for(let y=0;y<w;y++)for(let x=0;x<w;x++){
                    const u=x/w,v=(y-238)/612,i=(y*w+x)*3
                    const ray=.52+.48*cos(8.8*v+3*u)
                    const rad=exp(-4*((u-.5)**2+(v-.565)**2))
                    const a=v+.24*(u-.5)-.033*sin(6*u)
                    const wave=(.39+.61*rad)*(exp(-170*(a-.57)**2)+.31*exp(-2800*(a-.424)**2))
                    const light=rad+.3*ray+.586*wave
                    buf[i]=5+16*light;buf[i+1]=15+37*light;buf[i+2]=38+52*light
                }
            }})
            inputs.push(Buffer.from(grid.pixels.subarray(238*1088*3,850*1088*3)))
            tiles.push((side==='Dawn'?'白昼':'永夜')+'  ·  '+(rev===181?'调整前':'冰晶流光'))
        }
    }
    lua.global.close()
    const label=tiles.map((text,n)=>"drawtext=fontfile='C\\:/Windows/Fonts/msyhbd.ttc':fontsize=29:fontcolor=0xd3eeff:x=37:y=31:text='"+text+"':enable='eq(n,"+n+")'").join(',')
    const fmt=angles?'scale=448:252,tile=3x4:padding=4:color=0x375b7b':'scale=688:387,tile=2x2:padding=4:color=0x375b7b'
    const out=angles?'V186-review/swan-angles.png':'Frost-Swan-V186.png'
    const r=cp.spawnSync(ff,['-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1088x612','-r','30','-i','pipe:0','-vf',label+','+fmt,'-frames:v','1',out],{input:Buffer.concat(inputs),stdio:['pipe','inherit','inherit']})
    if(r.status!==0)throw Error('study failed')
    console.log('Saved '+out)
}
if(process.argv.includes('--ice'))iceStudy().catch(e=>{console.error(e);process.exitCode=1})
else capture().then(async data=>{
    if(process.argv.includes('--cards')){
        const lines=fs.readFileSync('studio-frost-ready-cards.v186.log','utf8').split(/\r?\n/)
        const geometry=Object.fromEntries([...data.groups,...data.twin].map(g=>[g.name,g]))
        const snapshots=[]
        const headings=[]
        for(const i of [1,2])for(const state of [0,1]){
            const parts=[]
            const names=Object.fromEntries(((i===2)===(suffix==='Night')?data.groups:data.twin).map(g=>[g.name,g]))
            for(const l of lines){
                if(!l.startsWith('CARD '+i+' '+state+' '))continue
                const [,,,id,name,...v]=l.trim().split(/[\s,]+/)
                const a=v.map(Number)
                if(a.length!==19 || !a.every(Number.isFinite))throw Error('Invalid pose '+l)
                if(id==='Ball')parts.push(sphere(a,'GlacierGlass',data.transform))
                else{
                    const g=names[id]||data.optics[id]||geometry[id]
                    if(!g)throw Error('No geometry '+id)
                    parts.push({...data.transform(g,a),alpha:a[18]})
                }
            }
            if(parts.length<20)throw Error('Incomplete pose '+i+' '+state)
            const grid=require('./render-frost-v186.cjs')(1,1,544)
            const eye=[.377,.66,1]
            grid.preview({parts},0,'cast',{eye,span:9.95,center:[.49,2.21,0]})
            snapshots.push(Buffer.from(grid.pixels.subarray(200*1088*3,888*1088*3)))
            headings.push((i===1?'白昼':'永夜')+'  ·  '+(state===0?'资源未就绪':'自动恢复后'))
        }
        const label=headings.map((txt,n)=>"drawtext=fontfile='C\\:/Windows/Fonts/msyhbd.ttc':x=28:y=24:fontsize=32:box=1:boxborderw=10:fontcolor=0xffffff:boxcolor=0x163858@0.82:text='"+txt+"':enable='eq(n,"+n+")'").join(',')
        const proc=cp.spawnSync(ff,['-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1088x688','-r','30','-i','pipe:0','-vf',label+',scale=688:435,tile=2x2:padding=4:color=0x14385c','-frames:v','1','Frost-Recovery-V186.png'],{input:Buffer.concat(snapshots),stdio:['pipe','inherit','inherit']})
        if(proc.status!==0)throw Error('Card rendering failed')
        console.log('Saved Frost-Recovery-V186.png')
        return
    }
    if(process.argv.includes('--sequence') || process.argv.includes('--inspect')){
        if(process.argv.includes('--sequence') && suffix==='Dawn')capture.poses(data)
        await movie(data,true)
        await movie(data,true,false,false,true)
        await movie(data,true,false,false,false,'exchange')
        await movie(data,true,false,false,false,'chill')
        await movie(data,true,true)
        await movie(data,true,false,true)
        if(process.argv.includes('--sequence')){
            await movie(data,false,false,false,false,'reel')
            await movie(data,false)
        }
        return
    }
    if(process.argv.includes('--bloom'))return movie(data,true)
    if(process.argv.includes('--compare'))return compare(data)
    if(process.argv.includes('--follow')){await movie(data,true,true);await movie(data,false);return}
    if(process.argv.includes('--curtain'))return movie(data,true,false,true)
    if(process.argv.includes('--proof')){
        capture.poses(data)
        await movie(data,true)
        await movie(data,true,true)
        return
    }
    if(process.argv.includes('--bundle')){
        capture.poses(data)
        await movie(data,true)
        await movie(data,true,true)
        await movie(data,true,false,true)
        await movie(data,true,false,false,true)
        await movie(data,false)
    }else await movie(data,process.argv.includes('--sheet'),process.argv.includes('--rite'))
}).catch(e=>{console.error(e);process.exitCode=1})
