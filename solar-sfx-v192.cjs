// Offline foley edit. Original project recordings, mono 44.1 kHz. No V190 shots.
const fs=require('node:fs'),cp=require('node:child_process'),assert=require('node:assert/strict')
const ff=require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const src={boom:'105/droneBlast',jet:'78/diveTorch',coal:'78/popTorch',flame:'41/burn',whip:'120/drillGust',
 snap:'119/drillBreach',zip:'119/drillZip',shell:'45/crack',tap:'41/hit',glass:'141/aceCut'}
const cache={},sr=44100,dir='Audio-V192/',check=process.argv.includes('--verify')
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
 if(id==="sunBreach"){
  // Concentrate the front 62-96 ms while allowing the tail below it to decay naturally.
  for(let i=0;i<a.length;i++){
   const t=i/sr
   a[i]*=(.62+.83*raised((t-.044)/.021))*(1-.65*raised((t-.082)/.056))
  }
 }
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
 if(id==='sunBreach')assert(peakMs>=60&&peakMs<=100,'pressure front alignment')
 if(id.startsWith('sunBank'))assert(peakMs<=40,id)
 if(check)assert.deepEqual(fs.readFileSync(dir+id+'.wav'),b)
 else fs.writeFileSync(dir+id+'.wav',b)
 console.log(id,round(len*1000)+'ms', 'peak at',peakMs,'ms',round(20*log10(peakBlock))+'dB','90% energy',ms90+'ms')
}
// Shape a low displacement pulse and a separately windowed, non-tonal air burst.
// This edit keeps the project samples as the transient and the vocal texture of the fire.
make("sunDraw",.381,.438,(f,b)=>{
 f('flame',.494,0,.381,-.57,.136,.164,.089,-1.12,140,6700)
 f('jet',.018,.023,.326,.57,.156,.209,.097,1.36,100,5600)
 f('whip',.099,.066,.275,.61,.047,.165,.088,1.28,580)
 b(.169,.185,51,135,.066,.119)
})
make("sunLatch",.154,.54,(f,b)=>{
 f('tap',0,0,.067,1.09,.152,.002,.049,1.24,95)
 f('glass',.008,.001,.114,.88,.089,.004,.087,1.19,1480)
 f('coal',0,.009,.143,1.12,.126,.005,.103,1.63,235)
 b(.001,.108,417,84,.231,.004)
})
for(let k=1;k<=3;k++){
 const len=[0,.178,.251,.381][k]
 make("sunFire"+k,len,.596+.053*k,(f,b)=>{
  f('tap',.008,0,.064,1.17,.109,.001,.052,1.38,156)
  f('coal',.005,.001,len*.77,1.63-.207*k,.144,.003,.071+.031*k,1.26-.138*k,111)
  f('snap',.037,.004,.056,1.26-.13*k,.096,.004,.043,1.06,920)
  f('flame',.113,.016,len-.016,1.43,.108,.013,.061+.073*k,1.02-.105*k,352,6890)
  if(k>=2)f('boom',.048,.002,.183,1.37-.164*k,.108,.006,.142,.845,55,1800)
  b(.002,.063+.043*k,254-22*k,119-18*k,.202+.061*k,.005)
 })
}
make("sunRush",.289,.59,(f,b)=>{
 f('whip',.093,0,.162,.72,.154,.012,.12,2.25,273,8300)
 f('jet',.178,.003,.276,1.82,.152,.018,.204,.69,192,7070)
 f('flame',.25,.026,.26,.92,.071,.041,.177,1.23,841)
})
// Impact on the rail and the travelling spray have distinct attacks.
for(let k=1;k<=3;k++){
 const len=[0,.194,.17,.137][k]
 make('sunBank'+k,len,.634+.043*k,(f,b)=>{
  f('tap',.002,0,.056,1.18+.084*k,.134,.001,.045,.95,149)
  f('shell',.062+.014*k,.002,.066,1.25,.103,.002,.051,1.48,950)
  f('snap',.049,.001,.072,.89+.106*k,.156,.003,.061,1.22,204)
  f('whip',.08,.019,len-.019,.79+.17*k,.129,.019,.072,1.54+.29*k,320,8080)
  if(k===1)f('coal',.005,.01,.155,1.62,.096,.003,.118,1.34,450)
  if(k===2)f('boom',.075,.008,.151,1.5,.143,.008,.099,1.2,56,2450)
  if(k===3){
    f('jet',.192,.025,.106,1.89,.165,.014,.068,.62,290)
    f('glass',.007,.003,.058,1.14,.092,.003,.042,1.82,2800)
  }
  b(.001,.073+.01*k,318+56*k,92+14*k,.37+.029*k,.003)
 })
}
for(let k=1;k<=3;k++){
 const len=[0,.216,.396,.604][k]
 make("sunHit"+k,len,.706+.061*k,(f,b)=>{
  f('shell',.052,.001,.086,1.11,.123,.001,.071,1.21,873)
  f('tap',.001,0,.049,1.21,.109,.002,.035,.831,95,4700)
  f('boom',.01,.005,len-.011,1.69-.24*k,.193,.008,len*.78,1.31-.201*k,48,4390)
  f('flame',.091,.027,len-.028,1.62-.225*k,.112,.02,.11+.092*k,1.16-.113*k,298)
  f('snap',.051,.005,.092,.965,.129,.004,.064,.734,367)
  b(.004,.088+.042*k,220-17*k,116-17*k,.427,.006)
  if(k>1)f('coal',.065,.091,len-.111,1.15,.061,.019,.197,.85,228)
  if(k===3)f('boom',.277,.127,.466,.732,.089,.047,.368,.63,45,1860)
 })
}
make("sunBreach",.713,.829,(f,b)=>{
 f('snap',.037,.046,.115,.81,.139,.009,.082,.78,286)
 f('shell',.051,.049,.176,1.24,.106,.017,.124,1.32,1143)
 f('boom',.054,.046,.361,.861,.23,.017,.278,.617,49,3460)
 f('jet',.096,.052,.283,.964,.129,.022,.218,.72,170)
 f('boom',.225,.107,.603,.68,.092,.039,.466,.55,38,1530)
 f('flame',.152,.14,.556,.812,.071,.029,.463,.671,227)
 b(.055,.206,155,55,.534,.012)
 b(.093,.366,103,49,.224,.031)
})
make('sunSalvo',.174,.59,(f,b)=>{
 f('whip',.094,0,.154,1.39,.124,.011,.128,1.96,816)
 f('coal',.014,.007,.162,1.5,.18,.004,.122,1.08,186)
 b(.004,.118,328,124,.25,.005)
})
make('sunSeal',.259,.676,(f,b)=>{
 f('glass',.005,.004,.103,.85,.113,.006,.084,1.16,1319)
 f('boom',.024,.002,.242,1.48,.171,.014,.151,1.04,79)
 f('flame',.174,.015,.241,1.13,.109,.041,.154,.95,298)
 b(.01,.197,268,116,.255,.007)
})
