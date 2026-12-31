const fs=require('node:fs'),assert=require('node:assert/strict')
function read(version) {
 const data=fs.readFileSync(version===204&&process.env.SOLAR_CAPTURE||'work/FirePea'+version+(version===201?'/head-fix/':'/final/')+(version>=203?'solar-route.log':'solar.log'),'utf8')
 const kernel={},trail={},air=[],body={},visual={},counts={},shake={},roof={},tint={},roots=[],events=[]
 const ok=/^SOLAR SERVER PASS/m.test(data)
 for(const row of data.split(/\r?\n/)) {
   if(!row.startsWith('SUN'))continue
   let [key,t,...a]=row.replace(/,/g,'').split(/\s+/)
   if(!/^SUN(CUE|WIND|ROOT|BEAM|POSE|SHOT|SHAKE|TINT)$/.test(key)) continue
   counts[key]=(counts[key]||0)+1
   t=Number(t)
   if(key==='SUNSHOT'&&a[0]==='Ball_SolarCore'){
      const v=a.slice(1).map(Number)
      // Width changes by more than a factor of ten across the squash.
      // The tip stays attached to the path while the centre stretches back.
      kernel[t-1000]=v.slice(0,6)
      kernel[t-1000].nose=[0,1,2].map(j=>v[3+j]+.5*v[0]*v[6+j*3])
   }
   if(key==='SUNWIND')air.push([t,...a.map(Number)])
   if(key==='SUNBEAM'&&a[0]==='SunRibbon'){
     const v=a.slice(1).map(Number)
     trail[t-1000]=Math.hypot(...v.slice(0,3).map((x,i)=>v[i+9]-x))
   }
   if(key==='SUNPOSE'&&t>=2000&&t<3000&&a[0]==='Pod')body[t-2000]=a.slice(4,7).map(Number)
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
 return {kernel,roots,events,counts,roof,tint,visual,shake,ok,data,trail,air,body}
}
const old=read(203),cur=read(204)
const {counts,visual,shake,tint,roof}=cur
console.log('V204 gameplay compared with V203 Studio capture')
assert(cur.ok&&old.ok,'Studio scenario did not finish')
assert.equal(cur.roots.length,328)
const sequence=v=>v.roots.map(r=>r.at(-1)).filter((hp,i,a)=>!i||hp!==a[i-1])
assert.deepEqual(sequence(cur),sequence(old))
assert.deepEqual(sequence(cur),[840,828,802.8,760.8,748.8,736.8,724.8,664.8])
assert(cur.roots.every((v,i)=>v[0]===old.roots[i][0]&&v.every(Number.isFinite)))
assert.deepEqual(cur.roots,old.roots,'the target or HP changed')
const action=v=>v.events.filter(e=>!/^sun(Draw|Latch|Step|Hold)$/.test(e[1]))
assert.deepEqual(action(cur),action(old),'cue times, type or order changed')
assert.deepEqual(cur.events.filter(e=>/^sun(Draw|Latch|Step|Hold)$/.test(e[1])).map(([t,k])=>[t,k]),
 [[86,'sunDraw'],[120,'sunStep'],[180,'sunDraw'],[212,'sunStep'],[248,'sunLatch'],[248,'sunHold'],
  [454,'sunDraw'],[488,'sunStep'],[524,'sunLatch'],[524,'sunHold']])
assert(cur.data.includes('SOLAR one visible head for portrait, fallback and 984 gameplay samples'))
for (const mode of ['full','basic']) assert(cur.data.includes('SOLAR 103 poses through 3 second hold and release '+mode))
const heads=[...cur.data.matchAll(/^SUNPOSE (1[0-9]{3}) SolarIce(?:Pod|Breathe|Breath|RoundFace|Full|Fill|Cheeks) /gm)]
assert.deepEqual(heads.map(m=>+m[1]),Array.from({length:328},(_,i)=>1000+i*2))
console.log('PASS held face coverage, 328 consecutive primary frames, fallback & observers')
assert.equal(cur.events.length,42)
assert.deepEqual(cur.events.filter(e=>e[1].startsWith('sunSpring')).map(e=>e[0]),[134,278,314,550,584,614])
console.log('PASS all 328 target transforms/health samples and 32 non-charge cues match V203, 10 charge cues, 7 HP changes')
const largest=Math.max(...Object.values(roof))
assert(largest<=46)
console.log('PASS finite, positive Beam dimensions. Maximum',largest,JSON.stringify(counts))
assert.equal(counts.SUNSHAKE,328)
for(const [key,x,y] of [['WallKiss',614,622],['Afterburn',618,624],['MoltenHeart',518,528],['EmberCrescent',0,250],['CrownWash',0,250],['CoilSpark',180,310],['StarTine',580,610],['ShearBow',598,614],['WakeShard',554,580],['MeteorPin',620,624],['BoreFlash',626,630],['ExitShard',632,640],['WickFold',532,582],['PlumeFlow',532,582],['FreedAsh',532,582],['RailMelt',616,620],['WallVent',618,620],['CometEdge',616,624],['SearingGust',632,637],['BreachHeat',632,636],['FreedAsh',0,250],['ScuffedGrass',530,545],['SolarMantle',535,620],['BankTrace',616,620],['LastRail',616,620],['WallPress',614,616],['WhiteEmber',618,624],['LavaCleft',618,624],['MoltenWake',619,624],['FusionBlaze',626,628],['PressureArc',626,630],['HotPool',630,634],['RingCollapse',626,630],['BlastFront',630,637],['PressureRoll',630,637],['BlastTongue',632,642],['ScorchedEarth',638,654]]){
 const frames=(visual[key]||[]).filter(t=>t>=x+1000&&t<=y+1000)
 assert(frames.length,key)
 console.log('PASS',key,'frames sampled',new Set(frames).size,'from tick',frames[0]-1000)
}
assert(tint[626]&&tint[626][0]>tint[626][1]&&tint[626][3]>.4&&!tint[632])
assert(Math.max(...Object.values(shake))<=.26001)
for(const tick of [530,550,584,614,616,618,620,622,624,626,628,630,632,640,642]){
 console.log('Camera',tick,(tick/60).toFixed(3),shake[tick].toFixed(6))
}
assert(shake[614]>shake[584]&&shake[584]>shake[550]&&shake[616]>.8*shake[614]&&shake[618]>shake[614]&&shake[622]<.001&&shake[624]<.001)
assert(shake[626]>shake[628]&&shake[630]<.025&&shake[632]<.66*shake[626]&&shake[632]>.43*shake[626]&&shake[642]<.001)
console.log('PASS 3 increasing reflection pulses, gap, contact flash, pressure and recovery')
const last=cur.air.filter(a=>a[0]>=530)
assert.equal(new Set(cur.air.map(a=>a[1])).size,4)
assert.equal(new Set(last.map(a=>a[1])).size,1)
assert.deepEqual(last.map(a=>a[0]),Array.from({length:48},(_,i)=>530+2*i))
assert(last.every(([t,id,g,p])=>Number.isFinite(g)&&g>=0&&g<=.5&&p>.6&&p<2.1))
assert(last.at(-1)[0]===624 && !cur.air.some(a=>a[0]===626))
let previous=0
for(const [a,b] of [[530,550],[550,584],[584,614],[614,626]]){
  const pitch=Math.max(...last.filter(q=>q[0]>=a&&q[0]<b).map(q=>q[3]))
  assert(pitch>previous)
  console.log('Flight',a,b,'peak pitch',pitch.toFixed(3))
  previous=pitch
}
console.log('PASS 4 launches and continuous last-shot flight for 48 updates, 1 sound through 3 banks, stopped at contact')
// Compare steps from each version's actual bank, in camera-independent world coordinates.
function steps(v,t){
 const x=[]
 for(let h=t+2;h<=624;h+=2){
  const a=v.kernel[h],b=v.kernel[h-2]
  x.push(Math.hypot(...a.slice(3).map((n,i)=>n-b[i+3])))
 }
 return x
}
const oldMotion=steps(old,614),motion=steps(cur,614)
console.log('Core travel per 30 Hz frame V203 / V204',oldMotion.map(x=>x.toFixed(3)),motion.map(x=>x.toFixed(3)))
// The very first launch frame should carry the punch, even before max extension.
assert(motion[0]<.55&&motion[1]>motion[0]*4.5)
const tip=[616,618,620,622,624].map(t=>Math.hypot(...cur.kernel[t].nose.map((x,j)=>x-cur.kernel[t-2].nose[j])))
console.log('Leading edge over successive 30Hz samples',tip.map(x=>x.toFixed(3)))
assert(tip[0]<.55 && tip[1]>tip[0]*6 && tip[2]>tip[0]*4 && tip[2]<tip[1] && tip[3]<tip[2] && tip[4]<tip[3])
assert(motion[4]<motion[1] && motion[2]+motion[1]>motion[0]*8.5)
for(const t of [1256,1258,1260,1262,1264,1528,1530,1532,1534,1536]){
  assert(cur.data.includes('SUNPOSE '+t+' SolarIceLids '),'unexpected blink '+t)
}
for(const t of [1266,1538])assert(cur.data.includes('SUNPOSE '+t+' SolarGlacierEyes '),'recovery '+t)
console.log('PASS held lids through both heavy releases, eyes open at 133ms')
assert(cur.kernel[616][0]<cur.kernel[616][2]*.46 && cur.kernel[620][0]>cur.kernel[620][2]*2)
assert(visual.WallPress.includes(1614)&&visual.SolarCore.includes(1614))
assert.equal(cur.trail[614],undefined)
assert.equal(cur.trail[616],undefined)
for(const tick of [614,616,618,620,622,624]){
 console.log('Last bank trail',tick,'V203',(old.trail[tick]??0).toFixed(3),'V204',(cur.trail[tick]??0).toFixed(3))
}
// Keep the folded frames short. Extend the ribbon continuously through contact.
assert(cur.trail[618]>0&&cur.trail[618]>=old.trail[618]*.97 && cur.trail[620]>cur.trail[618]*1.8)
assert(Math.abs(cur.trail[620]-old.trail[620])<.001 && cur.trail[622]>cur.trail[620] && cur.trail[624]>cur.trail[622])
for (const [key,x,y] of [['TornSkirt',614,616],['ReboundCut',618,622],['LaunchVein',554,612],['JetThrough',628,636],['BoreCrescent',630,636]]) {
 const frames=visual[key]?.filter(t=>t>=x+1000&&t<=y+1000)
 assert(frames&&frames.length,key)
 console.log('PASS',key,Math.min(...frames)-1000,Math.max(...frames)-1000)
}
for(const t of [550,584,614]){
  const v=cur.data.match(new RegExp('^SUNSHAKE '+(t+1000)+' ([^ ]+) ([^ \\r\\n]+)','m'))
  const w=cur.data.match(new RegExp('^SUNSHAKE '+(t+1004)+' ([^ ]+) ([^ \\r\\n]+)','m'))
  assert(+v[1]* +w[1]+v[2]*w[2]<0,'reversal missing '+t)
  console.log('PASS rail contact and opposing kick',t,shake[t].toFixed(3),shake[t+4].toFixed(3))
}
const fraction=cur.trail[624]/old.trail[624]
// The first two release samples open faster. As velocity returns to cruise
// the ribbon converges on the original length before impact.
assert(Math.abs(cur.trail[618]-old.trail[618])<.001 && Math.abs(cur.trail[620]-old.trail[620])<.001)
assert(Math.abs(fraction-1)<.05&&cur.trail[624]<steps(cur,614).slice(1).reduce((a,b)=>a+b,0))
console.log('Fraction of V203 continuous ribbon',fraction.toFixed(3))
for (const key of ['WallPeel','WickStream','CometEdge','WakeShard','StarTine']) assert(visual[key]?.length>0,key)
const exit=last.filter(v=>v[0]>=614)
assert(exit[0][2]*4<exit[2][2] && exit[2][3]>1.75 && exit.at(-1)[3]<1.35 && exit.at(-1)[3]>exit[0][3])
console.log("PASS two compressed samples, launch, velocity peak, recovery and pitch returns to cruise")
const localHead=(v,t)=>v.body[t].map((q,i)=>q-v.roots[t/2][i+1])
const diff=t=>Math.hypot(...localHead(cur,t).map((q,i)=>q-localHead(old,t)[i]))
for(const t of [626,628,630,632,634,638,644,650])console.log('Local head delta vs V203',t,diff(t).toFixed(4))
assert([626,628,630,632,634,638,644,650].every(t=>diff(t)<.005))
console.log('PASS victim motion matches V203 through recovery')
const views=cur.data.split(/\r?\n/).filter(l=>l.startsWith('SOLAR view '))
assert.equal(views.length,3)
console.log(views.join('\n'))

const pyre=[...cur.data.matchAll(/^PYRE (\d+) ([\d.]+) ([\d.]+) ([^ \r\n]+), ([^ \r\n]+), ([^ \r\n]+) (\d+)/gm)].map(m=>m.slice(1).map(Number))
assert.equal(pyre.length,66)
for(const [j,row] of pyre.entries()){
  const [frame,t,fade,x,y,z,n]=row
  assert.equal(j,frame)
  assert.equal(roof[j+4000]||0,n)
  assert(Math.abs(t-j/30)<.0001 && x===1 && y===0 && z===0)
  if(frame<=43)assert.equal(fade,0)
  else if(frame>=50)assert.equal(fade,1)
  else assert(fade>pyre[j-1][2] && fade<1)
  if(frame>=60)assert.equal(n,0)
}
for(const k of ['SearingCoil','FadingRay','HotSeam']){
 const stamps=visual[k].filter(t=>t>1530&&t<1626)
 assert(stamps.length>0,k)
 console.log('PASS',k,'in',new Set(stamps).size,'samples of the three-bank path')
}
const tongue=[...cur.data.matchAll(/^SUNPOSE (6\d\d\d) Hearth(\d) (.+)$/gm)]
const flameAt=t=>tongue.filter(e=>+e[1]===6000+t).map(e=>e[3].replace(/,/g,'').split(/\s+/).map(Number))
for (const t of [40,43,46,49,52,56]) {
 const fire=flameAt(t)
 assert.equal(fire.length,6)
 assert(fire.every(v=>v.every(Number.isFinite)&&v.slice(0,3).every(x=>x>0)&&v[15]>0&&v[15]<1))
}
const height=t=>Math.max(...flameAt(t).map(v=>v[1]))
assert(height(46)<height(49)&&height(49)>height(52))
assert(tongue.every(e=>+e[1]<6060))
assert(tint[2043]?.[3]>.46 && tint[2043][0]>tint[2043][1] && !tint[2051])
assert(visual.CinderRift.includes(4052))
console.log('PASS six curled surfaces, heat tint, fold and burst, ground trace, cleanup',height(46),height(49),height(52))
for(const k of ['FlameHem','FlameBelly','SunHeart','Kindle']){
 for(const f of [1248,1528,4043,4053])assert(visual[k].includes(f),k+" at "+f)
}
for(const k of ['SunThread','PyreCoals','FlameHem','PyreCurl','ScorchedEarth','CharShard']){
 assert(visual[k].includes(4043)&&!visual[k].includes(4065),k+' cleanup')
}
assert(visual.SolarFlash.includes(4053)&&visual.CharShard.includes(4060))
assert(!visual.FlameBelly.includes(1530))
for(const mode of [1,2])assert(cur.data.includes('SOLAR engulf '+mode+' 66 frames, held victim, fade and ash'))
console.log('PASS held fire on both casts, 66 frames per finale, victim hidden inside flames, ash and pool cleanup')
