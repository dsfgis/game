const fs=require('node:fs'),assert=require('node:assert/strict')
function read(version) {
 const data=fs.readFileSync('work/FirePea'+version+'/final/solar.log','utf8')
 const shots={},visual={},counts={},shake={},roof={},tint={},roots=[],events=[]
 const ok=/^SOLAR SERVER PASS/m.test(data)
 for(const row of data.split(/\r?\n/)) {
   if(!row.startsWith('SUN'))continue
   let [key,t,...a]=row.replace(/,/g,'').split(/\s+/)
   if(!/^SUN(CUE|ROOT|BEAM|POSE|SHOT|SHAKE|TINT)$/.test(key)) continue
   counts[key]=(counts[key]||0)+1
   t=Number(t)
   if(key==='SUNROOT')roots.push([t,...a.map(Number)])
   if(key==='SUNCUE')events.push([t,a[0],a[3]])
   if(key==='SUNBEAM'||key==='SUNSHOT'){
     const [id,...nums]=a
     assert(nums.map(Number).every(Number.isFinite),id)
     if(key==='SUNBEAM'){
        assert(nums.length===21&&Number(nums[12])>0&&Number(nums[13])>0,id)
        roof[t]=(roof[t]||0)+1
     }
     const k=id.replace(/^(Block_|Ball_)/,'')
     if(!visual[k])visual[k]=[]
     visual[k].push(t)
   }
   if(key==='SUNSHAKE')shake[t-1000]=Math.hypot(...a.map(Number))
   if(key==='SUNTINT')tint[t-1000]=a.map(Number)
 }
 return {roots,events,counts,roof,tint,visual,shake,ok,data}
}
const old=read(193),cur=read(194)
const {counts,visual,shake,tint,roof}=cur
assert(cur.ok&&old.ok,'Studio scenario did not finish')
assert.equal(cur.roots.length,328)
assert.deepEqual(cur.roots,old.roots)
assert.deepEqual(cur.events,old.events)
assert.equal(cur.events.length,35)
assert.equal(cur.roots.at(-1).at(-1),664.8)
console.log('PASS 328 target transforms and HP, 35 event timestamps, sample keys and slots match V193')
const largest=Math.max(...Object.values(roof))
assert(largest<=46)
console.log('PASS finite, positive Beam dimensions. Maximum',largest,JSON.stringify(counts))
assert.equal(counts.SUNSHAKE,328)
for(const [key,x,y] of [['WickFold',0,250],['FreedAsh',0,250],['ScuffedGrass',530,545],['SolarMantle',535,620],['BankTrace',616,620],['LastRail',616,620],['WallPress',616,616],['RingCollapse',626,630],['BlastFront',630,637],['PressureRoll',630,637],['BlastTongue',632,642],['ScorchedEarth',638,654]]){
 const frames=(visual[key]||[]).filter(t=>t>=x+1000&&t<=y+1000)
 assert(frames.length,key)
 console.log('PASS',key,'frames sampled',new Set(frames).size,'from tick',frames[0]-1000)
}
assert(tint[626]&&tint[626][0]>tint[626][1]&&tint[626][3]>.4&&!tint[632])
assert(Math.max(...Object.values(shake))<=.26001)
for(const tick of [530,552,586,616,618,620,622,624,626,628,630,632,640]){
 console.log('Camera',tick,(tick/60).toFixed(3),shake[tick].toFixed(6))
}
assert(shake[616]>shake[586]&&shake[586]>shake[552]&&shake[622]<.001&&shake[624]<.001)
assert(shake[626]>shake[628]&&shake[630]>shake[626]&&shake[640]<.001)
console.log('PASS 3 increasing reflection pulses, gap, contact flash, pressure and recovery')
const views=cur.data.split(/\r?\n/).filter(l=>l.startsWith('SOLAR view '))
assert.equal(views.length,3)
console.log(views.join('\n'))
