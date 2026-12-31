// Compare identical local pose times and camera angles in the two shipped places.
const fs=require('node:fs')
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const grid=require('./render-frost-v162.cjs')(3,2,342)
function source(xml,name){
    const start=xml.indexOf('>'+name+'</string>')
    const s=xml.indexOf('<ProtectedString name="Source">',start)
    const end=xml.indexOf('</ProtectedString>',s)
    if(start<0||s<0||end<s)throw Error(name)
    return xml.slice(xml.indexOf('>',s)+1,end).replaceAll('&lt;','<').replaceAll('&gt;','>').replaceAll('&amp;','&')
}
async function rig(v){
    const xml=fs.readFileSync('PlantDuel-Highlands-V'+v+'.rbxlx','utf8')
    const vm=await new LuaFactory().createEngine()
    const groups=await vm.doString('function dofile()\n'+source(xml,'PlantShape')+
        '\nend\nlocal function skin()\n'+source(xml,'GardenSkin')+'\nend\nreturn skin().build("Frost",true)')
    vm.global.close()
    return groups
}
async function compare(){
    const {transform,poses}=await require('./review-frost-v165.cjs')()
    delete process.env.FROST_CAPTURE
    const old=await require('./review-frost-v164.cjs')()
    for(const row of [0,1]){
        const groups=await rig(164+row)
        const eyes=[[.373,.239,1],[.354,.315,1],[0,.726,.69]]
        for(const [i,eye] of eyes.entries()){
            const frame=(row?poses:old.poses)[[48,18,26][i]]
            const parts=groups.filter(g=>frame[g.name]).map(g=>({...transform(g,frame[g.name]),alpha:frame[g.name][15]}))
            if(parts.length<10)throw Error('incomplete capture')
            const view=i<2?{span:4.651,center:[-.315,3.137,0]}:{span:5.46,center:[.193,2.183,0]}
            grid.preview({parts},row*3+i,i===2?'court':'cast',{...view,eye})
        }
    }
    grid.png('Frost-V165-Compare.png')
}
compare().catch(e=>{console.error(e);process.exitCode=1})
