// Read both published places. Identical seeds, seat order and bot levels.
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const fs=require('node:fs')
function placeSource(version){
  const place=fs.readFileSync('PlantDuel-Highlands-V'+version+'.rbxlx','utf8')
  const scripts=new Map()
  const pattern=/<Item class="ModuleScript">\s*<Properties>\s*<string name="Name">([^<]+)<\/string>\s*<ProtectedString name="Source">([\s\S]*?)<\/ProtectedString>/g
  for(const [,name,body] of place.matchAll(pattern)){
    scripts.set(name,body.replaceAll('&lt;','<').replaceAll('&gt;','>').replaceAll('&quot;','"').replaceAll('&apos;',"'").replaceAll('&amp;','&'))
  }
  return name=>scripts.get(name)
}
const script=`
function dofile(file)
    return assert(load(source(file:match("src/(%w+).luau"))))()
end
math.atan2=math.atan2 or math.atan
local C=dofile("src/Combat.luau")
local bot=dofile("src/GardenBot.luau")(C)
local wins,draws,direct,carried,crush=0,0,0,0,0
for trial=1,72 do
    math.randomseed(12900+trial)
    local i=trial%2+1
    local pair={"Nut","Nut"}
    pair[i]="Husk"
    local s=C.startDuel(pair,{(math.random()-.5)*2.5,math.pi+(math.random()-.5)*2.5})
    local nut=s.balls[3-i]
    local level=2+trial%3
    local last=0
    for k=1,C.limit*60+1 do
        bot.act(s,1,level)
        bot.act(s,2,level)
        local active=nut.aegis
        C.step(s,1/60)
        if not s.result and active then
            assert(active==nut.aegis)
            for _,e in ipairs(s.events) do
                if e.id>last and e.seat==3-i then
                    if e.fx=="Husk" and e.direct and not nut.drillHeld then
                        direct=direct+1
                        if nut.wallRush then carried=carried+1 end
                    end
                    if e.fx=="Crush" then crush=crush+1 end
                end
            end
        end
        last=s.eventId
        if s.result then break end
    end
    assert(s.result and not nut.aegis)
    if s.result==i then wins=wins+1 end
    if type(s.result)~="number" then draws=draws+1 end
end
print("V",version,"Husk wins",wins,"draws",draws,"eligible guarded hits",direct,"carries",carried,"nonterminal guarded crushes",crush)
assert(direct>0 and (version==124 and carried==0 or version==125 and carried==direct))
`
;(async()=>{
  for(const version of [124,125]){
    const lua=await new LuaFactory().createEngine()
    try{
      lua.global.set('source',placeSource(version))
      lua.global.set('version',version)
      await lua.doString(script)
    } finally {lua.global.close()}
  }
})().catch(e=>{console.error(e);process.exitCode=1})
