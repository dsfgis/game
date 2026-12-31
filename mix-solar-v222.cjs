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

// Each version gets the same excerpt and a single constant loudness trim.

// Rebuild a monitor mix from the 60 Hz Studio trace and the shipped individual
// WAVs. One listener at unity distance. No pre-rendered B audio enters this mix.
const dir=base,version=222,raw=read(capture)
const extended=process.argv.includes('--hold'),listen=extended||process.argv.includes('--listen')
const route=extended?raw.replace(/^(SUNCUE|SUNWIND) ([0-9]+) /gm,
    (line,key,t)=>+t<598?line:key+' '+(+t+246)+' '):raw
const sounds=[...route.matchAll(/^SUNCUE (\d+) sun(\w+) (\S+) (\S+) (\S+) (\S+)/gm)].map(([,tick,key,g,p,slot,off])=>({tick:+tick,key,g:+g,p:+p,slot,off:+off}))
assert.equal(sounds.length,43)
const samples=n((extended?16900:listen?12800:12200))
const mix=new Float64Array(samples)
const ease=x=>sat(x)**2*(3-2*sat(x))
for(const [j,e] of sounds.entries()){
 const {key:k,g,p,off,tick}=e,a=src(version,k)
 const to=re=>((sounds.slice(j+1).find(h=>re.test(h.slot))?.tick??9999)-tick)/60
 const start=735*tick,loop=k==='Hold'
 let end=60,tail=0,linear=false
 if(k==='Draw'||k==='Hold'||k==='Latch'||k==='Step'){
    const ready=to(/Ready/),fire=to(/Fire/)
    end=Math.min(fire,ready);linear=true
    tail=k==='Draw'?(fire<ready?.105:.14):loop?.15:.068
    if(k==='Step'||k==='Latch')end=Math.max(.048,end)
 }else if(/^Fire|^Spring|^Rush/.test(k)){
    end=to(/Impact|Ping/);tail=k==='Rush'?.065:k.startsWith('Spring')?.032:.104
    if(k.startsWith('Spring')&&end<=.025+.020*Number(k.at(-1))-off+.002)continue
 }
 for(let j=0;start+j<samples;j++){
    const t=j/S,idx=off*S+p*j
    if((!loop&&idx>=a.length)||t>=end+tail)break
    let gain=g
    if(t>end)gain*=linear?1-(t-end)/tail:(1-(t-end)/tail)**2
    if(loop)gain*=ease(Math.min(t,end)/.14)*(.87+.067*Math.cos(Math.min(t,end)*3.77)+.036*Math.sin(Math.min(t,end)*5.43))
    let i=Math.floor(idx)
    mix[start+j]+=gain*(a[i%a.length]*(1-idx+i)+a[(i+1)%a.length]*(idx-i))
 }
}
// Resample one continuously running loop per ID. The audio path is driven
// only by the frame gain and pitch values captured from FirePeaFX.
const air=fs.readFileSync('Audio-V'+version+'/sunFlight.wav')
const start=air.indexOf('data')+8,lenAir=(air.length-start)/2
const bed=new Float32Array(samples),tracks=new Map()
const airAt=i=>air.readInt16LE(start+2*(i%lenAir))/32768
for(const [,stamp,id,g,p] of route.matchAll(/^SUNWIND (\d+) (\d+) ([^\s]+) ([^\s]+)/gm)){
  if(!tracks.has(id))tracks.set(id,[])
  tracks.get(id).push({offset:+stamp*735,gain:+g,pitch:+p})
}
if(!tracks.size)throw Error('No airborne projectiles recorded')
for(const track of tracks.values()){
  let phase=0
  const last=track.at(-1)
  track.push({...last,offset:last.offset+1470},{...last,gain:0,offset:last.offset+1470+970})
  for(let i=0;i+1<track.length;i++){
    const a=track[i],b=track[i+1],len=b.offset-a.offset
    for(let j=0;j<len&&a.offset+j<samples;j++){
      const k=j/len,d=Math.floor(phase),q=phase-d
      const val=airAt(d)*(1-q)+airAt(d+1)*q
      bed[a.offset+j]+=val*(a.gain+(b.gain-a.gain)*k)
      phase+=a.pitch+(b.pitch-a.pitch)*k
    }
  }
}

for(let j=0;j<samples;j++)mix[j]=(mix[j]+bed[j])*ease((samples-j)/n(93))
const out=extended?'FirePea-Hold-V222.wav':listen?'FirePea-Charge-V222.wav':dir+'movie.wav'
save(out,mix)
console.log(out,sounds.length,'event cues,',tracks.size,'flight tracks. LUFS and true peak dBTP',measure(out))
if(!listen)cp.execFileSync(FF,['-loglevel','error','-y','-i','work/FirePea217/silent.mp4','-i',out,'-map','0:v','-map','1:a','-c:v','copy','-c:a','aac','-b:a','160k','-movflags','+faststart','FirePea-V222.mp4'],{stdio:'inherit'})
