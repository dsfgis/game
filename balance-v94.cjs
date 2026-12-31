// Compare V93 and V94 with the same level, opponent, seat and random seed.
const fs=require('node:fs'), assert=require('node:assert/strict')
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const {placeSource}=require('./models-v88.cjs')
const {Worker,workerData,isMainThread,parentPort}=require('node:worker_threads')
async function simulate({defs,jobs,speed}){
  const vm=await new LuaFactory().createEngine()
  try{
    const data=await vm.doString(`
      math.atan2=math.atan
      local defs={${defs}}
      function dofile(k) return assert(load(defs[k],k))() end
      local C=dofile('src/Combat.luau')
      
      ${speed ? "C.rind.speed="+speed : ""}
      local B=dofile('src/GardenBot.luau')(C)
      local out={}
      for _,job in ipairs({${jobs.map(([l,a,b,seed])=>'{'+l+',"'+a+'","'+b+'",'+seed+'}').join(',')}}) do
        local l,a,b,seed=table.unpack(job)
        math.randomseed(seed)
        local s=C.startDuel({a,b},{math.random()*math.pi*2-math.pi,math.pi-.23})
        local direct,wall,first,one,two,pin=0,0,0,0,0,0
        for step=1,60*C.limit+2 do
          local id=s.eventId
          B.act(s,1,l)
          B.act(s,2,l)
          C.step(s,1/60)
          for j=#s.events,#s.events-(s.eventId-id)+1,-1 do
            local e=s.events[j]
            if e.fx=='Husk' and e.direct then direct=direct+1
            elseif e.fx=='Crush' then wall=wall+1
            elseif e.fx=='Shard' then
              if e.pinned then pin=pin+1
              elseif e.banks==2 then two=two+1
              elseif e.banks==1 then one=one+1
              else first=first+1 end
            end
          end
          if s.result then break end
        end
        assert(s.result and wall<=direct)
        local seat=a=="Husk" and 1 or 2
        out[#out+1]=table.concat({l,seed,s.balls[3-seat].kind,seat,s.result==seat and 1 or 0,
          type(s.result)=="number" and 0 or 1,string.format("%.3f",s.time),s.balls[seat].hp,
          direct,wall,first,one,two,pin},",")
      end
      return table.concat(out,"\\n")
    `)
    return data.split('\n')
  }finally{vm.global.close()}
}
async function main(){
  const trial=process.argv.includes('--probe')
  const source=placeSource(trial?93:94)
  const defs=['Combat','Harvest','GardenBot'].map(n=>{
    const file='src/'+n+'.luau',body=source(n)
    if(!trial)assert.equal(body.replaceAll('\r',''),fs.readFileSync(file,'utf8').replaceAll('\r',''))
    return '["'+file+'"]=[====['+body+']====]'
  }).join(',')
  // V93 reproduced all rows from this release. Use both seats and both levels.
  const previous=fs.readFileSync('V92-coconut-duels.csv','utf8').trim().split(/\r?\n/).slice(1)
    .map(r=>r.split(',').slice(0,14)).filter(r=>!trial||r[1]%1000<=40)
  const size=trial?800:4000
  assert.equal(previous.length,size)
  const jobs=previous.map(([level,seed,opp,seat])=>[level,seat==1?'Husk':opp,seat==1?opp:'Husk',seed])
  const run=(jobs,speed)=>new Promise((resolve,reject)=>{
    new Worker(__filename,{workerData:{defs,jobs,speed}}).once('error',reject).once('message',resolve)
  })
  function report(name,rows){
    assert.equal(rows.length,size)
    for(const [i,r] of rows.entries())assert.deepEqual(r.slice(0,4),previous[i].slice(0,4))
    const sum=(a,i)=>a.reduce((n,r)=>n+Number(r[i]),0)
    const nums=[3,5].map(l=>{
      const a=rows.filter(r=>r[0]==l)
      assert.equal(a.length,size/2)
      assert.equal(a.filter(r=>r[3]==1).length,size/4)
      return 'L'+l+' '+(100*sum(a,4)/a.length).toFixed(2)+'%'
    })
    console.log(name,nums.join(' '),'n',size,'sec',(sum(rows,6)/size).toFixed(2),
      'air',((sum(rows,10)+sum(rows,11)+sum(rows,12))/size).toFixed(2),'pins',(sum(rows,13)/size).toFixed(2))
  }
  report('V93',previous)
  if(trial){
    await Promise.all([560,640,720].map(async speed=>{
      const lines=await run(jobs,speed)
      report('trial '+speed,lines.map(r=>r.split(',')))
    }))
    return
  }
  const chunks=await Promise.all(Array.from({length:5},(_,i)=>run(jobs.slice(i*800,(i+1)*800))))
  const rows=chunks.flat().map(line=>line.split(','))
  report('V94',rows)
  fs.writeFileSync('V94-coconut-duels.csv','level,seed,opponent,HuskSeat,win,draw,seconds,hp,direct,crush,flight,bank1,bank2,pin\n'+rows.map(r=>r.join(',')).join('\n')+'\n')
}
if(isMainThread)main().catch(e=>{console.error(e);process.exitCode=1})
else simulate(workerData).then(result=>parentPort.postMessage(result))