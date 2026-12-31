// Cut an event bank from the existing project Foley. All positions are
// seconds in the original mono sources, never sampled from the reference video.
const fs=require('node:fs'),cp=require('node:child_process'),assert=require('node:assert/strict')
const ff=require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const src={boom:'105/droneBlast',jet:'78/diveTorch',coal:'78/popTorch',flame:'41/burn',whip:'120/drillGust',
 snap:'119/drillBreach',zip:'119/drillZip',shell:'45/crack',tap:'41/hit',glass:'141/aceCut',
 wood:'41/nut',pan:'41/wallNut',peel:'59/melonSmash',growl:'78/roarTorch',wind:'120/drillWind',
 chip:'119/drillSnap',thunder:'41/thunder',brush:'41/brushNut',tail:'78/riseTorch'}
const cache={},sr=44100,dir='Audio-V194/',check=process.argv.includes('--verify')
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
 if(id==='sunFire3'||id==='sunFire1'||id==='sunHit2'){
  const scale=id==='sunFire3'?1.47:id==='sunHit2'?1.32:1.24
  for(let i=0;i<a.length;i++){
    const t=i/sr
    a[i]*=(.79+scale*raised(t/.012))*(1-.665*raised((t-.021)/.031))
  }
 }
 if(id==="sunHit3"){
  // Release the close crack to leave room for the optional breach.
  for(let i=0;i<a.length;i++) {
   const t=i/sr
   a[i]*=(.74+.34*raised(t/.011))*(1-.39*raised((t-.033)/.018)+.31*raised((t-.095)/.052))
  }
 }
 if(id==="sunBreach"){
  for(let i=0;i<a.length;i++){
   const t=i/sr
   a[i]*=(.46+1.43*raised((t-.046)/.018))*(1-.49*raised((t-.079)/.043))
  }
 }
 let last=0
 const x=a.map((v,i)=>{last+=(v-last)*.004;return tanh((v-last)*.69)*raised(i/23)*raised((a.length-i-1)/frame(.024))})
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
 assert(pcm[0]===0&&pcm.at(-1)===0&&peak(pcm)<.96&&peakBlock>.034,id)
 if(id==='sunHit3'||id==='sunBreach')assert(ms90>150&&peakMs>=10,id)
 if(id==='sunBreach')assert(peakMs>=60&&peakMs<=100,'pressure front alignment')
 if(id==='sunFire3')assert(peakMs<=30,'muzzle transient')
 if(id==="sunHit3")assert(peakMs<=30,id)
 if(id.startsWith('sunBank'))assert(peakMs<=40,id)
 if(check)assert.deepEqual(fs.readFileSync(dir+id+'.wav'),b)
 else fs.writeFileSync(dir+id+'.wav',b)
 console.log(id,round(len*1000)+'ms', 'peak at',peakMs,'ms',round(20*log10(peakBlock))+'dB','90% energy',ms90+'ms')
}
for (const id of ['sunDraw','sunLatch','sunSalvo','sunSeal']){
 const b=fs.readFileSync('Audio-V193/'+id+'.wav')
 if(check) assert.deepEqual(fs.readFileSync(dir+id+'.wav'),b)
 else fs.writeFileSync(dir+id+'.wav',b)
 console.log(id,'unchanged V193',b.length,'bytes')
}
// Front of each attack stays dry and clear at phone-speaker bandwidth.
make('sunFire1',.146,.648,(f,jet,s)=>{
 f('brush',.004,0,.055,1.61,.145,.001,.048,1.14,470)
 f('coal',.006,.004,.132,1.86,.283,.005,.10,1.04,78,4260)
 f('tap',.003,.002,.076,1.32,.141,.002,.055,.78,118,2560)
 jet(.017,.10,.78,1.83,.061,.013)
})
make('sunFire2',.227,.736,(f,jet,s)=>{
 f('chip',.002,0,.067,1.19,.19,.001,.049,.82,460)
 f('pan',.003,.004,.148,1.39,.224,.004,.111,.87,54,1930)
 f('coal',.006,.018,.187,1.26,.192,.009,.137,.78,112,7700)
 jet(.019,.156,.43,2.11,.121,.021)
 s(.045,.131,5,.044)
})
make('sunFire3',.302,.823,(f,jet,s)=>{
 f('chip',.004,0,.043,1.52,.207,.0009,.035,.94,715,10100)
 f('shell',.027,.001,.062,1.78,.146,.001,.055,.83,2047,12310)
 f('pan',.003,.002,.11,1.49,.188,.002,.085,.59,86,1410)
 f('peel',.034,.002,.112,1.66,.244,.004,.085,.81,88,4250)
 f('whip',.108,.031,.229,.63,.131,.031,.136,1.96,255,10970)
 f('boom',.028,.009,.252,1.34,.231,.009,.198,.631,49,1490)
 f('growl',.073,.029,.27,1.03,.121,.029,.194,.648,169,6430)
 f('flame',.244,.059,.23,1.25,.068,.011,.134,.69,506)
 s(.03,.152,6,.037)
})
make('sunRush',.253,.528,(f,jet)=>{
 jet(.011,.181,.79,2.84,.163,.041)
 f('whip',.144,.018,.155,.98,.193,.019,.113,2.02,290)
 f('jet',.206,.052,.192,1.57,.097,.012,.128,.457,234,8310)
 f('flame',.192,.027,.163,.44,.096,.038,.109,1.925,620)
})
// Keep each reflection percussive and change the source of the attack.
// Last reflection finishes well before the close-range pressure wave.
make('sunBank1',.176,.651,(f,jet)=>{
 f('pan',.002,0,.109,1.37,.383,.002,.094,.77,136,2700)
 f('wood',.013,.003,.098,1.57,.143,.002,.081,.974,169,3220)
 f('brush',.002,.001,.038,1.54,.079,.001,.031,.95,653)
 f('jet',.153,.024,.128,1.39,.108,.018,.088,1.92,349,3100)
 f('whip',.169,.032,.138,.41,.082,.021,.109,1.49,442,7630)
})
make('sunBank2',.143,.711,(f,jet,s)=>{
 f('chip',.002,0,.071,1.41,.284,.001,.061,1.119,459,11700)
 f('shell',.041,.001,.047,1.43,.179,.001,.042,1.89,1768)
 f('coal',.015,.005,.067,1.66,.177,.002,.06,.99,152,2760)
 f('zip',.013,.016,.113,.97,.167,.009,.071,1.94,925,9110)
 f('whip',.112,.019,.108,1.06,.135,.009,.064,2.34,1110,10100)
 s(.014,.059,3,.047)
})
make('sunBank3',.114,.776,(f,jet,s)=>{
 f('snap',.039,0,.048,1.71,.257,.0008,.039,1.19,452,10360)
 f('pan',.003,.002,.068,1.8,.184,.003,.055,.87,158,2230)
 f('glass',0,.003,.048,2.21,.124,.002,.042,1.11,1764)
 f('whip',.151,.004,.109,.571,.248,.013,.087,3.57,378,11900)
 f('jet',.105,.019,.084,2.2,.115,.009,.059,.73,530,9100)
 s(.023,.056,4,.023)
})
make('sunHit1',.212,.701,(f,jet,s)=>{
 f('tap',.001,0,.09,1.346,.29,.001,.064,.874,117,6520)
 f('coal',.018,.003,.181,1.59,.162,.009,.127,1.11,68,5630)
 f('shell',.051,.004,.039,1.2,.104,.001,.027,1.52,1637)
 s(.031,.141,5,.061)
})
make('sunHit2',.326,.783,(f,jet,s)=>{
 f('peel',.002,.001,.182,1.56,.243,.005,.168,1.21,68,4316)
 f('shell',.044,0,.083,1.41,.211,.001,.068,.954,852)
 f('wood',.004,.003,.123,1.93,.187,.007,.104,1.08,117,1610)
 f('boom',.054,.031,.283,1.13,.181,.008,.246,.879,61,3180)
 f('flame',.18,.036,.259,1.61,.067,.019,.131,.96,380,9250)
 s(.057,.201,8,.069)
})
make('sunHit3',.493,.865,(f,jet,s)=>{
 f('chip',.002,0,.046,1.04,.237,.001,.04,1.61,710)
 f('peel',.029,.004,.146,1.21,.219,.006,.128,.729,205,6570)
 f('shell',.04,.002,.092,1.74,.238,.001,.067,.77,1460,13000)
 f('wood',.005,.006,.136,1.32,.211,.004,.099,.65,157,1380)
 f('boom',.038,.009,.276,1.16,.189,.009,.249,.78,67,2473)
 f('growl',.123,.076,.391,1.39,.137,.016,.318,.76,108,4900)
 f('coal',.069,.131,.314,1.136,.069,.006,.261,.61,389,8400)
 s(.087,.326,10,.076)
})
make('sunBreach',.625,.856,(f,jet,s)=>{
 f('snap',.034,.052,.122,1.29,.179,.003,.112,.94,500,9410)
 f('thunder',.025,.047,.348,1.63,.19,.014,.286,.61,92,2840)
 f('boom',.041,.049,.46,.903,.29,.015,.357,.593,38,1848)
 f('peel',.055,.059,.17,1.024,.132,.005,.131,.599,335,5120)
 jet(.062,.169,1.964,.62,.098,.025)
 f('growl',.211,.107,.394,.975,.093,.032,.327,.69,158,5530)
 f('flame',.108,.112,.481,1.31,.152,.018,.387,.673,271,9530)
 f('boom',.195,.174,.445,.701,.166,.022,.377,.45,43,911)
 s(.108,.406,14,.116)
})
