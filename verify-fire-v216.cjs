const fs=require('node:fs'),cp=require('node:child_process'),path=require('node:path'),assert=require('node:assert/strict')
const base='work/FirePea216/'
const FF=path.resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const capture=process.env.SOLAR_CAPTURE||'work/FirePea216/studio-frames.log'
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
const programs=[['V214','FirePea-Charge-V214.wav'],['V216','FirePea-Charge-V216.wav']]
let takes=programs.map(([tag,file])=>{
 const x=audio(file).slice(n(7940)).map((v,i)=>v*smooth(i/n(47)))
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
sequence('FirePea-Compare-V216',takes)

// The firing event is shared. Compare the spring on its own and in the full mix.
const off=[0,45,65,85]
const events=[...read(capture).matchAll(/^SUNCUE (\d+) (sun\w+) (\S+) (\S+) (\S+) (\S+)/gm)]
const tail=events.filter(e=>/^sun(Bank[123]|Hit3)$/.test(e[2])).slice(-4)
const ticks=tail.map(e=>+e[1])
assert.deepEqual(ticks,[626,658,688,700])
assert(events.some(e=>e[2]==='sunSpring1'&&Math.abs(+e[6]-.033)<.00001))
for(const v of [214,216]){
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
    if(v===216){
       assert(lead<=wait+62 && loud-body>6 && loud-tailLevel>8)
       assert(bank.slice(n(wait)).every(z=>z===0))
    }
  }
}
let changed=[],retained=[]
for(const name of fs.readdirSync('Audio-V216').filter(f=>f.endsWith('.wav'))){
 const b=fs.readFileSync('Audio-V216/'+name)
 const a=fs.readFileSync('Audio-V214/'+name)
 const id=name.slice(3,-4)
 assert(peak(src(216,id))>.02&&peak(src(216,id))<.99)
 ;(a.equals(b)?retained:changed).push(id)
}
assert.equal(changed.length,21);assert.equal(retained.length,4)
assert.equal(fs.readFileSync('src/CourtAudio.luau','utf8'),read(base+'base/src/CourtAudio.luau').replaceAll('V214','V216'))
assert.equal(fs.readFileSync('src/PlantBook.luau','utf8'),read(base+'base/src/PlantBook.luau').replace('Frost=4,FirePea=5','Frost=5,FirePea=4'))
const hashes=JSON.parse(read(base+'base/files.json'))
for(const file of Object.keys(hashes).filter(k=>k.startsWith('src/')&&!k.match(/(CourtAudio|PlantBook).luau$/)))
  assert.equal(require('node:crypto').createHash('sha256').update(fs.readFileSync(file)).digest('hex').toUpperCase(),hashes[file],file)
console.log('PASS all V215 game logic and Frost files retained, 21 remixed, unchanged: '+retained.join(', '))
