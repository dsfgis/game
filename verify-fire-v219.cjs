const fs=require('node:fs'),cp=require('node:child_process'),path=require('node:path'),assert=require('node:assert/strict')
const base='work/FirePea219/'
const FF=path.resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const capture=process.env.SOLAR_CAPTURE||'work/FirePea219/studio-frames.log'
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
const programs=[['V216','FirePea-Charge-V216.wav'],['V219','FirePea-Charge-V219.wav']]
let takes=programs.map(([tag,file])=>{
 const full=audio(file),x=Float64Array.from([[2260,3410],[6440,7880],[9740,12200]].flatMap(([a,b],j)=>[...(j?buffer(250):[]),...full.slice(n(a),n(b)).map((v,i)=>v*smooth(i/n(18))*smooth((n(b-a)-1-i)/n(22)))]))
 save(base+tag+'-dry.wav',x)
 const [loud,pk]=measure(base+tag+'-dry.wav')
 return {tag,x,loud,pk}
})
const match=Math.min(-22,...takes.map(s=>s.loud-1.5-s.pk))
function sequence(name,takes){
 let total=takes.reduce((a,s)=>a+s.x.length,0)+n(540)*(takes.length-1)
 let y=new Float64Array(total),pos=0
 for(const s of takes){const file=base+s.tag+'-level.wav'
 const signal=s.x.map(v=>v*amp(match-s.loud))
 save(file,signal);const [l,p]=measure(file);assert(Math.abs(l-match)<=.2&&p<=-1.38)
 console.log(s.tag,(pos/S).toFixed(2),l,'LUFS',p,'dBTP')
 y.set(signal,pos);pos+=signal.length+n(540)}
 save(name+'.wav',y)
}
sequence('FirePea-Compare-V219',takes)

// The firing event is shared. Compare the spring on its own and in the full mix.
const off=[0,45,65,85]
const events=[...read(capture).matchAll(/^SUNCUE (\d+) (sun\w+) (\S+) (\S+) (\S+) (\S+)/gm)]
const tail=events.filter(e=>/^sun(Bank[123]|Hit3)$/.test(e[2])).slice(-4)
const ticks=tail.map(e=>+e[1])
assert.deepEqual(ticks,[626,658,688,700])
assert(events.some(e=>e[2]==='sunSpring1'&&Math.abs(+e[6]-.033)<.00001))
for(const v of [216,219]){
  console.log('V'+v,'20 ms RMS, 2 ms steps. Time from contact to centre of loudest window.')
  const x=audio('FirePea-Charge-V'+v+'.wav')
  for(let i=0;i<3;i++){
    const wait=off[i+1],spring=src(v,'Spring'+(i+1)),bank=src(v,'Bank'+(i+1))
    let first=spring.findIndex(x=>x!==0)*1000/S
    assert(Math.abs(first-wait)<1.5)
    const t=ticks[i]*1000/60, end=(ticks[i+1]-ticks[i])*1000/60
    const duration=Math.min(235,end)-wait
    const [loud,at]=hottest(x,t+wait,duration,20)
    const [lo,ts]=hottest(spring,wait,duration,20)
    const lead=wait+at+10,body=energy(x,t+wait-14,12)
    const tailLevel=energy(x,t+end-24,20)
    console.log('leg',i+1,'release',first.toFixed(2),'ms, spring peak',ts+wait+10,'mixed peak',lead,'ms, pre-release dip',(loud-body).toFixed(1),'dB, peak over pre-contact tail',(loud-tailLevel).toFixed(1),'dB')
    if(v===219){
       assert(lead<=wait+62 && loud-body>6 && loud-tailLevel>8)
       assert(bank.slice(n(wait)).every(z=>z===0))
    }
  }
}
const counts={new:[],remix:[],same:[]}
for(const f of fs.readdirSync('Audio-V219').filter(f=>f.endsWith('.wav'))){
 const v='Audio-V216/'+f
 const b=fs.readFileSync('Audio-V219/'+f)
 const id=f.slice(3,-4)
 assert(peak(src(219,id))>.02&&peak(src(219,id))<.99)
 counts[!fs.existsSync(v)?'new':fs.readFileSync(v).equals(b)?'same':'remix'].push(id)
}
assert.deepEqual(counts.new.sort(),['Cinder','Pierce','Seal2','Seal3'])
assert.equal(counts.same.length,16);assert.equal(counts.remix.length,9)
for (const [id,pitch] of [['Seal',1.047],['Seal2',1.008],['Seal3',.969]]){
 const dur=1000*src(219,id).length/S/pitch
 assert(id==='Seal3'?dur>500:dur<190)
 console.log(id,'actual duration @ game pitch',dur.toFixed(1),'ms')
}
const x=audio('FirePea-Charge-V219.wav')
const layers=events.filter(e=>e[2].startsWith('sunSeal'))
assert.deepEqual(layers.map(e=>e[2]),['sunSeal','sunSeal2','sunSeal3'])
const ignition=layers.map(e=>hottest(x,Number(e[1])*1000/60,170,24)[0])
console.log('three blooms, 24 ms RMS dBFS',ignition.map(f=>f.toFixed(2)))
assert(ignition[0]<ignition[1]&&ignition[1]<ignition[2])
const tailStart=700*1000/60
const rip=hottest(x,tailStart,75,20),slam=hottest(x,tailStart+80,159,20)
console.log('Pierce onset',rip[1]+10,'ms, pressure crest',90+slam[1],'ms',rip[0].toFixed(2),slam[0].toFixed(2))
assert(Math.abs(slam[0]-rip[0])<7.5)
assert(energy(x,tailStart+273,150)>-48)
console.log('PASS V219 new:',counts.new.join(', '),'remixed:',counts.remix.join(', '),'retained:',counts.same.length)
