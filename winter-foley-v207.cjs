// Rebuild the V207 Foley bank. Seeded impulses, granular ice and filtered
// turbulence only. No borrowed recordings or musical material.
const fs=require("fs"), path=require("path"),assert=require("assert");
const root=path.join(__dirname,'Audio-V207'), rate=44100, tau=Math.PI*2
fs.mkdirSync(root,{recursive:true})
// seconds, cavity resonance (Hz), transient, low impact, air, number of fractures, peak
const cuts={
 Drop:[.244,1060,.35,.23,.04,0,.62], Seed:[.147,1780,.51,.12,.05,3,.61],
 Shell:[.30,488,.73,.61,.11,17,.80],Rise:[.37,793,.18,.18,.71,9,.61],
 Pull:[.115,647,.03,.02,.83,3,.48],Wing:[.311,260,.15,.24,.94,8,.74],
 Fold:[.105,444,.62,.54,.17,6,.72],Break:[.615,498,.92,1,.43,76,.94],
 Pearls:[.31,1380,.27,.18,.24,23,.64],Turn:[.155,779,.47,.35,.6,4,.72],
 Trio:[.316,832,.76,.75,.31,18,.84],Pair:[.198,1197,.79,.42,.24,10,.76],
 Wind:[.118,1053,.16,.18,.75,6,.61], Cast:[.248,486,.92,.83,.82,13,.84],
 Throw:[.117,1164,.76,.43,.56,3,.67],Crown:[.383,648,.75,.91,.43,29,.89],
 Pulse:[.143,922,.72,.47,.16,10,.79], Drive:[.145,542,.84,.73,.32,7,.81],
 Bite:[.107,1530,.9,.38,.22,3,.76], Pierce:[.238,815,.48,.52,.78,11,.76],
 Weight:[.132,143,.19,.99,.1,2,.71], Wake:[.392,337,.37,.51,.63,13,.74],
 Hush:[.238,522,.16,.15,.59,9,.52],Glass:[.12,1839,.79,.1,.11,6,.65],
 Chip:[.077,1891,.65,.12,.16,4,.58],Foot:[.126,691,.38,.31,.36,7,.58],
 Guard:[.111,394,.81,.53,.18,2,.69],Answer:[.217,1312,.64,.36,.37,8,.72],
 Shiver:[.104,1144,.37,.15,.29,8,.56],Ready:[.225,949,.34,.17,.19,4,.54],
 Skim:[.197,324,.19,.12,.81,12,.44],Wall:[.167,572,.89,.31,.18,13,.71],
 Flight:[.128,1502,.11,.06,.89,2,.46],Charge:[.144,1254,.51,.28,.13,4,.51]
}
function write(file,a){
 const n=a.length,b=Buffer.alloc(44+n*2); b.write("RIFF");b.writeUInt32LE(36+2*n,4)
 b.write("WAVEfmt ",8); b.writeUInt32LE(16,16); b.writeUInt16LE(1,20);b.writeUInt16LE(1,22)
 b.writeUInt32LE(rate,24); b.writeUInt32LE(rate*2,28); b.writeUInt16LE(2,32); b.writeUInt16LE(16,34);
 b.write("data",36);b.writeUInt32LE(n*2,40)
 a.forEach((x,i)=>b.writeInt16LE(Math.round(x*32767),44+2*i));fs.writeFileSync(file,b)
}
let seed=207
const rnd=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296)
const sounds={}
function synth(n,id,[duration,f,attack,weight,air,chips,peak]){
 const name=(n?"noct":"halo")+id
 const a=new Float64Array(Math.round(duration*rate)), N=a.length
 const reverse=/Pull|Wind|Rise/.test(id), crash=/Break|Crown|Shell|Wake/.test(id)
 const chirp=id==="Drop", freq=f*(n?.599:1.05)
 const impact=(at,d,hz,level,bend)=>{
  const j=Math.round(at*rate)
  for(let i=0;i<d*rate&&i+j<N;i++){
   let t=i/rate,x=t/d
   a[i+j]+=level*Math.sin(tau*t*hz*(1+bend*(1-Math.exp(-8*x))/(8*x+.0001)))*Math.exp(-5*x)*Math.min(1,2200*t)
  }
 }
 impact(0,duration*(crash?.84:.78),n?53:79,weight*.67,1.68)
 if(crash) impact(.047,duration*.83,n?44:70,weight*.49,.66)
 for(let [i,factor] of (n?[1,1.758,2.693,4.08]:[1,1.563,2.191,3.932,4.63]).entries()){
  const at=reverse?duration*.48:rnd()*.002
  impact(at,duration*(n?.55:.93)/(1+i*.18),freq*factor,attack*.472/(1+i*.29),chirp?-.52:n?.097:.012)
 }
 let lo=0,hi=0,wind=0
 for(let i=0;i<N;i++){
  const t=i/rate,x=i/N,raw=rnd()*2-1
  lo+=(raw-lo)*(n?.088:.202);hi+=(raw-hi)*.69
  wind+=(lo-wind)*(.009+.067*(n?x:1-x))
  const airEnv=reverse?x*x:Math.sin(Math.PI*Math.pow(x,n?.56:.85))**2
  const grain=(lo-.88*wind)*(n?1.44:1.02)
  a[i]+=air*grain*airEnv*(1+.30*Math.sin(tau*(id==="Wing"?17:29)*t))
      +(hi-lo)*attack*Math.exp(-t*(crash?48:148))*(n?.54:.88)
 }
 for(let j=0;j<chips;j++){
  const u=rnd(),start=reverse?Math.sqrt(u)*.9:.026+u*u*.8
  const h=(n?640:1337)*(1.1+2.68*rnd())
  const amp=(.15+.14*rnd())*(1-start*.6)
  impact(duration*start,.012+.067*rnd(),h,amp,n?.087:.028)
  impact(duration*start,.014+.019*rnd(),h*1.718,amp*.68,.041)
 }
 if(id==="Pierce"||id==="Trio"||id==="Pair"){
   for(let j=0;j<(id==="Pair"?1:2);j++)impact(.042+j*.044,.077,freq*(1.3+j*.43),.59,n?.38:-.12)
 }
 for(let j=0;j<N;j++){
  a[j]=Math.tanh(1.36*a[j])*Math.min(1,j/33,(N-1-j)/Math.min(600,N*.18))
 }
 const gain=peak/Math.max(...a.map(Math.abs))
 const out=a.map(x=>x*gain)
 assert(out.every(Number.isFinite)&&out[0]===0&&out[N-1]===0)
 write(path.join(root,name+".wav"),out);sounds[name]=out
}
for(const n of [false,true])for(const [id,values]of Object.entries(cuts))synth(n,id,values)
function demo(n){
 const p=n?'noct':'halo', out=new Float64Array(7*rate)
 const marks=[[0,'Throw'],[.31,'Bite'],[.61,'Pulse'],[.8,'Throw'],[1.11,'Pair'],[1.41,'Pulse'],[1.59,'Wind'],[1.71,'Cast'],[1.94,'Drive'],[1.99,'Pierce'],[2.24,'Crown'],[2.85,'Turn'],[3.03,'Answer'],[3.37,'Trio']]
 const src=fs.readFileSync(path.join(__dirname,"src/WinterLake.luau"),'utf8').split('local '+(n?'night':'dawn')+'={{')[1].split('}}')[0]
 for(const m of src.matchAll(/([\d.]+),"(\w+)"(?:,([\d.]+))?/g))marks.push([4+Number(m[1]),m[2],Number(m[3]||1)])
 for(const [time,id,pitch=1] of marks){
   const a=sounds[p+id]; assert(a,id)
   for(let i=0;i*pitch<a.length;i++)out[Math.round(time*rate)+i]+=a[Math.floor(i*pitch)]*.74
 }
 const peak=out.reduce((v,x)=>Math.max(v,Math.abs(x)),0)
 write(path.join(__dirname,'Winter-'+(n?'Night':'Dawn')+'-V207.wav'),out.map(v=>v*.91/peak))
}
demo(false);demo(true)
console.log('PASS',Object.keys(sounds).length,'unique renders /',rate,'Hz PCM')
