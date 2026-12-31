// V202. Continuous intake, pressure, rail loading and reactive fire.
const fs=require('node:fs'), cp=require('node:child_process'), assert=require('node:assert/strict')
const ff=process.env.FFMPEG||require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const out='Audio-V202/', check=process.argv.includes('--verify'), sr=44100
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
  const n=at(design[0]),len=n/sr,x=new Float64Array(n)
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
  design[1](layer,slam,len,x)
  if(id==='sunHit3')for(let i=0;i<at(.014);i++)x[i]*=.61+.39*ramp(i/at(.012))
  // Remove infrasonic offset, apply a soft knee, and keep a common peak
  // ceiling across all clips within a tier. No normalisation of the mix.
  let dc=0
  const wind=id==='sunFlight'||id==='sunHold', a=1-exp(-tau*28/sr)
  if(wind)for(const sample of x)dc+=a*(sample-dc)
  for(let i=0;i<n;i++){
    dc+=a*(x[i]-dc)
    const env=wind?1:ramp(i/22)*ramp((n-1-i)/at(.018))
    // Clear the direct strike before the delayed pressure wave arrives.
    // Keep the knock audible on straight shots with no ring detonation.
    const tail=id==='sunHit3'?1-.588*ramp((i/sr-.036)/.037):
      id==='sunHit2'?1-.21*ramp((i/sr-.041)/.05):
      id==='sunFire3'?1-.29*ramp((i/sr-.025)/.024):1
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
    console.log(id+' seam',seam.toFixed(4))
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


// Fractional bandwidth, two resonant air streams and turbulent low fire.
// Deterministic grains give each cue its own attack, even in a rapid series.
function turbulence(buf,seed,start,span,shape,loop=false){
  let m=seed*731+19, lp=0,low=0,hi=0,hot=0,last=0,phase=0,res=0,vel=0,r2=0,v2=0,grain=0
  let N=at(span),pad=loop?at(.12):0,L=new Float64Array(N+pad)
  function rand(){m=(Math.imul(m,1664525)+1013904223)>>>0;return m/2147483648-1}
  for(let j=0;j<L.length;j++){
    const t=j/sr, a=shape(t,t/span), [amp,hz,body,air,fizz,whip,pulse=0,embers=0]=a
    const w=rand(), b=rand()
    low+=.008*(w-low);lp+=.032*(w-lp);hot+=.19*(w-hot);hi+=.63*(b-hi)
    const c=2*sin(PI*hz/sr), c2=2*sin(PI*min(hz*2.17,7600)/sr)
    vel+=c*((b-hi)*1.6+w-res-.31*vel);res+=c*vel
    v2+=c2*(b-r2-.39*v2);r2+=c2*v2
    phase+=tau*hz*(1+.009*lp)/sr
    if(rand()>.996)grain=rand()
    grain*=.876
    last+=.0016*(rand()-last)
    L[j]=amp*(1+.2*tanh(last*29))*((lp-.84*low)*body*3.7+(hot-lp)*air+(b-hi)*fizz+
      whip*(.43*res+.088*r2+.15*sin(phase)*(.65+hot))+
      pulse*(sin(phase*.181)+.33*sin(phase*.36))+embers*grain*(b-hi))
  }
  if(loop)for(let j=0;j<pad;j++)L[j]=L[N+j]*(1-ramp(j/pad))+L[j]*ramp(j/pad)
  for(let j=0,o=at(start);j<N&&o+j<buf.length;j++)buf[o+j]+=L[j]
}
const cue=(name,amp,dur,work)=>render('sun'+name,amp,[dur,work])
// A softly flexing membrane and two pressure pulses linked to the plant's
// forward breath and brace. Small flares are distributed over the flame.
function flecks(x,seed,time,count,duration,level){
  let m=seed
  function rand(){m=(Math.imul(m,1664525)+1013904223)>>>0;return m/4294967296}
  for(let j=0;j<count;j++){
    let offset=at(time+duration*(j+rand())/count),span=.009+.021*rand(),amp=level*(.32+.68*rand()),lo=0
    for(let i=offset;i<min(x.length,offset+at(span));i++){
      let u=(i-offset)/sr/span, a=rand()*2-1
      lo+=.27*(a-lo)
      x[i]+=amp*ramp(u/.075)*exp(-5*u)*(.29*a+2.03*lo)
    }
  }
}
cue('Draw',.539,1.21,(f,slam,len,x)=>{
  f('78/budTorch',.03,.015,.216,1.24,.183,116,2150,.031,.125)
  f('78/roarTorch',.118,.082,.516,.832,.25,113,1720,.35,.105)
  f('78/roarTorch',.044,.615,.566,.598,.35,62,1390,.36,.119)
  f('120/drillGust',.104,.719,.473,.82,.106,397,2480,.364,.090)
  turbulence(x,823,0,len,(t,u)=>{
    const press=t>=.6,v=press?(t-.6)/.6:t/.6
    const inhale=ramp(v/.83),fold=ramp((v-.835)/.148)
    const amount=(press?.45:.26)+(.44+.12*Number(press))*inhale-.56*fold
    return [ramp(t/.129)*amount*(1-ramp((t-1.098)/.086)),(press?298:216)+(press?722:352)*inhale,
      .81-.24*inhale,.22+.23*inhale,.029,.26+.36*inhale,.025,.116]
  })
  flecks(x,807,.215,12,.897,.165)
})
cue('Step',.525,.193,(f,slam,len,x)=>{
  slam(0,113,.039,.39,.123,.042)
  f('78/popTorch',.015,.003,.156,1.51,.292,143,2790,.005,.116)
  turbulence(x,147,.008,.18,(t,u)=>[.41*ramp(t/.011)*exp(-t/.064),430+510*ramp(t/.062),.61,.32,.043,.53])
})
cue('Latch',.69,.301,(f,slam,len,x)=>{
  slam(.002,81,.065,.392,.142,.046)
  f('78/budTorch',.018,0,.085,1,.284,330,4430,.002,.066)
  f('78/roarTorch',.142,.009,.282,.86,.437,131,2070,.031,.211)
  turbulence(x,297,0,len,(t,u)=>[.56*ramp(t/.008)*exp(-t/.107),1190-927*ramp(t/.104),.77,.36,.052,.37,.027,.41])
  flecks(x,714,.042,8,.202,.205)
})
cue('Hold',.375,1.44,(f,slam,len,x)=>{
  turbulence(x,173,0,len,(t,u)=>[.53+.039*cos(tau*u*3)+.028*sin(tau*u*7),461+43*cos(tau*u*3)+53*sin(tau*u*7),
    .81,.316,.031,.124,0,.28],true)
  flecks(x,214,.047,31,1.328,.185)
})
cue('Pyre',.83,.859,(f,slam,len,x)=>{
  // Ground flash, rising column, recoil and residual ash.
  f('78/diveTorch',.015,.003,.44,.815,.51,110,2710,.032,.298)
  f('78/roarTorch',.109,.119,.713,.689,.624,83,1846,.153,.389)
  slam(.025,76,.084,.34,.11,.04)
  slam(.177,56,.138,.52,.142,.037)
  turbulence(x,451,0,len,(t,u)=>{
    let a=ramp(t/.21),b=ramp((t-.244)/.569)
    return [ramp(t/.012)*(.22+.71*a)*(1-b),364+571*a-624*b,.87,.53,.079,.372,.084,.57]
  })
  flecks(x,19,.14,37,.66,.264)
})
cue('Flight',.69,1.8,(f,slam,len,x)=>{
  turbulence(x,604,0,len,(t,u)=>[.64+.032*sin(tau*u*6),628+164*sin(tau*u*4),.63,.534,.083,.482,.01,.237],true)
})
cue('Rush',.475,.341,(f,slam,len,x)=>{
  f('78/diveTorch',.031,.012,.28,.9,.38,124,2200,.019,.165)
  turbulence(x,663,0,len,(t,u)=>[.72*ramp(t/.012)*exp(-t/.105),1541-1287*ramp(t/.132),.38,.68,.11,.95,0,.13])
})
for(let k=1;k<=3;k++){
  cue('Fire'+k,[0,.69,.78,.907][k],[0,.18,.301,.422][k],(f,slam,len,x)=>{
    slam(0,142-k*26,.019+.016*k,.359+.107*k,.218,.052)
    f('78/budTorch',.012,0,len,1.66-.22*k,.32,180,3800,.004,.78*len)
    f('119/drillSnap',.011,0,.048,1.19-.119*k,.258,618,5210,.0009,.039)
    if(k>1) f('105/droneBlast',.009,.006,len*.925,1.73-.215*k,.47,96,1845,.005,.81*len)
    if(k===3){
      f('78/roarTorch',.114,.036,.376,.741,.325,69,998,.019,.29)
      slam(.042,72,.056,.291,.103,.032)
      flecks(x,385,.012,13,.25,.204)
    }
    turbulence(x,162+k,0,len,(t,u)=>[.62*ramp(t/.003)*exp(-t/(.027+.023*k)),1580-1262*ramp(t/(.022+k*.011)),.73,.54,.114,.76,.058,.25])
  })
  const off=[0,.024,.032,.039][k]
  cue('Bank'+k,[0,.714,.812,.901][k],.088,(f,slam,len,x)=>{
    slam(0,162-24*k,.014+.004*k,.638,.218,.103)
    f('119/drillSnap',.01*k,0,.038,.91-.054*k,.387,396,4350,.0007,.033)
    f('78/popTorch',.007,0,.061,1.421-.147*k,.245,199,1934,.001,.040)
    turbulence(x,67+k,0,len,(t,u)=>[.43*ramp(t/.0016)*exp(-t/.021),1174-921*ramp(t/off),.71,.49,.124,.51])
    for(let i=0;i<x.length;i++)x[i]*=1-.986*ramp((i/sr-.44*off)/(.405*off))
  })
  cue('Spring'+k,[0,.793,.877,.948][k],off+.137+.013*k,(f,slam,len,x)=>{
    const run=len-off
    const rise=off*.694
    // The compressed contact is short and dark. The exit opens up fast.
    f('198/sunBank'+k,off,off,run,1.024,.436,303,5550,.004,.068)
    f('120/drillGust',.072,off+.002,run-.005,1.13+.28*k,.315,416,7040,.006,.099)
    slam(off+.002,107-14*k,.029+.01*k,.203+.082*k,.101,.034)
    turbulence(x,32+k,off,run,(t,u)=>{
      const p=ramp(t/rise),r=ramp((t-rise)/.086)
      return [(.59+.13*k)*ramp(t/.0037)*(1-.85*ramp((t-rise-.009)/.079)),314+27*k+(239+285*k+77*k*k)*(p-.56*r),
        .54,.52,.049,1.05,.061,.21]
    })
    let ph=0
    for(let i=at(off);i<x.length;i++){
      const t=(i-at(off))/sr
      ph+=tau*(284+33*k+(384+167*k*k)*ramp(t/rise)*(1-.29*ramp((t-rise)/.051)))/sr
      x[i]+=.23*ramp(t/.003)*exp(-t/.041)*(sin(ph)+.24*sin(1.84*ph))
    }
  })
  cue('Hit'+k,[0,.57,.698,.84][k],[0,.225,.386,.555][k],(f,slam,len,x)=>{
    slam(0,124-k*22,.034+.02*k,.49+.103*k,.25,.086)
    f('59/melonSmash',.031,.002,.147,1.37-.192*k,.491,128,3420,.002,.109)
    f('119/drillSnap',.012,.001,.036,1.06-.092*k,.276,672,5800,.001,.033)
    if(k>1){
      f('105/droneBlast',.006,.006,len*.93,1.46-.195*k,.62,99,2134,.006,.63*len)
      f('78/roarTorch',.082,.04,len*.88,1.02-.117*k,.38,65,1480,.011,.74*len)
    }
    if(k===3){
      slam(.011,91,.041,.565,.234,.078)
      f('119/drillBreach',.073,.011,.204,.71,.52,134,2860,.003,.166)
      f('119/drillZip',.033,.013,.107,1.44,.59,824,6460,.004,.059)
      f('45/crack',.054,.054,.246,.68,.31,394,4420,.005,.21)
      flecks(x,298,.029,12,.27,.271)
      turbulence(x,675,.019,.126,(t,u)=>[.49*ramp(t/.003)*exp(-t/.037),2741-1928*ramp(t/.045),.11,.58,.14,1.11])
    }
    turbulence(x,408+k,0,len,(t,u)=>[.66*ramp(t/.003)*exp(-t/(.04+.026*k)),957-587*ramp(t/.044),.81,.58,.121,.66,.024,.44])
  })
}
cue('Breach',.91,.94,(f,slam,len,x)=>{
  slam(.08,57,.153,.604,.139,.025)
  f('105/droneBlast',.1,.071,.831,.578,.49,43,1253,.021,.58)
  f('78/roarTorch',.054,.079,.779,.71,.594,70,832,.042,.66)
  f('119/drillBreach',.081,.129,.651,.68,.32,201,2371,.058,.459)
  flecks(x,132,.096,29,.553,.264)
  turbulence(x,196,.067,.84,(t,u)=>[.74*ramp(t/.027)*exp(-t/.279),575-328*ramp(t/.193),.71,.57,.063,.38,.058,.64])
})
cue('Salvo',.726,.207,(f,slam,len,x)=>{
  slam(0,131,.041,.55,.17,.071)
  f('78/budTorch',.007,0,.193,1.39,.41,263,3183,.004,.148)
  turbulence(x,354,0,len,(t,u)=>[.63*ramp(t/.004)*exp(-t/.056),1309-870*ramp(t/.081),.44,.48,.14,.74])
})
cue('Seal',.68,.364,(f,slam,len,x)=>{
  slam(0,104,.055,.43,.209,.058)
  f('78/popTorch',.013,0,.292,.975,.53,188,1952,.002,.219)
  turbulence(x,1566,0,len,(t,u)=>[.49*ramp(t/.005)*exp(-t/.115),525+593*sin(PI*u),.49,.55,.041,.75,.05,.51])
})
