// Compare the actual Studio camera, pose and effect capture to the independent replay.
const fs=require('node:fs'),assert=require('node:assert/strict')
const dir='work/FirePea221/'
const read=f=>fs.readFileSync(dir+f,'utf8')
const studio=read('shipped/bench.log').split(/\r?\n/)
const sample=rows=>rows.filter(s=>/^(SUN(POSE|DYE|SHOT|BEAM|WIND|SHAKE|ROOT|CUE|TINT)|PYRE) \d+ /.test(s)).map(s=>s.replace(/,\s+/g,' '))
assert(studio.some(l=>l.startsWith('SOLAR TEST PASS')))
const frames=sample(studio)
const sim=sample(fs.readFileSync('work/FirePea217/studio-frames.log','utf8').split(/\r?\n/))
function compare(label,pattern,extract,n,tolerance,reference=sim){
    const select=s=>s.filter(l=>pattern.test(l)).map(l=>extract(l.split(' ')))
    const a=select(frames),b=select(reference)
    assert.equal(a.length,n,label)
    assert.equal(a.length,b.length,label)
    let error=0
    for(let i=0;i<a.length;i++){
        const list=a[i],ref=b[i]
        assert.equal(list.length,ref.length)
        for(let j=0;j<list.length;j++)if(list[j]!==ref[j]){
            const delta=Math.abs(+list[j]-+ref[j])
            assert(delta<=tolerance,label+' '+i+' '+list[j]+' vs '+ref[j])
            error=Math.max(error,delta)
        }
    }
    console.log('PASS',label,n,'max difference',error)
}
// The offline simulation uses the unfiltered location, Studio's scene interpolates it.
const original=sample(fs.readFileSync('work/FirePea210/shipped/solar-route.log','utf8').split(/\r?\n/))
compare('displayed position and health vs previous Studio route',/^SUNROOT /,x=>x.slice(1),366,.0001,original)
compare('tick and health vs V217',/^SUNROOT /,x=>[x[1],x[5]],366,.0001)
compare('flight ticks and projectile IDs',/^SUNWIND /,x=>x.slice(1,3),115,.0001)
compare('trigger ticks, slots and seeks vs V217',/^SUNCUE /,x=>[x[1],...x.slice(5)],43,.0001)
const offline=sample(read('offline.log').split(/\r?\n/))
compare('new flight gain and pitch vs independent V221 replay',/^SUNWIND /,x=>x.slice(1),115,.0001,offline)
compare('all voices, gains, pitch, slots and seeks vs independent V221 replay',/^SUNCUE /,x=>x.slice(1),43,.0001,offline)
const draw=s=>s.filter(l=>/^SUNSHOT 1\d{3} /.test(l))
const seq=draw(sim),current=draw(frames)
assert.equal(seq.length,current.length)
compare('same projectile and ground element names vs V217',/^SUNSHOT 1\d{3} /,x=>x.slice(1,3),seq.length,.0001)
compare('muzzle at launch',/^SUNPOSE (1596|1598|1600) SolarIce(Fold|Gather|Burst) /,x=>x.slice(1,6),3,.00001)
assert.equal(frames.filter(s=>s.startsWith('PYRE ')).length,66)
assert.equal(frames.filter(s=>s.startsWith('SUNSHAKE ')).length,366)
assert(frames.filter(s=>s.startsWith('SUNDYE ')).length>=732)
const marks=studio.filter(l=>l.startsWith('SOLAR '))
fs.writeFileSync(dir+'studio-report.log',marks.join('\n')+'\n')
fs.writeFileSync(dir+'studio-frames.log',frames.join('\n')+'\n')
console.log('PASS V221 fixed route and finale, Studio transforms and camera. See studio-report.log for other checks.')