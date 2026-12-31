// Verify the exported battle replay and the independent PCM cue assets.
const fs=require('node:fs'),assert=require('node:assert/strict')
const dir='work/FirePea214/'
const samples=fs.readFileSync(process.env.SOLAR_CAPTURE||dir+'offline.log','utf8').split(/\r?\n/)
const parts=new Map(), counts=new Map(), cues=[]
let gas=0, live=0, pyre=0
for(const row of samples){
    if(row.startsWith('SUNCUE '))cues.push(row.split(' '))
    if(row.startsWith('SUNROOT '))live++
    if(row.startsWith('PYRE '))pyre++
    if(!/^SUN(BEAM|SHOT) /.test(row))continue
    const [tag,t,k,...v]=row.split(' ')
    const key=(+t>=4000?'end/':'fight/')+k.replace(/^(Block|Ball)_/,'')
    counts.set(key,(counts.get(key)||0)+1)
    assert(v.every(n=>Number.isFinite(+n)),row)
    if(tag==='SUNBEAM'){
        const n=(parts.get(t)||0)+1
        parts.set(t,n)
        assert(n<=46)
        assert([21,27].includes(v.length))
        assert(+v[12]>0&&+v[13]>0)
        assert(v.slice(14).every(x=>+x>=0&&+x<=1))
        if(v.length===27)gas++
    }
}
assert.equal(live,366);assert.equal(pyre,66)
assert(gas>0)
const muzzle=[1596,1598,1600].map((id,i)=>{
    const name=['Fold','Gather','Burst'][i]
    return parseFloat(samples.find(s=>s.startsWith('SUNPOSE '+id+' SolarIce'+name+' ')).split(' ')[3])
})
const delta=muzzle.slice(1).map((size,i)=>size/muzzle[i]-1)
assert(delta.every(v=>v>0&&v<.14),JSON.stringify(muzzle))
console.log('PASS full charge continuity',muzzle.join(' -> '),delta.map(v=>(v*100).toFixed(2)+'%').join(', '))
for(const id of ['fight/WickFold','fight/CoilPlume','fight/SunRibbon','fight/LavaCleft','fight/HotWake',
    'fight/WallKiss','fight/HotCrack','fight/FlameHem','end/FlameHem','end/PyreCoals','end/PyreCurl','end/HotCrack'])
    assert(counts.get(id)>0,'missing '+id)
console.log('PASS replay',live,'battle frames,',pyre,'finisher frames,',gas,'gradient draws, max',Math.max(...parts.values()),'beams')
for(let k=1;k<=3;k++){
    const bank=cues.filter(c=>c[2]==='sunBank'+k).at(-1)
    const rebound=cues.filter(c=>c[2]==='sunSpring'+k).at(-1)
    assert(bank&&rebound&&bank[1]===rebound[1])
    const wav=fs.readFileSync('Audio-V214/sunSpring'+k+'.wav')
    const rate=wav.readUInt32LE(24),offset=wav.indexOf('data')+8
    let quiet=0
    while(quiet*2+offset<wav.length&&!wav.readInt16LE(offset+quiet*2))quiet++
    const ms=quiet*1000/rate
    assert(Math.abs(ms-[0,45,65,85][k])<1.5,ms)
    console.log('PASS bank',k,'frame',bank[1],'release starts',ms.toFixed(2),'ms after contact')
}
for(const name of ['Charge','Compare','Hold','Impact']){
    const buf=fs.readFileSync('FirePea-'+name+'-V214.wav')
    assert(buf.readUInt32LE(24)===44100&&buf.readUInt16LE(22)===1)
    let peak=0
    for(let i=buf.indexOf('data')+8;i<buf.length;i+=2)peak=Math.max(peak,Math.abs(buf.readInt16LE(i)))
    assert(peak>0&&peak<32767)
    console.log('PASS',name,'peak dBFS',(20*Math.log10(peak/32768)).toFixed(2))
}
