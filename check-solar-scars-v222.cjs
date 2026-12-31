const fs=require("node:fs"),a=require("node:assert/strict")
const frames={},names={},cap=[]
const raw=fs.readFileSync('work/FirePea222/studio-frames.log','utf8')
for(const line of raw.split(/\r?\n/)){
    const m=line.match(/^SUNSHOT (1\d\d\d) (Ball|Block)_(\w+) /)
    if(!m)continue
    const n=+m[1]-1000
    ;(frames[n]??=[]).push(m[3])
    ;(names[m[3]]??=new Set()).add(n)
}
a.equal(Object.keys(frames).length,366)
for(const [time,marks] of Object.entries(frames)){
    a(marks.length<=535)
    if(marks.length===535)cap.push(+time)
}
for(const key of ['WallChar','SealChar','ImpactChar','HotCrack','CinderSpit','PierceChar']){
    const s=names[key]
    a(s.size>0,key)
    console.log(key,'frames',s.size,'first tick',Math.min(...s))
}
for(const tick of [150,334,370,626,658,688])a(names.WallChar.has(tick+2),'missing wall at '+tick)
for(const tick of [434,446,458])a(names.SealChar.has(tick+4),'missing seal at '+tick)
a(names.PierceChar.has(708) && names.ImpactChar.has(708))
for(const tick of [66,182,384])a(names.ImpactChar.has(tick+4),'missing impact at '+tick)
console.log('At court cap of 535:',cap.length,'frame(s), ticks',cap)
console.log('PASS 366 full-detail frames, all six wall strikes, three seal ticks, direct and piercing burn')
