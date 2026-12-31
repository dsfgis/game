// Rebuild from the supplied 42d39b...mp4, decoded mono signed 16-bit / 48 kHz.
// Usage: node sound-v78.cjs <reference.mp4> [ffmpeg.exe]
const fs=require("node:fs"),cp=require("node:child_process"),assert=require("node:assert/strict")
const S=48000
const pcm=process.argv[2]?cp.execFileSync(process.argv[3]||"ffmpeg",["-v","error","-i",process.argv[2],"-ac","1","-ar","48000","-af","asetpts=N/SR/TB","-f","s16le","pipe:1"],{maxBuffer:4e6}):fs.readFileSync(".v78-tools/flame.pcm")
const raw=new Int16Array(pcm.buffer,pcm.byteOffset,pcm.length/2)
const sat=x=>Math.max(0,Math.min(1,x))
const fade=t=>sat(t)**2*(3-2*sat(t))
function render(start,length,rate,attack,tail,level,low){
  let dc=0,body=0,peak=0
  const y=Float64Array.from({length:Math.round(length*S)},(_,n)=>{
    const t=n/S,pos=(start+t*rate)*S,i=pos|0
    const x=(raw[i]+(raw[i+1]-raw[i])*(pos-i))/32768
    dc+=.0046*(x-dc)
    body+=.026*(x-dc-body)
    const s=Math.tanh(1.45*(x-dc+low*body))*fade(t/attack)*fade((length-t)/tail)
    peak=Math.max(peak,Math.abs(s))
    return s
  })
  assert(peak>.24)
  return y.map(x=>x*level/peak)
}
function wav(name,y) {
  const b=Buffer.alloc(44+y.length*2)
  b.write("RIFF");b.writeUInt32LE(b.length-8,4);b.write("WAVEfmt ",8);b.writeUInt32LE(16,16)
  b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(S,24);b.writeUInt32LE(S*2,28)
  b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write("data",36);b.writeUInt32LE(y.length*2,40)
  y.forEach((s,i)=>{assert(Math.abs(s)<1);b.writeInt16LE(Math.round(s*32767),44+2*i)})
  fs.writeFileSync(name+".wav",b)
  console.log(name,Math.round(y.length/48),"ms")
}
fs.mkdirSync("Audio-V78",{recursive:true})
// The leading transient follows the flame front. Leave room for impact at ~0.26 s.
const bank={
  budTorch:render(1.226,.568,1.19,.022,.128,.74,-.18),
  popTorch:render(3.309,.329,1.38,.007,.19,.54,-.32),
  riseTorch:render(2.827,.874,1.03,.027,.183,.65,.03),
  diveTorch:render(4.967,1.316,1.18,.014,.43,.75,-.08),
  roarTorch:render(9.371,1.316,1.01,.008,.48,.84,.14)
}
for(const [id,data] of Object.entries(bank)) wav("Audio-V78/"+id,data)
const audition=new Float64Array(4*S)
for (const [k,t] of [["budTorch",.09],["popTorch",.37],["riseTorch",1.06],["diveTorch",1.92],["roarTorch",2.2]])
  bank[k].forEach((x,i)=>audition[i+Math.round(t*S)]+=x)
wav("V78-Torch",audition.map(x=>.89*Math.tanh(1.31*x)))
