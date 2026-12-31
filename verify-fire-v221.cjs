const fs=require('node:fs'),cp=require('node:child_process'),path=require('node:path'),assert=require('node:assert/strict')
const base='work/FirePea221/'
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

// Each version gets the same excerpt and a single constant loudness trim.
function sequence(name,tags,from,to,gap,source=tag=>'FirePea-Charge-'+tag+'.wav'){
 const parts=tags.map(tag=>{
  const x=audio(source(tag)).slice(n(from),n(to))
  assert.equal(x.length,n(to-from))
  for(let j=0;j<x.length;j++)x[j]*=smooth(j/n(11))*smooth((x.length-1-j)/n(32))
  save(base+tag+'-dry.wav',x)
  const [loud,pk]=measure(base+tag+'-dry.wav')
  return {tag,x,loud,pk}
 })
 const match=Math.min(-22,...parts.map(p=>p.loud-1.5-p.pk))
 let y=buffer((to-from+gap)*tags.length-gap),pos=0
 for(const p of parts){
  const file=base+p.tag+'-level.wav', signal=p.x.map(v=>v*amp(match-p.loud))
  save(file,signal)
  const [lu,pk]=measure(file)
  assert(Math.abs(lu-match)<=.22&&pk<=-1.38)
  console.log(name,p.tag,(pos/S).toFixed(2)+'s',lu,'LUFS',pk,'dBTP')
  y.set(signal,pos)
  pos+=signal.length+n(gap)
 }
 save(name+'.wav',y)
}
sequence('FirePea-Pressure-V221',['V219','V221'],0,6600,400,tag=>base+'solo-'+tag.slice(1)+'.wav')
sequence('FirePea-Bounce-V221',['V216','V219','V221'],9760,12200,560)
sequence('FirePea-Compare-V221',['V219','V221'],0,12200,600)
const off=[0,45,65,85]
const events=[...read(capture).matchAll(/^SUNCUE (\d+) (sun\w+) (\S+) (\S+) (\S+) (\S+)/gm)]
const tail=events.filter(e=>/^sun(Bank[123]|Hit3)$/.test(e[2])).slice(-4)
const ticks=tail.map(e=>+e[1])
assert.deepEqual(ticks,[626,658,688,700])
assert(events.some(e=>e[2]==='sunSpring1'&&Math.abs(+e[6]-.033)<.00001))
for(const v of [216,219,221]){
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
    if(v===221){
       assert(lead<=wait+62 && loud-body>6 && loud-tailLevel>7)
       assert(Math.abs(lead-[99,109,123][i])<=8,"spring emphasis moved")
       assert(bank.slice(n(wait)).every(z=>z===0))
    }
  }
}

const root='Audio-V221/'
const files=fs.readdirSync(root).filter(f=>f.endsWith('.wav'))
const edits=files.filter(f=>!fs.readFileSync(root+f).equals(fs.readFileSync('Audio-V219/'+f)))
const list=read(base+'edits.csv')
assert.equal(files.length,29);assert.equal(edits.length,24)
assert.equal(new Set([...list.matchAll(/,([0-9a-f]+\.mp4),/g)].map(m=>m[1])).size,5)
for (const f of files) {
 const x=audio(root+f)
 assert(peak(x)>.02 && peak(x)<.975,f+' peak')
 if(edits.includes(f))assert(list.split('\n').some(t=>t.startsWith(f.slice(3,-4)+',')&&t.includes('.mp4,')),f)
}
for(const name of ['Hold','Flight']){
 const x=src(221,name),step=Math.abs(x.at(-1)-x[0]),delta=energy(x,0,28)-energy(x,x.length*1000/S-28,28)
 assert(step<.095&&Math.abs(delta)<5,name+' seam')
 console.log(name,x.length/S,'seconds, seam step',step.toFixed(4),'edge level difference',delta.toFixed(2),'dB')
}
assert.equal(src(221,'Draw').length,n(2000))
const full=audio('FirePea-Hold-V221.wav')
assert(full.length===n(16900))
const held=Array.from({length:37},(_,j)=>energy(full,10150+j*100,100))
assert(Math.min(...held)>-40&&Math.max(...held)<-20)
console.log('PASS full charge spans a loop',Math.min(...held).toFixed(2),Math.max(...held).toFixed(2),'dBFS')
const x=audio('FirePea-Charge-V221.wav'),before=audio('FirePea-Charge-V219.wav')
for(const t of ticks.slice(0,2)){
 const t0=t*1000/60+200
 const a=energy(before,t0,200),b=energy(x,t0,200)
 console.log('Air at tick',t,'+200 to +400 ms',a.toFixed(2),b.toFixed(2),'dBFS, lift',(b-a).toFixed(2),'dB')
 assert(b-a>4&&b-a<11 && b<-25)
}
const layers=events.filter(e=>e[2].startsWith('sunSeal'))
assert.deepEqual(layers.map(e=>e[2]),['sunSeal','sunSeal2','sunSeal3'])
const ignition=layers.map(e=>hottest(x,Number(e[1])*1000/60,170,24)[0])
console.log('Three blooms 24 ms RMS dBFS',ignition.map(f=>f.toFixed(2)))
assert(ignition[0]<ignition[1]&&ignition[1]<ignition[2])
function gap(file){
 let count=0
 for(let j=0;j<80;j++)if(energy(file,layers[0][1]*1000/60+j*5,5)<-46)count+=5
 return count
}
console.log('Time below -46 dBFS between first and third ignition',gap(before),'to',gap(x),'ms')
assert(gap(x)===0)
const tailStart=700*1000/60
const [hi,ta]=hottest(x,tailStart,75,20), [lo,tb]=hottest(x,tailStart+80,130,20)
const body=events.find(e=>e[1]==='700'&&e[2]==='sunHit3'),heat=events.find(e=>e[1]==='700'&&e[2]==='sunPierce')
assert(+body[3]<.20 && +heat[3]>.90)
console.log('Pierce tear',ta+10,'ms and pressure',tb+90,'ms',hi.toFixed(2),lo.toFixed(2),'dBFS')
assert(Math.abs(lo-hi)<4 && energy(x,tailStart+523,150)>-41)
console.log('PASS',files.length,'clips,',edits.length,'edited, five recordings. Contiguous fire, separate tear, impact, sustained hold.')
