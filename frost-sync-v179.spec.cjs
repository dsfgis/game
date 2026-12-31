// Run after the two Studio captures. The replay samples every other 60 Hz tick.
const fs=require('node:fs')
const assert=require('node:assert/strict')
const path=require('node:path')
for(const side of ['Dawn','Night']){
    const file=path.join(__dirname,'studio-frost-ready-'+side+'.v179.log')
    const log=fs.readFileSync(file,'utf8')
    assert.match(log,/^FROST SERVER PASS/m)
    assert.match(log,/^FROST 12 fragments continuous through volley/m)
    const cues=[],ending={},parts=new Map()
    for(const line of log.split(/\r?\n/)){
        if(!line.startsWith('FROST')) continue
        if(line.startsWith('FROSTCUE ')){
            const [,tick,key,level,pitch,name]=line.split(' ')
            if(+tick>=390 && +tick<=414) cues.push({tick:+tick,name,key})
        }else if(line.startsWith('FROSTEND ')){
            const [,seconds,key,level,pitch,name]=line.split(' ')
            assert.ok(+level>0 && +pitch>0)
            ending[name]=+seconds
        }else if(line.startsWith('FROSTSHOT ')){
            const [,tick,id]=line.split(' ',3)
            const name=id.split('_').pop()
            if(!parts.has(name)) parts.set(name,[])
            parts.get(name).push(+tick)
        }
    }
    const tick=name=>cues.find(c=>c.name===name)?.tick
    const first=(name,start)=>parts.get(name).find(n=>n>=start)
    const count=(name,t)=>parts.get(name).filter(n=>n===t).length
    for(let t=60;t<=64;t+=2)assert.equal(count('SwanRosette',t),5,'partial small fan at '+t)
    for(let t=398;t<=404;t+=2)assert.equal(count('SwanFlightFeather',t),10,'missing long feather at '+t)
    for(const key of ['RimeCrescent','RimeBackwash'])assert.ok(!parts.has(key),'base skin '+key+' leaked')
    assert.equal(tick('iceSnap2'),first('PiercedJet',390))
    assert.equal(tick('ice2freeze')-tick('lanceAttack2'),18)
    const split=tick('mirrorShatter1')
    assert.equal(tick('mirrorBass1'),split)
    assert.equal(first('MirrorShrapnel',390),split)
    for(let t=split;t<=split+28;t+=2){
        assert.equal(count('SilverSplinter',t),12,'disappearing splinter at '+t)
        assert.equal(count('CrackedPane',t),6,'lost mirror pane at '+t)
    }
    const night=side==='Night'
    const impact=first('CodaFrost',1200)
    const at=(impact-1200)/60
    assert.equal(ending[night?'crack':'popFrost'],at)
    assert.equal(Math.round((ending.mirrorShot2-ending.mirrorShot1)*1000),night?159:177)
    const cue=night?ending.nightThud:ending.bloomOpen
    const effect=night?'LakeFault':'PetalFall'
    if (night) assert.equal(ending.nightFracture,cue)
    const delta=(first(effect,impact)-1200)/60-cue
    assert.ok(Math.abs(delta)<=1/30,'coda cue is more than one capture sample away from '+effect)
    console.log('PASS',side,'5 + 10 impact feathers, pierce',tick('iceSnap2'),'shatter',split,'15 samples x 12 splinters and 6 panes, chill +300ms, impact',at.toFixed(3),'s,',effect,'nearest visual onset vs cue',Math.round(delta*1000),'ms')
}
