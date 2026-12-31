// Deterministic timing check. Run in the project root with node balance-v157.cjs.
const fs = require('node:fs')
const { LuaFactory } = require('./.v74-tools/node_modules/wasmoon')
const { Worker, isMainThread, parentPort, workerData } = require('node:worker_threads')
const jobs = 3
function modules(version) {
  const place = fs.readFileSync('PlantDuel-Highlands-V'+version+'.rbxlx','utf8')
  const scripts = [...place.matchAll(/<Item class="ModuleScript">\s*<Properties>\s*<string name="Name">([^<]*)<\/string>\s*<ProtectedString name="Source">([\s\S]*?)<\/ProtectedString>/g)]
  return ['Combat','Harvest','Spiral','EmberSerpent','GardenBot'].map(name=>{
    const xml = scripts.find(m=>m[1]===name)[2]
    const src = xml.replaceAll('&lt;','<').replaceAll('&gt;','>').replaceAll('&apos;',"'").replaceAll('&quot;','"').replaceAll('&amp;','&')
    return '["src/'+name+'.luau"]=[====['+src+']====]'
  }).join(',')
}
async function run(id) {
  const engine = await new LuaFactory().createEngine()
  try {
    for (const version of [157,156]) {
      const rows=await engine.doString(`
math.atan2=math.atan
local defs={${modules(version)}}
function dofile(k) return assert(load(defs[k],k))() end
local C=dofile("src/Combat.luau")
local Bot=dofile("src/GardenBot.luau")(C)
local n,out=0,{}
for a,x in ipairs(C.order) do for b=a,#C.order do
    local y=C.order[b]
    if ${version}==157 or x=="Nut" or y=="Nut" then
        n=n+1
        if n%${jobs}==${id} then
            for _,lvl in ipairs({3,5}) do
                local count,elapsed,timeout,wins,losses=0,0,0,0,0
                for seed=1,16 do for side=1,2 do
                    math.randomseed(157000 + lvl*1000 + seed)
                    local pair=side==1 and {x,y} or {y,x}
                    local s=C.startDuel(pair,{(2*math.random()-1)*math.pi,math.pi-.23})
                    for tick=1,60*C.limit+1 do
                        Bot.act(s,1,lvl)
                        Bot.act(s,2,lvl)
                        C.step(s,1/60)
                        if s.result then break end
                    end
                    assert(s.result)
                    if s.timeout then timeout=timeout+1 end
                    if s.result==side then wins=wins+1 elseif s.result==3-side then losses=losses+1 end
                    count,elapsed=count+1,elapsed+s.time
                end end
                out[#out+1]=table.concat({${version},x,y,lvl,count,string.format("%.3f",elapsed),timeout,wins,losses,count-wins-losses},",")
            end
        end
    end
end end
return table.concat(out,"\\n")
`)
      parentPort.postMessage(rows)
    }
  } finally {engine.global.close()}
}
if (isMainThread) {
  console.log('version,left,right,level,games,totalSeconds,timeout,leftWins,rightWins,draw')
  for(let id=0;id<jobs;id++) new Worker(__filename,{workerData:id}).on('message',s=>console.log(s))
} else run(workerData).catch(err=>{throw err})
