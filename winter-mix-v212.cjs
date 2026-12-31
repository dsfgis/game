// Render only the actual game sounds, in the order the local Play fixture heard them.
const fs=require("fs"),assert=require("node:assert/strict")
const base="work/Frost212",rate=44100,cache={}
const archived=process.argv.includes("--use-v211-cues")
const log=archived?"work/Frost211/shipped/lake.log":"work/Frost212/shipped/lake.log"
if(archived){
  console.log("V212 offline preview using unchanged V211 Studio event timings. No V212 playback claim.")
  for(const [file,a,b] of [["FrostFX","local sunrise=","local function crest"],["FrostFX","function Twin.mix","local fades"],["WinterLake","local dawn=","function Lake.sample"]]){
    const slice=folder=>{
      const text=fs.readFileSync(folder+"src/"+file+".luau","utf8").replace(/\r\n/g,"\n")
      const i=text.indexOf(a),j=text.indexOf(b,i)
      assert(i>=0&&j>i)
      return text.slice(i,j)
    }
    assert.equal(slice(""),slice("work/Frost212/baseline/"),file+" cue drift")
  }
}
const lines=fs.readFileSync(log,"utf8").split(/\r?\n/)
const events=lines.filter(s=>/^WINTERCUE [12] /.test(s)).map(x=>{
  const [_,form,ms,id,g,p,slot,offset]=x.trim().split(/\s+/)
  return {form:+form,t:+ms/1000,id,g:+g,p:+p,slot,offset:Math.round((+offset||0)*rate)}
})
function sample(id){
 if(cache[id])return cache[id]
 for(const ver of [159,141,45,41,119,120,207,208,74,105,59]){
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
const runs=[],clips=[]
let peak=0
for(const form of [1,2]){
 const list=events.filter(e=>e.form===form&&e.t>=0&&e.t<12.8)
 const out=new Float32Array(rate*13)
 for(const e of list){
    const s=sample(e.id),i0=Math.round(e.t*rate)
    for(let j=0;e.offset+j*e.p<s.length-1&&i0+j<out.length;j++){
        const p=e.offset+j*e.p,k=Math.floor(p)
        out[i0+j]+=e.g*(s[k]+(s[k+1]-s[k])*(p-k))
    }
 }
 const spike=list.find(e=>e.slot==="icePress2"),cast=list.find(e=>e.slot==="iceOpen1")
 assert(spike&&cast,"missing spear or rite")
 const pause=form===1?[11.78,11.92]:[11.84,12.10]
 assert.equal(list.filter(e=>e.t>=pause[0]&&e.t<pause[1]-.001).length,0)
 const beat=list.filter(e=>e.t>=10&&e.id==="popFrost")
 assert(beat.length===1)
 assert(Math.abs(beat[0].t-(form===1?11.92:12.119))<.048)
 for(const v of out)peak=Math.max(peak,Math.abs(v))
 console.log(form,list.length,"actual cues, cast at",cast.t,"finisher",beat[0].t)
 console.log(list.filter(e=>e.t>=spike.t-.07&&e.t<=spike.t+.207).map(e=>[e.slot,e.t].join("@")).join(" "))
 runs.push(out)
 for(let [start,count] of [[cast.t,35],[10,84]]){
    const part=out.slice(Math.round(start*rate),Math.round(start*rate)+count*1470)
    for(let j=0;j<Math.min(500,part.length);j++){part[j]*=j/500;part[part.length-1-j]*=j/500}
    clips.push(part)
 }
}
const gain=.92/peak
write("Winter-Dawn-V212.wav",runs[0],gain)
write("Winter-Night-V212.wav",runs[1],gain)
const full=new Float32Array(238*1470)
let pos=0
for(const clip of clips){full.set(clip,pos);pos+=clip.length}
assert.equal(pos,full.length)
write(base+"/screen.wav",full,gain)
console.log("PASS same gain",gain.toFixed(3),Object.keys(cache).length,"local PCM sources, two 13 s previews")
