// Evaluate the four current game modules outside Studio. This never writes a Studio test result.
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const fs=require('fs')
const dir='work/Frost218/offline/'
fs.mkdirSync(dir,{recursive:true})
async function run(){
 const lua=await new LuaFactory().createEngine()
 lua.global.set('oldFlight',fs.readFileSync("work/Frost215/v211/FrostFX.luau","utf8"))
 lua.global.set("priorFlight",fs.readFileSync("work/Frost218/baseline/src/FrostFX.luau","utf8"))
 const files={};let actors=[]
 for(const line of fs.readFileSync('work/Frost211/shipped/lake.log','utf8').split(/\r?\n/)){
    if(!line.startsWith('FROSTPOSE 1 0 2 '))continue
    const q=line.split(/\s+/)
    actors.push('{"'+q[4]+'",'+q.slice(6).map(x=>x/1000).join(',')+'}')
 }
 lua.global.set("oldPea",'return {'+actors.join(',')+'}')
 lua.global.set("readSource",path=>{
    if(!/^src\/[A-Za-z0-9.]+\.luau$/.test(path))throw Error(path)
    const root=/^src\/(FrostFX|WinterLake)\./.test(path)?"release/":"baseline/"
    let code=fs.readFileSync("work/Frost218/"+root+path,"utf8").replace(/\r\n/g,'\n')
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
   await lua.doString(fs.readFileSync('winter-geometry-v218.spec.lua','utf8'))
 }finally{
   for(const fd of Object.values(files))fs.closeSync(fd)
   lua.global.close()
 }
}
run().catch(e=>{console.error(e);process.exitCode=1})
