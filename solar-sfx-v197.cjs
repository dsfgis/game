// Cut an event bank from the existing project Foley. All positions are
// seconds in the original mono sources, never sampled from the reference video.
const fs=require('node:fs'),cp=require('node:child_process'),assert=require('node:assert/strict')
const ff=require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const src={lift:'59/melonCharge',roll:'41/roll',stoke:'78/budTorch',blue:'41/blueBurn',stone:'119/drillCore',thump:'41/clash',split:'41/wallDouble',fan:'59/melonThrow',boom:'105/droneBlast',jet:'78/diveTorch',coal:'78/popTorch',flame:'41/burn',whip:'120/drillGust',
 snap:'119/drillBreach',zip:'119/drillZip',shell:'45/crack',tap:'41/hit',glass:'141/aceCut',
 wood:'41/nut',pan:'41/wallNut',peel:'59/melonSmash',growl:'78/roarTorch',wind:'120/drillWind',
 chip:'119/drillSnap',thunder:'41/thunder',brush:'41/brushNut',tail:'78/riseTorch'}
const cache={},sr=44100,dir='Audio-V197/',check=process.argv.includes('--verify')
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
 // Stretch a band-limited slice of recorded pressurized air. One short
 // re-read of the leading edge gives the jet a moving, frayed release.
 function jet(at,dur,slow,fast,amount,attack){
   take('whip',.047,at,dur,slow,amount,attack,dur*.48,fast,430,10600)
   take('wind',.47,at+.004,dur-.005,slow*1.32,amount*.43,attack*.75,dur*.63,fast*.69,670,8400)
 }
 function sparks(start,span,num,amount){
  for(let i=0;i<num;i++){
   const k=(i*.61803+.427)%1
   const t=(i+k)/num
   take(i%2?'shell':'flame',.012+.077*k,start+span*t,.009+.024*k,1.66+.74*k,amount*(1-.77*t),.00049,.009+.022*k,.79+.08*k,1060,11900)
  }
 }
 shape(take,jet,sparks)
 // Shape the take before limiting. A very short dry attack identifies
 // the event on a phone, with a separate slower pressure release below.
 const large=/^sun(Hit3|Breach|Fire3)$/.test(id)
 const bank=id.match(/^sunBank([123])$/)
 const src=a.slice()
 let low=0,body=0
 for(let i=0;i<a.length;i++){
  const t=i/sr
  low+=.022*(src[i]-low)
  body+=.215*(src[i]-body)
  const air=src[i]-body
  let dry=src[i],reflect=0
  if(bank){
   const gap=[0,.024,.032,.039][+bank[1]]
   const lock=1-raised((t-(gap-.016))/.012)
   const jet=raised((t-gap)/.009)*(1-.72*raised((t-gap-.025)/.065))
   dry=(dry+.38*air+.29*low)*(.085+1.12*lock+(1.58-.13*(+bank[1]))*jet)
  }else if(id==='sunBreach'){
   const onset=raised((t-.068)/.024)
   dry=(dry+.39*low-.14*air)*onset*(1.71-.98*raised((t-.109)/.047))
   reflect=.18*(src[i-frame(.071)]||0)+.10*(src[i-frame(.135)]||0)
  }else if(id==='sunHit3'){
   dry=(dry+.59*air+.25*low)*(.65+.89*raised(t/.011))*(1-.89*raised((t-.021)/.025)+.21*raised((t-.11)/.086))
   reflect=.136*(src[i-frame(.109)]||0)-.077*(src[i-frame(.176)]||0)
  }else if(/^sunFire/.test(id)||id==='sunSalvo'){
   dry=(dry+.46*air+.193*low)*(.58+1.18*raised(t/.009))*(1-.745*raised((t-.016)/.032))
   if(large)reflect=.19*(src[i-frame(.047)]||0)+.088*(src[i-frame(.091)]||0)
  }else if(id==='sunFlight'){
   dry=(.83*dry+.25*body+.21*air)*(.91+.046*sin(41*t)+.076*sin(13*t+.4))
  }else if(id==='sunLatch'||id==='sunSeal'){
   dry+=.42*air
  }
  a[i]=dry+reflect
 }
 let last=0
 let x=a.map((v,i)=>{last+=(v-last)*.0036;return tanh((v-last)*(large?.51:.62))*raised(i/23)*raised((a.length-i-1)/frame(.024))})
 if(id==='sunFlight'){
   // Crossfade the last 140ms of the air bed onto its onset. Preserve
   // constant local energy across the splice, even at a changed play rate.
   const k=frame(.14),n=x.length-k,r=x.slice(0,n)
   for(let i=0;i<k;i++)r[i]=x[n+i]*cos(i/k*PI/2)+x[i]*sin(i/k*PI/2)
   const edge=abs(r[0]-r.at(-1))
   assert(edge<.32,'air seam')
   x=r;len=x.length/sr
 }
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
 assert((id==='sunFlight'||pcm[0]===0&&pcm.at(-1)===0)&&peak(pcm)<.96&&peakBlock>.034,id)
 if(id==='sunFlight'){
   const vals=[]
   for(let i=0;i+frame(.025)<pcm.length;i+=frame(.012))vals.push(rms(pcm.slice(i,i+frame(.025))))
   assert(min(...vals)>.012 && abs(pcm[0]-pcm.at(-1))<.18,'continuous bed')
   console.log('Air: lowest 25ms RMS',round(log10(min(...vals))*20),'dB, seam',abs(pcm[0]-pcm.at(-1)).toFixed(4))
 }
 if(id==='sunHit3'||id==='sunBreach')assert(ms90>95&&peakMs>=10,id+' '+ms90+'ms tail, peak '+peakMs)
 if(id==='sunBreach')assert(peakMs>=90&&peakMs<=120,'pressure front alignment '+peakMs)
 if(id.startsWith('sunFire')||id==='sunSalvo') assert(peakMs<=30,'muzzle transient '+id+' '+peakMs)
 if(id==="sunHit3")assert(peakMs<=30,id)
 if(bank){
   const when=[0,.024,.032,.039][+bank[1]]
   const db=(at,d)=>20*log10(rms(pcm.slice(frame(at),frame(at+d)))+1e-8)
   const hit=db(.002,.011),gap=db(when-.005,.005),exit=db(when+.013,.016)
   console.log('Rail transient, gap, exit (dBFS)',...[hit,gap,exit].map(v=>v.toFixed(1)))
   assert(gap<min(hit,exit)-6,'rail pause '+id)
 }
 if(check)assert.deepEqual(fs.readFileSync(dir+id+'.wav'),b)
 else fs.writeFileSync(dir+id+'.wav',b)
 console.log(id,round(len*1000)+'ms', 'peak at',peakMs,'ms',round(20*log10(peakBlock))+'dB','90% energy',ms90+'ms')
}
// Air is pulled in, then a tiny crack marks the full charge.
make('sunDraw',.391,.55,(f,jet,s)=>{
 f('fan',.308,0,.31,-.52,.12,.135,.042,-1.28,390,4400)
 f('blue',.47,.011,.359,.68,.16,.234,.073,1.44,150,3180)
 f('wind',.812,.02,.341,.54,.19,.208,.049,2.28,614,9800)
 f('lift',.046,.057,.274,.56,.116,.174,.044,1.63,264,2910)
 s(.18,.139,6,.022)
})
make('sunLatch',.178,.633,(f,jet,s)=>{
 f('tap',.006,0,.068,2.03,.114,.001,.038,1.15,550,4550)
 f('chip',.008,.003,.062,1.53,.151,.001,.052,2.04,1540,11750)
 f('stoke',.068,.012,.138,1.71,.173,.007,.119,.74,220,5470)
 s(.012,.10,6,.038)
})
make('sunFire1',.159,.648,(f,jet,s)=>{
 f('stoke',.027,0,.124,2.24,.22,.002,.092,.91,212,7140)
 f('wood',.012,.001,.083,1.97,.173,.001,.062,.72,106,3810)
 f('shell',.025,.002,.052,1.91,.092,.001,.042,.77,1240,11600)
 jet(.013,.118,.88,2.15,.146,.013)
 s(.021,.075,4,.031)
})
make('sunFire2',.241,.726,(f,jet,s)=>{
 f('pan',.016,0,.066,1.32,.165,.001,.051,.68,188,3970)
 f('chip',.011,.002,.058,1.56,.153,.001,.039,.92,1140,12270)
 f('stone',.017,.002,.157,1.54,.266,.003,.107,.52,79,1340)
 f('stoke',.043,.003,.167,1.18,.203,.004,.14,.68,450,5320)
 jet(.016,.171,.57,2.27,.169,.019)
 s(.011,.143,8,.051)
})
make('sunFire3',.401,.822,(f,jet,s)=>{
 f('split',.003,0,.074,1.92,.24,.0008,.064,.69,1160,12700)
 f('snap',.011,.002,.086,1.54,.207,.002,.064,.56,586,9460)
 f('stone',.015,0,.198,1.24,.261,.003,.171,.48,69,830)
 f('boom',.049,.005,.264,1.18,.236,.007,.23,.56,52,1180)
 f('stoke',.047,.006,.129,1.66,.147,.009,.084,.74,373,6100)
 f('blue',.206,.033,.319,.78,.166,.025,.22,.54,490,7100)
 jet(.017,.245,.41,2.76,.24,.018)
 s(.018,.284,14,.057)
})
make('sunRush',.288,.501,(f,jet,s)=>{
 f('fan',.036,0,.188,.51,.193,.017,.12,1.72,371,5880)
 f('jet',.164,.009,.256,1.34,.156,.026,.165,.52,202,4170)
 jet(.022,.206,.44,3.17,.231,.023)
 s(.018,.15,7,.029)
})
make('sunFlight',1.94,.626,(f,jet,s)=>{
 f('wind',.328,0,1.94,.93,.204,.017,.029,.87,214,3450)
 f('wind',.853,0,1.94,1.21,.085,.026,.046,1.28,1410,9200)
 f('blue',.023,0,1.94,.63,.107,.021,.042,.73,157,2810)
 f('flame',.094,0,1.94,.77,.081,.034,.045,.64,791,9070)
 for(let i=0;i<14;i++){
  const t=.013+.129*i+.017*sin(i*2.14)
  f('jet',.063+.049*(i%5),t,.196,.73+(i%5)*.147,.068,.051,.116,1.46,401,5730)
  if(i%3===0)jet(t+.018,.112,.64,1.72,.037,.047)
 }
 s(.037,1.76,27,.019)
})
// The air gap is aligned to the end of the physical compression at each rail.
for(let bank=1;bank<=3;bank++){
 const gap=[0,.024,.032,.039][bank],len=[0,.176,.158,.136][bank]
 make('sunBank'+bank,len,.712+.049*bank,(f,jet,s)=>{
  f(['','wood','pan','thump'][bank],.006+.004*bank,0,.053,1.59-.13*bank,.341,.0006,.035,.71,90,2520)
  f(['','tap','split','shell'][bank],.012,.001,.045,1.04+.34*bank,.187,.0008,.036,.69,671,10600)
  f('chip',.007,.001,.039,1.22+.15*bank,.146,.0007,.035,.89,1830,11720)
  f('zip',.019,gap,len-gap-.008,.47,.157,.009,.061,1.61+.49*bank,790,8400)
  f('stoke',.041,gap+.003,len-gap-.009,.72,.129,.004,.052,1.62,372,5240)
  jet(gap,len-gap-.004,.38,1.53+.61*bank,.179+.018*bank,.006)
  s(gap+.005,.044,3+bank,.037)
 })
}
make('sunHit1',.18,.699,(f,jet,s)=>{
 f('peel',.036,.001,.13,1.56,.263,.001,.093,.8,226,4740)
 f('tap',.007,0,.079,1.17,.184,.002,.054,.79,160,2710)
 f('coal',.098,.017,.14,1.92,.142,.007,.093,.89,600,7540)
 s(.012,.13,6,.042)
})
make('sunHit2',.292,.781,(f,jet,s)=>{
 f('shell',.011,0,.075,1.57,.147,.001,.064,.56,1035,11420)
 f('wood',.019,.001,.155,1.62,.169,.004,.124,.41,182,2970)
 f('thump',.027,.004,.193,1.11,.248,.005,.138,.52,71,1890)
 f('boom',.066,.033,.24,1.45,.188,.013,.201,.58,74,1920)
 f('blue',.142,.034,.219,.93,.126,.015,.193,.55,380,6690)
 s(.03,.206,10,.052)
})
make('sunHit3',.553,.873,(f,jet,s)=>{
 f('shell',.005,0,.067,1.48,.208,.001,.061,.69,890,12500)
 f('peel',.036,.001,.098,1.86,.239,.001,.079,.68,220,4640)
 f('snap',.014,.002,.094,1.16,.191,.002,.065,.55,1163,9830)
 f('thump',.022,.002,.134,1.32,.317,.003,.108,.49,84,1870)
 f('stone',.057,.005,.274,1.2,.246,.006,.244,.48,55,951)
 f('coal',.188,.082,.36,.97,.161,.034,.281,.46,311,5950)
 f('boom',.124,.117,.394,.75,.182,.037,.328,.37,53,740)
 s(.102,.343,16,.051)
})
make('sunBreach',.923,.89,(f,jet,s)=>{
 f('stone',.029,.072,.264,.93,.26,.014,.213,.47,72,1320)
 f('boom',.038,.073,.744,1.08,.409,.015,.572,.44,40,1090)
 f('thunder',.041,.078,.578,.87,.185,.011,.49,.55,72,2760)
 f('split',.019,.084,.138,1.04,.164,.005,.092,.57,899,8480)
 f('growl',.174,.079,.553,.83,.166,.014,.412,.63,197,4730)
 jet(.088,.277,1.96,.54,.182,.021)
 f('flame',.238,.138,.741,1.26,.132,.044,.578,.69,541,8510)
 f('boom',.192,.242,.615,.75,.109,.042,.51,.51,61,620)
 s(.108,.691,25,.068)
})
make('sunSalvo',.19,.701,(f,jet,s)=>{
 f('chip',.029,0,.049,2.13,.101,.001,.039,.97,1240,9470)
 f('stoke',.048,0,.153,1.48,.29,.002,.111,.77,182,4980)
 f('pan',.033,.002,.104,1.78,.211,.002,.087,.66,156,2370)
 jet(.014,.134,1.56,2.9,.164,.012)
 s(.021,.115,6,.044)
})
make('sunSeal',.311,.762,(f,jet,s)=>{
 f('pan',.023,.001,.091,1.36,.186,.002,.06,.64,159,3170)
 f('glass',.012,.002,.129,1.13,.156,.003,.105,.6,1040,8300)
 f('thump',.052,.007,.227,1.51,.188,.009,.189,.73,112,1560)
 f('blue',.094,.019,.252,1.64,.165,.03,.19,.86,360,7350)
 f('tail',.134,.046,.223,1.32,.117,.028,.152,.68,620,7010)
 s(.033,.223,11,.056)
})
