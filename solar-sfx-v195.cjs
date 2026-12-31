// Cut an event bank from the existing project Foley. All positions are
// seconds in the original mono sources, never sampled from the reference video.
const fs=require('node:fs'),cp=require('node:child_process'),assert=require('node:assert/strict')
const ff=require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const src={boom:'105/droneBlast',jet:'78/diveTorch',coal:'78/popTorch',flame:'41/burn',whip:'120/drillGust',
 snap:'119/drillBreach',zip:'119/drillZip',shell:'45/crack',tap:'41/hit',glass:'141/aceCut',
 wood:'41/nut',pan:'41/wallNut',peel:'59/melonSmash',growl:'78/roarTorch',wind:'120/drillWind',
 chip:'119/drillSnap',thunder:'41/thunder',brush:'41/brushNut',tail:'78/riseTorch'}
const cache={},sr=44100,dir='Audio-V195/',check=process.argv.includes('--verify')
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
 let x=a.map((v,i)=>{last+=(v-last)*.003;return tanh((v-last)*.66)*raised(i/23)*raised((a.length-i-1)/frame(.024))})
 if(id==='sunFlight'){
   // Crossfade the last 140ms of the air bed onto its onset. Preserve
   // constant local energy across the splice, even at a changed play rate.
   const k=frame(.14),n=x.length-k,r=x.slice(0,n)
   for(let i=0;i<k;i++)r[i]=x[n+i]*cos(i/k*PI/2)+x[i]*sin(i/k*PI/2)
   const edge=abs(r[0]-r.at(-1))
   assert(edge<.32,'air seam')
   x=r;len=x.length/sr
 }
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
 assert((id==='sunFlight'||pcm[0]===0&&pcm.at(-1)===0)&&peak(pcm)<.96&&peakBlock>.034,id)
 if(id==='sunFlight'){
   const vals=[]
   for(let i=0;i+frame(.025)<pcm.length;i+=frame(.012))vals.push(rms(pcm.slice(i,i+frame(.025))))
   assert(min(...vals)>.012 && abs(pcm[0]-pcm.at(-1))<.18,'continuous bed')
   console.log('Air: lowest 25ms RMS',round(log10(min(...vals))*20),'dB, seam',abs(pcm[0]-pcm.at(-1)).toFixed(4))
 }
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
 const b=fs.readFileSync('Audio-V194/'+id+'.wav')
 if(check) assert.deepEqual(fs.readFileSync(dir+id+'.wav'),b)
 else fs.writeFileSync(dir+id+'.wav',b)
 console.log(id,'unchanged V194',b.length,'bytes')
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
// The mouth vents a low air punch before the hot tearing edge rides over it.
make('sunFire3',.388,.813,(f,jet,s)=>{
 f('brush',.007,0,.047,1.24,.126,.0012,.035,1.53,870,11230)
 f('snap',.043,.001,.086,1.12,.207,.002,.065,.59,313,6400)
 f('pan',.006,.002,.103,1.56,.293,.003,.077,.71,76,1050)
 f('boom',.032,.006,.33,1.01,.26,.011,.245,.55,43,2130)
 f('jet',.231,.011,.23,.91,.288,.022,.146,1.9,275,8320)
 f('coal',.037,.014,.212,.66,.173,.006,.171,1.31,310)
 f('flame',.44,.019,.36,1.43,.145,.009,.25,.85,318)
 s(.014,.23,8,.052)
})
make('sunRush',.296,.515,(f,jet)=>{
 f('wind',1.05,0,.279,1.11,.182,.044,.16,1.54,284,5210)
 jet(.013,.245,.43,2.39,.196,.036)
 f('jet',.091,.038,.215,.78,.162,.033,.14,1.82,310)
})
make('sunFlight',1.67,.61,(f,jet,s)=>{
 f('wind',.88,0,1.67,.79,.158,.023,.033,1.04,314,6100)
 f('wind',.46,0,1.67,1.52,.107,.022,.033,1.05,910,8920)
 f('flame',.153,0,1.67,.61,.082,.057,.061,.82,180,4400)
 for(let i=0;i<8;i++){
   const a=.06+.199*i,j=.13+.072*(i%3)
   f('jet',j,a,.264,1.11+i*.046,.047,.107,.154,.85,685,6220)
   f('whip',.079,a+.031,.183,.84,.035,.089,.092,1.26,495,5710)
 }
 s(.065,1.49,21,.015)
})
// Wall: dry stone contact, lateral shatter, then an increasingly sharp exit.
make('sunBank1',.224,.735,(f,jet,s)=>{
 f('pan',.008,0,.109,1.38,.27,.001,.089,.734,93,2250)
 f('peel',.027,.003,.136,1.51,.226,.004,.11,.98,232,5070)
 f('wood',.008,.004,.157,1.18,.153,.005,.131,.73,81,935)
 f('shell',.059,.002,.058,1.42,.135,.001,.043,1.11,1150)
 jet(.023,.194,.56,1.89,.134,.018)
 s(.019,.088,4,.035)
})
make('sunBank2',.19,.807,(f,jet,s)=>{
 f('chip',.008,0,.081,1.08,.216,.0011,.067,1.49,374)
 f('glass',.001,.003,.059,1.81,.184,.001,.048,1.15,1550)
 f('pan',.003,.002,.111,1.73,.267,.004,.098,.81,94,1750)
 f('zip',.042,.012,.143,1.28,.172,.012,.096,2.56,497,8270)
 f('whip',.115,.021,.163,.63,.222,.016,.091,2.81,750)
 s(.029,.127,7,.058)
})
make('sunBank3',.137,.85,(f,jet,s)=>{
 f('snap',.046,0,.067,1.72,.298,.001,.048,.81,295,7330)
 f('shell',.018,.002,.052,2.02,.192,.001,.041,1.22,1780)
 f('boom',.067,.003,.102,1.68,.318,.006,.073,.724,74,1600)
 f('glass',0,.008,.043,1.57,.128,.001,.037,2.97,2710)
 jet(.013,.121,1.05,3.39,.216,.009)
 f('zip',.069,.019,.094,.63,.114,.023,.055,3.66,580,9400)
 s(.013,.064,5,.036)
})
make('sunHit1',.218,.679,(f,jet,s)=>{
 f('tap',.002,0,.092,1.39,.201,.0009,.075,.826,170,4800)
 f('pan',.006,.005,.159,1.18,.193,.003,.131,.51,117,1680)
 f('coal',.027,.012,.197,1.36,.185,.005,.16,.71,283,9200)
 s(.024,.144,6,.049)
})
make('sunHit2',.372,.76,(f,jet,s)=>{
 f('snap',.051,0,.126,1.65,.241,.003,.083,.88,166,5700)
 f('tap',.014,.002,.057,1.24,.196,.002,.045,.63,671)
 f('boom',.019,.006,.26,1.6,.264,.007,.18,.72,53,1820)
 f('jet',.201,.029,.232,1.47,.122,.018,.159,.58,260)
 f('flame',.395,.058,.303,1.11,.198,.033,.243,.61,355)
 s(.031,.221,9,.091)
})
make('sunHit3',.568,.86,(f,jet,s)=>{
 f('snap',.039,0,.084,1.34,.253,.002,.075,.71,492,12220)
 f('shell',.047,.002,.085,1.95,.178,.0013,.066,.65,1649)
 f('peel',.037,.001,.136,1.49,.259,.006,.115,.55,159,4850)
 f('pan',.006,.006,.119,1.64,.187,.005,.097,.81,72,1610)
 f('boom',.053,.007,.341,1.02,.31,.007,.315,.57,47,1470)
 f('jet',.13,.043,.234,1.23,.145,.017,.181,.55,218,7340)
 f('flame',.273,.073,.47,1.17,.125,.051,.35,.666,480)
 f('thunder',.091,.134,.408,1.07,.146,.027,.35,.56,72,1920)
 s(.043,.427,17,.066)
})
make('sunBreach',.796,.906,(f,jet,s)=>{
 f('snap',.059,.054,.154,1.36,.16,.004,.111,.84,530)
 f('chip',.018,.057,.084,1.89,.117,.006,.061,.847,1180)
 f('boom',.049,.046,.547,1.03,.327,.016,.441,.49,37,1367)
 f('thunder',.01,.053,.443,1.29,.263,.014,.331,.57,110,3370)
 f('growl',.154,.066,.462,1.38,.115,.034,.327,.74,147,5270)
 jet(.061,.22,1.73,.67,.149,.017)
 f('flame',.232,.129,.633,1.23,.172,.025,.503,.618,303,9366)
 f('boom',.17,.196,.569,.798,.177,.032,.481,.37,38,655)
 f('shell',.025,.155,.274,.73,.064,.022,.246,.52,491)
 s(.091,.583,21,.098)
})
