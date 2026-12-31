// Compare the actual Studio camera, pose and effect capture to the independent replay.
const fs=require('node:fs'),assert=require('node:assert/strict')
const dir='work/FirePea217/'
const read=f=>fs.readFileSync(dir+f,'utf8')
const studio=read('shipped/bench.log').split(/\r?\n/)
const sample=rows=>rows.filter(s=>/^(SUN(POSE|DYE|SHOT|BEAM|WIND|SHAKE|ROOT|CUE|TINT)|PYRE) \d+ /.test(s)).map(s=>s.replace(/,\s+/g,' '))
assert(studio.some(l=>l.startsWith('SOLAR TEST PASS')))
const frames=sample(studio)
const sim=sample(fs.readFileSync('work/FirePea216/studio-frames.log','utf8').split(/\r?\n/))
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
compare('tick and health vs V216',/^SUNROOT /,x=>[x[1],x[5]],366,.0001)
compare('continuous flight gain and pitch',/^SUNWIND /,x=>x.slice(1),115,.0001)
compare('audio trigger and level',/^SUNCUE /,x=>x.slice(1,6),43,.0001)
compare('muzzle at launch',/^SUNPOSE (1596|1598|1600) SolarIce(Fold|Gather|Burst) /,x=>x.slice(1,6),3,.00001)
assert.equal(frames.filter(s=>s.startsWith('PYRE ')).length,66)
assert.equal(frames.filter(s=>s.startsWith('SUNSHAKE ')).length,366)
assert(frames.filter(s=>s.startsWith('SUNDYE ')).length>=732)
const marks=studio.filter(l=>l.startsWith('SOLAR '))
fs.writeFileSync(dir+'studio-report.log',marks.join('\n')+'\n')
fs.writeFileSync(dir+'studio-frames.log',frames.join('\n')+'\n')
console.log('PASS V217 fixed route and finale, Studio transforms and camera. See studio-report.log for other checks.')