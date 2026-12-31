// Pair both versions by opponent, seat, AI level and seed.
const fs=require('node:fs'), assert=require('node:assert/strict')
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const {placeSource}=require('./models-v88.cjs')
const {Worker,parentPort,workerData}=require('node:worker_threads')
const roster=['Pea','Double','Nut','Melon','Husk']
async function series({opponent,defs,base}){
  const lua=await new LuaFactory().createEngine()
  try{
    return await lua.doString(`
      math.atan2=math.atan
      local defs={${defs}}
      function dofile(k) return assert(load(defs[k],k))() end
      local C=dofile("src/Combat.luau")
      local Bot=dofile("src/GardenBot.luau")(C)
      local out={}
      for _,level in ipairs({3,5}) do
        for seat=1,2 do
          for seed=1,100 do
            local key=seed+${base}+1000*level
            math.randomseed(key)
            local other="${opponent}"
            local pair=seat==1 and {"Torch",other} or {other,"Torch"}
            local s=C.startDuel(pair,{math.random()*2*math.pi-math.pi,math.pi-.23})
            local fire,wall,last=0,0,0
            for i=1,60*C.limit+2 do
              Bot.act(s,1,level)
              Bot.act(s,2,level)
              C.step(s,1/60)
              for j=#s.events,1,-1 do
                local e=s.events[j]
                if e.id<=last then break end
                if e.kind=="hit" and e.seat==3-seat then
                  if e.fx=="DragonBurst" then wall=wall+e.amount end
                  if e.fx=="Scorch" then fire=fire+e.amount end
                end
              end
              last=s.eventId
              if s.result then break end
            end
            assert(s.result)
            out[#out+1]=table.concat({other,level,seat,key,s.result==seat and 1 or 0,
              type(s.result)=="number" and 0 or 1,string.format("%.3f",s.time),s.balls[seat].hp,
              s.balls[3-seat].hp,fire,wall},",")
          end
        end
      end
      return table.concat(out,"\\n")
    `)
  }finally{lua.global.close()}
}
function runSeries(workerData){
  return new Promise((resolve,reject)=>new Worker(__filename,{workerData}).on('message',resolve).on('error',reject))
}
// Hold AI, headings, ability rules and random seeds constant. These comparisons
// run entirely in separate Lua engines, with no edits to the playable places.
async function huskComparison(){
  const source=placeSource(96)
  const defs=['Combat','Harvest','GardenBot'].map(k=>'["src/'+k+'.luau"]=[====['+source(k)+']====]').join(',')
  const refs=['V96-dragon-duels.csv','V96-dragon-duels-2.csv'].flatMap(path=>
    fs.readFileSync(path,'utf8').trim().split(/\r?\n/).filter(r=>r.startsWith('96,Husk,')).map(r=>r.slice(3)))
  assert.equal(refs.length,800)
  const cases=[['shipped',defs],
    ['interval-0.8',defs.replace('330,.86,14,56','330,.8,14,56')],
    ['speed-174',defs.replace('start=12,speed=160','start=12,speed=174')],
    ['damage-13',defs.replace('330,.86,14,56','330,.86,13,56')]]
  assert.equal(new Set(cases.map(c=>c[1])).size,cases.length)
  const out=['variant,opponent,level,seat,seed,win,draw,seconds,TorchHP,enemyHP,trailDamage,blastDamage']
  for(const [name,config] of cases){
    const rows=(await Promise.all([90000,190000].map(base=>runSeries({opponent:'Husk',defs:config,base})))).flatMap(x=>x.split('\n'))
    assert.equal(rows.length,800)
    if(name==='shipped')assert.deepEqual(rows,refs)
    const wins=rows.filter((row,i)=>{
      assert.equal(row.split(',').slice(0,4).join(','),refs[i].split(',').slice(0,4).join(','))
      return row.split(',')[4]==='1'
    }).length
    console.log(name,wins,'/',rows.length,'wins',wins*100/rows.length+'%')
    out.push(...rows.map(row=>name+','+row))
  }
  fs.writeFileSync('V96-dragon-husk.csv',out.join('\n')+'\n')
}
async function main(){
  if(process.argv.includes('--husk'))return huskComparison()
  const rows=[]
  const base=process.argv.includes('--second')?190000:90000
  for(const v of [95,96]){
    const source=v===95?placeSource(95):name=>fs.readFileSync('src/'+name+'.luau','utf8')
    const defs=['Combat','Harvest','GardenBot'].map(k=>'["src/'+k+'.luau"]=[====['+source(k)+']====]').join(',')
    const pool=roster.slice()
    const sets={}
    async function run(){
      while(pool.length){
        const opponent=pool.shift()
        sets[opponent]=await runSeries({defs,opponent,base})
      }
    }
    await Promise.all([run(),run(),run()])
    const data=roster.flatMap(id=>sets[id].split('\n').map(row=>row.split(',')))
    assert.equal(data.length,2000)
    for(const name of [...roster,'All']){
      const set=data.filter(r=>name==='All'||r[0]===name)
      const mean=i=>set.reduce((a,r)=>a+Number(r[i]),0)/set.length
      console.log(v,name,set.length,'win%',(100*mean(4)).toFixed(2),'duration',mean(6).toFixed(2),'trail',mean(9).toFixed(2),'wall',mean(10).toFixed(2))
    }
    rows.push(...data.map(r=>v+','+r.join(',')))
  }
  fs.writeFileSync(base===90000?'V96-dragon-duels.csv':'V96-dragon-duels-2.csv','version,opponent,level,seat,seed,win,draw,seconds,TorchHP,enemyHP,trailDamage,blastDamage\n'+rows.join('\n')+'\n')
}
if(parentPort)series(workerData).then(data=>parentPort.postMessage(data))
else main().catch(e=>{console.error(e);process.exitCode=1})
