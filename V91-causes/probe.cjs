// Offline analysis. All probes operate in isolated Lua VMs on the packaged V91 code.
const fs=require("node:fs"),path=require("node:path"),crypto=require("node:crypto")
const assert=require("node:assert/strict")
const {isMainThread,Worker,parentPort,workerData}=require("node:worker_threads")
const {LuaFactory}=require("../.v74-tools/node_modules/wasmoon")
const here=(...f)=>path.join(__dirname,...f)
function getSource(){
  const release=fs.readFileSync(here("..","PlantDuel-Highlands-V91.rbxlx"))
  assert.equal(crypto.createHash("sha256").update(release).digest("hex"),"de085bd675610b4b4d04e485bc6df1a36d598f68bcb9117cf8936b29e848b7d6")
  const xml=release.toString("utf8")
  return Object.fromEntries(["Combat","Harvest","GardenBot"].map(n=>{
    const i=xml.indexOf('<string name="Name">'+n+'</string>')
    assert(i>0)
    const src=xml.slice(i,xml.indexOf("</Properties>",i)).match(/<ProtectedString name="Source">([\s\S]*?)<\/ProtectedString>/)[1]
      .replaceAll("&lt;","<").replaceAll("&gt;",">").replaceAll("&quot;",'"').replaceAll("&apos;","'").replaceAll("&amp;","&")
    assert(!src.includes("]====]"))
    return [n,src]
  }))
}
function start(modules,setup){
  const text=Object.entries(modules).map(([n,m])=>'["src/'+n+'.luau"]=[====['+m+']====]').join(',')
  return 'math.atan2=math.atan;local m={'+text+'};function dofile(k) return assert(load(m[k],k))() end;C=dofile("src/Combat.luau");bot=dofile("src/GardenBot.luau")(C);'+setup+'\n'+fs.readFileSync(here('observe.lua'),'utf8')
}
async function worker(){
  const lua=await new LuaFactory().createEngine()
  try{
    let prev
    const blocks=['local pieces={}']
    for(const job of workerData){
      const {mode,level,a,b,base,n}=job
      if(mode!==prev){
        const src=getSource()
        const setup=mode==='base'?'':require('./variants.cjs').configure(mode,src)
        blocks.push('do adjust=nil\n'+start(src,setup)+'\nend')
        prev=mode
      }
      blocks.push('pieces[#pieces+1]=run('+[level,'"'+a+'"','"'+b+'"',base,n].join(',')+')')
    }
    blocks.push('return table.concat(pieces,"~")')
    const output=await lua.doString(blocks.join('\n'))
    const parts=output.split('~')
    assert.equal(parts.length,workerData.length)
    for(const [j,job] of workerData.entries()){
      const [lines,...stats]=parts[j].split('|')
      parentPort.postMessage({job,lines:lines.split('\n'),stats:stats.map(JSON.parse)})
    }
  }finally{lua.global.close()}
}
async function simulate(){
  const variant=process.argv[2]||'base'
  const groups=[],reference=new Map(),summary={},hashes={}
  const id=(l,a,b)=>[l,a,b].join("/")
  for(const l of [3,5]){
    for(const scope of ['active','reserve']){
      const rows=fs.readFileSync(here('..','V91-matchups',scope+'-L'+l+'.csv'),'utf8').trim().split(/\r?\n/).slice(1)
      for(const row of rows){
        const [,a,b,seed,,t,r,to,,,x,y]=row.split(',')
        const key=id(l,a,b)
        if(!reference.has(key))reference.set(key,{a,b,level:l,base:+seed-1,expected:[],scope})
        const ref=reference.get(key)
        assert.equal(+seed,ref.base+ref.expected.length+1)
        ref.expected.push([r,to,t,x,y].join(','))
      }
    }
  }
  const formal=k=>['Pea','Double','Nut','Torch','Melon','Husk'].includes(k)
  const subset=g=>g.scope==='active'?'active'+g.level:g.level===5&&(formal(g.a)||formal(g.b))?'hidden5':'omit'
  const variants=['base','active3','active5','hidden5'].includes(variant)?{base:g=>variant==='base'?subset(g)!=='omit':subset(g)===variant}:require('./variants.cjs').sets[variant]
  for(const [mode,include] of Object.entries(variants)){
    for(const g of reference.values())if(include(g)){
      const {a,b,level,base,expected}=g
      for(let j=0;j<expected.length;j+=50)groups.push({mode,a,b,level,base:base+j,n:Math.min(50,expected.length-j)})
    }
  }
  const issued=Date.now(),width=7
  console.log(variant,groups.length,'batches')
  let duels=0,exact=0
  const result=[]
  await Promise.all(Array.from({length:width},(_,slot)=>new Promise((ok,fail)=>{
    const w=new Worker(__filename,{workerData:groups.filter((_,j)=>j%width===slot)})
    w.on('message',data=>result.push(data))
    w.on('error',fail);w.on('exit',code=>{console.log(variant,slot,result.length,'batches complete');code?fail(new Error('worker '+code)):ok()})
  })))
  assert.equal(groups.length,result.length)
  for(const {job,lines,stats} of result){
    const {a,b,base,level,mode,n}=job
    const ref=reference.get(id(level,a,b))
    assert.equal(lines.length,n)
    for(let j=0;j<n;j++){
      const orig=ref.expected[base-ref.base+j]
      if(mode==='base')assert.equal(lines[j],orig)
      duels++
      if(orig===lines[j])exact++
      const hash=hashes[mode]??={n:0,identical:0}
      hash.n++;if(orig===lines[j])hash.identical++
    }
    for(const [i,r] of stats.entries()){
      const name=[mode,level,i===0?a:b,i===0?b:a].join('/')
      const t=summary[name]??={}
      for(const [k,v] of Object.entries(r))t[k]=(t[k]||0)+v
    }
  }
  const file={duels,exact,hashes,stats:Object.fromEntries(Object.entries(summary).sort(([a],[b])=>a.localeCompare(b)))}
  fs.writeFileSync(here(variant+'.json'),JSON.stringify(file,null,2))
  console.log(variant,duels,'duels;',exact,'identical to V91, elapsed',(Date.now()-issued)/1000,'s',hashes)
}
;(isMainThread?simulate():worker()).catch(e=>{console.error(e);process.exitCode=1})
