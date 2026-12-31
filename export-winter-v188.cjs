// Node deforms the exact GardenSkin geometry with Studio's live joint transforms.
const fs=require('fs')
const capture=require('./review-frost-v188.cjs')
const name=process.env.WINTER_FORM==='2'?'Night':'Dawn'
const assert=require('node:assert/strict')
capture().then(data=>{
  const frames=data.poses
  const rows=[]
  for(const m of data.groups){
    const pose=frames[48][m.name]
    if(!pose || pose[15]>.9)continue
    const g=data.transform(m,pose)
    assert(g.v.every(v=>v.every(Number.isFinite))&&g.f.length<10000,m.name)
    rows.push({name:m.name,joint:m.joint,vertices:g.v.map(v=>v.slice(0,7).map(x=>Math.round(x*1e6)*1e-6)),tris:g.f})
  }
  for(const k of ['WinterSilver','WinterPlumes','WinterMantle','WinterPinions','IcePod','FrostLeaves'])assert(rows.find(m=>m.name===k),k)
  const total=rows.reduce((n,m)=>n+m.tris.length,0)
  console.log(name,rows.length,'rig meshes',total,'triangles')
  fs.writeFileSync('V188-review/'+name+'.json',JSON.stringify(rows))
  capture.poses(data)
}).catch(e=>{console.error(e);process.exitCode=1})
