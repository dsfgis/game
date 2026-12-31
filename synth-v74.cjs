// Offline mono PCM foley. All oscillators and noise start from a reproducible seed.
const fs=require("node:fs")
const dir="Audio-V74", rate=44100, pi=Math.PI
fs.mkdirSync(dir,{recursive:true})
let seed=74121
const noise=()=>2*((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296)-1
const clips=[]
function cue(id,len,design) {
  const buf=new Float64Array(Math.floor(len*rate))
  function voice(delay,duration,vol,from,to,type,decay=3) {
    let phase=0,lp=0,hp=0,prev=0
    for(let j=0;j<duration*rate;j++){
      const a=Math.floor(delay*rate)+j
      if(a>=buf.length) break
      const t=j/rate,u=t/duration
      const f=to+(from-to)*Math.pow(1-u,2.34)
      phase=(phase+f/rate)%1
      const rnd=noise()
      lp+=Math.min(.95,2*pi*f/rate)*(rnd-lp)
      hp=.75*hp+rnd-prev
      prev=rnd
      const wave=type==="air"?lp*1.66:type==="snap"?hp*.48:type==="reed"?
        Math.sin(2*pi*phase)+.27*Math.sin(4*pi*phase)+.13*Math.sin(6*pi*phase):Math.sin(2*pi*phase)
      const env=Math.min(1,t/.0031,(duration-t)/.018)*Math.exp(-decay*u)
      buf[a]+=env*wave*vol
    }
  }
  const tone=(...a)=>voice(...a)
  const wind=(d,t,v,a,b,decay)=>voice(d,t,v,a,b,"air",decay)
  const snap=(d,t,v)=>voice(d,t,v,3000,900,"snap")
  const bell=(d,f,v)=>{tone(d,.25,v,f,f*.971);tone(d,.17,.49*v,f*2.35,f*2.31)}
  const pop=(d,f=680,v=.66)=>{tone(d,.108,v,f,f*.26,"reed",4);tone(d,.071,.31*v,.64*f,.14*f)}
  design({tone,wind,snap,bell,pop})
  const wav=Buffer.alloc(44+buf.length*2)
  wav.write('RIFF');wav.writeUInt32LE(wav.length-8,4);wav.write('WAVEfmt ',8)
  wav.writeUInt32LE(16,16);wav.writeUInt16LE(1,20);wav.writeUInt16LE(1,22)
  wav.writeUInt32LE(rate,24);wav.writeUInt32LE(rate*2,28);wav.writeUInt16LE(2,32)
  wav.writeUInt16LE(16,34);wav.write('data',36);wav.writeUInt32LE(wav.length-44,40)
  let max=0,rms=0
  for(const x of buf) max=Math.max(max,Math.abs(x))
  for(let i=0;i<buf.length;i++){
    const x=Math.tanh(buf[i]*1.88/max)*.783
    wav.writeInt16LE(Math.round(x*32767),44+i*2)
    rms+=x*x
  }
  if(Math.sqrt(rms/buf.length)<.038 || max<.01) throw Error(id)
  fs.writeFileSync(dir+'/'+id+'.wav',wav)
  clips.push(wav.subarray(44),Buffer.alloc(8820))
}
cue('budHusk',.63,({tone,wind,snap})=>{
  snap(0,.074,.49); tone(.018,.47,.97,151,41,'reed',4);wind(.02,.59,1.48,1650,89,4.5)
  tone(.047,.26,.58,71,53);wind(.084,.46,.65,520,156)
})
cue('popHusk',.682,({tone,wind,snap,pop})=>{
  tone(0,.39,1.03,203,47,'reed'); wind(.017,.611,1.57,2300,94,3.48)
  for(let i=0;i<8;i++){snap(.022+i*.028,.092,.343);pop(.084+i*.031,361+i*68,.207)}
})
cue('budTorch',.429,({tone,wind,snap})=>{
  for(let i=0;i<4;i++){wind(i*.079,.196,1.2,824,324,1.91);snap(i*.079,.071,.134)}
  tone(.016,.369,.26,98,52,'reed',1.85)
})
cue('popTorch',.297,({wind,tone,snap})=>{
  wind(0,.26,1.03,2662,208);tone(.008,.171,.68,247,83)
  for(let i=0;i<7;i++)snap(.014+i*.027,.029,.385)
})
cue('budFrost',.284,({pop,bell,wind})=>{pop(0,857);wind(0,.15,.437,1624,451);bell(.02,1517,.242);bell(.05,2281,.118)})
cue('popFrost',.323,({snap,bell,tone})=>{
  tone(0,.12,.49,462,116);snap(0,.137,.645)
  for(let i=0;i<6;i++)bell(.012+i*.013,1127+Math.abs(noise())*2247,.16)
})
cue('budLoop',.393,({tone,wind})=>{
  for(let i=0;i<3;i++){wind(i*.103,.169,.91,638,2127);tone(i*.103,.146,.274,717+133*i,323)}
})
cue('popLoop',.253,({bell,snap,pop})=>{snap(0,.056,.57);pop(.005,515);bell(.031,971,.294);bell(.061,1452,.16)})
cue('budPuff',.164,({wind,tone})=>{wind(0,.151,.738,1258,247);tone(.009,.123,.45,312,712,'reed',4)})
cue('popPuff',.208,({pop,wind})=>{pop(0,886);wind(0,.102,.576,1034,352);pop(.047,1290,.22);pop(.078,1062,.18)})
cue('budBoxer',.124,({wind,tone})=>{wind(0,.116,.887,1824,115,1.2);tone(.008,.107,.43,395,101)})
cue('popBoxer',.197,({wind,tone,snap})=>{snap(0,.042,.74);tone(.004,.134,1.23,251,67,'reed',4);wind(.014,.151,1.3,551,88)})
cue('budCorn',.193,({tone,pop,wind})=>{wind(0,.177,.76,813,1525);tone(.007,.122,.548,382,875,'reed');pop(.045,1053,.26)})
cue('popCorn',.192,({snap,pop,tone})=>{pop(0,674);snap(0,.049,.47);pop(.026,1094,.47);tone(.031,.127,.42,262,101)})
cue('budLeaf',.288,({wind,tone,snap})=>{wind(0,.204,.67,1053,267);tone(.017,.21,.43,231,483,'reed');snap(.024,.148,.189)})
cue('popLeaf',.291,({tone,pop,wind,snap})=>{pop(0,351,.94);tone(.016,.218,.63,183,77);wind(0,.272,.88,2417,256);for(let i=0;i<6;i++)snap(.031+i*.021,.052,.36)})
const out=Buffer.concat([fs.readFileSync(dir+'/budLeaf.wav').subarray(0,44),...clips])
out.writeUInt32LE(out.length-8,4);out.writeUInt32LE(out.length-44,40)
fs.writeFileSync('V74-sounds.wav',out)
console.log('PASS 16 sound cues',out.length,'bytes')
