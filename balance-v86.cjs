// Repeat both shipped versions with the same AI, seeds, headings and opening fractions.
// Requires the Wasmoon dependency already used by run-v74.cjs.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const {LuaFactory} = require('./.v74-tools/node_modules/wasmoon')
const {Worker, workerData, parentPort, isMainThread} = require('node:worker_threads')
const read = path => fs.readFileSync(path,'utf8').replace(/^\uFEFF/,'')
const modules = ['Harvest','Combat','GardenBot']
function fromPlace(xml, name) {
  const tag = '<string name="Name">'+name+'</string>'
  const start = xml.indexOf(tag)
  assert.ok(start >= 0)
  const raw = xml.slice(start, xml.indexOf('</Properties>',start)).match(/<ProtectedString name="Source">([\s\S]*?)<\/ProtectedString>/)
  assert.ok(raw,name)
  return raw[1].replaceAll('&lt;','<').replaceAll('&gt;','>').replaceAll('&quot;','"').replaceAll('&apos;',"'").replaceAll('&amp;','&')
}
function source(xml) {
  return modules.map(name => {
    const path='src/'+name+'.luau'
    return '["'+path+'"]=[====['+(xml ? fromPlace(xml,name) : read(path))+']====]'
  }).join(',')
}
async function sample({defs, runs, slot, level, carries}) {
  const lua=await new LuaFactory().createEngine()
  try {
    const raw=await lua.doString(`
      math.atan2=math.atan
      local modules={${defs}}
      local function read(k) return assert(load(modules[k],k))() end
      dofile=read
      local C=read("src/Combat.luau")
      local bot=read("src/GardenBot.luau")(C)
      local lines={}
      for i,a in ipairs(C.order) do
        for j,b in ipairs(C.order) do
          if (a=="Husk" or b=="Husk") and ((i+j)%3==${slot}) then
            for run=1,${runs} do
              local seed=840000+i*10000+j*1000+run
              for carry=0,${carries} do
                math.randomseed(seed)
                local theta=math.random()*math.pi*2-math.pi
                local opening={C.plants[a].life*(carry==1 and .5 or 1),C.plants[b].life}
                local choices,headings={a,b},{theta,math.pi-.23}
                local s=C.startDuel(choices,headings,opening)
                local flying,wall,damage,last=0,0,0,0
                for k=1,60*C.limit+2 do
                  for seat=1,2 do bot.act(s,seat,${level}) end
                  C.step(s,1/60)
                  if last~=s.eventId then
                    for n=#s.events,1,-1 do
                      local e=s.events[n]
                      if e.id<=last then break end
                      if e.fx=="Shard" then
                        if e.pinned then wall=wall+1 else flying=flying+1 end
                        damage=damage+e.amount
                      end
                    end
                    last=s.eventId
                  end
                  if s.result then break end
                end
                assert(s.result)
                lines[#lines+1]=string.format("%s,%s,%d,%d,%.4f,%s,%d,%d,%d,%.1f",a,b,seed,carry,s.time,tostring(s.result),s.timeout and 1 or 0,flying,wall,damage)
              end
            end
          end
        end
      end
      return table.concat(lines,"\\n")
    `)
    return raw.split('\n')
  } finally {lua.global.close()}
}
const fixed = n => n.toFixed(2)
const quantile=(sorted,p) => sorted[Math.ceil(p*sorted.length)-1]
const won = r=>r.result===(r.a==='Husk'?'1':'2')
function stats(rows) {
  const t=rows.map(r=>r.seconds).sort((a,b)=>a-b)
  const n=t.length
  return [n, fixed(t.reduce((a,b)=>a+b,0)/n),fixed(quantile(t,.1)),fixed(quantile(t,.5)),fixed(quantile(t,.9)),
    t.filter(v=>v<10).length,t.filter(v=>v<15).length,t.filter(v=>v>=35 && v<=45).length, rows.filter(r=>r.timeout).length,
    rows.filter(won).length,fixed(100*rows.filter(won).length/n),rows.filter(r=>!['1','2'].includes(r.result)).length,
    ...['flight','wall','damage'].map(key=>fixed(rows.reduce((a,b)=>a+b[key],0)/n))].join(',')
}
async function main() {
  const runs=Number(process.argv[2] || 20)
  const level=Number(process.argv[3] || 3)
  assert.ok(runs>0 && runs<1000 && Number.isInteger(runs))
  assert.ok(Number.isInteger(level) && level>=1 && level<=5)
  const base=source(read('PlantDuel-Highlands-V85.rbxlx'))
  const trial=process.argv.includes('--trial')
  const current=trial ? source() : source(read('PlantDuel-Highlands-V86.rbxlx'))
  assert.equal(current.replaceAll('\r','')===source().replaceAll('\r',''),true,'Rebuild V86 before benchmarking')
  const groups=[['V85',base],['V86',current]]
  const carries=trial ? 0 : 1
  const summary=['version,opening,group,duels,meanSeconds,p10,medianSeconds,p90,under10,under15,within35to45,timeout,HuskWins,HuskWinRatePct,draws,avgFlightHits,avgWallHits,avgShardDamage']
  const lines=['version,player,opponent,seed,carry,seconds,result,timeout,flightHits,wallHits,shardDamage']
  console.log(summary[0])
  for (const [label,defs] of groups) {
    const batches=await Promise.all([0,1,2].map(slot=>new Promise((resolve,reject)=>{
      new Worker(__filename,{workerData:{defs,runs,slot,level,carries}}).once('message',resolve).once('error',reject)
    })))
    const rows=batches.flat().map(line=>{
      lines.push(label+','+line)
      const [a,b,seed,carry,t,result,to,f,w,d]=line.split(',')
      return {a,b,seed,carry:Number(carry),seconds:Number(t),result,timeout:Number(to),flight:Number(f),wall:Number(w),damage:Number(d)}
    })
    assert.equal(rows.length,runs*11*(carries+1))
    for (let carry=0;carry<=carries;carry++) {
      const set=rows.filter(r=>r.carry===carry)
      const others=set.filter(r=>r.a!==r.b)
      const groups=[['allOpponents',others],['noNut',others.filter(r=>r.a!=='Nut' && r.b!=='Nut')],
        ...['Pea','Double','Nut','Torch','Melon'].map(k=>[k,others.filter(r=>r.a===k || r.b===k)]),
        ['firstSeatMirror',set.filter(r=>r.a===r.b)]]
      for(const [group,list] of groups) {
        const line=label+','+(carry?'half':'full')+','+group+','+stats(list)
        summary.push(line)
        console.log(line)
      }
    }
  }
  if(!trial) {
    const name='V86-balance-L'+level
    fs.writeFileSync(name+'.csv',lines.join('\n')+'\n')
    fs.writeFileSync(name+'-summary.csv',summary.join('\n')+'\n')
  }
}
if (isMainThread) main().catch(err=>{console.error(err);process.exitCode=1})
else sample(workerData).then(rows=>parentPort.postMessage(rows))
