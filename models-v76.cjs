// Export the actual joint meshes at rest. Local node translations keep each pivot usable.
const fs=require('node:fs'), assert=require('node:assert/strict')
const models=require('./.v76-tools/cast76.json')
const dir='Models-V76'
fs.mkdirSync(dir,{recursive:true})
function pad(bytes,value=0){return Buffer.concat([bytes,Buffer.alloc((-bytes.length)&3,value)])}
const u32=n=>{const b=Buffer.alloc(4);b.writeUInt32LE(n);return b}
function chunk(name,buf){return Buffer.concat([u32(buf.length),Buffer.from(name),buf])}
function linear(channel){
    const x=channel/255
    return x<=.04045 ? x/12.92 : Math.pow((x+.055)/1.055,2.4)
}
function build(m){
    const doc={asset:{version:'2.0',generator:'GardenSkin / V76'},scene:0,
        scenes:[{name:m.id,nodes:[]}],nodes:[], meshes:[], accessors:[],bufferViews:[],buffers:[],
        materials:[{name:'Painted satin',pbrMetallicRoughness:{roughnessFactor:.77,metallicFactor:0}}]}
    const chunks=[]
    let size=0,triangles=0
    function view(values,type,index=false,bounds={}){
        const a=index?new Uint16Array(values):new Float32Array(values)
        const bytes=Buffer.from(a.buffer)
        const id=doc.bufferViews.length
        doc.bufferViews.push({buffer:0,byteOffset:size,byteLength:bytes.length,target:index?34963:34962})
        doc.accessors.push({bufferView:id,componentType:index?5123:5126,count:values.length/(type==='SCALAR'?1:3),type,...bounds})
        chunks.push(pad(bytes))
        size+=chunks.at(-1).length
        return id
    }
    for (const {joint,name,v,f,open} of m.parts){
        if(joint==='flame'||joint==='butter')continue // active effects only
        assert.equal(open,0)
        assert.ok(v.length<65535)
        const mid=[0,1,2].map(i=>(Math.min(...v.map(p=>p[i]))+Math.max(...v.map(p=>p[i])))/2)
        const position=[],color=[],normal=[]
        for (const p of v) {
            for(let i=0;i<3;i++)position.push(Math.fround(p[i]-mid[i]))
            const d=Math.hypot(...p.slice(4))
            assert.ok(Math.abs(d-1)<.00002)
            normal.push(...p.slice(4).map(x=>x/d))
            color.push(...[p[3]>>16,p[3]>>8&255,p[3]&255].map(linear))
        }
        const limit=fun=>[0,1,2].map(i=>fun(...position.filter((_,k)=>k%3===i)))
        const attributes={POSITION:view(position,'VEC3',false,{min:limit(Math.min),max:limit(Math.max)}),
            NORMAL:view(normal,'VEC3'),COLOR_0:view(color,'VEC3')}
        const indices=view(f.flat(),'SCALAR',true)
        triangles+=f.length
        doc.scenes[0].nodes.push(doc.nodes.length)
        doc.nodes.push({name:joint,translation:mid,mesh:doc.meshes.length})
        doc.meshes.push({name,primitives:[{attributes,indices,material:0}]})
    }
    doc.buffers.push({byteLength:size})
    const json=chunk('JSON',pad(Buffer.from(JSON.stringify(doc)),32))
    const bin=chunk('BIN\0',Buffer.concat(chunks))
    const path=dir+'/'+m.id+'.glb'
    fs.writeFileSync(path,Buffer.concat([Buffer.from('glTF'),u32(2),u32(12+json.length+bin.length),json,bin]))
    // Read back the GLB and follow accessors independently.
    const bytes=fs.readFileSync(path)
    assert.equal(bytes.readUInt32LE(8),bytes.length)
    const end=20+bytes.readUInt32LE(12),j=JSON.parse(bytes.toString('utf8',20,end))
    assert.equal(bytes.length-end-8,j.buffers[0].byteLength)
    let count=0
    for(const mesh of j.meshes){
        const prim=mesh.primitives[0],a=j.accessors[prim.indices],v=j.bufferViews[a.bufferView]
        const n=j.accessors[prim.attributes.POSITION].count
        for(const id of Object.values(prim.attributes)){
            const k=j.accessors[id],b=j.bufferViews[k.bufferView]
            assert.equal(k.count,n)
            assert.equal(b.byteLength,n*12)
            assert.equal(b.byteOffset%4,0)
            assert.ok(b.byteOffset+b.byteLength<=j.buffers[0].byteLength)
        }
        for(let i=0;i<a.count;i++)assert.ok(bytes.readUint16LE(end+8+v.byteOffset+i*2)<n)
        count+=a.count/3
    }
    assert.equal(count,triangles)
    console.log('PASS',path,j.nodes.length,'nodes',triangles,'triangles')
}
assert.equal(models.length,1)
assert.equal(models[0].id,'Husk')
for(const m of models)build(m)
