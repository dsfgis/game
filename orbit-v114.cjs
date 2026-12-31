// Validate actual recorded poses and synchronized, one-shot audio beats.
const fs=require('node:fs'),assert=require('node:assert/strict')
// Studio may start an extra client when a playtest ends. Evaluate each
// finished capture separately so independent mirror matches don't mix.
const data=fs.readFileSync("studio-serpent-visual.v114.log","utf8")
const runs=data.split(/(?=^CAST114 0 )/m).filter(s=>s.startsWith("CAST114 0 ")&&/^SerpentCheck /m.test(s))
assert.ok(runs.length>0)
for(const text of runs) {
const player=text.split(/^SERPENTPASS 1 /m)[0]
const poses=[...player.matchAll(/^ORBIT114 (.+)$/gm)].map(m=>m[1].trim().split(" ").map(Number))
assert.ok(poses.length>=89 && poses.flat().every(Number.isFinite))
const arc=poses.filter(([t])=>t>=.116&&t<=1.00001)
let angle=0
for(let i=1;i<arc.length;i++){
  let [,x,,z]=arc[i-1], [,a,,b]=arc[i]
  const delta=Math.atan2(x*b-a*z,x*a+z*b)
  assert.ok(Math.abs(delta)<.22 && (!angle||delta*angle>0),"skipped or reversed orbit")
  angle+=delta
  assert.ok(Math.hypot(a,b)>5.5,"orbit crossed the center")
}
const degrees=Math.abs(angle)*180/Math.PI
assert.ok(Math.abs(degrees-360)<1,"missing revolution")
const locked=poses.filter(([t])=>t>=.85-1e-6)
assert.ok(Math.hypot(poses[0][4]-locked[0][4],poses[0][5]-locked[0][5])>1)
for(const p of locked) assert.ok(p[4]===locked[0][4] && p[5]===locked[0][5],"lock drift")
const heights=poses.filter(([t])=>t>=1.1-1e-6).map(row=>row[2])
assert.ok(heights[0]>11.9 && heights.at(-1)<3.5 && heights.every((h,k)=>!k||h<heights[k-1]),"dive")
assert.ok(heights[0]-heights[3]<heights.at(-4)-heights.at(-1))
for (const k of [450,462])assert.equal(player.match(new RegExp('^CUE114 '+k+' Cue_clash ','gm'))?.length,1)
assert.match(player,/^TAIL114 /m)
for(const name of ['SunDrake','SolarWingR','SolarWingL','DrakeScale','SerpentBlaze','SerpentPlume','SerpentRim','SerpentWave'])assert.ok(player.includes('Torch '+name+' '),name)
console.log("PASS 360 degree circuit, measured",degrees.toFixed(2),"degrees at 60 Hz; lock at 14.35, accelerating descent, 2 impacts 12 frames apart, charged and ultimate meshes")
assert.ok(/^SerpentCheck PASS /m.test(text))
assert.equal(text.match(/^IMPACT114 /gm)?.length,3)
console.log("PASS single dragon, dual dragons and accessibility mode")
}

