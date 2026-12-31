// Offline mesh integrity and budget checks. No Roblox services required.
const fs=require('node:fs')
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
async function run(){
    const lua=await new LuaFactory().createEngine()
    const skin=fs.readFileSync('src/GardenSkin.luau','utf8')
    try {
        await lua.doString(`
local skin=(function()
${skin}
end)()
for _,builder in ipairs({"dragonFX","serpentFX"}) do
    local list=skin[builder](true)
    local total,count=0,0
    local names={}
    for _,m in ipairs(list) do
        assert(not names[m.name],"duplicate "..m.name)
        names[m.name]=true
        assert(#m.faces>0 and #m.faces<20000,m.name.." triangles "..#m.faces)
        local colors,n={},0
        for _,v in ipairs(m.points) do
            local x,y,z,c,u,v,w=table.unpack(v)
            assert(math.max(math.abs(x),math.abs(y),math.abs(z))<10)
            assert(math.abs(u*u+v*v+w*w-1)<.0001,m.name.." normals")
            assert(c>=0 and c<=0xffffff,m.name.." color")
            if not colors[c] then n=n+1 colors[c]=true end
        end
        for _,f in ipairs(m.faces) do
            assert(m.points[f[1]] and m.points[f[2]] and m.points[f[3]],"invalid index "..m.name)
        end
        if n<6 then error("missing gradient "..m.name) end
        print(m.name,#m.faces,n)
        total=total+#m.faces
        count=count+#m.points
    end
    print("PASS",builder,#list,count,total)
end`)
    } finally {lua.global.close()}
}
run().catch(e=>{console.error(e);process.exitCode=1})
