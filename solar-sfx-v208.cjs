// V208. Breath and lock, then three different rail attacks and an exit burst.
// Local game samples and synthesized transients only.
const fs=require('node:fs'), cp=require('node:child_process'), assert=require('node:assert/strict')
const ff=process.env.FFMPEG||require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const out='Audio-V208/', check=process.argv.includes('--verify'), sr=44100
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
  // The final little vacuum makes the latch and the following attack stand apart.
  if(id==='sunDraw'){
    for(let j=0;j<2;j++){
      cavity(x,j+.157,.685,106+j*36,318+j*122,.313,.303,.49,.136+j*.057,.26)
      turbulence(x,455+j,j+.062,.827,(t,u)=>[.196*ramp(u/.7)*ramp((1-u)/.16),245+790*u*u,.889,.54,.029,.53,.06,.26])
    }
    for(let i=0;i<n;i++){
      const t=i/sr
      const dive=ramp((t-1.782)/.131)
      x[i]*=(1-.854*dive)*(1-.36*ramp((t%1-.837)/.104))
    }
  }
  if(id==='sunPyre'){
    for(let i=0;i<n;i++)x[i]*=1-.82*ramp((i/sr-.188)/.09)*(1-ramp((i/sr-.3)/.045))
    flecks(x,823,.413,16,.399,.236)
    slam(.34,72,.132,.53,.33,.072)
  }
  if(id==='sunHit3')for(let i=0;i<at(.014);i++)x[i]*=.834+.166*ramp(i/at(.009))
  // Give the impact a short, ragged edge that survives a bass cut.
  // In the third release keep the spring's bottom while reining in the hiss.
  if(id==='sunHit3'||id==='sunSpring3'){
    const impact=id==='sunHit3',offset=impact?0:at(.039)
    const a=1-exp(-tau*335/sr),b=1-exp(-tau*4140/sr)
    let low=0,upper=0
    for(let i=offset;i<n;i++){
      const t=(i-offset)/sr
      low+=(x[i]-low)*a
      upper+=(x[i]-upper)*b
      const mid=upper-low
      if(impact){
        const attack=ramp(t/.002)*(1-ramp((t-.041)/.039))
        x[i]+=attack*(1.06*mid+.186*tanh(4.5*mid))
      }else{
        x[i]=.74*x[i]+.64*low
      }
    }
  }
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
    const tail=id==='sunHit3'?1-.33*ramp((i/sr-.045)/.052):
      id==='sunHit2'?1-.21*ramp((i/sr-.041)/.05):
      id==='sunFire3'?1-.29*ramp((i/sr-.025)/.024):1
    // Separate main pressure front from the lower, receding fire bed.
    const sec=i/sr
    const pressure=id==='sunPyre'?1-.31*ramp((sec-.35)/.052):
      id==='sunBreach'?.68+.32*ramp((sec-.081)/.025)-.21*ramp((sec-.117)/.069):1
    x[i]=tanh((x[i]-dc)*(spring?1.64:1.42))*env*tail*pressure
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
// Gliding cavity resonances, with a fast non-tonal transient and a soft release.
// Frequencies here describe one pressure event, never a repeated musical tone.
function cavity(x,start,dur,from,to,glide,attack,tail,amount,grit=.25){
  const n=at(start)
  let phase=0
  for(let i=n;i<min(x.length,n+at(dur));i++){
    const t=(i-n)/sr, f=to+(from-to)*exp(-t/glide)
    phase+=tau*f*(1+.018*cos(115*t)+.011*sin(411*t))/sr
    const shape=ramp(t/attack)*exp(-t/tail)*ramp((dur-t)/min(.021,dur*.23))
    const ring=sin(phase)+grit*(sin(phase*1.83+.7)+.54*sin(phase*3.11+.26))*exp(-t/(glide*1.43))
    x[i]+=amount*shape*tanh(1.4*ring)
  }
}
// A native 2-second intake. Deliberate pockets at 1.00 and 2.00 leave
// room for the discrete catches; the body stays airy even on a phone.
cue('Draw',.525,2,(f,slam,len,x)=>{
  f('41/fire',.003,0,.123,.85,.074,230,2450,.057,.063)
  for(let j=0;j<2;j++){
    const start=j, flare=.76-.058*j
    turbulence(x,1206+j,start,.994,(t,u)=>{
      const inhale=ramp(u/flare), brace=1-ramp((t-.795)/.197)
      const pressure=(.144+.47*inhale+.09*j)*ramp(t/.21)*brace
      return [pressure,195+176*j+(521+428*j)*inhale**1.4,.8-.25*inhale,.28+.18*inhale,.027,.39+.21*inhale,.021,.288]
    })
    f('78/budTorch',.014,start+.057,.294,.82-j*.12,.104+j*.05,140,2750,.117,.172)
    f('78/roarTorch',.082,start+.162,.755,.73-j*.11,.136+.091*j,88,1190,.469,.151)
    f('120/drillGust',.053,start+.41,.543,1.22+.34*j,.159+.042*j,446,4690,.286,.138)
    cavity(x,start+.464,.512,94+j*28,221+j*56,.28,.233,.784,.103+.028*j,.23)
    flecks(x,610+j,start+.154,11+12*j,.682,.113+j*.047)
  }
})
cue('Step',.432,.179,(f,slam,len,x)=>{
  turbulence(x,254,0,len,(t,u)=>[.61*ramp(t/.011)*exp(-t/.056),377+1128*ramp(t/.067),.56,.26,.051,.615,.01,.5])
  cavity(x,.003,.125,284,662,.036,.007,.049,.272,.19)
  slam(.002,148,.028,.38,.17,.051)
  flecks(x,140,.009,9,.124,.191)
})
cue('Latch',.586,.231,(f,slam,len,x)=>{
  slam(.001,112,.046,.469,.207,.041)
  cavity(x,.039,.16,402,163,.022,.007,.063,.21,.21)
  f('78/popTorch',.031,.006,.175,1.19,.269,194,2980,.005,.149)
  cavity(x,.018,.17,277,104,.032,.017,.058,.28,.35)
  turbulence(x,963,0,len,(t,u)=>[.41*ramp(t/.005)*exp(-t/.085),534+556*sin(PI*u),.71,.43,.091,.446,.077,.681])
  flecks(x,459,.008,14,.17,.21)
})
cue('Hold',.412,1.44,(f,slam,len,x)=>{
  // A seamless 3-breath cycle, with the strongest ember varying on each pulse.
  turbulence(x,92,0,len,(t,u)=>{
     const roll=.5+.5*cos(tau*u*3-.67), drift=sin(tau*u*2+.66)
     return [.41+.211*roll+.049*drift,153+155*roll+34*drift,.78,.221,.028,.156,.062,.49]
  },true)
  for(let j=0;j<3;j++){
    const t=.046+j*.48
    cavity(x,t,.272,128+j*9,56,.061,.073,.131,.211+.021*j,.317)
    flecks(x,88+j,t+.061,3+j,.22,.182)
  }
})
cue('Pyre',.846,.859,(f,slam,len,x)=>{
  f('78/diveTorch',.017,.004,.267,.885,.327,148,2327,.048,.14)
  f('78/roarTorch',.112,.09,.719,.635,.375,75,1742,.14,.483)
  f('105/droneBlast',.074,.323,.516,.674,.53,54,1380,.024,.42)
  slam(.05,86,.073,.171,.109,.028)
  slam(.34,61,.147,.94,.271,.083)
  f('199/sunBreach',.112,.316,.478,.94,.47,136,3181,.031,.283)
  flecks(x,206,.348,56,.446,.28)
  turbulence(x,453,0,len,(t,u)=>{
    let a=ramp(t/.185),b=ramp((t-.356)/.483),roll=ramp((t-.179)/.089),flash=ramp((t-.266)/.077)
    return [ramp(t/.024)*(.13+.403*a-.288*roll+.611*flash)*(1-b),301+479*a+498*flash-864*b,.88,.47,.068,.372,.068,.6]
  })
  flecks(x,23,.105,12,.136,.27)
  flecks(x,243,.349,29,.42,.319)
  flecks(x,91,.548,15,.26,.278)
  cavity(x,.36,.409,201,51,.066,.011,.126,.28,.215)
})
cue('Flight',.768,1.8,(f,slam,len,x)=>{
  turbulence(x,816,0,len,(t,u)=>{
    let roll=sin(tau*u*4)+.68*cos(tau*u*7)
    return [1.03+.097*roll,574+128*roll+57*cos(tau*u*13),.625,.371,.093,.39,.025,.302]
  },true)
})
cue('Rush',.479,.242,(f,slam,len,x)=>{
  f('78/diveTorch',.033,.038,.193,1.19,.342,164,2530,.023,.148)
  turbulence(x,623,0,len,(t,u)=>[.695*ramp((t-.021)/.026)*exp(-t/.12),558+1131*ramp(t/.046)-1298*ramp((t-.047)/.153),.35,.382,.068,.92,.024,.16])
})
for(let k=1;k<=3;k++){
  // The front comes from a hollow pod, the tail from a separate gas jet.
  cue('Fire'+k,[0,.632,.725,.842][k],[0,.16,.221,.31][k],(f,slam,len,x)=>{
    f('41/fire',0,0,.116,1.34-.115*k,.51,335,5670,.001,.071)
    f('199/sunFire'+k,0,.002,len-.003,1.13-.04*k,.32+.119*k,86,3270,.002,.11)
    cavity(x,0,.125,647-42*k,199-25*k,.014,.001,.026+.006*k,.505,.245)
    slam(.003,156-25*k,.026+.008*k,.285+.158*k,.158,.077)
    if(k>1)f('78/diveTorch',.058,.009,len-.01,1.31-.133*k,.238+.069*k,153,3960,.003,.133)
    if(k===3){
      slam(.018,62,.075,.487,.166,.067)
      slam(.039,91,.046,.289,.08,.062)
      f('119/drillBreach',.032,.004,.096,1.079,.234,502,4781,.002,.064)
    }
    // A short cork-like mouth pop, followed by gas instead of a continuous hiss.
    cavity(x,.003,.083,885-k*108,343-k*53,.009,.0014,.024,.426,.125)
    turbulence(x,990+k,0,len,t=>[(.274+.18*k)*ramp(t/.004)*exp(-t/(.019+.022*k)),
      1749-1321*ramp(t/(.029+.011*k)),.705,.682,.094,.495,.045,.571])
    flecks(x,531+k,.022,3+4*k,len*.55,.169)
  })
  const off=[0,.024,.032,.039][k]
  cue('Bank'+k,[0,.493,.576,.674][k],.088,(f,slam,len,x)=>{
    // Rail contact and lowering pressure. A deep, short knock stops cleanly.
    slam(0,198-39*k,.012+.004*k,.46+k*.103,.24,.094)
    if(k===1)cavity(x,0,off,810,251,.009,.001,.018,.446,.214)
    else f('45/crack',.008,.0007,off,1.17-.153*k,.138+k*.072,238,4790,.0007,.015)
    if(k===3)slam(.001,64,.032,.64,.226,.078)
    f('199/sunBank'+k,.001,0,off,.98,.31+k*.062,84,1830,.0009,off*.55)
    cavity(x,0,off,482-44*k,91,.006+.001*k,.0014,.012,.56,.224)
    f('119/drillSnap',.009*k,0,.033,.928-.06*k,.251,338,3560,.0007,.029)
    turbulence(x,541+k,0,len,(t,u)=>[.38*ramp(t/.0015)*exp(-t/.016),932-683*ramp(t/off),.921,.336,.092,.317])
    for(let i=0;i<x.length;i++)x[i]*=1-ramp((i/sr-.413*off)/(.367*off))
  })
  cue('Spring'+k,[0,.635,.692,.641][k],off+.125+.014*k,(f,slam,len,x)=>{
    const run=len-off, rise=.011+.004*k
    if(k===1)cavity(x,off,.112,275,899,.014,.0018,.034,.516,.16)
    if(k===2)slam(off+.006,88,.052,.382,.192,.074)
    if(k===3){
      slam(off+.004,66,.074,.483,.24,.051)
      f('105/droneBlast',.015,off+.012,.134,.73,.261,134,2312,.004,.087)
      flecks(x,1294,off+.034,11,.107,.206)
    }
    // Preserve the original snap with a shorter, widening jet. The prefix
    // lets the client shorten a tight corner without moving the pitch.
    f('198/sunBank'+k,off,off,run,1.12-.033*k,.91-.062*k,218,5060,.002,.075)
    f('199/sunBank'+k,off+.003,off,run,.94,.224+.076*k,68,1470,.002,.089)
    flecks(x,811+k,off+.006,6+3*k,run*.75,.18)
    f('120/drillGust',.064,off+.004,run-.005,1.231+.284*k,.181,376,4530,.003,.079)
    slam(off+.002,117-18*k,.023+.011*k,.303+.112*k,.176,.063)
    cavity(x,off,.101+.01*k,194+34*k,581+276*k,.012+.002*k,.0026,.032+.001*k,.471,.152)
    turbulence(x,332+k,off,run,(t,u)=>{
      const p=ramp(t/rise),release=ramp((t-rise)/.069)
      return [(.55+.12*k)*ramp(t/.0033)*(1-.961*ramp((t-rise-.008)/.064)),
         294+48*k+(288+261*k+68*k*k)*(p-.64*release),.628,.511,.045,.575,.021,.394]
    })
  })
  cue('Hit'+k,[0,.675,.755,.817][k],[0,.212,.341,.567][k],(f,slam,len,x)=>{
    // Split the shell first. A second rougher, lower pulse overlaps the
    // first. Keep body harmonics above the bass extension for small speakers.
    f('41/hit',.002,0,.107,1.22-.094*k,.363,279,6830,.001,.069)
    f('45/crack',.007,.001,.112,1.42-.194*k,.247,410,6280,.0011,.091)
    f('59/melonSmash',.018,.006,.144,1.52-.194*k,.287,198,4040,.001,.115)
    f('199/sunHit'+k,.004,.006,.148+.018*k,1.12-.05*k,.53,126,2730,.005,.095)
    f('78/popTorch',.012,.021,len-.022,1.26-.11*k,.413,173,3310,.006,.134)
    slam(.002,134-k*21,.023+.016*k,.365+.089*k,.288,.2)
    cavity(x,.001,.072,843-98*k,237-31*k,.008,.0013,.024,.337,.51)
    if(k===1)cavity(x,.004,.138,737,189,.009,.002,.036,.425,.29)
    if(k>=2){
      cavity(x,.044,.142,241,97,.036,.006,.054,.313,.37)
      slam(.013,136-21*k,.027+.011*k,.337+.08*k,.243,.074)
      f('76/popHusk',.037,.009,.194,.987-.055*k,.442,255,3710,.003,.128)
      flecks(x,694+k,.024,8,.17,.216)
    }
    if(k===3){
      f('119/drillBreach',.042,.009,.224,.726,.612,121,4340,.004,.16)
      f('119/drillZip',.018,.041,.119,1.537,.615,564,6690,.004,.086)
      f('105/droneBlast',.032,.029,.469,.776,.391,65,1260,.026,.339)
      slam(.014,58,.124,.925,.295,.119)
      cavity(x,.02,.117,333,138,.017,.003,.041,.357,.327)
      flecks(x,584,.128,15,.327,.174)
      cavity(x,.009,.129,465,193,.019,.002,.055,.415,.581)
      turbulence(x,759,.006,.146,(t,u)=>[.635*ramp(t/.0023)*exp(-t/.056),3157-2443*ramp(t/.074),.313,.624,.251,.989,.094,.644])
      flecks(x,911,.057,18,.32,.336)
    }
    turbulence(x,396+k,0,len,(t,u)=>[(.48+k*.104)*ramp(t/.003)*exp(-t/(.024+.019*k)),1428-934*ramp(t/.039),.651,.69,.206,.63,.035,.54])
  })
}
cue('Breach',.941,.93,(f,slam,len,x)=>{
  slam(.078,53,.146,.976,.256,.043)
  slam(.104,78,.081,.548,.195,.061)
  cavity(x,.127,.281,167,54,.073,.021,.164,.381,.319)
  f('45/crack',.014,.112,.182,.69,.267,372,3988,.002,.14)
  flecks(x,157,.239,25,.572,.216)
  f('199/sunBreach',.087,.061,.521,.944,.32,84,3200,.026,.34)
  f('105/droneBlast',.1,.071,.831,.578,.49,53,1534,.022,.591)
  f('78/roarTorch',.054,.079,.779,.71,.537,96,1201,.037,.656)
  f('119/drillBreach',.081,.11,.654,.69,.336,221,2741,.041,.465)
  turbulence(x,196,.067,.831,(t,u)=>[.655*ramp(t/.023)*exp(-t/.223),648-375*ramp(t/.193),.711,.44,.092,.39,.061,.681])
  cavity(x,.089,.086,316,104,.014,.007,.041,.62,.32)
  flecks(x,524,.136,32,.483,.323)
  flecks(x,24,.369,10,.358,.163)
})
cue('Salvo',.663,.189,(f,slam,len,x)=>{
  f('41/fire',0,0,.103,1.38,.38,240,4881,.002,.073)
  cavity(x,0,.091,623,211,.011,.002,.036,.462,.24)
  slam(.005,141,.036,.316,.131,.061)
  turbulence(x,354,0,len,(t,u)=>[.47*ramp(t/.004)*exp(-t/.043),1192-835*ramp(t/.069),.44,.47,.088,.748,.014,.23])
})
cue('Seal',.687,.31,(f,slam,len,x)=>{
  slam(0,103,.058,.458,.192,.051)
  f('78/popTorch',.011,.003,.263,1.13,.343,181,2214,.003,.193)
  cavity(x,.007,.162,355,1007,.046,.016,.064,.142,.17)
  turbulence(x,1360,0,len,(t,u)=>[.432*ramp(t/.006)*exp(-t/.101),426+521*sin(PI*u),.435,.55,.042,.62,.068,.532])
  flecks(x,314,.051,13,.191,.283)
})
cue('Graze',.49,.153,(f,slam,len,x)=>{
  f('119/drillZip',.037,.004,.106,1.88,.313,831,6091,.004,.078)
  turbulence(x,142,0,len,(t,u)=>[.534*ramp(t/.007)*exp(-t/.048),2068-1071*ramp(t/.079),.17,.522,.122,.412,.01,.239])
  flecks(x,83,.025,6,.071,.177)
})
cue('Guard',.673,.228,(f,slam,len,x)=>{
  f('41/wallNut',0,0,.164,.968,.618,155,3391,.001,.118)
  slam(0,167,.041,.496,.247,.11)
  cavity(x,.004,.171,729,578,.013,.001,.047,.348,.638)
  cavity(x,.018,.186,936,888,.014,.002,.049,.142,.21)
  flecks(x,414,.035,5,.11,.117)
})
