// Equal bot level, paired seat swaps, deterministic headings.
const fs=require('node:fs')
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const version=process.argv[3]||'src'
if(!['V168','V169','src'].includes(version))throw Error('unknown version')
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
 await lua.doString('math.atan2=math.atan; function dofile(name) return assert(load(readFile(name),"@"..name))() end\n'+
 'local rounds='+Number(process.argv[2]||6)+'\n'+`
 local total,points,draws,alive=0,0,0,0
 local C=dofile("src/Combat.luau")
 print("Frost","direct",C.frost.base,"spike",C.frost.spike or C.frost.base,"per stack",C.frost.extra,"grace",C.frost.grace,"decay",C.frost.decay)
 local bot=dofile("src/GardenBot.luau")(C)
 local function play(enemy,seat,round)
    math.randomseed(1703+round)
    local ids={"Frost","Frost"}
    ids[3-seat]=enemy
    local u=.97*math.sin(1.73*round)
    local v=math.pi+1.1*math.cos(3.12*round-.52)
    local s=C.startDuel(ids,seat==1 and {u,v} or {math.pi-v,math.pi-u})
    for j=1,7200 do
        bot.act(s,1,4) bot.act(s,2,4)
        C.step(s,1/60)
        if s.result then break end
    end
    assert(s.result)
    alive=alive+(s.balls[seat].hp/s.balls[seat].maxHP-s.balls[3-seat].hp/s.balls[3-seat].maxHP)
    return s.result==seat and 1 or 0,type(s.result)~="number" and 1 or 0,s.time
 end
 for _,id in ipairs(C.order) do
    if id~="Frost" then
        local win,draw,t=0,0,0
        for j=1,rounds do
            for seat=1,2 do
                local a,b,c=play(id,seat,j)
                win,draw,t=win+a,draw+b,t+c
            end
        end
        total,points,draws=total+rounds*2,points+win,draws+draw
        print(string.format("%s %dW %dL %dD %.1fs",id,win,2*rounds-win-draw,draw,t/(2*rounds)))
    end
 end
 print("Games",total,"Frost wins",points,"Draws",draws,"Mean HP lead",string.format("%.3f",alive/total))
 `)
 lua.global.close()
})().catch(e=>{console.error(e);process.exitCode=1})
