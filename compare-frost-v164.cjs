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
    const {transform,poses}=await require('./review-frost-v164.cjs')()
    delete process.env.FROST_CAPTURE
    const old=await require('./review-frost-v163.cjs')()
    for(const row of [0,1]){
        const groups=await rig(163+row)
        const frame=(row?poses:old.poses)[48]
        const parts=groups.filter(g=>frame[g.name]).map(g=>({...transform(g,frame[g.name]),
            alpha:row?frame[g.name][15]:g.name.startsWith('IcePrism')?.061:0}))
        if(parts.length<10)throw Error('incomplete capture')
        const view={span:5.89,center:[-.154,2.202,0]}
        const eyes=[[-1,.047,-.368],[-.86,.661,.597],[.324,.344,1]]
        for(const [i,eye] of eyes.entries()){
            grid.preview({parts},row*3+i,'cast',{...view,eye})
        }
    }
    grid.png('Frost-V164-Compare.png')
}
compare().catch(e=>{console.error(e);process.exitCode=1})
