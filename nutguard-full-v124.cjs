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
local casts,late,damage,attacks,wins,draws,bouts,oldHits,oldDamage=0,0,0,0,0,0,0,0,0
for n,kind in ipairs(C.order) do
    local won,count,hits,value=0,0,0,0
    for trial=1,12 do
        math.randomseed(12300+n*100+trial)
        local i=trial%2+1
        local id={"Nut","Nut"}
        id[3-i]=kind
        local s=C.startDuel(id,{(math.random()-.5)*2.5,math.pi+(math.random()-.5)*2.5})
        local a=s.balls[i]
        local at,last=nil,0
        local level=2+trial%3
        for k=1,C.limit*60+1 do
            bot.act(s,1,level)
            bot.act(s,2,level)
            if a.aegis then
                at=at or a.aegis.at
                assert(at==a.aegis.at)
            end
            C.step(s,1/60)
            if version==124 and at and not s.result then assert(a.aegis) end
            for _,e in ipairs(s.events) do
                if e.id>last and e.aegis and e.seat==3-i then
                    hits,value=hits+1,value+e.amount
                    if e.t>=at+7-1e-8 then late=late+1
                    else oldHits=oldHits+1 oldDamage=oldDamage+e.amount end
                end
            end
            last=s.eventId
            if s.result then break end
        end
        assert(s.result and not a.aegis and not s.balls[3-i].aegis)
        if at then count=count+1 end
        if s.result==i then won=won+1 end
        if type(s.result)~="number" then draws=draws+1 end
        bouts=bouts+1
    end
    casts,attacks,damage,wins=casts+count,attacks+hits,damage+value,wins+won
    print(kind,"wins",won,"casts",count,"contacts",hits,"damage",C.points(value))
end
assert(version==123 and late==0 or version==124 and late>0)
print("PASS",version,"bouts",bouts,"casts",casts,"contacts",attacks,"past-7s",late,"mean per cast",C.points(damage/casts),"wins",wins,"draws",draws,"initial contacts",oldHits,"initial damage",C.points(oldDamage))
`
;(async()=>{
  for(const version of [123,124]){
    const lua=await new LuaFactory().createEngine()
    try{
      lua.global.set('source',placeSource(version))
      lua.global.set('version',version)
      await lua.doString(script)
    } finally {lua.global.close()}
  }
})().catch(e=>{console.error(e);process.exitCode=1})
