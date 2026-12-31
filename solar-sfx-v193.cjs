// Destructive edits stay in a new PCM bank. Resample only local project foley.
// Source in points, release timings and compressor attack are expressed in seconds.
const fs=require('node:fs'),cp=require('node:child_process'),assert=require('node:assert/strict')
const ff=require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const src={boom:'105/droneBlast',jet:'78/diveTorch',coal:'78/popTorch',flame:'41/burn',whip:'120/drillGust',
 snap:'119/drillBreach',zip:'119/drillZip',shell:'45/crack',tap:'41/hit',glass:'141/aceCut'}
const cache={},sr=44100,dir='Audio-V193/',check=process.argv.includes('--verify')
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
 // Doppler-filter a short loop of the original torch recording. Close the
 // filter very quickly after the pressure transient, leaving a soft air tail.
 function vent(start,len,from,to,amp,attack,brightness=1){
  const fire=source('flame'),air=source('jet')
  let p=0,v=0,lo=0,hp=0
  const layer=new Float64Array(frame(len))
  for(let j=0;j<layer.length;j++){
   const u=j/layer.length,t=j/sr,ix=j+frame(.092)
   const raw=.64*fire[ix%fire.length]+.36*air[ix%air.length]
   hp+=.024*(raw-hp)
   const f=2*sin(PI*from*(to/from)**(u**.82)/sr)
   const hi=(raw-hp)-p-.35*v
   v+=f*hi;p+=f*v
   lo+=min(.91,f*brightness)*(raw-lo)
   layer[j]=(.79*v+.38*lo+.09*brightness*(raw-lo))*raised(t/attack)*raised((1-u)/.81)*(1-.46*u)
  }
  const lift=amp/max(.0003,rms(layer))
  for(let i=0,j=frame(start);i<layer.length&&i+j<a.length;i++)a[i+j]+=layer[i]*lift
 }
 function sparks(start,span,num,amount){
  for(let i=0;i<num;i++){
   const k=(i*.61803+.427)%1
   const t=(i+k)/num
   take(i%2?'shell':'flame',.012+.077*k,start+span*t,.009+.024*k,1.66+.74*k,amount*(1-.77*t),.00049,.009+.022*k,.79+.08*k,1060,11900)
  }
 }
 shape(take,thump,vent,sparks)
 if(id==="sunHit3"){
  for(let i=0;i<a.length;i++){
   const t=i/sr
   a[i]*=1.07-.384*raised((t-.038)/.073)
  }
 }
 if(id==="sunBreach"){
  // Concentrate the front 62-96 ms while allowing the tail below it to decay naturally.
  for(let i=0;i<a.length;i++){
   const t=i/sr
   a[i]*=(.64+1.12*raised((t-.045)/.019))*(1-.59*raised((t-.073)/.048))
  }
 }
 let last=0
 const x=a.map((v,i)=>{last+=(v-last)*.004;return tanh((v-last)*.69)*raised(i/23)*raised((a.length-i-1)/frame(.024))})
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
 if(id==="sunHit3")assert(peakMs<=30,id)
 if(id.startsWith('sunBank'))assert(peakMs<=40,id)
 if(check)assert.deepEqual(fs.readFileSync(dir+id+'.wav'),b)
 else fs.writeFileSync(dir+id+'.wav',b)
 console.log(id,round(len*1000)+'ms', 'peak at',peakMs,'ms',round(20*log10(peakBlock))+'dB','90% energy',ms90+'ms')
}
// Shape a low displacement pulse and a separately windowed, non-tonal air burst.
// This edit keeps the project samples as the transient and the vocal texture of the fire.
make("sunDraw",.388,.381,(f,b,v)=>{
 v(0,.383,240,2200,.089,.215)
 f('jet',.33,.029,.299,-.441,.064,.172,.078,-1.39,187,3840)
 f('flame',.581,0,.386,-.629,.081,.169,.098,-1.55,420)
 b(.192,.176,65,162,.118,.105)
})
make("sunLatch",.127,.483,(f,b,v)=>{
 f('shell',.041,0,.05,1.41,.122,.001,.048,.84,980)
 v(.008,.117,2140,438,.138,.013)
 b(.002,.105,362,132,.315,.003)
})
for(let k=1;k<=3;k++){
 const len=[0,.165,.247,.342][k],base=1.33-.177*k
 make("sunFire"+k,len,.61+.057*k,(f,b,v,s)=>{
  f('tap',.001,0,.042,1.19,.092,.0008,.038,.773,170,6230)
  f('snap',.047,.002,.072,base,.101,.002,.061,1.03,1790)
  f('coal',.003,.009,len*.73,base,.173,.006,len*.56,base*.671,95,4600)
  f('flame',.167,.044,len-.044,1.76,.08,.014,len*.756,.673,230)
  b(.001,.037+.035*k,372-32*k,140-23*k,.39+.063*k,.0036)
  v(.004,len*.71,2180,319,.124,.006)
  if(k>1){
   f('boom',.019,.018,len-.025,base*1.28,.13,.006,len*.64,base*.82,52,1430)
   s(.037,len*.67,4+k,.034)
  }
  if(k===3)b(.021,.171,127,53,.318,.016)
 })
}
make("sunRush",.294,.576,(f,b,v)=>{
 f('whip',.113,0,.26,.47,.125,.041,.147,2.373,544,13280)
 f('jet',.064,.032,.258,1.86,.103,.016,.164,.54,302,7580)
 v(.009,.114,408,3310,.149,.032)
 v(.057,.227,2430,316,.089,.045)
})
// The wall makes a dry click first. A detached rising jet leaves 15-27 ms later.
for(let k=1;k<=3;k++){
 const len=[0,.211,.188,.159][k],gap=.033-.006*k
 make('sunBank'+k,len,.626+.046*k,(f,b,v,s)=>{
  f('shell',.043,.001,.049,1.28+.139*k,.183,.001,.036,1.12,1460)
  f('snap',.045,0,.044,.915+.106*k,.116,.001,.033,1.74,346,6750)
  b(.001,.071-.004*k,552+64*k,148+41*k,.54,.002)
  b(.002,.086,211-7*k,72,.332,.004)
  f('whip',.107,gap,len-gap,.714+.14*k,.088,.018,.078,1.84+.294*k,691,10479)
  v(gap,len-gap,485+127*k,2634+878*k,.134,.012,1.28)
  f('glass',.002,.001,.069,1.28+.29*k,.034+.017*k,.002,.061,1.64,2220)
  if(k>1)s(.018,len*.56,3,.026)
  if(k===3)f('jet',.067,.016,.121,1.939,.086,.014,.09,.621,256)
 })
}
for(let k=1;k<=3;k++){
 const len=[0,.223,.397,.559][k]
 make("sunHit"+k,len,.719+.048*k,(f,b,v,s)=>{
  f('shell',.044,.001,.069,1.294,.169,.001,.054,.806,791,12091)
  f('snap',.039,.006,.071,1.48-.168*k,.139,.002,.061,.835,275)
  f('boom',.021,.006,len-.012,1.71-.225*k,.158,.012,len*.82,1.37-.232*k,53,3210)
  f('flame',.156,.023,len-.023,1.451,.097,.036,.118+.073*k,.87,370,10970)
  v(.007,.051+.029*k,3020,363,.152,.003)
  b(.006,.078+.042*k,277-22*k,119-19*k,.521,.006)
  s(.049,len*.812,k*4,.057)
  if(k>=2){
   f('coal',.027,.053,len-.056,1.45,.092,.014,len*.66,.631,283,7600)
   v(.071,len-.071,1219,196,.089,.023)
  }
  if(k===3){
   f('boom',.168,.114,.431,.768,.128,.031,.383,.581,43,1780)
   b(.095,.255,134,53,.269,.034)
  }
 })
}
make("sunBreach",.701,.812,(f,b,v,s)=>{
 f('snap',.044,.054,.094,1.184,.126,.007,.069,.943,1048)
 f('boom',.051,.046,.397,.786,.222,.017,.305,.562,42,2750)
 f('jet',.13,.062,.236,1.147,.134,.018,.146,.704,219,6732)
 f('flame',.214,.123,.56,.918,.142,.021,.359,.655,174,8540)
 f('boom',.215,.116,.53,.619,.177,.047,.45,.543,38,913)
 v(.051,.216,2467,244,.139,.017)
 b(.052,.271,186,51,.696,.012)
 b(.117,.331,106,44,.298,.02)
 s(.119,.493,13,.13)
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
