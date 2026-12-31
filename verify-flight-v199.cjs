const fs=require('node:fs'), assert=require('node:assert/strict')
const newer=fs.readdirSync('Audio-V199').filter(f=>f.endsWith('.wav'))
const groups={added:[],edited:[],kept:[]}
for(const f of newer){
  const old='Audio-V198/'+f
  groups[!fs.existsSync(old)?'added':fs.readFileSync(old).equals(fs.readFileSync('Audio-V199/'+f))?'kept':'edited'].push(f)
}
console.log(JSON.stringify(groups))
assert.deepEqual(groups.added,[])
assert.equal(groups.edited.length,16)
assert.equal(groups.kept.length,0)
const db=x=>20*Math.log10(Math.max(1e-6,x))
for(const ver of [198,199]){
  const buf=fs.readFileSync('FirePea-Impact-V'+ver+'.wav')
  const offset=buf.indexOf('data')+8, count=buf.readUInt32LE(offset-4)/2
  assert.equal(buf.readUInt16LE(22),1)
  assert.equal(buf.readUInt32LE(24),44100)
  assert.equal(buf.readUInt16LE(34),16)
  const pcm=Float64Array.from({length:count},(_,i)=>buf.readInt16LE(offset+i*2)/32768)
  const peak=pcm.reduce((m,x)=>Math.max(m,Math.abs(x)),0)
  console.log('V'+ver,'duration',(count/44100).toFixed(3),'peak',peak.toFixed(4),db(peak).toFixed(2),'dBFS')
  if(ver===199)assert.ok(peak<.94)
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
    if(ver===199)assert.equal(quiet,0)
    return Math.max(...levels)
  }
  bins(936,976);bins(989,1026);bins(1037,1043);const dry=bins(1043,1050),tail=bins(1050,1065)
  console.log('V'+ver,'first contact above pressure tail', (dry-tail).toFixed(2),'dB')
  if(ver===199)assert(dry-tail>=3&&dry-tail<=5, 'pressure balance')
}
console.log('PASS continuous offline mix in the two long gaps, short final approach, contact and explosion')

// The same 2nd order Butterworth sections and windows are applied to both files.
// These band-limited RMS readings are comparison aids, not listening levels.
const {sqrt,max,abs,PI,cos,sin,log10}=Math
function sound(file){const raw=fs.readFileSync(file);const i=raw.indexOf('data')+8;return Float64Array.from({length:raw.readUInt32LE(i-4)/2},(_,n)=>raw.readInt16LE(i+n*2)/32768)}
function filter(data,f,hp=false){
 const a=2*PI*f/44100,c=cos(a),d=sin(a)/sqrt(2),b0=(hp?1+c:1-c)/2,b1=(hp?-2:2)*b0
 let x1=0,x2=0,y1=0,y2=0
 return data.map(x=>{
 const y=(b0*(x+x2)+b1*x1+2*c*y1-(1-d)*y2)/(1+d)
 x2=x1;x1=x;y2=y1;y1=y
 return y
 })
}
function power(x,t,d){const y=x.subarray(Math.round(t*44100),Math.round((t+d)*44100));return db(sqrt(y.reduce((sum,v)=>sum+v*v,0)/y.length))}
function measure(file,t=0,d=.1){
 const x=sound(file)
 return [x,filter(filter(x,45,true),180),filter(filter(x,180,true),600),filter(x,1400,true)].map(y=>power(y,t,d))
}

for(const id of ['Fire1','Fire2','Fire3','Bank1','Bank2','Bank3','Hit1','Hit2','Hit3','Breach']){
  const bank=id.startsWith('Bank')
  const t=id==='Breach'?.08:0, span=bank?.018:.13
  const [a,b]=[198,199].map(v=>measure('Audio-V'+v+'/sun'+id+'.wav',t,span))
  const diff=b.map((v,i)=>v-a[i])
  console.log(id, Math.round(span*1000)+'ms change in dB (all / 45-180 / 180-600 / >1400 Hz)',...diff.map(v=>v.toFixed(2)))
  assert(diff[1]>(bank?8:id==='Breach'?1:3),id+' body')
  if(id==='Fire3'||id==='Hit3')assert(diff[2]>0,id+' mid range')
  if(bank){
    const off=[0,.024,.032,.039][+id.at(-1)]
    const y=sound('Audio-V199/sun'+id+'.wav')
    const [wall,pause,jet]=[power(y,.002,.011),power(y,off-.005,.005),power(y,off+.013,.016)]
    console.log(id,'rail / pause / exit dBFS',...[wall,pause,jet].map(v=>v.toFixed(2)))
    assert(pause<Math.min(wall,jet)-6 && wall>jet+4,id+' knock or exit masked')
    assert(diff[2]>6,id+' rail thump in mid range')
  }
}
console.log('PASS ignition, rail transients, compression, release and detonation bands')
