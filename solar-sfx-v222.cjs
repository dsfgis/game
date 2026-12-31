const fs=require('node:fs'),cp=require('node:child_process'),path=require('node:path'),assert=require('node:assert/strict')
const root=__dirname+'/Audio-V222/',read=f=>fs.readFileSync(f),S=44100,n=t=>Math.round(S*t)
process.chdir(__dirname)
const lib=new Map(),wav=f=>{if(lib.has(f))return lib.get(f);let b=read(f),i=b.indexOf('data'),a=Float64Array.from({length:b.readUInt32LE(i+4)/2},(_,k)=>b.readInt16LE(i+8+k*2)/32768);lib.set(f,a);return a}
function save(name,x){
 const b=Buffer.alloc(44+2*x.length)
 b.write('RIFF');b.writeUInt32LE(b.length-8,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(S,24);b.writeUInt32LE(S*2,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(2*x.length,40)
 for(let i=0;i<x.length;i++){assert(Math.abs(x[i])<1);b.writeInt16LE(Math.round(x[i]*32767),44+2*i)}
 fs.writeFileSync(root+name+'.wav',b)
}
const ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
const sha=f=>require('crypto').createHash('sha256').update(read(f)).digest('hex')
const manifest=__dirname+'/solar-sfx-v222.json'
if(process.argv.includes('--check-bank')){
 const checks=JSON.parse(read(manifest))
 assert.equal(Object.keys(checks).length,29)
 assert.equal(fs.readdirSync(root).filter(f=>f.endsWith('.wav')).length,29)
 for(const [f,h] of Object.entries(checks)){
   assert.equal(sha(root+f),h,f)
   let b=read(root+f)
   assert.equal(b.readUInt16LE(22),1);assert.equal(b.readUInt32LE(24),S);assert.equal(b.readUInt16LE(34),16)
   let x=wav(root+f)
   assert(x.length>2000&&x.some(v=>v>.01)&&x.every(v=>Math.abs(v)<.999),f)
   if(/Hold|Flight/.test(f))assert(Math.abs(x[0]-x.at(-1))<.01,'loop edge '+f)
   if(f.includes('Spring'))assert(x.slice(0,n(.025+.02*Number(f.at(-5)))-2).every(v=>v===0),'truncated lead '+f)
 }
 console.log('PASS 29 V222 mono 44.1 kHz PCM hashes, levels, compression leads and loop edges')
 process.exit(0)
}
fs.mkdirSync(root,{recursive:true})
const ease=v=>v<=0?0:v>=1?1:v*v*(3-2*v),amp=v=>10**(v/20)
function lp(x,f){let prev=0,k=1-Math.exp(-2*Math.PI*f/S);return x.map(a=>prev+=(a-prev)*k)}
function paint(x,low,mid,high){let l=lp(x,210),b=lp(x,2100),d=lp(x,7400);return x.map((s,i)=>low*l[i]+(b[i]-l[i])*mid+(d[i]-b[i])*high+(s-d[i])*high*.38)}
const originals=["C:/Users/dsfgi/Documents/xwechat_files/wxid_dpmtgzudoe4722_621b/msg/video/2026-12/68d7e2bc8c0835267ded91dd76e6c8b8.mp4","C:/Users/dsfgi/Documents/xwechat_files/wxid_dpmtgzudoe4722_621b/msg/video/2026-12/1c5a2e2d9ee24be102329569e1e92a36.mp4","C:/Users/dsfgi/Documents/xwechat_files/wxid_dpmtgzudoe4722_621b/msg/video/2026-12/e0b085e84cddd7436a621db7b4009fbe.mp4"]
function cut(id,i,at,d,len,rate){
 const raw=cp.execFileSync(ff,['-loglevel','error','-i',process.env.SOLAR_VIDEO_DIR?path.join(process.env.SOLAR_VIDEO_DIR,path.basename(originals[i])):originals[i],'-ss',String(at),'-t',String(d),'-vn','-ac','1','-ar','44100','-f','f32le','-'])
 const x=paint(Float64Array.from(new Float32Array(raw.buffer,raw.byteOffset,raw.length/4)),.6,1,.54)
 const y=Float64Array.from({length:n(len)},(_,k)=>{let t=k/S,j=t*S*rate,i=Math.floor(j);return ((x[i]||0)*(1-j+i)+(x[i+1]||0)*(j-i))*ease(t/.06)*ease((len-t)/.24)})
 const rms=Math.sqrt(y.reduce((v,j)=>v+j*j,0)/y.length)
 lib.set('Audio-V221/sun'+id+'.wav',y.map(x=>x*.152/rms))
}
cut('Breeze',1,.52,1.04,1.21,.83)
cut('Cinders',2,1.05,1.35,1.21,1.08)
cut('Flare',0,2.44,1.13,1.35,.763)

// B is a set of responses to gameplay, never the rendered reference played back.
// Keep the audition's filter curves, reflection taps and sample cuts per cue.
// Additional layers are pre-scaled by the nominal gain of their owning event.
// This preserves the mix at default gain, yet ducking still affects the whole cue.
const impulse=[[17,.085],[29,.059],[44,-.045],[57,.05],[72,.036],[91,-.028],[117,.021],[134,.011]]
const colours={heat:[1,.88,.57], air:[1,.99,.63], rail:[1.02,1.01,.76], hit:[1.1,.99,.60]}
const breath=t=>ease(t/.14)*(.87+.067*Math.cos(t*3.77)+.036*Math.sin(t*5.43))
const clip=(name,version=221)=>wav('Audio-V'+version+'/sun'+name+'.wav')
function voice(k){
 const base=clip(k),loop=k==='Hold'||k==='Flight',i=Number(k.at(-1))
 const size=loop?base.length:Math.ceil(Math.max(base.length/S, k==='Draw'?2.155:k.startsWith('Fire')?1.48:k.startsWith('Spring')?1.04:k==='Seal'?1.37:0)*S)+n(.14)
 const pad=loop?n(.19):0
 const mix=new Float64Array(size+pad)
 function add(bus,name,gain,speed=1,off=0,start=0,version=221,shape=null){
    const src=clip(name,version), data=new Float64Array(mix.length)
    for(let j=loop?-pad:n(start);j<size;j++){
        let v=(j-n(start))*speed+S*off
        if(!loop&&v>=src.length)break
        v=(v%src.length+src.length)%src.length
        const a=Math.floor(v),b=(a+1)%src.length
        data[j+pad]=(src[a]+(src[b]-src[a])*(v-a))*gain*(shape?shape((j-n(start))/S):1)
    }
    const w=paint(data,...colours[bus])
    for(let j=0;j<w.length;j++)mix[j]+=w[j]
 }
 let nominal=1
 if(k==='Draw'){
   nominal=.472
   add('heat',k,.42)
   add('heat','Breeze',.134/nominal,.94,0,.05)
   add('heat','Cinders',.157/nominal,1,0,.13)
   add('heat','Flare',.198/nominal,.92,0,.21)
   add('heat','Hold',.14/nominal,.86,.56,.05,221,breath)
 }else if(k==='Hold'||k==='Step'||k==='Latch'){
   nominal=k==='Hold'?.265:k==='Step'?.364:.429
   add('heat',k,k==='Hold'?1.25:.56)
 }else if(k==='Rush'||k==='Flight'){
   nominal=k==='Rush'?.346:.17
   add('air',k,k==='Rush'?.63:1.26)
 }else if(k.startsWith('Fire')){
   nominal=[0,.483,.569,.655][i]
   const pitch=[0,1.003,1.006,1][i]
   add('air',k,.65)
   add('air','Flight',.178/nominal,.83/pitch,.34)
   add('air','Flare',.265/nominal,1.38/pitch)
 }else if(k.startsWith('Bank')){
   nominal=[0,.455,.502,.549][i]
   add('rail',k,.55)
 }else if(k.startsWith('Spring')){
   nominal=[0,.478418065125,.55724505984,.68183383851][i]
   const lead=.025+.02*i
   add('rail',k,.20)
   add('rail',k,.52,1,0,0,216)
   add('air','Flare',.19/nominal,1.02+i*.19,.22,lead)
   add('air','Rush',(.068+i*.034)/nominal,.84+.105*i,0,lead)
 }else if(k.startsWith('Seal')){
   nominal=k==='Seal'?.542:i===2?.594:.646
   add('hit',k,.87)
   if(k==='Seal'){
     add('hit','Cinders',.188/nominal,1/1.047)
     add('hit','Flare',.29/nominal,1.08/1.047)
   }
 }else if(k==='Pierce'){
   nominal=.94168
   add('hit',k,.72)
   add('hit','Breach',.19/nominal,.9/.968,0,.028*.968)
 }else{
   nominal=({Salvo:.56,Brake:.308,Hit1:.68,Hit2:.79,Hit3:.963,Breach:.384})[k]||.55
   add('hit',k,k==='Salvo'?.43:.66)
 }
 const taps=lp(mix,4050)
 for(const [ms,g] of impulse){
    const lag=n(ms/1000)
    for(let j=lag;j<mix.length;j++)mix[j]+=1.21*g*taps[j-lag]
 }
 // Periodic pre-roll includes the full tap network. Never fade a loop boundary.
 // On a one-shot the last few samples are ramped down after the reflections.
 const a=1.06*nominal
 return mix.slice(pad).map((x,j)=>amp(1.4)*Math.tanh(x*a)/a*(loop?1:ease((size-j-1)/n(.012))))
}
const report={}
for(const file of fs.readdirSync('Audio-V221').filter(f=>/^sun\w+\.wav$/.test(f)).sort()){
 const k=file.slice(3,-4)
 if(k==='Pyre')fs.copyFileSync('Audio-V221/'+file,root+file)
 else{
    const data=voice(k)
    save('sun'+k,data)
 }
 report[file]=sha(root+file)
}
assert.equal(Object.keys(report).length,29)
fs.writeFileSync(manifest,JSON.stringify(report,null,2)+'\n')
console.log('Printed and indexed 29 event cues for B')
