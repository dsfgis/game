// Cut an event bank from the existing project Foley. All positions are
// seconds in the original mono sources, never sampled from the reference video.
const fs=require('node:fs'),cp=require('node:child_process'),assert=require('node:assert/strict')
const ff=require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const src={lift:'59/melonCharge',roll:'41/roll',stoke:'78/budTorch',blue:'41/blueBurn',stone:'119/drillCore',thump:'41/clash',split:'41/wallDouble',fan:'59/melonThrow',boom:'105/droneBlast',jet:'78/diveTorch',coal:'78/popTorch',flame:'41/burn',whip:'120/drillGust',
 snap:'119/drillBreach',zip:'119/drillZip',shell:'45/crack',tap:'41/hit',glass:'141/aceCut',
 wood:'41/nut',pan:'41/wallNut',peel:'59/melonSmash',growl:'78/roarTorch',wind:'120/drillWind',
 chip:'119/drillSnap',thunder:'41/thunder',brush:'41/brushNut',tail:'78/riseTorch'}
const cache={},sr=44100,dir='Audio-V198/',check=process.argv.includes('--verify')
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
 // Shape pressure from the existing drum/air recordings. The resonator
 // follows an exponential downward sweep then decays. No sustained pitch.
 const weight={sunFire1:.13,sunFire2:.21,sunFire3:.32,sunSalvo:.11,
   sunHit1:.17,sunHit2:.234,sunHit3:.415,sunBreach:.231}[id]
 if(weight){
   const boom=id==='sunBreach',impact=id.startsWith('sunHit')
   const stage=+id.at(-1)||3
   const body=boom?58:impact?182-32*stage:213-41*stage
   const offset=boom?.071:.001
   const sustain=boom?.121:impact?.047:.036
   let theta=0
   for(let i=frame(offset);i<a.length;i++){
     const t=i/sr-offset
     const freq=body*(1+(impact?2.55:1.64)*exp(-t/(boom?.046:.015)))
     theta+=2*PI*freq/sr
     const p=sin(theta)+.31*sin(2.09*theta)*exp(-t/.05)+.18*sin(3.33*theta)*exp(-t/.027)
     a[i]+=p*weight*2.22*raised(t/.004)*exp(-t/sustain)
   }
 }
 // Excite a short moving band-pass with the real air noise. Preserve the
 // hard rail transient, then raise the resonance only once the jet opens.
 if(bank){
   const k=Number(bank[1]),begin=frame([0,.024,.032,.039][k])
   let low=0,mid=0,prev=0
   for(let i=begin;i<a.length;i++){
     const t=(i-begin)/sr,curve=1-exp(-t/.036)
     const hz=(316+41*k)+(271+141*k*k)*curve+38*sin(t*129)
     const g=2*sin(PI*hz/sr)
     const noise=a[i]
     low+=g*mid
     mid+=g*(noise-low-.113*mid)
     const bend=raised(t/.009)*raised((len-i/sr)/.052)
     const grit=.5*noise+.5*prev
     prev=noise
     a[i]=grit*(.92-.056*k)+bend*(.36*mid+.23*low)
   }
 }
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
   const lock=1-raised((t-(gap-.017))/.011)
   const jet=raised((t-gap)/.005)*(1-.71*raised((t-gap-.031)/.058))
   dry=(dry+.23*air-.23*low)*(.041+(.77-.094*Number(bank[1]))*lock+(1.41+.43*Number(bank[1]))*jet)
  }else if(id==='sunBreach'){
   const onset=raised((t-.068)/.024)
   dry=(dry+.45*low-.61*air)*onset*(1.45-.69*raised((t-.108)/.074))
   reflect=.18*(src[i-frame(.071)]||0)+.10*(src[i-frame(.135)]||0)
  }else if(id==='sunHit3'){
   dry=(dry+.37*air+.31*low)*(.86+.68*raised(t/.008))*(1-.78*raised((t-.019)/.058)+.15*raised((t-.088)/.075))
   reflect=.08*(src[i-frame(.076)]||0)-.053*(src[i-frame(.124)]||0)
  }else if(/^sunFire/.test(id)||id==='sunSalvo'){
   dry=(dry+.14*air+.33*low)*(.77+.78*raised(t/.005))*(1-.68*raised((t-.02)/.037))
   if(large)reflect=.19*(src[i-frame(.047)]||0)+.088*(src[i-frame(.091)]||0)
  }else if(id==='sunFlight'){
   dry=(.86*dry+.29*body+.08*air)*(.93+.077*sin(47*t)+.081*sin(21*t+.4))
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
// Intake and a short valve click at the final threshold.
make('sunDraw',.44,.496,(f,jet,s)=>{
 f('lift',.304,0,.36,-.35,.117,.193,.081,-1.15,137,2390)
 f('wind',1.178,.008,.384,-.29,.215,.211,.069,-2.66,391,6050)
 f('brush',.128,.176,.138,-.48,.086,.068,.05,-1.15,980,7400)
 f('stoke',.024,.057,.373,.6,.145,.22,.123,1.68,290,4410)
 s(.263,.088,5,.023)
})
make('sunLatch',.201,.594,(f,jet,s)=>{
 f('glass',.003,0,.057,1.24,.092,.001,.034,2.14,1360,8400)
 f('pan',.017,.003,.087,1.06,.175,.001,.064,1.57,406,3600)
 f('tail',.046,.01,.179,.91,.201,.008,.138,1.67,310,6200)
 s(.011,.109,5,.042)
})
// A dry valve intake followed by the expanding mouth of the barrel.
// Tier 3 gets a low chest pulse and a long, opening rush of burning gas.
for(let k=1;k<=3;k++){
 const length=[0,.149,.235,.368][k]
 make('sunFire'+k,length,[0,.598,.721,.815][k],(f,jet,s)=>{
   f('brush',.012,.001,.039,1.77,.104,.0005,.025,.92,760,6610)
   f('stoke',.023*k,0,length*.88,1.92-k*.18,.263,.003,length*.6,.63,180,4300)
   f('fan',.009*k,.006,.052+.014*k,1.73,.174,.002,.052,.55,418,7750)
   if(k>1)f('growl',.167,.004,length*.89,.96,.158,.004,length*.68,.53,125,1220)
   if(k===3){
    f('thunder',.036,.005,.289,1.42,.267,.004,.209,.44,46,1180)
    f('boom',.082,.018,.297,.98,.17,.012,.241,.67,67,1440)
   }
   jet(.012,length*.8,.51,1.44+.41*k,.141,.008)
   s(.019,length*.61,3*k,.044)
 })
}
make('sunRush',.334,.482,(f,jet,s)=>{
 f('jet',.003,.001,.297,.52,.203,.025,.178,1.44,263,4220)
 f('blue',.111,.012,.245,.91,.127,.04,.17,.53,528,7290)
 jet(.006,.299,.36,2.36,.229,.023)
 s(.04,.23,8,.031)
})
make('sunFlight',1.94,.621,(f,jet,s)=>{
 f('wind',.247,0,1.94,.82,.227,.02,.033,.79,287,2910)
 f('wind',1.075,0,1.94,1.11,.109,.029,.039,1.27,1690,8040)
 f('blue',.044,0,1.94,.52,.073,.012,.021,.68,166,2430)
 f('flame',.023,0,1.94,.79,.063,.025,.02,.51,926,7640)
 for(let i=0;i<12;i++){
  const t=.017+.148*i+.027*sin(i*2.17)
  f('jet',.021+.041*(i%6),t,.253,.42+(i%6)*.083,.071,.078,.132,1.21,460,4820)
  if(i%2===0)jet(t+.027,.159,.51,1.77,.057,.051)
 }
 s(.11,1.63,15,.018)
})
// A small hard collision, compressed silence, then an upward whip.
// The last release has the steepest sweep and the most air behind it.
for(let k=1;k<=3;k++){
 const gap=[0,.024,.032,.039][k],len=[0,.172,.157,.149][k]
 make('sunBank'+k,len,.63+.061*k,(f,jet,s)=>{
  f('pan',.014,.001,.033,1.25+.18*k,.268,.0006,.028,.74,335,4260)
  f('glass',.007,.001,.031,1.48+.21*k,.138,.0004,.024,.93,1400,9880)
  f('wood',.005,.001,.032,1.17,.165,.0009,.026,.79,178,1760)
  const d=len-gap-.004
  f('zip',.012,gap,d,.36,.19,.006,d*.53,1.48+.66*k,481,6250)
  f('fan',.008,gap,d,.71,.162,.004,d*.58,1.36+.43*k,249,4850)
  f('blue',.069,gap+.005,d,.51,.128,.004,d*.66,1.52+.35*k,261,2820)
  jet(gap,d,.46,1.33+.73*k,.206,.007)
  s(gap+.003,.052,3+k,.024)
 })
}
make('sunHit1',.173,.714,(f,jet,s)=>{
 f('tap',.012,0,.082,1.44,.27,.001,.055,.79,116,3440)
 f('peel',.054,0,.103,1.64,.224,.002,.084,.62,310,5330)
 f('coal',.034,.006,.147,1.29,.149,.003,.093,.63,317,5500)
 s(.022,.102,4,.032)
})
make('sunHit2',.307,.804,(f,jet,s)=>{
 f('peel',.018,0,.12,1.44,.284,.001,.082,.78,180,4850)
 f('chip',.009,0,.056,1.12,.158,.001,.043,.77,810,7100)
 f('wood',.017,.001,.117,1.31,.203,.001,.091,.55,125,2040)
 f('boom',.026,.006,.258,1.42,.233,.009,.187,.48,70,2650)
 f('coal',.042,.012,.247,1.84,.12,.012,.197,.68,672,5570)
 s(.042,.194,9,.037)
})
make('sunHit3',.504,.906,(f,jet,s)=>{
 f('shell',.013,0,.046,1.19,.219,.0006,.032,.61,1150,10140)
 f('peel',.014,0,.076,1.52,.27,.001,.061,.59,279,5300)
 f('chip',.004,.001,.048,1.15,.162,.001,.032,.66,1860,8400)
 f('thump',.01,0,.126,1.53,.303,.002,.109,.43,152,2250)
 f('wood',.015,.003,.127,1.74,.206,.002,.11,.69,242,2170)
 f('boom',.043,.009,.336,1.49,.347,.007,.236,.47,61,1630)
 f('coal',.028,.027,.338,1.36,.189,.01,.257,.63,427,5240)
 f('thunder',.117,.078,.391,.74,.179,.032,.337,.42,55,897)
 s(.049,.364,16,.053)
})
// The pressure wake rolls out of the same impact. No second shell crack.
make('sunBreach',.869,.826,(f,jet,s)=>{
 f('boom',.075,.071,.651,1.22,.36,.023,.527,.48,43,850)
 f('thunder',.013,.074,.54,1.12,.256,.026,.443,.55,55,1650)
 f('growl',.059,.074,.454,.99,.16,.026,.335,.52,136,2100)
 f('flame',.18,.104,.693,1.13,.188,.041,.512,.57,388,4760)
 f('wind',.536,.123,.59,1.21,.125,.057,.432,.48,269,2650)
 s(.144,.564,18,.051)
})
make('sunSalvo',.18,.672,(f,jet,s)=>{
 f('tap',.009,0,.054,1.81,.264,.001,.042,.76,235,4330)
 f('stoke',.024,.002,.163,1.59,.252,.003,.13,.74,310,5090)
 jet(.004,.146,.73,2.74,.207,.009)
 s(.031,.101,6,.048)
})
make('sunSeal',.354,.758,(f,jet,s)=>{
 f('glass',.014,.001,.107,1.63,.121,.002,.084,.64,850,7890)
 f('coal',.041,.005,.241,1.27,.248,.004,.191,.82,175,3530)
 f('pan',.022,0,.106,1.16,.171,.002,.081,.55,224,2360)
 f('tail',.061,.022,.292,.74,.158,.03,.219,1.58,443,5780)
 s(.018,.281,13,.048)
})
