// Offline same-gain mono render from the Studio event log. Track relative intensity.
const fs=require('fs'),assert=require('node:assert/strict')
const db=v=>20*Math.log10(Math.max(1e-12,v))
const ver=process.argv[2]||211
for(const form of ["Dawn","Night"]){
 const sound=fs.readFileSync("Winter-"+form+"-V"+ver+".wav")
 const sr=sound.readUInt32LE(24), off=sound.indexOf("data")+8
 assert.equal(sr,44100); assert.equal(sound.readUInt16LE(22),1)
 const sum=new Float64Array((sound.length-off)/2+1)
 let peak=0
 for(let i=1;i<sum.length;i++){
   const v=sound.readInt16LE(off+i*2-2)/32768
   sum[i]=sum[i-1]+v*v
   peak=Math.max(peak,Math.abs(v))
 }
 const levels={}
 for(const [name,left,right] of [['ordinary',.35,.84],['spike',2.91,3.27],['sixth',5.57,6.21],['E',6.68,7.23],['Q',7.45,7.94],['combined',8.85,9.52],['before',11.38,form==='Dawn'?11.91:12.082],['finisher',11.91,12.445]]){
  let best=-240,time=0
  const span=Math.round(.150*sr)
  for(let j=Math.floor(left*sr);j+span<right*sr;j+=22){
    let d=db(Math.sqrt((sum[j+span]-sum[j])/span))
    if(d>best){best=d; time=j/sr}
  }
  levels[name]=+best.toFixed(2)
 }
 console.log(ver,form,"peak dBFS",db(peak).toFixed(2),"strongest 150 ms RMS per section (dBFS)",JSON.stringify(levels))
 if(+ver===211){
    assert(peak<.96)
    assert(levels.finisher>levels.ordinary && levels.finisher>levels.before+6)
    assert(levels.E>levels.ordinary)
 }
}