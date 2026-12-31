// Read-only timing comparison of the battle cues with the installed V216 takes.
const fs=require('node:fs'),assert=require('node:assert/strict')
const dir='work/FirePea217/'
const read=f=>fs.readFileSync(f,'utf8')
const cues=f=>read(f).split(/\r?\n/).filter(l=>l.startsWith('SUNCUE ')).map(l=>{
    const [,t,key,gain,pitch,slot,seek]=l.split(' ')
    return {t:+t,key,gain:+gain,pitch:+pitch,slot,seek:+seek}
})
const stream=cues(dir+'studio-frames.log')
assert.deepEqual(stream,cues('work/FirePea216/studio-frames.log'))
function sampleLength(c){
    const b=fs.readFileSync('Audio-V216/'+c.key+'.wav')
    assert.equal(b.readUInt16LE(20),1)
    const size=b.readUInt32LE(b.indexOf('data')+4)
    return 1000*(size/b.readUInt32LE(28)-c.seek)/c.pitch
}
const rows=id=>stream.filter(e=>e.key===id)
const secs=(a,b)=>(b.t-a.t)*1000/60
const gap=secs(rows('sunFire2')[0],rows('sunBank1')[0])
console.log('V217, measured on the fixed 60 Hz route. Trigger spacing, NOT speaker latency.')
console.log('Near wall: Fire2/Rush to Bank1/Spring1',gap.toFixed(1),'ms. Start trim',rows('sunSpring1')[0].seek*1000,'ms')
assert(gap<34)
for(const id of ['sunSalvo','sunSeal']){
    const parts=rows(id)
    assert.equal(parts.length,3)
    console.log(id,'ticks',parts.map(r=>r.t).join('/'),'pitch',parts.map(r=>r.pitch).join('/'),
        'file duration @ pitch (ms)',parts.map(r=>sampleLength(r).toFixed(1)).join('/'))
    assert.equal(secs(parts[1],parts[2]),200)
}
const last=rows('sunBank3')[0], impact=rows('sunHit3').at(-1)
console.log('Bank3 to pierced Hit3',secs(last,impact).toFixed(1),'ms. Bank3/Spring3 nominal lengths (ms)', sampleLength(last).toFixed(1),sampleLength(rows('sunSpring3')[0]).toFixed(1))
const direct=rows('sunHit3')
const waves=rows('sunBreach')
console.log('Direct / pierce: same two sources',direct.map(c=>c.key).join('/'),waves.map(c=>c.key).join('/'),'breach nominal gains',waves.map(c=>c.gain).join('/'))
assert.equal(waves[1].t,impact.t)
console.log('Terminal wall and graze probes: see checks/solar-scars-v217.txt and solar-scars-v217.spec.lua.')
console.log('PASS all 43 V216 cue records unchanged, including seek, gain, pitch and slot')
