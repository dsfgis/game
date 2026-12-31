// Compare paired games from the actual release modules. Run "node serpent-balance-v112.cjs 111" and repeat with 112.
const {Worker}=require('node:worker_threads')
const fs=require('node:fs'),assert=require('node:assert/strict')
const version=process.argv[2]||'112'
const get=version==='src'?m=>fs.readFileSync('src/'+m+'.luau','utf8'):require('./models-v88.cjs').placeSource(version)
const defs=['Combat','Harvest','EmberSerpent','GardenBot'].map(m=>'["src/'+m+'.luau"]=[====['+get(m)+']====]').join(',')
const source='local defs={'+defs+'}\nfunction dofile(k) return assert(load(assert(defs[k]),k))() end\n'+fs.readFileSync('V109-strength/match.lua','utf8')
 .replace("variants={'both','noA','noB','neither'}","variants={'both','noB'}")
 .replace("hp=b.hp,cast=-1","hp=b.hp,cast=-1,early=0,later=0,fulltime=-1,fullN=0,heads=0,first=99,pearlD=0,crash=0,center=0,impacts=0,finish=0")
 .replace("src.ult=src.ult+n","src.ult=src.ult+n; src.first=math.min(src.first,e.t-src.cast); if e.t-src.cast<=3+1e-6 then src.early=src.early+n end; if e.fx=='PearlHit' then src.pearlD=src.pearlD+n end; if e.fx=='SerpentHit' and e.level==5 then src.later=src.later+n;src.fullN=src.fullN+1;if e.direct then src.heads=src.heads+1 end end")
 .replace("rec[e.seat].bites=rec[e.seat].bites+1","local m=rec[e.seat];m.bites=m.bites+1;if m.bites==5 then m.fulltime=e.t-m.cast end")
 .replace("C.roundHP(a.burst)","C.roundHP(a.burst),a.early,a.fulltime,a.fullN,a.later,a.heads,a.first,a.pearlD,a.crash,a.center,a.impacts,a.finish")

 .replace("or e.fx=='PearlHit' or","or e.fx=='SerpentImpact' or e.fx=='PearlHit' or")
 .replace("src.hits=src.hits+1","src.hits=src.hits+1; if e.fx=='SerpentImpact' then src.crash=src.crash+n;src.center=e.direct and 1 or 0;src.impacts=src.impacts+1 end")
 .replace("elseif e.fx=='PearlBite'", "elseif e.fx=='SerpentCrash' then rec[e.seat].finish=rec[e.seat].finish+1 elseif e.fx=='PearlBite'")
 .replace('if s.eventId>last then',`
      for _,b in ipairs(s.balls) do
         local d=b.serpent
         if d and s.time>d.at+C.serpent.entry+1e-7 then
            local x,y=d.path[1],d.path[2]
            assert(x>=0 and x<=C.width and y>=0 and y<=C.height,'out of bounds '..seed..' '..s.time..' '..x..' '..y)
         end
      end
      if s.eventId>last then`)
const roster=['Pea','Double','Melon'],jobs=[]
const samples=Number(process.argv[3]||40)
for(const [index,pair] of [3,7,10].entries()) for(let level=1;level<=5;level++)
    jobs.push("return run("+pair+",'"+roster[index]+"','Torch',"+level+","+samples+",'regular')")
jobs.reverse()
let t=Date.now(),cnt=0
const matches=new Map()
const worker=async function(){
 const {parentPort,workerData}=require('node:worker_threads')
 const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
 const vm=await new LuaFactory().createEngine()
 await vm.doString(workerData)
 parentPort.on('message',async cmd=>{
   if(!cmd){vm.global.close();parentPort.close();return}
   const lines=await vm.doString(cmd)
   parentPort.postMessage(lines)
 })
}
for(let i=0;i<6;i++){
 const w=new Worker('('+worker.toString()+')()',{eval:true,workerData:source})
 w.on('message',lines=>{
    for(const line of lines.split('\n')){
      const p=line.split(',')
      assert.equal(p.length,74)
      const k=p[2]+'-'+p[3]
      if(!matches.has(k))matches.set(k,{})
      matches.get(k)[p[4]]=p
    }
    w.postMessage(jobs.pop()||null)
    if(++cnt%10===0)console.log('groups',cnt,'time',Math.round((Date.now()-t)/1000),'s')
    if(cnt===15)report()
 }).on('error',err=>{console.error(err);process.exit(1)})
 w.postMessage(jobs.pop())
}

function report(){
    assert.equal(matches.size,3*5*samples*2)
    const all=[]
    for(const g of matches.values()){
        const p=g.both,off=g.noB,q=p.slice(41),win=l=>+(l[6]==0)
        assert.equal(q[0],'Torch')
        assert.equal(+off[47],0)
        assert(+q[4]>=0)
        const full=+q[23]>=0
        assert.equal(full,+q[11]===5)
        assert(+q[24]===0||full)
        assert(+q[32]<=1&&+q[31]<=+q[32])
        all.push({vs:p[8],win:win(p),off:win(off),gain:win(p)-win(off),ult:+q[6],heal:+q[8],heat:+q[9],contact:+q[12],pearls:+q[13],
          early:+q[22],full,window:Math.min(version==='111'?15:13.5,(p[5]-q[4])/60)-q[23],
          fullHits:+q[24],fullDmg:+q[25],head:+q[26],first:+q[27],pearlD:+q[28],crash:+q[29],center:+q[30],impacts:+q[31],finish:+q[32]})
    }
    const m=(s,f)=>+(s.reduce((sum,g)=>sum+Number(typeof f==='string'?g[f]:f(g)),0)/s.length).toFixed(4)
    const metrics=(s,keys)=>Object.fromEntries(keys.split(' ').map(k=>[k,m(s,k)]))
    console.log('Torch',version,all.length,metrics(all,'win off gain ult early heal heat'), 'first',m(all.filter(q=>q.first<99),'first'),'noDmgin3s',m(all,q=>q.early===0))
    const full=all.filter(x=>x.full)
    console.log('overall',metrics(all,'contact pearls pearlD full finish impacts center crash'),'noDamage',m(all,q=>q.ult===0))
    console.log('full',full.length,'zeroContact',full.filter(x=>x.fullHits===0).length,'noHead',m(full,q=>q.head===0),metrics(full,'window fullHits fullDmg head'))
    for(const o of roster){
        const vs=all.filter(q=>q.vs===o)
        console.log('vs',o,metrics(vs,'win off gain ult full contact pearls heal heat'))
    }
    console.log('PASS reconciled damage and health, casts, bounds, matched games',matches.size*2)
}
