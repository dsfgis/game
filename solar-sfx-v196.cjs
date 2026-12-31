// Cut an event bank from the existing project Foley. All positions are
// seconds in the original mono sources, never sampled from the reference video.
const fs=require('node:fs'),cp=require('node:child_process'),assert=require('node:assert/strict')
const ff=require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const src={lift:'59/melonCharge',roll:'41/roll',stoke:'78/budTorch',blue:'41/blueBurn',stone:'119/drillCore',thump:'41/clash',split:'41/wallDouble',fan:'59/melonThrow',boom:'105/droneBlast',jet:'78/diveTorch',coal:'78/popTorch',flame:'41/burn',whip:'120/drillGust',
 snap:'119/drillBreach',zip:'119/drillZip',shell:'45/crack',tap:'41/hit',glass:'141/aceCut',
 wood:'41/nut',pan:'41/wallNut',peel:'59/melonSmash',growl:'78/roarTorch',wind:'120/drillWind',
 chip:'119/drillSnap',thunder:'41/thunder',brush:'41/brushNut',tail:'78/riseTorch'}
const cache={},sr=44100,dir='Audio-V196/',check=process.argv.includes('--verify')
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
 // Separate the initial fracture from the low pressure return. Use only
 // game recordings; all reflections are derived from this dry mix.
 if(['sunFire1','sunFire2','sunSalvo','sunHit1'].includes(id)){
   const boost=id==='sunFire1'?2.67:2.16
   for(let i=0;i<a.length;i++){
     const t=i/sr
     a[i]*=(.77+boost*raised((t-.001)/.008))*(1-.743*raised((t-.019)/.021))
   }
 }
 const large=id==='sunHit3'||id==='sunBreach'||id==='sunFire3'
 if(large){
  const src=a.slice(),dbody=frame(.038),delay=frame(.079),air=frame(.119)
  let lo=0
  for(let i=0;i<a.length;i++){
    const t=i/sr
    lo+=.019*(src[i]-lo)
    const rolloff=raised((len-t)/.075)
    const focus=id==='sunBreach'?
        (.51+1.55*raised((t-.05)/.022))*(1-.64*raised((t-.091)/.076)):
        (.61+1.45*raised(t/.012))*(1-.71*raised((t-.023)/.037))
    const echo=.217*(src[i-dbody]||0)+.134*(src[i-delay]||0)-.093*(src[i-air]||0)
    a[i]=((src[i]+.24*lo)*focus+echo)*rolloff
  }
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
 if(id==='sunHit3'||id==='sunBreach')assert(ms90>150&&peakMs>=10,id)
 if(id==='sunBreach')assert(peakMs>=60&&peakMs<=100,'pressure front alignment')
 if(id.startsWith('sunFire')||id==='sunSalvo') assert(peakMs<=30,'muzzle transient '+id+' '+peakMs)
 if(id==="sunHit3")assert(peakMs<=30,id)
 if(id.startsWith('sunBank'))assert(peakMs<=40,id)
 if(check)assert.deepEqual(fs.readFileSync(dir+id+'.wav'),b)
 else fs.writeFileSync(dir+id+'.wav',b)
 console.log(id,round(len*1000)+'ms', 'peak at',peakMs,'ms',round(20*log10(peakBlock))+'dB','90% energy',ms90+'ms')
}
// Three takes from the same breath: air intake, heated throat and click.
make('sunDraw',.33,.59,(f,jet,s)=>{
 f('lift',.058,0,.311,.73,.134,.117,.074,1.56,230,3060)
 f('tail',.208,.012,.304,.67,.184,.145,.068,1.42,161,4740)
 f('wind',.72,.036,.284,.72,.126,.193,.055,2.63,538,8860)
 f('stoke',.086,.239,.072,1.27,.071,.015,.049,.89,478,6900)
 s(.134,.147,4,.017)
})
make('sunLatch',.187,.627,(f,jet,s)=>{
 f('glass',.006,0,.052,1.9,.122,.0008,.039,.83,1224,11900)
 f('stoke',.055,.002,.136,1.58,.183,.003,.117,.76,171,4800)
 f('chip',.058,.008,.149,.67,.098,.010,.112,1.02,810,7850)
 s(.019,.09,5,.04)
})
// Dry valves, pitched body and a distinct vent. No shared one-shot tail.
make('sunFire1',.171,.661,(f,jet,s)=>{
 f('tap',.014,0,.064,1.54,.162,.001,.053,.77,161,3800)
 f('stoke',.029,.001,.152,1.83,.236,.005,.119,.88,127,4810)
 f('fan',.023,.006,.093,1.46,.145,.003,.063,1.67,611,8930)
 s(.038,.089,4,.039)
})
make('sunFire2',.265,.741,(f,jet,s)=>{
 f('split',.003,0,.071,1.57,.156,.001,.052,.52,404,8700)
 f('stone',.014,.002,.192,1.82,.217,.005,.171,.94,91,1280)
 f('coal',.033,.01,.219,1.14,.228,.012,.15,.59,141,4910)
 jet(.019,.18,.82,2.11,.135,.025)
 s(.038,.12,8,.029)
})
make('sunFire3',.438,.818,(f,jet,s)=>{
 f('wood',.023,0,.101,1.82,.182,.0012,.078,.47,97,1630)
 f('split',.014,.002,.068,1.09,.129,.001,.055,.78,660,8710)
 f('stone',.023,.002,.227,1.11,.34,.004,.193,.56,61,1480)
 f('boom',.036,.004,.352,1.21,.213,.009,.316,.51,47,860)
 f('stoke',.022,.008,.239,1.03,.146,.01,.194,.42,310,5220)
 f('jet',.062,.025,.367,.61,.234,.031,.263,1.5,193,7340)
 f('blue',.114,.037,.387,1.39,.116,.037,.23,.78,484,9300)
 s(.029,.312,12,.045)
})
make('sunRush',.316,.494,(f,jet,s)=>{
 f('fan',.047,.002,.165,.447,.176,.018,.124,1.29,562,6910)
 f('wind',.418,0,.297,.46,.22,.044,.177,2.38,271,4830)
 f('growl',.074,.029,.259,.84,.119,.036,.189,1.85,419,7500)
 jet(.018,.202,.56,2.68,.145,.026)
})
// Two overlapping beds and short, unequal flickers keep the loop moving.
make('sunFlight',1.94,.635,(f,jet,s)=>{
 f('wind',.615,0,1.94,.872,.162,.03,.036,.961,301,4390)
 f('wind',1.101,0,1.94,1.24,.076,.041,.064,1.18,1130,8120)
 f('blue',.041,0,1.94,.68,.133,.022,.054,.75,166,2970)
 f('flame',.078,.014,1.91,.72,.098,.043,.053,.59,532,7100)
 for(let i=0;i<11;i++){
  const t=.011+.161*i+.023*sin(i*1.88)
  f('jet',.18+.079*(i%4),t,.274,.71+i*.069,.049,.092,.16,.96,361,6500)
  if(i%2)f('whip',.027,t+.05,.152,.76,.031,.062,.09,1.52,653,5520)
 }
 s(.058,1.71,33,.021)
})
// A wood/stone knock then two rising edge snaps. Leave room for the free-flight sound.
make('sunBank1',.201,.76,(f,jet,s)=>{
 f('wood',.009,0,.102,1.21,.282,.001,.077,.69,138,2430)
 f('shell',.018,.003,.088,1.22,.142,.001,.078,.93,850,7903)
 f('stone',.011,.006,.167,1.94,.186,.003,.137,1.18,84,1700)
 jet(.027,.154,.68,2.05,.128,.018)
 s(.029,.088,4,.041)
})
make('sunBank2',.171,.801,(f,jet,s)=>{
 f('pan',.017,0,.116,.91,.217,.0013,.089,.75,123,2480)
 f('chip',.032,.002,.101,1.57,.184,.001,.079,.8,559,7460)
 f('glass',.006,.012,.052,1.33,.148,.001,.037,2.46,1240,10510)
 f('zip',.028,.018,.125,.56,.158,.019,.078,2.73,417,8370)
 jet(.026,.127,.47,2.51,.124,.02)
 s(.03,.084,4,.031)
})
make('sunBank3',.126,.846,(f,jet,s)=>{
 f('thump',.021,0,.088,1.27,.318,.001,.074,.58,115,1720)
 f('snap',.03,.001,.063,1.92,.199,.001,.056,.94,447,6940)
 f('glass',.016,.006,.039,1.72,.128,.0006,.031,2.64,1750,9800)
 f('chip',.08,.017,.069,.67,.142,.006,.051,2.39,682,6920)
 jet(.024,.098,.56,3.27,.192,.01)
 s(.028,.054,4,.028)
})
make('sunHit1',.20,.684,(f,jet,s)=>{
 f('peel',.017,.001,.122,1.77,.196,.002,.101,.75,150,4700)
 f('tap',.011,0,.087,1.12,.209,.001,.069,.67,116,2520)
 f('flame',.142,.014,.17,1.37,.133,.008,.138,.81,620,7700)
 s(.023,.122,7,.047)
})
make('sunHit2',.333,.771,(f,jet,s)=>{
 f('shell',.003,0,.12,1.07,.15,.001,.096,.72,1120,9240)
 f('thump',.033,.002,.239,1.43,.274,.007,.208,.61,77,2870)
 f('coal',.034,.022,.216,1.21,.231,.019,.153,.57,252,6480)
 f('boom',.047,.024,.294,1.31,.147,.023,.216,.75,83,1730)
 s(.043,.233,11,.043)
})
make('sunHit3',.638,.867,(f,jet,s)=>{
 f('chip',.007,0,.086,1.93,.159,.0011,.077,.67,621,11140)
 f('peel',.046,.001,.112,1.39,.19,.0013,.09,.67,294,4610)
 f('thump',.015,.002,.138,1.17,.317,.004,.111,.61,85,2650)
 f('wood',.033,.003,.103,1.73,.172,.004,.097,.87,121,1770)
 f('boom',.064,.006,.457,.871,.258,.008,.412,.38,49,1180)
 f('jet',.231,.047,.342,1.23,.156,.036,.263,.54,199,4310)
 f('blue',.33,.067,.529,.98,.158,.047,.38,.61,237,7923)
 f('stone',.094,.148,.416,.88,.128,.064,.326,.43,83,1030)
 s(.047,.461,15,.032)
})
make('sunBreach',.935,.908,(f,jet,s)=>{
 f('snap',.064,.051,.161,1.14,.189,.004,.119,.61,415,5730)
 f('stone',.013,.053,.319,1.26,.321,.011,.267,.59,71,1680)
 f('boom',.068,.048,.689,.95,.36,.017,.535,.46,39,1330)
 f('thunder',.027,.057,.544,1.01,.176,.009,.43,.57,121,3600)
 f('growl',.282,.064,.573,.916,.122,.021,.465,.65,179,4870)
 jet(.069,.253,1.83,.51,.128,.027)
 f('flame',.33,.115,.777,1.24,.145,.028,.606,.62,325,8560)
 f('boom',.271,.209,.699,.78,.156,.033,.541,.43,55,730)
 f('shell',.018,.167,.32,.83,.07,.024,.287,.68,518,5920)
 s(.103,.713,27,.079)
})
make('sunSalvo',.214,.74,(f,jet,s)=>{
 f('brush',.01,0,.061,1.56,.138,.001,.043,1.07,1080)
 f('stoke',.031,.002,.179,1.44,.247,.006,.129,.87,140,5060)
 f('coal',.016,.008,.186,1.29,.178,.013,.138,.81,383,7300)
 jet(.023,.158,1.04,2.59,.108,.017)
 s(.025,.119,5,.031)
})
make('sunSeal',.342,.741,(f,jet,s)=>{
 f('shell',.027,0,.145,1.43,.199,.001,.109,.63,980,9520)
 f('stone',.038,.002,.232,1.84,.172,.005,.183,1.03,137,2140)
 f('blue',.072,.015,.296,1.35,.174,.027,.234,.65,289,6840)
 f('tail',.236,.041,.276,1.13,.11,.023,.218,.67,620,9310)
 s(.039,.237,13,.041)
})
