// Check the archived mesh input as well as the built place, with no changes to either.
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const {placeSource}=require('./models-v88.cjs')
async function run(){
    const lua=await new LuaFactory().createEngine()
    const a=placeSource(155),b=placeSource(156)
    try {
        await lua.doString(`
local before=(function()
${a("GardenSkin")}
end)()
local current=(function()
${b("GardenSkin")}
end)()
local function compare(rows,other,id)
    assert(#rows==#other,id.." count")
    for k,row in ipairs(rows) do
        assert(#row==#other[k],id.." width")
        for i,v in ipairs(row) do
            assert(v==other[k][i],id.." changed at "..k.." / "..i)
        end
    end
end
for _,builder in ipairs({"dragonFX","serpentFX"}) do
    local a,b=before[builder](false),current[builder](false)
    assert(#a==#b)
    local n=0
    for j,mesh in ipairs(a) do
        local name=mesh.name
        assert(b[j].name==name)
        compare(mesh.points,b[j].points,name)
        compare(mesh.faces,b[j].faces,name)
        n=n+#mesh.points
    end
    print("PASS orange originals",builder,#a,n)
    local set=current[builder](true)
    local names,faces={},0
    local total=0
    for _,mesh in ipairs(set) do
        local id=mesh.name
        assert(not names[id] and #mesh.faces>0 and #mesh.faces<20000,id)
        names[id]=true
        local colors,count={},0
        for _,point in ipairs(mesh.points) do
            local x,y,z,c,u,v,w=table.unpack(point)
            assert(math.max(math.abs(x),math.abs(y),math.abs(z))<10,id)
            assert(math.abs(1-u*u-v*v-w*w)<.0001,id.." normal")
            assert(c>=0 and c<=0xffffff,id.." tint")
            if not colors[c] then count=count+1 colors[c]=true end
        end
        for _,f in ipairs(mesh.faces) do
            assert(mesh.points[f[1]] and mesh.points[f[2]] and mesh.points[f[3]],id)
        end
        assert(count>5,id.." gradient")
        total=total+#mesh.points
        faces=faces+#mesh.faces
        print(id,#mesh.faces,count)
    end
    if builder=="dragonFX" then
        assert(names.DrakeAntlers and names.DrakeJaw and names.DrakeWhiskerL and names.DrakeWhiskerR)
        assert(names.DrakeVeilR and names.DrakeVeilL)
    else assert(names.SerpentBlaze and not names.SerpentFlow and not names.SerpentSurge) end
    print("PASS blue models",builder,#set,total,faces)
end
`)
    } finally {lua.global.close()}
}
run().catch(e=>{console.error(e);process.exitCode=1})
