// Validate both generated detail levels before the optional Studio check.
const fs=require("node:fs")
const {LuaFactory}=require("./.v74-tools/node_modules/wasmoon")
const read=f=>fs.readFileSync('src/'+f+'.luau','utf8')
;(async()=>{
    const lua=await new LuaFactory().createEngine()
    try {
        const result=await lua.doString(`
function dofile(name)
    if name=="src/FlameCrown.luau" then
${read("FlameCrown")}
    else
${read("PlantShape")}
    end
end
local function skin()
${read("GardenSkin")}
end
local out={}
local S=skin()
for _,compact in ipairs({false,true}) do
    local groups=S.build("FirePea",true,nil,compact)
    local verts,tris,leaves,flames,peak=0,0,0,0,0
    for _,g in ipairs(groups) do
        assert(#g.points>0 and #g.faces>0 and #g.faces<10000,g.name)
        peak=math.max(#g.faces,peak)
        verts=verts+#g.points
        tris=tris+#g.faces
        for _,p in ipairs(g.points) do
            for k=1,7 do assert(p[k] and math.abs(p[k])<math.huge,g.name) end
            assert(p[4]>=0 and p[4]<=0xffffff)
        end
        for _,f in ipairs(g.faces) do
            for _,i in ipairs(f) do assert(i>0 and i<=#g.points) end
        end
        if g.joint:sub(1,5)=="solar" then
            local lo,hi=15,0
            assert(#g.opacity==#g.points)
            for j,k in ipairs(g.opacity) do
                assert(k>=0 and k<=15 and k%1==0,g.name)
                lo,hi=math.min(lo,k),math.max(hi,k)
            end
            assert(lo==0 and hi>=10)
            flames=flames+1
        elseif g.name:find("SolarFrostLea") then
            leaves=leaves+1
        end
    end
    assert(flames==6 and leaves==4)
    out[#out+1]=string.format("PASS %s, %d batches (including alternates), max %d triangles/part, %d flames, %d leaves",compact and "compact" or "full",#groups,peak,flames,leaves)
end
return table.concat(out,"\\n")
`)
        console.log(result)
    }finally{lua.global.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
