// Run from the game directory with node double-balance-v184.cjs.
// Read each packaged Practice place. Never inject candidate stats into this comparison.
const fs = require("node:fs")
const { Worker, isMainThread, parentPort, workerData } = require("node:worker_threads")
const { LuaFactory } = require("./.v74-tools/node_modules/wasmoon")
const roster = {Pea:"豌豆射手", Frost:"寒冰射手", Nut:"坚果墙", Torch:"火龙草", Melon:"西瓜投手", Husk:"椰子炮"}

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
function run(foe,level,bean,lo,hi)
    local w,d,h,deployed=0,0,0,0
    -- Preserve the V183 opening angles, including the original Frost vs Double order.
    local reversed=foe=="Frost" or foe=="Pea"
    for round=lo,hi do
        for seat=1,2 do
            math.randomseed(1703+round)
            local i=reversed and 3-seat or seat
            local ids={foe,foe}
            ids[i]="Double"
            local u,v=.97*math.sin(1.73*round),math.pi+1.1*math.cos(3.12*round-.52)
            local s=C.startDuel(ids,seat==1 and {u,v} or {math.pi-v,math.pi-u},nil,{bean,bean})
            local a,b=s.balls[i],s.balls[3-i]
            assert(a.broughtBean==bean and b.broughtBean==bean)
            local used=false
            for t=1,7200 do
                bot.act(s,1,level)
                bot.act(s,2,level)
                if a.drones then used=true end
                if not bean then
                    assert(not (used or b.aegisUsed or b.squadUsed or b.drillUsed or b.serpentUsed or b.rainUsed or b.frostUsed))
                end
                C.step(s,1/60)
                if s.result then break end
            end
            assert(s.result)
            if s.result==i then w=w+1 elseif type(s.result)~="number" then d=d+1 end
            if s.timeout then h=h+1 end
            if used then deployed=deployed+1 end
        end
    end
    return table.concat({w,d,h,deployed},",")
end`

async function measure({version,bean,modules}) {
    const lua = await new LuaFactory().createEngine()
    try {
        lua.global.set("readFile", name => modules[name])
        await lua.doString(benchmark)
        const run = lua.global.get("run")
        const rows = []
        function add(foe,level,lo,hi) {
            const [w,d,timeout,casts] = run(foe,level,bean,lo,hi).split(",").map(Number)
            const n = 2*(hi-lo+1)
            rows.push([version,lo===1?"主测试":"补测",bean?"携带":"不带",level,roster[foe],
                n,w,n-w-d,d,(100*w/n).toFixed(2)+"%",timeout,casts])
        }
        for (const foe of Object.keys(roster)) for (const level of [3,4]) add(foe,level,1,144)
        if (!bean) for (const level of [3,4]) add("Frost",level,145,432)
        return rows
    } finally { lua.global.close() }
}

if (isMainThread) {
    const jobs = []
    for (const version of ["V183","V184"]) {
        const modules = sources(version)
        for (const bean of [false,true]) jobs.push(new Promise((resolve,reject) => {
            const worker = new Worker(__filename,{workerData:{version,bean,modules}})
            worker.once("message",resolve)
            worker.once("error",reject)
        }))
    }
    Promise.all(jobs).then(groups => {
        const csv = ["版本,批次,双方能量豆,AI等级,双发射手的对手,总场次,胜,负,平,胜率,超时场次,双发开大场次"]
        for (const rows of groups) {
            const main = rows.filter(r=>r[1]==="主测试")
            const sum = i => main.reduce((n,r)=>n+r[i],0)
            console.log(main[0][0], main[0][2], sum(6), "/", sum(5), "casts", sum(11))
            csv.push(...rows.map(r=>r.join(",")))
        }
        fs.writeFileSync("V184-double-balance.csv","\ufeff"+csv.join("\r\n")+"\r\n")
    }).catch(err=>{console.error(err); process.exitCode=1})
} else {
    measure(workerData).then(rows=>parentPort.postMessage(rows))
}
