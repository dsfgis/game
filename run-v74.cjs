// npm install --prefix ./.v74-tools wasmoon@1.16.0
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const { Worker, isMainThread, workerData, parentPort } = require('node:worker_threads')
const fs=require('node:fs')
const read=p=>fs.readFileSync(p,'utf8').replace(/^\uFEFF/,'')
async function run(i,n) {
  const lua=await new LuaFactory().createEngine()
  try {
    const paths=['Combat','Harvest','GardenBot','SunLeague'].map(k=>'src/'+k+'.luau')
    const defs=paths.map(p=>'["'+p+'"]=[====['+read(p)+']====]').join(',')
    const script='local files={'+defs+'}\nfunction dofile(k) return assert(load(files[k],k))() end\nrow='+i+' sampleCount='+n+'\n'+read('balance-v74.lua')
    return await lua.doString(script)
  } finally { lua.global.close() }
}
if (!isMainThread) run(...workerData).then(x=>parentPort.postMessage(x))
else (async()=>{
  const n=Number(process.argv[2]||1)
  const rows=[], start=Date.now()
  let i=0
  async function consume(){
    while(i<12){
      const r=++i
      rows[r-1]=await new Promise((resolve,reject)=>{
        new Worker(__filename,{workerData:[r,n]}).once('error',reject).once('message',resolve)
      })
      console.log(r,Math.round((Date.now()-start)/1000),'seconds')
    }
  }
  await Promise.all(Array.from({length:4},consume))
  fs.writeFileSync('V74-balance-'+n+'.csv','player,opponent,played,wins,draws,timeouts,seconds\n'+rows.join('\n')+'\n')
})().catch(e=>{console.error(e);process.exitCode=1})
