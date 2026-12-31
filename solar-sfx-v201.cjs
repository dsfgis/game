// V201. Continuous intake, pressure, rail loading and reactive fire.
const fs=require('node:fs'), cp=require('node:child_process'), assert=require('node:assert/strict')
const ff=process.env.FFMPEG||require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const out='Audio-V201/', check=process.argv.includes('--verify'), sr=44100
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
cue('Draw',.57,1.21,(f,slam,len,x)=>{
  // One uninterrupted inward rush, no repeated breath or musical interval.
  f('78/budTorch',.01,0,.198,1.41,.27,270,4830,.011,.152)
  f('78/roarTorch',.086,.14,1.06,.74,.27,64,995,.64,.105)
  f('120/drillGust',.02,.51,.68,.88,.15,620,4100,.51,.114)
  turbulence(x,72,0,len,(t,u)=>{
    const p=ramp(u),q=ramp((u-.41)/.59), swell=.155+.45*p+.23*q+.12*exp(-((t-.54)**2)/.006)
    return [ramp(t/.056)*swell*(1-.81*ramp((t-1.127)/.069)),344+422*p+594*q+22*sin(17*t),
       .51+.19*q,.34,.052,.65+.55*q,.062+.084*p,.18]
  })
})
cue('Step',.51,.172,(f,slam,len,x)=>{
  slam(0,131,.033,.35,.148,.061)
  f('78/popTorch',.009,.005,.146,1.72,.24,265,3514,.003,.112)
  turbulence(x,41,0,len,(t,u)=>[.35*ramp(t/.006)*exp(-t/.041),940-530*ramp(t/.106),.13,.3,.04,1])
})
cue('Latch',.66,.26,(f,slam,len,x)=>{
  slam(0,84,.056,.373,.104,.078)
  f('119/drillSnap',.012,0,.052,.8,.32,680,5500,.001,.045)
  f('78/roarTorch',.115,.022,.226,1.21,.26,271,1726,.018,.194)
  turbulence(x,217,0,len,(t,u)=>[.49*ramp(t/.004)*exp(-t/.072),1580-1130*ramp(t/.118),.25,.23,.037,.72,.103,.18])
})
cue('Hold',.465,1.44,(f,slam,len,x)=>{
  turbulence(x,91,0,len,(t,u)=>[.62+.084*cos(tau*u*3)+.05*sin(tau*u*7),695+47*cos(tau*u*3)+17*sin(tau*u*7),
    .725,.25,.046,.38,.091,.34],true)
})
cue('Flight',.535,1.8,(f,slam,len,x)=>{
  turbulence(x,322,0,len,(t,u)=>[.58+.05*sin(tau*u*6),793+95*sin(tau*u*4),.58,.58,.102,.66,.012,.21],true)
})
cue('Rush',.475,.341,(f,slam,len,x)=>{
  f('78/diveTorch',.031,.012,.28,.9,.38,124,2200,.019,.165)
  turbulence(x,171,0,len,(t,u)=>[.61*ramp(t/.024)*exp(-t/.12),1234-850*ramp(t/.202),.38,.68,.11,.95,0,.13])
})
for(let k=1;k<=3;k++){
  cue('Fire'+k,[0,.69,.78,.907][k],[0,.18,.301,.422][k],(f,slam,len,x)=>{
    slam(0,133-k*22,.025+.012*k,.405+.064*k,.206,.08)
    f('78/budTorch',.012,0,len,1.66-.22*k,.32,180,3800,.004,.78*len)
    f('119/drillSnap',.009,0,.044,1.14-.092*k,.33,670,6600,.0009,.039)
    if(k>1) f('105/droneBlast',.009,.006,len*.925,1.73-.215*k,.47,96,1845,.005,.81*len)
    if(k===3){
      f('78/roarTorch',.114,.036,.376,.741,.325,69,998,.019,.29)
      slam(.051,64,.039,.253,.076,.016)
    }
    turbulence(x,32+k,0,len,(t,u)=>[.57*ramp(t/.003)*exp(-t/(.038+.019*k)),1911-1540*ramp(t/(.048+k*.013)),.56,.46,.205,.56,.023,.26])
  })
  const off=[0,.024,.032,.039][k]
  cue('Bank'+k,[0,.714,.812,.901][k],.088,(f,slam,len,x)=>{
    slam(0,157-20*k,.017+.003*k,.592,.201,.127)
    f('119/drillSnap',.007*k,0,.038,.98-.065*k,.421,479,5940,.0007,.033)
    f('78/popTorch',.007,0,.061,1.421-.147*k,.245,199,1934,.001,.040)
    turbulence(x,53+k,0,len,(t,u)=>[.34*ramp(t/.0014)*exp(-t/.027),940-640*ramp(t/off),.77,.44,.101,.45])
    for(let i=0;i<x.length;i++)x[i]*=1-.986*ramp((i/sr-.44*off)/(.405*off))
  })
  cue('Spring'+k,[0,.793,.877,.948][k],off+.137+.013*k,(f,slam,len,x)=>{
    const run=len-off
    const rise=off*.755
    // The compressed contact is short and dark. The exit opens up fast.
    f('198/sunBank'+k,off,off,run,1.07,.39,324,5980,.004,.068)
    f('120/drillGust',.072,off+.002,run-.005,1.13+.28*k,.315,416,7040,.006,.099)
    slam(off+.002,111-13*k,.036+.006*k,.18+.05*k,.083,.025)
    turbulence(x,12+k,off,run,(t,u)=>{
      const p=ramp(t/rise),r=ramp((t-rise)/.086)
      return [(.63+.106*k)*ramp(t/.005)*(1-.85*ramp((t-rise-.009)/.079)),371+42*k+(208+264*k+61*k*k)*(p-.43*r),
        .437,.47,.067,.88,.054,.18]
    })
    let ph=0
    for(let i=at(off);i<x.length;i++){
      const t=(i-at(off))/sr
      ph+=tau*(298+44*k+(346+183*k*k)*ramp(t/rise)*(1-.29*ramp((t-rise)/.051)))/sr
      x[i]+=.26*ramp(t/.004)*exp(-t/.051)*(sin(ph)+.24*sin(1.84*ph))
    }
  })
  cue('Hit'+k,[0,.614,.723,.951][k],[0,.225,.386,.555][k],(f,slam,len,x)=>{
    slam(0,121-k*21,.044+.017*k,.47+.086*k,.258,.126)
    f('59/melonSmash',.048,.001,.131,1.32-.177*k,.38,147,3970,.002,.109)
    f('119/drillSnap',.009,.002,.048,.97-.1*k,.33,650,6950,.001,.033)
    if(k>1){
      f('105/droneBlast',.006,.006,len*.93,1.46-.195*k,.62,99,2134,.006,.63*len)
      f('78/roarTorch',.082,.04,len*.88,1.02-.117*k,.38,65,1480,.011,.74*len)
    }
    if(k===3){
      slam(.012,77,.041,.676,.171,.085)
      f('119/drillBreach',.073,.011,.204,.71,.52,134,2860,.003,.166)
      f('119/drillZip',.048,.024,.087,1.79,.49,920,7310,.004,.059)
      f('45/crack',.054,.054,.246,.68,.31,394,4420,.005,.21)
      turbulence(x,95,.023,.126,(t,u)=>[.49*ramp(t/.003)*exp(-t/.037),2741-1928*ramp(t/.045),.11,.58,.14,1.11])
    }
    turbulence(x,107+k,0,len,(t,u)=>[.57*ramp(t/.003)*exp(-t/(.047+.023*k)),724-341*ramp(t/.057),.67,.47,.16,.77,.012,.37])
  })
}
cue('Breach',.766,.94,(f,slam,len,x)=>{
  slam(.079,55,.158,.568,.114,.019)
  f('105/droneBlast',.1,.071,.831,.578,.49,43,1253,.021,.58)
  f('78/roarTorch',.054,.079,.779,.71,.594,70,832,.042,.66)
  f('119/drillBreach',.081,.129,.651,.68,.32,201,2371,.058,.459)
  turbulence(x,143,.067,.84,(t,u)=>[.74*ramp(t/.027)*exp(-t/.279),575-328*ramp(t/.193),.71,.57,.063,.38,.058,.64])
})
cue('Salvo',.726,.207,(f,slam,len,x)=>{
  slam(0,131,.041,.55,.17,.071)
  f('78/budTorch',.007,0,.193,1.39,.41,263,3183,.004,.148)
  turbulence(x,307,0,len,(t,u)=>[.63*ramp(t/.004)*exp(-t/.056),1309-870*ramp(t/.081),.44,.48,.14,.74])
})
cue('Seal',.68,.364,(f,slam,len,x)=>{
  slam(0,104,.055,.43,.209,.058)
  f('78/popTorch',.013,0,.292,.975,.53,188,1952,.002,.219)
  turbulence(x,156,0,len,(t,u)=>[.49*ramp(t/.005)*exp(-t/.115),525+593*sin(PI*u),.49,.55,.041,.75,.05,.51])
})
