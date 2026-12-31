// Run after the two Studio captures. The replay samples every other 60 Hz tick.
const fs=require('node:fs')
const assert=require('node:assert/strict')
const path=require('node:path')
for(const side of ['Dawn','Night']){
    const file=path.join(__dirname,'studio-frost-ready-'+side+'.v188.log')
    const log=fs.readFileSync(file,'utf8')
    assert.match(log,/^FROST SERVER PASS/m)
    assert.match(log,/^FROST 12 fragments continuous through volley/m)
    const cues=[],ending={},parts=new Map(),paths=new Map()
    for(const line of log.split(/\r?\n/)){
        if(!line.startsWith('FROST')) continue
        if(line.startsWith('FROSTCUE ')){
            const [,tick,key,level,pitch,name]=line.split(' ')
            if(+tick>0 && +tick<=510) cues.push({tick:+tick,name,key})
        }else if(line.startsWith('FROSTEND ')){
            const [,seconds,key,level,pitch,name]=line.split(' ')
            assert.ok(+level>0 && +pitch>0)
            ending[name]=+seconds
        }else if(line.startsWith('FROSTARC ')){
            const [,tick,name]=line.split(' ',3)
            if(!parts.has(name)) parts.set(name,[])
            parts.get(name).push(+tick)
        }else if(line.startsWith('FROSTSHOT ')){
            const [,tick,id]=line.split(' ',3)
            const name=id.split('_').pop()
            if(!parts.has(name)) parts.set(name,[])
            parts.get(name).push(+tick)
            if(name==="CrossingSwan"){
                const [x,y,z]=line.trim().split(/[,\s]+/).slice(6,9).map(Number)
                if(!paths.has(+tick))paths.set(+tick,[])
                paths.get(+tick).push([id.slice(0,4),x,y,z])
            }
        }
    }
    const ghosts=new Map()
    for(const line of log.split(/\r?\n/)){
        if(!line.startsWith('FROSTSHOT ')) continue
        const [,tick,id,...fields]=line.trim().split(/[,\s]+/)
        if(!/^(Dawn|Night)(Cygnus|FlightWing)_/.test(id))continue
        const name=id.split('_')[1],alpha=Number(fields.pop())
        assert.ok(alpha>=.438 && alpha<=1,'solid bird '+id+' at '+tick)
        if(!ghosts.has(name))ghosts.set(name,[])
        ghosts.get(name).push(alpha)
    }
    const result=[]
    for(const name of ['CrownSwan','CrossingSwan','MirrorSwan','LastSwan']){
        const entries=ghosts.get(name)
        assert.ok(entries.length>=6 && Math.min(...entries)<.68 && Math.max(...entries)>.8,'fade curve of '+name)
        result.push(name+' min transparency '+Math.round(Math.min(...entries)*100)+'%')
    }
    for(const name of ['SwanPinion','CodaPinion','IceFlight','ExchangeWing','IcePinions'])
        assert.ok(ghosts.get(name).length>=4,'missing '+name)
    assert.ok(!parts.has('FrozenBeak'))
    console.log('PASS',side,result.join(', '))
    const tick=(name,start=390)=>cues.find(c=>c.name===name&&c.tick>=start)?.tick
    const first=(name,start)=>parts.get(name).find(n=>n>=start)
    const count=(name,t)=>parts.get(name).filter(n=>n===t).length
    // Start the count after the last inner vane unfolds. At 0.13 s the
    // light petals have gone, and the lance is opening its outer pair.
    for(let t=58;t<=60;t+=2)assert.equal(count('SwanRosette',t),3,'partial small fan at '+t)
    assert.equal(count('SwanRosette',64),0,'ordinary hit obscures the next cue')
    assert.equal(count('SwanFlightFeather',398),6,'staggered spear')
    for(let t=400;t<=406;t+=2)assert.equal(count('SwanFlightFeather',t),8,'missing long feather at '+t)
    assert.equal(count('SwanFlightFeather',408),0,'fan overlapping chill')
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
    const atCue=(name,start)=>cues.find(c=>c.name===name&&c.tick>=start)
    const strike=atCue('sixthFrost2',320)
    assert.equal(strike.tick-tick('ice2popFrost',338),18,'slipped cold delay')
    assert.equal(strike.key,night?'drillBreach':'aceDiamond')
    assert.equal(tick('iceInhale2',338),first('CompressionHeart',338))
    assert.equal(strike.tick,first('CrownSwan',338))
    assert.equal(strike.tick,first('HoarCrown',338))
    assert.equal(cues.filter(c=>c.name==='sixthFrost2').length,1)
    assert.equal(tick('iceAftershock2',335)-strike.tick,6)
    assert.equal(tick('iceWeight2',335),strike.tick)
    assert.equal(first('ColdEclipse',340),strike.tick-2)
    assert.ok(first('IceWhip',345)>strike.tick)
    assert.equal(parts.has('NightReprise'),night)
    assert.equal(parts.has('EclipseBlade'),night)
    for(const key of ['RimeTick','ExitFrost','MirrorLake','LakeVein','EchoThread','SightGlint','EchoPinion','TwinGlint'])
        assert.ok(parts.has(key),'missing '+key)
    for(const key of ['IceBill','SwanCrown','SwanNeck'])assert.ok(!parts.has(key),'stale impact silhouette')
    assert.ok(tick('iceRelease2',335)>tick('iceAftershock2',335))
    for(const id of ['FrostPrism','ThroatCrystal','ColdVortex','MeltFleck','SeamImpact','ThawPrint','WakeUndertow'])
        assert.ok(parts.get(id)?.length>=2,'missing '+id)
    assert.ok(Math.max(...parts.get('RimeWake').filter(n=>n<511))>480)
    console.log('PASS',side,'compression, frost prisms, residual wake, eclipse, pressure, aftershock and delayed release')
    const cut=atCue('exchangeCut1',440)
    assert.equal(cut.key,night?'drillSnap':'aceDiamond')
    assert.equal(cut.tick,first('SwapFlake',440))
    assert.equal(tick('exchangeCrack1'),cut.tick)
    assert.ok(Math.abs(tick('exchangeFoot1')-first('FootSpire',440))<=4)
    const swapped=log.match(/^FROSTPAIR\s+(same|opposite)\s+\d+\s+1\s*$/m)
    assert.ok(swapped,'no confirmed swap target')
    let nearest=Infinity
    for(let t=454;t<=476;t+=2){
        assert.equal(count('CrossingSwan',t),2,'lost an exchange bird '+t)
        assert.equal(count('SwapPane',t),6,'missing seam on '+t)
        const [a,b]=paths.get(t)
        assert.equal(a[0]===b[0],swapped[1]==='same','wrong palette for the exchanged body')
        const spacing=Math.hypot(a[1]-b[1],.669*(a[2]-b[2])-.743*(a[3]-b[3]))
        nearest=Math.min(nearest,spacing)
    }
    assert.ok(nearest>.71,'overlapping heads '+nearest)
    console.log('PASS',side,'compression at',first('CompressionHeart',338),'sixth',strike.tick,'12 x 2 swans and 6 panes, projected min',nearest.toFixed(2),'shards & cue',cut.tick,'touchdown',tick('exchangeFoot1'))
    const impact=first('CodaFrost',1200)
    for(const id of ['RimeChisel','PrismCaustic','QuillGleam','FrostBarb'])
        assert.ok(parts.get(id)?.length>=4,'missing transient '+id)
    assert.equal(new Set(parts.get('MirrorLake')).size,parts.get('MirrorLake').length,'stacked lakes')
    for(const [id,n] of Object.entries({GlacialVein:6,FernBranch:12,LakeCaustic:6,ShardStreak:10})){
        const t=parts.get(id)
        assert.ok(t?.length && Math.min(...t)>=impact-2,'premature '+id)
        assert.equal(Math.max(...t.map(k=>count(id,k))),n,'branches '+id)
    }
    for(const id of ['DuskDescent','DuskGlissade'])assert.equal(parts.has(id),night,id)
    console.log('PASS',side,'prismatic highlights, one lake, 6 veins, 12 branches, 10 splinter trails, correct coda')
    const at=(impact-1200)/60
    assert.equal(ending[night?'crack':'popFrost'],at)
    assert.equal(Math.round((ending.mirrorShot2-ending.mirrorShot1)*1000),night?159:177)
    const cue=night?ending.nightThud:ending.bloomOpen
    const effect=night?'LakeFault':'PetalFall'
    if (night) assert.equal(ending.nightFracture,cue)
    const delta=(first(effect,impact)-1200)/60-cue
    assert.ok(Math.abs(delta)<=1/30,'coda cue is more than one capture sample away from '+effect)
    console.log('PASS',side,'3 + 8 impact feathers, pierce',tick('iceSnap2'),'shatter',split,'15 samples x 12 splinters and 6 panes, chill +300ms, impact',at.toFixed(3),'s,',effect,'nearest visual onset vs cue',Math.round(delta*1000),'ms')
}
