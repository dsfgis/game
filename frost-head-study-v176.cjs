const fs=require("node:fs"),{LuaFactory}=require("./.v74-tools/node_modules/wasmoon"),grid=require('./render-frost-v162.cjs')(3,2,436)
;(async()=>{
const lua=await new LuaFactory().createEngine()
const data=await lua.doString("function dofile()\n"+fs.readFileSync("src/PlantShape.luau","utf8")+"\nend\nlocal function skin()\n"+fs.readFileSync("src/GardenSkin.luau","utf8")+"\nend\nlocal s=skin() local d={} for i=1,2 do local a={} for _,b in ipairs(s.build('Frost',true,i)) do if (not s.frostFace[b.joint] or b.joint=='head') and (not s.frostLip[b.joint] or b.name=='IceBell') and b.joint~='lids' and b.joint~='frostLid' and not string.find(b.name,'Leaf') and b.joint~='stem' and b.joint~='foot' then table.insert(a,b) end end d[i]=a end return d")
lua.global.close()
for(const [j,groups] of data.entries()){
const parts=groups.map(m=>({v:m.points,f:m.faces.map(row=>row.map(n=>n-1)),alpha:0}))
for(const [i,eye] of [[.06,.135,1],[.697,.19,1],[.18,.927,1]].entries())grid.preview({parts},3*j+i,'cast',{span:4.26,center:[-.14,0,0],eye})
}
grid.png('frost-head-study-v176.png')
})().catch(e=>{console.error(e);process.exitCode=1})
