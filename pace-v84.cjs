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
async function sample({defs, runs, slot, level, live}) {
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
        if (i-1)%3==${slot} then
          for j,b in ipairs(C.order) do
            for run=1,${runs} do
              local seed=840000+i*10000+j*1000+run
              for carry=0,1 do
                math.randomseed(seed)
                local theta=math.random()*math.pi*2-math.pi
                local opening={C.plants[a].life*(carry==1 and .5 or 1),C.plants[b].life}
                local choices,headings={a,b},{theta,math.pi-.23}
                local s
                if ${live} then
                  s=C.startDuel(choices,headings,opening)
                  for seat,p in ipairs(s.balls) do
                    assert(p.maxHP==C.roundHP(C.plants[p.kind].life*C.duelScale(choices)))
                    assert(p.hp==p.initialHP and p.hp==p.maxHP*(seat==1 and carry==1 and .5 or 1))
                  end
                else
                  s=C.new(choices,headings)
                  for seat,p in ipairs(s.balls) do p.hp=opening[seat] p.initialHP=p.hp end
                end
                for k=1,60*C.limit+2 do
                  for seat=1,2 do bot.act(s,seat,${level}) end
                  C.step(s,1/60)
                  if s.result then break end
                end
                assert(s.result)
                lines[#lines+1]=string.format("%s,%s,%d,%d,%.4f,%s,%d",a,b,seed,carry,s.time,tostring(s.result),s.timeout and 1 or 0)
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
function stats(rows) {
  const t=rows.map(r=>r.seconds).sort((a,b)=>a-b)
  const n=t.length
  return [n, fixed(t.reduce((a,b)=>a+b,0)/n),fixed(quantile(t,.1)),fixed(quantile(t,.5)),fixed(quantile(t,.9)),
    t.filter(v=>v<10).length,t.filter(v=>v<15).length,t.filter(v=>v>=35 && v<=45).length, rows.filter(r=>r.timeout).length].join(',')
}
async function main() {
  const runs=Number(process.argv[2] || 20)
  const level=Number(process.argv[3] || 3)
  assert.ok(runs>0 && runs<1000 && Number.isInteger(runs))
  assert.ok(Number.isInteger(level) && level>=1 && level<=5)
  const base=source(read('PlantDuel-Highlands-V83.rbxlx'))
  const current=source(read('PlantDuel-Highlands-V84.rbxlx'))
  assert.ok(current.replaceAll('\r','')===source().replaceAll('\r',''), 'Rebuild V84 before benchmarking')
  const groups=[['V83',base,false],['V84',current,true]]
  const summary=['version,opening,group,duels,meanSeconds,p10,medianSeconds,p90,under10,under15,within35to45,timeout']
  const lines=['version,player,opponent,seed,carry,seconds,result,timeout']
  console.log(summary[0])
  for (const [label,defs,live] of groups) {
    const batches=await Promise.all([0,1,2].map(slot=>new Promise((resolve,reject)=>{
      new Worker(__filename,{workerData:{defs,runs,slot,level,live}}).once('message',resolve).once('error',reject)
    })))
    const rows=batches.flat().map(line=>{
      lines.push(label+','+line)
      const [a,b,seed,carry,t,result,to]=line.split(',')
      return {a,b,seed,carry:Number(carry),seconds:Number(t),result,timeout:Number(to)}
    })
    assert.equal(rows.length,runs*72)
    for (let carry of [0,1]) {
      const set=rows.filter(r=>r.carry===carry)
      const groups=[['all',set],['noNut',set.filter(r=>r.a!=='Nut' && r.b!=='Nut')],
        ['oneNut',set.filter(r=>(r.a==='Nut')!==(r.b==='Nut'))],
        ['nutMirror',set.filter(r=>r.a==='Nut' && r.b==='Nut')]]
      for(const [group,list] of groups) {
        const line=label+','+(carry?'half':'full')+','+group+','+stats(list)
        summary.push(line)
        console.log(line)
      }
    }
  }
  {
    const name='V84-pace-L'+level
    fs.writeFileSync(name+'.csv',lines.join('\n')+'\n')
    fs.writeFileSync(name+'-summary.csv',summary.join('\n')+'\n')
  }
}
if (isMainThread) main().catch(err=>{console.error(err);process.exitCode=1})
else sample(workerData).then(rows=>parentPort.postMessage(rows))
