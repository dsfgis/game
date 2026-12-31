// V200 uses the rising V198 air stem and V199 impact design. Keep the
// wall strike and spring on different tracks to trim the launch in-engine.
const fs=require('node:fs'), cp=require('node:child_process'), assert=require('node:assert/strict')
const ff=process.env.FFMPEG||require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const out='Audio-V200/', check=process.argv.includes('--verify'), sr=44100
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
  const spring=id.startsWith('sunSpring')
  const old=read('198/'+id.replace('sunSpring','sunBank'))
  const n=id.startsWith('sunBank')?at(.085):old.length, len=n/sr, x=new Float64Array(n)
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
    x[i]=tanh((x[i]-dc)*(spring?1.64:1.42))*env*tail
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

// Charge and valve. Keep the lower mids open for the report.
render('sunDraw',.398,(stem,f)=>{
  stem(.91,.67,.51)
  f('78/budTorch',.118,.027,.354,.82,.095,102,764,.233,.081)
  f('119/drillZip',.001,.21,.17,.96,.065,510,3460,.127,.039)
})
render('sunLatch',.54,(stem,f,slam)=>{
  stem(.57,.62,.77)
  slam(.003,144,.021,.142,.102,.037)
  f('119/drillSnap',.015,.003,.063,.94,.16,360,7100,.0008,.041)
})
render('sunRush',.408,(stem,f)=>{
  stem(.49,.52,.41)
  f('78/diveTorch',.071,.009,.302,.95,.234,138,1470,.024,.226)
  f('120/drillGust',.052,.017,.24,1.76,.124,910,6250,.022,.182)
})
render('sunFlight',.562,(stem)=>stem(.70,.85,.686))

for(let k=1;k<=3;k++){
  render('sunFire'+k,[0,.651,.77,.928][k],(stem,f,slam,len,x)=>{
    stem(.495,.502,.532,t=>.56+.56*exp(-t/.026))
    // Differentiate the initial bore crack, falling report, and venting
    // flame. The low knock on the strongest shot matches the head recoil.
    slam(.001,147-24*k,.022+.015*k,.231+.101*k,.211,.088)
    f('119/drillSnap',.001,0,.035,1.24-.13*k,.317,627,7300,.0007,.025)
    f('78/budTorch',.013,.005,.78*len,1.51-.143*k,.177+.077*k,151,2510,.006,.63*len)
    if(k>=2){
      f('105/droneBlast',.005,.003,len*.81,1.73-.19*k,.437+.064*k,78,1450,.005,len*.651)
      f('78/roarTorch',.029*k,.021,len*.87,1-.084*k,.268+.046*k,94,916,.019,len*.67)
    }
    if(k===3){
      f('119/drillBreach',.033,.01,.257,.82,.234,183,2770,.008,.202)
      f('78/popTorch',.005,.031,.239,.86,.237,104,1870,.017,.179)
      slam(.058,81,.024,.224,.061,.011)
    }
    for(let i=0;i<x.length;i++)x[i]*=(1-.42*ramp((i/sr-.061)/.107))*(1+(k===3?.48:.19)*(1-ramp((i/sr-.024)/.021)))
  })
  const off=[0,.024,.032,.039][k]
  render('sunBank'+k,[0,.752,.695,.853][k],(stem,f,slam,len,x)=>{
    // A compact strike with a tangible lower octave. Suppress the old
    // outgoing part completely. It is rendered independently below.
    stem(.43,.43,.49,t=>t<off?1:0)
    slam(0,149-19*k,.019+.002*k,.454+.035*k,.173+.016*k,.114)
    f('119/drillSnap',.007*k,0,.042,.91-.059*k,.426,304,5640,.0006,.029)
    f('78/popTorch',.006,.001,.068,1.58-.10*k,.312,132,1370,.001,.053)
    for(let i=0;i<x.length;i++)x[i]*=(1-.992*ramp((i/sr-off*.49)/(off*.39)))*(1+(k===3?.39:.105)*ramp((i/sr-.002)/.006))
  })
  render('sunSpring'+k,[0,.772,.891,.844][k],(stem,f,slam,len,x)=>{
    // Keep a true silent prefix exactly as long as the full compression.
    // A shorter leg seeks over part of the prefix at a pitch of one.
    stem(.48,.93,1.24,t=>ramp((t-off)/.004))
    slam(off+.001,128-17*k,.031,.281+.034*k,.10,.027)
    f('78/diveTorch',.007*k,off,len-off,.74+.13*k,.244,148,1582,.006,.063)
    f('120/drillGust',.052,off+.002,len-off-.004,1.36+.27*k,.218,704,7640,.007,.081)
    // A brief springy upsweep and detuned overtone. Pitch and brightness
    // crest together, then the moving air loop takes over the tail.
    let theta=0
    for(let i=at(off);i<x.length;i++){
      const t=(i-at(off))/sr, crest=off*.89
      const spring=ramp(t/crest)
      const hz=274+53*k+(275+142*k*k)*spring*(1-.24*ramp((t-crest)/.041))
      theta+=tau*hz/sr
      const click=sin(theta)+.24*sin(1.97*theta+.39)*exp(-t/.021)
      x[i]+=(.184+.017*k)*ramp(t/.004)*exp(-t/.042)*click
      x[i]*=ramp(t/.003)*(1-.669*ramp((t-crest-.018)/.046))
    }
  })
  render('sunHit'+k,[0,.692,.816,.949][k],(stem,f,slam,len)=>{
    stem(.592,.916,.892,t=>.56+.538*exp(-t/.043))
    slam(.001,124-21*k,.036+.017*k,.313+.142*k,k===3?.331:.223,.106)
    f('119/drillSnap',.006,.001,.055,.97-.081*k,.285,714,7800,.0007,.041)
    f('59/melonSmash',.037,.004,.106,1.45-.18*k,.205,158,2950,.002,.083)
    if(k>=2){
      f('105/droneBlast',.02,.006,.94*len,1.62-.23*k,.54+.081*k,61,3040,.007,.78*len)
      f('78/roarTorch',.107,.008,.96*len,1.24-.19*k,.342,88,890,.014,.74*len)
      f('119/drillBreach',.037,.018,.24,1.15-.15*k,.307,134,2390,.009,.154)
    }
    if(k===3){
      f('119/drillSnap',.012,.002,.054,.50,.327,201,1520,.001,.036)
      f('78/popTorch',.028,.022,.29,.64,.28,172,3200,.018,.219)
      // The piercing edge traverses the body ahead of the pressure wave.
      f('119/drillZip',.032,.029,.078,1.67,.32,1260,7830,.007,.054)
      f('45/crack',.027,.056,.269,.54,.172,571,3790,.006,.196)
    }
  })
}
// Rolling, low detonation with a ragged fire tail. No extra attack on the
// switch from direct impact to the ring's delayed pressure wave.
render('sunBreach',.833,(stem,f,slam)=>{
  stem(.694,.594,.403)
  slam(.081,52,.132,.583,.067,.007)
  f('105/droneBlast',.106,.071,.77,.61,.592,45,964,.021,.613)
  f('78/roarTorch',.078,.076,.737,.63,.402,77,585,.046,.578)
  f('119/drillBreach',.139,.124,.56,.72,.251,196,2310,.096,.439)
})
render('sunSalvo',.704,(stem,f,slam)=>{
  stem(.5,.552,.618)
  slam(.002,109,.038,.353,.167,.09)
  f('78/budTorch',.006,.002,.154,1.32,.323,192,1600,.004,.109)
})
render('sunSeal',.827,(stem,f,slam)=>{
  stem(.676,.568,.65)
  slam(.004,86,.068,.49,.144,.101)
  f('105/droneBlast',.018,.006,.31,1.33,.464,86,1600,.007,.246)
  f('119/drillSnap',.012,.002,.075,.72,.235,650,6080,.0008,.049)
})
