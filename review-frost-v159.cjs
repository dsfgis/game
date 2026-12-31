// Review the actual mesh groups, sizes and local joint transforms from the Studio exercise.
const fs=require('node:fs')
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const grid=require('./render-v75.cjs')(3,2)
const source=file=>fs.readFileSync(file,'utf8')
const poses={}
const shots={}
for(const row of source('studio-frost.v159.log').split(/\r?\n/)){
    const hit=row.match(/^FROST(?:POSE|SHOT)\s+(\d+)\s+(\w+)\s+(.+)$/)
    if(!hit||+hit[1]>190) continue
    const a=hit[3].trim().split(/[,\s]+/).map(Number)
    if(row.startsWith('FROSTSHOT')){
        if(a.length!==19||!a.every(Number.isFinite))throw Error(row)
        ;(shots[hit[1]]??=[]).push({name:hit[2],a})
        continue
    }
    if(a.length!==15||!a.every(Number.isFinite)) throw Error(row)
    ;(poses[hit[1]]??={})[hit[2]]=a
}
const axes=[0,1,2]
function transform(mesh,a){
    const low=axes.map(i=>Math.min(...mesh.points.map(v=>v[i])))
    const high=axes.map(i=>Math.max(...mesh.points.map(v=>v[i])))
    const sc=axes.map(i=>a[i]/(high[i]-low[i]))
    const rot=(v,i)=>v[0]*a[6+i*3]+v[1]*a[7+i*3]+v[2]*a[8+i*3]
    const v=mesh.points.map(v=>{
        const q=axes.map(i=>(v[i]-(high[i]+low[i])/2)*sc[i])
        const n=axes.map(i=>v[4+i]/sc[i])
        const len=Math.hypot(...n)
        return [...axes.map(i=>rot(q,i)+a[3+i]),v[3],...axes.map(i=>rot(n,i)/len)]
    })
    return {v,f:mesh.faces.map(row=>row.map(n=>n-1))}
}
async function capture(){
    const lua=await new LuaFactory().createEngine()
    const groups=await lua.doString('function dofile()\n'+source('src/PlantShape.luau')+
       '\nend\nlocal function skin()\n'+source('src/GardenSkin.luau')+'\nend\nreturn skin().build("Frost",true)')
    lua.global.close()
    return {groups,poses,shots,transform}
}
module.exports=capture
if(require.main===module)(async()=>{
    const {groups}=await capture()
    for(const [col,frame] of [190,14,26].entries()){
        const p=poses[frame]
        const parts=groups.filter(g=>p[g.name]).map(g=>transform(g,p[g.name]))
        if(!p.FrostLeaves||!p.MintStem||!(p.IcePod||p.IceCheeks)||!p.IceBell||!p.FrostFan||!(p.GlacierEyes||p.IceLids))throw Error('missing Studio pose')
        const view={center:[-.095,1.94,0],span:4.93}
        grid.preview({parts},col,'cast',{...view,eye:[.598,.249,1]})
        grid.preview({parts},col+3,'court',view)
    }
    grid.png('Frost-V159.png')
})().catch(e=>{console.error(e);process.exitCode=1})
