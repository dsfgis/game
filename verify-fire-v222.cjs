const fs=require('node:fs'),cp=require('node:child_process'),path=require('node:path'),assert=require('node:assert/strict')
const base='work/FirePea222/'
const FF=path.resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const capture=process.env.SOLAR_CAPTURE||base+'studio-frames.log'
const S=44100,n=t=>Math.round(t*S/1000),sat=x=>Math.max(0,Math.min(1,x)),smooth=x=>.5-.5*Math.cos(Math.PI*sat(x)),amp=d=>10**(d/20),db=x=>20*Math.log10(Math.max(x,1e-8)),cache=new Map()
const read=name=>fs.readFileSync(name,'utf8')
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
 fs.writeFileSync(file,b);cache.delete(file)
}
const buffer=t=>new Float64Array(n(t)),peak=x=>x.reduce((a,v)=>Math.max(a,Math.abs(v)),0)
function energy(x,t=0,d=20){let sum=0,i=n(t),end=i+n(d);for(;i<end;i++)sum+=(x[i]||0)**2;return db(Math.sqrt(sum/n(d)))}
function hottest(x,t,d,w=10){let hi=-160,time=0;for(let k=0;k<=d-w;k+=2){let v=energy(x,t+k,w);if(v>hi){time=k;hi=v}}return [hi,time]}

// Constant-gain loudness matching. The impact and release levels within each take are left alone.
function measure(file){
 let log=cp.spawnSync(FF,['-hide_banner','-i',file,'-af','ebur128=peak=true','-f','null','-'],{encoding:'utf8'}).stderr.split('Summary:').at(-1)
 return [Number(log.match(/I:\s+([-\d.]+)/)[1]), Number(log.match(/Peak:\s+([-\d.]+)/)[1])]
}


const ref=audio('FirePea-Audition/B.wav'), live=audio('FirePea-Hold-V222.wav'),route=audio('FirePea-Charge-V222.wav')
assert.equal(live.length,n(16900));assert.equal(live.length,ref.length);assert.equal(route.length,n(12800))
const metric=(a,b,lo=0,hi=a.length)=>{
 let x=0,y=0,xy=0
 for(let i=lo;i<hi;i++){x+=a[i]*a[i];y+=b[i]*b[i];xy+=a[i]*b[i]}
 return [+(xy/Math.sqrt(x*y)).toFixed(4),+(10*Math.log10(y/x)).toFixed(3)]
}
const levels=[measure('FirePea-Audition/B.wav'),measure('FirePea-Hold-V222.wav'),measure('FirePea-Charge-V222.wav')]
console.log('loudness and peak B, hold, route',levels)
assert(Math.abs(levels[0][0]-levels[1][0])<=.3&&levels.every(([lu,p])=>p<=-1))
const corr=metric(ref,live)
console.log('B vs gameplay rendered samples [correlation, dB difference]',corr)
for(const [label,t,end] of [['tap',0,1400],['close bounce',1400,3200],['charge and release',3200,6600],['seals',6600,7870],['sustained',7870,14000],['three hits',14000,15750],['pierce',15750,16900]]){
 const result=metric(ref,live,n(t),n(end))
 console.log(label,result)
}
let holds=Array.from({length:38},(_,i)=>energy(live,10100+100*i,100))
console.log('hold min .. max dB', Math.min(...holds), Math.max(...holds))
const events=[...read(capture).matchAll(/^SUNCUE (\d+) (\w+) (\S+) (\S+) (\S+) (\S+)/gm)]
assert.equal(events.length,43)
assert.equal(events.filter(e=>e[2]==='sunSpring1'&&Math.abs(+e[6]-.033)<1e-5).length,1)
for (let [key,t] of [['Hold',3220],['Flight',1660]]){
 const x=src(222,key);assert.equal(x.length,n(t));assert(Math.abs(x[0]-x.at(-1))<.01)
 console.log('loop',key,t,'ms', 'seam',Math.abs(x[0]-x.at(-1)))
}
let pops=[]
for(let [i,tick] of [626,658,688].entries()){
 const s=src(222,'Spring'+(i+1)),ts=tick*1000/60,lead=[45,65,85][i]
 let onset=s.findIndex(x=>Math.abs(x)>.001)*1000/S
 const [power,dt]=hottest(route,ts+lead,90,22)
 const valley=energy(route,ts+lead-12,12)
 const b=hottest(ref,4100+ts+lead,90,22)[0]
 console.log('spring',i+1,'ms',onset.toFixed(2),'peak center ms',dt+lead+11,'power',power,'gap',power-valley,'B',b)
 assert(Math.abs(onset-lead)<3)
 pops.push(power)
}
const at=700*1000/60,hit=hottest(route,at,85,22),late=hottest(route,at+85,176,22)
console.log('pierce',hit,late,'dB over last',hit[0]-pops[2])
let layers=[434,446,458].map(t=>hottest(route,t*1000/60,170,24)[0])
let quiet=Math.min(...Array.from({length:80},(_,j)=>energy(route,434*1000/60+j*5,5)))
console.log('ignitions at 200ms',layers,'quietest 5ms',quiet)
assert(corr[0]>.975&&Math.abs(corr[1])<.5)
assert(Math.min(...holds)>-36&&Math.max(...holds)<-19)
assert(pops[0]<pops[1]&&pops[1]<pops[2])
assert(hit[0]>pops[2]+2&&late[0]>hit[0]&&late[0]<pops[2]+6.5)
assert(quiet>-42&&layers[2]>Math.max(layers[0],layers[1]))
assert(energy(route,at+365,140)>-45)
assert.equal(require('crypto').createHash('sha256').update(fs.readFileSync('FirePea-Audition/B.wav')).digest('hex'),'95817615d0d16157966a79055141ccf850ce0fcbe8ad5fa00a6f154af28753f0')
const v=buffer(34200)
v.set(ref);v.set(live,n(17300))
save('FirePea-Compare-V222.wav',v)
console.log('PASS B reference unchanged, event timing, equal loudness, charge, loop, leg dynamics, ring continuity, pierce and release.')
