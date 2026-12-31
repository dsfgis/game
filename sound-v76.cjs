// Original 48 kHz mono render of the user-provided 24 fps reference.
// Match two repeat takes by high frequency correlation, subtract the overlapping footstep.
const fs=require('node:fs'),assert=require('node:assert/strict')
const pcm=fs.readFileSync('.v76-tools/clip.pcm'), a=new Int16Array(pcm.buffer,pcm.byteOffset,pcm.length/2), S=48000
const sat=x=>Math.max(0,Math.min(1,x)), mix=(x,y,t)=>x+(y-x)*sat(t)
function wav(path,s){
  const b=Buffer.alloc(44+2*s.length)
  b.write("RIFF",0);b.writeUInt32LE(b.length-8,4);b.write("WAVEfmt ",8);b.writeUInt32LE(16,16)
  b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(S,24);b.writeUInt32LE(S*2,28)
  b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(s.length*2,40)
  for(let i=0;i<s.length;i++){assert.ok(Math.abs(s[i])<32767);b.writeInt16LE(Math.round(s[i]),44+2*i)}
  fs.writeFileSync(path,b)
}
function envelope(start,dur,sample,drive) {
  let low=0,peak=1
  const out=Float64Array.from({length:Math.round(S*dur)},(_,i)=>{
    const t=i/S,k=Math.round(start*S)+i
    let y=sample(k,t)
    low+=.0046*(y-low)
    y=(y-low)*sat(t/.003)*sat((dur-t)/.088)
    y=Math.tanh(y*drive/32768)
    peak=Math.max(peak,Math.abs(y)*1.12)
    return y
  })
  return out.map(y=>y*29100/peak)
}
fs.mkdirSync('Audio-V76',{recursive:true})
// Preserve the small wooden snap before the hollow pop. Remove most of the gap.
const shot=envelope(10.815,.366,(k,t)=>{
  const sound=a[k+1152]
  return mix(.885*a[k],sound,(t-.017)/.009)
},1.47)
// The same crack occurs 11.008 seconds later. The footfall is repeated after 10.656 s.
// Use the first recording for the onset, the second one for the loose shell fragments.
const impact=envelope(11.216,.547,(k,t)=>{
  const first=a[k]-a[k+511488]*sat((t-.069)/.008)
  const second=a[k+528384]-.982*a[k-13824]*(1-sat((t-.179)/.038))
  return mix(first,second,(t-.082)/.14)
},3.35)
const demo=new Float64Array(1.34*S)
for(const [src,when] of [[shot,.17],[impact,.514]]){
  for(let i=0;i<src.length;i++)demo[i+Math.round(S*when)]+=src[i]
}
wav('Audio-V76/budHusk.wav',shot)
wav('Audio-V76/popHusk.wav',impact)
wav('V76-Husk.wav',demo)
for(const s of [shot,impact])console.log(s.length/S,'s, peak',Math.round(Math.max(...s.map(Math.abs))),'RMS',Math.round(Math.sqrt(s.reduce((sum,x)=>sum+x*x,0)/s.length)))
