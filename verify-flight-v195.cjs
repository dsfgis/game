const fs=require('node:fs'), assert=require('node:assert/strict')
const newer=fs.readdirSync('Audio-V195').filter(f=>f.endsWith('.wav'))
const groups={added:[],edited:[],kept:[]}
for(const f of newer){
  const old='Audio-V194/'+f
  groups[!fs.existsSync(old)?'added':fs.readFileSync(old).equals(fs.readFileSync('Audio-V195/'+f))?'kept':'edited'].push(f)
}
console.log(JSON.stringify(groups))
assert.deepEqual(groups.added,['sunFlight.wav'])
assert.equal(groups.edited.length,11)
assert.equal(groups.kept.length,4)
const db=x=>20*Math.log10(Math.max(1e-6,x))
for(const ver of [194,195]){
  const buf=fs.readFileSync('FirePea-Impact-V'+ver+'.wav')
  const offset=buf.indexOf('data')+8, count=buf.readUInt32LE(offset-4)/2
  assert.equal(buf.readUInt16LE(22),1)
  assert.equal(buf.readUInt32LE(24),44100)
  assert.equal(buf.readUInt16LE(34),16)
  const pcm=Float64Array.from({length:count},(_,i)=>buf.readInt16LE(offset+i*2)/32768)
  const peak=pcm.reduce((m,x)=>Math.max(m,Math.abs(x)),0)
  console.log('V'+ver,'duration',(count/44100).toFixed(3),'peak',peak.toFixed(4),db(peak).toFixed(2),'dBFS')
  if(ver===195)assert.ok(peak<.94)
  const bins=(l,r)=>{
    const levels=[]
    for(let j=l;j<r;j++){
      const begin=(j-856)*441
      assert.ok(begin>=0&&begin+441<=count)
      const slice=pcm.subarray(begin,begin+441)
      levels.push(db(Math.sqrt(slice.reduce((s,x)=>s+x*x,0)/441)))
    }
    const quiet=levels.filter(x=>x < -50).length*10
    console.log('V'+ver,(l/100).toFixed(2)+'-'+(r/100).toFixed(2)+'s','10ms RMS min',Math.min(...levels).toFixed(1),'max',Math.max(...levels).toFixed(1),'dBFS','below -50dBFS',quiet+'ms')
    if(ver===195)assert.equal(quiet,0)
  }
  bins(936,976);bins(989,1026);bins(1037,1043);bins(1043,1050);bins(1050,1065)
}
console.log('PASS continuous offline mix in the two long gaps, short final approach, contact and explosion')
