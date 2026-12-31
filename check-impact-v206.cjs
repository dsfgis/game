const fs=require('node:fs'),assert=require('node:assert/strict')
const data=fs.readFileSync('FirePea-Charge-V206.wav')
const start=data.indexOf('data')+8
assert.equal(data.readUInt32LE(24),44100)
assert.equal(data.readUInt16LE(22),1)
const peaks=[626,658,688,700].map(t=>{
 let val=-1000
 for(let i=0;i<=11;i++){
   let q=start+2*(735*t+i*441),energy=0
   for(let j=0;j<1323;j++,q+=2)energy+=(data.readInt16LE(q)/32768)**2
   val=Math.max(val,10*Math.log10(energy/1323))
 }
 return val
})
console.log('30 ms RMS (dBFS)',peaks.map(n=>n.toFixed(2)).join(', '))
const gap=peaks[3]-peaks[2]
console.log('hit over last bounce',gap.toFixed(2),'dB')
assert(peaks[0]<peaks[1] && peaks[1]<peaks[2] && gap>=3 && gap<=5)
console.log('PASS impact headroom')
