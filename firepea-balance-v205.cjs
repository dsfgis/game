// From the project root, run node firepea-balance-v205.cjs.
// V204, V204 with just V205's input decisions, and the shipped V205 scenes.
// Run each opening in both seats. These are offline bot results, not player data.
const fs=require("node:fs")
const bench=`math.atan2=math.atan
function dofile(name) return assert(load(readFile(name),"@"..name))() end
local C=dofile("src/Combat.luau")
local B=dofile("src/GardenBot.luau")(C)
local bot=B.act
function run(foe,level,bean,lo,hi,mode)
local st={}
for k=1,34 do st[k]=0 end
local function add(index,n) st[index]=st[index]+(n or 1) end
for round=lo,hi do for seat=1,2 do
 math.randomseed(1703+round)
 local ids={foe,foe}
 ids[seat]="FirePea"
 local u,v=.97*math.sin(1.73*round),math.pi+1.1*math.cos(3.12*round-.52)
 local s=C.startDuel(ids,seat==1 and {u,v} or {math.pi-v,math.pi-u},nil,{bean,bean})
 local a,b=s.balls[seat],s.balls[3-seat]
 assert(a.broughtBean==bean and b.broughtBean==bean and a.maxHP==784)
 add(1)
 local saw3=false
 for tick=1,5500 do
  bot(s,1,level)
  bot(s,2,level)
  local last=s.eventId
  C.step(s,1/60)
  if last~=s.eventId then
   for j=#s.events,1,-1 do
    local e=s.events[j]
    if e.id<=last then break end
    if e.fx=="FirePea" then
     if e.kind=="bloom" and e.seat==seat then
      if e.solar then add(25) else add(8+e.stage) end
     elseif e.kind=="hit" and e.seat==3-seat then
      if e.solar then add(26) add(27,e.amount)
      else
       add(11+e.stage)
       add(14+e.stage,e.amount)
       if e.direct then
        add(18+e.banks)
        if e.banks==3 then saw3=true end
        if e.contact=="pierce" then add(24) end
       elseif e.contact=="wall" then add(22)
       elseif e.contact=="graze" then add(23) end
       if e.stage==3 and e.direct then add(31) if e.banks>0 then add(32) end end
       if e.amount==0 then add(33) end
      end
     end
    end
   end
  end
  if s.result then break end
 end
 assert(s.result)
 if s.result==seat then add(2) elseif s.result~=3-seat then add(3) end
 if s.timeout then add(4) end
 add(5,s.time) add(6,a.hp/a.maxHP) add(7,b.hp/b.maxHP) add(8,b.maxHP-b.hp)
 if a.sunUsed then add(28) end
 if saw3 then add(29) end
 add(30,b.maxHP)
 if not bean then assert(not (a.sunUsed or b.aegis or b.drones or b.squadUsed or b.drillUsed or b.serpentUsed or b.rainUsed or b.frostUsed)) end
end end
return table.concat(st,",")
end`
function batch(opt){return new Promise((resolve,reject)=>{
 const settings={lo:1,hi:144,size:12,modes:['normal'],lv:[3,4],b:[0,1],parallel:4,...opt}
 async function workerjob(){
const {workerData:D,parentPort}=require("node:worker_threads")
const {LuaFactory}=require("./.v74-tools/node_modules/wasmoon")
const lua=await new LuaFactory().createEngine()
try{
 lua.global.set("readFile",name=>D.modules[name])
 await lua.doString(D.bench)
 const run=lua.global.get("run")
 parentPort.on("message",job=>{
  if(!job){lua.global.close();parentPort.close();return}
  const [foe,lv,b,first,last,m]=job
  const result=run(foe,lv,!!b,first,last,m)
  parentPort.postMessage([job,result.split(",").map(Number)])
 })
}catch(e){throw e}
}
const {Worker}=require("node:worker_threads")
function sources(version) {
    const xml = fs.readFileSync("PlantDuel-" + version + "-Practice.rbxlx", "utf8")
    const modules = {}
    for (const id of ["Combat","Harvest","Frost","Spiral","EmberSerpent","GardenBot","FirePea"]) {
        const tag = '<Item class="ModuleScript">\\s*<Properties>\\s*<string name="Name">' + id +
            '</string>\\s*<ProtectedString name="Source">'
        const m = xml.match(new RegExp(tag + '([\\s\\S]*?)</ProtectedString>'))
        if (!m) throw Error("Missing module " + id)
        modules["src/"+id+".luau"] = m[1].replaceAll("&lt;", "<").replaceAll("&gt;", ">")
            .replaceAll("&quot;", '"').replaceAll("&apos;", "'").replaceAll("&amp;", "&")
    }
    return modules
}
const modules=sources(settings.version||"V204")
if(settings.bot205)modules["src/GardenBot.luau"]=sources("V205")["src/GardenBot.luau"]
const roster=["Pea","Double","Nut","Torch","Melon","Husk","Frost"]
const results=[],report=x=>results.push(x)
const jobs=[]
for(let f=settings.lo;f<=settings.hi;f+=settings.size)for(const m of settings.modes)for(const lv of settings.lv)for(const b of settings.b)for(const foe of (settings.roster||roster))jobs.push([foe,lv,b,f,Math.min(f+settings.size-1,settings.hi),m])
const data={}
let remaining=jobs.length
for(let i=0;i<Math.min(settings.parallel||5,jobs.length);i++){
 const w=new Worker("("+workerjob.toString()+")()",{eval:true,workerData:{modules,bench}})
 w.on("error",reject)
 w.on("message",([job,stats])=>{
  const [foe,lv,b,f,l,m]=job
  const k=[m,lv,b,foe].join(' ')
  const a=data[k]||(data[k]=stats.map(v=>0));stats.forEach((v,i)=>a[i]+=v)
  if(a[0]===2*(settings.hi-settings.lo+1))report(k+' '+a.map(x=>+x.toFixed(3)).join(','))
  if(!--remaining)resolve(results.join('\n'))
  w.postMessage(jobs.shift()||null)
 })
 w.postMessage(jobs.shift())
}
})}
;(async()=>{
const runs=[]
for(const params of [{},{bot205:true},{version:"V205"}])runs.push(await batch(params))
const labels={Pea:'豌豆射手',Double:'双发射手',Nut:'坚果墙',Torch:'火龙草',Melon:'西瓜投手',Husk:'椰子炮',Frost:'寒冰射手'}
const names=['V204','V204同蓄力策略','V205']
const order=Object.keys(labels)
const outputs=['版本,AI难度,双方能量豆,对手,对局数,胜,负,平,胜率,超时,平均时长秒,普通一档发射,二档发射,三档发射,三档直击,三折直击,贯圈直击,开大场数']
for(let i=0;i<runs.length;i++){
 const rows=runs[i].trim().split(/\r?\n/).filter(x=>x.startsWith('normal ')).map(l=>l.split(' '))
 if(rows.length!==28)throw Error('incomplete group')
 for(const lv of [3,4])for(const bean of [0,1])for(const foe of order){
  const match=rows.filter(r=>+r[1]===lv&&+r[2]===bean&&r[3]===foe)
  if(match.length!==1)throw Error('missing '+foe)
  const x=match[0][4].split(',').map(Number)
  const [n,w,d,to,elapsed]=x
  if(n!==288||(!bean&&x[27])||x[0]<(w+d))throw Error('sim totals')
  outputs.push([names[i],lv,bean?'带豆':'无豆',labels[foe],n,w,n-w-d,d,(100*w/n).toFixed(2)+'%',to,(elapsed/n).toFixed(2),...x.slice(8,11),x[30],x[20],x[23],x[27]].join(','))
 }
}
fs.writeFileSync('V205-firepea-balance.csv','\ufeff'+outputs.join('\r\n')+'\r\n')
console.log('PASS V204, same logic control and V205, 84 groups of 288 duels')

})().catch(err=>{console.error(err);process.exitCode=1})