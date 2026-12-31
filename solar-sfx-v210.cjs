// V210. Breath and lock, then three different rail attacks and an exit burst.
// Local game samples and synthesized transients only.
const fs=require('node:fs'), cp=require('node:child_process'), assert=require('node:assert/strict')
const ff=process.env.FFMPEG||require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const out='Audio-V210/', check=process.argv.includes('--verify'), sr=44100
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
  if(spring){
    const off=at([.045,.065,.085][Number(id.slice(-1))-1])
    for(let i=0;i<off;i++)assert(x[i]===0)
    // The rail release carries a rising midrange snap. Reserve the sub-bass
    // for the delayed explosion on the target.
    let low=0
    for(let i=off;i<n;i++){low+=.025*(x[i]-low);x[i]-=.61*low}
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
      id==='sunBreach'?.68+.32*ramp((sec-.081)/.025)-.188*ramp((sec-.116)/.028)-.067*ramp((sec-.139)/.079):1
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
// Use the established burn, dragon and explosive impact takes from the local
// project. Fade inside the existing loops, leaving both seam samples intact.
function fireBed(f,at,span,rate,amount) {
  f('41/burn',.22,at,span,rate,amount,105,3850,.051,span*.42)
}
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
// Two physical intakes and an instant of space for each latch. Shoulder
// pulses are shell flex. The upper crackles travel in toward the muzzle.
cue('Draw',.495,2,(f,slam,len,x)=>{
  f('41/fire',.006,0,.119,.933,.09,360,3220,.042,.05)
  for(let j=0;j<2;j++){
    const start=j
    cavity(x,start+.037,.213,395+71*j,144+41*j,.033,.024,.096,.185,.34)
    turbulence(x,240+j,start,.986,(t,u)=>{
      const dep=ramp(u/.26)*(1-ramp((u-.747)/.201)), w=dep*(.21+.133*j+.33*ramp(u/.82))
      return [w,145+108*j+u*u*(457+417*j),.762,.223,.012,.373,.024,.29]
    })
    for(let k=0;k<4;k++){
      const a=start+.148+.199*k-.012*k*k
      cavity(x,a,.191,117+14*j+29*k,215+74*j+28*k,.152,.027,.093,.108+.02*k,.28)
      flecks(x,457+j*6+k,a+.012,3+k,.108,.156+.047*k)
    }
    f('41/burn',.025,start+.074,.817,.691+.084*j,.259+.073*j,108,4510,.238,.203)
    f('78/roarTorch',.12,start+.057,.84,.724+j*.31,.199+.081*j,96,2310,.503,.186)
    turbulence(x,851+j,start+.69,.302,t=>[.27*ramp(t/.104)*(1-ramp((t-.113)/.118)),1020+1690*t,.344,.284,.083,.64,.021,.31])
  }
})
cue('Step',.534,.132,(f,slam,len,x)=>{
  slam(0,129,.028,.739,.246,.1)
  cavity(x,.002,.074,678,319,.014,.002,.026,.49,.53)
  flecks(x,32,.008,9,.067,.3)
})
cue('Latch',.624,.163,(f,slam,len,x)=>{
  slam(0,107,.042,.668,.413,.111)
  cavity(x,.002,.081,322,847,.026,.001,.039,.62,.42)
  f('45/crack',.011,.005,.076,1.01,.28,582,5260,.001,.048)
  flecks(x,503,.02,12,.127,.4)
})
cue('Hold',.389,1.44,(f,slam,len,x)=>{
  turbulence(x,621,0,len,t=>[.5+.105*cos(tau*t/.48),318+62*sin(tau*t/.48),.824,.161,.032,.221,.037,.21],true)
  for(let j=0;j<3;j++){
    const a=.041+.48*j
    fireBed(f,a-.029,.452,.91+.145*j,.192)
    cavity(x,a,.372,189,87,.14,.09,.145,.135,.21)
    flecks(x,82+j,a+.024,10,.326,.316)
  }
})
cue('Pyre',.878,.891,(f,slam,len,x)=>{
  f('78/diveTorch',.228,0,.363,.884,.373,157,3335,.016,.179)
  f('41/burn',.194,.013,.843,.717,.481,112,4140,.176,.371)
  f('78/roarTorch',.071,.036,.801,.731,.489,78,2588,.123,.413)
  turbulence(x,361,0,len,(t,u)=>[ramp(t/.093)*(.34+.319*ramp(t/.28))*(1-ramp((t-.368)/.478)),339+677*ramp(t/.345)-792*ramp((t-.344)/.43),.713,.51,.052,.412,.048,.581])
  cavity(x,.058,.43,389,112,.113,.033,.17,.397,.13)
  f('105/droneBlast',.012,.321,.556,.791,.69,61,2691,.019,.386)
  f('199/sunBreach',.115,.333,.481,.921,.288,87,2243,.008,.292)
  slam(.34,79,.104,1.177,.472,.17)
  cavity(x,.35,.439,304,67,.071,.003,.155,.611,.372)
  flecks(x,364,.024,28,.276,.387)
  flecks(x,146,.362,74,.492,.415)
})
cue('Flight',.643,1.8,(f,slam,len,x)=>{
  for(let j=0;j<3;j++)fireBed(f,.013+.581*j,.609,.946+.103*j,.172)
  turbulence(x,318,0,len,t=>[.631+.062*cos(tau*t/.45),617+66*sin(tau*t/.36),.45,.6,.054,.461,.022,.15],true)
  turbulence(x,243,0,len,t=>[.165,1406-296*cos(tau*t/.6),.2,.43,.09,.689,.012,.18],true)
})
cue('Rush',.443,.204,(f,slam,len,x)=>{
  f('78/budTorch',.186,0,.2,1.28,.244,277,4291,.008,.139)
  turbulence(x,603,0,len,t=>[.786*ramp(t/.018)*exp(-t/.095),2079-1769*ramp(t/.162),.519,.49,.144,.569,.031,.386])
  flecks(x,86,.004,10,.167,.352)
})
// Leaf and soil contact has its own voice. No ricochet attack or upward glide.
cue('Brake',.474,.196,(f,slam,len,x)=>{
  f('59/melonSmash',.039,0,.132,.825,.213,194,1780,.002,.067)
  slam(0,81,.035,.68,.159,.043)
  turbulence(x,845,.002,.163,t=>[.611*ramp(t/.005)*exp(-t/.072),606-284*ramp(t/.078),.422,.571,.198,.194,.01,.611])
  flecks(x,746,.009,10,.097,.277)
})
for(let k=1;k<=3;k++){
  const off=[0,.045,.065,.085][k]
  cue('Fire'+k,[0,.644,.742,.829][k],[0,.169,.226,.319][k],(f,slam,len,x)=>{
    // Squeezed pod opens, then the broad jet clears its lip.
    f('41/fire',.001,0,.135,1.27-.093*k,.562,289,5240,.001,.078)
    cavity(x,0,.109,931-117*k,252-21*k,.012,.001,.026+.006*k,.701,.351)
    slam(.003,171-24*k,.021+.013*k,.451+.171*k,.363,.088)
    f('41/burn',.339,.004,len-.005,1.42-.158*k,.29+.074*k,124,3954,.011,len*.68)
    if(k>1)f('78/diveTorch',.297,.012,len-.015,1.217-.097*k,.27+.046*k,133,3644,.013,.12)
    if(k===3){
      slam(.016,75,.058,.708,.311,.083)
      f('119/drillBreach',.032,.006,.099,1.172,.28,482,4740,.001,.068)
    }
    turbulence(x,383+k,.003,len-.003,t=>[(.41+.167*k)*ramp(t/.005)*exp(-t/(.027+.015*k)),2126-1673*ramp(t/(.026+.018*k)),.412,.623,.123,.546,.025,.497])
    flecks(x,984+k,.022,4+4*k,len*.593,.295)
  })
  cue('Bank'+k,[0,.501,.57,.629][k],off+.015,(f,slam,len,x)=>{
    slam(0,194-k*24,.012+.005*k,.66+.141*k,.214+.026*k,.114)
    cavity(x,.001,len-.001,687-49*k,147-k*14,.008,.001,.011+.005*k,.712,.296)
    f('45/crack',.009,0,off*.8,1.16-.092*k,.267,390,5320,.0007,.013)
    if(k>=2)slam(.004,83,.015,.312,.061,.031)
    // The compression goes quiet before the spring unloads.
    for(let i=0;i<x.length;i++)x[i]*=1-ramp((i/sr-off*.5)/(.37*off))
  })
  cue('Spring'+k,[0,.663,.737,.801][k],off+.142+.014*k,(f,slam,len,x)=>{
    const rise=.016+.005*k
    cavity(x,off,.126,165+k*52,616+219*k,rise,.0018,.038+.005*k,.649,.343)
    cavity(x,off+.006,.108,1038+k*107,377+59*k,.029,.003,.031,.344,.38)
    slam(off+.001,169-16*k,.016+.002*k,.27+.081*k,.39,.097)
    f('119/drillZip',.037,off+.002,.109,1+.098*k,.277,517,6530,.0015,.071)
    f('198/sunBank3',.038,off,.111,1.157-.052*k,.174+.053*k,382,4800,.003,.082)
    f('78/popTorch',.01,off+.008,.134,1.37-.108*k,.18+.049*k,176,3890,.006,.093)
    turbulence(x,701+k,off,len-off,(t,u)=>[(.533+.093*k)*ramp(t/.003)*(1-.97*ramp((t-.021)/.105)),397+224*k+(823+k*198)*(ramp(t/rise)-.671*ramp((t-rise)/.074)),.298,.52,.079,.564,.018,.303])
    flecks(x,63+k,off+.02,6,.097,.22)
  })
  cue('Hit'+k,[0,.715,.795,.889][k],[0,.21,.329,.49][k],(f,slam,len,x)=>{
    f('41/hit',0,0,.112,1.19-.093*k,.566,230,7140,.0007,.082)
    f('45/crack',.007,.003,.118,1.36-.148*k,.332,435,6270,.001,.081)
    slam(.002,142-21*k,.027+.014*k,.422+.137*k,.32,.177)
    cavity(x,.003,.097,891-103*k,209-16*k,.010,.001,.029,.464,.472)
    f('41/burn',.349,.014,len-.016,1.41-.169*k,.24+.073*k,112,4373,.013,len*.587)
    if(k>1){
      f('105/droneBlast',.001,.007,len-.009,1.632-.19*k,.355+.065*k,97,3387,.005,len*.66)
      f('76/popHusk',.023,.008,.17,1.24-.109*k,.417,212,4230,.002,.119)
      f('78/popTorch',.039,.033,len-.035,1.196-.118*k,.429,113,3147,.007,.14)
      flecks(x,965+k,.013,16,.162,.29)
      slam(.012,144-21*k,.032+.008*k,.38+.071*k,.291,.13)
    }
    if(k===3){
      f('119/drillBreach',.025,.005,.199,.844,.553,131,4760,.004,.144)
      f('119/drillZip',.023,.043,.102,1.481,.516,619,6190,.004,.074)
      f('199/sunHit3',.007,.005,.359,.914,.414,92,2782,.003,.253)
      slam(.012,68,.105,.819,.39,.126)
      cavity(x,.008,.153,479,161,.015,.003,.049,.623,.58)
      flecks(x,709,.121,28,.319,.239)
    }
    turbulence(x,386+k,.003,len-.004,t=>[(.43+.151*k)*ramp(t/.002)*exp(-t/(.024+.021*k)),2321-1820*ramp(t/.053),.576,.628,.232,.576,.037,.497])
  })
}
cue('Breach',.931,.781,(f,slam,len,x)=>{
  f('105/droneBlast',.019,.085,.682,.802,.838,56,2874,.013,.429)
  f('199/sunBreach',.129,.098,.596,.897,.389,53,2483,.007,.39)
  fireBed(f,.147,.608,.837,.326)
  f('78/roarTorch',.09,.081,.597,.881,.297,108,1930,.071,.39)
  slam(.106,63,.136,1.11,.282,.056)
  cavity(x,.105,.255,274,76,.043,.002,.09,.534,.46)
  turbulence(x,806,.081,.511,t=>[.586*ramp(t/.031)*exp(-t/.251),1274-933*ramp(t/.163),.883,.468,.121,.387,.061,.44])
  flecks(x,621,.145,47,.512,.353)
})
cue('Salvo',.646,.196,(f,slam,len,x)=>{
  f('78/budTorch',.154,.007,.173,1.42,.259,208,3721,.006,.116)
  f('41/fire',.001,0,.103,1.58,.44,421,4927,.001,.059)
  cavity(x,.002,.134,436,923,.024,.002,.04,.717,.32)
  slam(.002,163,.033,.735,.177,.075);flecks(x,68,.018,15,.154,.286)
})
cue('Seal',.677,.318,(f,slam,len,x)=>{
  fireBed(f,.013,.295,1.245,.28)
  f('45/crack',.004,0,.085,1.241,.385,342,6216,.001,.044)
  slam(.004,143,.053,.633,.258,.093)
  cavity(x,.012,.21,569,1127,.074,.004,.082,.493,.137)
  flecks(x,476,.016,20,.235,.287)
})
cue('Graze',.456,.173,(f,slam,len,x)=>{
  fireBed(f,.006,.162,1.38,.154)
  turbulence(x,882,0,len,t=>[.621*ramp(t/.009)*exp(-t/.069),2950-2379*ramp(t/.121),.272,.622,.184,.46,.012,.36])
  flecks(x,135,.003,9,.129,.271)
})
cue('Guard',.663,.194,(f,slam,len,x)=>{
  slam(.002,203,.037,.58,.34,.136)
  f('76/popHusk',.004,.002,.14,1.168,.487,374,4661,.001,.089)
  cavity(x,.003,.151,786,349,.019,.002,.066,.451,.174)
})
