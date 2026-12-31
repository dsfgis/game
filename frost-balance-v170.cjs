// Usage: node frost-balance-v170.cjs 120 V170 Frost 0 4
// Same paired headings and bot seeds as V169. Count Frost vs Double once.
// Optional offset holds out an independent set of seeds for verification.
const fs=require('node:fs')
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const version=process.argv[3]||'src'
if(!['V169','V170','src'].includes(version))throw Error('unknown version')
const [rounds,offset,level]=[Number(process.argv[2]||120),Number(process.argv[5]||0),Number(process.argv[6]||4)]
const subject=process.argv[4]||'Frost'
if(!['Frost','Double','Duel'].includes(subject)||![rounds,offset,level].every(Number.isSafeInteger)||rounds<1||offset<0||level<1||level>5)throw Error('invalid matchup settings')
const xml=version!=='src'?fs.readFileSync('PlantDuel-Highlands-'+version+'.rbxlx','utf8'):null
function readModule(name){
    if(!xml)return fs.readFileSync(name,'utf8')
    const tag='<Item class="ModuleScript">\\s*<Properties>\\s*<string name="Name">'+name.slice(4,-5)+'</string>\\s*<ProtectedString name="Source">'
    const at=xml.search(new RegExp(tag))
    const start=xml.indexOf('<ProtectedString name="Source">',at)
    const last=xml.indexOf('</ProtectedString>',start)
    if(at<0||start<0||last<0)throw Error('Source missing: '+name)
    return xml.slice(start+'<ProtectedString name="Source">'.length,last)
        .replaceAll('&lt;','<').replaceAll('&gt;','>').replaceAll('&quot;','"').replaceAll('&apos;',"'").replaceAll('&amp;','&')
}
;(async()=>{
 const lua=await new LuaFactory().createEngine()
 lua.global.set("readFile",name=>{if(!/^src\/\w+\.luau$/.test(name))throw Error(name);return readModule(name)})
 console.log(version,subject,'pairs',offset+1,'to',offset+rounds,'level',level)
 for(const [key,value] of Object.entries({rounds,offset,level,subject}))lua.global.set(key,value)
 await lua.doString('math.atan2=math.atan; function dofile(name) return assert(load(readFile(name),"@"..name))() end\n'+
 `
 local C=dofile("src/Combat.luau")
 local bot=dofile("src/GardenBot.luau")(C)
 local function play(who,enemy,seat,round)
    math.randomseed(1703+round)
    local ids={who,who}
    ids[3-seat]=enemy
    local u=.97*math.sin(1.73*round)
    local v=math.pi+1.1*math.cos(3.12*round-.52)
    local s=C.startDuel(ids,seat==1 and {u,v} or {math.pi-v,math.pi-u})
    for j=1,7200 do
        bot.act(s,1,level) bot.act(s,2,level)
        C.step(s,1/60)
        if s.result then break end
    end
    assert(s.result)
    local gap=(s.balls[seat].hp/s.balls[seat].maxHP-s.balls[3-seat].hp/s.balls[3-seat].maxHP)
    return s.result==seat and 1 or 0,type(s.result)~="number" and 1 or 0,s.time,gap
 end
 local who=subject=="Double" and "Double" or "Frost"
 local ids={}
 if who=="Frost" then
    print("Frost HP",C.battleHP(C.plants.Frost.life),"per stack",C.frost.extra,"mirror",C.frost.mirror,"swap",C.frost.swap,C.frost.freeSwap)
    ids[1]="Double"
 end
 if subject~="Duel" then
    for _,id in ipairs(C.order) do
        if id~="Frost" and id~="Double" then ids[#ids+1]=id end
    end
 end
 local totals={}
 local function add(id,w,d,t,h)
    local r=totals[id] or {n=0,w=0,d=0,t=0,h=0}
    r.n,r.w,r.d,r.t,r.h=r.n+1,r.w+w,r.d+d,r.t+t,r.h+h
    totals[id]=r
 end
 local function report(id)
    local s=totals[id]
    if s then
        print(string.format("%s vs %-7s %dW %dL %dD, %.2f%% won, %.1fs, HP lead %+.2f pp",
           who,id,s.w,s.n-s.w-s.d,s.d,100*s.w/s.n,s.t/s.n,100*s.h/s.n))
    end
 end
 for j=1+offset,rounds+offset do
    for _,id in ipairs(ids) do
        for seat=1,2 do
            local w,d,t,h=play(who,id,seat,j)
            add(id,w,d,t,h)
            if id~="Double" then add("shared",w,d,t,h) end
            if who=="Frost" then add("all",w,d,t,h) end
        end
    end
    if j==24 or j==rounds+offset then
        print("Through seed index",j)
        for _,id in ipairs(ids) do report(id) end
        report("shared")
        report("all")
    end
 end
 `)
 lua.global.close()
})().catch(e=>{console.error(e);process.exitCode=1})
