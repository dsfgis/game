// Preview assembly from the same game event handlers used for the geometry.
const fs=require("fs"),assert=require("node:assert/strict")
const base="work/Frost218",rate=44100,cache={}
const events=fs.readFileSync(base+"/offline/cues.poses","utf8").trim().split(/\r?\n/).map(x=>{
 const [form,t,id,g,p,slot,offset]=x.trim().split(/\s+/)
 return {form:+form,t:+t,id,g:+g,p:+p,slot,offset:Math.round(+offset*rate)}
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
for(const form of [1,2]){
 const list=events.filter(e=>e.form===form)
 assert.equal(list.length,form===1?22:23)
 assert(list.some(e=>e.slot==='mirrorShatter1'&&Math.abs(e.t-.53)<1/30))
 assert(list.some(e=>e.id==='popFrost'&&Math.abs(e.t-35/30-(form===1?1.1:1.119))<1e-4))
 if(form===2)assert(list.some(e=>e.slot==='nightThud'&&Math.abs(e.t-35/30-1.587)<1e-4))
 const out=full.subarray((form-1)*119*1470,form*119*1470)
 for(const e of list){
    const s=sample(e.id),i0=Math.round(e.t*rate)
    for(let j=0;e.offset+j*e.p<s.length-1&&i0+j<out.length;j++){
        const p=e.offset+j*e.p,k=Math.floor(p)
        out[i0+j]+=e.g*(s[k]+(s[k+1]-s[k])*(p-k))
    }
 }
 console.log(form,list.length,"V206 E and lake events")
}
let peak=0
for(const x of full)peak=Math.max(peak,Math.abs(x))
assert(peak>0)
write(base+"/screen.wav",full,.92/peak)
console.log("PASS",Object.keys(cache).length,"original PCM clips, one shared gain",(.92/peak).toFixed(3))
