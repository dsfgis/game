// Run from the game directory with node nut-balance-v185.cjs.
// Read each packaged Practice place. Never inject candidate stats into this comparison.
const fs = require("node:fs")
const { Worker, isMainThread, parentPort, workerData } = require("node:worker_threads")
const { LuaFactory } = require("./.v74-tools/node_modules/wasmoon")
const roster = {Pea:"豌豆射手", Frost:"寒冰射手", Double:"双发射手", Torch:"火龙草", Melon:"西瓜投手", Husk:"椰子炮"}

function sources(version) {
    const xml = fs.readFileSync("PlantDuel-" + version + "-Practice.rbxlx", "utf8")
    const modules = {}
    for (const id of ["Combat","Harvest","Frost","Spiral","EmberSerpent","GardenBot"]) {
        const tag = '<Item class="ModuleScript">\\s*<Properties>\\s*<string name="Name">' + id +
            '</string>\\s*<ProtectedString name="Source">'
        const m = xml.match(new RegExp(tag + '([\\s\\S]*?)</ProtectedString>'))
        if (!m) throw Error("Missing module " + id)
        modules["src/"+id+".luau"] = m[1].replaceAll("&lt;", "<").replaceAll("&gt;", ">")
            .replaceAll("&quot;", '"').replaceAll("&apos;", "'").replaceAll("&amp;", "&")
    }
    return modules
}

const benchmark = `
math.atan2=math.atan
function dofile(name) return assert(load(readFile(name),"@"..name))() end
local C=dofile("src/Combat.luau")
local bot=dofile("src/GardenBot.luau")(C)
function run(foe,level,bean)
    local w,d,h,casts,hits,bonus,total,ticks=0,0,0,0,0,0,0,0
    local results={}
    -- Keep the Double vs Nut and Frost vs Nut opening positions from V184 and V183.
    local reversed=foe=="Frost" or foe=="Pea" or foe=="Double"
    for round=1,144 do
        for seat=1,2 do
            math.randomseed(1703+round)
            local i=reversed and 3-seat or seat
            local ids={foe,foe}
            ids[i]="Nut"
            local u,v=.97*math.sin(1.73*round),math.pi+1.1*math.cos(3.12*round-.52)
            local s=C.startDuel(ids,seat==1 and {u,v} or {math.pi-v,math.pi-u},nil,{bean,bean})
            local a,b=s.balls[i],s.balls[3-i]
            assert(a.broughtBean==bean and b.broughtBean==bean and a.maxHP==1260)
            local used=false
            for t=1,7200 do
                bot.act(s,1,level)
                bot.act(s,2,level)
                if a.aegis then used=true end
                if not bean then
                    assert(not (used or b.drones or b.squadUsed or b.drillUsed or b.serpentUsed or b.rainUsed or b.frostUsed))
                end
                C.step(s,1/60)
                if used then
                    for j=#s.events,1,-1 do
                        local e=s.events[j]
                        if e.t~=s.time then break end
                        if e.aegis and e.seat==3-i then
                            hits=hits+1
                            bonus=bonus+e.bonus
                            total=total+e.amount
                        end
                    end
                end
                if s.result then
                    ticks=ticks+t
                    if not bean then
                        results[#results+1]=table.concat({s.result,t,a.hp,b.hp,s.eventId},":")
                    end
                    break
                end
            end
            assert(s.result)
            if s.result==i then w=w+1 elseif type(s.result)~="number" then d=d+1 end
            if s.timeout then h=h+1 end
            if used then casts=casts+1 end
        end
    end
    return table.concat({w,d,h,casts,hits,bonus,total,ticks},",").."|"..table.concat(results,";")
end`

async function measure({version,bean,modules}) {
    const lua = await new LuaFactory().createEngine()
    try {
        lua.global.set("readFile", name => modules[name])
        await lua.doString(benchmark)
        const run = lua.global.get("run")
        const rows = [], results = []
        for (const foe of Object.keys(roster)) for (const level of [3,4]) {
            const [scores, detail] = run(foe,level,bean).split("|")
            const [w,d,timeout,casts,hits,bonus,total,ticks] = scores.split(",").map(Number)
            if (!bean && (hits || casts || detail.split(";").length!==288)) throw Error("Invalid unarmed result")
            rows.push([version,bean?"携带":"不带",level,roster[foe],288,w,288-w-d,d,
                (100*w/288).toFixed(2)+"%",timeout,casts,hits,bonus.toFixed(1),total.toFixed(1),(ticks/60/288).toFixed(2)])
            if (!bean) results.push(detail)
        }
        return {rows, results}
    } finally { lua.global.close() }
}

if (isMainThread) {
    const jobs = []
    for (const version of ["V184","V185"]) {
        const modules = sources(version)
        for (const bean of [false,true]) jobs.push(new Promise((resolve,reject) => {
            const worker = new Worker(__filename,{workerData:{version,bean,modules}})
            worker.once("message",resolve)
            worker.once("error",reject)
        }))
    }
    Promise.all(jobs).then(groups => {
        require("node:assert/strict").deepEqual(groups[0].results,groups[2].results)
        console.log("PASS 3456 identical no-bean results, ticks, HP and event counts")
        const csv = ["版本,双方能量豆,AI等级,坚果的对手,总场次,胜,负,平,胜率,超时场次,护体开启场次,大招光球命中次数,反击加成合计,护体光球伤害合计,平均时长秒"]
        for (const {rows} of groups) {
            const sum = i => rows.reduce((n,r)=>n+Number(r[i]),0)
            console.log(rows[0][0], rows[0][1], sum(5), "/", sum(4), "casts", sum(10), "timeouts", sum(9))
            csv.push(...rows.map(r=>r.join(",")))
        }
        fs.writeFileSync("V185-nut-balance.csv","\ufeff"+csv.join("\r\n")+"\r\n")
    }).catch(err=>{console.error(err); process.exitCode=1})
} else {
    measure(workerData).then(rows=>parentPort.postMessage(rows))
}
