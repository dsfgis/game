const fs=require('node:fs'),assert=require('node:assert/strict')
function read(version) {
 const data=fs.readFileSync('work/FirePea'+version+'/final/solar.log','utf8')
 const trail={},air=[],body={},visual={},counts={},shake={},roof={},tint={},roots=[],events=[]
 const ok=/^SOLAR SERVER PASS/m.test(data)
 for(const row of data.split(/\r?\n/)) {
   if(!row.startsWith('SUN'))continue
   let [key,t,...a]=row.replace(/,/g,'').split(/\s+/)
   if(!/^SUN(CUE|WIND|ROOT|BEAM|POSE|SHOT|SHAKE|TINT)$/.test(key)) continue
   counts[key]=(counts[key]||0)+1
   t=Number(t)
   if(key==='SUNWIND')air.push([t,...a.map(Number)])
   if(key==='SUNBEAM'&&a[0]==='SunRibbon'){
     const v=a.slice(1).map(Number)
     trail[t-1000]=Math.hypot(...v.slice(0,3).map((x,i)=>v[i+9]-x))
   }
   if(key==='SUNPOSE'&&t>=2000&&a[0]==='Pod')body[t-2000]=a.slice(4,7).map(Number)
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
 return {roots,events,counts,roof,tint,visual,shake,ok,data,trail,air,body}
}
const old=read(195),cur=read(196)
const {counts,visual,shake,tint,roof}=cur
assert(cur.ok&&old.ok,'Studio scenario did not finish')
assert.equal(cur.roots.length,328)
assert.deepEqual(cur.roots,old.roots)
assert.deepEqual(cur.events,old.events)
assert.equal(cur.events.length,35)
assert.equal(cur.roots.at(-1).at(-1),664.8)
console.log('PASS 328 target transforms and HP, 35 event timestamps, sample keys and slots match V195')
const largest=Math.max(...Object.values(roof))
assert(largest<=46)
console.log('PASS finite, positive Beam dimensions. Maximum',largest,JSON.stringify(counts))
assert.equal(counts.SUNSHAKE,328)
for(const [key,x,y] of [['CrownWash',0,250],['WickFold',532,582],['PlumeFlow',532,582],['FreedAsh',532,582],['RailMelt',616,620],['WallVent',618,620],['CometEdge',616,624],['SearingGust',632,637],['BreachHeat',632,636],['FreedAsh',0,250],['ScuffedGrass',530,545],['SolarMantle',535,620],['BankTrace',616,620],['LastRail',616,620],['WallPress',616,616],['WhiteEmber',618,624],['LavaCleft',618,624],['MoltenWake',619,624],['FusionBlaze',626,628],['PressureArc',626,630],['HotPool',630,634],['RingCollapse',626,630],['BlastFront',630,637],['PressureRoll',630,637],['BlastTongue',632,642],['ScorchedEarth',638,654]]){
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
const last=cur.air.filter(a=>a[0]>=530)
assert.equal(new Set(cur.air.map(a=>a[1])).size,4)
assert.equal(new Set(last.map(a=>a[1])).size,1)
assert.deepEqual(last.map(a=>a[0]),Array.from({length:48},(_,i)=>530+2*i))
assert(last.every(([t,id,g,p])=>Number.isFinite(g)&&g>=0&&g<=.5&&p>.6&&p<2.1))
assert(last.at(-1)[0]===624 && !cur.air.some(a=>a[0]===626))
let previous=0
for(const [a,b] of [[530,552],[552,586],[586,616],[616,626]]){
  const pitch=Math.max(...last.filter(q=>q[0]>=a&&q[0]<b).map(q=>q[3]))
  assert(pitch>previous)
  console.log('Flight',a,b,'peak pitch',pitch.toFixed(3))
  previous=pitch
}
console.log('PASS 4 launches and continuous last-shot flight for 48 updates, 1 sound through 3 banks, stopped at contact')
// At wall compression the new leg is shorter than the 0.08-unit display
// threshold. Assert a real contact, active kernel, and no stray outgoing ribbon.
assert(visual.WallPress.includes(1616) && visual.SolarCore.includes(1616))
assert.equal(cur.trail[616],undefined)
for(const tick of [616,618,620,622,624]){
 console.log('Last bank trail',tick,'V195',old.trail[tick].toFixed(3),'V196',(cur.trail[tick]??0).toFixed(3))
}
assert(cur.trail[618]>1.72 && cur.trail[620]>cur.trail[618]*1.7 && cur.trail[622]>cur.trail[620])
assert(cur.trail[624]>old.trail[624]*1.28 && cur.trail[624]>cur.trail[622])
assert(last.at(-1)[3]>last.at(-2)[3] && last.at(-2)[3]>last.at(-3)[3])
console.log("PASS persistent last-approach tail, increasing final pitch")
const diff=t=>Math.hypot(...cur.body[t].map((q,i)=>q-old.body[t][i]))
for(const t of [626,628,630,632,634,638,644,650])console.log('Head delta vs V195',t,diff(t).toFixed(4))
assert(diff(632)>.04 && diff(650)<.005)
console.log('PASS extra body response returns to the same motion with unchanged HP and roots')
const views=cur.data.split(/\r?\n/).filter(l=>l.startsWith('SOLAR view '))
assert.equal(views.length,3)
console.log(views.join('\n'))
