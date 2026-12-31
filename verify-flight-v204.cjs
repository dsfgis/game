// Measure the actual 30 Hz captured mix at its wall and velocity plateau.
// Fixed RMS windows, same filter chain and stage 3 route for all versions.
const fs=require('node:fs'),assert=require('node:assert/strict')
const {sqrt,max,abs,PI,cos,sin,log10}=Math
function sound(file){const raw=fs.readFileSync(file);const i=raw.indexOf('data')+8;return Float64Array.from({length:raw.readUInt32LE(i-4)/2},(_,n)=>raw.readInt16LE(i+n*2)/32768)}
function filter(data,f,hp=false){
 const a=2*PI*f/44100,c=cos(a),d=sin(a)/sqrt(2),b0=(hp?1+c:1-c)/2,b1=(hp?-2:2)*b0
 let x1=0,x2=0,y1=0,y2=0
 return data.map(x=>{
 const y=(b0*(x+x2)+b1*x1+2*c*y1-(1-d)*y2)/(1+d)
 x2=x1;x1=x;y2=y1;y1=y
 return y
 })
}
const db=x=>20*log10(max(x,1e-7))
function power(x,t,d){const y=x.subarray(Math.round(t*44100),Math.round((t+d)*44100));return db(sqrt(y.reduce((sum,v)=>sum+v*v,0)/y.length))}
function measure(file,t=0,d=.1){
 const x=sound(file)
 return [x,filter(filter(x,45,true),180),filter(filter(x,180,true),600),filter(x,1400,true)].map(y=>power(y,t,d))
}

const takes=fs.readdirSync('Audio-V204').filter(f=>f.endsWith('.wav'))
const installer=fs.readFileSync('install-studio-audio.ps1','utf8')
assert.equal(takes.length,24)
for(const f of takes){
 const data=fs.readFileSync('Audio-V204/'+f)
 assert.equal(data.readUInt16LE(22),1)
 assert.equal(data.readUInt32LE(24),44100)
 assert.equal(data.readUInt16LE(34),16)
 assert(installer.includes("'"+f.slice(0,-4)+"'"))
 if(fs.existsSync('Audio-V203/'+f))assert(!data.equals(fs.readFileSync('Audio-V203/'+f)),f)
}
for(let i=1;i<=3;i++){
 const x=sound('Audio-V204/sunSpring'+i+'.wav')
 const silence=x.findIndex(t=>t!==0)/44100
 console.log('PASS release silence',i,(silence*1000).toFixed(3),'ms')
 assert(abs(silence-[0,.024,.032,.039][i])<.0008)
}
const fmt=x=>x.toFixed(2)
const stamps=[550,584,614].map(t=>t/60-8.56),windows=[.096,.128,.156]
const compare={}
for(const v of [198,199,200,201,202,203,204]){
 const x=sound('FirePea-Impact-V'+v+'.wav')
 const lo=filter(filter(x,45,true),180),hi=filter(filter(x,1100,true),4900)
 const mx=(i,j)=>Math.max(...Array.from({length:j-i},(_,m)=>power(x,(i+m)*.01,.01)))
 const delta=mx(187,194)-mx(194,209)
 const peak=x.reduce((p,v)=>max(p,abs(v)),0)
 console.log('V'+v,'mix peak',fmt(db(peak)),'dBFS, hit above secondary',fmt(delta),'dB')
 if(v===204)assert(delta>=3&&delta<=5&&peak<.94)
 // Use the full output mix, not the file peaks. Overlapping 30 ms windows
 // starting every 10 ms inside the first 140 ms of the actual event.
 const strongest=(y,t)=>Math.max(...Array.from({length:12},(_,j)=>power(y,t+j*.01,.03)))
 const ticks=[530,550,584,614,626].map(t=>t/60-8.56)
 const p=ticks.map(t=>strongest(x,t))
 const presence=filter(filter(x,1400,true),6000)
 const mid=ticks.map(t=>strongest(presence,t))
 const lead=p[4]-p[3]
 const limited=filter(filter(x,250,true),6000)
 const portable=strongest(limited,ticks[4])-strongest(limited,ticks[3])
 console.log('V'+v,'250-6000 Hz strike vs 3rd bank',fmt(portable),'dB')
 if(v===204)assert(portable>=1,'direct contact obscured by the last release in a reduced band')
 console.log('V'+v,'30ms fire, 3 banks, hit dBFS',...p.map(fmt),'hit above last bank',fmt(lead),'dB')
 console.log('  1.4-6kHz 30ms rms dBFS',...mid.map(fmt))
 if(v===204){
   assert(lead>=3 && lead<=5,'peak 30ms strike must beat last bank by 3-5 dB')
   assert(p[1]<p[2] && p[2]<p[3] && p[4]>p[0],'30ms hit hierarchy')
 }
 const results=[]
 for(let i=0;i<3;i++){
  const t=stamps[i],w=windows[i]
  const band=p=>[power(p,t,.018),power(p,t+w*.25-.005,.005),power(p,t+w*.4,w*.25)]
  const [on,dip,out]=band(x),[impact,,,]=band(lo)
  const high=band(hi)
  results.push({on,dip,out,impact,lift:high[2]-high[0],rise:out-on})
  console.log('  bank',i+1,'onset / dip / boost',...[on,dip,out].map(fmt),'dBFS. Delta',fmt(out-on),'dB, high-mid rise',fmt(high[2]-high[0]),'dB. Bass onset',fmt(impact),'dBFS')
 }
 compare[v]=results
}
for (const [i,a] of compare[204].entries()){
 assert(a.dip<Math.min(a.on,a.out)-7,'lost compression '+i)
 assert(a.out>a.on && a.lift>2 && a.impact>compare[198][i].impact+6,'weak rebound '+i)
 if(i>0){
  const prior=compare[204][i-1]
  assert(a.out>prior.out+1&&a.rise>prior.rise&&a.on>prior.on+.45&&a.lift>prior.lift,'bank progression '+i)
 }
}
for(const [l,r] of [[936,976],[989,1026],[1037,1043]]){
 const x=sound('FirePea-Impact-V204.wav')
 for(let i=l;i<r;i++)assert(power(x,(i-856)/100,.01)>-50,'missing flight '+i)
}
for(const group of ['Fire','Hit']){
 const attack=[1,2,3].map(i=>power(sound('Audio-V204/sun'+group+i+'.wav'),0,.07))
 console.log(group,'first 70ms',...attack.map(fmt),'dBFS')
 assert(attack[0]<attack[1]&&attack[1]<attack[2]&&attack[2]>attack[0]+4)
}
console.log('PASS 24 sources, rising rebounds, contact before detonation, continuous flight and charge contrast')
