// Export the same vertex positions, triangles and colour buffers as the Studio client.
const fs=require('node:fs')
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const read=name=>fs.readFileSync('src/'+name+'.luau','utf8')
async function run(){
const lua=await new LuaFactory().createEngine()
const models=read('PlantModels')
const symbols=models.slice(models.indexOf("local function gardenShade"),models.indexOf("local function surface("))
const data=await lua.doString(`
local shape=(function()
${read("PlantShape")}
end)()
${symbols}
local parts=shape.build('Pea',0,true)
parts.Cap=shape.build("PeaCap").Cap
parts.CitronPea=shape.build("Citron").CitronPea
parts.PeaSkin=shape.build("Seed").PeaSkin
local list={}
for name,m in pairs(parts) do
    local vs,fs={},{}
    local lo,hi=99,-99
    for _,p in ipairs(m.points) do lo=math.min(lo,p[2]) hi=math.max(hi,p[2]) end
    if name=="Pod" or name=="Bell" then lo,hi=1.24,3.5 end
    for _,p in ipairs(m.points) do
        local c=p[4]
        if name~='Cap' and name~='CitronPea' and name~='PeaSkin' then c=gardenShade(c,(p[2]-lo)/(hi-lo)) end
        vs[#vs+1]=string.format("[%.6f,%.6f,%.6f,%d]",p[1],p[2],p[3],c)
    end
    for _,f in ipairs(m.faces) do
        fs[#fs+1]=string.format("[%d,%d,%d]",f[1]-1,f[2]-1,f[3]-1)
    end
    list[#list+1]='"'..name..'":{"v":['..table.concat(vs,",")..'],"f":['..table.concat(fs,",")..']}'
end
return "{"..table.concat(list,",").."}"
`)
lua.global.close()
const out=JSON.parse(data)
console.log(Object.keys(out))
fs.writeFileSync('shot-surfaces.v130.json',JSON.stringify(out))
}
run().catch(e=>{console.error(e);process.exitCode=1})

