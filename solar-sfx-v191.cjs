// Offline foley edit. Original project recordings, mono 44.1 kHz. No V190 shots.
const fs=require('node:fs'),cp=require('node:child_process'),assert=require('node:assert/strict')
const ff=require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const src={boom:'105/droneBlast',jet:'78/diveTorch',coal:'78/popTorch',flame:'41/burn',whip:'120/drillGust',
 snap:'119/drillBreach',zip:'119/drillZip',shell:'45/crack',tap:'41/hit',glass:'141/aceCut'}
const cache={},sr=44100,dir='Audio-V191/',check=process.argv.includes('--verify')
if(!check)fs.mkdirSync(dir,{recursive:true})
const {sin,cos,exp,PI,tanh,min,max,abs,sqrt,round,floor,log10}=Math
const frame=t=>round(t*sr),sat=t=>max(0,min(1,t))
const raised=t=>.5-.5*cos(PI*sat(t))
function source(id){
 if(cache[id])return cache[id]
 const v=cp.execFileSync(ff,['-v','error','-i','Audio-V'+src[id]+'.wav','-ac','1','-ar','44100','-f','f32le','-'])
 return cache[id]=new Float32Array(v.buffer,v.byteOffset,v.length/4)
}
function peak(x){let h=0;for(const y of x) h=max(h,abs(y));return h||1e-6}
function rms(x){return sqrt(x.reduce((p,q)=>p+q*q,0)/x.length)}
function make(id,len,top,shape){
 const a=new Float64Array(frame(len))
 // Nonlinear tape read, raised cosine detail windows. End frequency ratio controls exit direction.
 function take(key,inTime,at,dur,rate,amp,rise,fall,end=rate,hp=40,lp=13300){
  let l=0,b=0
  const raw=source(key),v=new Float64Array(frame(dur)),p=1-exp(-2*PI*lp/sr),q=1-exp(-2*PI*hp/sr)
  for(let i=0;i<v.length;i++){
   const t=i/sr,ix=frame(inTime)+i*(rate+(end-rate)*t/dur*.5),n=floor(ix)
   const m=((raw[n]||0)*(1-ix+n)+(raw[n+1]||0)*(ix-n))
   b+=(m-b)*q;l+=(m-b-l)*p
   v[i]=l*raised(t/rise)*raised((dur-t)/fall)
  }
  const gain=amp/max(.019,rms(v))
  for(let j=frame(at),i=0;i<v.length&&j<a.length;j++,i++)a[j]+=v[i]*gain
 }
 // Rounded pressure wave, with separate attack and resonant body.
 function thump(t0,length,f0,f1,power,atk=.009){
  for(let i=frame(t0);i<min(a.length,frame(t0+length));i++){
   let t=(i-frame(t0))/sr,r=length*.19,phase=2*PI*(f1*t+(f0-f1)*r*(1-exp(-t/r)))
   a[i]+=power*raised(t/atk)*raised(1-t/length)*(.8*sin(phase)+.24*sin(phase*2.01)+.15*sin(phase*3.03))
  }
 }
 shape(take,thump)
 let last=0
 const x=a.map((v,i)=>{last+=(v-last)*.004;return tanh((v-last)*.81)*raised(i/23)*raised((a.length-i-1)/frame(.024))})
 let mult=top/peak(x)
 const pcm=x.map(v=>v*mult)
 const b=Buffer.alloc(44+pcm.length*2)
 b.write('RIFF');b.writeUInt32LE(b.length-8,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(sr,24);b.writeUInt32LE(sr*2,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(b.length-44,40)
 let energy=0,ms90=0,peakBlock=0,peakMs=0,total=pcm.length*rms(pcm)**2
 for(let i=0;i<pcm.length;i++){
  b.writeInt16LE(round(pcm[i]*32767),44+i*2)
  energy+=pcm[i]**2
  if(!ms90&&energy>=.9*total)ms90=round(i*1000/sr)
  if(i%441===0){let strength=rms(pcm.slice(i,i+441)); if(strength>peakBlock){peakBlock=strength;peakMs=i/441*10}}
 }
 assert(pcm[0]===0&&pcm.at(-1)===0&&peak(pcm)<.96&&peakBlock>.034,id)
 if(id==='sunHit3'||id==='sunBreach')assert(ms90>150&&peakMs>=10,id)
 if(check)assert.deepEqual(fs.readFileSync(dir+id+'.wav'),b)
 else fs.writeFileSync(dir+id+'.wav',b)
 console.log(id,round(len*1000)+'ms', 'peak at',peakMs,'ms',round(20*log10(peakBlock))+'dB','90% energy',ms90+'ms')
}
make("sunDraw",.405,.53,(f,b)=>{
 f('flame',.51,0,.405,-.63,.17,.24,.093,-1.31,105)
 f('jet',.015,.026,.369,.67,.13,.228,.089,1.32,150)
 f('zip',.04,.077,.3,.58,.027,.19,.07,1.19,1800)
})
make("sunLatch",.221,.55,(f,b)=>{
 f('glass',.008,0,.125,.82,.135,.003,.091,1.07,1270)
 f('coal',0,0,.219,.92,.126,.009,.147,1.31,155)
 b(.004,.177,1170,765,.088)
})
for(let k=1;k<=3;k++){
 const len=[0,.193,.283,.366][k]
 make("sunFire"+k,len,.61+.057*k,(f,b)=>{
  f('tap',0,0,.087,1.07,.115,.002,.047,1.25,175)
  f('coal',.006,.002,len*.86,1.55-.14*k,.142,.009,.11+.03*k,1.14-.129*k,74)
  f('flame',.095,.013,len-.013,1.68,.104,.024,.1+.038*k,1.26-.11*k,444)
  f('shell',.105,.021,len*.59,1.43,.035,.016,.1,1.12,2930)
  b(.003,len*.62,370-37*k,179-29*k,.277+.041*k,.006)
 })
}
make('sunRush',.298,.635,(f,b)=>{
 f('jet',.289,0,.285,1.49,.133,.019,.171,.53,161)
 f('whip',.067,.017,.276,1.83,.139,.033,.148,.7,521)
 f('flame',.188,.011,.278,1.29,.076,.056,.149,.83,1956)
})
for(let k=1;k<=3;k++){
 const len=[0,.207,.185,.148][k]
 make('sunBank'+k,len,.57+k*.042,(f,b)=>{
  f('snap',.018+.019*k,0,.082,.95+.17*k,.122,.002,.061,.83,453)
  f('glass',.005,0,.068,1.08+.123*k,.048,.003,.041,1.4,1702)
  f('whip',.076,.011,len-.011,.81+.43*k,.134,.014,.11,1.12+.22*k,504)
  f('jet',.352,.008,len-.01,.92+.17*k,.082,.028,.11,1.94,206)
  f('shell',.041+.017*k,.019,len-.021,1.3,.053,.011,.092,1.68,2762)
  b(.003,.095,513+175*k,152+81*k,.172,.003)
 })
}
for(let k=1;k<=3;k++){
 const len=[0,.253,.437,.635][k]
 make("sunHit"+k,len,.75+k*.057,(f,b)=>{
  f('snap',.049,0,.089,1.07,.152,.001,.062,1.08,227)
  f('boom',.008,.013,len-.018,1.78-.26*k,.144,.015,.19+.084*k,1.23-.179*k,42)
  f('flame',.124,.025,len-.025,1.82-.24*k,.111,.042,.135+.087*k,1.06-.095*k,346)
  f('shell',.063,.042,len-.053,1.21,.041,.034,.17,.83,2346)
  b(.005,.079+.046*k,279-14*k,134-20*k,.49,.009)
  if(k>1)f('boom',.351,.078,len-.105,.81,.043,.061,.246,1.09,212)
 })
}
make('sunBreach',.69,.816,(f,b)=>{
 f('shell',.025,.025,.243,1.33,.096,.024,.139,.83,1825)
 f('boom',.039,.049,.619,.68,.209,.044,.363,.91,45)
 f('jet',.22,.066,.456,1.42,.094,.063,.29,.54,264)
 f('boom',.42,.18,.486,1.31,.064,.07,.307,1.24,946)
 b(.052,.384,136,55,.372,.044)
})
make('sunSalvo',.222,.632,(f,b)=>{
 f('whip',.091,0,.19,1.72,.12,.019,.122,1.12,532)
 f('coal',.01,0,.207,1.48,.153,.004,.12,1.28,110)
 b(.005,.14,539,214,.284)
})
make('sunSeal',.32,.702,(f,b)=>{
 f('glass',.002,.009,.121,.99,.092,.005,.08,1.18,1125)
 f('boom',.027,0,.307,1.61,.103,.01,.196,1.13,213)
 f('flame',.19,.025,.287,1.65,.145,.047,.182,.72,172)
 b(.009,.232,437,191,.15)
})
