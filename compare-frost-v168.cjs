// Compare identical local pose times and camera angles in the two shipped places.
const fs=require('node:fs')
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const grid=require('./render-frost-v162.cjs')(3,2,384)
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
// Lock both versions to the same Studio poses and lighting to isolate the palette.
function checkTone(before,after) {
    const assert=require('node:assert/strict')
    const updated=[]
    assert.equal(after.length,before.length)
    for(const [index,a] of before.entries()){
        const b=after[index]
        assert.equal(b.name,a.name)
        assert.equal(b.points.length,a.points.length)
        assert.deepEqual(b.faces,a.faces)
        const changes=[0,0,0]
        let n=0
        for(const [j,p] of a.points.entries()){
            const q=b.points[j]
            for(let axis=0;axis<p.length;axis++)if(axis!==3)assert.equal(p[axis],q[axis],a.name)
            if(p[3]===q[3])continue
            n++
            for(const [k,shift] of [16,8,0].entries()){
                const d=((q[3]>>shift)&255)-((p[3]>>shift)&255)
                assert(d>=0&&d<=11,'tone outside range '+a.name+' '+d)
                changes[k]+=d
            }
        }
        if(n){
            assert(a.botanical&&a.name.startsWith('Ice'),a.name)
            updated.push(a.name)
            if(['IcePod','IceBell'].includes(a.name))console.log(a.name,'mean RGB lift at changed vertices',changes.map(v=>(v/n).toFixed(2)))
        }
    }
    assert.equal(updated.length,20)
    console.log('PASS unchanged geometry, normals and topology. Only 7 head and 13 lip poses retinted.',updated.join(' '))
}
async function compare(){
    process.env.FROST_CAPTURE='studio-frost-review.v168.log'
    const {transform,poses}=await require('./review-frost-v167.cjs')()
    const models=[await rig(167),await rig(168)]
    checkTone(models[0],models[1])
    const eyes=[[.63,.23,1],[.88,.27,1],[0,.726,.69]]
    for(const [row,groups] of models.entries()){
        for(const [i,eye] of eyes.entries()){
            const frame=poses[[48,18,28][i]]
            const parts=groups.filter(g=>frame[g.name]).map(g=>({...transform(g,frame[g.name]),alpha:frame[g.name][15]}))
            if(parts.length<10)throw Error('incomplete capture')
            const pod=frame.IcePod||frame.IceCheeks
            const view=i===0?{span:3.72,center:[pod[3]+.35,pod[4],pod[5]]}:
                {span:i===2?5.36:5.42,center:[-.12,2.14,0]}
            grid.preview({parts},row*3+i,i===2?'court':'cast',{...view,eye})
        }
    }
    grid.png('Frost-V168-Compare.png')
}
compare().catch(e=>{console.error(e);process.exitCode=1})
