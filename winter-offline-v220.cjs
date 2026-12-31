// Use the V218 test court, not its prior comparison or results.
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const fs=require('node:fs'), assert=require('node:assert/strict')
const root='work/Frost220/'
const read=f=>fs.readFileSync(f,'utf8').replace(/\r\n/g,'\n')
const fixture=read('winter-geometry-v218.spec.lua')
const at=fixture.indexOf('-- Comparison uses the saved V211')
assert(at>0)
async function run(){
 const lua=await new LuaFactory().createEngine()
 const dir=root+'offline/'
 fs.mkdirSync(dir,{recursive:true})
 for(const version of ['206','219'])for(const key of ['GardenSkin','FrostFX']){
    const src=read(root+'v'+version+'/'+key+'.luau')
    lua.global.set('raw'+version+key,src)
 }
 const files={};let actors=[]
 for(const line of fs.readFileSync('work/Frost211/shipped/lake.log','utf8').split(/\r?\n/)){
    if(!line.startsWith('FROSTPOSE 1 0 2 '))continue
    const q=line.split(/\s+/)
    actors.push('{"'+q[4]+'",'+q.slice(6).map(x=>x/1000).join(',')+'}')
 }
 lua.global.set("oldPea",'return {'+actors.join(',')+'}')
 lua.global.set("readSource",path=>{
    if(!/^src\/[A-Za-z0-9.]+\.luau$/.test(path))throw Error(path)
    const root=/^src\/(FrostFX|GardenSkin)\./.test(path)?"release/":"baseline/"
    let code=fs.readFileSync("work/Frost220/"+root+path,"utf8").replace(/\r\n/g,'\n')
    // Two private handles for a renderer without Roblox's scene tree.
    if(path==='src/GardenCast.luau')code=code.replace('task.defer(prepare)\nreturn Cast','Cast.rigs=rigs\nreturn Cast')
    if(path==='src/FrostFX.luau')code=code.replace('return FX\nend','FX.tools,FX.rite=paletteTools,winterRite\nreturn FX\nend')
    return code
 })
 lua.global.set("emit",(id,str)=>{
    if(!files[id])files[id]=fs.openSync(dir+id+'.poses','w')
    fs.writeSync(files[id],str+'\n')
 })
 lua.global.set('report',s=>console.log(s))
 try{
   const orb='local function orb(s,k,pos,r,col,alpha) dot(s,k,F(pos),V(r,r,r),col,alpha) end\n'
   const suite=(fixture.slice(0,at).replace('local FX=require("FrostFX")',orb+'local FX=require("FrostFX")')+read('winter-geometry-v220.spec.lua')).replaceAll(',point,dot,dot,',',point,dot,orb,')
   await lua.doString(suite)
 }finally{
   for(const fd of Object.values(files))fs.closeSync(fd)
   lua.global.close()
 }
}
run().catch(e=>{console.error(e.message.slice(0,900));process.exitCode=1})
