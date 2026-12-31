// V213. Fire reference, transient and air pass. Only short, band-limited
// effects from the supplied sword-rain clip are blended with local sounds.
const fs=require('node:fs'), cp=require('node:child_process'), assert=require('node:assert/strict')
const ff=process.env.FFMPEG||require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const out='Audio-V213/', check=process.argv.includes('--verify'), sr=44100
const {abs,exp,cos,sin,tanh,PI,round,sqrt,min,max,log10}=Math, tau=2*PI
const at=t=>round(sr*t), sat=t=>max(0,min(1,t)), ramp=t=>.5-.5*cos(PI*sat(t))
const rms=x=>sqrt(x.reduce((a,b)=>a+b*b,0)/max(1,x.length))
const peak=x=>x.reduce((a,b)=>max(a,abs(b)),0)
const db=a=>20*log10(max(1e-7,a))
const raw=new Map()
const reference=process.env.SOLAR_FIRE_REF || require('node:path').join(process.env.USERPROFILE||'', 'Documents/xwechat_files/wxid_dpmtgzudoe4722_621b/msg/video/2026-12/68d7e2bc8c0835267ded91dd76e6c8b8.mp4')
if(!check)fs.mkdirSync(out,{recursive:true})
function read(key){
  if(raw.has(key))return raw.get(key)
  const b=cp.execFileSync(ff,['-v','error','-i',key==='ref'?reference:'Audio-V'+key+'.wav','-ac','1','-ar',String(sr),'-f','f32le','-'],{maxBuffer:8*1024*1024})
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
    if(m<2)return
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
  design[1](layer,null,len,x)
  if(spring){
    const off=at([.045,.065,.085][Number(id.slice(-1))-1])
    for(let i=0;i<off;i++)assert(x[i]===0)
  }
  // Remove infrasonic offset, apply a soft knee, and keep a common peak
  // ceiling across all clips within a tier. No normalisation of the mix.
  let dc=0
  const wind=id==='sunFlight'||id==='sunHold', a=1-exp(-tau*31/sr)
  if(wind)for(const sample of x)dc+=a*(sample-dc)
  for(let i=0;i<n;i++){
    dc+=a*(x[i]-dc)
    const env=wind?1:ramp(i/22)*ramp((n-1-i)/at(.018))
    const t=i/sr
    const room=id==='sunBreach'?(.64+.36*ramp((t-.079)/.018)-.32*ramp((t-.118)/.072)):
      id==='sunPyre'?1-.36*ramp((t-.359)/.072):1
    // Leave microdynamics in the noise instead of flattening every layer.
    const v=x[i]-dc
    x[i]=(.19*v+.81*tanh(v*.93))*env*room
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
    if(id==='sunDraw'){
      for(let i=at(.052);i<at(1.94);i+=at(.013))
        assert(rms(y.subarray(i,i+at(.05)))>.006,'charge gap '+i)
    }
    if(spring){
      const i=at([0,.045,.065,.085][+id.at(-1)])
      assert(y.subarray(0,i).every(v=>v===0) && peak(y.subarray(i,i+at(.012)))>.16,'rail alignment')
    }
    if(/^sun(Fire|Salvo|Hit3)/.test(id))assert(which<=40,id)
    if(id==='sunHit3'||id==='sunBreach')assert(tail>112,id)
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
// Impact is a low pressure front with an inharmonic surface tick. The audible
// lift on small speakers comes from a band of real air, not an upward gliss.
function thump(x,start,scale,hz,span,seed){
  let p=0,b=0,w=0,m=seed*937,phase=0
  for(let j=at(start);j<min(x.length,at(start+span));j++){
    let t=(j-at(start))/sr, env=ramp(t/.0016)*exp(-3.4*t/span)*ramp((span-t)/.018)
    const v=(m=(Math.imul(m,1664525)+1013904223)>>>0)/2147483648-1
    p+=.095*(v-p);b+=.024*(p-b);w+=.009*(b-w)
    phase+=tau*hz*(.85+1.58*exp(-t/.012)+.27*exp(-t/.055)+.23*b)/sr
    x[j]+=scale*env*(.74*sin(phase)+.27*sin(phase*1.94+.2)+.17*sin(phase*3.04+.9)*exp(-t/.053)+
        (b-w)*2.9+(p-b)*1.04*exp(-t/.046))
  }
}
// Local multi-scale layers. Slow rumble passes under a faster fire edge.
// Windows intentionally avoid any interaction sounds in the phone recording.
function fire(f,start,len,src,rate,amp,rise,fall){
  f('ref',src,start,len,rate,amp,45,1550,rise,fall)
  f('41/burn',.238,start,len,1.04*rate,.34*amp,156,4890,rise,fall)
  f('ref',src+.09,start,len,rate*1.22,.30*amp,419,5020,rise*.82,fall*.886)
}
function gust(x,seed,start,span,level,swirl=0){
  turbulence(x,seed,start,span,(t,u)=>[level*ramp(t/.007)*exp(-u*3.1)*ramp((1-u)/.2),1241-680*ramp(u/.41)+swirl,.633,.696,.072,.087,0,.44])
}
function ringout(x,f,seed,start,dur,power,rate){
  f('ref',10.585,start,dur,.9*rate,.58*power,63,2670,.021,.54*dur)
  f('ref',13.472,start+.006,dur-.008,rate,.38*power,147,5910,.011,.664*dur)
  flecks(x,seed,start+.018,17,dur*.78,.315*power)
}
cue('Draw',.57,2,(f,_,len,x)=>{
  // One connected fire across the 1 s catch. Inrush, gathering vortex,
  // reversed hot ash, then a brief pocket of air before the lock at 2 s.
  f('ref',2.282,0,len,.867,.298,48,798,.193,.178)
  f('78/roarTorch',.115,.011,1.23,.827,.137,111,2291,.352,.47)
  fire(f,.044,.908,3.08,.98,.383,.326,.155)
  f('ref',1.42,.372,.56,-1.01,.209,163,3920,.22,.104)
  fire(f,.87,1.067,7.519,.789,.525,.278,.152)
  f('ref',9.116,1.024,.897,.962,.192,264,3012,.46,.092)
  f('ref',12.39,1.593,.326,-1.121,.295,328,5380,.181,.07)
  for(let i=0;i<3;i++)flecks(x,111+i,.128+i*.596,8+3*i,.432,.105+i*.039)
  for(let i=0;i<x.length;i++){
    const t=i/sr
    x[i]*=(.637+.552*ramp(t/1.725))*(1-.32*ramp((t-.878)/.067)*(1-ramp((t-.987)/.05)))*(1-.904*ramp((t-1.844)/.107))
  }
  f('ref',2.623,1.847,.153,.899,.077,96,2316,.056,.023)
})
cue('Step',.517,.198,(f,_,len,x)=>{
  f('ref',2.038,0,.175,1.304,.608,120,3467,.002,.119)
  f('78/budTorch',.184,.006,.181,1.13,.287,191,4611,.008,.103)
  thump(x,0,.58,114,.105,51);flecks(x,281,.029,10,.139,.158)
})
cue('Latch',.665,.329,(f,_,len,x)=>{
  thump(x,0,.88,79,.164,808)
  f('ref',2.036,0,.267,1.068,.555,62,3607,.004,.155)
  f('ref',10.448,.006,.276,.96,.42,364,4816,.003,.149)
  fire(f,.043,.274,2.236,1.07,.368,.038,.218)
  flecks(x,257,.048,17,.233,.26)
})
// Different natural burn cycles. Crossfade the cut, including the DC filter state.
function bed(x,f,len,flight){
  const d=.182
  const src=flight?4.249:2.284
  // A wrapped copy of the last region continues into the start. Neither
  // a gap nor a hard sample cut occurs when the Sound loops.
  const woven=(key,skip,rate,amp,hp,lp)=>{
    const a=read(key),w=new Float64Array(x.length+at(d)),p=at(skip)
    let lo=0,hi=0,top=0
    for(let i=0;i<w.length;i++){
      let q=p+rate*i,j=Math.floor(q),u=q-j
      const v=a[j]*(1-u)+a[j+1]*u
      lo+=(1-exp(-tau*hp/sr))*(v-lo);hi+=(1-exp(-tau*lp/sr))*(v-lo-hi)
      w[i]=hi;top=max(top,abs(hi))
    }
    for(let i=0;i<x.length;i++){
      let a=i<at(d)?ramp(i/at(d)):1
      x[i]+=amp/top*(i<at(d)?w[x.length+i]*(1-a)+w[i]*a:w[i])
    }
  }
  woven('ref',src,flight?1.109:.717,.756,flight?90:49,flight?3752:1221)
  woven('ref',flight?7.45:5.138,flight?.784:.804,flight?.261:.34,239,4020)
  turbulence(x,664+Number(flight),0,len,t=>[flight?.273:.188,493+124*sin(t*6.47),.481,.527,.039,.081,0,.3],true)
  flecks(x,534,.038,flight?29:53,len-.144,flight?.109:.167)
}
cue('Hold',.411,2.72,(f,_,len,x)=>bed(x,f,len,false))
cue('Flight',.642,1.83,(f,_,len,x)=>bed(x,f,len,true))
cue('Rush',.484,.297,(f,_,len,x)=>{
  f('ref',1.064,0,.294,1.231,.72,175,4102,.027,.168);gust(x,413,0,len,.488)
})
cue('Brake',.461,.223,(f,_,len,x)=>{
  f('59/melonSmash',.047,0,.172,.746,.361,188,1820,.003,.148)
  f('ref',13.25,.013,.199,1.053,.24,398,4702,.004,.142)
  thump(x,0,.47,91,.104,722);gust(x,213,.003,.177,.412);flecks(x,72,.009,16,.192,.27)
})
for(let k=1;k<=3;k++){
  const off=[0,.045,.065,.085][k]
  cue('Fire'+k,[0,.687,.801,.901][k],[0,.205,.278,.353][k],(f,_,len,x)=>{
    const q=1.45-.168*k
    f('41/fire',.001,0,.114,q,.31,315,5120,.001,.079)
    f('ref',k===1?10.584:2.148,0,len-.001,q,.436,87,2530,.003,.663*len)
    f('ref',10.332,.002,len-.004,1.07*q,.349,413,6290,.003,.68*len)
    thump(x,.002,.581+.249*k,137-k*21,len*.64,11+k)
    fire(f,.009,len-.016,2.365+.167*k,1.13*q,.322+.086*k,.018,.64*len)
    if(k===3)f('105/droneBlast',.013,.013,.297,.915,.272,86,2308,.004,.211)
    gust(x,180+k,.003,.123+.034*k,.473)
    if(k>1)f('ref',12.145,.017,len-.029,.987,.39,273,5990,.019,.139)
    flecks(x,91+k,.027,7+4*k,.61*len,.198)
  })
  cue('Bank'+k,[0,.535,.639,.72][k],off+.023,(f,_,len,x)=>{
    // The contact dies out just before the off-clock air front.
    thump(x,0,.723+.11*k,141-k*17,.068+.019*k,472+k)
    f('45/crack',.006,0,off*.93,1.317-.136*k,.281,425,4460,.001,.018)
    f('ref',10.582,0,off,.98-.081*k,.49,94,3442,.003,.015)
    f('ref',1.392,.003,off*.86,-1.775,.223,346,4831,.012,.009)
    for(let i=0;i<x.length;i++)x[i]*=1-ramp((i/sr-.61*off)/(.382*off))
  })
  cue('Spring'+k,[0,.728,.813,.862][k],off+.192+.023*k,(f,_,len,x)=>{
    const q=1.364-.141*k
    // Short curved edge of the 198 bank, under the pressurised release.
    f('198/sunBank3',.046,off,.071,q,.109,622,3835,.0015,.055)
    f('ref',10.323,off,.186,1.18*q,.51,234,5154,.014,.107)
    f('ref',1.329,off+.004,len-off-.01,.796*q,.593,228,4701,.008,.163)
    f('78/popTorch',.03,off,.149,q,.276,171,3274,.003,.102)
    f('ref',2.191+.14*k,off,len-off,q,.442+.061*k,57,1477,.006,.67*(len-off))
    thump(x,off,.384+.096*k,111-10*k,.127+.021*k,752+k)
    gust(x,341+k,off,.171+.021*k,.386+.037*k,233*k)
    flecks(x,432+k,off+.017,7+2*k,.152,.207)
  })
  cue('Hit'+k,[0,.757,.839,.931][k],[0,.255,.404,.577][k],(f,_,len,x)=>{
    const q=1.39-.15*k
    f('41/hit',.001,0,.083,q,.274,335,5844,.0008,.057)
    f('ref',2.04,.001,.191,q,.637,81,3562,.002,.121)
    f('45/crack',.006,0,.097,q,.338,495,5951,.001,.061)
    thump(x,.001,.701+.162*k,131-20*k,len*.63,187+k)
    f('ref',10.465,.004,.168,q,.372,490,7011,.003,.103)
    if(k>1)f('105/droneBlast',.025,.011,len-.024,q,.346,66,3162,.009,len*.69)
    if(k===3){
      f('119/drillBreach',.027,.005,.171,.96,.396,113,3780,.002,.122)
      f('ref',10.574,.021,.48,.915,.51,98,2154,.011,.387)
    }
    fire(f,.022,len-.026,2.184+k*.107,q,.39+.062*k,.021,len*.7)
    gust(x,195+k,.003,.162,.427)
    flecks(x,331+k,.053,11+6*k,len-.107,.231)
  })
}
cue('Breach',.946,.915,(f,_,len,x)=>{
  // Follow the initial piercing crack with a heavier blast and hot debris.
  f('ref',10.597,.078,.754,.798,.68,47,4082,.017,.536)
  f('ref',2.132,.087,.797,.913,.726,52,2317,.019,.489)
  f('105/droneBlast',.021,.086,.753,.811,.524,54,2027,.013,.525)
  thump(x,.096,1.42,67,.311,667)
  ringout(x,f,111,.15,.747,.692,1.026)
  gust(x,323,.086,.241,.338)
  f('ref',12.98,.235,.67,.902,.219,454,4140,.038,.426)
})
cue('Salvo',.719,.237,(f,_,len,x)=>{
  f('78/budTorch',.141,.003,.201,1.193,.441,271,3923,.003,.12)
  f('ref',1.126,0,.224,1.29,.539,164,4628,.004,.176)
  thump(x,.001,.512,131,.107,571)
  fire(f,.005,.225,2.33,1.227,.588,.009,.168);gust(x,885,.002,.188,.479)
})
cue('Seal',.762,.412,(f,_,len,x)=>{
  f('ref',13.307,.001,.238,1.124,.381,116,3960,.002,.129)
  thump(x,0,.729,89,.195,888)
  fire(f,.009,.385,2.106,.946,.75,.009,.267)
  ringout(x,f,762,.048,.35,.612,1.12)
})
cue('Graze',.472,.206,(f,_,len,x)=>{
  f('ref',12.117,0,.191,1.191,.34,412,5198,.012,.121)
  gust(x,112,.006,.159,.326);flecks(x,568,.009,19,.18,.341)
})
cue('Guard',.659,.235,(f,_,len,x)=>{
  f('76/popHusk',.004,.001,.198,.973,.584,317,3956,.001,.113)
  f('ref',13.21,.021,.193,.862,.433,372,4891,.006,.148)
  thump(x,.002,.718,129,.147,313);flecks(x,87,.012,21,.207,.227)
})
cue('Pyre',.916,.987,(f,_,len,x)=>{
  f('ref',9.793,0,.364,1.34,.369,80,3319,.04,.166)
  f('ref',12.388,.153,.174,-1.18,.362,418,5330,.048,.057)
  fire(f,0,.374,2.244,.87,.533,.093,.073)
  f('ref',2.037,.327,.619,.711,.862,47,3569,.006,.392)
  f('ref',10.568,.324,.648,.875,.644,98,3743,.019,.412)
  f('105/droneBlast',.009,.342,.64,.866,.47,82,2307,.006,.428)
  thump(x,.335,1.631,66,.351,71)
  ringout(x,f,552,.394,.58,.853,1.188)
  flecks(x,316,.456,32,.483,.317)
})
