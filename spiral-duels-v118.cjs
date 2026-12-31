// Deterministic sanity checks on moving targets in the packaged release.
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
// There is also a garden decoration named Spiral. Match ModuleScripts only.
const place=require('node:fs').readFileSync('PlantDuel-Highlands-V118.rbxlx','utf8')
const library=new Map(Array.from(place.matchAll(/<Item class="ModuleScript">\s*<Properties>\s*<string name="Name">([^<]+)<\/string>\s*<ProtectedString name="Source">([\s\S]*?)<\/ProtectedString>/g),m=>[m[1],m[2]]))
const source=k=>library.get(k).replaceAll('&lt;','<').replaceAll('&gt;','>').replaceAll('&quot;','"').replaceAll('&apos;',"'").replaceAll('&amp;','&')
const modules=['Combat','Harvest','EmberSerpent','Spiral','GardenBot']
const defs=modules.map(k=>'["src/'+k+'.luau"]=[====['+source(k)+']====]').join(',\n')
;(async()=>{
 const vm=await new LuaFactory().createEngine()
 try{
 console.log(await vm.doString(`
 math.atan2=math.atan
 local src={${defs}}
 function dofile(k) return assert(load(src[k],k))() end
 local C=dofile('src/Combat.luau')
 local bot=dofile('src/GardenBot.luau')(C)
 local names={"Pea","Double","Melon","Torch","Nut","Husk"}
 local out={}
 local count,seconds,nearWall,nearSeconds,nearCount,shortest,longest=0,0,0,0,0,4,0
 local total,casts,impacts,full=0,0,0,0
 for _,kind in ipairs(names) do
   local fired,hit,levels,wins=0,0,0,0
   for seed=1,24 do
     local seat=seed%2+1
     local roles={"Husk","Husk"}
     roles[3-seat]=kind
     math.randomseed(seed*451+889)
     local s=C.startDuel(roles,{math.random()*6.28-3.14,math.random()*6.28-3.14})
     local a,b=s.balls[seat],s.balls[3-seat]
     local level=seed%4<2 and 3 or 5
     local shots,crashes,plates=0,0,0
     local active,atWall
     total=total+1
     for k=1,5402 do
       local prev=s.eventId
       local unused=not a.drillUsed
       bot.act(s,1,level) bot.act(s,2,level)
       if unused and a.drillUsed then
         atWall=math.min(b.x,C.width-b.x,b.y,C.height-b.y)<=C.radius+12
         if atWall then nearWall=nearWall+1 end
       end
       C.step(s,1/60)
       if s.eventId>prev then
         for _,e in ipairs(s.events) do
           if e.id>prev then
             if e.seat==seat and e.fx=="Drill" then
               if e.kind=="bloom" then shots=shots+1 end
               if e.kind=="latch" then plates=plates+1 assert(e.level==plates and plates<=5) end
             elseif e.seat==3-seat and e.fx=="DrillCrash" then
               crashes=crashes+1
               assert(plates==e.level and e.amount<=110+8*plates+.01)
               assert(math.min(e.x,C.width-e.x,e.y,C.height-e.y)<=C.radius+.001)
               local interval=s.time-(active or s.time)
               assert(interval>=2.8-.0001 and interval<=3.2+.0001,"wall time "..interval)
               count=count+1 seconds=seconds+interval
               shortest=math.min(shortest,interval) longest=math.max(longest,interval)
               if atWall then nearSeconds=nearSeconds+interval nearCount=nearCount+1 end
               if plates==5 then full=full+1 end
               levels=levels+plates
             end
           end
         end
       end
       if b.drillHeld then
         active=active or s.time
         assert(s.time-active<=3.2+.0001 and a.drill and a.drill.phase=="push")
       elseif active then assert(s.time-active<=3.2+.0001) active=nil end
       if s.result then break end
     end
     assert(shots<=1 and crashes<=shots and s.result and not a.drill and not b.drillHeld and not b.drawIn and not a.drawIn)
     if s.result==seat then wins=wins+1 end
     fired=fired+shots hit=hit+crashes
     casts=casts+shots impacts=impacts+crashes
   end
   out[#out+1]=string.format("%-6s   trials 24   shots %d   crashes %d   plates %d   wins %d",kind,fired,hit,levels,wins)
 end
 out[#out+1]=string.format("PASS %d seeded duels, %d launches, %d wall hits, %d at 5 plates",total,casts,impacts,full)
 out[#out+1]=string.format("Push mean %.3fs (%.3f to %.3f), within 12 of rail at cast %d completed / %d, mean %.3fs",seconds/count,shortest,longest,nearCount,nearWall,nearSeconds/nearCount)
 return table.concat(out,"\\n")
 `))
 }finally{vm.global.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
