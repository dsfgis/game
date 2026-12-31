// Replay only V215 Studio events from the local instrumented scene.
// Sound volumes include CourtAudio sample trims and speed limits. This
// small PCM audition does not emulate the engine's live equalizer.
const fs=require('fs'),assert=require('node:assert/strict')
const base='work/Frost215',log=base+"/review/lake.log",rate=44100,cache={}
const lines=fs.readFileSync(log,"utf8").split(/\r?\n/)
const events=lines.filter(s=>/^WINTERCUE [12] /.test(s)).map(x=>{
  const [_,form,ms,id,g,p,slot,offset]=x.trim().split(/\s+/)
  return {form:+form,t:+ms/1000,id,g:+g,p:+p,slot,offset:Math.round((+offset||0)*rate)}
})
function sample(id){
 if(cache[id])return cache[id]
 for(const ver of [159,141,45,41,119,120,74,105,59]){
    const path="Audio-V"+ver+"/"+id+".wav"
    if(!fs.existsSync(path))continue
    const b=fs.readFileSync(path),off=b.indexOf("data")+8
    assert.equal(b.readUInt32LE(24),rate)
    assert.equal(b.readUInt16LE(22),1)
    assert.equal(b.readUInt16LE(34),16)
    return cache[id]=Float32Array.from({length:(b.length-off)/2},(_,i)=>b.readInt16LE(off+2*i)/32768)
 }
 throw Error(id)
}
function write(name,a,amp){
 const n=a.length,b=Buffer.alloc(44+n*2)
 b.write("RIFF");b.writeUInt32LE(36+2*n,4);b.write("WAVEfmt ",8);b.writeUInt32LE(16,16)
 b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(rate,24);b.writeUInt32LE(rate*2,28)
 b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write("data",36);b.writeUInt32LE(n*2,40)
 for(let i=0;i<n;i++){
   const envelope=Math.min(1,(n-1-i)/1080,i/192)
   const q=a[i]*amp*envelope
   assert(Number.isFinite(q)&&Math.abs(q)<1)
   b.writeInt16LE(Math.round(q*32767),44+i*2)
 }
 fs.writeFileSync(name,b)
}
const full=new Float32Array(238*1470)
function render(events,out){
 for(const e of events){
    const s=sample(e.id),i0=Math.round(e.t*rate)
    for(let j=0;e.offset+j*e.p<s.length-1&&i0+j<out.length;j++){
        const p=e.offset+j*e.p,k=Math.floor(p)
        out[i0+j]+=e.g*(s[k]+(s[k+1]-s[k])*(p-k))
    }
 }
}
function gain(buffers) {
 let peak=0
 for(const out of buffers)for(const v of out)peak=Math.max(peak,Math.abs(v))
 assert(peak>0)
 return .92/peak
}
const runs=[]
for(const form of [1,2]){
 const list=events.filter(e=>e.form===form&&e.t>=0&&e.t<12.8)
 assert(list.length>130&&list.every(e=>!/^(noct|halo)/.test(e.id)))
 const start=list.find(e=>e.slot==='mirrorRise1').t-.2
 const finish=list.filter(e=>e.t>=10)
 const seal=finish.find(e=>e.slot===(form===1?'show_popFrost':'show_crack'))
 assert(seal&&Math.abs(seal.t-11.10)<.035)
 if(form===2)assert(Math.abs(finish.find(e=>e.slot==='show_nightThud').t-11.587)<.035)
 for(const slot of ['icePress2','iceSnap2','iceExit2','iceSleet2','sixthFrost2','exchangeCut1','exchangeFoot1'])assert(list.some(e=>e.slot===slot),slot)
 const rite=list.filter(e=>e.t>=start-.002&&e.t<start+1.15&&
     (e.slot.startsWith('mirror')||Math.abs(e.t-start)<.002&&['iceVeil1','iceTone1','ice1freeze'].includes(e.slot)))
 assert.equal(rite.length,10)
 assert.equal(finish.length,form===1?12:13)
 const cues=rite.map(e=>({...e,t:Math.max(0,e.t-start)})).concat(finish.map(e=>({...e,t:e.t-10+35/30})))
 const out=new Float32Array(rate*13)
 render(list,out)
 runs.push(out)
 render(cues,full.subarray((form-1)*119*1470,form*119*1470))
 console.log("PASS",form,list.length,'Studio cue events,',rite.length,finish.length,'rite/finale, hit',seal.t-10)
}
const amp=gain(runs)
write("Winter-Dawn-V215.wav",runs[0],amp)
write("Winter-Night-V215.wav",runs[1],amp)
write(base+"/audition.wav",full,gain([full]))
console.log("PASS",Object.keys(cache).length,"original PCM sources, normalized together")
