// Reuse the V91 opponent, levels, seat assignments and seeds for the coconut change.
const fs=require('node:fs'), assert=require('node:assert/strict')
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const {placeSource}=require('./models-v88.cjs')
const {Worker,workerData,isMainThread,parentPort}=require('node:worker_threads')
const csv=name=>fs.readFileSync('V91-matchups/'+name+'.csv','utf8').trim().split(/\r?\n/).slice(1).map(row=>row.split(','))
async function simulate({defs,jobs,probe}){
  const vm=await new LuaFactory().createEngine()
  try{
    const data=await vm.doString(`
      math.atan2=math.atan
      local defs={${defs}}
      function dofile(k) return assert(load(defs[k],k))() end
      local C=dofile('src/Combat.luau')
      ${probe||''}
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
  const source=placeSource(92)
  const defs=['Combat','Harvest','GardenBot'].map(n=>{
    const file='src/'+n+'.luau',body=source(n)
    assert.equal(body.replaceAll('\r',''),fs.readFileSync(file,'utf8').replaceAll('\r',''))
    return '["'+file+'"]=[====['+body+']====]'
  }).join(',')
  const names=Object.fromEntries(csv('roster').map(row=>row.slice(0,2)))
  const ref=[3,5].flatMap(l=>csv('active-L'+l).filter(r=>(r[1]==='Husk')!==(r[2]==='Husk')))
  assert.equal(ref.length,4000)
  if(process.argv.includes('--probe')){
    const jobs=ref.filter(r=>r[0]==='3'&&['Torch','Melon'].some(k=>r[1]===k||r[2]===k)&&r[3]%1000<=100).map(r=>r.slice(0,4))
    const opts=['C.rind.speed=600','C.rind.speed=480','C.rind.speed=780','C.rind.speed=960','C.rind.speed=600 C.rind.radius=4.25','C.rind.speed=600 C.rind.damage=9']
    await Promise.all(opts.map(probe=>new Promise((resolve,reject)=>{
      new Worker(__filename,{workerData:{defs,jobs,probe}}).once('error',reject).once('message',lines=>{
        const rows=lines.map(t=>t.split(','))
        const stats=['Torch','Melon'].map(k=>{
          const r=rows.filter(v=>v[2]===k)
          return [k,r.filter(v=>v[4]==='1').length,r.length]
        })
        console.log(probe||'current',stats)
        resolve()
      })
    })))
    return
  }
  const chunks=await Promise.all(Array.from({length:5},(_,slot)=>new Promise((resolve,reject)=>{
    const jobs=ref.filter((_,i)=>i%5===slot).map(r=>r.slice(0,4))
    new Worker(__filename,{workerData:{defs,jobs}}).once('error',reject).once('message',resolve)
  })))
  const rows=chunks.flat().map(line=>line.split(',')).sort((a,b)=>a[0]-b[0]||a[1]-b[1])
  assert.equal(rows.length,ref.length)
  const bySeed=new Map(ref.map(r=>[r[0]+'/'+r[3],r]))
  for(const r of rows){
    const v=bySeed.get(r[0]+'/'+r[1])
    assert(v&&v[+r[3]]==='Husk'&&v[3-r[3]]===r[2])
    r.push(v[6]===r[3]?'1':'0')
  }
  const summary=['AI等级,对手,场次,V91胜率%,V92胜率%,V92胜局均余血,平均秒数,直击次数,撞墙次数,反弹前命中,一次反弹后命中,二次反弹后命中,钉墙命中']
  for(const level of ['3','5'])for(const opp of ['Pea','Double','Nut','Torch','Melon','all']){
    const group=rows.filter(r=>r[0]===level&&(opp==='all'||r[2]===opp))
    const n=group.length, sum=k=>group.reduce((v,r)=>v+Number(r[k]),0)
    assert.equal(n,opp==='all'?2000:400)
    assert.equal(group.filter(r=>r[3]==='1').length,n/2)
    const winHP=group.reduce((v,r)=>v+r[4]*r[7],0)
    summary.push([level,names[opp]||'全体',n,100*sum(14)/n,100*sum(4)/n,sum(4)?(winHP/sum(4)).toFixed(1):'',
      (sum(6)/n).toFixed(2),...[8,9,10,11,12,13].map(sum)].join(','))
  }
  fs.writeFileSync('V92-coconut-summary.csv','\uFEFF'+summary.join('\r\n')+'\r\n')
  fs.writeFileSync('V92-coconut-duels.csv','level,seed,opponent,HuskSeat,win,draw,seconds,hp,direct,crush,flight,bank1,bank2,pin,v91win\n'+rows.map(r=>r.join(',')).join('\n')+'\n')
  console.log(summary.join('\n'))
}
if(isMainThread)main().catch(e=>{console.error(e);process.exitCode=1})
else simulate(workerData).then(result=>parentPort.postMessage(result))
