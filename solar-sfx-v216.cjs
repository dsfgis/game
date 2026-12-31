// Build the V216 fire bank from project-owned V198/199/210/213 and V214 clips.
// V214 contains the player's recorded flame and air. No new sound synthesis.
// All edit points are in milliseconds, including the silence in each release.
const fs=require('node:fs'),assert=require('node:assert/strict')
const verify=process.argv.includes('--verify')
const S=44100,n=t=>Math.round(t*S/1000),sat=x=>Math.max(0,Math.min(1,x)),smooth=x=>.5-.5*Math.cos(Math.PI*sat(x)),amp=d=>10**(d/20),db=x=>20*Math.log10(Math.max(x,1e-8)),cache=new Map()
const read=name=>fs.readFileSync(name,'utf8')
const used=new Map(),manifest=[]
function audio(file){
 if(cache.has(file))return cache.get(file)
 let b=fs.readFileSync(file),start=b.indexOf('data')+8
 assert.equal(b.readUInt16LE(22),1);assert.equal(b.readUInt32LE(24),S);assert.equal(b.readUInt16LE(34),16)
 let x=Float64Array.from({length:b.readUInt32LE(start-4)/2},(_,j)=>b.readInt16LE(start+2*j)/32768)
 cache.set(file,x);return x
}
const src=(v,id)=>audio('Audio-V'+v+'/sun'+id+'.wav')
function save(file,x){
 let b=Buffer.alloc(44+2*x.length)
 b.write('RIFF');b.writeUInt32LE(b.length-8,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(S,24);b.writeUInt32LE(2*S,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(b.length-44,40)
 for(let i=0;i<x.length;i++){assert(Number.isFinite(x[i])&&Math.abs(x[i])<1); b.writeInt16LE(Math.round(x[i]*32767),44+2*i)}
 if(verify)assert(fs.readFileSync(file).equals(b),'not reproducible '+file);else fs.writeFileSync(file,b);cache.delete(file)
}
const buffer=t=>new Float64Array(n(t)),peak=x=>x.reduce((a,v)=>Math.max(a,Math.abs(v)),0)
function energy(x,t=0,d=20){let sum=0,i=n(t),end=i+n(d);for(;i<end;i++)sum+=(x[i]||0)**2;return db(Math.sqrt(sum/n(d)))}
function hottest(x,t,d,w=10){let hi=-160,time=0;for(let k=0;k<=d-w;k+=2){let v=energy(x,t+k,w);if(v>hi){time=k;hi=v}}return [hi,time]}
function filter(x,f,type,amount=0,Q=.707){
 let w=2*Math.PI*f/S,c=Math.cos(w),a=Math.sin(w)/(2*Q),A=10**(amount/40)
 const [b0,b1,b2,a0,a1,a2]=type==='eq'?[1+a*A,-2*c,1-a*A,1+a/A,-2*c,1-a/A]:type==='hp'?[(1+c)/2,-(1+c),(1+c)/2,1+a,-2*c,1-a]:[(1-c)/2,1-c,(1-c)/2,1+a,-2*c,1-a]
 let x1=0,x2=0,y1=0,y2=0
 return x.map(v=>{const y=(v*b0+x1*b1+x2*b2-a1*y1-a2*y2)/a0;x2=x1;x1=v;y2=y1;y1=y;return y})
}
function cut(x,id,version,from,to,duration,gain,rate,hp,lp,attack,fade,bend=0,eq=[]){
 let a=src(version,id)
 ;(used.get(x)||used.set(x,[]).get(x)).push([version,id,from,to,duration,gain,rate,hp,lp,attack,fade,bend])
 if(hp)a=filter(a,hp,'hp')
 if(lp)a=filter(a,lp,'lp')
 for(let [f,d,q] of eq)a=filter(a,f,'eq',d,q)
 let pos=from*S/1000,off=n(to),l=Math.min(n(duration),x.length-off),speed=rate
 for(let i=0;i<l;i++){
   let j=Math.floor(pos),u=pos-j
   if(j<0||j+1>=a.length)break
   let smp=a[j]*(1-u)+a[j+1]*u
   x[off+i]+=smp*gain*smooth(i/Math.max(1,n(attack)))*smooth((l-1-i)/Math.max(1,n(fade)))
   pos+=speed;speed+=bend/l
 }
}
function fit(x,target,limit=.935,win=20){
 let gain=Math.min(amp(target-hottest(x,0,x.length*1000/S,win)[0]),limit/peak(x))
 return x.map(v=>v*gain)
}
const off=[0,45,65,85],old=[0,24,32,39]
function kit(){
 const folder="Audio-V216/",written=new Set()
 if(!verify)fs.mkdirSync(folder,{recursive:true})
 const emit=(id,x,source=x)=>{
   const file='sun'+id+'.wav'
   assert(!written.has(file)&&peak(x)>.03&&peak(x)<.99,file)
   save(folder+file,x);written.add(file)
   for(const line of used.get(source)||[])manifest.push([id,...line].join(','))
 }
 // Keep the release clocks in current game time and leave headroom for the final hit.
 for(let k=1;k<=3;k++){
    const bank='Bank'+k,spring='Spring'+k,L=off[k]
    let body=buffer(L+23),h=[0,28,39,49][k]
    // Only the collision portion of 199. It contains an old release at 24/32/39 ms.
    cut(body,bank,199,0,0,old[k]-.4,.85,.99,65,3450,.48,7,0,[[436,-3,.86]])
    cut(body,bank,214,2,.5,h+1,.93,1.096,94,8500,.84,h*.54,0,[[435,-2.8,.91],[2450,1.9,.74]])
    cut(body,bank,213,0,0,17,.76,1.133,1360,9500,.31,9)
    emit(bank,fit(body,[0,-13.94,-12.51,-11.5][k],.86,14),body)
    // Preserve the leading quiet section. Write the short launch and the fire from the same tick.
    let fire=buffer(L+[0,139,152,145][k])
    const t=[0,19,31,17][k]
    cut(fire,spring,214,L+t,L,[0,132,148,130][k],[0,.689,.789,.882][k],1.15,137,8600,1.26,[0,84,99,93][k],.26,[[389,-4,.89],[2840,1.8,.92]])
    // Very short rising strip of the bright 198 zip. Its soft end is trimmed before impact.
    cut(fire,bank,198,old[k]+[0,3,4,4][k],L+2,[0,120,106,94][k],1.06,.853+.036*k,304,8270,1.97,31,.579)
    cut(fire,spring,210,L+.52,L,[0,101,110,99][k],.741,.944+.028*k,321,8050,1.18,42,.168)
    cut(fire,spring,213,L+3,L+1,54,.398,.98,79,702,1.62,31)
    const y=fit(fire,[0,-13.72,-11.91,-11.52][k],.95,30)
    assert(y.slice(0,n(L)).every(z=>!z));emit(spring,y,fire)
 }
 let heat=src(214,'Draw')
 let draw=filter(filter(filter(heat,59,'hp'),384,'eq',-3,.75),2645,'eq',2.5,.8)
 draw=draw.map((v,i)=>v*(.846+.194*smooth((i/n(1)-799)/1040)))
 cut(draw,'Draw',213,1250,1500,370,.139,1.15,1580,6650,88,111,.31)
 manifest.push('Draw,214,Draw,0,0,2000,1,1,59,0,0,0,0')
 emit('Draw',fit(draw,-16.1,.625,28),draw)
 for(const [name,factor] of [['Step',.88],['Latch',.885],['Brake',.63],['Rush',.76],['Flight',.74]]){
   let a=src(214,name)
   if(name!=='Flight')a=filter(a,364,'eq',-3.1,.73)
   manifest.push([name,214,name,0,0,a.length*1000/S,factor,1,0,0,0,0,0].join(','))
   emit(name,a.map(v=>v*factor))
 }
 // Smaller shots keep their own recorded body, with only a brief old attack.
 for(const [key,cutoff,boost,ceiling] of [['Fire1',166,.31,.68],['Fire2',211,.39,.77],['Hit1',179,.38,.727],['Hit2',232,.45,.815]]){
   const a=src(214,key),b=new Float64Array(a.length)
   cut(b,key,214,0,0,cutoff,1,1.01,64,9660,.48,cutoff*.48,0,[[402,-3,.76],[2350,2,.89]])
   cut(b,key,213,2,0,39,boost,1.1,851,8532,.64,21)
   emit(key,fit(b,hottest(a,0,140,20)[0],ceiling,20),b)
 }
 // Repeats are 200 ms apart. Release the low body before the next pellet.
 const burst=buffer(181)
 cut(burst,'Salvo',214,0,0,168,1.002,1.104,166,7840,.79,97,.121,[[486,-3,.89]])
 cut(burst,'Salvo',213,1,0,38,.38,1.08,93,2906,.6,27)
 cut(burst,'Salvo',210,2,4,56,.229,1.17,700,5120,2.43,26,.28)
 emit('Salvo',fit(burst,-13.15,.69),burst)
 const ring=buffer(215)
 cut(ring,'Seal',214,91,0,197,1.0,1.114,120,6464,1.7,136,0,[[352,-3,.92]])
 cut(ring,'Seal',213,3,0,91,.356,1.083,51,2103,.75,61)
 emit('Seal',fit(ring,-12.28,.72),ring)
 let blast=buffer(358)
 cut(blast,'Fire3',214,0,0,298,1.07,1.068,69,9260,.785,178,0,[[426,-3.3,1],[2800,1.7,.75]])
 cut(blast,'Fire3',213,6,0,62,.81,1.098,1310,8800,.47,38)
 cut(blast,'Fire3',199,0,1,52,.386,1.082,54,369,.95,29)
 emit('Fire3',fit(blast,-9.65,.922,30),blast)
 let hit=buffer(490)
 cut(hit,'Hit3',214,4,0,319,.985,1.038,73,9100,.702,198,0,[[347,-3.3,.78],[2370,2.55,.91]])
 cut(hit,'Hit3',199,2,0,81,.549,1.018,42,612,.6,48)
 cut(hit,'Hit3',213,3,0,56,.77,1.088,1090,9140,.463,30)
 emit('Hit3',fit(hit,-10.39,.946,30),hit)
 let breach=buffer(908)
 cut(breach,'Breach',214,90,91,755,.93,1.021,47,8100,2.48,436,0,[[365,-4,.85]])
 cut(breach,'Breach',213,90,91,173,.28,1.08,75,1240,3,94)
 emit('Breach',fit(breach,-10.56,.94,30),breach)
 const changed=written.size
 for(const name of fs.readdirSync('Audio-V214').filter(f=>f.endsWith('.wav')).sort()){
    if(written.has(name))continue
    const original=fs.readFileSync('Audio-V214/'+name)
    if(verify)assert(fs.readFileSync(folder+name).equals(original),name)
    else fs.writeFileSync(folder+name,original)
    written.add(name)
    const id=name.slice(3,-4)
    manifest.push([id,214,id,0,0,src(214,id).length*1000/S,1,1,0,0,0,0,0].join(','))
 }
 const csv='cue,source_bank,source,skip_ms,at_ms,ms,gain,rate,hp,lp,attack,fade,bend\n'+manifest.join('\n')+'\n'
 const file='work/FirePea216/edits.csv'
 if(verify)assert.equal(fs.readFileSync(file,'utf8'),csv)
 else {fs.mkdirSync('work/FirePea216',{recursive:true});fs.writeFileSync(file,csv)}
 assert.equal(written.size,25)
 assert.equal(new Set(manifest.map(l=>l.split(',')[0])).size,25)
 assert.equal(fs.readdirSync(folder).filter(f=>f.endsWith('.wav')).length,25)
 console.log('PASS V216',written.size,'files,',changed,'remixed,',written.size-changed,'retained. Sources V198/199/210/213/214')
}
kit()
