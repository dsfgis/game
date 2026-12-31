// Run with node balance-v100.cjs. Read each version's own rules and bots from the saved place.
const {Worker}=require('node:worker_threads'), assert=require('node:assert/strict')
const work=async function(){
 const {parentPort,workerData:{version,id}}=require('node:worker_threads'), {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
 const get=require('./models-v88.cjs').placeSource(version)
 const defs=['Combat','Harvest','GardenBot'].map(k=>'["src/'+k+'.luau"]=[====['+get(k)+']====]').join(',')
 const lua=await new LuaFactory().createEngine()
 try{const out=await lua.doString(`
 math.atan2=math.atan
 local defs={${defs}}
 function dofile(k) return assert(load(defs[k],k))() end
 local C=dofile("src/Combat.luau")
 local Bot=dofile("src/GardenBot.luau")(C)
 local out={}
 for j,y in ipairs(C.order) do
 if y~="Pea" and (j-1)%3==${id} then
 for _,level in ipairs({3,5}) do
 local n,hits,fired,smallHits,smallShots,wins,dps=0,0,0,0,0,0,0
 local goldHits,goldShots=0,0
 for side=1,2 do for seed=1,100 do
   math.randomseed(90000+1000*level+seed)
   local pair=side==1 and {"Pea",y} or {y,"Pea"}
   local s=C.startDuel(pair,{math.random()*2*math.pi-math.pi,math.pi-.23})
   local last,casts=0,0
   for frame=1,60*C.limit+2 do
     Bot.act(s,1,level) Bot.act(s,2,level)
     C.step(s,1/60)
     if s.eventId>last then
       for k=#s.events,1,-1 do
         local e=s.events[k]
         if e.id<=last then break end
         if e.burst then
           if e.kind=="fire" and e.seat==side then
             fired=fired+1
           elseif e.kind=="hit" and e.seat==3-side then
             hits=hits+1
           end
         elseif e.squad then
           if e.kind=="fire" and e.seat==side then
             if e.squad==1 then casts=casts+1 end
             if e.squad<C.peaSquad.count then smallShots=smallShots+1 else goldShots=goldShots+1 end
           elseif e.kind=="hit" and e.seat==3-side then
             if e.squad<C.peaSquad.count then smallHits=smallHits+1 else goldHits=goldHits+1 end
           end
         end
       end
       last=s.eventId
     end
     if s.result then break end
   end
   assert(s.result)
   assert(${version}==99 or casts<=1)
   local a,b=s.balls[side],s.balls[3-side]
   assert(math.abs(b.initialHP-b.hp-(a.dealt or 0))<.001)
   n,dps=n+1,dps+(a.dealt or 0)/s.time
   if s.result==side then wins=wins+1 end
 end end
 assert(fired>=hits and hits>0 and smallShots>=smallHits and goldShots>=goldHits)
 assert(smallShots>=goldShots*(C.peaSquad.count-1) and goldShots>0)
 assert(${version}==99 or goldShots<=n)
 out[#out+1]=table.concat({y,level,n,fired,hits,smallShots,smallHits,wins,dps,goldShots,goldHits},",")
 end end end
 return table.concat(out,"\\n")`)
 parentPort.postMessage(out)
 }finally{lua.global.close()}
}
async function measure(version){
 const outputs=await Promise.all([0,1,2].map(id=>new Promise((resolve,reject)=>
   new Worker('('+work.toString()+')()',{eval:true,workerData:{version,id}})
     .on('message',resolve).on('error',reject))))
 const rows=outputs.join('\n').trim().split('\n').map(x=>x.split(','))
 assert.equal(rows.length,10)
 for(const label of ['Double','Nut','Torch','Melon','Husk','All']){
   const selected=rows.filter(r=>label==='All'||r[0]===label)
   const total=i=>selected.reduce((sum,row)=>sum+Number(row[i]),0)
   const [n,fired,hits,small,smallHits,wins,dps,gold,goldHits]=[2,3,4,5,6,7,8,9,10].map(total)
   const pct=(x,y)=>y?(100*x/y).toFixed(2)+'%':'-'
   assert.equal(n,label==='All'?2000:400)
   console.log('V'+version,label,n,'passive',hits+'/'+fired,pct(hits,fired),
     'helpers',smallHits+'/'+small,pct(smallHits,small),'gold',goldHits+'/'+gold,pct(goldHits,gold),
     'DPS',(dps/n).toFixed(3),'wins',pct(wins,n))
 }
}
measure(99).then(()=>measure(100)).catch(e=>{console.error(e);process.exitCode=1})
