// Render reusable one-shots. No extra Sound objects, gameplay delays or new asset IDs.
// Treat the project's V198 transients as one stem. Mix the body and debris *before*
// exporting each sample so all devices (including a fast corner hit) keep them in sync.
const fs=require('node:fs'), cp=require('node:child_process'), assert=require('node:assert/strict')
const ff=process.env.FFMPEG||require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const out='Audio-V199/', check=process.argv.includes('--verify'), sr=44100
const {abs,exp,cos,sin,tanh,PI,round,sqrt,min,max,log10}=Math, tau=2*PI
const at=t=>round(sr*t), sat=t=>max(0,min(1,t)), ramp=t=>.5-.5*cos(PI*sat(t))
const rms=x=>sqrt(x.reduce((a,b)=>a+b*b,0)/max(1,x.length))
const peak=x=>x.reduce((a,b)=>max(a,abs(b)),0)
const db=a=>20*log10(max(1e-7,a))
const raw=new Map()
if(!check)fs.mkdirSync(out,{recursive:true})
function read(key){
  if(raw.has(key))return raw.get(key)
  const b=cp.execFileSync(ff,['-v','error','-i','Audio-V'+key+'.wav','-ac','1','-ar',String(sr),'-f','f32le','-'])
  const x=new Float32Array(b.buffer,b.byteOffset,b.length/4)
  raw.set(key,x)
  return x
}
function render(id,top,design){
  const old=read('198/'+id), n=old.length, len=n/sr, x=new Float64Array(n)
  // Keep the bite; remove most of the pitched whip. Attack and release get
  // different spectral balances so the air doesn't pump the transient.
  function stem(bass,mid,treble,env=()=>1){
    let lo=0,body=0
    const a=1-exp(-tau*235/sr),b=1-exp(-tau*1490/sr)
    for(let i=0;i<n;i++){
      lo+=(old[i]-lo)*a
      body+=(old[i]-body)*b
      x[i]+=env(i/sr)*(bass*lo+mid*(body-lo)+treble*(old[i]-body))
    }
  }
  // Resample short slices of the project's own recordings, with two-pole
  // band limiting and cosine fades. Level refers to peak after filtering.
  function layer(key,skip,start,dur,rate,level,hp,lp,rise,fall){
    const src=read(key), offset=at(start), m=min(n-offset,at(dur))
    const a=1-exp(-tau*hp/sr), b=1-exp(-tau*lp/sr)
    let low=0,l1=0,l2=0
    const buf=new Float64Array(m)
    for(let i=0;i<m;i++){
      const p=at(skip)+i*rate, j=Math.floor(p), f=p-j
      const s=(src[j]||0)*(1-f)+(src[j+1]||0)*f
      low+=(s-low)*a
      l1+=(s-low-l1)*b; l2+=(l1-l2)*b
      buf[i]=l2*ramp(i/(sr*rise))*ramp((m-1-i)/(sr*fall))
    }
    const p=peak(buf)
    assert(p>.0001,'empty take '+key)
    for(let i=0;i<m;i++)x[offset+i]+=buf[i]*level/p
  }
  // A short downward pressure front, a rough wooden knock audible above
  // 200 Hz, and the brief off-centre mode of the shell. No sustained tones.
  function slam(start,hz,decay,amount,snap,hard){
    for(let i=at(start);i<n;i++){
      const t=(i-at(start))/sr, glide=1-exp(-t/.009)
      const ph=tau*hz*(t+.016*glide)
      const mallet=sin(ph)+.34*sin(2.02*ph+.2)*exp(-t/.046)
      const edge=sin(tau*((235+hz*.73)*t+1.6*glide))+.58*sin(tau*((407+hz)*t+.78*glide))
      const skin=sin(tau*(761*t+1.26*glide))+.6*sin(tau*1240*t)
      x[i]+=ramp(t/.0017)*(amount*tanh(1.65*mallet)*exp(-t/decay)+snap*edge*exp(-t/.023)+hard*skin*exp(-t/.0085))
    }
  }
  design(stem,layer,slam,len,x)
  // Remove infrasonic offset, apply a soft knee, and keep a common peak
  // ceiling across all clips within a tier. No normalisation of the mix.
  let dc=0
  const wind=id==='sunFlight', a=1-exp(-tau*28/sr)
  if(wind)for(const sample of x)dc+=a*(sample-dc)
  for(let i=0;i<n;i++){
    dc+=a*(x[i]-dc)
    const env=wind?1:ramp(i/22)*ramp((n-1-i)/at(.018))
    // Clear the direct strike before the delayed pressure wave arrives.
    // Keep the knock audible on straight shots with no ring detonation.
    const tail=id==='sunHit3'?1-.568*ramp((i/sr-.034)/.039):
      id==='sunHit2'?1-.21*ramp((i/sr-.041)/.05):1
    x[i]=tanh((x[i]-dc)*1.42)*env*tail
  }
  const gain=top/peak(x), y=x.map(v=>v*gain)
  const wav=Buffer.alloc(44+2*n)
  wav.write('RIFF');wav.writeUInt32LE(wav.length-8,4);wav.write('WAVEfmt ',8)
  wav.writeUInt32LE(16,16);wav.writeUInt16LE(1,20);wav.writeUInt16LE(1,22)
  wav.writeUInt32LE(sr,24);wav.writeUInt32LE(sr*2,28);wav.writeUInt16LE(2,32);wav.writeUInt16LE(16,34)
  wav.write('data',36);wav.writeUInt32LE(2*n,40)
  let acc=0,tail=0,best=0,which=0,sum=n*rms(y)**2
  for(let i=0;i<n;i++){
    wav.writeInt16LE(round(y[i]*32767),44+2*i)
    acc+=y[i]**2
    if(!tail&&acc>.9*sum)tail=round(1000*i/sr)
    if(i%441===0){
      const p=rms(y.subarray(i,i+441))
      if(p>best){best=p;which=i/441*10}
    }
  }
  assert(peak(y)<.96&&best>.034&&Number.isFinite(sum),id)
  if(wind){
    const seam=abs(y[0]-y.at(-1))
    assert(seam<.18)
    for(let i=0;i+at(.025)<n;i+=at(.012))assert(rms(y.subarray(i,i+at(.025)))>.012)
    console.log('1.8s flight seam',seam.toFixed(4))
  }else assert(y[0]===0&&y.at(-1)===0)
  if(check)assert.deepEqual(fs.readFileSync(out+id+'.wav'),wav)
  else fs.writeFileSync(out+id+'.wav',wav)
  console.log(id,round(len*1000)+'ms','peak at',which,'ms',db(best).toFixed(1)+'dB','90% energy',tail+'ms')
  if(check){
    if(/^sun(Fire|Salvo|Hit3)/.test(id))assert(which<=30,id)
    if(id==='sunHit3'||id==='sunBreach')assert(tail>95&&which>=10,id)
    if(id==='sunBreach')assert(which>=90&&which<=120)
  }
}
// Leave space for the cannon report by trimming the intake and hiss.
render('sunDraw',.425,(stem,f)=>{
  stem(.85,.61,.37)
  f('78/budTorch',.107,.023,.36,.75,.14,92,480,.20,.091)
})
render('sunLatch',.56,(stem,f,slam)=>{
  stem(.68,.58,.62)
  slam(.002,141,.024,.18,.087,.046)
  f('119/drillSnap',.009,.002,.058,.72,.17,340,5100,.001,.037)
})
render('sunRush',.435,(stem,f)=>{
  stem(.55,.42,.22)
  f('78/diveTorch',.034,.004,.31,.73,.251,86,770,.023,.214)
})
render('sunFlight',.575,(stem)=>stem(.92,.70,.46))

for(let k=1;k<=3;k++){
  render('sunFire'+k,[0,.704,.82,.929][k],(stem,f,slam,len)=>{
    stem(.51,.45,.38,t=>.57+.58*exp(-t/.017))
    // Fast barrel impact followed by the widening gas column. The larger
    // shells release a low, rolling report after the initial mechanical hit.
    slam(.001,125-18*k,.031+.013*k,.385+.054*k,.234,.104)
    f('119/drillSnap',.002,0,.036,1.12-.12*k,.393,510,6800,.0006,.023)
    f('105/droneBlast',.003,.002,len*.91,1.64-.19*k,.42+.09*k,72,1620,.004,len*.65)
    f('78/roarTorch',.029*k,.012,len*.94,.98-.083*k,.27+.049*k,98,960,.016,len*.68)
    if(k===3){
      f('119/drillBreach',.014,.010,.282,.77,.26,142,2610,.009,.201)
      f('78/popTorch',.004,.033,.244,.74,.24,86,1780,.022,.171)
    }
  })
  render('sunBank'+k,.677+.065*k,(stem,f,slam,len,x)=>{
    const off=[0,.024,.032,.039][k]
    // Primary event is a solid wall strike. The rising sweep stays behind
    // the impact and still follows the three V198 compression windows.
    stem(.49,.44,.40,t=>t<off?1.14:.63+.153*k)
    slam(0,146-19*k,.024+.001*k,.41+.041*k,.195+.018*k,.118)
    f('119/drillSnap',.007*k,0,.048,.86-.065*k,.39,308,5550,.0006,.031)
    f('78/popTorch',.005,.001,.072,1.57-.1*k,.335,125,1370,.001,.06)
    for(let i=0;i<at(off+.006);i++)x[i]*=1-.91*ramp((i/sr-off+.013)/.009)*(1-ramp((i/sr-off)/.006))
    slam(off,113-14*k,.028,.205,.064,.02)
    f('105/droneBlast',.025*k,off,len-off,1.67-.09*k,.261,105,1790,.004,.082)
    f('45/crack',.008+.007*k,off+.015,len-off-.015,.69+.06*k,.129,710,4780,.002,.061)
  })
  render('sunHit'+k,[0,.776,.864,.944][k],(stem,f,slam,len)=>{
    // Independent direct contact even when a shield or a short trajectory
    // prevents the separate pressure wake from playing.
    stem(.54,.87,.815,t=>.58+.49*exp(-t/.044))
    slam(.001,115-18*k,.046+.017*k,.505+.078*k,k===3?.351:.224,.11)
    f('119/drillSnap',.005,.001,.059,.92-.068*k,.32,721,7400,.0007,.041)
    f('105/droneBlast',.02,.006,.94*len,1.62-.23*k,.53+.083*k,61,3040,.007,.78*len)
    f('78/roarTorch',.107,.008,.96*len,1.24-.19*k,.36,88,890,.014,.74*len)
    if(k>=2)f('119/drillBreach',.037,.018,.24,1.15-.15*k,.314,134,2390,.009,.154)
    if(k===3){
      f('119/drillSnap',.012,.002,.054,.50,.327,201,1520,.001,.036)
      f('78/popTorch',.028,.022,.29,.64,.28,172,3200,.018,.219)
      f('45/crack',.027,.062,.269,.51,.138,571,3790,.006,.196)
    }
  })
}
// Rolling, low detonation with a ragged fire tail. No extra attack on the
// switch from direct impact to the ring's delayed pressure wave.
render('sunBreach',.811,(stem,f,slam)=>{
  stem(.68,.56,.345)
  slam(.079,47,.125,.56,.061,.008)
  f('105/droneBlast',.106,.071,.77,.61,.592,45,964,.021,.613)
  f('78/roarTorch',.078,.076,.737,.63,.402,77,585,.046,.578)
  f('119/drillBreach',.139,.124,.56,.72,.251,196,2310,.096,.439)
})
render('sunSalvo',.737,(stem,f,slam)=>{
  stem(.53,.485,.422)
  slam(.002,109,.038,.353,.167,.09)
  f('78/budTorch',.006,.002,.154,1.32,.323,192,1600,.004,.109)
})
render('sunSeal',.832,(stem,f,slam)=>{
  stem(.67,.53,.58)
  slam(.004,81,.061,.514,.144,.101)
  f('105/droneBlast',.018,.006,.31,1.33,.464,86,1600,.007,.246)
  f('119/drillSnap',.012,.002,.075,.72,.235,650,6080,.0008,.049)
})
