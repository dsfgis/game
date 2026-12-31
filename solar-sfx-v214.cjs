// V214. Non-musical fire and air samples from two user clips only.
const fs=require('node:fs'), cp=require('node:child_process'), assert=require('node:assert/strict')
const ff=process.env.FFMPEG||require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const out='Audio-V214/', check=process.argv.includes('--verify'), sr=44100
const {abs,exp,cos,sin,tanh,PI,round,sqrt,min,max,log10}=Math, tau=2*PI
const at=t=>round(sr*t), sat=t=>max(0,min(1,t)), ramp=t=>.5-.5*cos(PI*sat(t))
const rms=x=>sqrt(x.reduce((a,b)=>a+b*b,0)/max(1,x.length))
const peak=x=>x.reduce((a,b)=>max(a,abs(b)),0)
const db=a=>20*log10(max(1e-7,a))
const raw=new Map()
const path=require('node:path')
const sourceRoot=process.env.SOLAR_VIDEO_DIR||path.join(process.env.USERPROFILE||'', 'Documents/xwechat_files/wxid_dpmtgzudoe4722_621b/msg/video/2026-12')
const footage={fire:process.env.SOLAR_FIRE_REF||path.join(sourceRoot,'68d7e2bc8c0835267ded91dd76e6c8b8.mp4'),coal:process.env.SOLAR_COAL_REF||path.join(sourceRoot,'1c5a2e2d9ee24be102329569e1e92a36.mp4')}
const inventory=[]
if(!check)fs.mkdirSync(out,{recursive:true})
function read(key){
  assert(Object.hasOwn(footage,key))
  if(raw.has(key))return raw.get(key)
  const b=cp.execFileSync(ff,['-v','fatal','-i',footage[key],'-vn','-af','asetpts=N/SR/TB','-ac','1','-ar',String(sr),'-f','f32le','-'],{maxBuffer:8*1024*1024})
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
    const last=skip+rate*m/sr
    assert(min(skip,last)>=0&&max(skip,last)<src.length/sr,id+' cut')
    inventory.push([id,key,skip,start,m/sr,rate,hp,lp].join(','))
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
  // Trim a recording's trailing crest to the corresponding animation phase.
  // This changes only the envelope. The impulse itself is the recorded attack.
  const attacks={sunFire2:[.024,.041,.46],sunFire3:[.019,.031,.51],
    sunHit2:[.037,.057,.42],sunBreach:[.112,.026,.54],sunPyre:[.354,.027,.48]}
  const edge=attacks[id]
  if(edge)for(let i=0;i<n;i++)x[i]*=1-edge[2]*ramp((i/sr-edge[0])/edge[1])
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
    x[i]=(.81*v+.19*tanh(v*.93))*env*room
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


// Cut only the supplied effects. "fire" is the 14.7 s recording, "coal" the 1.8 s ignition.
// All layers below are time selections, resampling, filtering and gain curves.
// No oscillator, procedural noise, existing effect, dialogue or music layer.
const cue=(name,amp,dur,work)=>render('sun'+name,amp,[dur,work])
cue('Draw',.61,2,(f,_,len,x)=>{
  f('coal',.477,0,1.967,.595,.405,61,3176,.197,.178)
  f('fire',.337,.032,.94,1.086,.412,109,5754,.241,.125)
  f('fire',7.569,.843,.985,.932,.539,69,3602,.234,.209)
  f('fire',9.352,1.171,.758,1.091,.461,237,6430,.458,.098)
  // Preserve the reverse breath, then leave a sliver of embers before ignition.
  f('fire',12.391,1.543,.372,-1.293,.413,286,7100,.118,.098)
  for(let i=0;i<x.length;i++){
    const t=i/sr
    x[i]*=(.619+.458*ramp(t/1.667))*(1-.263*ramp((t-.859)/.095)*(1-ramp((t-.997)/.067)))*(1-.81*ramp((t-1.819)/.103))
  }
  f('coal',.98,1.805,.195,.78,.082,120,3010,.058,.051)
})
cue('Step',.437,.214,(f)=>{
  f('fire',12.219,0,.204,1.267,.459,308,6392,.012,.098)
  f('coal',.239,.016,.178,1.354,.231,111,1930,.015,.109)
})
cue('Latch',.508,.309,(f)=>{
  f('fire',10.164,0,.276,.965,.571,280,7341,.016,.164)
  f('coal',.224,.004,.299,1.035,.424,92,2930,.026,.178)
})
// Each bed loops through an overlapping portion of the same take.
// Extend past the loop seam by 182 ms to avoid a click or a gap.
function bed(x,f,len,flight){
  const d=.182
  const woven=(key,skip,rate,amp,hp,lp)=>{
    inventory.push([flight?'sunFlight':'sunHold',key,skip,0,len,rate,hp,lp].join(','))
    const a=read(key),w=new Float64Array(x.length+at(d)),p=at(skip)
    assert(p+rate*w.length+1<a.length,key+' overlap')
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
  if(flight){
    woven('fire',5.398,1.158,.658,158,6430)
    woven('coal',.451,.589,.38,74,2252)
    woven('fire',8.266,.823,.371,331,5190)
  }else{
    woven('fire',2.725,.818,.801,73,2485)
    woven('fire',5.314,.841,.424,322,6546)
  }
}
cue('Hold',.425,2.72,(f,_,len,x)=>bed(x,f,len,false))
cue('Flight',.582,1.83,(f,_,len,x)=>bed(x,f,len,true))
cue('Rush',.462,.315,(f)=>{
  f('fire',1.119,0,.304,1.114,.661,282,8023,.022,.125)
  f('coal',.386,.017,.296,1.387,.246,221,5836,.028,.165)
})
cue('Brake',.392,.234,(f)=>{
  f('coal',.413,0,.231,.89,.447,90,2913,.006,.136)
  f('fire',13.415,.018,.206,1.163,.236,375,5206,.008,.164)
})
// Different takes at different banks. The real delay is part of each spring
// file so the client can skip the right amount for an abbreviated wall leg.
for(let k=1;k<=3;k++){
  const off=[0,.045,.065,.085][k]
  cue('Fire'+k,[0,.649,.774,.874][k],[0,.213,.302,.384][k],(f,_,len)=>{
    if(k===1){
      f('fire',12.214,0,.147,1.427,.558,222,6941,.002,.073)
      f('coal',.299,.004,.206,1.343,.516,93,3459,.005,.133)
    }else if(k===2){
      f('coal',.375,0,.293,1.124,.63,55,6831,.004,.168)
      f('fire',13.382,0,.276,1.285,.47,268,6984,.004,.203)
      f('fire',3.168,.033,.261,.971,.254,91,1528,.035,.162)
    }else{
      f('fire',2.037,0,len,.973,.771,55,6688,.002,.21)
      f('coal',.372,.003,.368,.945,.51,98,6640,.002,.216)
      f('fire',10.232,.037,.329,1.233,.327,289,6741,.028,.193)
    }
  })
  cue('Bank'+k,[0,.477,.587,.694][k],off+.023,(f)=>{
    if(k===1){
      f('coal',.391,0,off,1.529,.617,154,5321,.0015,.021)
      f('fire',13.517,0,off,1.263,.281,390,7440,.001,.022)
    }else if(k===2){
      f('fire',10.681,0,off,1.152,.684,73,4110,.0016,.028)
      f('coal',.324,.002,off-.002,1.197,.44,205,7440,.002,.027)
    }else{
      f('coal',.341,0,off,.89,.605,53,3825,.002,.039)
      f('fire',2.153,.002,off-.002,1.084,.582,103,6520,.001,.042)
    }
  })
  cue('Spring'+k,[0,.69,.808,.907][k],off+[0,.196,.253,.288][k],(f,_,len)=>{
    const span=len-off
    if(k===1){
      f('fire',1.18,off,span,1.175,.685,217,7960,.003,.062)
      f('coal',.314,off,span,1.465,.341,107,2536,.002,.153)
    }else if(k===2){
      f('fire',12.17,off,span,.958,.638,185,7427,.003,.109)
      f('fire',10.63,off,span,1.124,.46,78,2240,.002,.137)
      f('coal',.483,off+.014,span-.014,1.056,.255,343,5104,.023,.15)
    }else{
      f('fire',10.133,off,span,1.018,.684,178,8350,.002,.123)
      f('coal',.278,off,span,.828,.585,46,3561,.004,.139)
      f('fire',1.141,off+.015,span-.015,.957,.497,334,7491,.021,.141)
    }
  })
  cue('Hit'+k,[0,.737,.808,.927][k],[0,.241,.38,.573][k],(f,_,len)=>{
    if(k===1){
      f('coal',.335,0,len,1.417,.686,103,7534,.0014,.181)
      f('fire',10.631,.002,.183,1.319,.354,258,5987,.002,.139)
    }else if(k===2){
      f('fire',2.038,0,len,1.173,.667,75,6867,.0015,.217)
      f('coal',.314,.006,.346,1.124,.553,140,5183,.003,.189)
      f('fire',12.15,.017,.243,1.075,.352,535,6619,.028,.144)
    }else{
      f('fire',2.039,0,len,.831,.828,40,5770,.0013,.422)
      f('coal',.379,.002,.439,1.034,.68,161,7292,.002,.249)
      f('fire',10.478,.017,.535,.941,.47,153,5122,.008,.373)
    }
  })
}
cue('Breach',.944,.908,(f)=>{
  f('fire',2.038,.09,.816,.789,.719,43,3119,.005,.534)
  f('coal',.385,.094,.795,.856,.611,123,5922,.009,.477)
  f('fire',10.673,.158,.746,.9,.542,68,5211,.061,.388)
})
cue('Salvo',.649,.243,(f)=>{
  f('fire',1.124,0,.242,1.185,.459,235,6480,.004,.108)
  f('coal',.319,0,.211,1.175,.419,70,4659,.002,.144)
})
cue('Seal',.696,.429,(f)=>{
  f('fire',13.369,0,.41,.875,.58,116,6215,.004,.249)
  f('coal',.292,0,.421,1.117,.466,83,4512,.008,.26)
})
cue('Graze',.422,.197,(f)=>{
  f('fire',12.183,0,.195,1.355,.553,336,7874,.004,.105)
})
cue('Guard',.566,.213,(f)=>{
  f('coal',.413,0,.201,.971,.613,125,2871,.002,.146)
  f('fire',13.518,.003,.16,.851,.387,508,7014,.002,.126)
})
cue('Pyre',.94,1.052,(f)=>{
  f('fire',9.733,0,.365,1.306,.41,157,6458,.085,.093)
  f('fire',12.38,.167,.156,-1.112,.367,378,6400,.04,.06)
  f('fire',2.038,.333,.718,.818,.741,42,3967,.002,.433)
  f('coal',.374,.329,.716,.891,.583,108,6636,.006,.452)
  f('fire',10.694,.406,.622,.98,.384,226,5783,.028,.368)
})

const notes='cue,source,source_s,cue_s,length_s,speed,high_pass,low_pass\n'+inventory.join('\n')+'\n'
const manifest='work/FirePea214/cuts.csv'
if(!check)fs.writeFileSync(manifest,notes)
else assert.equal(fs.readFileSync(manifest,'utf8'),notes)
console.log('PASS V214: two source clips, '+inventory.length+' edits')
