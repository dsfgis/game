// Review the actual mesh groups, sizes and local joint transforms from the Studio exercise.
const fs=require('node:fs')
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const grid=require('./render-frost-v188.cjs')(3,3,400)
const source=file=>fs.readFileSync(file,'utf8')
const night=process.env.WINTER_FORM==='2'
const suffix=night?'Night':'Dawn'
const poses={}
const shots={}, arcs={}, roots={}, fog={}
for(const row of source(process.env.FROST_CAPTURE||(night?'studio-frost-ready-Night.v188.log':'studio-frost-ready-Dawn.v188.log')).split(/\r?\n/)){
    const hit=row.match(/^FROST(?:POSE|SHOT|ARC|ROOT|FOG)\s+(\d+)\s+(\w+)\s+(.+)$/)
    if(!hit) continue
    const a=hit[3].trim().split(/[,\s]+/).map(Number)
    if(row.startsWith('FROSTFOG')){
        if(a.length!==10||!a.every(Number.isFinite))throw Error(row)
        ;(fog[hit[1]]??=[]).push([...a,Number(hit[2])>100])
        continue
    }
    if(row.startsWith('FROSTROOT')){
        if(a.length!==3||!a.every(Number.isFinite))throw Error(row)
        ;(roots[hit[1]]??={})[hit[2]]=a
        continue
    }
    if(row.startsWith('FROSTARC')){
        if(a.length!==16||!a.every(Number.isFinite))throw Error(row)
        ;(arcs[hit[1]]??=[]).push({name:hit[2],a})
        continue
    }
    if(row.startsWith('FROSTSHOT')){
        if(a.length!==19||!a.every(Number.isFinite))throw Error(row)
        const [shape,name]=hit[2].split('_')
        ;(shots[hit[1]]??=[]).push({name,shape,a})
        continue
    }
    if(a.length!==16||!a.every(Number.isFinite)) throw Error(row)
    ;(poses[hit[1]]??={})[hit[2]]=a
}
const axes=[0,1,2]
// Reproduce the court finish and leaf tints before applying the review lights.
const swatches=new WeakMap()
function shade(mesh,low,high) {
    if(!mesh.court)return null
    if(swatches.has(mesh))return swatches.get(mesh)
    const face=mesh.facePaint, base=face?1.24:low[1],span=face?2.26:Math.max(.01,high[1]-low[1])
    const tint=mesh.tint||[255,255,255]
    function smooth(f){const d=Math.max(0,Math.min(1,f));return d*d*(3-2*d)}
    const colors=mesh.points.map(p=>{
        const c=p[3],h=(p[1]-base)/span
        let r=c>>16,g=(c>>8)&255,b=c&255
        const k=Math.min(1,Math.max(r,g)/86,(255-Math.max(r,g))/44)
        const shadow=smooth((.52-h)/.37)*k,sun=smooth((h-.54)/.39)*k
        const rgb=[r*(1-.115*shadow)+sun*(249-r)*.111,g*(1-.051*shadow)+sun*(238-g)*.069,b+(90-b)*.153*shadow+sun*(104-b)*.043]
        return rgb.reduce((val,v,i)=>val*256+Math.round(Math.round(v)*tint[i]/255),0)
    })
    swatches.set(mesh,colors)
    return colors
}
function transform(mesh,a){
    const low=axes.map(i=>Math.min(...mesh.points.map(v=>v[i])))
    const high=axes.map(i=>Math.max(...mesh.points.map(v=>v[i])))
    const sc=axes.map(i=>a[i]/(high[i]-low[i]))
    const rot=(v,i)=>v[0]*a[6+i*3]+v[1]*a[7+i*3]+v[2]*a[8+i*3]
    const color=shade(mesh,low,high)
    const v=mesh.points.map((v,j)=>{
        const q=axes.map(i=>(v[i]-(high[i]+low[i])/2)*sc[i])
        const n=axes.map(i=>v[4+i]/sc[i])
        const len=Math.hypot(...n)
        return [...axes.map(i=>rot(q,i)+a[3+i]),color?color[j]:v[3],...axes.map(i=>rot(n,i)/len)]
    })
    return {v,f:mesh.faces.map(row=>row.map(n=>n-1)),veil:mesh.opacity}
}
async function capture(){
    const lua=await new LuaFactory().createEngine()
    const data=await lua.doString('function dofile()\n'+source('src/PlantShape.luau')+
       '\nend\nlocal function skin()\n'+source('src/GardenSkin.luau')+'\nend\nlocal s=skin() local surfaces=s.frostFX() for _,b in ipairs(s.frostFX(true)) do table.insert(surfaces,b) end for _,v in ipairs({false,true}) do for _,b in ipairs(s.winterFX(v)) do table.insert(surfaces,b) end end return {groups=s.build("Frost",true,'+(night?2:1)+'),twin=s.build("Frost",true,'+(night?1:2)+'),surfaces=surfaces}')
    lua.global.close()
    return {twin:data.twin,groups:data.groups,optics:Object.fromEntries(data.surfaces.map(m=>[m.name,m])),poses,shots,arcs,roots,fog,transform}
}
module.exports=capture
capture.transform=transform
capture.poses=({groups})=>{
    for(const [col,frame] of [48,18,28].entries()){
        const p=poses[frame]
        const parts=groups.filter(g=>p[g.name]).map(g=>({...transform(g,p[g.name]),alpha:p[g.name][15]}))
        if(!p.FrostCalyx||!p.FrostLeaves||!p.MintStem||!(p.IcePod||p.IceCheeks||p.IceBreath||p.IceFull||p.IceRoundFace||p.IceFill||p.IceBreathe)||!(p.IceBell||p.IcePurse||p.IceTight||p.IceClosed||p.IceSeal||p.IceSoft||p.IceRound||p.IceBurst||p.IceDraw||p.IceCurl||p.IceGather||p.IceOpen||p.IceFold)||!p.IcePrism3||!(p.GlacierEyeR||p.IceLidR)||!(p.GlacierEyes||p.IceLids))throw Error('missing Studio pose')
        const view={center:[-.149,2.213,0],span:5.914}
        grid.preview({parts},col,'cast',{...view,eye:[.537,.3,1]})
        grid.preview({parts},col+3,'court',view)
        const still=poses[48]
        const ring=groups.filter(g=>still[g.name]).map(g=>({...transform(g,still[g.name]),alpha:still[g.name][15]}))
        grid.preview({parts:ring},col+6,'back',{...view,eye:[[-1,.047,-.368],[-.944,.597,.57],[0,1,.084]][col]})
    }
    grid.png(`Frost-Poses-${suffix}-V188.png`)
}
if(require.main===module)capture().then(capture.poses).catch(e=>{console.error(e);process.exitCode=1})
