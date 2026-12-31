// V203. Continuous intake, pressure, rail loading and reactive fire.
const fs=require('node:fs'), cp=require('node:child_process'), assert=require('node:assert/strict')
const ff=process.env.FFMPEG||require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const out='Audio-V203/', check=process.argv.includes('--verify'), sr=44100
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
  if(id==='sunHit3')for(let i=0;i<at(.014);i++)x[i]*=.43+.57*ramp(i/at(.013))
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
    if(id==='sunPyre')assert(which>=330&&which<=370,'missed crest')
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
cue('Draw',.575,1.21,(f,slam,len,x)=>{
  // Inhale, brace, draw the core in and leave a clean shoulder for the latch.
  f('78/budTorch',.043,.01,.21,1.08,.24,164,2220,.048,.131)
  f('78/roarTorch',.116,.06,.502,.749,.286,78,1440,.313,.109)
  f('78/roarTorch',.064,.606,.555,.563,.409,52,1395,.327,.11)
  f('120/drillGust',.078,.72,.419,.88,.15,436,2990,.298,.067)
  turbulence(x,8203,0,len,(t,u)=>{
    const late=t>=.6,v=late?(t-.6)/.6:t/.6
    const air=ramp(v/.812), grip=ramp((v-.775)/.163)
    const force=(late?.414:.186)+(late?.701:.533)*air-(late?.886:.627)*grip
    return [ramp(t/.091)*force*(1-ramp((t-1.091)/.093)),(late?286:164)+(late?933:451)*air-173*grip,
      .937-.36*air,.24+.19*air,.031,.23+.52*air,.084+.087*air,.218]
  })
  slam(.292,112,.096,.092,.011,0)
  slam(.892,81,.101,.163,.016,0)
  flecks(x,715,.158,7,.343,.092)
  flecks(x,864,.653,12,.424,.158)
})
cue('Step',.544,.193,(f,slam,len,x)=>{
  slam(0,121,.045,.435,.138,.03)
  f('78/popTorch',.017,.003,.156,1.37,.229,128,2630,.005,.113)
  turbulence(x,178,.004,.182,(t,u)=>[.383*ramp(t/.008)*exp(-t/.077),349+513*ramp(t/.051),.64,.35,.044,.581])
})
cue('Latch',.68,.301,(f,slam,len,x)=>{
  slam(.001,77,.076,.547,.141,.057)
  f('78/budTorch',.023,0,.097,1.16,.23,314,3950,.002,.074)
  f('78/roarTorch',.119,.012,.282,.77,.481,103,2470,.029,.194)
  turbulence(x,361,0,len,(t,u)=>[.64*ramp(t/.006)*exp(-t/.117),1240-1007*ramp(t/.123),.81,.33,.056,.44,.061,.28])
  flecks(x,715,.058,11,.187,.196)
})
cue('Hold',.341,1.44,(f,slam,len,x)=>{
  turbulence(x,741,0,len,(t,u)=>[.525+.118*cos(tau*u*2)+.053*sin(tau*u*5),348+54*cos(tau*u*2)+32*sin(tau*u*5),
    .914,.186,.016,.142,.044,.481],true)
  flecks(x,217,.074,18,1.273,.127)
})
cue('Pyre',.858,.859,(f,slam,len,x)=>{
  // Starts 44 ms after impact. The column folds at 312 and flares at 395 ms.
  f('78/diveTorch',.017,.003,.287,.883,.35,154,2490,.049,.136)
  f('78/roarTorch',.112,.09,.719,.635,.374,73,1846,.139,.519)
  f('105/droneBlast',.074,.323,.516,.674,.55,54,1380,.024,.42)
  slam(.05,86,.073,.171,.109,.028)
  slam(.34,54,.136,.947,.166,.04)
  turbulence(x,453,0,len,(t,u)=>{
    let a=ramp(t/.185),b=ramp((t-.356)/.483),roll=ramp((t-.179)/.089),flash=ramp((t-.266)/.077)
    return [ramp(t/.024)*(.13+.403*a-.288*roll+.611*flash)*(1-b),301+479*a+498*flash-864*b,.88,.47,.068,.372,.068,.6]
  })
  flecks(x,23,.123,14,.116,.126)
  flecks(x,243,.349,29,.42,.294)
})
cue('Flight',.672,1.8,(f,slam,len,x)=>{
  turbulence(x,620,0,len,(t,u)=>[.63+.026*sin(tau*u*7),537+123*sin(tau*u*4)+41*cos(tau*u*11),.708,.535,.071,.46,.018,.214],true)
})
cue('Rush',.486,.341,(f,slam,len,x)=>{
  f('78/diveTorch',.037,.003,.297,.858,.384,116,2810,.018,.156)
  turbulence(x,674,0,len,(t,u)=>[.78*ramp(t/.009)*exp(-t/.115),1824-1528*ramp(t/.121),.45,.63,.109,.983,0,.141])
})
for(let k=1;k<=3;k++){
  cue('Fire'+k,[0,.69,.78,.907][k],[0,.18,.301,.422][k],(f,slam,len,x)=>{
    slam(0,151-k*30,.018+.018*k,.384+.124*k,.241,.065)
    f('78/budTorch',.012,0,len,1.57-.211*k,.349,163,3430,.004,.78*len)
    f('119/drillSnap',.011,0,.048,1.28-.136*k,.271,581,5641,.0009,.039)
    if(k>1) f('105/droneBlast',.009,.006,len*.925,1.712-.228*k,.491,78,1932,.005,.81*len)
    if(k===3){
      f('78/roarTorch',.114,.036,.376,.741,.325,69,998,.019,.29)
      slam(.036,74,.068,.331,.118,.026)
      flecks(x,385,.012,13,.25,.204)
    }
    turbulence(x,186+k,0,len,(t,u)=>[.653*ramp(t/.002)*exp(-t/(.032+.026*k)),1830-1524*ramp(t/(.018+k*.013)),.743,.559,.107,.87,.067,.31])
  })
  const off=[0,.024,.032,.039][k]
  cue('Bank'+k,[0,.714,.812,.901][k],.088,(f,slam,len,x)=>{
    slam(0,167-27*k,.015+.005*k,.729,.207,.092)
    f('119/drillSnap',.01*k,0,.038,.924-.061*k,.373,372,4030,.0007,.033)
    f('78/popTorch',.007,0,.061,1.421-.147*k,.245,199,1934,.001,.040)
    turbulence(x,67+k,0,len,(t,u)=>[.43*ramp(t/.0016)*exp(-t/.021),1017-812*ramp(t/off),.811,.45,.122,.437])
    for(let i=0;i<x.length;i++)x[i]*=1-.99*ramp((i/sr-.412*off)/(.39*off))
  })
  cue('Spring'+k,[0,.817,.885,.948][k],off+.137+.013*k,(f,slam,len,x)=>{
    const run=len-off
    const rise=off*.592
    // The compressed contact is short and dark. The exit opens up fast.
    f('198/sunBank'+k,off,off,run,1.043,.552,249,5834,.004,.068)
    f('120/drillGust',.072,off+.002,run-.005,1.19+.283*k,.341,389,7140,.006,.099)
    slam(off+.002,114-17*k,.031+.012*k,.245+.119*k,.126,.042)
    turbulence(x,302+k,off,run,(t,u)=>{
      const p=ramp(t/rise),r=ramp((t-rise)/.086)
      return [(.57+.155*k)*ramp(t/.0031)*(1-.85*ramp((t-rise-.009)/.079)),314+27*k+(258+326*k+71*k*k)*(p-.56*r),
        .54,.52,.049,1.05,.061,.21]
    })
    let ph=0
    for(let i=at(off);i<x.length;i++){
      const t=(i-at(off))/sr
      ph+=tau*(284+33*k+(384+167*k*k)*ramp(t/rise)*(1-.29*ramp((t-rise)/.051)))/sr
      x[i]+=.356*ramp(t/.0029)*exp(-t/.052)*(sin(ph)+.24*sin(1.84*ph))
    }
  })
  cue('Hit'+k,[0,.57,.698,.908][k],[0,.225,.386,.555][k],(f,slam,len,x)=>{
    slam(0,129-k*24,.036+.022*k,.52+.107*k,.272,.081)
    f('59/melonSmash',.031,.002,.147,1.42-.191*k,.447,137,3210,.002,.109)
    f('119/drillSnap',.012,.001,.036,1.08-.092*k,.313,640,6330,.001,.033)
    if(k>1){
      f('105/droneBlast',.006,.006,len*.93,1.46-.195*k,.62,99,2134,.006,.63*len)
      f('78/roarTorch',.082,.04,len*.88,1.02-.117*k,.38,65,1480,.011,.74*len)
    }
    if(k===3){
      slam(.011,96,.043,.808,.253,.081)
      f('119/drillBreach',.073,.011,.204,.71,.52,134,2860,.003,.166)
      f('119/drillZip',.03,.042,.118,1.62,.524,838,6660,.004,.059)
      f('45/crack',.056,.067,.247,.664,.314,352,3980,.005,.21)
      flecks(x,298,.029,12,.27,.271)
      turbulence(x,675,.019,.126,(t,u)=>[.49*ramp(t/.003)*exp(-t/.037),2741-1928*ramp(t/.045),.11,.58,.14,1.11])
    }
    turbulence(x,k===3?411:428+k,0,len,(t,u)=>[.66*ramp(t/.003)*exp(-t/(.04+.026*k)),957-587*ramp(t/.044),.81,.58,.121,.66,.024,.44])
  })
}
cue('Breach',.844,.94,(f,slam,len,x)=>{
  slam(.08,57,.161,.721,.176,.025)
  f('105/droneBlast',.1,.071,.831,.578,.49,43,1253,.021,.58)
  f('78/roarTorch',.054,.079,.779,.71,.594,70,832,.042,.66)
  f('119/drillBreach',.081,.129,.651,.68,.32,201,2371,.058,.459)
  flecks(x,132,.096,29,.553,.225)
  turbulence(x,196,.067,.84,(t,u)=>[.704*ramp(t/.027)*exp(-t/.279),575-328*ramp(t/.193),.71,.57,.063,.38,.058,.64])
})
cue('Salvo',.726,.207,(f,slam,len,x)=>{
  slam(0,142,.043,.62,.183,.068)
  f('78/budTorch',.007,0,.193,1.39,.41,263,3183,.004,.148)
  turbulence(x,354,0,len,(t,u)=>[.63*ramp(t/.004)*exp(-t/.056),1309-870*ramp(t/.081),.44,.48,.14,.74])
})
cue('Seal',.68,.364,(f,slam,len,x)=>{
  slam(0,97,.069,.503,.22,.052)
  f('78/popTorch',.013,0,.292,.975,.53,188,1952,.002,.219)
  turbulence(x,1566,0,len,(t,u)=>[.49*ramp(t/.005)*exp(-t/.115),525+593*sin(PI*u),.49,.55,.041,.75,.05,.51])
})
